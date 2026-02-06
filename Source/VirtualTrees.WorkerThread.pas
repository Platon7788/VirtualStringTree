unit VirtualTrees.WorkerThread;

interface

uses
  System.Classes,
  VirtualTrees.Types,
  VirtualTrees.BaseTree;

type
  // internal worker thread
  TWorkerThread = class(TThread)
  private
    FCurrentTree: TBaseVirtualTree;
    FWaiterList: TThreadList;
    FRefCount: Integer;
    FWorkEvent: THandle;
    FValidationComplete: THandle;
    class procedure EnsureCreated();
    class procedure Dispose(CanBlock: Boolean);
    procedure WaitForValidationTermination(Tree: TBaseVirtualTree);
  protected
    procedure Execute; override;
  public
    constructor Create();
    destructor Destroy; override;

    /// For lifeteime management of the TWorkerThread
    class procedure AddThreadReference;
    class procedure ReleaseThreadReference(ACanBlock: Boolean = False);

    class procedure AddTree(Tree: TBaseVirtualTree);
    class procedure RemoveTree(pTree: TBaseVirtualTree; pWaitForValidationTermination: Boolean);
  end;





implementation

uses
  Winapi.Windows,
  Winapi.Messages,
  System.Types,
  System.SysUtils;

type
  TBaseVirtualTreeCracker = class(TBaseVirtualTree)
  end;

var
  WorkerThread: TWorkerThread = nil;

//----------------- TWorkerThread --------------------------------------------------------------------------------------

class procedure TWorkerThread.EnsureCreated();
var
  lNewThread: TWorkerThread;
begin
  if not Assigned(WorkerThread) then
  begin
    lNewThread := TWorkerThread.Create();
    if AtomicCmpExchange(Pointer(WorkerThread), Pointer(lNewThread), nil) <> nil then
      lNewThread.Free // Another thread won the race — duplicate is still suspended, safe to Free
    else
      WorkerThread.Start; // We won — start the thread
  end;
end;

//----------------------------------------------------------------------------------------------------------------------

class procedure TWorkerThread.Dispose(CanBlock: Boolean);
var
  LRef: TWorkerThread;
begin
  LRef := TWorkerThread(AtomicExchange(Pointer(WorkerThread), nil));
  if LRef = nil then
    Exit;
  LRef.Terminate;
  SetEvent(LRef.FValidationComplete); // Unblock any pending WaitForValidationTermination
  if CanBlock then
  begin
    SetEvent(LRef.FWorkEvent);
    LRef.WaitFor;
    LRef.Free;
  end
  else
  begin
    LRef.FreeOnTerminate := True; // Set BEFORE SetEvent — thread is still sleeping in WaitForSingleObject
    SetEvent(LRef.FWorkEvent);    // Now thread wakes up, sees Terminated, exits, and self-destructs
  end;
end;

//----------------------------------------------------------------------------------------------------------------------

class procedure TWorkerThread.AddThreadReference;
begin
  TWorkerThread.EnsureCreated();
  InterlockedIncrement(WorkerThread.FRefCount);
end;

//----------------------------------------------------------------------------------------------------------------------

class procedure TWorkerThread.ReleaseThreadReference(ACanBlock: Boolean);
begin
  if Assigned(WorkerThread) then
  begin
    if InterlockedDecrement(WorkerThread.FRefCount) = 0 then
    begin
      WorkerThread.Dispose(ACanBlock);
    end;
  end;
end;

//----------------------------------------------------------------------------------------------------------------------

constructor TWorkerThread.Create();

begin
  FWaiterList := TThreadList.Create;
  // Create an event used to trigger our worker thread when something is to do.
  FWorkEvent := CreateEvent(nil, False, False, nil);
  if FWorkEvent = 0 then
    RaiseLastOSError;
  // Auto-reset event signaled when FCurrentTree is cleared (validation of a tree finished).
  FValidationComplete := CreateEvent(nil, False, False, nil);
  if FValidationComplete = 0 then
    RaiseLastOSError;
  inherited Create(True); // Created suspended — started in EnsureCreated after AtomicCmpExchange
end;

//----------------------------------------------------------------------------------------------------------------------

destructor TWorkerThread.Destroy;

begin
  // First let the ancestor stop the thread before freeing our resources.
  inherited;
  CloseHandle(FWorkEvent);
  CloseHandle(FValidationComplete);
  FWaiterList.Free;
end;

//----------------------------------------------------------------------------------------------------------------------

procedure TWorkerThread.WaitForValidationTermination(Tree: TBaseVirtualTree);
var
  WaitResult: DWORD;
  Msg: TMsg;
begin
  // Wait for the worker thread to finish processing this tree.
  // We must pump messages because the worker thread uses TThread.Synchronize/Queue.
  while FCurrentTree = Tree do
  begin
    WaitResult := MsgWaitForMultipleObjects(1, FValidationComplete, False, 100, QS_ALLINPUT);
    case WaitResult of
      WAIT_OBJECT_0:
        // FValidationComplete was signaled — FCurrentTree was cleared, loop will exit
        ;
      WAIT_OBJECT_0 + 1:
        begin
          // Windows messages pending — pump them for Synchronize/Queue to work
          while PeekMessage(Msg, 0, 0, 0, PM_REMOVE) do
          begin
            TranslateMessage(Msg);
            DispatchMessage(Msg);
          end;
          CheckSynchronize();
        end;
    else
      // WAIT_TIMEOUT — just re-check FCurrentTree and call CheckSynchronize
      CheckSynchronize();
    end;
  end;
end;

//----------------------------------------------------------------------------------------------------------------------

procedure TWorkerThread.Execute();

// Does some background tasks, like validating tree caches.

var
  EnterStates: TVirtualTreeStates;
  lExceptAddr: Pointer;
  lException: TObject;
  lCurrentTree: TBaseVirtualTree;
begin
  TThread.NameThreadForDebugging('VirtualTrees.TWorkerThread');
  while not Terminated do
  try
    WaitForSingleObject(FWorkEvent, INFINITE);
    if Terminated then
      exit;

    // Get the next waiting tree.
    with FWaiterList.LockList do
    try
      if Count > 0 then
      begin
        lCurrentTree := Items[0];
        // Remove this tree from waiter list.
        Delete(0);
        // If there is yet another tree to work on then set the work event to keep looping.
        if Count > 0 then
          SetEvent(FWorkEvent);
      end
      else
        lCurrentTree := nil;
    finally
      FWaiterList.UnlockList;
    end;

    // Something to do?
    if Assigned(lCurrentTree) then
    begin
      try
        TBaseVirtualTreeCracker(lCurrentTree).ChangeTreeStatesAsync([tsValidating], [tsUseCache, tsValidationNeeded]);
        FCurrentTree := lCurrentTree;
        EnterStates := [];
        if not (tsStopValidation in FCurrentTree.TreeStates) and TBaseVirtualTreeCracker(FCurrentTree).DoValidateCache then
          EnterStates := [tsUseCache];
      finally
        FCurrentTree := nil; // Important: Clear variable before calling ChangeTreeStatesAsync() to prevent deadlock in WaitForValidationTermination(). See issue #1001
        SetEvent(FValidationComplete); // Wake up WaitForValidationTermination
        TBaseVirtualTreeCracker(lCurrentTree).ChangeTreeStatesAsync(EnterStates, [tsValidating, tsStopValidation]);
      end;
    end;
  except
    on Exception do
    begin
      lExceptAddr := ExceptAddr;
      lException := AcquireExceptionObject;
      TThread.Synchronize(nil, procedure
        begin
          raise lException at lExceptAddr;
        end);
      Continue; //the thread should continue to run
    end;
  end;//while
end;

//----------------------------------------------------------------------------------------------------------------------

class procedure TWorkerThread.AddTree(Tree: TBaseVirtualTree);
var
  lThread: TWorkerThread;
begin
  Assert(Assigned(Tree), 'Tree must not be nil.');
  TWorkerThread.EnsureCreated();
  lThread := WorkerThread;

  // Remove validation stop flag, just in case it is still set.
  TBaseVirtualTreeCracker(Tree).DoStateChange([], [tsStopValidation]);
  with lThread.FWaiterList.LockList do
  try
    if IndexOf(Tree) = -1 then
      Add(Tree);
  finally
    lThread.FWaiterList.UnlockList;
  end;

  SetEvent(lThread.FWorkEvent);
end;

//----------------------------------------------------------------------------------------------------------------------

class procedure TWorkerThread.RemoveTree(pTree: TBaseVirtualTree; pWaitForValidationTermination: Boolean);
var
  lThread: TWorkerThread;
begin
  lThread := WorkerThread;
  if not Assigned(lThread) then
    exit;
  Assert(Assigned(pTree), 'pTree must not be nil.');

  with lThread.FWaiterList.LockList do
  try
    Remove(pTree);
  finally
    lThread.FWaiterList.UnlockList;
  end;
  if pWaitForValidationTermination then
    lThread.WaitForValidationTermination(pTree);
end;


end.
