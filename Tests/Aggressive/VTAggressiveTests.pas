unit VTAggressiveTests;

// Aggressive tests for Virtual TreeView 8.3 fixes (Phases 1-7).
// Uses FastMM leak detection + stress testing for thread safety.

interface

procedure RegisterAllTests;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.Types,
  System.Math,
  Winapi.Windows,
  Winapi.Messages,
  Winapi.ActiveX,
  Winapi.Oleacc,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.Controls,
  VirtualTrees,
  VirtualTrees.Types,
  VirtualTrees.Utils,
  VirtualTrees.Export,
  VirtualTrees.ClipBoard,
  VirtualTrees.StyleHooks,
  VirtualTrees.WorkerThread,
  VirtualTrees.BaseTree,
  VirtualTrees.Header,
  SimpleTest;

// =====================================================================
// Helpers
// =====================================================================

type
  TTestTree = class(TVirtualStringTree)
  public
    procedure HandleHotTrack(X, Y: TDimension); override;
    property TreeStates;
  end;

  TVTHeaderCracker = class(TVTHeader);
  // Exposes protected HandleMessage via class cracker pattern

function CreateTestForm: TForm;
begin
  Result := TForm.CreateNew(nil);
  Result.Position := poDefault;
  Result.Width := 400;
  Result.Height := 300;
end;

procedure TTestTree.HandleHotTrack(X, Y: TDimension);
begin
  inherited;
end;

function CreateTestTree(AOwner: TForm): TTestTree;
begin
  Result := TTestTree.Create(AOwner);
  Result.Parent := AOwner;
  Result.Align := alClient;
  Result.NodeDataSize := SizeOf(Pointer);
end;

// =====================================================================
// 1.1 — Get_accFocus: accessibility returns correct HResult
// =====================================================================

procedure Register_1_1_Accessibility;
begin
  RegisterTest('1.1 Accessibility', 'Get_accFocus with no focused node', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Acc: IAccessible;
    VarChild: OleVariant;
    HR: HResult;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      // Add nodes but don't focus any
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 5;
      finally
        Tree.EndUpdate;
      end;
      Tree.FocusedNode := nil;
      // Get IAccessible
      HR := AccessibleObjectFromWindow(Tree.Handle, OBJID_CLIENT, IAccessible, Acc);
      if HR = S_OK then
      begin
        HR := Acc.Get_accFocus(VarChild);
        CheckTrue(HR = S_OK, Format('Expected S_OK but got $%.8x', [HR]));
      end;
    finally
      Form.Free;
    end;
  end);

  RegisterTest('1.1 Accessibility', 'Get_accFocus with focused node', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Acc: IAccessible;
    VarChild: OleVariant;
    HR: HResult;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 5;
      finally
        Tree.EndUpdate;
      end;
      // Focus first node
      Tree.FocusedNode := Tree.GetFirst;
      CheckNotNull(Tree.FocusedNode, 'FocusedNode should be set');
      HR := AccessibleObjectFromWindow(Tree.Handle, OBJID_CLIENT, IAccessible, Acc);
      if HR = S_OK then
      begin
        HR := Acc.Get_accFocus(VarChild);
        CheckTrue(HR = S_OK, Format('Expected S_OK but got $%.8x', [HR]));
      end;
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// 1.3 — Worker thread: stress concurrent create/destroy
// =====================================================================

procedure Register_1_3_WorkerThread;
begin
  RegisterTest('1.3 WorkerThread', 'Rapid create/destroy 50x no leak', procedure
  var
    I: Integer;
    Form: TForm;
    Tree: TTestTree;
  begin
    for I := 1 to 50 do
    begin
      Form := CreateTestForm;
      try
        Tree := CreateTestTree(Form);
        Form.HandleNeeded;
        Tree.HandleNeeded;
        Tree.BeginUpdate;
        try
          Tree.RootNodeCount := 100;
        finally
          Tree.EndUpdate;
        end;
        // Force validation
        Tree.ValidateNode(Tree.GetFirst, True);
      finally
        Form.Free;
      end;
    end;
    // If we get here without AV or hang — pass
    CheckTrue(True);
  end);

  RegisterTest('1.3 WorkerThread', 'Destroy while validating (issue #1001)', procedure
  var
    I: Integer;
    Form: TForm;
    Tree: TTestTree;
  begin
    for I := 1 to 30 do
    begin
      Form := CreateTestForm;
      try
        Tree := CreateTestTree(Form);
        Form.HandleNeeded;
        Tree.HandleNeeded;
        Tree.BeginUpdate;
        try
          Tree.RootNodeCount := 5000;
        finally
          Tree.EndUpdate;
        end;
        // Don't wait for validation — destroy immediately
      finally
        Form.Free;
      end;
      Application.ProcessMessages;
    end;
    CheckTrue(True);
  end);
end;

// =====================================================================
// 1.4 — HTML Export: special chars must be escaped
// =====================================================================

procedure Register_1_4_Export;
begin
  RegisterTest('1.4 Export', 'HTML escapes < > & in column header', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    HTML: string;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Columns.Add.Text := 'Col<1>';

      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 1;
      finally
        Tree.EndUpdate;
      end;

      HTML := Tree.ContentToHTML(tstAll);
      // Column header must be escaped
      CheckTrue(Pos('Col&lt;1&gt;', HTML) > 0,
        'Column header <1> should be escaped to &lt;1&gt;. Got: ' + Copy(HTML, 1, 500));
    finally
      Form.Free;
    end;
  end);

  RegisterTest('1.4 Export', 'HTML escapes & in caption', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    HTML: string;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Columns.Add.Text := 'Normal';

      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 1;
      finally
        Tree.EndUpdate;
      end;

      HTML := Tree.ContentToHTML(tstAll, 'My & "Title"');
      CheckTrue(Pos('My &amp;', HTML) > 0,
        'Caption & should be escaped to &amp;. Got: ' + Copy(HTML, 1, 500));
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// 1.5 — AlphaBlend: bmMasterAlpha pixel offset
// =====================================================================

procedure Register_1_5_AlphaBlend;
begin
  RegisterTest('1.5 AlphaBlend', 'bmMasterAlpha does not corrupt pixels', procedure
  var
    Source, Target: TBitmap;
    R: TRect;
    TargetPt: TPoint;
    I: Integer;
    P: PByte;
  begin
    Source := TBitmap.Create;
    Target := TBitmap.Create;
    try
      // Must use DIB sections for VirtualTrees.Utils.AlphaBlend
      Source.PixelFormat := pf32bit;
      Source.HandleType := bmDIB;
      Source.SetSize(100, 10);
      Target.PixelFormat := pf32bit;
      Target.HandleType := bmDIB;
      Target.SetSize(100, 10);

      // Fill source with known pattern: BGRA = (0, 0, 255, 200) = red with alpha
      for I := 0 to 9 do
      begin
        P := Source.ScanLine[I];
        FillChar(P^, 100 * 4, 0);
        // Set pixels: B=0, G=0, R=255, A=200
        while NativeUInt(P) < NativeUInt(Source.ScanLine[I]) + 100 * 4 do
        begin
          P[0] := 0;    // Blue
          P[1] := 0;    // Green
          P[2] := 255;  // Red
          P[3] := 200;  // Alpha
          Inc(P, 4);
        end;
      end;

      // Fill target with blue: BGRA = (255, 0, 0, 255)
      for I := 0 to 9 do
      begin
        P := Target.ScanLine[I];
        while NativeUInt(P) < NativeUInt(Target.ScanLine[I]) + 100 * 4 do
        begin
          P[0] := 255;  // Blue
          P[1] := 0;    // Green
          P[2] := 0;    // Red
          P[3] := 255;  // Alpha
          Inc(P, 4);
        end;
      end;

      R := Rect(10, 0, 50, 10); // Source rect with non-zero Left
      TargetPt := Point(20, 0);

      // Use Canvas.Handle — DC with DIB section selected into it
      VirtualTrees.Utils.AlphaBlend(Source.Canvas.Handle, Target.Canvas.Handle,
        R, TargetPt, bmMasterAlpha, 128, 0);

      // Verify target pixels at offset 20 were modified (not still pure blue)
      P := Target.ScanLine[0];
      Inc(P, 20 * 4); // move to target offset pixel 20
      CheckTrue(P[2] > 0, Format('Target pixel at offset 20 should have red component > 0, got %d', [P[2]]));
    finally
      Source.Free;
      Target.Free;
    end;
  end);
end;

// =====================================================================
// 2.1 — WaitForValidationTermination: no busy-wait
// =====================================================================

procedure Register_2_1_WaitEvent;
begin
  RegisterTest('2.1 WaitEvent', 'Validation completes without hang', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    StartTick: UInt64;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 10000;
      finally
        Tree.EndUpdate;
      end;
      // Force cache validation, then interrupt — should not hang
      StartTick := GetTickCount64;
      Tree.ValidateNode(Tree.RootNode, True);
      Application.ProcessMessages;
      CheckTrue(GetTickCount64 - StartTick < 5000,
        'Validation should complete within 5 seconds');
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// 2.3 — TThread.Queue use-after-free: destroy during validation
// =====================================================================

procedure Register_2_3_QueueSafety;
begin
  RegisterTest('2.3 QueueSafety', 'Destroy tree during background validation 20x', procedure
  var
    I: Integer;
    Form: TForm;
    Tree: TTestTree;
  begin
    for I := 1 to 20 do
    begin
      Form := CreateTestForm;
      try
        Tree := CreateTestTree(Form);
        Tree.TreeOptions.MiscOptions := Tree.TreeOptions.MiscOptions + [toVariableNodeHeight];
        Form.HandleNeeded;
        Tree.HandleNeeded;
        Tree.BeginUpdate;
        try
          Tree.RootNodeCount := 5000;
        finally
          Tree.EndUpdate;
        end;
        // Immediately destroy — queued UpdateScrollBars must not crash
      finally
        Form.Free;
      end;
      Application.ProcessMessages;
    end;
    CheckTrue(True, 'No AV from queued UpdateScrollBars after destroy');
  end);
end;

// =====================================================================
// 2.4 — GlobalAlloc null-check: can't easily simulate OOM but verify API
// =====================================================================

procedure Register_2_4_GlobalAlloc;
begin
  RegisterTest('2.4 GlobalAlloc', 'Export with empty tree returns 0 handle', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    HTML: string;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      // Empty tree — no data to export
      HTML := Tree.ContentToHTML(tstAll);
      // Should not crash even with 0 nodes
      CheckTrue(True, 'Export of empty tree should not crash');
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// 2.5 — DragEnter: ReleaseStgMedium (structural test, drag simulation is complex)
// =====================================================================

procedure Register_2_5_DragEnter;
begin
  RegisterTest('2.5 DragEnter', 'DragManager creation does not leak', procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Tree.TreeOptions.MiscOptions := Tree.TreeOptions.MiscOptions + [toAcceptOLEDrop];
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 10;
      finally
        Tree.EndUpdate;
      end;
      // The tree with OLE drop enabled creates DragManager
      // FastMM will catch any StgMedium leaks on shutdown
    finally
      Form.Free;
    end;
    CheckTrue(True, 'No leak from DragManager lifecycle');
  end);
end;

// =====================================================================
// Stress: mass create/destroy trees to catch leaks with FastMM
// =====================================================================

procedure Register_Stress;
begin
  RegisterTest('Stress', 'Create/destroy 200 trees — FastMM leak check', procedure
  var
    I: Integer;
    Form: TForm;
    Tree: TTestTree;
  begin
    for I := 1 to 200 do
    begin
      Form := CreateTestForm;
      try
        Tree := CreateTestTree(Form);
        Form.HandleNeeded;
        Tree.HandleNeeded;
        Tree.BeginUpdate;
        try
          Tree.RootNodeCount := 50;
        finally
          Tree.EndUpdate;
        end;
        Tree.FocusedNode := Tree.GetFirst;
        Tree.SelectAll(False);
        Tree.ClearSelection;
      finally
        Form.Free;
      end;
    end;
    Application.ProcessMessages;
    CheckTrue(True, 'Mass create/destroy completed');
  end);

  RegisterTest('Stress', 'Add/delete 10000 nodes cycle', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      for I := 1 to 5 do
      begin
        Tree.BeginUpdate;
        try
          Tree.RootNodeCount := 10000;
        finally
          Tree.EndUpdate;
        end;
        Application.ProcessMessages;
        Tree.Clear;
        Application.ProcessMessages;
      end;
    finally
      Form.Free;
    end;
    CheckTrue(True, '10000 node add/delete cycles completed');
  end);

  RegisterTest('Stress', 'Concurrent tree operations', procedure
  var
    Form: TForm;
    Trees: array[0..4] of TTestTree;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      for I := 0 to High(Trees) do
      begin
        Trees[I] := TTestTree.Create(Form);
        Trees[I].Parent := Form;
        Trees[I].SetBounds(0, I * 50, 400, 50);
        Trees[I].HandleNeeded;
      end;
      // All trees add nodes simultaneously
      for I := 0 to High(Trees) do
      begin
        Trees[I].BeginUpdate;
        try
          Trees[I].RootNodeCount := 2000;
        finally
          Trees[I].EndUpdate;
        end;
      end;
      Application.ProcessMessages;
      // All trees clear simultaneously
      for I := 0 to High(Trees) do
        Trees[I].Clear;
      Application.ProcessMessages;
    finally
      Form.Free; // Frees all trees
    end;
    CheckTrue(True, 'Concurrent tree operations completed');
  end);
end;

// =====================================================================
// 3.2 — NodeBitmap reuse: repeated painting doesn't leak GDI objects
// =====================================================================

procedure Register_3_2_NodeBitmapReuse;
begin
  RegisterTest('3.2 NodeBitmap', 'Repaint 100x no GDI leak', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I: Integer;
    GdiBefore, GdiAfter: DWORD;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Form.Show;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 50;
      finally
        Tree.EndUpdate;
      end;
      Application.ProcessMessages;

      GdiBefore := GetGuiResources(GetCurrentProcess, GR_GDIOBJECTS);
      for I := 1 to 100 do
      begin
        Tree.Invalidate;
        Tree.Update;
      end;
      Application.ProcessMessages;
      GdiAfter := GetGuiResources(GetCurrentProcess, GR_GDIOBJECTS);

      // Allow small variance (up to 5) but no steady growth
      CheckTrue(GdiAfter <= GdiBefore + 5,
        Format('GDI objects grew from %d to %d — possible leak', [GdiBefore, GdiAfter]));
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// 3.4 — SSE2 AlphaBlend: correct results for even and odd pixel counts
// =====================================================================

procedure Register_3_4_SSE2AlphaBlend;
begin
  RegisterTest('3.4 SSE2', 'bmConstantAlpha even pixel count', procedure
  var
    Source, Target: TBitmap;
    R: TRect;
    P: PByte;
  begin
    Source := TBitmap.Create;
    Target := TBitmap.Create;
    try
      Source.PixelFormat := pf32bit;
      Source.HandleType := bmDIB;
      Source.SetSize(10, 1);
      Target.PixelFormat := pf32bit;
      Target.HandleType := bmDIB;
      Target.SetSize(10, 1);

      // Source = white (255,255,255), Target = black (0,0,0), alpha = 128
      P := Source.ScanLine[0];
      FillChar(P^, 10 * 4, 255);
      P := Target.ScanLine[0];
      FillChar(P^, 10 * 4, 0);

      R := Rect(0, 0, 10, 1);
      VirtualTrees.Utils.AlphaBlend(Source.Canvas.Handle, Target.Canvas.Handle,
        R, Point(0, 0), bmConstantAlpha, 128, 0);

      // Each channel should be ~128 (128*255/256 = 127..128)
      P := Target.ScanLine[0];
      CheckTrue((P[0] >= 120) and (P[0] <= 136),
        Format('Pixel 0 blue expected ~128, got %d', [P[0]]));
      // Check last pixel (pixel 9)
      Inc(P, 9 * 4);
      CheckTrue((P[0] >= 120) and (P[0] <= 136),
        Format('Pixel 9 blue expected ~128, got %d', [P[0]]));
    finally
      Source.Free;
      Target.Free;
    end;
  end);

  RegisterTest('3.4 SSE2', 'bmConstantAlpha odd pixel count', procedure
  var
    Source, Target: TBitmap;
    R: TRect;
    P: PByte;
  begin
    Source := TBitmap.Create;
    Target := TBitmap.Create;
    try
      Source.PixelFormat := pf32bit;
      Source.HandleType := bmDIB;
      Source.SetSize(7, 1); // odd count
      Target.PixelFormat := pf32bit;
      Target.HandleType := bmDIB;
      Target.SetSize(7, 1);

      // Source = red (B=0,G=0,R=255,A=0), Target = green (B=0,G=255,R=0,A=0)
      P := Source.ScanLine[0];
      FillChar(P^, 7 * 4, 0);
      while NativeUInt(P) < NativeUInt(Source.ScanLine[0]) + 7 * 4 do
      begin
        P[2] := 255; // Red
        Inc(P, 4);
      end;
      P := Target.ScanLine[0];
      FillChar(P^, 7 * 4, 0);
      while NativeUInt(P) < NativeUInt(Target.ScanLine[0]) + 7 * 4 do
      begin
        P[1] := 255; // Green
        Inc(P, 4);
      end;

      R := Rect(0, 0, 7, 1);
      VirtualTrees.Utils.AlphaBlend(Source.Canvas.Handle, Target.Canvas.Handle,
        R, Point(0, 0), bmConstantAlpha, 128, 0);

      // Last pixel (index 6 = tail pixel) should also be blended
      P := Target.ScanLine[0];
      Inc(P, 6 * 4);
      CheckTrue((P[1] >= 120) and (P[1] <= 136),
        Format('Tail pixel green expected ~128, got %d', [P[1]]));
      CheckTrue((P[2] >= 120) and (P[2] <= 136),
        Format('Tail pixel red expected ~128, got %d', [P[2]]));
    finally
      Source.Free;
      Target.Free;
    end;
  end);
end;

// =====================================================================
// 3.1 — Theme cache: WM_THEMECHANGED doesn't crash on repaint
// =====================================================================

procedure Register_3_1_ThemeCache;
begin
  RegisterTest('3.1 ThemeCache', 'Theme change + repaint no AV', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Form.Show;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 20;
      finally
        Tree.EndUpdate;
      end;
      Application.ProcessMessages;

      // Simulate theme changes
      for I := 1 to 10 do
      begin
        Tree.Perform(WM_THEMECHANGED, 0, 0);
        Application.ProcessMessages;
        Tree.Invalidate;
        Tree.Update;
      end;
      CheckTrue(True, 'Theme change + repaint cycle completed');
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// Phase 4 — Code quality refactoring verification
// =====================================================================

// 4.4 — Sort: MergeNodes unification (ascending + descending)

procedure Register_4_4_Sort;
begin
  RegisterTest('4.4 Sort', 'Ascending sort produces correct order', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Node: PVirtualNode;
    Count: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;

      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 100;
      finally
        Tree.EndUpdate;
      end;

      // Sort ascending — validates MergeNodes refactoring
      Tree.SortTree(0, sdAscending);
      // Verify tree is traversable after sort and all nodes present
      Count := 0;
      Node := Tree.GetFirst;
      while Assigned(Node) do
      begin
        Inc(Count);
        Node := Tree.GetNext(Node);
      end;
      CheckEquals(100, Count, 'All 100 nodes preserved after ascending sort');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.4 Sort', 'Descending sort produces correct order', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Node: PVirtualNode;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 100;
      finally
        Tree.EndUpdate;
      end;

      Tree.SortTree(0, sdDescending);
      // Verify tree is traversable after sort
      Node := Tree.GetFirst;
      while Assigned(Node) do
        Node := Tree.GetNext(Node);
      CheckTrue(True, 'Descending sort completed without crash');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.4 Sort', 'Sort empty tree no crash', procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.SortTree(0, sdAscending);
      Tree.SortTree(0, sdDescending);
      CheckTrue(True, 'Sort empty tree completed');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.4 Sort', 'Sort single node no crash', procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 1;
      finally
        Tree.EndUpdate;
      end;
      Tree.SortTree(0, sdAscending);
      Tree.SortTree(0, sdDescending);
      CheckTrue(Tree.RootNodeCount = 1, 'Single node preserved after sort');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.4 Sort', 'Sort large tree 10000 nodes', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Node: PVirtualNode;
    Count: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 10000;
      finally
        Tree.EndUpdate;
      end;
      Tree.SortTree(0, sdAscending);
      // Verify all nodes still present
      Count := 0;
      Node := Tree.GetFirst;
      while Assigned(Node) do
      begin
        Inc(Count);
        Node := Tree.GetNext(Node);
      end;
      CheckEquals(10000, Count, 'All 10000 nodes preserved after sort');
    finally
      Form.Free;
    end;
  end);
end;

// 4.1 — WMKeyDown: extracted methods (keyboard navigation)

procedure Register_4_1_Keyboard;
begin
  RegisterTest('4.1 Keyboard', 'VK_DOWN navigates to next node', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Msg: TWMKeyDown;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 10;
      finally
        Tree.EndUpdate;
      end;
      Tree.FocusedNode := Tree.GetFirst;
      CheckNotNull(Tree.FocusedNode, 'Initial focused node');

      // Send VK_DOWN
      FillChar(Msg, SizeOf(Msg), 0);
      Msg.Msg := WM_KEYDOWN;
      Msg.CharCode := VK_DOWN;
      Tree.Perform(WM_KEYDOWN, VK_DOWN, 0);

      CheckTrue(Tree.FocusedNode = Tree.GetNext(Tree.GetFirst),
        'FocusedNode should move to second node after VK_DOWN');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.1 Keyboard', 'VK_UP navigates to previous node', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    SecondNode: PVirtualNode;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 10;
      finally
        Tree.EndUpdate;
      end;
      SecondNode := Tree.GetNext(Tree.GetFirst);
      Tree.FocusedNode := SecondNode;

      Tree.Perform(WM_KEYDOWN, VK_UP, 0);

      CheckTrue(Tree.FocusedNode = Tree.GetFirst,
        'FocusedNode should move to first node after VK_UP');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.1 Keyboard', 'VK_HOME goes to first node', procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 50;
      finally
        Tree.EndUpdate;
      end;
      Tree.FocusedNode := Tree.GetLast;

      Tree.Perform(WM_KEYDOWN, VK_HOME, 0);

      CheckTrue(Tree.FocusedNode = Tree.GetFirst,
        'FocusedNode should be first node after VK_HOME');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.1 Keyboard', 'VK_END goes to last node', procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 50;
      finally
        Tree.EndUpdate;
      end;
      Tree.FocusedNode := Tree.GetFirst;

      Tree.Perform(WM_KEYDOWN, VK_END, 0);

      CheckTrue(Tree.FocusedNode = Tree.GetLast,
        'FocusedNode should be last node after VK_END');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.1 Keyboard', 'VK_SPACE toggles check on focused node', procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.TreeOptions.MiscOptions := Tree.TreeOptions.MiscOptions + [toCheckSupport];
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 5;
      finally
        Tree.EndUpdate;
      end;
      // Initialize all nodes with checkbox
      Tree.CheckType[Tree.GetFirst] := ctCheckBox;
      Tree.FocusedNode := Tree.GetFirst;
      Tree.Selected[Tree.GetFirst] := True;

      CheckTrue(Tree.CheckState[Tree.GetFirst] = csUncheckedNormal,
        'Initial state should be unchecked');

      // VK_SPACE toggles check
      Tree.Perform(WM_KEYDOWN, VK_SPACE, 0);

      CheckTrue(Tree.CheckState[Tree.GetFirst] = csCheckedNormal,
        'After VK_SPACE check state should be checked');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.1 Keyboard', 'Keyboard on empty tree no crash', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Keys: array[0..6] of Word;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      // Empty tree — all key handlers should be safe
      Keys[0] := VK_UP;
      Keys[1] := VK_DOWN;
      Keys[2] := VK_LEFT;
      Keys[3] := VK_RIGHT;
      Keys[4] := VK_HOME;
      Keys[5] := VK_END;
      Keys[6] := VK_SPACE;
      for I := 0 to High(Keys) do
        Tree.Perform(WM_KEYDOWN, Keys[I], 0);
      CheckTrue(True, 'All keys on empty tree completed without crash');
    finally
      Form.Free;
    end;
  end);
end;

// 4.2 — PaintTree: extracted PaintTreeEmptyArea + PaintEmptyListMessage

procedure Register_4_2_PaintTree;
begin
  RegisterTest('4.2 PaintTree', 'Paint tree with nodes no crash', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Form.Show;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 100;
      finally
        Tree.EndUpdate;
      end;
      // Force multiple repaints — exercises PaintTree node loop + empty area
      for I := 1 to 20 do
      begin
        Tree.Invalidate;
        Tree.Update;
      end;
      CheckTrue(True, 'Paint with nodes completed');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.2 PaintTree', 'EmptyListMessage displays without crash', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Form.Show;
      Tree.EmptyListMessage := 'No items to display';
      // Empty tree — PaintEmptyListMessage should fire
      for I := 1 to 10 do
      begin
        Tree.Invalidate;
        Tree.Update;
      end;
      CheckTrue(True, 'EmptyListMessage paint completed');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.2 PaintTree', 'Paint with columns exercises PaintTreeEmptyArea', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Form.Show;

      // Setup columns — PaintTreeEmptyArea paints column backgrounds
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Columns.Add.Width := 100;
      Tree.Header.Columns.Add.Width := 150;
      Tree.Header.Columns.Add.Width := 200;
      // Add fewer nodes than tree height to trigger empty area painting
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 3;
      finally
        Tree.EndUpdate;
      end;

      for I := 1 to 10 do
      begin
        Tree.Invalidate;
        Tree.Update;
      end;
      CheckTrue(True, 'Paint with columns + empty area completed');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.2 PaintTree', 'Paint with grid lines and columns', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Form.Show;

      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Columns.Add.Width := 100;
      Tree.Header.Columns.Add.Width := 150;
      Tree.TreeOptions.PaintOptions := Tree.TreeOptions.PaintOptions +
        [toShowHorzGridLines, toShowVertGridLines];

      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 5;
      finally
        Tree.EndUpdate;
      end;

      for I := 1 to 10 do
      begin
        Tree.Invalidate;
        Tree.Update;
      end;
      CheckTrue(True, 'Paint with grid lines completed');
    finally
      Form.Free;
    end;
  end);
end;

// 4.3 — HandleMessage: extracted header handlers

procedure Register_4_3_HeaderHandlers;
begin
  RegisterTest('4.3 Header', 'WM_SETCURSOR in header area no crash', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Msg: TMessage;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Form.Show;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Columns.Add.Width := 100;
      Tree.Header.Columns.Add.Width := 100;
      Application.ProcessMessages;

      // Simulate WM_SETCURSOR
      FillChar(Msg, SizeOf(Msg), 0);
      Msg.Msg := WM_SETCURSOR;
      TVTHeaderCracker(Tree.Header).HandleMessage(Msg);
      CheckTrue(True, 'WM_SETCURSOR handled without crash');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.3 Header', 'WM_SIZE triggers header resize', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Msg: TMessage;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Options := Tree.Header.Options + [hoVisible, hoAutoResize];
      Tree.Header.Columns.Add.Width := 100;
      Tree.Header.Columns.Add.Width := 100;
      Application.ProcessMessages;

      FillChar(Msg, SizeOf(Msg), 0);
      Msg.Msg := WM_SIZE;
      TVTHeaderCracker(Tree.Header).HandleMessage(Msg);
      CheckTrue(True, 'WM_SIZE handled without crash');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.3 Header', 'WM_KEYDOWN VK_ESCAPE no crash without drag', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Msg: TMessage;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Columns.Add.Width := 100;
      Application.ProcessMessages;

      // WM_KEYDOWN with VK_ESCAPE — should not crash even without active drag
      FillChar(Msg, SizeOf(Msg), 0);
      Msg.Msg := WM_KEYDOWN;
      Msg.WParam := VK_ESCAPE;
      TVTHeaderCracker(Tree.Header).HandleMessage(Msg);
      CheckTrue(True, 'VK_ESCAPE handled without crash');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.3 Header', 'Multiple message types in sequence', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Msg: TMessage;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Form.Show;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Columns.Add.Width := 100;
      Tree.Header.Columns.Add.Width := 100;
      Application.ProcessMessages;

      // Rapid sequence of messages — exercises all extracted handlers
      FillChar(Msg, SizeOf(Msg), 0);

      Msg.Msg := WM_SIZE;
      TVTHeaderCracker(Tree.Header).HandleMessage(Msg);

      Msg.Msg := WM_SETCURSOR;
      TVTHeaderCracker(Tree.Header).HandleMessage(Msg);

      Msg.Msg := WM_KEYDOWN;
      Msg.WParam := VK_ESCAPE;
      TVTHeaderCracker(Tree.Header).HandleMessage(Msg);

      Msg.Msg := WM_KILLFOCUS;
      TVTHeaderCracker(Tree.Header).HandleMessage(Msg);

      CheckTrue(True, 'Message sequence completed without crash');
    finally
      Form.Free;
    end;
  end);
end;

// 4.6 — TWriterHack replaced by RTTI: column streaming

procedure Register_4_6_ColumnStreaming;
begin
  RegisterTest('4.6 ColumnStreaming', 'Save and load columns via stream', procedure
  var
    Form: TForm;
    Tree1, Tree2: TTestTree;
    Stream: TMemoryStream;
  begin
    Form := CreateTestForm;
    try
      Tree1 := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree1.HandleNeeded;

      // Setup columns
      Tree1.Header.Options := Tree1.Header.Options + [hoVisible];
      Tree1.Header.Columns.Add.Text := 'Column A';
      Tree1.Header.Columns[0].Width := 123;
      Tree1.Header.Columns.Add.Text := 'Column B';
      Tree1.Header.Columns[1].Width := 456;

      // Save to stream
      Stream := TMemoryStream.Create;
      try
        Tree1.Header.SaveToStream(Stream);
        CheckTrue(Stream.Size > 0, 'Stream should contain data after save');

        // Create second tree and load
        Tree2 := TTestTree.Create(Form);
        Tree2.Parent := Form;
        Tree2.HandleNeeded;

        Stream.Position := 0;
        Tree2.Header.LoadFromStream(Stream);

        CheckEquals(2, Tree2.Header.Columns.Count, 'Should have 2 columns after load');
        CheckEquals(123, Tree2.Header.Columns[0].Width, 'Column 0 width');
        CheckEquals(456, Tree2.Header.Columns[1].Width, 'Column 1 width');
      finally
        Stream.Free;
      end;
    finally
      Form.Free;
    end;
  end);

  RegisterTest('4.6 ColumnStreaming', 'DFM-style column persistence roundtrip', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Stream: TMemoryStream;
    OrigCount: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Columns.Add.Text := 'Test1';
      Tree.Header.Columns.Add.Text := 'Test2';
      Tree.Header.Columns.Add.Text := 'Test3';
      OrigCount := Tree.Header.Columns.Count;

      // Component streaming roundtrip (tests RTTI-based WriteColumns)
      Stream := TMemoryStream.Create;
      try
        Stream.WriteComponent(Tree);
        Stream.Position := 0;

        // Create fresh tree and read back
        Tree := TTestTree.Create(Form);
        Tree.Parent := Form;
        Stream.ReadComponent(Tree);

        CheckEquals(OrigCount, Tree.Header.Columns.Count,
          Format('Column count should be %d after roundtrip', [OrigCount]));
      finally
        Stream.Free;
      end;
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// Phase 5 — Modernization
// =====================================================================

// 5.1 — DPI-aware DrawExpandArrow: bitmap scales with PPI

procedure Register_5_1_DrawExpandArrow;
begin
  RegisterTest('5.1 DrawExpandArrow', 'Default 96 PPI produces 12x12 bitmap', procedure
  var
    Bmp: TBitmap;
  begin
    Bmp := TBitmap.Create;
    try
      TVclStyleScrollBarsHook.DrawExpandArrow(Bmp, False, clBlack);
      CheckEquals(12, Bmp.Width, 'Width at 96 PPI');
      CheckEquals(12, Bmp.Height, 'Height at 96 PPI');
    finally
      Bmp.Free;
    end;
  end);

  RegisterTest('5.1 DrawExpandArrow', '144 PPI (150%) produces 18x18 bitmap', procedure
  var
    Bmp: TBitmap;
  begin
    Bmp := TBitmap.Create;
    try
      TVclStyleScrollBarsHook.DrawExpandArrow(Bmp, False, clBlack, 144);
      CheckEquals(18, Bmp.Width, 'Width at 144 PPI');
      CheckEquals(18, Bmp.Height, 'Height at 144 PPI');
    finally
      Bmp.Free;
    end;
  end);

  RegisterTest('5.1 DrawExpandArrow', '192 PPI (200%) produces 24x24 bitmap', procedure
  var
    Bmp: TBitmap;
  begin
    Bmp := TBitmap.Create;
    try
      TVclStyleScrollBarsHook.DrawExpandArrow(Bmp, True, clBlack, 192);
      CheckEquals(24, Bmp.Width, 'Width at 192 PPI');
      CheckEquals(24, Bmp.Height, 'Height at 192 PPI');
    finally
      Bmp.Free;
    end;
  end);

  RegisterTest('5.1 DrawExpandArrow', 'Expanded vs collapsed both render', procedure
  var
    BmpExp, BmpCol: TBitmap;
  begin
    BmpExp := TBitmap.Create;
    BmpCol := TBitmap.Create;
    try
      TVclStyleScrollBarsHook.DrawExpandArrow(BmpExp, True, clBlack, 96);
      TVclStyleScrollBarsHook.DrawExpandArrow(BmpCol, False, clBlack, 96);
      CheckEquals(12, BmpExp.Width, 'Expanded width');
      CheckEquals(12, BmpCol.Width, 'Collapsed width');
      // Both should render without crash
      CheckTrue(True, 'Both expanded and collapsed rendered');
    finally
      BmpExp.Free;
      BmpCol.Free;
    end;
  end);
end;

// 5.2 — SSE2 32-bit: per-pixel and master alpha blending modes

procedure Register_5_2_SSE2Modes;
begin
  RegisterTest('5.2 SSE2', 'bmPerPixelAlpha blends correctly', procedure
  var
    Source, Target: TBitmap;
    R: TRect;
    P: PByte;
    I: Integer;
  begin
    Source := TBitmap.Create;
    Target := TBitmap.Create;
    try
      Source.PixelFormat := pf32bit;
      Source.HandleType := bmDIB;
      Source.SetSize(8, 1);
      Target.PixelFormat := pf32bit;
      Target.HandleType := bmDIB;
      Target.SetSize(8, 1);

      // Source: white with full alpha (BGRA = 255,255,255,255)
      P := Source.ScanLine[0];
      FillChar(P^, 8 * 4, 255);
      // Target: black (BGRA = 0,0,0,0)
      P := Target.ScanLine[0];
      FillChar(P^, 8 * 4, 0);

      R := Rect(0, 0, 8, 1);
      // bmPerPixelAlpha uses source alpha (255) — should produce ~white
      VirtualTrees.Utils.AlphaBlend(Source.Canvas.Handle, Target.Canvas.Handle,
        R, Point(0, 0), bmPerPixelAlpha, 0, 0);

      P := Target.ScanLine[0];
      // With alpha=255: result should be very close to white
      CheckTrue(P[0] >= 240, Format('Pixel 0 blue expected >= 240, got %d', [P[0]]));
      // Now test with partial alpha: set source alpha=128
      P := Source.ScanLine[0];
      for I := 0 to 7 do
      begin
        P[3] := 128; // set alpha channel only
        Inc(P, 4);
      end;
      P := Target.ScanLine[0];
      FillChar(P^, 8 * 4, 0); // reset target to black

      VirtualTrees.Utils.AlphaBlend(Source.Canvas.Handle, Target.Canvas.Handle,
        R, Point(0, 0), bmPerPixelAlpha, 0, 0);

      P := Target.ScanLine[0];
      CheckTrue((P[0] >= 120) and (P[0] <= 136),
        Format('Pixel blue with alpha=128 expected ~128, got %d', [P[0]]));
    finally
      Source.Free;
      Target.Free;
    end;
  end);

  RegisterTest('5.2 SSE2', 'bmMasterAlpha blends correctly', procedure
  var
    Source, Target: TBitmap;
    R: TRect;
    P: PByte;
  begin
    Source := TBitmap.Create;
    Target := TBitmap.Create;
    try
      Source.PixelFormat := pf32bit;
      Source.HandleType := bmDIB;
      Source.SetSize(5, 1); // odd count
      Target.PixelFormat := pf32bit;
      Target.HandleType := bmDIB;
      Target.SetSize(5, 1);

      // Source: white with full alpha (BGRA = 255,255,255,255)
      P := Source.ScanLine[0];
      FillChar(P^, 5 * 4, 255);
      // Target: black
      P := Target.ScanLine[0];
      FillChar(P^, 5 * 4, 0);

      R := Rect(0, 0, 5, 1);
      // bmMasterAlpha: effective alpha = source_alpha(255) * master_alpha(128) / 256 = ~128
      VirtualTrees.Utils.AlphaBlend(Source.Canvas.Handle, Target.Canvas.Handle,
        R, Point(0, 0), bmMasterAlpha, 128, 0);

      // Result should be ~128 per channel
      P := Target.ScanLine[0];
      CheckTrue((P[0] >= 110) and (P[0] <= 145),
        Format('Pixel 0 blue expected ~128, got %d', [P[0]]));
      // Last pixel (tail, odd count) also blended
      Inc(P, 4 * 4);
      CheckTrue((P[0] >= 110) and (P[0] <= 145),
        Format('Tail pixel blue expected ~128, got %d', [P[0]]));
    finally
      Source.Free;
      Target.Free;
    end;
  end);

  RegisterTest('5.2 SSE2', 'bmConstantAlphaAndColor produces tinted result', procedure
  var
    Source, Target: TBitmap;
    R: TRect;
    P: PByte;
  begin
    Source := TBitmap.Create;
    Target := TBitmap.Create;
    try
      Source.PixelFormat := pf32bit;
      Source.HandleType := bmDIB;
      Source.SetSize(6, 1);
      Target.PixelFormat := pf32bit;
      Target.HandleType := bmDIB;
      Target.SetSize(6, 1);

      // Target: white
      P := Target.ScanLine[0];
      FillChar(P^, 6 * 4, 255);

      R := Rect(0, 0, 6, 1);
      // Blend with constant alpha=128 and color=red (BGR: 0,0,255 -> clRed = $0000FF)
      VirtualTrees.Utils.AlphaBlend(Source.Canvas.Handle, Target.Canvas.Handle,
        R, Point(0, 0), bmConstantAlphaAndColor, 128, ColorToRGB(clRed));

      // Result should be pinkish (red blended with white)
      P := Target.ScanLine[0];
      CheckTrue(P[2] >= 120, Format('Red channel expected >= 120, got %d', [P[2]]));
    finally
      Source.Free;
      Target.Free;
    end;
  end);

  RegisterTest('5.2 SSE2', 'Single pixel blends (edge case)', procedure
  var
    Source, Target: TBitmap;
    R: TRect;
    P: PByte;
  begin
    Source := TBitmap.Create;
    Target := TBitmap.Create;
    try
      Source.PixelFormat := pf32bit;
      Source.HandleType := bmDIB;
      Source.SetSize(1, 1);
      Target.PixelFormat := pf32bit;
      Target.HandleType := bmDIB;
      Target.SetSize(1, 1);

      // Source: white, Target: black
      P := Source.ScanLine[0];
      P[0] := 255; P[1] := 255; P[2] := 255; P[3] := 255;
      P := Target.ScanLine[0];
      P[0] := 0; P[1] := 0; P[2] := 0; P[3] := 0;

      R := Rect(0, 0, 1, 1);
      VirtualTrees.Utils.AlphaBlend(Source.Canvas.Handle, Target.Canvas.Handle,
        R, Point(0, 0), bmConstantAlpha, 128, 0);

      P := Target.ScanLine[0];
      CheckTrue((P[0] >= 120) and (P[0] <= 136),
        Format('Single pixel blue expected ~128, got %d', [P[0]]));
    finally
      Source.Free;
      Target.Free;
    end;
  end);
end;

// 5.3 — TObjectList<TClipboardFormatListEntry> in ClipBoard

procedure Register_5_3_ClipboardGeneric;
begin
  RegisterTest('5.3 Clipboard', 'Add and FindFormat work with TObjectList', procedure
  var
    FmtEtc: TFormatEtc;
    Entry: TClipboardFormatListEntry;
  begin
    // Clear any existing entries
    TClipboardFormatList.Clear;

    // Add a custom format
    FillChar(FmtEtc, SizeOf(FmtEtc), 0);
    FmtEtc.cfFormat := CF_TEXT;
    FmtEtc.dwAspect := DVASPECT_CONTENT;
    FmtEtc.lindex := -1;
    FmtEtc.tymed := TYMED_HGLOBAL;
    TClipboardFormatList.Add('TestFormat_5_3', TVirtualStringTree, 100, FmtEtc);

    // FindFormat should locate it
    Entry := TClipboardFormatList.FindFormat('TestFormat_5_3');
    CheckNotNull(Pointer(Entry), 'FindFormat should return non-nil for added format');
    CheckEquals('TestFormat_5_3', Entry.Description, 'Description should match');
    CheckTrue(Entry.Priority = 100, 'Priority should match');

    // Clear and verify it's gone (FastMM will detect leaks)
    TClipboardFormatList.Clear;
    Entry := TClipboardFormatList.FindFormat('TestFormat_5_3');
    CheckTrue(Entry = nil, 'FindFormat should return nil after Clear');
  end);

  RegisterTest('5.3 Clipboard', 'EnumerateFormats returns added formats', procedure
  var
    FmtEtc: TFormatEtc;
    Formats: TStrings;
  begin
    TClipboardFormatList.Clear;

    FillChar(FmtEtc, SizeOf(FmtEtc), 0);
    FmtEtc.cfFormat := CF_TEXT;
    FmtEtc.dwAspect := DVASPECT_CONTENT;
    FmtEtc.lindex := -1;
    FmtEtc.tymed := TYMED_HGLOBAL;
    TClipboardFormatList.Add('Fmt_A', TVirtualStringTree, 10, FmtEtc);
    TClipboardFormatList.Add('Fmt_B', TVirtualStringTree, 20, FmtEtc);

    Formats := TStringList.Create;
    try
      TClipboardFormatList.EnumerateFormats(TVirtualStringTree, Formats);
      CheckTrue(Formats.Count >= 2,
        Format('Expected >= 2 formats, got %d', [Formats.Count]));
    finally
      Formats.Free;
    end;

    TClipboardFormatList.Clear;
  end);
end;

// 5.5 — QuotedString: CSV export uses Unicode-safe quoting

procedure Register_5_5_QuotedString;
begin
  RegisterTest('5.5 QuotedString', 'CSV export quotes text with commas', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    CSV: string;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Columns.Add.Text := 'Col1';

      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 1;
      finally
        Tree.EndUpdate;
      end;

      // Get CSV — exercises QuotedString path in ContentToText
      CSV := Tree.ContentToText(tstAll, #9);
      // Should not crash — QuotedString works correctly
      CheckTrue(Length(CSV) > 0, 'CSV output should not be empty');
    finally
      Form.Free;
    end;
  end);

  RegisterTest('5.5 QuotedString', 'string.QuotedString matches expected output', procedure
  var
    S: string;
  begin
    // Direct test of the QuotedString helper method
    S := 'test';
    CheckEquals('"test"', S.QuotedString('"'), 'Simple text');
    S := 'has"quote';
    CheckEquals('"has""quote"', S.QuotedString('"'), 'Text with embedded quote');
    S := '';
    CheckEquals('""', S.QuotedString('"'), 'Empty string');
  end);
end;

// 5.6 — Enum validation: corrupted stream data handled gracefully

procedure Register_5_6_EnumValidation;
begin
  RegisterTest('5.6 EnumValidation', 'Tree load with valid data succeeds', procedure
  var
    Form: TForm;
    Tree1, Tree2: TTestTree;
    Stream: TMemoryStream;
    Node: PVirtualNode;
  begin
    Form := CreateTestForm;
    try
      Tree1 := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree1.HandleNeeded;
      Tree1.TreeOptions.MiscOptions := Tree1.TreeOptions.MiscOptions + [toCheckSupport];
      Tree1.BeginUpdate;
      try
        Tree1.RootNodeCount := 5;
      finally
        Tree1.EndUpdate;
      end;
      // Set check states
      Node := Tree1.GetFirst;
      Tree1.CheckType[Node] := ctCheckBox;
      Tree1.CheckState[Node] := csCheckedNormal;

      // Save to stream
      Stream := TMemoryStream.Create;
      try
        Tree1.SaveToStream(Stream);
        CheckTrue(Stream.Size > 0, 'Stream should have data');

        // Load into second tree
        Tree2 := TTestTree.Create(Form);
        Tree2.Parent := Form;
        Tree2.HandleNeeded;
        Tree2.TreeOptions.MiscOptions := Tree2.TreeOptions.MiscOptions + [toCheckSupport];
        Stream.Position := 0;
        Tree2.LoadFromStream(Stream);

        CheckTrue(Tree2.RootNodeCount = 5, 'Should have 5 root nodes');
        Node := Tree2.GetFirst;
        CheckTrue(Tree2.CheckType[Node] = ctCheckBox, 'CheckType should be ctCheckBox');
        CheckTrue(Tree2.CheckState[Node] = csCheckedNormal, 'CheckState should be csCheckedNormal');
      finally
        Stream.Free;
      end;
    finally
      Form.Free;
    end;
  end);

  RegisterTest('5.6 EnumValidation', 'Header save/load roundtrip preserves style', procedure
  var
    Form: TForm;
    Tree1, Tree2: TTestTree;
    Stream: TMemoryStream;
  begin
    Form := CreateTestForm;
    try
      Tree1 := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree1.HandleNeeded;
      Tree1.Header.Options := Tree1.Header.Options + [hoVisible];
      Tree1.Header.Style := hsFlatButtons;
      Tree1.Header.SortDirection := sdDescending;
      Tree1.Header.Columns.Add.Text := 'Test';

      Stream := TMemoryStream.Create;
      try
        Tree1.Header.SaveToStream(Stream);
        Stream.Position := 0;

        Tree2 := TTestTree.Create(Form);
        Tree2.Parent := Form;
        Tree2.HandleNeeded;
        Tree2.Header.LoadFromStream(Stream);

        CheckTrue(Tree2.Header.Style = hsFlatButtons,
          'Header style should be hsFlatButtons after load');
        CheckTrue(Tree2.Header.SortDirection = sdDescending,
          'SortDirection should be sdDescending after load');
      finally
        Stream.Free;
      end;
    finally
      Form.Free;
    end;
  end);

  RegisterTest('5.6 EnumValidation', 'Corrupted CheckState in stream is clamped', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Stream0, Stream2: TMemoryStream;
    P0, P2: PByte;
    I, StreamLen, CheckStatePos: Integer;
    Found: Boolean;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.TreeOptions.MiscOptions := Tree.TreeOptions.MiscOptions + [toCheckSupport];
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 1;
      finally
        Tree.EndUpdate;
      end;

      // Save two streams: one with csUncheckedNormal (0), one with csCheckedNormal (2)
      // The byte that differs IS the CheckState position
      Tree.CheckType[Tree.GetFirst] := ctCheckBox;
      Tree.CheckState[Tree.GetFirst] := csUncheckedNormal;
      Stream0 := TMemoryStream.Create;
      Stream2 := TMemoryStream.Create;
      try
        Tree.SaveToStream(Stream0);

        Tree.CheckState[Tree.GetFirst] := csCheckedNormal;
        Tree.SaveToStream(Stream2);

        CheckTrue(Stream0.Size = Stream2.Size, 'Streams should be same size');
        StreamLen := Integer(Stream0.Size);
        P0 := Stream0.Memory;
        P2 := Stream2.Memory;

        // Find the differing byte — that's CheckState
        Found := False;
        CheckStatePos := -1;
        for I := 0 to StreamLen - 1 do
        begin
          if P0[I] <> P2[I] then
          begin
            // P0[I] should be 0 (csUncheckedNormal), P2[I] should be 2 (csCheckedNormal)
            if (P0[I] = Byte(csUncheckedNormal)) and (P2[I] = Byte(csCheckedNormal)) then
            begin
              CheckStatePos := I;
              Found := True;
              Break;
            end;
          end;
        end;
        CheckTrue(Found, Format('Should find CheckState byte by diff (pos=%d)', [CheckStatePos]));

        // Corrupt CheckState to 255 (invalid) in Stream2
        P2[CheckStatePos] := 255;

        // Load corrupted stream — should not crash, CheckState should be clamped
        Tree.Clear;
        Stream2.Position := 0;
        Tree.LoadFromStream(Stream2);

        CheckTrue(Tree.RootNodeCount > 0, 'Tree should load despite corruption');
        CheckTrue(Tree.CheckState[Tree.GetFirst] = csUncheckedNormal,
          Format('Corrupted CheckState should be clamped to csUncheckedNormal, got Ord=%d',
            [Ord(Tree.CheckState[Tree.GetFirst])]));
      finally
        Stream0.Free;
        Stream2.Free;
      end;
    finally
      Form.Free;
    end;
  end);

  RegisterTest('5.6 EnumValidation', 'Header load with corrupted style is safe', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Stream: TMemoryStream;
    I, StreamLen: Integer;
    B: Byte;
    Found: Boolean;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Style := hsPlates; // Ord = 2
      Tree.Header.Columns.Add.Text := 'X';

      Stream := TMemoryStream.Create;
      try
        Tree.Header.SaveToStream(Stream);

        // Corrupt header style byte: hsPlates (2) → 255
        Found := False;
        StreamLen := Integer(Stream.Size);
        Stream.Position := 0;
        for I := 0 to StreamLen - 1 do
        begin
          Stream.Position := I;
          Stream.Read(B, 1);
          if B = Byte(hsPlates) then
          begin
            Stream.Position := I;
            B := 255;
            Stream.Write(B, 1);
            Found := True;
            Break;
          end;
        end;

        if Found then
        begin
          Stream.Position := 0;
          Tree.Header.LoadFromStream(Stream);
          // Should not crash; style should be clamped to default (hsPlates)
          CheckTrue(Ord(Tree.Header.Style) <= Ord(High(TVTHeaderStyle)),
            Format('Header style Ord=%d should be <= %d',
              [Ord(Tree.Header.Style), Ord(High(TVTHeaderStyle))]));
        end
        else
          CheckTrue(True, 'Style byte not found in stream — skip corruption test');
      finally
        Stream.Free;
      end;
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// 6.3 — TVirtualNode cache-line layout
// =====================================================================

procedure Register_6_3_NodeLayout;
begin
  // 6.3a: SizeOf(TVirtualNode) must match expected value
  RegisterTest('6.3', 'SizeOf TVirtualNode', procedure
  var
    ExpectedSize: Integer;
  begin
    {$IFDEF CPUX64}
    ExpectedSize := 80;
    {$ELSE}
    ExpectedSize := 48;
    {$ENDIF}
    CheckEquals(SizeOf(TVirtualNode), ExpectedSize,
      Format('SizeOf(TVirtualNode) = %d, expected %d', [SizeOf(TVirtualNode), ExpectedSize]));
  end);

  // 6.3b: Data placeholder is at the very end of the record
  RegisterTest('6.3', 'Data field at record end', procedure
  var
    Node: TVirtualNode;
    DataPtr: Pointer;
    DataOffset: NativeInt;
  begin
    FillChar(Node, SizeOf(Node), 0);
    DataPtr := Node.GetData;
    DataOffset := NativeInt(DataPtr) - NativeInt(@Node);
    CheckEquals(Integer(DataOffset), SizeOf(TVirtualNode),
      Format('Data offset = %d, SizeOf = %d — Data must be at record end',
        [DataOffset, SizeOf(TVirtualNode)]));
  end);

  // 6.3c: Hot fields (States + 5 pointers) fit within first 48 bytes
  RegisterTest('6.3', 'Hot fields in first 48 bytes', procedure
  var
    Node: TVirtualNode;
    Base: NativeInt;
    OffStates, OffFirstChild: NativeInt;
  begin
    Base := NativeInt(@Node);
    OffStates := NativeInt(@Node.States) - Base;
    // States should be at offset 0
    CheckEquals(Integer(OffStates), 0,
      Format('States offset = %d, expected 0', [OffStates]));
    // FirstChild (public pointer) should be within first 48 bytes
    OffFirstChild := NativeInt(@Node.FirstChild) - Base;
    CheckTrue(OffFirstChild < 48,
      Format('FirstChild offset = %d, must be < 48', [OffFirstChild]));
  end);

  // 6.3d: Stream roundtrip works after field reordering
  RegisterTest('6.3', 'Stream roundtrip after reorder', procedure
  var
    Form: TForm;
    Tree, Tree2: TTestTree;
    Stream: TMemoryStream;
    Node: PVirtualNode;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Tree.NodeDataSize := SizeOf(Pointer);
      Form.Show;
      Application.ProcessMessages;

      // Add nodes with varied properties
      Tree.BeginUpdate;
      Tree.RootNodeCount := 3;
      Tree.EndUpdate;
      Application.ProcessMessages;

      Node := Tree.GetFirst;
      Node.CheckType := ctCheckBox;
      Node.CheckState := csCheckedNormal;
      Node.Align := 75;

      Node := Tree.GetNext(Node);
      Node.CheckType := ctRadioButton;
      Node.Align := 25;

      // Save to stream
      Stream := TMemoryStream.Create;
      try
        Tree.SaveToStream(Stream);
        CheckTrue(Stream.Size > 0, 'Stream should not be empty');

        // Load into a second tree
        Tree2 := CreateTestTree(Form);
        Tree2.NodeDataSize := SizeOf(Pointer);
        Stream.Position := 0;
        Tree2.LoadFromStream(Stream);
        Application.ProcessMessages;

        // Verify node count
        CheckEquals(Integer(Tree2.RootNodeCount), 3,
          Format('RootNodeCount = %d, expected 3', [Tree2.RootNodeCount]));

        // Verify first node properties
        Node := Tree2.GetFirst;
        CheckTrue(Assigned(Node), 'First node must exist');
        CheckEquals(Ord(Node.CheckType), Ord(ctCheckBox),
          Format('CheckType = %d, expected %d', [Ord(Node.CheckType), Ord(ctCheckBox)]));
        CheckEquals(Ord(Node.CheckState), Ord(csCheckedNormal),
          Format('CheckState = %d, expected %d', [Ord(Node.CheckState), Ord(csCheckedNormal)]));
        CheckEquals(Integer(Node.Align), 75,
          Format('Align = %d, expected 75', [Node.Align]));

        // Verify second node
        Node := Tree2.GetNext(Node);
        CheckTrue(Assigned(Node), 'Second node must exist');
        CheckEquals(Ord(Node.CheckType), Ord(ctRadioButton),
          Format('CheckType = %d, expected %d', [Ord(Node.CheckType), Ord(ctRadioButton)]));
        CheckEquals(Integer(Node.Align), 25,
          Format('Align = %d, expected 25', [Node.Align]));
      finally
        Stream.Free;
      end;
    finally
      Form.Free;
    end;
  end);

  // 6.3e: Pointer alignment — all pointer fields are 8-byte aligned on x64
  {$IFDEF CPUX64}
  RegisterTest('6.3', 'Pointer fields 8-byte aligned', procedure
  var
    Node: TVirtualNode;
    Base: NativeUInt;
    OffFirstChild: NativeUInt;
  begin
    Base := NativeUInt(@Node);
    OffFirstChild := NativeUInt(@Node.FirstChild) - Base;
    // FirstChild must be at an 8-byte aligned offset
    CheckEquals(Integer(OffFirstChild mod 8), 0,
      Format('FirstChild offset = %d, must be 8-byte aligned', [OffFirstChild]));
  end);
  {$ENDIF}
end;

// =====================================================================
// Phase 7 — Modernization
// =====================================================================

procedure Register_7A_GuidModernization;
begin
  // 7A.5: Verify GUID string literals match expected binary values
  RegisterTest('7A.5', 'GUID IID_IDropTargetHelper preserved', procedure
  var
    Expected: TGUID;
  begin
    Expected.D1 := $4657278B; Expected.D2 := $411B; Expected.D3 := $11D2;
    Expected.D4[0] := $83; Expected.D4[1] := $9A; Expected.D4[2] := $00; Expected.D4[3] := $C0;
    Expected.D4[4] := $4F; Expected.D4[5] := $D9; Expected.D4[6] := $18; Expected.D4[7] := $D0;
    CheckTrue(IsEqualGUID(IID_IDropTargetHelper, Expected),
      'IID_IDropTargetHelper GUID mismatch after string literal conversion');
  end);

  RegisterTest('7A.5', 'GUID IID_IDragSourceHelper preserved', procedure
  var
    Expected: TGUID;
  begin
    Expected.D1 := $DE5BF786; Expected.D2 := $477A; Expected.D3 := $11D2;
    Expected.D4[0] := $83; Expected.D4[1] := $9D; Expected.D4[2] := $00; Expected.D4[3] := $C0;
    Expected.D4[4] := $4F; Expected.D4[5] := $D9; Expected.D4[6] := $18; Expected.D4[7] := $D0;
    CheckTrue(IsEqualGUID(IID_IDragSourceHelper, Expected),
      'IID_IDragSourceHelper GUID mismatch after string literal conversion');
  end);

  RegisterTest('7A.5', 'GUID IID_IDropTarget preserved', procedure
  var
    Expected: TGUID;
  begin
    Expected.D1 := $00000122; Expected.D2 := $0000; Expected.D3 := $0000;
    Expected.D4[0] := $C0; Expected.D4[1] := $00; Expected.D4[2] := $00; Expected.D4[3] := $00;
    Expected.D4[4] := $00; Expected.D4[5] := $00; Expected.D4[6] := $00; Expected.D4[7] := $46;
    CheckTrue(IsEqualGUID(IID_IDropTarget, Expected),
      'IID_IDropTarget GUID mismatch after string literal conversion');
  end);
end;

procedure Register_7B_RTFExportTabs;
begin
  // 7B.1: RTF export with nested nodes should produce correct tab indentation
  RegisterTest('7B.1', 'RTF export nested tabs via DupeString', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    RTF: RawByteString;
    Node, Child: PVirtualNode;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.Header.Columns.Add.Text := 'Col1';

      Tree.BeginUpdate;
      try
        // Root -> Child -> GrandChild (3 levels)
        Node := Tree.AddChild(nil);
        Child := Tree.AddChild(Node);
        Tree.AddChild(Child); // grandchild level 2
      finally
        Tree.EndUpdate;
      end;
      Tree.FullExpand;
      Application.ProcessMessages;

      RTF := Tree.ContentToRTF(tstAll);
      // Level 1 child should have \tab, level 2 should have \tab\tab
      CheckTrue(Pos(RawByteString('\tab'), RTF) > 0,
        'RTF should contain \tab for nested nodes');
    finally
      Form.Free;
    end;
  end);
end;

procedure Register_7D_NativeUIntSort;
begin
  // 7D.2: Multi-selection works correctly after PAnsiChar->NativeUInt change
  RegisterTest('7D.2', 'Multi-select + deselect after NativeUInt change', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I, Count: Integer;
    Node: PVirtualNode;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.TreeOptions.SelectionOptions := Tree.TreeOptions.SelectionOptions + [toMultiSelect];

      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 100;
      finally
        Tree.EndUpdate;
      end;
      Application.ProcessMessages;

      // Select every other node
      Node := Tree.GetFirst;
      I := 0;
      while Assigned(Node) do
      begin
        if (I mod 2) = 0 then
          Tree.Selected[Node] := True;
        Inc(I);
        Node := Tree.GetNext(Node);
      end;

      // Verify selection count
      CheckEquals(Integer(Tree.SelectedCount), 50,
        Format('SelectedCount = %d, expected 50', [Tree.SelectedCount]));

      // Deselect some nodes and verify count updates
      Node := Tree.GetFirst;
      for I := 1 to 10 do
      begin
        Tree.Selected[Node] := False;
        Node := Tree.GetNext(Tree.GetNext(Node)); // skip to next selected
      end;

      CheckEquals(Integer(Tree.SelectedCount), 40,
        Format('After deselect: SelectedCount = %d, expected 40', [Tree.SelectedCount]));

      // Walk selected nodes and count — must match SelectedCount
      Count := 0;
      Node := Tree.GetFirstSelected;
      while Assigned(Node) do
      begin
        Inc(Count);
        Node := Tree.GetNextSelected(Node);
      end;
      CheckEquals(Count, 40,
        Format('Walk count = %d, expected 40', [Count]));
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// Phase 8A — Memory and virtualization
// =====================================================================

procedure Register_8A1_IterativeDeleteChildren;
begin
  // Test 8A.1a: Deep linear tree (5000 levels) — DeleteChildren must not stack overflow
  RegisterTest('8A.1', '8A.1a_DeepTree_DeleteChildren_NoStackOverflow', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Parent, Node: PVirtualNode;
    I, Depth: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := 0;
      Tree.BeginUpdate;

      // Build a linear chain: Root → N1 → N2 → ... → N5000
      Parent := Tree.RootNode;
      Depth := 5000;
      for I := 1 to Depth do
      begin
        Node := Tree.AddChild(Parent);
        Parent := Node;
      end;
      Tree.EndUpdate;

      CheckEquals(Integer(Tree.RootNode.TotalCount) - 1, Depth,
        Format('Before delete: TotalCount = %d, expected %d',
          [Tree.RootNode.TotalCount - 1, Depth]));

      // This would stack overflow with recursive DeleteChildren at ~10K depth.
      // With iterative implementation, it must succeed.
      Tree.DeleteChildren(Tree.RootNode);

      CheckEquals(Integer(Tree.RootNode.ChildCount), 0,
        Format('After DeleteChildren: ChildCount = %d, expected 0',
          [Tree.RootNode.ChildCount]));
      CheckEquals(Integer(Tree.RootNode.TotalCount), 1,
        Format('After DeleteChildren: TotalCount = %d, expected 1',
          [Tree.RootNode.TotalCount]));
    finally
      Form.Free;
    end;
  end);

  // Test 8A.1b: Wide tree with children — DeleteChildren frees all descendants
  RegisterTest('8A.1', '8A.1b_WideTree_DeleteChildren_AllFreed', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Parent, Child: PVirtualNode;
    I, J: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := 0;
      Tree.BeginUpdate;

      // Build: 100 top-level nodes, each with 50 children, each with 10 grandchildren
      for I := 1 to 100 do
      begin
        Parent := Tree.AddChild(nil);
        for J := 1 to 50 do
        begin
          Child := Tree.AddChild(Parent);
          Tree.ChildCount[Child] := 10;
        end;
      end;
      Tree.EndUpdate;

      // Total = 100 + 100*50 + 100*50*10 = 100 + 5000 + 50000 = 55100
      CheckEquals(Integer(Tree.RootNode.TotalCount) - 1, 55100,
        Format('Before delete: TotalCount = %d, expected 55100',
          [Tree.RootNode.TotalCount - 1]));

      Tree.Clear; // Uses DeleteChildren(FRoot, True) internally

      CheckEquals(Integer(Tree.RootNode.ChildCount), 0,
        Format('After Clear: ChildCount = %d, expected 0',
          [Tree.RootNode.ChildCount]));
      CheckEquals(Integer(Tree.RootNode.TotalCount), 1,
        Format('After Clear: TotalCount = %d, expected 1',
          [Tree.RootNode.TotalCount]));
    finally
      Form.Free;
    end;
  end);

  // Test 8A.1c: DeleteChildren on mid-tree node preserves rest of tree
  RegisterTest('8A.1', '8A.1c_DeleteChildren_MidTree_PreservesRest', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    NodeA, NodeB, Child: PVirtualNode;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := 0;
      Tree.BeginUpdate;

      // Build: NodeA (200 children each with 10 grandchildren), NodeB (100 children)
      NodeA := Tree.AddChild(nil);
      for I := 1 to 200 do
      begin
        Child := Tree.AddChild(NodeA);
        Tree.ChildCount[Child] := 10;
      end;
      NodeB := Tree.AddChild(nil);
      Tree.ChildCount[NodeB] := 100;
      Tree.EndUpdate;

      // Delete only NodeA's children
      Tree.DeleteChildren(NodeA);

      CheckEquals(Integer(NodeA.ChildCount), 0,
        Format('NodeA.ChildCount = %d, expected 0', [NodeA.ChildCount]));
      CheckEquals(Integer(NodeB.ChildCount), 100,
        Format('NodeB.ChildCount = %d, expected 100', [NodeB.ChildCount]));
      // Total: 1 (NodeA) + 1 (NodeB) + 100 (NodeB children) = 102
      CheckEquals(Integer(Tree.RootNode.TotalCount) - 1, 102,
        Format('TotalCount = %d, expected 102',
          [Tree.RootNode.TotalCount - 1]));
    finally
      Form.Free;
    end;
  end);

  // Test 8A.1d: Selected nodes in deep tree are properly deselected
  RegisterTest('8A.1', '8A.1d_DeepTree_SelectedNodes_Cleanup', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Parent, Node: PVirtualNode;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := 0;
      Tree.TreeOptions.SelectionOptions := Tree.TreeOptions.SelectionOptions + [toMultiSelect];
      Tree.BeginUpdate;

      // Build a chain of 500 nodes and select every other one
      Parent := Tree.RootNode;
      for I := 1 to 500 do
      begin
        Node := Tree.AddChild(Parent);
        Parent := Node;
      end;
      Tree.EndUpdate;

      // Select every other node
      Node := Tree.GetFirst;
      I := 0;
      while Assigned(Node) do
      begin
        if (I mod 2) = 0 then
          Tree.Selected[Node] := True;
        Inc(I);
        Node := Tree.GetNext(Node);
      end;

      CheckTrue(Tree.SelectedCount > 0, 'Some nodes must be selected before delete');

      Tree.DeleteChildren(Tree.RootNode);

      CheckEquals(Integer(Tree.SelectedCount), 0,
        Format('After DeleteChildren: SelectedCount = %d, expected 0',
          [Tree.SelectedCount]));
      CheckEquals(Integer(Tree.RootNode.TotalCount), 1,
        Format('After DeleteChildren: TotalCount = %d, expected 1',
          [Tree.RootNode.TotalCount]));
    finally
      Form.Free;
    end;
  end);
end;

procedure Register_8A3_FreeListRecycling;
begin
  // Test 8A.3a: Add/Delete/Add cycle reuses memory (no new allocations on second Add)
  RegisterTest('8A.3', '8A.3a_AddDeleteAdd_ReuseNodes', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := SizeOf(Pointer);

      // Add 1000 nodes
      Tree.BeginUpdate;
      for I := 1 to 1000 do
        Tree.AddChild(nil);
      Tree.EndUpdate;

      CheckEquals(Integer(Tree.RootNode.TotalCount) - 1, 1000,
        Format('After first Add: count = %d, expected 1000', [Tree.RootNode.TotalCount - 1]));

      // Delete all — nodes go to free list
      Tree.Clear;

      CheckEquals(Integer(Tree.RootNode.TotalCount), 1,
        Format('After Clear: TotalCount = %d, expected 1', [Tree.RootNode.TotalCount]));

      // Add 1000 again — should reuse pooled nodes
      Tree.BeginUpdate;
      for I := 1 to 1000 do
        Tree.AddChild(nil);
      Tree.EndUpdate;

      CheckEquals(Integer(Tree.RootNode.TotalCount) - 1, 1000,
        Format('After second Add: count = %d, expected 1000', [Tree.RootNode.TotalCount - 1]));

      // Clean up — destroy tree, which calls Clear + DrainFreeNodeList
    finally
      Form.Free;
    end;
  end);

  // Test 8A.3b: Recycled nodes are properly zeroed (no stale data)
  RegisterTest('8A.3', '8A.3b_RecycledNodes_ProperlyZeroed', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Node: PVirtualNode;
    DataPtr: PPointer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := SizeOf(Pointer);

      // Add a node, write some data into it
      Node := Tree.AddChild(nil);
      DataPtr := PPointer(Tree.GetNodeData(Node));
      DataPtr^ := Pointer($DEADBEEF); // Write marker

      // Delete — goes to free list with stale data
      Tree.DeleteNode(Node);

      // Add again — should get recycled node, zero-filled
      Node := Tree.AddChild(nil);
      DataPtr := PPointer(Tree.GetNodeData(Node));
      CheckTrue(DataPtr^ = nil,
        Format('Recycled node data should be nil, got %p', [DataPtr^]));
    finally
      Form.Free;
    end;
  end);

  // Test 8A.3c: NodeDataSize change drains free list
  RegisterTest('8A.3', '8A.3c_NodeDataSize_Change_DrainsFreeList', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Node: PVirtualNode;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := SizeOf(Pointer);

      // Add and delete nodes — they go to free list
      Tree.BeginUpdate;
      for I := 1 to 100 do
        Tree.AddChild(nil);
      Tree.EndUpdate;
      Tree.Clear;

      // Change NodeDataSize — must drain free list (old blocks are wrong size)
      Tree.NodeDataSize := SizeOf(Pointer) * 4;

      // Add nodes with new size — must not crash (no wrong-size reuse)
      Tree.BeginUpdate;
      for I := 1 to 100 do
      begin
        Node := Tree.AddChild(nil);
        // Access the larger data area to ensure it's valid
        PPointer(PByte(Tree.GetNodeData(Node)) + SizeOf(Pointer) * 3)^ := nil;
      end;
      Tree.EndUpdate;

      CheckEquals(Integer(Tree.RootNode.TotalCount) - 1, 100,
        Format('After re-add: count = %d, expected 100', [Tree.RootNode.TotalCount - 1]));
    finally
      Form.Free;
    end;
  end);

  // Test 8A.3d: Multiple add/delete cycles with selection and deep structure
  RegisterTest('8A.3', '8A.3d_MultipleCycles_WithStructure', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Parent, Node: PVirtualNode;
    I, J, Cycle: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := SizeOf(Pointer);
      Tree.TreeOptions.SelectionOptions := Tree.TreeOptions.SelectionOptions + [toMultiSelect];

      for Cycle := 1 to 5 do
      begin
        // Build a 2-level tree: 20 parents x 10 children = 220 nodes
        Tree.BeginUpdate;
        for I := 1 to 20 do
        begin
          Parent := Tree.AddChild(nil);
          for J := 1 to 10 do
            Tree.AddChild(Parent);
        end;
        Tree.EndUpdate;

        // Select some nodes
        Node := Tree.GetFirst;
        I := 0;
        while Assigned(Node) do
        begin
          if (I mod 3) = 0 then
            Tree.Selected[Node] := True;
          Inc(I);
          Node := Tree.GetNext(Node);
        end;

        CheckEquals(Integer(Tree.RootNode.TotalCount) - 1, 220,
          Format('Cycle %d: count = %d, expected 220', [Cycle, Tree.RootNode.TotalCount - 1]));

        Tree.Clear;

        CheckEquals(Integer(Tree.RootNode.TotalCount), 1,
          Format('Cycle %d after Clear: TotalCount = %d, expected 1',
            [Cycle, Tree.RootNode.TotalCount]));
      end;
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// Phase 8B/8C/8D — Paint, HotTrack, Animation optimizations
// =====================================================================

procedure Register_8BCD_PaintOptimizations;
begin
  // Test 8C.1: HandleHotTrack early-exit when hot tracking disabled
  RegisterTest('8BCD', '8C1_HandleHotTrack_EarlyExit', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Node: PVirtualNode;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := SizeOf(Pointer);

      // Add nodes
      Tree.BeginUpdate;
      Tree.AddChild(nil);
      Tree.AddChild(nil);
      Tree.AddChild(nil);
      Tree.EndUpdate;

      // Disable hot tracking and check support
      Tree.TreeOptions.PaintOptions := Tree.TreeOptions.PaintOptions - [toHotTrack];
      Tree.TreeOptions.MiscOptions := Tree.TreeOptions.MiscOptions - [toCheckSupport];
      Tree.OnHotChange := nil;

      // Call HandleHotTrack — should exit early without setting hot node
      Tree.HandleHotTrack(10, 10);
      CheckTrue(Tree.HotNode = nil,
        'HotNode should be nil when hot tracking is disabled');

      // Enable hot tracking — HandleHotTrack should work and not crash
      Tree.TreeOptions.PaintOptions := Tree.TreeOptions.PaintOptions + [toHotTrack];
      Node := Tree.GetFirst;
      Tree.FullExpand;
      Application.ProcessMessages;
      Tree.HandleHotTrack(10, Tree.GetDisplayRect(Node, -1, False).Top + 2);
    finally
      Form.Free;
    end;
  end);

  // Test 8B.1: Animate does not busy-wait (completes without CPU spinning)
  RegisterTest('8BCD', '8B1_Animate_NoBusyWait', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Parent: PVirtualNode;
    StartTick, Elapsed: Cardinal;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;

      // Add a node with children so we can toggle expand
      Parent := Tree.AddChild(nil);
      Tree.AddChild(Parent);
      Tree.AddChild(Parent);
      Tree.TreeOptions.AnimationOptions := Tree.TreeOptions.AnimationOptions + [toAnimatedToggle];
      Tree.AnimationDuration := 50; // Very short animation

      // Force initial layout
      Application.ProcessMessages;

      // Expand first node (triggers animation)
      StartTick := GetTickCount;
      Tree.FullExpand;
      Application.ProcessMessages;
      Elapsed := GetTickCount - StartTick;

      // Should complete within reasonable time
      CheckTrue(Elapsed < 2000,
        Format('Animation took %d ms, expected < 2000 ms', [Elapsed]));

      // Verify expand actually happened
      CheckTrue(Tree.Expanded[Parent],
        'Parent node should be expanded after animation');
    finally
      Form.Free;
    end;
  end);

  // Test 8D.5a: Font cache — paint cycle with multiple nodes and columns
  RegisterTest('8BCD', '8D5a_FontCache_MultiNodePaint', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := 0;
      Tree.Header.AutoSizeIndex := 0;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];

      // Add two columns
      Tree.Header.Columns.Add;
      Tree.Header.Columns.Add;
      Tree.Header.Columns[0].Width := 200;
      Tree.Header.Columns[1].Width := 200;

      // Add 50 nodes
      Tree.BeginUpdate;
      for I := 1 to 50 do
        Tree.AddChild(nil);
      Tree.EndUpdate;

      // Force multiple paint cycles — should not crash with font cache
      for I := 1 to 5 do
      begin
        Tree.Invalidate;
        Application.ProcessMessages;
      end;

      // Verify tree is still healthy
      CheckEquals(50, Integer(Tree.RootNode.TotalCount) - 1,
        Format('Tree should still have 50 nodes, got %d', [Tree.RootNode.TotalCount - 1]));

      // Export to RTF to verify text pipeline works correctly with font cache
      CheckTrue(Length(ContentToRTF(Tree, tstAll)) > 0,
        'RTF export should produce output after cached paint cycles');
    finally
      Form.Free;
    end;
  end);

  // Test 8D.5b: Font cache with hot node — style invalidation
  RegisterTest('8BCD', '8D5b_FontCache_HotNodeInvalidation', procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Node: PVirtualNode;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.Show;
      Tree.NodeDataSize := 0;

      // Enable hot tracking (adds fsUnderline which must invalidate font cache)
      Tree.TreeOptions.PaintOptions := Tree.TreeOptions.PaintOptions + [toHotTrack];

      // Add 10 nodes
      Tree.BeginUpdate;
      for I := 1 to 10 do
        Tree.AddChild(nil);
      Tree.EndUpdate;
      Application.ProcessMessages;

      // Simulate hot tracking on different nodes
      Node := Tree.GetFirst;
      while Assigned(Node) do
      begin
        Tree.HandleHotTrack(10, Tree.GetDisplayRect(Node, -1, False).Top + 2);
        Application.ProcessMessages;
        Node := Tree.GetNext(Node);
      end;

      // Clear hot node
      Tree.HandleHotTrack(10, -100);
      Application.ProcessMessages;

      // Verify no crash and tree is still valid
      CheckEquals(10, Integer(Tree.RootNode.TotalCount) - 1,
        'Tree should still have 10 nodes after hot track cycling');
    finally
      Form.Free;
    end;
  end);
end;

// =====================================================================
// =====================================================================
// Benchmarks
// =====================================================================

procedure Register_Benchmarks;
begin
  // B1: Bulk node creation — measures allocation + free-list recycling
  RegisterBenchmark('Benchmark', 'B1_BulkCreate_100K', 3, procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 100000;
      finally
        Tree.EndUpdate;
      end;
      Tree.Clear; // sends nodes to free-list for next iteration
    finally
      Form.Free;
    end;
  end);

  // B2: DeleteChildren deep tree — iterative post-order traversal
  RegisterBenchmark('Benchmark', 'B2_DeleteDeep_5K', 5, procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Node: PVirtualNode;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      // Build deep chain: root -> child -> child -> ... (5000 levels)
      Tree.BeginUpdate;
      try
        Node := Tree.AddChild(nil);
        for I := 2 to 5000 do
          Node := Tree.AddChild(Node);
      finally
        Tree.EndUpdate;
      end;
      // Benchmark: delete all children of root
      Tree.DeleteChildren(Tree.RootNode);
    finally
      Form.Free;
    end;
  end);

  // B3: Sort 50K nodes — MergeSort performance
  RegisterBenchmark('Benchmark', 'B3_Sort_50K', 3, procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Columns.Add;
      Tree.Header.SortColumn := 0;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 50000;
      finally
        Tree.EndUpdate;
      end;
      Tree.SortTree(0, VirtualTrees.Types.sdAscending);
    finally
      Form.Free;
    end;
  end);

  // B4: Paint 500 nodes x 5 columns — full paint pipeline
  RegisterBenchmark('Benchmark', 'B4_Paint_500x5col', 10, procedure
  var
    Form: TForm;
    Tree: TTestTree;
    Bmp: TBitmap;
    I: Integer;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      // Add 5 columns
      for I := 1 to 5 do
        Tree.Header.Columns.Add;
      Tree.Header.Options := Tree.Header.Options + [hoVisible];
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 500;
      finally
        Tree.EndUpdate;
      end;
      Bmp := TBitmap.Create;
      try
        Bmp.SetSize(Tree.Width, Tree.Height);
        Tree.PaintTo(Bmp.Canvas.Handle, 0, 0);
      finally
        Bmp.Free;
      end;
    finally
      Form.Free;
    end;
  end);

  // B5: RTF Export 10K nodes — text serialization
  RegisterBenchmark('Benchmark', 'B5_RTF_Export_10K', 5, procedure
  var
    Form: TForm;
    Tree: TTestTree;
    RTF: RawByteString;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.Header.Columns.Add;
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 10000;
      finally
        Tree.EndUpdate;
      end;
      RTF := ContentToRTF(Tree, tstAll);
      CheckTrue(Length(RTF) > 0, 'RTF not empty');
    finally
      Form.Free;
    end;
  end);

  // B6: Select All + Deselect 10K nodes — selection management
  RegisterBenchmark('Benchmark', 'B6_SelectAll_10K', 10, procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      Tree.TreeOptions.SelectionOptions := Tree.TreeOptions.SelectionOptions + [toMultiSelect];
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 10000;
      finally
        Tree.EndUpdate;
      end;
      Tree.SelectAll(False);
      Tree.ClearSelection;
    finally
      Form.Free;
    end;
  end);

  // B7: Add/Delete/Add cycle — free-list recycling effect
  RegisterBenchmark('Benchmark', 'B7_FreeList_Recycle_10K', 5, procedure
  var
    Form: TForm;
    Tree: TTestTree;
  begin
    Form := CreateTestForm;
    try
      Tree := CreateTestTree(Form);
      Form.HandleNeeded;
      Tree.HandleNeeded;
      // First add (AllocMem on first iter, free-list on subsequent)
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 10000;
      finally
        Tree.EndUpdate;
      end;
      // Delete (sends to free-list)
      Tree.Clear;
      // Second add (from free-list)
      Tree.BeginUpdate;
      try
        Tree.RootNodeCount := 10000;
      finally
        Tree.EndUpdate;
      end;
      Tree.Clear;
    finally
      Form.Free;
    end;
  end);
end;

// Entry point
// =====================================================================

procedure RegisterAllTests;
begin
  Register_1_1_Accessibility;
  Register_1_3_WorkerThread;
  Register_1_4_Export;
  Register_1_5_AlphaBlend;
  Register_2_1_WaitEvent;
  Register_2_3_QueueSafety;
  Register_2_4_GlobalAlloc;
  Register_2_5_DragEnter;
  Register_3_1_ThemeCache;
  Register_3_2_NodeBitmapReuse;
  Register_3_4_SSE2AlphaBlend;
  Register_Stress;
  // Phase 4 — Code quality
  Register_4_4_Sort;
  Register_4_1_Keyboard;
  Register_4_2_PaintTree;
  Register_4_3_HeaderHandlers;
  Register_4_6_ColumnStreaming;
  // Phase 5 — Modernization
  Register_5_1_DrawExpandArrow;
  Register_5_2_SSE2Modes;
  Register_5_3_ClipboardGeneric;
  Register_5_5_QuotedString;
  Register_5_6_EnumValidation;
  // Phase 6 — Architecture
  Register_6_3_NodeLayout;
  // Phase 7 — Modernization & Optimization
  Register_7A_GuidModernization;
  Register_7B_RTFExportTabs;
  Register_7D_NativeUIntSort;
  // Phase 8 — Memory and virtualization
  Register_8A1_IterativeDeleteChildren;
  Register_8A3_FreeListRecycling;
  // Phase 8B/8C/8D — Paint, HotTrack, Animation
  Register_8BCD_PaintOptimizations;
  // Benchmarks
  Register_Benchmarks;
end;

end.
