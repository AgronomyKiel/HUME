program DiurnalWaterUptakeTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, UMod, USubmodRoot2DH2O, URootObject;
type TWater=class(TSubmodRoot2DH2O)
  protected function WaterDiffusivity(X,Y:Integer; ATheta:Double):Double;override;
  end;
function TWater.WaterDiffusivity(X,Y:Integer; ATheta:Double):Double;
begin Result:=0;end;
procedure Near(A,B:Double;const S:string);
begin if Abs(A-B)>1E-10 then raise Exception.CreateFmt('%s: %.15g vs %.15g',[S,A,B]);end;
procedure Run;
var M:TWater;C:TMod;R:TRootObjectIn2D;Total:Double;
procedure Reset(Start:Double);
begin
  M.Init(C);C.Time.v:=Start;
  R:=TRootObjectIn2D.Create;R.x:=1;R.y:=1;R.xi:=1;R.yi:=1;
  M.RootList.AddObject('1',R);
end;
procedure Step(Days:Double);
begin C.Time.c:=Days;M.CalcRates;Total:=Total+M.getWaterRasterData.LastWaterUptake;C.Time.v:=C.Time.v+Days;end;
begin
  M:=TWater.Create;C:=TMod.Create;
  try
    M.dimensionX.v:=2;M.dimensionY.v:=2;M.dim_x.v:=1;M.dim_y.v:=1;
    M.gridWidth.v:=2;M.gridHeight.v:=2;M.RootRadius.v:=0.02;M.Depth.v:=10;
    M.IniTheta.v:=0.3;M.ParMRLD.v:=0;M.PotentialWaterUptake.v:=0.01/(2*2); // 0.01 cm3/d in the domain of 4 cm2
    M.WaterUptakePattern.Option:='diurnal16h';M.AdaptiveWaterTimeStep.Option:='no';
    Reset(0);Total:=0;Step(1);Near(Total,0.01,'Daily demand preserved in daily outer step');
    Near(R.SumWInflux*10,0.01,'Root cumulative uptake');
    Reset(0);Total:=0;Step(0.3);Step(0.7);Near(Total,0.01,'Irregular outer steps preserve daily demand');
    Reset(0.75);Total:=0;Step(1);Near(Total,0.01,'Midnight crossing preserves daily demand');
    Reset(0);Total:=0;Step(4/24);Near(Total,0,'No pre-dawn uptake');
    Step(16/24);Near(Total,0.01,'Full demand during 16-hour day');
    Step(4/24);Near(M.getWaterRasterData.LastWaterUptake,0,'No evening uptake');
    M.AdaptiveWaterTimeStep.Option:='yes';M.ini_dt.v:=0.02;M.max_dt.v:=0.1;
    Reset(0);Total:=0;Step(1);Near(Total,0.01,'Adaptive steps preserve daily demand');
    M.WaterUptakePattern.Option:='constant';Reset(0);Total:=0;Step(4/24);
    Near(Total,0.01*4/24,'Constant option retains nighttime demand');
    Writeln('PASS: normalized daily total, night/day, midnight crossing, irregular/adaptive steps and constant mode');
  finally M.Free;C.Free;end;
end;
begin try Run;except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;end.
