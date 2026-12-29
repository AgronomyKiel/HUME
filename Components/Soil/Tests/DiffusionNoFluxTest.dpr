program DiffusionNoFluxTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState, USoilWaterMod;

procedure CheckNear(A, B, Tolerance: Double; const Msg: string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B) > Tolerance) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g', [Msg, A, B]);
end;

procedure Run(Power: Double; StaleBottomFlux: Boolean);
var
  Soil: TSoilWaterMod;
  Clock: TMod;
  IniFile: string;
  InitialStorage, Storage, InternalFlow: Double;
  Before: array[1..20] of Double;
  i, Day: Integer;
begin
  Soil := TSoilWaterMod.Create;
  Clock := TMod.Create;
  IniFile := TPath.GetTempFileName;
  try
    Clock.StateIniFile := TMyIniFile.Create(IniFile);
    Clock.Time.c := 1;
    Soil.OptIniMethod.Option := 'parameter';
    Soil.OptWriteParsFromTexture.Option := 'false';
    Soil.OptCompMethod.Option := 'Diffusion';
    Soil.OptLowerBoundary.Option := 'NoFlux';
    Soil.Power_f.v := Power;
    Soil.Max_dt.v := 0.001;
    Soil.Min_dt.v := 0.001;
    Soil.max_IterError.v := 1E-10;
    Soil.ShowWarnings := False;
    Soil.Init(Clock);
    Soil.NetRain.v := 0;
    Soil.Pot_Evap.v := 0;
    InitialStorage := 0;
    for i := 1 to Soil.n_comp + 1 do
    begin
      Soil.theta_arr[i].v := 0.3;
      Soil.theta_new[i] := 0.3;
      Soil.WAmount[i].v := 0.3 * Soil.Thick[i];
      Soil.psi_arr[i].v := Soil.WPar[i].psi_b_f(0.3);
      Soil.psi_new[i] := Soil.psi_arr[i].v;
      if i <= Soil.n_comp then
        InitialStorage := InitialStorage + Soil.WAmount[i].v;
    end;
    for Day := 1 to 3 do
    begin
      for i := 1 to Soil.n_comp do Before[i] := Soil.WAmount[i].v;
      // A stale boundary flux must not affect a closed profile.
      if StaleBottomFlux then
        Soil.WflowInt_arr[Soil.n_comp + 1].v := 123;
      Soil.CalcRates;
      Storage := 0;
      InternalFlow := 0;
      for i := 1 to Soil.n_comp do
      begin
        Storage := Storage + Soil.WAmount[i].v;
        CheckNear(Soil.WAmount[i].v - Before[i],
          (Soil.Wflow_arr[i].v - Soil.Wflow_arr[i + 1].v) * Clock.Time.c,
          1E-7, 'Layer storage change matches integrated fluxes');
        if i > 1 then InternalFlow := InternalFlow + Abs(Soil.Wflow_arr[i].v);
      end;
      CheckNear(Storage, InitialStorage, 1E-7, 'Closed-profile water conservation');
      CheckNear(Soil.Wflow_arr[Soil.n_comp + 1].v, 0, 0, 'Zero bottom flux');
      if InternalFlow <= 1E-8 then
        raise Exception.Create('Internal redistribution fluxes were not calculated');
      if Day = 1 then
        if Soil.theta_arr[Soil.n_comp].v < 0.3 then
          raise Exception.Create('Artificial bottom-layer drying');
    end;
    Writeln(Format('PASS: NoFlux conservation and layer fluxes, geometry power %.1f', [Power]));
  finally
    Soil.Free;
    Clock.Free;
    DeleteFile(IniFile);
  end;
end;

begin
  try
    Run(1.0, False);
    Run(1.5, False);
    Run(1.0, True);
    Run(1.5, True);
  except
    on E: Exception do
    begin
      Writeln(E.ClassName + ': ' + E.Message);
      Halt(1);
    end;
  end;
end.
