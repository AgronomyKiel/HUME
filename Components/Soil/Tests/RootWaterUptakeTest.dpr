/// <summary>Root water uptake of TSoilWaterModelR: drought ratios, psiRoot, Psicrit_corr and automatic irrigation.</summary>
program RootWaterUptakeTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState, USoilWaterMod,
  URootedSoil;
type
  TCheck = reference to procedure(S: TSoilWaterModelR; C: TMod);
const
  Methods: array[1..5] of string =
    ('Diffusion','Richards','Mixed','MixedHydrus','Capacity');
  SinkMethods: array[1..5] of string =
    ('Feddes','Psicrit','Psicrit_corr','nFKcrit','MFP');
var
  RLD: array[1..20] of Double;
  PotTrans, Interception, Zero, Emergence: Double;

procedure Near(A, B, Tol: Double; const Msg: string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B)>Tol) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]);
end;

procedure Check(Condition: Boolean; const Msg: string);
begin
  if not Condition then raise Exception.Create(Msg);
end;

procedure Link(E: THumeNumEntity; P: PDouble);
begin
  (E as TExternV).Search:=False;TExternV(E).setPointer(P);
end;

procedure SetPsi(S: TSoilWaterModelR; Layer: Integer; Psi: Double);
begin
  S.theta_arr[Layer].v:=S.WPar[Layer].b_psi_f(Psi);
  S.theta_new[Layer]:=S.theta_arr[Layer].v;
  S.WAmount[Layer].v:=S.theta_arr[Layer].v*S.Thick[Layer];
  S.psi_arr[Layer].v:=Psi;S.psi_new[Layer]:=Psi;
end;

procedure Day(S: TSoilWaterModelR; C: TMod);
begin
  S.CalcRates;S.Integrate;C.Time.v:=C.Time.v+C.Time.c;
end;

function Water(S: TSoilWaterModelR): Double;
var i: Integer;
begin
  Result:=S.PondedWater.v;
  for i:=1 to S.n_comp do Result:=Result+10*S.WAmount[i].v;
end;

/// <summary>Runs a check with a rooted profile of uniform tension and no exchange across its boundaries.</summary>
procedure Run(const Method, Sink: string; Psi: Double; Proc: TCheck);
var S:TSoilWaterModelR;C:TMod;F:string;i:Integer;
begin
  S:=TSoilWaterModelR.Create;C:=TMod.Create;F:=TPath.GetTempFileName;
  for i:=1 to 20 do RLD[i]:=1;
  PotTrans:=4;Interception:=0;
  try
    C.StateIniFile:=TMyIniFile.Create(F);C.Time.c:=1;
    S.OptIniMethod.Option:='parameter';S.OptWriteParsFromTexture.Option:='false';
    S.OptCompMethod.Option:=Method;S.OptLowerBoundary.Option:='NoFlux';
    S.ShowWarnings:=False;S.Opt_WithRoots:=True;
    S.SinkTermMethodOptStr.Option:=Sink;
    S.SM_GlobMod:=C;S.Init(C);
    Link(S.NetRain,@Zero);Link(S.Pot_Evap,@Zero);Link(S.PotTrans,@PotTrans);
    Link(S.Interzeption,@Interception);Link(S.EmergenceDay,@Emergence);
    for i:=1 to S.n_comp do Link(S.ExWld_arr[i],@RLD[i]);
    for i:=1 to S.n_comp+1 do SetPsi(S,i,Psi);
    try
      Proc(S,C);
    except on E:Exception do
      raise Exception.Create(Method+', '+Sink+': '+E.Message);
    end;
  finally S.Free;C.Free;DeleteFile(F);end;
end;

procedure TestDrought;
var Sink: string;
begin
  for Sink in SinkMethods do
    Run('Diffusion',Sink,20000,procedure(S:TSoilWaterModelR;C:TMod)
    var i:Integer;
    begin
      Day(S,C);
      Near(S.ActTrans.v,0,1E-9,'No uptake from dry soil');
      Near(S.TransRatio.v,0,1E-9,'TransRatio in dry soil');
      Near(S.TransIntRatio.v,0,1E-9,'TransIntRatio in dry soil');
      Interception:=1;Day(S,C);
      Near(S.TransIntRatio.v,0.2,1E-9,'TransIntRatio with interception');
      PotTrans:=0;Day(S,C);
      Near(S.TransRatio.v,1,0,'No stress without demand');
      PotTrans:=4;
      for i:=1 to 20 do RLD[i]:=0;
      Day(S,C);
      Near(S.TransRatio.v,1,0,'No stress without roots');
    end);
  Writeln('PASS: transpiration ratios in dry soil');
end;

procedure TestPsiRoot;
var Sink: string;
begin
  for Sink in SinkMethods do
    Run('Diffusion',Sink,100,procedure(S:TSoilWaterModelR;C:TMod)
    var i:Integer;
    begin
      for i:=3 to 20 do RLD[i]:=0;
      RLD[1]:=3;
      SetPsi(S,1,1000);
      S.act_n_comp:=S.n_comp;
      S.CalcSinks;
      Near(S.psiRoot.v,(3*3*S.Thick[1]+2*S.Thick[2])/(3*S.Thick[1]+S.Thick[2]),
        1E-9,'Mean pF weighted by root length');
      for i:=1 to 20 do RLD[i]:=0;
      S.CalcSinks;
      Near(S.psiRoot.v,0,0,'psiRoot without roots');
    end);
  Writeln('PASS: psiRoot');
end;

/// <summary>In moist soil every combination of methods has to supply the demand from the first day on.</summary>
procedure TestMoistSoil;
var Method, Sink: string;
begin
  for Method in Methods do for Sink in SinkMethods do
    Run(Method,Sink,100,procedure(S:TSoilWaterModelR;C:TMod)
    var i:Integer;
    begin
      for i:=1 to 3 do begin
        Day(S,C);
        Near(S.ActTrans.v,PotTrans,0.02,'Uptake from moist soil on day '+IntToStr(i));
      end;
    end);
  Writeln('PASS: uptake from moist soil with all water and sink methods');
end;

procedure TestIrrigation;
var Method: string;
begin
  for Method in Methods do begin
    Run(Method,'Feddes',600,procedure(S:TSoilWaterModelR;C:TMod)
    var i:Integer;W:Double;
    begin
      S.AutoIrriOptStr.Option:='yes';S.Autoirri_nFKcrit.v:=60;
      W:=Water(S);
      for i:=1 to 10 do begin
        Day(S,C);
        Near(S.theta_arr[1].v*S.Thick[1],S.WAmount[1].v,1E-12,'Water content of layer 1');
      end;
      Check(S.CumAutoIrrigation.v>0,'No irrigation');
      /// <remarks>The Richards method does not conserve mass by itself.</remarks>
      if not SameText(Method,'Richards') then
        Near(Water(S)-W,S.CumAutoIrrigation.v-S.CumTrans.v-S.CumRunoff.v,0.05,'Water balance');
    end);
    /// <remarks>The Richards method does not close the water balance of a saturated profile, with rain either.</remarks>
    if not SameText(Method,'Richards') then
      Run(Method,'Feddes',20,procedure(S:TSoilWaterModelR;C:TMod)
      var W:Double;
      begin
        PotTrans:=0;S.IrriAmount.v:=30;
        S.AutoIrriOptStr.Option:='yes';S.Autoirri_nFKcrit.v:=1000;
        W:=Water(S);
        Day(S,C);
        if not SameText(Method,'Capacity') then
          Check(S.theta_arr[1].v<=S.WPar[1].b_sat+1E-9,'Layer 1 above saturation');
        Near(Water(S)-W,S.CumAutoIrrigation.v-S.CumRunoff.v-
          10*S.Wflow_arr[S.n_comp+1].v,0.05,'Water balance with excess irrigation');
      end);
  end;
  Writeln('PASS: automatic irrigation with all water methods');
end;

/// <summary>Uptake ends in layers which are reached by a rising groundwater table.</summary>
procedure TestRisingGroundwater;
var Sink: string;
begin
  for Sink in SinkMethods do
    Run('Diffusion',Sink,150,procedure(S:TSoilWaterModelR;C:TMod)
    var i:Integer;Sum,Table:Double;
    begin
      S.OptLowerBoundary.Option:='Groundwater';S.Opt_Randbed:=Groundwatertable;
      Table:=195;Link(S.Groundwaterdepth,@Table);
      Day(S,C);
      Check(S.Sink_arr[15].v>0,'Uptake above the groundwater table');
      Table:=95;Day(S,C);
      Check(S.act_n_comp<12,'Groundwater table has risen');
      Sum:=0;
      for i:=1 to S.n_comp do begin
        Sum:=Sum+S.Sink_arr[i].v*10;
        if i>S.act_n_comp then Near(S.Sink_arr[i].v,0,0,'Uptake below the groundwater table');
      end;
      Near(Sum,S.ActTrans.v,0.05,'Layer uptake and transpiration');
    end);
  Writeln('PASS: uptake with rising groundwater table');
end;

/// <summary>The global water balance includes automatic irrigation.</summary>
procedure TestGlobalBalance;
begin
  Run('Diffusion','Feddes',600,procedure(S:TSoilWaterModelR;C:TMod)
  var i:Integer;Error0:Double;
  begin
    /// <remarks>Uptake below the balance depth is not part of the balance.</remarks>
    for i:=Trunc(S.bil_nr.v)+1 to 20 do RLD[i]:=0;
    C.Time.v:=C.Starttime+1;
    Day(S,C);Error0:=S.CumGlobalWaterBalance.v;
    S.AutoIrriOptStr.Option:='yes';S.Autoirri_nFKcrit.v:=60;
    for i:=1 to 5 do Day(S,C);
    Check(S.CumAutoIrrigation.v>1,'No irrigation');
    Near(S.CumGlobalWaterBalance.v,Error0,0.05,'Global water balance with irrigation');
  end);
  Writeln('PASS: global water balance with irrigation');
end;

/// <summary>Compares the water content at the root surface with the steady state solution for the uptake per cm of root.</summary>
procedure TestRootSurface;
begin
  Run('Diffusion','Psicrit_corr',300,procedure(S:TSoilWaterModelR;C:TMod)
  var Inflow,Expected:Double;
  begin
    RLD[1]:=0.5;S.Sink_arr[1].v:=0.05;S.Calcsink_red_f;
    /// <remarks>Uptake in cm3 per cm root and day at noon, 2.463 times the daily mean.</remarks>
    Inflow:=1.64221194*1.5*0.05/(0.5*S.Thick[1]);
    Expected:=Inflow/(2*Pi*S.WPar[1].Dw_f(S.theta_arr[1].v))*
      Ln(1/Sqrt(Pi*0.5)/(1.65*S.RootRad.v));
    Near(S.WcontDiff_arr[1].v,Expected,1E-9,'Water content difference to the root surface');
  end);
  Writeln('PASS: water content at the root surface');
end;

/// <summary>Values assigned to the former Feddes names do not affect the parameters in use.</summary>
procedure TestFormerFeddes;
begin
  Run('Diffusion','Feddes',300,procedure(S:TSoilWaterModelR;C:TMod)
  begin
    S.ShowWarnings:=True;S.HoriNdx1.v:=20;
    S.feddes_a.v:=100;S.Init(C);
    Near(S.psi2diff.v,400,0,'psi2diff unchanged');
    Near(S.feddes_a.v,400,0,'feddes_a shows the value in use');
  end);
  Writeln('PASS: former Feddes parameter names');
end;

begin
  Zero:=0;Emergence:=1;
  try
    if (ParamCount=0) or (ParamStr(1)='drought') then TestDrought;
    if (ParamCount=0) or (ParamStr(1)='psiroot') then TestPsiRoot;
    if (ParamCount=0) or (ParamStr(1)='moist') then TestMoistSoil;
    if (ParamCount=0) or (ParamStr(1)='irrigation') then TestIrrigation;
    if (ParamCount=0) or (ParamStr(1)='groundwater') then TestRisingGroundwater;
    if (ParamCount=0) or (ParamStr(1)='balance') then TestGlobalBalance;
    if (ParamCount=0) or (ParamStr(1)='surface') then TestRootSurface;
    if (ParamCount=0) or (ParamStr(1)='feddes') then TestFormerFeddes;
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
