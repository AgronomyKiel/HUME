program RootXYInputTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Classes, System.IOUtils, VCLTee.Series,
  U2DSoilBaseClasses, URootObject;
procedure Check(B:Boolean; const S:string);
begin if not B then raise Exception.Create(S); end;
var M:TSubmodRoot2D; Series:TPointSeries; F:string;
  procedure Invalid(const Row, Expected:string);
  begin
    TFile.WriteAllText(F,'x y root area'+sLineBreak+'1 2 1 4'+sLineBreak+Row);
    try
      M.readXYfromFile(F,Series);
      raise Exception.Create('Invalid input accepted');
    except on E:ERootInputError do begin
      Check(Pos(F,E.Message)>0,'Filename missing');
      Check(Pos('line 3',E.Message)>0,'Line number missing');
      Check(Pos(Expected,E.Message)>0,'Field context missing');
    end; end;
    Check(M.RootList.Count=2,'Failed import changes previous roots');
    Check(TRootObjectIn2D(M.RootList.Objects[0]).x=1.5,'Failed import changes coordinates');
  end;
begin
  M:=TSubmodRoot2D.Create; Series:=nil; F:=TPath.GetTempFileName;
  try
    TFile.WriteAllText(F,'x y root area'+sLineBreak+'1.5 2.5 1 4.5'+sLineBreak+
      '3,5'+#9+'4,5'+#9+'2'+#9+'5,5'+sLineBreak);
    M.readXYfromFile(F,Series);
    Check(M.RootList.Count=2,'Valid decimal rows');
    Check(TRootObjectIn2D(M.RootList.Objects[0]).x=1.5,'Dot decimal');
    Check(TRootObjectIn2D(M.RootList.Objects[1]).y=4.5,'Comma decimal');
    Invalid('2 3 2 invalid','area');
    Invalid('bad 3 2 4','x coordinate');
    Invalid('2 3 text 4','root-ID');
    Invalid('2 3 2','expected x y root-ID area');
    Invalid('2 3 2 -1','positive');
    Invalid('200 3 2 4','outside');
    Writeln('RootXYInputTest passed');
  finally M.Free; DeleteFile(F); end;
end.
