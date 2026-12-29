program WaterOuterStepTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.Diagnostics, UMod, USubmodRoot2DH2O;
procedure Run(OuterDt: double; out MeanTheta, Uptake, Milliseconds, Steps: double; out Field: TWaterGrid);
var M:TSubmodRoot2DH2O; C:TMod; Timer:TStopwatch; Last, Dt:double;
begin
  M:=TSubmodRoot2DH2O.Create; C:=TMod.Create;
  try
    M.dimensionX.v:=100; M.dimensionY.v:=100; M.dim_x.v:=100; M.dim_y.v:=100;
    M.gridWidth.v:=1; M.gridHeight.v:=1; M.Depth.v:=100;
    M.RootRadius.v:=0.02; M.ParMRLD.v:=0.05; M.IniTheta.v:=0.2;
    M.IniMethod.Option:='inppar'; M.RootDistribution.Option:='random';
    M.OutputXY.Option:='no'; M.WriteRootWaterInflux.Option:='no';
    M.ini_dt.v:=0.001; M.max_dt.v:=0.001; M.MaxThetaChange.v:=0.005;
    M.MinWaterDt.v:=1E-8; M.AdaptiveWaterTimeStep.Option:='yes';
    M.SoilTexture.Option:='sl3'; M.SoilBulkDensity.Option:='ld15';
    M.TextureVersion.Option:='rr'; M.WaterUptakePattern.Option:='diurnal16h';
    M.PotentialWaterUptake.v:=0.4; M.MaxTheta.v:=0.45;
    RandSeed:=12345; M.Init(C);
    C.Time.v:=0.5; Last:=0.5+1/48; Uptake:=0; Steps:=0;
    Timer:=TStopwatch.StartNew;
    while C.Time.v < Last-1E-12 do begin
      Dt:=Min(OuterDt,Last-C.Time.v); C.Time.c:=Dt;
      M.CalcRates; M.Integrate;
      Uptake:=Uptake+M.getWaterRasterData.LastWaterUptake;
      Steps:=Steps+M.WaterInternalSteps.v;
      if Abs(M.getWaterRasterData.WaterBalanceError)>1E-7 then raise Exception.Create('Water balance');
      C.Time.v:=C.Time.v+Dt;
    end;
    Milliseconds:=Timer.Elapsed.TotalMilliseconds;
    MeanTheta:=M.theta.v; Field:=M.getWaterRasterData.Theta_xy;
  finally M.Free; C.Free; end;
end;
var T1,T2,U1,U2,M1,M2,S1,S2,MaxDifference:double; F1,F2:TWaterGrid; X,Y:integer;
begin
  try
    Run(1E-5,T1,U1,M1,S1,F1); Run(1/48,T2,U2,M2,S2,F2);
    Writeln(Format('Small outer step: %.0f ms, %.0f solver steps, uptake %.9f',[M1,S1,U1]));
    Writeln(Format('Half-hour outer step: %.0f ms, %.0f solver steps, uptake %.9f',[M2,S2,U2]));
    Writeln(Format('Mean theta difference %.12g',[Abs(T1-T2)]));
    MaxDifference:=0;
    for X:=1 to 100 do for Y:=1 to 100 do
      MaxDifference:=Max(MaxDifference,Abs(F1[X,Y]-F2[X,Y]));
    Writeln(Format('Maximum cell theta difference %.12g',[MaxDifference]));
    if MaxDifference>5E-4 then raise Exception.Create('Local water-content comparison');
    if Abs(T1-T2)>1E-6 then raise Exception.Create('Mean theta comparison');
    if Abs(U1-U2)>0.01*Max(1,U1) then raise Exception.Create('Uptake comparison');
    if S2>=S1 then raise Exception.Create('No reduction in solver calls');
    Writeln('PASS: half-hour outer interval with adaptive internal transport and water balance');
  except on E:Exception do begin Writeln(E.Message);Halt(1);end;end;
end.