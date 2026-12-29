program Root1DWaterTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, UMod, UGenucht, WFlowFunctions, USubModRoot1DH2O;
procedure Check(B: boolean; const Msg: string);
begin if not B then raise Exception.Create(Msg); end;
procedure Near(A,B: double; const Msg: string);
begin Check(Abs(A-B) < 1E-9*Max(1,Abs(B)),Msg); end;
procedure CheckCylinderOutputs(M: TSubmodRoot1DH2O);
var I, Index: integer;
begin
  for I := 0 to 9 do
  begin
    Index := M.VarStrList.IndexOf(Format('ClassRLD_%d', [I+1]));
    Check(Index >= 0, 'RLD output registered');
    Check(M.VarStrList.Objects[Index] = M.ClassRLD[I], 'RLD registered object');
    Index := M.VarStrList.IndexOf(Format('ClassTheta_%d', [I+1]));
    Check(Index >= 0, 'Theta output registered');
    Check(M.VarStrList.Objects[Index] = M.ClassTheta[I], 'Theta registered object');
    Index := M.VarStrList.IndexOf(Format('ClassInflux_%d', [I+1]));
    Check(Index >= 0, 'Influx output registered');
    Check(M.VarStrList.Objects[Index] = M.ClassInflux[I], 'Influx registered object');
    if I < M.CylinderCount then
    begin
      Near(M.ClassRLD[I].v, M.Cylinders[I].RLD, 'RLD output refreshed');
      Near(M.ClassTheta[I].v, M.Cylinders[I].Theta, 'Theta output refreshed');
      Near(M.ClassInflux[I].v, M.Cylinders[I].Influx, 'Influx output refreshed');
    end
    else
    begin
      Near(M.ClassRLD[I].v, 0, 'Unused RLD reset');
      Near(M.ClassTheta[I].v, 0, 'Unused Theta reset');
      Near(M.ClassInflux[I].v, 0, 'Unused Influx reset');
    end;
  end;
end;
procedure Run;
var M: TSubmodRoot1DH2O; Clock: TMod; Soil: TGenucht; Table: TMFP_table;
  I: integer; Mean, OldTheta, Uptake, Capacity: double; Failed: boolean;
begin
  Clock := TMod.Create; M := TSubmodRoot1DH2O.Create; Soil := TGenucht.Create;
  try
    M.ParMRLD.v := 0.05; M.RootRadius.v := 0.02; M.IniTheta.v := 0.3;
    M.Depth.v := 10; M.ContRad.v := 10;
    M.PotentialWaterUptake.v := 0.1 / (Pi*Sqr(M.ContRad.v));
    M.Init(Clock);
    Check(M.CylinderCount=1,'single class');
    CheckCylinderOutputs(M);
    Near(M.IntegrationInterval.v,0.5,'half-hour default');
    Near(M.Volume.v,Pi*1000,'domain volume');
    Clock.Time.c := 1; M.CalcRates;
    Near((M.ActualWaterUptake.v*M.Area.v),0.1,'fixed daily demand');
    Near((M.CumulativeWaterUptake.v*M.Area.v),0.1,'daily uptake');
    Near(M.theta.v,0.3-0.1/M.Volume.v,'water storage');
    Near(M.Cylinders[0].Influx,0.1/(M.ParMRLD.v*M.Volume.v*86400),'influx units');
    OldTheta := M.theta.v; M.Integrate; Near(M.theta.v,OldTheta,'no double integration');
    Clock.Time.c := 0; M.CalcRates; Near(M.theta.v,OldTheta,'zero step');
    Clock.Time.c := -1; Failed := false;
    try M.CalcRates; except on E: EArgumentException do Failed := true; end;
    Check(Failed,'negative step rejected'); Near(M.theta.v,OldTheta,'rollback');
    M.RootDistribution.Option := 'lognormal'; M.ParCV.v := 100; M.Init(Clock);
    Check(M.CylinderCount=10,'ten classes'); Mean := 0;
    CheckCylinderOutputs(M);
    for I := 0 to 9 do begin
      Mean := Mean + M.Cylinders[I].RLD/10;
      Near(M.Cylinders[I].VolumeFraction,0.1,'class weight');
      if I>0 then Check(M.Cylinders[I].RLD>M.Cylinders[I-1].RLD,'ordered quantiles');
    end;
    Near(Mean,M.ParMRLD.v,'mean density preserved');
    Clock.Time.c := 0.071; M.CalcRates;
    CheckCylinderOutputs(M);
    Near((M.CumulativeWaterUptake.v*M.Area.v),0.1*0.071,'partial internal interval');
    Near(M.WaterBalanceError.v,0,'class water balance');
    M.ParCV.v := 0; M.Init(Clock); Clock.Time.c := 0.1; M.CalcRates;
    OldTheta := M.theta.v;
    M.RootDistribution.Option := 'single'; M.Init(Clock); Clock.Time.c := 0.1; M.CalcRates;
    Near(M.theta.v,OldTheta,'zero CV equivalence');
    CheckCylinderOutputs(M);
    Soil.b_rest := 0.05; Soil.b_sat := 0.45; Soil.alpha := 0.01;
    Soil.n_par := 1.5; Soil.m_par := 1-1/1.5; Soil.l_par := 0.5; Soil.Ks := 1;
    M.Init(Clock); M.ConfigureWaterUptakeSoil(Soil);
    Table := TMFP_table.Create(Soil);
    try Capacity := MFP_IWmax(Table.get_sumku(Soil.psi_b_f(0.3)),M.Cylinders[0].Radius,0.02);
    finally Table.Free; end;
    M.WaterUptakeMode.Option := 'maximum'; Clock.Time.c := 1E-6; M.CalcRates;
    Near(M.Cylinders[0].Influx,Capacity/86400,'radial MFP maximum');
    Uptake := (M.ActualWaterUptake.v*M.Area.v);
    M.Init(Clock); M.ConfigureWaterUptakeSoil(Soil);
    M.WaterUptakeMode.Option := 'fixed'; M.PotentialWaterUptake.v := 1E20;
    Clock.Time.c := 1E-6; M.CalcRates; Near((M.ActualWaterUptake.v*M.Area.v),Uptake,'demand transport cap');
    Soil.Ks := 0; M.ConfigureWaterUptakeSoil(Soil); Clock.Time.c := 1; M.CalcRates;
    Near((M.ActualWaterUptake.v*M.Area.v),0,'impermeable soil');
    Soil.Ks := 1; M.ConfigureWaterUptakeSoil(Soil); Clock.Time.c := 100; M.CalcRates;
    Check(M.theta.v>=Soil.b_rest,'storage lower bound'); Near(M.WaterBalanceError.v,0,'drying balance');
    M.TextureVersion.Option := 'KA'; M.Init(Clock); Check(M.CylinderCount=1,'KA reinitialization');
    Near((M.CumulativeWaterUptake.v*M.Area.v),0,'reset cumulative uptake');
    Writeln('PASS: fixed/maximum MFP uptake, quantiles, water balance, zero CV, internal steps, bounds, rollback and reset');
  finally Soil.Free; M.Free; Clock.Free; end;
end;
procedure TestDiurnal;
var M:TSubmodRoot1DH2O; C:TMod; U, Start, D:double; I:integer;
begin
  M:=TSubmodRoot1DH2O.Create; C:=TMod.Create;
  try
    M.ParMRLD.v:=0.05; M.RootRadius.v:=0.02; M.IniTheta.v:=0.3;
    M.PotentialWaterUptake.v:=0.1 / (Pi*Sqr(M.ContRad.v));
    M.WaterUptakePattern.Option:='diurnal16h';
    M.IntegrationInterval.v:=48;
    M.Init(C); C.Time.v:=0; C.Time.c:=1; M.CalcRates;
    Near((M.CumulativeWaterUptake.v*M.Area.v),0.1,'diurnal daily normalization, oversized internal step');
    Near(M.WaterBalanceError.v,0,'diurnal balance');
    M.Init(C); C.Time.v:=0; C.Time.c:=4/24; M.CalcRates;
    Near((M.CumulativeWaterUptake.v*M.Area.v),0,'night demand');
    C.Time.v:=4/24; C.Time.c:=16/24; M.CalcRates;
    Near((M.CumulativeWaterUptake.v*M.Area.v),0.1,'all demand in daylight');
    C.Time.v:=20/24; C.Time.c:=8/24; M.CalcRates;
    Near((M.ActualWaterUptake.v*M.Area.v),0,'night across midnight');
    M.Init(C); C.Time.v:=0.5; C.Time.c:=1; M.CalcRates;
    Near((M.CumulativeWaterUptake.v*M.Area.v),0.1,'full day across midnight');
    M.IntegrationInterval.v:=0.5; M.RootDistribution.Option:='lognormal'; M.ParCV.v:=100;
    M.Init(C); Start:=0;
    for I:=0 to 16 do begin
      D:=Min(0.063,1-Start); C.Time.v:=Start; C.Time.c:=D; M.CalcRates;
      Start:=Start+D;
    end;
    Near(Start,1,'irregular intervals span day');
    Near((M.CumulativeWaterUptake.v*M.Area.v),0.1,'irregular intervals and ten classes preserve demand');
    M.RootDistribution.Option:='single'; M.WaterUptakeMode.Option:='maximum';
    M.Init(C); C.Time.v:=0; C.Time.c:=1E-5; M.CalcRates; U:=(M.ActualWaterUptake.v*M.Area.v);
    M.WaterUptakePattern.Option:='constant'; M.Init(C); C.Time.v:=0; C.Time.c:=1E-5; M.CalcRates;
    Near((M.ActualWaterUptake.v*M.Area.v),U,'maximum mode independent of demand pattern');
    Check(U>0,'maximum mode retains night transport');
    Writeln('PASS: 1D diurnal daily total, night, midnight, irregular steps, ten classes and maximum mode');
  finally M.Free; C.Free; end;
end;
begin try Run; TestDiurnal; except on E:Exception do begin Writeln(E.ClassName+': '+E.Message); Halt(1); end; end; end.