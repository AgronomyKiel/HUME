program GrowthCurveRootsTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, UMod, UState, URootGrowthUtils,
  UGrowthCurvePlant, UGrowthCurvePlantRoots, UGrowthCurvePlantsRootDM, USimpleRootModDM;
procedure Near(A, B: Double; const Msg: string);
begin
  if Abs(A-B) > 1E-8 * Max(1.0, Abs(B)) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g', [Msg, A, B]);
end;
procedure TestCohorts;
var C: TRootAgeCohorts; History: array[1..1200] of Double;
  Head, Prev, Count, OldCount, t, j: Integer; Active, Expected: Double;
begin
  FillChar(C, SizeOf(C), 0); Head := 0; OldCount := 20; Active := 0;
  for t := 1 to 1200 do
  begin
    Count := 20;
    if t > 510 then Count := 500;
    if t > 750 then Count := 0;
    if t > 800 then Count := 7;
    Prev := Head; Head := Head mod MaxAgeCl + 1;
    History[t] := (t mod 13) / 7;
    UpdateRootAgeCohort(C, Head, Prev, Count, OldCount, History[t], Active);
    Expected := 0;
    for j := Max(1, t-Count+1) to t do Expected := Expected + History[j];
    Near(Active, Expected, 'Circular cohorts versus independent history');
    OldCount := Count;
  end;
end;
procedure TestMoments;
var M: TRootLengthDensityMoments; i: Integer; Sum: Double;
begin
  CalculateLognormalMoments(2.3, 120, M); Sum := 0;
  for i := 1 to 10 do Sum := Sum + M[i];
  Near(Sum/10, 2.3, 'Lognormal mean conservation');
  if CalculateMomentStandardDeviation(M) <= 0 then raise Exception.Create('Missing variation');
  CalculateLognormalMoments(2.3, 0, M);
  for i := 1 to 10 do Near(M[i], 2.3, 'Uniform moments');
  CalculateLognormalMoments(0, 120, M);
  for i := 1 to 10 do Near(M[i], 0, 'Zero mean moments');
end;
procedure TestRootSwitch;
var
  P: TGrowthCurvePlantRoots;
  Clock: TMod;
  Depth: array[0..20] of Double;
  Temperature: Double;
  i: Integer;
begin
  Clock := TMod.Create;
  P := TGrowthCurvePlantRoots.Create;
  try
    if P.OptionStrList.IndexOf('WithRoots') < 0 then
      raise Exception.Create('Inherited WithRoots option missing');
    if P.OptionStrList.IndexOf('OptWithRoots') >= 0 then
      raise Exception.Create('Duplicate OptWithRoots option still registered');
    P.SowingDate.v := 10; P.HarvestDate.v := 100;
    P.Init(Clock);
    if not P.withRoots then raise Exception.Create('Roots disabled by default');
    Clock.Time.v := 11; Clock.Time.c := 1;
    Temperature := 20; P.Temp.f_v := @Temperature;
    for i := 0 to 20 do
    begin
      Depth[i] := i*10; P.Tiefe[i].f_v := @Depth[i];
    end;
    P.CalcRates;
    if P.SRL.v <= 0 then raise Exception.Create('Default root growth missing');

    P.OptWithRoots.Option := 'false';
    P.Init(Clock);
    if P.withRoots then raise Exception.Create('WithRoots=false ignored');
    for i := 0 to 20 do
    begin
      if P.Tiefe[i].Search then raise Exception.Create('Disabled roots still search soil depths');
      P.Tiefe[i].f_v := nil;
    end;
    P.CalcRates;
    Near(P.SRL.v, 0, 'Disabled roots have zero length');
    Near(P.SRL_eff.v, 0, 'Disabled roots have zero active length');
    Near(P.zr.v, 0, 'Disabled roots have zero depth');
    Near(P.RootAgeHead, 0, 'Disabled roots do not advance cohorts');
    for i := 1 to 20 do
    begin
      Near(P.Wld_arr[i].v, 0, 'Disabled layer RLD');
      Near(P.EffWld_arr[i].v, 0, 'Disabled layer effective RLD');
      Near(P.Wld_moments[i,1], 0, 'Disabled layer moments');
    end;

    P.OptWithRoots.Option := 'true';
    P.Init(Clock);
    if not P.withRoots then raise Exception.Create('WithRoots=true ignored');
    for i := 0 to 20 do
    begin
      if not P.Tiefe[i].Search then raise Exception.Create('Enabled roots do not search soil depths');
      P.Tiefe[i].f_v := @Depth[i];
    end;
    P.CalcRates;
    if P.SRL.v <= 0 then raise Exception.Create('Root growth did not resume');
  finally
    P.Free; Clock.Free;
  end;
end;
procedure TestPlant;
var P: TGrowthCurvePlantRoots; Clock: TMod;
  Depth: array[0..20] of Double; Temperature: Double; i: Integer; Expected: Double;
begin
  Clock := TMod.Create; P := TGrowthCurvePlantRoots.Create;
  try
    P.SowingDate.v := 10; P.HarvestDate.v := 100;
    P.TempSumEmerge.v := 0; P.Init(Clock);
    Temperature := 20; P.Temp.f_v := @Temperature;
    for i := 0 to 20 do begin Depth[i] := i*10; P.Tiefe[i].f_v := @Depth[i]; end;
    P.Parameters[DM, gr].v := 10; P.CurveTypes[DM] := UGrowthCurvePlant.Linear;
    P.fFineRoot0.v := 0.4; P.FFineRootDec.v := 0.001; P.TSum.v := 100;
    Clock.Time.v := 11; Clock.Time.c := 1;
    P.zr_0.v := 15; P.k_z.v := 0;
    P.CalcRates;
    Near(P.DMFineRoot.c, 3, 'Fine-root allocation from area DM growth');
    P.Integrate;
    Near(P.DMFineRoot.v, 3, 'Fine-root state is integrated');
    P.TSum.v := 100;
    Near(P.SRL.v, Logist_f(P.WL_max.v, P.WL_0.v, P.k_Wl.v, 100), 'Partial layer conserves growth-curve length');
    P.SRLcalc.Option := 'fromDMfineRoot'; P.DMFineRoot.v := 20;
    P.sp_RL.v := 7000; P.K_a.v := 1; P.CalcMoments.Option := 'true';
    P.VK_lrv_int.v := 100; P.CalcRates;
    Near(P.SRL.v, 14, 'Biomass root length conversion');
    Near(P.WL_arr[1].v, 14*10/15, 'Uniform full layer');
    Near(P.WL_arr[2].v, 14*5/15, 'Uniform partial layer');
    Expected := 0;
    for i := 1 to 10 do Expected := Expected + P.Wld_moments[2,i];
    Near(Expected/10, P.Wld_arr[2].v, 'Layer moment mean');
    Near(P.SRL_eff.v, P.SRL.v, 'Ageing disabled');
    P.Opt_RootAgeing.Option := 'true'; P.ActiveDuration.v := 2;
    P.CalcRates; P.CalcRates;
    Near(P.SRL_eff.v, 0, 'Unchanged roots expire after active duration');
    P.DMFineRoot.v := 30; P.CalcRates;
    Near(P.SRL_eff.v, 7, 'Only new biomass remains active');
    P.ActiveDuration.v := 0; P.CalcRates;
    Near(P.SRL_eff.v, 0, 'Zero active duration');
    P.CalcMoments.Option := 'false'; P.CalcRates;
    Near(P.WldStdDev_arr[1].v, 0, 'Disabling variation clears standard deviation');
    Near(P.Wld_moments[1,1], P.Wld_arr[1].v, 'Disabled variation retains layer mean');
    P.Parameters[DM, gr].v := -10; P.CalcRates;
    Near(P.DMFineRoot.c, 0, 'Negative DM growth does not remove roots');
    P.TSum.v := 500; P.CalcRates; Near(P.FFineRoot.v, 0, 'Allocation lower bound');
    Clock.Time.v := 100; P.CalcRates;
    Near(P.DMFineRoot.c, 0, 'Harvest stops fine-root accumulation');
    Near(P.SRL.v, 0, 'Harvest clears root length');
    Near(P.Wld_moments[1,1], 0, 'Harvest clears moments');
    P.Init(Clock); Near(P.ActiveRootLength[1], 0, 'Reinitialization clears cohorts');
  finally P.Free; Clock.Free; end;
end;
begin
  try TestCohorts; TestMoments; TestRootSwitch; TestPlant; Writeln('PASS: single root option, disable/re-enable, cohorts, moments, biomass allocation, layer conservation, harvest and reinitialization');
  except on E: Exception do begin Writeln(E.ClassName + ': ' + E.Message); Halt(1); end; end;
end.
