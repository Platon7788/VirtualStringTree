unit SimpleTest;

// Minimal test framework - no external dependencies.
// Usage:
//   RegisterTest('GroupName', 'TestName', procedure begin ... end);
//   RunAllTests;  // returns True if all passed

interface

uses
  System.SysUtils;

type
  ETestFailure = class(Exception);

  TTestProc = reference to procedure;

procedure RegisterTest(const AGroup, AName: string; AProc: TTestProc);
procedure RegisterBenchmark(const AGroup, AName: string; AIterations: Integer; AProc: TTestProc);
function RunAllTests: Boolean;

// Assertions
procedure CheckTrue(ACondition: Boolean; const AMsg: string = '');
procedure CheckFalse(ACondition: Boolean; const AMsg: string = '');
procedure CheckEquals(AExpected, AActual: Integer; const AMsg: string = ''); overload;
procedure CheckEquals(const AExpected, AActual: string; const AMsg: string = ''); overload;
procedure CheckEqualsHex(AExpected, AActual: NativeUInt; const AMsg: string = '');
procedure CheckNotNull(APtr: Pointer; const AMsg: string = ''); overload;
procedure CheckNotNull(AObj: TObject; const AMsg: string = ''); overload;
procedure CheckNull(APtr: Pointer; const AMsg: string = ''); overload;
procedure CheckException(AProc: TTestProc; AExceptionClass: ExceptClass; const AMsg: string = '');
procedure Fail(const AMsg: string);

implementation

uses
  Winapi.Windows;

type
  TTestEntry = record
    Group: string;
    Name: string;
    Proc: TTestProc;
    IsBenchmark: Boolean;
    Iterations: Integer;
  end;

var
  Tests: array of TTestEntry;
  QPCFrequency: Int64;

procedure RegisterTest(const AGroup, AName: string; AProc: TTestProc);
var
  Idx: Integer;
begin
  Idx := Length(Tests);
  SetLength(Tests, Idx + 1);
  Tests[Idx].Group := AGroup;
  Tests[Idx].Name := AName;
  Tests[Idx].Proc := AProc;
  Tests[Idx].IsBenchmark := False;
  Tests[Idx].Iterations := 1;
end;

procedure RegisterBenchmark(const AGroup, AName: string; AIterations: Integer; AProc: TTestProc);
var
  Idx: Integer;
begin
  Idx := Length(Tests);
  SetLength(Tests, Idx + 1);
  Tests[Idx].Group := AGroup;
  Tests[Idx].Name := AName;
  Tests[Idx].Proc := AProc;
  Tests[Idx].IsBenchmark := True;
  Tests[Idx].Iterations := AIterations;
end;

function RunAllTests: Boolean;
var
  I, J, Passed, Failed: Integer;
  CurrentGroup: string;
  StartTick, EndTick: UInt64;
  QPCStart, QPCEnd: Int64;
  TotalUS, AvgUS: Int64;
  hStdOut: THandle;

  procedure SetColor(Attr: Word);
  begin
    SetConsoleTextAttribute(hStdOut, Attr);
  end;

const
  GREEN  = FOREGROUND_GREEN or FOREGROUND_INTENSITY;
  RED    = FOREGROUND_RED or FOREGROUND_INTENSITY;
  YELLOW = FOREGROUND_RED or FOREGROUND_GREEN or FOREGROUND_INTENSITY;
  CYAN   = FOREGROUND_GREEN or FOREGROUND_BLUE or FOREGROUND_INTENSITY;
  WHITE  = FOREGROUND_RED or FOREGROUND_GREEN or FOREGROUND_BLUE;
  GRAY   = FOREGROUND_RED or FOREGROUND_GREEN or FOREGROUND_BLUE;
begin
  hStdOut := GetStdHandle(STD_OUTPUT_HANDLE);
  QueryPerformanceFrequency(QPCFrequency);
  Passed := 0;
  Failed := 0;
  CurrentGroup := '';

  SetColor(WHITE);
  Writeln('=== Virtual TreeView 8.3 - Aggressive Tests ===');
  Writeln(Format('Running %d tests...', [Length(Tests)]));
  Writeln;

  for I := 0 to High(Tests) do
  begin
    if Tests[I].Group <> CurrentGroup then
    begin
      CurrentGroup := Tests[I].Group;
      SetColor(YELLOW);
      Writeln(Format('  [%s]', [CurrentGroup]));
    end;

    try
      if Tests[I].IsBenchmark then
      begin
        // Warmup run (not timed)
        Tests[I].Proc();
        // Timed runs with QPC
        QueryPerformanceCounter(QPCStart);
        for J := 1 to Tests[I].Iterations do
          Tests[I].Proc();
        QueryPerformanceCounter(QPCEnd);
        TotalUS := ((QPCEnd - QPCStart) * 1000000) div QPCFrequency;
        AvgUS := TotalUS div Tests[I].Iterations;
        Inc(Passed);
        SetColor(CYAN);
        Writeln(Format('    BENCH %s: %d us avg (%d iters, %d us total)',
          [Tests[I].Name, AvgUS, Tests[I].Iterations, TotalUS]));
      end
      else
      begin
        StartTick := GetTickCount64;
        Tests[I].Proc();
        EndTick := GetTickCount64;
        Inc(Passed);
        SetColor(GREEN);
        Writeln(Format('    PASS  %s (%d ms)', [Tests[I].Name, EndTick - StartTick]));
      end;
    except
      on E: Exception do
      begin
        Inc(Failed);
        SetColor(RED);
        Writeln(Format('    FAIL  %s', [Tests[I].Name]));
        Writeln(Format('          %s: %s', [E.ClassName, E.Message]));
      end;
    end;
  end;

  Writeln;
  SetColor(WHITE);
  Writeln(Format('Results: %d passed, %d failed, %d total',
    [Passed, Failed, Passed + Failed]));

  if Failed = 0 then
  begin
    SetColor(GREEN);
    Writeln('ALL TESTS PASSED');
  end
  else
  begin
    SetColor(RED);
    Writeln(Format('%d TEST(S) FAILED', [Failed]));
  end;

  SetColor(GRAY);
  Result := Failed = 0;
end;

// --- Assertions ---

procedure Fail(const AMsg: string);
begin
  raise ETestFailure.Create(AMsg);
end;

procedure CheckTrue(ACondition: Boolean; const AMsg: string);
begin
  if not ACondition then
    if AMsg <> '' then
      raise ETestFailure.Create('Expected True: ' + AMsg)
    else
      raise ETestFailure.Create('Expected True but got False');
end;

procedure CheckFalse(ACondition: Boolean; const AMsg: string);
begin
  if ACondition then
    if AMsg <> '' then
      raise ETestFailure.Create('Expected False: ' + AMsg)
    else
      raise ETestFailure.Create('Expected False but got True');
end;

procedure CheckEquals(AExpected, AActual: Integer; const AMsg: string);
begin
  if AExpected <> AActual then
    raise ETestFailure.CreateFmt('Expected %d but got %d. %s',
      [AExpected, AActual, AMsg]);
end;

procedure CheckEquals(const AExpected, AActual: string; const AMsg: string);
begin
  if AExpected <> AActual then
    raise ETestFailure.CreateFmt('Expected "%s" but got "%s". %s',
      [AExpected, AActual, AMsg]);
end;

procedure CheckEqualsHex(AExpected, AActual: NativeUInt; const AMsg: string);
begin
  if AExpected <> AActual then
    raise ETestFailure.CreateFmt('Expected $%x but got $%x. %s',
      [AExpected, AActual, AMsg]);
end;

procedure CheckNotNull(APtr: Pointer; const AMsg: string);
begin
  if APtr = nil then
    raise ETestFailure.Create('Expected non-nil pointer. ' + AMsg);
end;

procedure CheckNotNull(AObj: TObject; const AMsg: string);
begin
  if AObj = nil then
    raise ETestFailure.Create('Expected non-nil object. ' + AMsg);
end;

procedure CheckNull(APtr: Pointer; const AMsg: string);
begin
  if APtr <> nil then
    raise ETestFailure.Create('Expected nil pointer. ' + AMsg);
end;

procedure CheckException(AProc: TTestProc; AExceptionClass: ExceptClass; const AMsg: string);
begin
  try
    AProc();
  except
    on E: Exception do
    begin
      if E is AExceptionClass then
        Exit; // expected
      raise ETestFailure.CreateFmt('Expected %s but got %s: %s. %s',
        [AExceptionClass.ClassName, E.ClassName, E.Message, AMsg]);
    end;
  end;
  raise ETestFailure.CreateFmt('Expected %s but no exception raised. %s',
    [AExceptionClass.ClassName, AMsg]);
end;

end.
