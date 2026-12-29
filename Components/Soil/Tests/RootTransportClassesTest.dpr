program RootTransportClassesTest;

{$APPTYPE CONSOLE}

uses System.SysUtils, UMod, U2DSoilBaseClasses, USubModRootH2O, USubModRootNO3, U2DSoilBaseClassNitrate;

type
  TWaterWithUptake = class(TSubmodRoot2DH2O)
  protected
    function WaterDiffusivity(X, Y: integer; ATheta: double): double; override;
    function WaterUptake(X, Y: integer; ATheta: double): double; override;
  end;

function TWaterWithUptake.WaterDiffusivity(X, Y: integer; ATheta: double): double;
begin
  Result := WaterDiffusionCoefficient.v;
end;

function TWaterWithUptake.WaterUptake(X, Y: integer; ATheta: double): double;
begin
  Result := 0.02;
end;

procedure Near(const Name: string; Actual, Expected: double);
begin
  if Abs(Actual - Expected) > 1E-10 then
    raise Exception.CreateFmt('%s: expected %.15g, got %.15g', [Name, Expected, Actual]);
end;

procedure Configure(Model: TSubmodRoot2D);
begin
  Model.dim_x.v := 4;
  Model.dim_y.v := 3;
  Model.dimensionX.v := 8;
  Model.dimensionY.v := 9;
  Model.gridWidth.v := 2;
  Model.gridHeight.v := 3;
  Model.IniTheta.v := 0.3;
  Model.ParMRLD.v := 0;
  Model.OutputXY.Option := 'no';
  Model.RootXYOutpDataFile.Option := 'missing-directory/root-output.dat';
end;

/// <summary>Use the same virtual Init entry point as TMod.InitAllSubMods.</summary>
procedure Initialize(Model: TSubmodel; var Clock: TMod);
begin
  Model.Init(Clock);
end;

procedure Run;
var
  Clock: TMod;
  Shared: TSubmodRoot2DWithWater;
  Legacy: TSubmodRootBaseNitrate;
  Base: TSubmodRootBase;
  Water: TWaterWithUptake;
  Nitrate: TSubmodRoot2DNO3;
  Combined: TSubmodRoot2DH2ONO3;
  X, Y: integer;
  Failed: boolean;
  OldTheta, OldAmount, OldCell: double;
begin
  FormatSettings.ShortDateFormat := 'dd.mm.yyyy';
  FormatSettings.DateSeparator := '.';
  Clock := TMod.Create;
  Shared := TSubmodRoot2DWithWater.Create;
  Legacy := TSubmodRootBaseNitrate.Create;
  Base := TSubmodRootBase.Create;
  Water := TWaterWithUptake.Create;
  Nitrate := TSubmodRoot2DNO3.Create;
  Combined := TSubmodRoot2DH2ONO3.Create;
  try
    /// <summary>The common base must not perform a nitrate/water division.</summary>
    if (Base.ParStrList.IndexOf('Ar') >= 0) or
      (Base.StateStrList.IndexOf('N_AmountSoil') >= 0) or
      (Base.VarStrList.IndexOf('De') >= 0) or
      (Base.OptionStrList.IndexOf('NitrateUptake_function') >= 0) then
      raise Exception.Create('Common base registered nitrate quantities');
    Base.IniTheta.v := 0;
    Initialize(Base, Clock);
    Legacy.IniTheta.v := 0.25;
    Legacy.Depth.v := 10;
    Legacy.ParMRLD.v := 0.4;
    Legacy.IniSoilNitrate.v := 45;
    Legacy.NMinerRate_kgNha.v := 1.4;
    Legacy.NUptakeratepot.v := 2;
    Initialize(Legacy, Clock);
    Near('1D water state retained', Legacy.WAmount.v, 2.5);
    Near('1D nitrate amount retained', Legacy.NAmount.v, 45);
    Near('1D concentration convention retained', Legacy.c_start.v, 18);
    Near('1D mineralization convention retained', Legacy.Min_S.v, 1.4);
    Near('1D influx convention retained', Legacy.Imax.v, 2 / 4E8);
    Configure(Shared);
    Initialize(Shared, Clock);
    Near('Base initialization geometry', Shared.getRasterData.ColWidth, 2);
    Near('Base initialization water', Shared.getWaterRasterData.Theta_xy[4, 3], 0.3);
    Shared.dim_x.v := 2;
    Shared.IniTheta.v := 0.25;
    Initialize(Shared, Clock);
    Near('Base reinitialization geometry', Shared.getRasterData.ColWidth, 4);
    Near('Base reinitialization water', Shared.getWaterRasterData.Theta_xy[2, 3], 0.25);
    Configure(Water);
    Configure(Nitrate);
    Configure(Combined);
    if (Water.StateStrList.IndexOf('N_AmountSoil') >= 0) or
      (Water.ParStrList.IndexOf('iniSoilNitrate') >= 0) or
      (Water.OptionStrList.IndexOf('NitrateUptake_function') >= 0) then
      raise Exception.Create('Water-only model registered nitrate quantities');
    if Water.OptionStrList.IndexOf('SteadyState') >= 0 then
      raise Exception.Create('Water-only model registered nitrate options');
    Water.WaterDiffusionCoefficient.v := 1;
    Initialize(Water, Clock);
    Near('Initial water depth', Water.WAmount.v, 3);
    Water.getWaterRasterData.Theta_xy[2, 2] := 0.42;
    Clock.Time.c := 0.1;
    Water.CalcRates;
    if Water.getWaterRasterData.Theta_xy[2, 2] >= 0.418 then
      raise Exception.Create('Water transport did not redistribute the peak');
    Near('Days-based uptake and redistribution', Water.theta.v, 0.308);
    Near('Water-depth accounting', Water.WAmount.v, 3.08);
    Near('Removed water per unit depth', Water.getWaterRasterData.LastWaterUptake, 0.144);
    Near('Water balance', Water.getWaterRasterData.WaterBalanceError, 0);
    Water.Integrate;
    Near('No double water integration', Water.WAmount.v, 3.08);
    OldTheta := Water.theta.v;
    OldAmount := Water.WAmount.v;
    OldCell := Water.getWaterRasterData.Theta_xy[2, 2];
    Water.MinTheta.v := 0.4;
    Failed := false;
    try Water.CalcRates;
    except on E: Exception do Failed := true; end;
    if not Failed then raise Exception.Create('Invalid water bounds accepted');
    Near('Rejected step theta', Water.theta.v, OldTheta);
    Near('Rejected step storage', Water.WAmount.v, OldAmount);
    Near('Rejected step field', Water.getWaterRasterData.Theta_xy[2, 2], OldCell);
    Water.MinTheta.v := 0;
    Clock.Time.c := 0;
    Water.CalcRates;
    Near('Zero step storage', Water.WAmount.v, OldAmount);
    Initialize(Water, Clock);
    Near('Water reinitialization', Water.theta.v, 0.3);
    Water.IniTheta.v := 0;
    Initialize(Water, Clock);
    Near('Dry water-only initialization without nitrate division', Water.WAmount.v, 0);

    Initialize(Nitrate, Clock);
    Initialize(Combined, Clock);
    if (Nitrate.getNitrateRasterData.Geometry <> Nitrate.getRasterData) or
      (Nitrate.getNitrateRasterData.Water <> Nitrate.getWaterRasterData) then
      raise Exception.Create('Nitrate borrowed fields do not match the owner');
    /// <summary>Regression: a decimal endpoint must terminate despite Win32 extended intermediates.</summary>
    Clock.Time.c := 1E-6;
    Nitrate.CalcRates;
    Combined.CalcRates;
    Nitrate.Integrate;
    Combined.Integrate;
    Near('Nitrate-only compatibility amount', Nitrate.NAmount.v, Combined.NAmount.v);
    for X := 0 to 5 do
      for Y := 0 to 4 do
      begin
        Near('Nitrate compatibility field', Nitrate.getNitrateRasterData.C_xy[X, Y],
          Combined.getNitrateRasterData.C_xy[X, Y]);
        Near('Nitrate leaves water fixed', Nitrate.getWaterRasterData.Theta_xy[X, Y], 0.3);
      end;
    OldAmount := Nitrate.NAmount.v;
    Clock.Time.c := 0;
    Nitrate.CalcRates;
    Near('Zero nitrate step', Nitrate.NAmount.v, OldAmount);
    Clock.Time.c := -1;
    Failed := false;
    try Nitrate.CalcRates;
    except on E: Exception do Failed := true; end;
    if not Failed then raise Exception.Create('Negative nitrate timestep accepted');
    Nitrate.NMinerRate_kgNha.v := 1.4;
    Nitrate.IniTheta.v := 0.25;
    Nitrate.IniSoilNitrate.v := 45;
    Initialize(Nitrate, Clock);
    Near('Nitrate reinitialization fixed water', Nitrate.getWaterRasterData.Theta_xy[1, 1], 0.25);
    Near('Nitrate reinitialization amount', Nitrate.NAmount.v, 45);
    Near('2D mineralization conversion', Nitrate.Min_S.v * (Nitrate.Depth.v * 1E8) * 86400, 100);
    Near('2D zero-root influx', Nitrate.Imax.v, 0);
    Near('Nitrate reinitialization', Nitrate.getNitrateRasterData.C_xy[1, 1],
      Cl_func(Nitrate.Depth.v, 0.25, Nitrate.IniSoilNitrate.v));
    Writeln('PASS: separate registrations, full initialization, water transport/uptake, accounting, rollback, reinitialization, nitrate compatibility and fixed water.');
  finally
    Combined.Free;
    Nitrate.Free;
    Water.Free;
    Shared.Free;
    Legacy.Free;
    Base.Free;
    Clock.Free;
  end;
end;

begin
  try Run;
  except on E: Exception do begin Writeln(E.ClassName, ': ', E.Message); Halt(1); end; end;
end.
