program RootInfluxOutputTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Classes, System.IOUtils, UMod, USubmodRoot2DH2O, URootObject;
type TWater=class(TSubmodRoot2DH2O)
  public FailInterval:Boolean;
  protected
    function WaterDiffusivity(X,Y:Integer; ATheta:Double):Double;override;
    function WaterUptake(X,Y:Integer; ATheta:Double):Double;override;
  end;
function TWater.WaterDiffusivity(X,Y:Integer; ATheta:Double):Double;
begin Result:=0;end;
function TWater.WaterUptake(X,Y:Integer; ATheta:Double):Double;
begin if FailInterval then Result:=0.1 else Result:=inherited WaterUptake(X,Y,ATheta);end;
procedure Check(B:Boolean;const S:string);begin if not B then raise Exception.Create(S);end;
procedure Run;
var M:TWater;C:TMod;R:TRootObjectIn2D;Dir,BeforeText:string;L,Fields:TStringList;
    I:Integer;Total,Rate:Double;Failed:Boolean;
begin
  FormatSettings.DecimalSeparator:='.';
  Dir:=TPath.GetTempFileName;DeleteFile(Dir);ForceDirectories(Dir);
  C:=TMod.Create;M:=TWater.Create;L:=TStringList.Create;Fields:=TStringList.Create;
  try
    C.GM_OutPutPath:=Dir;C.EndTime:=2.5/24;
    M.dim_x.v:=2;M.dim_y.v:=1;M.dimensionX.v:=4;M.dimensionY.v:=2;
    M.gridWidth.v:=2;M.gridHeight.v:=2;M.IniTheta.v:=0.3;M.ParMRLD.v:=0;
    M.RootRadius.v:=0.02;M.Depth.v:=10;M.PotentialWaterUptake.v:=0.3/(4*2); // 0.3 cm3/d in the domain of 8 cm2
    M.WriteRootWaterInflux.Option:='yes';M.RootWaterInfluxFile.Option:='hourly.csv';
    M.AdaptiveWaterTimeStep.Option:='no';
    M.Init(C);
    for I:=1 to 2 do begin
      R:=TRootObjectIn2D.Create;R.x:=I;R.y:=1;R.xi:=I;R.yi:=1;R.nroot:=10+I;
      M.RootList.AddObject(IntToStr(I),R);
    end;
    C.Time.c:=0.5/24;M.CalcRates;C.Time.v:=C.Time.v+C.Time.c;
    Check(not FileExists(Dir+'\hourly.csv'),'No premature output');
    C.Time.c:=2/24;M.CalcRates;C.Time.v:=C.Time.v+C.Time.c;
    L.LoadFromFile(Dir+'\hourly.csv');Check(L.Count=7,'Two hourly bins plus final half-hour, two roots');
    Fields.Delimiter:=',';Fields.StrictDelimiter:=True;Total:=0;
    Rate:=0.3/2/10/86400;
    for I:=1 to L.Count-1 do begin
      Fields.DelimitedText:=L[I];
      Check(Abs(StrToFloat(Fields[6])-Rate)<1E-15,'Interval mean influx');
      Total:=Total+StrToFloat(Fields[7]);
    end;
    Check(Abs(Total-0.3*2.5/24)<1E-10,'Integrated CSV uptake');
    Check(Abs(StrToFloat(Fields[1])-2.5/24)<1E-12,'Final partial interval time');
    BeforeText:=L.Text;
    C.Time.v:=0;C.EndTime:=1;M.AdaptiveWaterTimeStep.Option:='yes';
    M.ini_dt.v:=1/24;M.max_dt.v:=1/24;M.MinWaterDt.v:=1E-6;
    M.MinTheta.v:=0.285;M.FailInterval:=True;M.Init(C);
    R:=TRootObjectIn2D.Create;R.x:=1;R.y:=1;R.xi:=1;R.yi:=1;R.nroot:=1;
    M.RootList.AddObject('1',R);C.Time.c:=1;Failed:=False;
    try M.CalcRates;except on E:ERangeError do Failed:=True;end;
    Check(Failed,'Outer interval rejected after accepted substeps');
    L.LoadFromFile(Dir+'\hourly.csv');Check(L.Text=BeforeText,'Rejected interval writes no CSV rows');
    Check(Abs(M.getWaterRasterData.Theta_xy[1,1]-0.3)<1E-12,'Rejected interval restores field');
    Writeln('PASS: hourly means, multi-hour steps, cross-step accumulation, final partial interval and rollback');
  finally M.Free;C.Free;L.Free;Fields.Free;DeleteFile(Dir+'\hourly.csv');RemoveDir(Dir);end;
end;
begin try Run;except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;end.
