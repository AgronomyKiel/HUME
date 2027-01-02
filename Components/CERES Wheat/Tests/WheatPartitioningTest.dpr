/// <summary>Daily nitrogen and dry matter balance of THumeWheatPartitioning and the period of Q45.</summary>
program WheatPartitioningTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState, UHumeWheatPartitioning;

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
  TWheat = class(THumeWheatPartitioning)
  end;
  TProc = reference to procedure(D: TWheat; C: TMod);

var
  Zero, EC, Stage, XStage, Carbo, Temp, Rad, Day, LAI, SLA, P5, kPAR, Drought, PAR, SenRate, Ratio, pF: Double;
  Layer, Area: array[1..4] of Double;

/// <summary>Creates the submodel, links all external values and runs the test.</summary>
procedure Run(Test: TProc);
var D: TWheat; C: TMod; Dir: string; i: Integer;
  procedure Link(V: TExternV; var X: Double);
  begin V.Search:=False;V.setPointer(@X);end;
begin
  Zero:=0;EC:=10;Stage:=1;XStage:=1;Carbo:=0.02;Temp:=12;Rad:=15;Day:=100;LAI:=3;SLA:=200;P5:=11.67;kPAR:=0.7;
  Drought:=0;PAR:=40;SenRate:=0;Ratio:=1;pF:=2;
  Dir:=TPath.Combine(TPath.GetTempPath,TPath.GetGUIDFileName);TDirectory.CreateDirectory(Dir);
  D:=TWheat.Create;C:=TMod.Create;
  try
    C.StateIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'state.ini'));
    C.ParamIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'param.ini'));
    C.OptionIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'option.ini'));
    D.Name:='Partitioning1';C.Time.v:=1;C.Time.c:=1;D.SM_GlobMod:=C;
    for i:=0 to D.ExternVStrList.Count-1 do Link(TExternV(D.ExternVStrList.Objects[i]),Zero);
    Link(D.EC,EC);Link(D.ISTAGE,Stage);Link(D.XSTAGE,XStage);Link(D.CARBO,Carbo);Link(D.TEMPM,Temp);
    Link(D.GlobRad,Rad);Link(D.DayOfYear,Day);Link(D.LAI,LAI);Link(D.potSLA,SLA);Link(D.avSLA,SLA);Link(D.P5,P5);
    Link(D.kPAR,kPAR);Link(D.fdsen,Drought);Link(D.TransIntRatio,Ratio);Link(D.PSIroot,pF);
    for i:=1 to 4 do begin Link(D.MLAL[i],Layer[i]);Link(D.LAL[i],Area[i]);Link(D.PARi[i],PAR);end;
    D.Init(C);
    Test(D,C);
  finally D.Free;C.Free;TDirectory.Delete(Dir,True);end;
end;

function NChange(D: TWheat): Double;
begin
  Result:=D.NLeaf_pl.c+D.NStem_pl.c+D.NGrain_pl.c+D.NSen_pl.c+D.NStoragepool_pl.c+D.NRoot_pl.c;
end;

/// <summary>One day; the leaf layers contain the leaf mass without the senescent part.</summary>
procedure OneDay(D: TWheat; C: TMod);
var i: Integer;
begin
  D.CalcVars;
  D.SENL.v:=SenRate*D.LFWT_pl.v;
  for i:=1 to 4 do begin Layer[i]:=(D.LFWT_pl.v-D.SENL.v)*D.Plants.v/4;Area[i]:=LAI/4;end;
  D.CalcRates;
  /// <summary>All assimilates are found in the organs on every day.</summary>
  Near(D.LFWT_pl.c+D.STMWT_pl.c+D.GRNWT_pl.c+D.Senwt_pl.c+D.SEEDRV.c+D.RTWT_pl.c,Carbo,1E-12,
    Format('Dry matter balance at BBCH %.1f',[EC]));
  /// <summary>No N disappears from the plant.</summary>
  Check(NChange(D)>-1E-12,Format('Loss of plant N at BBCH %.1f: %.6g',[EC,NChange(D)]));
end;

/// <summary>Growth with senescence until BBCH 50.</summary>
procedure Vegetative(D: TWheat; C: TMod);
begin
  while EC<50 do begin
    if EC>=30 then Stage:=2;
    if EC<37 then SenRate:=0.02 else SenRate:=0;
    OneDay(D,C);D.Integrate;EC:=EC+0.5;
  end;
  Check(D.Senwt_pl.v>0,'Senescent dry matter');
end;

/// <summary>Without growth, the plant N is constant from BBCH 50 until maturity.</summary>
procedure TestBalance(const Name: string; DroughtPart: Double);
begin
  Run(procedure(D: TWheat; C: TMod)
  var RootN, StrawN, GrainN: Double;
  begin
    Vegetative(D,C);
    Check(D.TEMPsum.v<D.TTfRootN.v,'N release of the roots continues');
    Carbo:=0;Stage:=3;SenRate:=0.01;D.RNS.v:=0;
    while EC<65 do begin
      OneDay(D,C);Near(NChange(D),0,1E-12,Format('N balance at BBCH %.1f',[EC]));D.Integrate;EC:=EC+1;
    end;
    Check(D.NGrain_pl.v>0,'Initial grain N');
    /// <summary>Grain filling with falling structural N concentration and leaf senescence.</summary>
    Stage:=5;XStage:=5;SenRate:=0.06;Drought:=DroughtPart;
    while EC<90 do begin
      OneDay(D,C);Near(NChange(D),0,1E-12,Format('N balance at BBCH %.1f',[EC]));D.Integrate;EC:=EC+0.6;XStage:=XStage+0.022;
    end;
    Check(D.GPSM.v>0,'Grain number');
    /// <summary>Root N remains in the roots at maturity.</summary>
    EC:=91;Stage:=6;SenRate:=0;D.CalcVars;
    RootN:=D.NRoot_pl.v;GrainN:=D.NGrain_pl.v;StrawN:=D.NLeaf_pl.v+D.NStem_pl.v+D.NStoragepool_pl.v+D.NSen_pl.v;
    OneDay(D,C);D.Integrate;OneDay(D,C);D.Integrate;D.CalcVars;
    Check(RootN>0,'Root N');Near(D.NRoot_pl.v,RootN,1E-12,'Root N at maturity');
    Near(D.NSen_pl.v,StrawN,1E-12,'Straw N at maturity');Near(D.NGrain_pl.v,GrainN,1E-12,'Grain N at maturity');
    Near(D.NStoragepool_pl.v,0,1E-12,'No mobile N after maturity');
    Near(D.NHI.v,GrainN/(GrainN+StrawN),1E-9,'N harvest index');
  end);
  Writeln('PASS: '+Name);
end;

/// <summary>Mobile N covers the leaf demand first; senescence does not increase the uptake.</summary>
procedure TestLeafDemand;
begin
  Run(procedure(D: TWheat; C: TMod)
  var i: Integer;
  begin
    D.maxNNI.v:=0;D.TTfRootN.v:=0;
    EC:=15;for i:=1 to 10 do begin OneDay(D,C);D.Integrate;end;
    EC:=30;Stage:=2;for i:=1 to 20 do begin OneDay(D,C);D.Integrate;end;
    D.NStoragepool_pl.v:=0.05;SenRate:=0.02;
    OneDay(D,C);
    Check(D.NLeaf_pl.c+D.SENL.v*D.NcLeaf.v/100>0,'Leaf N demand');Check(D.SENL.v>0,'Senescence');
    Near(NChange(D),0,1E-12,'No uptake with sufficient mobile N');
  end);
  Writeln('PASS: leaf N demand with senescence');
end;

/// <summary>Little mobile N and senescence at the beginning of grain filling.</summary>
procedure TestFirstGrainFillingDay;
begin
  Run(procedure(D: TWheat; C: TMod)
  begin
    Vegetative(D,C);
    Carbo:=0;Stage:=3;SenRate:=0.01;D.RNS.v:=0;D.TTfRootN.v:=0;
    while EC<64 do begin OneDay(D,C);D.Integrate;EC:=EC+1;end;
    D.NStoragepool_pl.v:=1E-5;SenRate:=0.1;OneDay(D,C);D.Integrate;
    Check(D.GPSM.v<=0,'Before grain filling');
    /// <summary>The mobile N does not cover the leaf N lost on the previous day.</summary>
    EC:=65;Stage:=5;XStage:=5.5;SenRate:=0;
    OneDay(D,C);Check(D.GPSM.v>0,'First day of grain filling');
    Near(NChange(D),0,1E-12,'N balance on the first day of grain filling');
  end);
  Writeln('PASS: first day of grain filling');
end;

/// <summary>Leaf mass transferred at maturity is not lost again on the next day.</summary>
procedure TestMaturityTransfer;
begin
  Run(procedure(D: TWheat; C: TMod)
  var Remaining, Dead, DeadN: Double;
  begin
    Vegetative(D,C);Carbo:=0;EC:=91;Stage:=6;
    OneDay(D,C);Remaining:=D.LFWT_pl.v;D.Integrate;
    Check(Remaining>0,'Leaf mass before the transfer');Dead:=D.Senwt_pl.v;DeadN:=D.NSen_pl.v;
    /// <summary>The leaf area model reports the emptied layers one step later.</summary>
    D.CalcVars;D.SENL.v:=Remaining;D.CalcRates;D.Integrate;
    Near(D.Senwt_pl.v,Dead,1E-12,'Senescent dry matter after the transfer');
    Near(D.NSen_pl.v,DeadN,1E-12,'Senescent N after the transfer');
    Near(D.STMWT_pl.v,0,1E-12,'No stem mass after the transfer');Near(D.SENL.v,0,0,'No senescence without leaf mass');
  end);
  Writeln('PASS: transfer at maturity');
end;

/// <summary>Roots far below their N target do not withdraw N from the shoot or its mobile N when the uptake is limited.</summary>
procedure TestRootNGain;
  procedure Limited(const Name: string; UptakePart: Double; Mobile: Boolean);
  begin
    Run(procedure(D: TWheat; C: TMod)
    var Leaf, Stem, Storage, Root, Uptake: Double;
    begin
      Vegetative(D,C);
      D.NRoot_pl.v:=0.5*D.NRoot_pl.v;if not Mobile then D.NStoragepool_pl.v:=0;OneDay(D,C);
      Leaf:=D.NLeaf_pl.c;Stem:=D.NStem_pl.c;Storage:=D.NStoragepool_pl.c;Root:=D.NRoot_pl.c;
      Check(Root>0.5*D.NDemand_pl.v,Name+': roots dominate the demand');
      Uptake:=UptakePart*D.NDemand_pl.v;D.Ndef.v:=(D.NDemand_pl.v-Uptake)*D.Plants.v;
      D.setNimpact;
      Check(D.NRoot_pl.c>0,Name+': root N gain');Check(D.NRoot_pl.c<Root,Name+': reduced root N gain');
      Check(D.NLeaf_pl.c+D.NStem_pl.c+D.NStoragepool_pl.c>=-1E-12,
        Format('%s: N withdrawn from the shoot: %.6g',[Name,D.NLeaf_pl.c+D.NStem_pl.c+D.NStoragepool_pl.c]));
      Check((D.NLeaf_pl.c<=Leaf+1E-12) and (D.NStem_pl.c<=Stem+1E-12) and (D.NStoragepool_pl.c<=Storage+1E-12),
        Name+': not more N than demanded');
      Near(NChange(D),Uptake,1E-12,Name+': N balance');Near(D.Nbal.v,0,1E-12,Name+': Nbal');
    end);
  end;
begin
  Limited('low uptake',0.1,False);Limited('medium uptake',0.5,False);Limited('small deficit',0.98,False);
  Limited('mobile N, low uptake',0.1,True);Limited('mobile N, small deficit',0.98,True);
  Writeln('PASS: root N gain with limited uptake');
end;

/// <summary>An N deficit releases at most the fraction maxNRootRelease of the root N above the structural N per day.</summary>
procedure TestRootNRelease;
  procedure Released(const Name: string; MaxRelease: Double; LimitReached: Boolean);
  begin
    Run(procedure(D: TWheat; C: TMod)
    var Free, Uptake: Double;
    begin
      Vegetative(D,C);
      D.maxNRootRelease.v:=MaxRelease;D.NStoragepool_pl.v:=0;OneDay(D,C);
      /// <summary>High demand of the leaves and nearly no uptake.</summary>
      D.NRoot_pl.c:=0;D.NLeaf_pl.c:=D.NLeaf_pl.c+0.05;D.NDemand_pl.v:=NChange(D);
      Free:=D.NRoot_pl.v-D.RTWT_pl.v*D.NcStruc.v/100;Check(Free>0,Name+': releasable root N');
      Uptake:=0.01*D.NDemand_pl.v;D.Ndef.v:=(D.NDemand_pl.v-Uptake)*D.Plants.v;
      D.setNimpact;
      Check(D.NRoot_pl.c<0,Name+': root N release');
      Check(D.NRoot_pl.c>=-MaxRelease*Free-1E-12,Format('%s: release %.6g of %.6g',[Name,-D.NRoot_pl.c,Free]));
      if LimitReached then Near(D.NRoot_pl.c,-MaxRelease*Free,1E-12,Name+': release at the limit');
      Near(NChange(D),Uptake,1E-12,Name+': N balance');Near(D.Nbal.v,0,1E-12,Name+': Nbal');
    end);
  end;
begin
  Released('default',0.1,True);Released('5 percent',0.05,True);Released('no limit',1,False);
  Writeln('PASS: root N release with N deficit');
end;

/// <summary>The demand for luxury N ends at EC_LuxNend or at the start of grain filling, independent of EC_LGend.</summary>
procedure TestLuxuryN;
  procedure Demand(const Name: string; EndEC, AtEC: Double; Expected: Boolean);
  begin
    Run(procedure(D: TWheat; C: TMod)
    var Limit, Total: Double;
    begin
      D.EC_LuxNend.v:=EndEC;
      Vegetative(D,C);
      EC:=AtEC;if EC>=65 then begin Stage:=5;XStage:=5;end else Stage:=3;
      OneDay(D,C);
      /// <summary>Half of the leaf and stem N leaves a gap to the maximum shoot N.</summary>
      Limit:=5.35*Power(D.TSDM_m2.v/100,-0.442)/100*D.TSDM_m2.v*D.maxNNI.v;
      D.NStem_pl.v:=D.NStem_pl.v*0.5;D.NLeaf_pl.v:=D.NLeaf_pl.v*0.5;D.NStoragepool_pl.v:=0;
      D.CalcVars;OneDay(D,C);
      Total:=(D.NStem_pl.c+D.NLeaf_pl.c)*D.Plants.v;
      if Expected then begin
        Near(D.maxNShoot_m2.v,Limit,1E-9,Name+': maximum shoot N');
        Check(Total>=Limit-D.NShoot_m2.v-1E-9,Format('%s: luxury N demand %.6g of %.6g',[Name,Total,Limit-D.NShoot_m2.v]));
      end else
        Check(Total<Limit-D.NShoot_m2.v,Format('%s: no luxury N demand, %.6g of %.6g',[Name,Total,Limit-D.NShoot_m2.v]));
    end);
  end;
begin
  Demand('BBCH 50, end at 65',65,50,True);Demand('BBCH 50, end at 39',39,50,False);Demand('BBCH 66, end at 80',80,66,False);
  Writeln('PASS: end of the luxury N demand');
end;

/// <summary>Q45 contains the last 45 days before BBCH 60.</summary>
procedure TestQ45;
begin
  Run(procedure(D: TWheat; C: TMod)
  var i: Integer; Before: Double;
  begin
    EC:=30;Stage:=2;for i:=1 to 50 do begin OneDay(D,C);D.Integrate;end;
    Before:=D.Q45.v;Near(Before,Rad*0.48/Temp,1E-9,'Constant weather');
    Rad:=20;EC:=45;Stage:=3;for i:=1 to 45 do begin OneDay(D,C);D.Integrate;end;
    Near(D.Q45.v,20*0.48/Temp,1E-9,'Weather between BBCH 40 and 60');
    Rad:=5;EC:=61;OneDay(D,C);Near(D.Q45.v,20*0.48/Temp,1E-9,'No change after BBCH 60');
  end);
  Writeln('PASS: period of the photothermal quotient');
end;

begin
  try
    if (ParamCount=0) or (ParamStr(1)='balance') then TestBalance('nitrogen and dry matter balance',0);
    if (ParamCount=0) or (ParamStr(1)='drought') then TestBalance('balance with drought induced senescence',0.5);
    if (ParamCount=0) or (ParamStr(1)='demand') then TestLeafDemand;
    if (ParamCount=0) or (ParamStr(1)='first') then TestFirstGrainFillingDay;
    if (ParamCount=0) or (ParamStr(1)='maturity') then TestMaturityTransfer;
    if (ParamCount=0) or (ParamStr(1)='roots') then TestRootNGain;
    if (ParamCount=0) or (ParamStr(1)='release') then TestRootNRelease;
    if (ParamCount=0) or (ParamStr(1)='luxury') then TestLuxuryN;
    if (ParamCount=0) or (ParamStr(1)='q45') then TestQ45;
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
