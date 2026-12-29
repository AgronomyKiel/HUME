program RootMomentCouplingTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState,
  UGrowthCurvePlantRoots, UGrowthCurvePlant, USimplePlant,
  URootedSoil, USoilWaterMod, URootGrowthUtils, USimpleRootModDM;
procedure Check(B: Boolean; const Msg: string);
begin if not B then raise Exception.Create(Msg); end;
procedure Near(A, B: Double; const Msg: string);
begin Check(Abs(A-B) < 1E-8 * Max(1.0, Abs(B)), Msg); end;
procedure Run;
var
  Clock: TMod;
  P, NextP: TGrowthCurvePlantRoots;
  MeanOnly: TSimplePlant;
  S: TSoilWaterModelR;
  RootModule: TSimpleRootModDM;
  TempFile: string;
  Temperature, Zero, Demand, Sum: Double;
  i, j, Pass: Integer;
  ExplicitMoments: TRootLengthDensityMomentMatrix;
begin
  Clock := TMod.Create;
  P := TGrowthCurvePlantRoots.Create;
  NextP := TGrowthCurvePlantRoots.Create;
  MeanOnly := TSimplePlant.Create;
  S := TSoilWaterModelR.Create;
  RootModule := TSimpleRootModDM.Create;
  TempFile := TPath.GetTempFileName;
  try
    Clock.StateIniFile := TMyIniFile.Create(TempFile);
    Clock.Time.c := 0.01;
    P.SowingDate.v := 0; P.HarvestDate.v := 100;
    P.Init(Clock);
    Temperature := 20; Zero := 0; Demand := 4;
    P.Temp.f_v := @Temperature;
    P.zr_0.v := 60; P.k_z.v := 0;
    P.SRLcalc.Option := 'fromDMfineRoot'; P.DMFineRoot.v := 100;
    P.CalcMoments.Option := 'true';
    P.VK_lrv_int.v := 94.8; P.VK_lrv_slope.v := -41.3;
    S.Opt_WithRoots := true;
    S.PlantModel := P;
    Check(S.WldMoments = P.WldMomentsAddress, 'PlantModel links total moments');
    Check(S.EffWldMoments = P.EffWldMomentsAddress, 'PlantModel links effective moments');
    S.SinkTermMethodOptStr.Option := 'mfp';
    S.WithClassesOptStr.Option := 'true';
    S.MFPUptakeDistributionOptStr.Option := 'empirical';
    S.OptIniMethod.Option := 'parameter';
    S.WriteMFPTable.Option := 'false';
    S.OptWriteParsFromTexture.Option := 'false';
    S.AutoIrriOptStr.Option := 'no';
    S.PotTrans.f_v := @Demand;
    S.NetRain.f_v := @Zero;
    TExternV(S.Pot_Evap).f_v := @Zero;
    S.Interzeption.f_v := @Zero;
    for Pass := 1 to 2 do
    begin
      if Pass = 2 then begin P.VK_lrv_int.v := 0; P.VK_lrv_slope.v := 0; end;
      S.Init(Clock);
      Check(S.EffWldMoments = P.EffWldMomentsAddress, 'Soil Init preserves automatic link');
      S.Opt_CompMethod := Capacity;
      S.act_n_comp := S.n_comp;
      for i := 0 to 20 do P.Tiefe[i].f_v := @S.Depth[i].fv;
      Clock.Time.v := 1;
      P.CalcRates;
      Near(S.ThetaStdDev_arr[1].v, 0, 'Water classes initially uniform');
      S.CalcSinks;
      if Pass = 1 then
        Check(S.SinkMatrix[1,10] > S.SinkMatrix[1,1], 'Nonuniform roots give nonuniform sinks')
      else Near(S.SinkMatrix[1,10], S.SinkMatrix[1,1], 'Zero CV gives equal sinks');
      S.CalcRatesAndIntegrate;
      if Pass = 1 then
      begin
        Check(S.ThetaStdDev_arr[1].v > 0, 'Nonuniform roots create water-content variation');
        Check(S.SoilWaterAmountMatrix[1,10] < S.SoilWaterAmountMatrix[1,1], 'Dense roots remove more water');
        Writeln(Format('Nonzero CV: theta_stdev_01 = %.12g', [S.ThetaStdDev_arr[1].v]));
      end
      else Near(S.ThetaStdDev_arr[1].v, 0, 'Zero CV preserves uniform water contents');
      for i := 1 to S.n_comp do
      begin
        Sum := 0;
        for j := 1 to 10 do Sum := Sum + S.SoilWaterAmountMatrix[i,j];
        Near(Sum, S.WAmount[i].v, 'Moment water amounts conserve layer water');
      end;
    end;
    P.Opt_RootAgeing.Option := 'true'; P.ActiveDuration.v := 0; P.CalcRates;
    Check(P.Wld_arr[1].v > 0, 'Total roots remain when active roots expire');
    S.CalcSinks;
    Near(S.Sink_arr[1].v, 0, 'Linked zero effective roots must not fall back to total roots');
    S.PlantModel := NextP;
    Check(S.EffWldMoments = NextP.EffWldMomentsAddress, 'Crop change refreshes moments');
    S.PlantModel := MeanOnly;
    Check(S.EffWldMoments = nil, 'Mean-only crop clears previous moments');
    FillChar(ExplicitMoments, SizeOf(ExplicitMoments), 0);
    S.SetRootLengthDensityMomentMatrices(@ExplicitMoments, @ExplicitMoments);
    S.PlantModel := MeanOnly;
    Check(S.EffWldMoments = @ExplicitMoments, 'Explicit separate-root link survives same-plant assignment');
    RootModule.PlantModel := P;
    RootModule.RootedSoilWaterModel := S;
    RootModule.TextureEffect.Option := 'none';
    RootModule.CalcMoments.Option := 'false';
    RootModule.zr0.v := 60;
    RootModule.Init(Clock);
    RootModule.Temp.f_v := @Temperature;
    for i := 0 to 20 do RootModule.Tiefe[i].f_v := @S.Depth[i].fv;
    RootModule.CalcRates;
    Check(S.EffWldMoments = RootModule.EffWldMomentsAddress, 'Separate root module links explicitly');
    Check(RootModule.EffWld_arr[1].v > 0, 'Separate module has active roots');
    for j := 1 to 10 do
      Near(S.EffWldMoments^[1,j], RootModule.EffWld_arr[1].v,
        'Separate module without CalcMoments supplies uniform effective roots');
    S.PlantModel := MeanOnly;
    Check(S.EffWldMoments = RootModule.EffWldMomentsAddress, 'Separate root module survives same-plant reset');
    S.PlantModel := nil;
    Check(S.EffWldMoments = nil, 'Disconnect clears moments');
    Check(S.ExWld_arr[1].f_v = nil, 'Disconnect clears mean-density pointer');
    Writeln('PASS: automatic coupling, initialization, heterogeneous sinks and water, zero CV, ageing, water balance and crop changes');
  finally
    RootModule.RootedSoilWaterModel := nil;
    RootModule.Free; S.Free; MeanOnly.Free; NextP.Free; P.Free; Clock.Free;
    DeleteFile(TempFile);
  end;
end;
begin
  try Run;
  except on E: Exception do begin Writeln(E.ClassName + ': ' + E.Message); Halt(1); end; end;
end.
