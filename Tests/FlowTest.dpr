/// <summary>Regression test for flows (TFlow) between state variables.</summary>
program FlowTest;
{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Math, UState, UMod;

type
  /// <summary>Three pools with an input, a transfer with respiration losses and an output.</summary>
  TPools = class(TSubmodel)
  public
    A, B, C: TState;
    Input, AB, BC, Loss: TFlow;
    /// <summary>Rate calculation: explicit rates are only used for comparison.</summary>
    WithFlows: Boolean;
    procedure CreateAll; override;
    procedure CalcRates; override;
  end;

  /// <summary>Pools whose flows are set directly by the test.</summary>
  TManual = class(TSubmodel)
  public
    A, B, C: TState;
    F1, F2: TFlow;
    D1, D2: Double;
    procedure CreateAll; override;
    procedure CalcRates; override;
  end;

procedure TPools.CreateAll;
begin
  inherited CreateAll;
  SetEntityDeclarationClass(TPools);
  WithFlows := True;
  StateCreate('A', '[g]', 100, False, A);
  StateCreate('B', '[g]', 10, False, B);
  StateCreate('C', '[g]', 0, False, C);
  FlowCreate('Input', '[g/d]', nil, A, Input, 'input');
  FlowCreate('AB', '[g/d]', A, B, AB, 'transfer with respiration', 0.6);
  FlowCreate('BC', '[g/d]', B, C, BC, 'transfer');
  FlowCreate('Loss', '[g/d]', C, nil, Loss, 'output');
end;

procedure TPools.CalcRates;
begin
  if WithFlows then
  begin
    Input.v := 2;
    AB.v := 0.1 * A.v;
    BC.v := 0.05 * B.v;
    Loss.v := 0.02 * C.v;
  end
  else
  begin
    A.c := 2 - 0.1 * A.v;
    B.c := 0.6 * 0.1 * A.v - 0.05 * B.v;
    C.c := 0.05 * B.v - 0.02 * C.v;
  end;
end;

procedure TManual.CreateAll;
begin
  inherited CreateAll;
  SetEntityDeclarationClass(TManual);
  StateCreate('MA', '[g]', 10, False, A);
  StateCreate('MB', '[g]', 0, False, B);
  StateCreate('MC', '[g]', 0, False, C);
  FlowCreate('F1', '[g/d]', A, B, F1);
  FlowCreate('F2', '[g/d]', A, C, F2);
end;

procedure TManual.CalcRates;
begin
  F1.v := D1;
  F2.v := D2;
end;

procedure Check(Condition: Boolean; const Msg: string);
begin
  if not Condition then
    raise Exception.Create(Msg);
end;

procedure Near(Actual, Expected: Double; const Msg: string);
begin
  if IsNan(Actual) or (Abs(Actual - Expected) > 1E-10 * Max(1, Abs(Expected))) then
    raise Exception.CreateFmt('%s: %.15g <> %.15g', [Msg, Actual, Expected]);
end;

procedure Add(Model: TMod; Submodel: TSubmodel; const AName: string);
var
  i: Integer;
begin
  Submodel.Name := AName;
  Submodel.submodname := AName;
  Submodel.GlobMod := Model;
  Submodel.IsActive := True;
  Model.SubModStrList.AddObject(AName, Submodel);
  // use the default values, there is no Ini-file with initial states
  for i := 0 to Submodel.StateStrList.Count - 1 do
    TState(Submodel.StateStrList.Objects[i]).ReadFromIniFile := False;
end;

procedure TestPools;
var
  Model: TMod;
  P, Explicit: TPools;
  Run, i: Integer;
  CumInput, CumLoss, CumResp: Double;
  Variable: TVar;
  SubName: string;
  Found: Boolean;
begin
  Model := TMod.Create;
  P := TPools.Create;
  Explicit := TPools.Create;
  Add(Model, P, 'WithFlows');
  Add(Model, Explicit, 'Explicit');
  Explicit.WithFlows := False;
  Check(P.FlowStrList.Count = 4, 'All flows registered in the flow list');
  Check(P.VarStrList.IndexOf('AB') >= 0, 'Flows registered as variables');
  Check(P.AB.DeclarationClassName = 'TPools', 'Declaration class recorded');
  Model.GetVariable('BC', Variable, SubName, Found);
  Check(Found and (Variable = P.BC), 'Flow found as variable of the model');
  for Run := 1 to 2 do
  begin
    P.Init(Model);
    Explicit.Init(Model);
    Model.Time.v := 0;
    Model.Time.c := 0.5;
    CumInput := 0; CumLoss := 0; CumResp := 0;
    for i := 1 to 200 do
    begin
      Model.EachTimeStepCalculations;
      CumInput := CumInput + P.Input.v * Model.Time.c;
      CumLoss := CumLoss + P.Loss.v * Model.Time.c;
      CumResp := CumResp + P.AB.v * (1 - P.AB.TransferFactor) * Model.Time.c;
      Near(P.A.v, Explicit.A.v, 'State A as with explicit rates');
      Near(P.B.v, Explicit.B.v, 'State B as with explicit rates');
      Near(P.C.v, Explicit.C.v, 'State C as with explicit rates');
      Near(P.B.c, Explicit.B.c, 'The rate contains the flows');
      Near(P.B.FlowRate, P.B.c, 'Net rate of the flows');
    end;
    Near(P.A.v + P.B.v + P.C.v + CumLoss + CumResp - CumInput, 110, 'Mass balance');
  end;
end;

procedure TestRates;
var
  Model: TMod;
  M: TManual;
  i: Integer;
begin
  Model := TMod.Create;
  M := TManual.Create;
  Add(Model, M, 'Manual');
  M.Init(Model);
  Model.Time.c := 1;
  // a rate set only once by the submodel must not accumulate the flows
  M.A.c := 0.5;
  M.D1 := 1;
  for i := 1 to 4 do
  begin
    Model.EachTimeStepCalculations;
    Near(M.A.c, -0.5, 'Own rate plus flow');
  end;
  Near(M.A.v, 8, 'Own rate and flow integrated');
  Near(M.B.v, 4, 'Sink of the flow');
  // negative flow: reverse direction
  M.D1 := -2;
  Model.EachTimeStepCalculations;
  Near(M.A.v, 10.5, 'Reversed flow, source');
  Near(M.B.v, 2, 'Reversed flow, sink');
  // initialization clears the rates and flows
  M.Init(Model);
  M.D1 := 0;
  Model.EachTimeStepCalculations;
  Near(M.A.v, 10, 'No rate left after initialization');
end;

procedure TestLimit;
var
  Model: TMod;
  M: TManual;
begin
  Model := TMod.Create;
  M := TManual.Create;
  Add(Model, M, 'Manual');
  Model.Time.c := 0.5;
  M.D1 := 30;
  M.D2 := 10;
  // without limitation the source becomes negative
  M.Init(Model);
  Model.EachTimeStepCalculations;
  Near(M.A.v, -10, 'Unlimited flows');
  // common reduction of both flows: 10 g available in 0.5 d
  M.F1.LimitToSource := True;
  M.F2.LimitToSource := True;
  M.Init(Model);
  Model.EachTimeStepCalculations;
  Near(M.A.v, 0, 'Source emptied');
  Near(M.B.v, 7.5, 'Share of the first flow');
  Near(M.C.v, 2.5, 'Share of the second flow');
  Near(M.F1.v, 15, 'Reduced flow');
  Near(M.F1.Demand, 30, 'Requested flow');
  Model.EachTimeStepCalculations;
  Near(M.F1.v, 0, 'No flow from an empty source');
  Near(M.B.v, 7.5, 'Sink of an empty source');
  // an unlimited flow has priority, the own rate of the state is considered
  M.F1.LimitToSource := False;
  M.Init(Model);
  M.D1 := 12;
  M.A.c := 2;
  Model.EachTimeStepCalculations;
  Near(M.F1.v, 12, 'Unlimited flow unchanged');
  Near(M.F2.v, 10, 'Exactly the available amount');
  Near(M.A.v, 0, 'Source emptied by both flows');
  // sufficient amount: no reduction
  M.Init(Model);
  M.D1 := 1;
  M.D2 := 2;
  Model.EachTimeStepCalculations;
  Near(M.F2.v, 2, 'No unnecessary reduction');
  // reversed limited flow: limited by the state which loses mass
  M.Init(Model);
  M.D1 := 0;
  M.D2 := -5;
  M.C.v := 1;
  Model.EachTimeStepCalculations;
  Near(M.F2.v, -2, 'Reversed flow limited');
  Near(M.C.v, 0, 'Losing state emptied');
  Near(M.A.v, 11, 'Gaining state');
end;

procedure TestSubmodels;
var
  Model: TMod;
  M: TManual;
  P: TPools;
begin
  Model := TMod.Create;
  M := TManual.Create;
  P := TPools.Create;
  Add(Model, M, 'Manual');
  Add(Model, P, 'Pools');
  P.WithFlows := False;
  M.Init(Model);
  P.Init(Model);
  Model.Time.c := 1;
  M.F1.Sink := P.C;
  M.D1 := 3;
  Model.EachTimeStepCalculations;
  Near(M.A.v, 7, 'Source in the first submodel');
  Near(P.C.v, 3 + 0.5, 'Sink in the second submodel, in addition to its own rate');
  P.IsActive := False;
  Model.EachTimeStepCalculations;
  Near(M.A.v, 7, 'No flow to an inactive submodel');
  Near(M.F1.v, 0, 'Flow to an inactive submodel is zero');
end;

procedure TestErrors;
var
  Model: TMod;
  M: TManual;

  procedure MustFail(const Msg: string);
  var
    Failed: Boolean;
  begin
    Failed := False;
    try
      Model.ApplyAllFlows;
    except
      on E: Exception do
        Failed := Pos('"F1"', E.Message) > 0;
    end;
    Check(Failed, Msg);
    Near(M.A.c, 0, 'Rates unchanged after an error');
  end;

begin
  Model := TMod.Create;
  M := TManual.Create;
  Add(Model, M, 'Manual');
  M.Init(Model);
  Model.Time.c := 1;
  M.F2.v := 1;
  M.F1.Sink := M.A;
  MustFail('Identical source and sink');
  M.F1.Source := nil;
  M.F1.Sink := nil;
  MustFail('Neither source nor sink');
  M.F1.Source := M.A;
  M.F1.Sink := M.B;
  M.F1.TransferFactor := -1;
  MustFail('Negative transfer factor');
  M.F1.TransferFactor := 0.5;
  M.F1.v := -1;
  MustFail('Negative flow with losses');
end;

begin
  try
    TestPools;
    TestRates;
    TestLimit;
    TestSubmodels;
    TestErrors;
    Writeln('PASS: balance, comparison with explicit rates, limitation, submodels and errors');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName + ': ' + E.Message);
      Halt(1);
    end;
  end;
end.
