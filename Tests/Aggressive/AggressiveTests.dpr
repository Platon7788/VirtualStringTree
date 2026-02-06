program AggressiveTests;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  FastMMMemLeakMonitor,  // RAD Studio built-in FastMM leak monitor
  System.SysUtils,
  Vcl.Forms,
  SimpleTest in 'SimpleTest.pas',
  VTAggressiveTests in 'VTAggressiveTests.pas';

begin
  // Enable FastMM memory leak reporting on shutdown.
  // Any leaked objects/memory will be reported to console + dialog.
  ReportMemoryLeaksOnShutdown := True;

  Application.Initialize;
  try
    VTAggressiveTests.RegisterAllTests;
    if not RunAllTests then
      System.ExitCode := 1;
  except
    on E: Exception do
    begin
      Writeln('FATAL: ', E.ClassName, ': ', E.Message);
      System.ExitCode := 2;
    end;
  end;

  Writeln;
  Writeln('Press Enter to exit (FastMM leak report follows if any)...');
  Readln;
end.
