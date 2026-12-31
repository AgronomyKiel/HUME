/// <summary>Light dependent and late leaf senescence of THumeWheatLeafArea and limits of TDaylength.</summary>
program WheatLeafAreaTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.DateUtils, System.IOUtils, UMod, UState, Daylength, UHumeWheatLeafArea;

procedure Near(A, B, Tolerance: Double; const Msg: string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B)>Tolerance) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]);
end;

procedure Check(OK: Boolean; const Msg: string);
begin
  if not OK then raise Exception.Create(Msg);
end;

type
  TProc = reference to procedure(D: THumeWheatLeafArea; C: TMod);

var
  Zero, PAR, kPAR, LeafWt, LeafWt_m2, Growth, Plants, EC, Stage, ECEnd, Tsum, TMin, TMax, Phint, P5, Ratio, SENL: Double;

/// <summary>Creates the submodel, links all external values and runs the test.</summary>
procedure Run(Test: TProc);
var D: THumeWheatLeafArea; C: TMod; Dir: string; i: Integer;
  procedure Link(V: TExternV; var X: Double);
  begin V.Search:=False;V.setPointer(@X);end;
begin
  Zero:=0;PAR:=10;kPAR:=0.7;LeafWt:=0.4;Growth:=0.02;Plants:=250;EC:=35;Stage:=3;ECEnd:=39;Tsum:=15;TMin:=10;TMax:=20;
  Phint:=91.74;P5:=11.67;Ratio:=1;SENL:=0;LeafWt_m2:=LeafWt*Plants;
  Dir:=TPath.Combine(TPath.GetTempPath,TPath.GetGUIDFileName);TDirectory.CreateDirectory(Dir);
  D:=THumeWheatLeafArea.Create;C:=TMod.Create;
  try
    C.StateIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'state.ini'));
    C.ParamIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'param.ini'));
    C.OptionIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'option.ini'));
    D.Name:='LeafArea1';C.Time.v:=1;C.Time.c:=1;D.SM_GlobMod:=C;
    for i:=0 to D.ExternVStrList.Count-1 do Link(TExternV(D.ExternVStrList.Objects[i]),Zero);
    Link(D.PAR,PAR);Link(D.kPAR,kPAR);Link(D.LFWT_pl,LeafWt);Link(D.LFWT_m2,LeafWt_m2);Link(D.GROLF,Growth);
    Link(D.plants,Plants);Link(D.EC,EC);Link(D.ISTAGE,Stage);Link(D.EC_lgend,ECEnd);Link(D.TSumInc,Tsum);
    Link(D.TMPMN,TMin);Link(D.TMPMX,TMax);Link(D.Phint,Phint);Link(D.P5,P5);Link(D.TransIntRatio,Ratio);Link(D.SENL,SENL);
    D.Init(C);
    Test(D,C);
  finally D.Free;C.Free;TDirectory.Delete(Dir,True);end;
end;

/// <summary>The sustainable LAI is the LAI with the radiation Icrit below the canopy.</summary>
procedure TestLight;
begin
  Run(procedure(D: THumeWheatLeafArea; C: TMod)
  var i: Integer; Sustainable: Double;
  begin
    for i:=1 to 12 do begin D.LAI.v:=4;D.PLA.v:=1;Growth:=5;D.CalcRates;end;
    Near(D.avIcrop.v,10*Exp(-0.7*4),1E-9,'PAR below the canopy');
    Sustainable:=Ln(10/0.8)/0.7;
    Check((Sustainable>0) and (Sustainable<4),'Test case');
    Near(D.PLALR_l.v,(4-Sustainable)/20*1E4/250,1E-9,'Light dependent senescence');
    /// <summary>Only the actual LAI counts, not the thinner canopy of the days before.</summary>
    for i:=1 to 12 do begin D.LAI.v:=2;D.CalcRates;end;
    Near(D.PLALR_l.v,0,0,'No senescence of a thin canopy');
    D.LAI.v:=4;D.CalcRates;
    Near(D.avIcrop.v,10*Exp(-0.7*4),1E-9,'PAR below the actual canopy');
    Near(D.PLALR_l.v,(4-Sustainable)/20*1E4/250,1E-9,'Senescence without delay');
    /// <summary>The incident PAR is averaged over ten days.</summary>
    PAR:=5;D.CalcRates;
    Near(D.avIcrop.v,9.5*Exp(-0.7*4),1E-9,'Average of the incident PAR');
    Near(D.PLALR_l.v,(4-Ln(9.5/0.8)/0.7)/20*1E4/250,1E-9,'Senescence with averaged PAR');
    PAR:=10;
    /// <summary>No loss if the radiation below the canopy exceeds Icrit.</summary>
    for i:=1 to 12 do begin D.LAI.v:=3;D.CalcRates;end;
    Near(D.PLALR_l.v,0,0,'No senescence with sufficient light');
    /// <summary>Darkness: the whole leaf area is above the sustainable value.</summary>
    PAR:=0;for i:=1 to 12 do begin D.LAI.v:=4;D.CalcRates;end;
    Near(D.PLALR_l.v,4/20*1E4/250,1E-9,'Senescence without light');
  end);
  Writeln('PASS: light dependent senescence');
end;

/// <summary>After BBCH 65 the leaf mass follows the mass of the leaf layers without delay.</summary>
procedure TestLeafMass;
begin
  Run(procedure(D: THumeWheatLeafArea; C: TMod)
  var Day: Integer; Start, Loss, Layers: Double;
    /// <summary>One day in the sequence of the partitioning model.</summary>
    procedure OneDay;
    begin
      LeafWt_m2:=LeafWt*Plants;            // calculated before the rates
      D.CalcRates;
      Loss:=SENL;                          // senescence of the previous step
      LeafWt:=Max(0,LeafWt+Growth-Loss);
      D.Integrate;
      C.Time.v:=C.Time.v+1;
    end;
  begin
    Stage:=1;EC:=12;for Day:=1 to 20 do OneDay;
    Growth:=0;Stage:=4;EC:=60;for Day:=1 to 5 do OneDay;
    Check(D.LAI.v>1,'Leaf area');Start:=LeafWt;
    Stage:=5;EC:=70;
    /// <summary>In the first days the layers still contain the mass from before BBCH 65.</summary>
    for Day:=1 to 30 do begin
      Layers:=D.sumMLAL.v;
      OneDay;
      Check(SENL>=0,'Negative senescence of leaf mass');
      if Day>12 then Near(LeafWt*Plants,Layers,1E-9,'Leaf mass and mass of the leaf layers');
    end;
    Check(LeafWt<0.9*Start,'Leaf mass decreases');
    /// <summary>At maturity the remaining leaf mass is lost exactly once.</summary>
    Stage:=6;EC:=91;Start:=LeafWt+0;Layers:=0;
    for Day:=1 to 4 do begin OneDay;Layers:=Layers+Loss;end;
    Near(LeafWt,0,1E-12,'No leaf mass after maturity');
    Near(Layers,Start,1E-9,'Loss of leaf mass at maturity');
    Near(SENL,0,1E-12,'No senescence without leaf mass');
  end);
  Writeln('PASS: leaf mass during grain filling');
end;

/// <summary>Daylength is limited to 0 to 24 h at high latitudes.</summary>
procedure TestDaylength;
var D: TDaylength; C: TMod;
  procedure Calc(Latitude, Date: Double);
  begin D.Latitude.v:=Latitude;C.Time.v:=Date;D.GlobTime:=C.Time;D.CalcVars;end;
begin
  D:=TDaylength.Create;C:=TMod.Create;
  try
    Calc(54.3,EncodeDate(2011,6,21));
    Near(D.DayLength.v,16.95,0.01,'Daylength in Kiel');Near(D.DayLengthp.v,18.30,0.01,'Photoperiod in Kiel');
    Calc(70,EncodeDate(2011,6,21));
    Near(D.DayLength.v,24,1E-9,'Midsummer');Near(D.DayLengthp.v,24,1E-9,'Photoperiod in midsummer');
    Calc(70,EncodeDate(2011,12,21));
    Near(D.DayLength.v,0,1E-9,'Midwinter');Check(D.DayLengthp.v>0,'Twilight in midwinter');
  finally D.Free;C.Free;end;
  Writeln('PASS: daylength at high latitudes');
end;

begin
  try
    if (ParamCount=0) or (ParamStr(1)='light') then TestLight;
    if (ParamCount=0) or (ParamStr(1)='mass') then TestLeafMass;
    if (ParamCount=0) or (ParamStr(1)='daylength') then TestDaylength;
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
