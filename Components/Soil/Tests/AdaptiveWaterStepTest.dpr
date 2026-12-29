program AdaptiveWaterStepTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, UMod, USubmodRoot2DH2O;
type
  TWater = class(TSubmodRoot2DH2O)
  protected
    function WaterDiffusivity(X,Y: Integer; ATheta: Double): Double; override;
    function WaterUptake(X,Y: Integer; ATheta: Double): Double; override;
  end;
function TWater.WaterDiffusivity(X,Y: Integer; ATheta: Double): Double;
begin Result := 0; end;
function TWater.WaterUptake(X,Y: Integer; ATheta: Double): Double;
begin Result := 0.1; end;
procedure Near(A,B: Double; const S:string);
begin if Abs(A-B)>1E-10 then raise Exception.Create(S); end;
procedure Run;
var M:TWater; C:TMod; Failed:Boolean; OldUptake,OldSteps:Double;
begin
  M:=TWater.Create;C:=TMod.Create;
  try
    M.dim_x.v:=2;M.dim_y.v:=2;M.dimensionX.v:=2;M.dimensionY.v:=2;
    M.gridWidth.v:=1;M.gridHeight.v:=1;M.ParMRLD.v:=0;M.IniTheta.v:=0.3;
    M.ini_dt.v:=1;M.max_dt.v:=1;M.MinWaterDt.v:=1E-5;M.MaxThetaChange.v:=0.025;
    M.Init(C);C.Time.c:=1;
    M.CalcRates;
    Near(M.getWaterRasterData.Theta_xy[1,1],0.2,'Integrated interval');
    Near(M.getWaterRasterData.LastWaterUptake,0.4*M.Depth.v,'Aggregated uptake');
    Near(M.getWaterRasterData.StorageChange,-0.4*M.Depth.v,'Aggregated storage');
    Near(M.getWaterRasterData.WaterBalanceError,0,'Balance');
    Near(C.Time.c,1,'Outer step unchanged');
    if (M.WaterInternalSteps.v<4) or (M.WaterRejectedSteps.v<1) then
      raise Exception.Create('Adaptive subdivision/retry not exercised');
    M.Init(C);C.Time.c:=1;M.MinTheta.v:=0.25;
    OldUptake:=M.getWaterRasterData.LastWaterUptake;OldSteps:=M.WaterInternalSteps.v;
    Failed:=False;
    try M.CalcRates;except on E:ERangeError do Failed:=True;end;
    if not Failed then raise Exception.Create('Impossible step accepted');
    Near(M.getWaterRasterData.Theta_xy[1,1],0.3,'Full outer rollback');
    Near(M.getWaterRasterData.LastWaterUptake,OldUptake,'Rollback uptake');
    Near(M.WaterInternalSteps.v,OldSteps,'Rollback diagnostics');
    M.MinTheta.v:=0;M.MinWaterDt.v:=0.1;M.Init(C);C.Time.c:=0.01;
    M.CalcRates;
    Near(M.getWaterRasterData.Theta_xy[1,1],0.299,'Endpoint shorter than minimum');
    Near(C.Time.c,0.01,'Short outer clock unchanged');
    Writeln('PASS: adaptive retry, aggregated balance, endpoint clipping and full-interval rollback');
  finally M.Free;C.Free;end;
end;
begin try Run;except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;end.
