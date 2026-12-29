program NitrateRasterOwnershipTest;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  U2DSoilBaseClasses, USubmodRoot2DH2O, USubModRootNO3,
  URootObject;

procedure CheckNear(const Name: string; Actual, Expected: double);
begin
  if Abs(Actual - Expected) > 1E-12 then
    raise Exception.CreateFmt('%s: expected %.15g, got %.15g',
      [Name, Expected, Actual]);
end;

procedure Run;
var
  Model: TSubmodRoot2DH2ONO3;
  Geometry: TRasterData;
  Water: TRasterDataH2O;
  Nitrate: TRasterDataNO3;
  Root: TRootObjectIn2D;
  Sink, ExpectedConcentration: double;
  i, j: integer;
begin
  Model := TSubmodRoot2DH2ONO3.Create;
  try
    Geometry := Model.getRasterData;
    Water := Model.getWaterRasterData;
    Nitrate := Model.getNitrateRasterData;
    if (Water.Geometry <> Geometry) or (Nitrate.Geometry <> Geometry) or
      (Nitrate.Water <> Water) then
      raise Exception.Create('Fields do not share geometry and water');

    Geometry.Init(4, 3, 2, 3, 0, 0, 0);
    Water.Init(0.2);
    Nitrate.Init(0);
    Model.theta.v := 0.2;
    Model.Depth.v := 10;
    Model.NAmount.v := 30;
    Nitrate.InitConc;
    ExpectedConcentration := Cl_func(10, 0.2, 30);
    for i := 0 to Geometry.NCols + 1 do
      for j := 0 to Geometry.NRows + 1 do
        CheckNear('Initial concentration', Nitrate.C_xy[i, j], ExpectedConcentration);
    CheckNear('Water volume', Water.CellWaterAmount, 1.2);
    CheckNear('Water content unchanged', Water.Theta_xy[1, 1], 0.2);

    Model.Min_S.v := 2;
    Model.int_dt.v := 0.25;
    Model.NitrateUptakeFunction.Option := 'ConstInflux';
    Model.Imax.v := 0.5;
    Nitrate.Get_Sink(1, 1, Sink);
    CheckNear('Empty cell mineralization', Sink, 12);

    Root := TRootObjectIn2D.Create;
    Root.xi := 1;
    Root.yi := 1;
    Model.RootList.AddObject('0', Root);
    { Deliberately leave the legacy count at zero: the root list is authoritative. }
    Nitrate.Get_Sink(1, 1, Sink);
    CheckNear('Root cell net source', Sink, 11.5);
    CheckNear('Recorded influx', Root.NInflux, 0.5);
    CheckNear('Legacy per-call root amount', Root.NAmount, 0.5 * 14 / 1000 * 0.25);
    Nitrate.Get_Sink(2, 1, Sink);
    CheckNear('Neighbouring cell source', Sink, 12);

    Nitrate.createSteadyState(0.01);
    CheckNear('Concentration adjustment', Nitrate.C_xy[1, 1], ExpectedConcentration + 0.01);
    CheckNear('Separate water storage', Water.Theta_xy[1, 1], 0.2);
  finally
    Model.Free;
  end;
end;

begin
  try
    Run;
    Writeln('PASS: nitrate field ownership, initialization and cell sink routing');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
