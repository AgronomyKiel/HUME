/// <summary>Temperature, nitrogen and CO2 effects of THumeWheatDryMatter.</summary>
program WheatDryMatterTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState, UHumeWheatDryMatter;
type
  TProc = reference to procedure(D: THumeWheatDryMatter);

var Temp, TMin, TMax, Surface, Rad, LAI, SLN, OptSLN, EC, Plants, Ratio, CO2, StemMin, Stem, SumDTT, P5: Double;

procedure Near(A, B, Tolerance: Double; const Msg: string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B)>Tolerance) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]);
end;

procedure Check(OK: Boolean; const Msg: string);
begin
  if not OK then raise Exception.Create(Msg);
end;

procedure Defaults;
begin
  Temp:=15;TMin:=12;TMax:=18;Surface:=15;Rad:=20;LAI:=3;SLN:=1.2;OptSLN:=0;EC:=40;Plants:=250;
  Ratio:=1;CO2:=450;StemMin:=1;Stem:=2;SumDTT:=0;P5:=3;
end;

/// <summary>Calculates one day.</summary>
/// <param name="SeparateSurface">False: DryMatterTemp is linked to the mean air temperature itself.</param>
procedure Run(const NImpact, CO2Effect, Drought, TempEffect: string; SeparateSurface: Boolean; Final: TProc);
var D: THumeWheatDryMatter; C: TMod; Dir: string;
  procedure Link(V: TExternV; var X: Double);
  begin V.Search:=False;V.setPointer(@X);end;
begin
  Dir:=TPath.Combine(TPath.GetTempPath,TPath.GetGUIDFileName);TDirectory.CreateDirectory(Dir);
  D:=THumeWheatDryMatter.Create;C:=TMod.Create;
  try
    C.StateIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'state.ini'));
    C.ParamIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'param.ini'));
    C.OptionIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'option.ini'));
    D.Name:='DryMatter1';
    C.OptionIniFile.WriteString(D.Name,'optNimpact',NImpact);
    C.OptionIniFile.WriteString(D.Name,'optCO2',CO2Effect);
    C.OptionIniFile.WriteString(D.Name,'optDroughtimpact',Drought);
    C.OptionIniFile.WriteString(D.Name,'OptCalcTempEffect',TempEffect);
    C.Time.v:=1;C.Time.c:=1;D.SM_GlobMod:=C;D.Init(C);
    Link(D.TMPM,Temp);Link(D.TMPMN,TMin);Link(D.TMPMX,TMax);Link(D.GlobRad,Rad);Link(D.LAI,LAI);Link(D.GAI,LAI);
    if SeparateSurface then Link(D.DryMatterTemp,Surface) else Link(D.DryMatterTemp,Temp);
    Link(D.SLN,SLN);Link(D.optSLN,OptSLN);Link(D.EC,EC);Link(D.Plants,Plants);
    Link(D.SWMIN_pl,StemMin);Link(D.STMWT_pl,Stem);Link(D.SUMDTT5,SumDTT);Link(D.P5,P5);
    if D.TransIntRatio.Search then Link(D.TransIntRatio,Ratio);
    if D.CO2pp.Search then Link(D.CO2pp,CO2);
    D.CalcRates;D.Integrate;
    Final(D);
  finally D.Free;C.Free;TDirectory.Delete(Dir,True);end;
end;

/// <summary>The option NImpact reduces assimilation with the quadratic function of SLNI.</summary>
procedure TestNitrogen;
var Full: Double;
begin
  Defaults;
  Run('NoNImpact','NoCO2Effect','DroughtImpact','WangEngel',True,procedure(D:THumeWheatDryMatter) begin
    Near(D.CARBOred.v,1,0,'No reduction without N impact');Full:=D.PCARB.v;Check(Full>0,'Production');
  end);
  Run('NImpact','NoCO2Effect','DroughtImpact','WangEngel',True,procedure(D:THumeWheatDryMatter)
  var S: Double;
  begin
    S:=1.2/(3.74-0.228*3);
    Near(D.SLNI.v,S,1E-9,'SLNI');
    Near(D.CARBOred.v,-0.197+2.8*S-1.6*S*S,1E-9,'Reduction by N');
    Near(D.PCARB.v,Full*D.CARBOred.v,1E-9,'Production with N impact');
  end);
  Writeln('PASS: nitrogen limitation');
end;

/// <summary>The mean temperature is recalculated only within the submodel.</summary>
procedure TestTemperature;
const Mean=20*0.567+4*(1-0.567);
begin
  Defaults;Temp:=10;TMin:=4;TMax:=20;Surface:=5;
  Run('NoNImpact','NoCO2Effect','DroughtImpact','WangEngel',True,procedure(D:THumeWheatDryMatter)
  var A, X: Double;
  begin
    Near(Temp,10,0,'External mean temperature is not changed');
    A:=Ln(2)/Ln(35/20);X:=Power(Mean/20,A);
    Near(D.TempF.v,2*X-X*X,1E-9,'Wang-Engel factor of the recalculated temperature');
    Near(D.LUE.v,3.1*D.TempF.v,1E-9,'Light use efficiency');
  end);
  Run('NoNImpact','NoCO2Effect','DroughtImpact','Tranpzoidal',True,procedure(D:THumeWheatDryMatter) begin
    Near(Temp,10,0,'External mean temperature is not changed');
    Near(D.TempF.v,1,1E-9,'Trapezoidal factor');
  end);
  /// <summary>A mean above the recalculated value has no effect if no separate surface temperature is linked.</summary>
  Temp:=18;TMin:=4;TMax:=14;
  Run('NoNImpact','NoCO2Effect','DroughtImpact','WangEngel',False,procedure(D:THumeWheatDryMatter) begin
    Near(Temp,18,0,'External mean temperature is not changed');
    Near(D.LUE.v,3.1*D.TempF.v,1E-9,'No surface temperature');
  end);
  /// <summary>A warmer surface above the optimum reduces production.</summary>
  Temp:=20;TMin:=17;TMax:=23;Surface:=30;
  Run('NoNImpact','NoCO2Effect','DroughtImpact','Tranpzoidal',True,procedure(D:THumeWheatDryMatter) begin
    Near(D.LUE.v,3.1*5/15,1E-9,'Warm surface');
  end);
  Writeln('PASS: mean and surface temperature');
end;

/// <summary>The CO2 factor contains drought stress only with drought impact.</summary>
procedure TestCO2;
var Rise: Double;
begin
  Defaults;Rise:=Power(100,0.086);
  Ratio:=0.6;
  Run('NoNImpact','WithCO2Effect','DroughtImpact','WangEngel',True,procedure(D:THumeWheatDryMatter) begin
    Near(D.CO2_factor.v,(0.723+0.4*0.077)*Rise,1E-9,'CO2 factor with drought');
  end);
  Run('NoNImpact','WithCO2Effect','NoDroughtImpact','WangEngel',True,procedure(D:THumeWheatDryMatter) begin
    Near(D.CO2_factor.v,0.723*Rise,1E-9,'CO2 factor without drought impact');
    Near(D.SWDF.v,1,0,'No drought impact');
  end);
  Writeln('PASS: CO2 factor');
end;

begin
  try
    if (ParamCount=0) or (ParamStr(1)='nitrogen') then TestNitrogen;
    if (ParamCount=0) or (ParamStr(1)='temperature') then TestTemperature;
    if (ParamCount=0) or (ParamStr(1)='co2') then TestCO2;
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
