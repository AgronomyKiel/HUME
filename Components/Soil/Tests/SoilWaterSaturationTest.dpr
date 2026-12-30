program SoilWaterSaturationTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState,
  USoilWaterMod, URootedSoil, UAbstractSoilHeat;
type
  TWater = class(TSoilWaterMod)
  public
    SinkRate: Double;
    procedure CalcSinks; override;
    procedure Redistribute;
  end;
procedure TWater.CalcSinks;
begin
  inherited CalcSinks;
  Sink_arr[1].v:=SinkRate;
end;
procedure TWater.Redistribute;
begin CalcOverflow; end;
procedure Near(A, B, Tol: Double; const Msg: string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B)>Tol) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]);
end;
procedure Configure(S:TSoilWaterMod; C:TMod; const Method:string);
begin
  C.Time.c:=0.1;
  S.OptIniMethod.Option:='parameter';
  S.OptWriteParsFromTexture.Option:='false';
  S.OptCompMethod.Option:=Method;
  S.OptLowerBoundary.Option:='NoFlux';
  S.ShowWarnings:=False;
  S.Max_dt.v:=0.01; S.Min_dt.v:=0.0001;
  S.max_IterError.v:=1E-10;
  S.SM_GlobMod:=C;
  S.Init(C);
  S.NetRain.v:=0; S.Pot_Evap.v:=0;
end;
procedure TestCumTrans;
var S:TSoilWaterModelR; C:TMod; F:string; i,Count:Integer;
begin
  S:=TSoilWaterModelR.Create; C:=TMod.Create; F:=TPath.GetTempFileName;
  try
    if S.CumTrans<>TSoilWaterMod(S).CumTrans then
      raise Exception.Create('Rooted and base CumTrans differ');
    Count:=0;
    for i:=0 to S.StateStrList.Count-1 do
      if SameText(S.StateStrList[i],'CumTrans') then Inc(Count);
    if Count<>1 then raise Exception.Create('CumTrans registered more than once');
    C.StateIniFile:=TMyIniFile.Create(F);
    Configure(S,C,'Diffusion');
    C.Time.v:=C.Starttime+1; C.Time.c:=0.5;
    // Represent removal of 1 mm by root uptake, then integrate its rate once.
    S.SumSoilWater.v:=S.SWCStart-1;
    S.CumTrans.c:=2;
    S.Integrate;
    Near(S.CumTrans.v,1,1E-12,'Single transpiration integration');
    Near(S.CumGlobalWaterBalance.v,0,1E-9,'Rooted global balance includes transpiration');
    Writeln('PASS: shared CumTrans registration, integration and global balance');
  finally S.Free;C.Free;DeleteFile(F);end;
end;
procedure TestOverflow(Surface:Boolean);
var S:TWater; C:TMod; F:string; i:Integer; Before:array[1..20] of Double;
  StorageChange,SumChange,PondBefore:Double;
begin
  S:=TWater.Create;C:=TMod.Create;F:=TPath.GetTempFileName;
  try
    C.StateIniFile:=TMyIniFile.Create(F); Configure(S,C,'Diffusion');
    S.SinkRate:=0; S.CalcRates;
    S.dt.v:=0.25;
    for i:=1 to S.n_comp do begin
      S.theta_new[i]:=S.WPar[i].b_sat;
      S.WflowInt_arr[i].v:=0;
    end;
    S.WflowInt_arr[S.n_comp+1].v:=0;
    if not Surface then begin
      S.theta_new[17]:=S.theta_new[17]-0.005;
      S.theta_new[16]:=S.theta_new[16]-0.05;
    end;
    S.theta_new[20]:=S.theta_new[20]+0.02;
    for i:=1 to S.n_comp do Before[i]:=S.theta_new[i];
    PondBefore:=S.PondedWater.v;SumChange:=0;
    S.Redistribute;
    for i:=1 to S.n_comp do begin
      StorageChange:=(S.theta_new[i]-Before[i])*S.Thick[i];
      SumChange:=SumChange+StorageChange;
      Near(StorageChange,(S.WflowInt_arr[i].v-S.WflowInt_arr[i+1].v)*S.dt.v,
        1E-10,'Overflow layer balance');
    end;
    Near(SumChange*10+S.PondedWater.v-PondBefore,0,1E-9,'Overflow total storage');
    Near(S.WflowInt_arr[S.n_comp+1].v,0,0,'Overflow bottom stays closed');
    if Surface then Near(S.PondedWater.v-PondBefore,2,1E-10,'Surface overflow amount')
    else begin
      Near(S.WflowInt_arr[19].v,-0.8,1E-10,'Flux through saturated layer');
      Near(S.WflowInt_arr[17].v,-0.6,1E-10,'Flux into partial receiving layer');
    end;
    Writeln('PASS: overflow crossed interfaces and surface storage, surface=',Surface);
  finally S.Free;C.Free;DeleteFile(F);end;
end;
procedure TestMixed(FullySaturated:Boolean; Power:Double; Rain, Uptake:Double);
var S:TWater;C:TMod;F:string;i,Day:Integer;Theta,InitialStorage,Storage:Double;
  Before:array[1..20] of Double;
begin
  S:=TWater.Create;C:=TMod.Create;F:=TPath.GetTempFileName;
  try
    C.StateIniFile:=TMyIniFile.Create(F);S.Power_f.v:=Power;
    Configure(S,C,'MixedHydrus'); InitialStorage:=0;
    S.NetRain.setPointer(@Rain); S.SinkRate:=Uptake;
    for i:=1 to S.n_comp+1 do begin
      if FullySaturated or (i>=17) then Theta:=S.WPar[i].b_sat
      else Theta:=S.WPar[i].b_sat-0.01;
      S.theta_arr[i].v:=Theta;S.theta_new[i]:=Theta;
      S.WAmount[i].v:=Theta*S.Thick[i];
      S.psi_arr[i].v:=S.WPar[i].psi_b_f(Theta);
      S.psi_new[i]:=S.psi_arr[i].v;
      if i<=S.n_comp then InitialStorage:=InitialStorage+S.WAmount[i].v;
    end;
    for Day:=1 to 3 do begin
      for i:=1 to S.n_comp do Before[i]:=S.WAmount[i].v;
      S.CalcRates;Storage:=0;
      for i:=1 to S.n_comp do begin
        Storage:=Storage+S.WAmount[i].v;
        Theta:=0; if i=1 then Theta:=Uptake*C.Time.c;
        Near(S.WAmount[i].v-Before[i],(S.Wflow_arr[i].v-S.Wflow_arr[i+1].v)-Theta,
          1E-6,'Mixed saturated layer flux/storage consistency');
      end;
      InitialStorage:=InitialStorage+(Rain*C.Time.c-S.CumEvap.c-S.CumRunoff.c)/10-Uptake*C.Time.c;
      Near(Storage+S.PondedWater.v/10,InitialStorage,1E-6,'Mixed total storage');
      Near(S.Wflow_arr[S.n_comp+1].v,0,0,'Mixed bottom stays closed');
      if S.psi_arr[S.n_comp].v>=0 then
        raise Exception.Create('Saturated pressure was clipped');
    end;
    Writeln('PASS: Mixed saturated pressure and conservative fluxes, full=',FullySaturated,' power=',Power:0:1,' rain=',Rain:0:2,' uptake=',Uptake:0:3);
  finally S.Free;C.Free;DeleteFile(F);end;
end;
/// <summary>Water balance and pond of the diffusion method for rain on a wet profile, followed by dry days.</summary>
procedure TestDiffusionPond(const Boundary:string; Rain:Double);
var S:TWater;C:TMod;F:string;i,Day:Integer;Theta,Expected,Storage,MaxPond,Runoff:Double;
  Before:array[1..20] of Double;
begin
  S:=TWater.Create;C:=TMod.Create;F:=TPath.GetTempFileName;
  try
    C.StateIniFile:=TMyIniFile.Create(F);
    Configure(S,C,'Diffusion');S.OptLowerBoundary.Option:=Boundary;S.Init(C);
    S.NetRain.setPointer(@Rain);S.Pot_Evap.v:=0;S.SinkRate:=0;C.Time.c:=1;
    S.max_IterError.v:=1E-6;
    Expected:=0;MaxPond:=0;Runoff:=0;
    for i:=1 to S.n_comp+1 do begin
      Theta:=S.WPar[i].b_sat-0.002;
      S.theta_arr[i].v:=Theta;S.theta_new[i]:=Theta;
      S.WAmount[i].v:=Theta*S.Thick[i];
      S.psi_arr[i].v:=S.WPar[i].psi_b_f(Theta);S.psi_new[i]:=S.psi_arr[i].v;
      if i<=S.n_comp then Expected:=Expected+S.WAmount[i].v*10;
    end;
    for Day:=1 to 12 do begin
      if Day=7 then Rain:=0;
      for i:=1 to S.n_comp do Before[i]:=S.WAmount[i].v;
      S.CalcRates;Storage:=0;
      for i:=1 to S.n_comp do begin
        Storage:=Storage+S.WAmount[i].v*10;
        Near(S.WAmount[i].v-Before[i],S.Wflow_arr[i].v-S.Wflow_arr[i+1].v,1E-6,
          'Diffusion layer balance');
      end;
      // the internal steps can exceed one day by up to Min_dt
      Expected:=Expected+Rain*S.SumOfInternalTimeSteps.v-S.CumEvap.c-S.CumRunoff.c-S.Wflow_arr[S.n_comp+1].v*10;
      Near(Storage+S.PondedWater.v,Expected,1E-5,'Diffusion total water balance');
      if (S.PondedWater.v<0) or (S.PondedWater.v>S.PondMax.v+1E-9) then
        raise Exception.CreateFmt('Pond outside of 0 to PondMax: %g',[S.PondedWater.v]);
      MaxPond:=Max(MaxPond,S.PondedWater.v);Runoff:=Runoff+S.CumRunoff.c;
    end;
    if MaxPond<=0 then raise Exception.Create('The test did not create a pond');
    if (Boundary='FreeFlow') and (S.PondedWater.v>0.01) then
      raise Exception.Create('The pond does not infiltrate after rain');
    Writeln('PASS: Diffusion pond and balance, ',Boundary,' max pond=',MaxPond:0:2,' runoff=',Runoff:0:1);
  finally S.Free;C.Free;DeleteFile(F);end;
end;
/// <summary>Fluxes reported in frozen and partly frozen soil have to match the storage changes.</summary>
procedure TestFrost(Temperature:Double);
var S:TWater;C:TMod;H:TAbstractSoilHeat;F:string;i,Day:Integer;Theta:Double;
  Before:array[1..20] of Double;
begin
  S:=TWater.Create;C:=TMod.Create;H:=TAbstractSoilHeat.Create;F:=TPath.GetTempFileName;
  try
    C.StateIniFile:=TMyIniFile.Create(F);
    Configure(S,C,'Diffusion');S.OptLowerBoundary.Option:='FreeFlow';S.Init(C);
    S.NetRain.v:=0;S.Pot_Evap.v:=0;S.SinkRate:=0;C.Time.c:=1;S.max_IterError.v:=1E-8;
    for i:=0 to H.n_comp+1 do H.Temp[i].v:=Temperature;
    S.SoilHeatModel:=H;
    for i:=1 to S.n_comp+1 do begin
      Theta:=S.WPar[i].b_sat-0.01-0.01*(i mod 4);
      S.theta_arr[i].v:=Theta;S.theta_new[i]:=Theta;
      S.WAmount[i].v:=Theta*S.Thick[i];
      S.psi_arr[i].v:=S.WPar[i].psi_b_f(Theta);S.psi_new[i]:=S.psi_arr[i].v;
    end;
    for Day:=1 to 3 do begin
      for i:=1 to S.n_comp do Before[i]:=S.WAmount[i].v;
      S.CalcRates;
      for i:=1 to S.n_comp do begin
        Near(S.WAmount[i].v-Before[i],S.Wflow_arr[i].v-S.Wflow_arr[i+1].v,1E-5,
          'Layer balance in frozen soil');
        if Temperature<=-1 then Near(S.Wflow_arr[i+1].v,0,0,'No flux in frozen soil');
      end;
    end;
    Writeln('PASS: Diffusion fluxes in frozen soil, temperature=',Temperature:0:1);
  finally S.Free;C.Free;H.Free;DeleteFile(F);end;
end;
/// <summary>The iterative methods have to keep all water of moist and saturated profiles.</summary>
procedure TestIterativeBalance(const Method, Boundary:string; Psi, Rain, Evap, Uptake:Double);
var S:TWater;C:TMod;F:string;i,Step:Integer;Storage,Supply,TableDepth:Double;
  Before:array[1..20] of Double;
begin
  S:=TWater.Create;C:=TMod.Create;F:=TPath.GetTempFileName;
  try
    C.StateIniFile:=TMyIniFile.Create(F);
    Configure(S,C,Method);S.OptLowerBoundary.Option:=Boundary;S.Init(C);
    S.max_IterError.v:=1E-5;S.Max_dt.v:=0.05;
    S.NetRain.setPointer(@Rain);(S.Pot_Evap as TExternV).setPointer(@Evap);S.SinkRate:=Uptake;
    TableDepth:=95;(S.Groundwaterdepth as TExternV).setPointer(@TableDepth);
    for i:=1 to S.n_comp+1 do begin
      S.theta_arr[i].v:=S.WPar[i].b_psi_f(Psi);S.theta_new[i]:=S.theta_arr[i].v;
      S.WAmount[i].v:=S.theta_arr[i].v*S.Thick[i];
      S.psi_arr[i].v:=Psi;S.psi_new[i]:=Psi;
    end;
    for Step:=1 to 10 do begin
      Storage:=S.PondedWater.v/10;
      for i:=1 to S.n_comp do begin
        Before[i]:=S.WAmount[i].v;Storage:=Storage+Before[i];
      end;
      S.CalcRates;
      Supply:=(Rain*S.SumOfInternalTimeSteps.v-S.CumEvap.c-S.CumRunoff.c)/10;
      for i:=1 to S.n_comp do begin
        Near(S.WAmount[i].v-Before[i],S.Wflow_arr[i].v-S.Wflow_arr[i+1].v-
          IfThen(i=1,Uptake*S.SumOfInternalTimeSteps.v),1E-6,
          Method+' layer balance '+IntToStr(i));
        if S.theta_arr[i].v>S.WPar[i].b_sat+1E-9 then
          raise Exception.Create(Method+' water content above saturation');
        Storage:=Storage-S.WAmount[i].v;
      end;
      Near(S.PondedWater.v/10-Storage,Supply-S.Wflow_arr[S.n_comp+1].v-
        Uptake*S.SumOfInternalTimeSteps.v,1E-6,Method+' total balance');
      if S.PondedWater.v>S.PondMax.v+1E-9 then
        raise Exception.Create(Method+' pond above PondMax');
      if SameText(Boundary,'NoFlux') then
        Near(S.Wflow_arr[S.n_comp+1].v,0,0,Method+' bottom stays closed');
    end;
    Writeln('PASS: ',Method,' water balance, boundary=',Boundary,' psi=',Psi:0:0,
      ' rain=',Rain:0:0,' evap=',Evap:0:0,' uptake=',Uptake:0:1);
  finally S.Free;C.Free;DeleteFile(F);end;
end;
begin
  try
    if (ParamCount=0) or (ParamStr(1)='mixed') then begin
      TestIterativeBalance('Mixed','NoFlux',20,0,0,0);TestIterativeBalance('Mixed','NoFlux',20,100,0,0);
      TestIterativeBalance('Mixed','NoFlux',0,20,0,0.2);TestIterativeBalance('Mixed','NoFlux',300,50,0,0);
      TestIterativeBalance('Mixed','FreeFlow',0,0,0,0);TestIterativeBalance('Mixed','FreeFlow',20,300,0,0);
      TestIterativeBalance('Mixed','FreeFlow',300,0,5,0.2);
      TestIterativeBalance('Mixed','Groundwater',50,0,0,0);TestIterativeBalance('Mixed','Groundwater',50,100,0,0);
    end;
    if (ParamCount=0) or (ParamStr(1)='hydrus') then begin
      // the closed column fills up during the simulation
      TestIterativeBalance('MixedHydrus','NoFlux',5,5,0,0);TestIterativeBalance('MixedHydrus','NoFlux',300,400,0,0);
      // draining closed column near saturation, converges only partly at Min_dt
      TestIterativeBalance('MixedHydrus','NoFlux',1.7,16.94,0,0);
      TestIterativeBalance('MixedHydrus','FreeFlow',20,300,0,0);TestIterativeBalance('MixedHydrus','FreeFlow',300,0,5,0.2);
      TestIterativeBalance('MixedHydrus','Groundwater',50,0,0,0);TestIterativeBalance('MixedHydrus','Groundwater',50,100,0,0);
      TestIterativeBalance('MixedHydrus','Groundwater',0,50,0,0.1);
    end;
    // Richards does not conserve water in saturated layers, therefore only unsaturated profiles above groundwater
    if (ParamCount=0) or (ParamStr(1)='richards') then begin
      TestIterativeBalance('Richards','Groundwater',50,0,0,0);TestIterativeBalance('Richards','Groundwater',300,0,5,0.1);
    end;
    if (ParamCount=0) or (ParamStr(1)='frost') then begin TestFrost(-5);TestFrost(0);end;
    if (ParamCount=0) or (ParamStr(1)='pond') then begin
      TestDiffusionPond('FreeFlow',1500);TestDiffusionPond('NoFlux',30);
    end;
    if (ParamCount=0) or (ParamStr(1)='trans') then TestCumTrans;
    if (ParamCount=0) or (ParamStr(1)='overflow') then begin TestOverflow(False);TestOverflow(True);end;
    if (ParamCount=0) or (ParamStr(1)='mixed') then begin
      TestMixed(False,1,0,0);TestMixed(False,1.5,0,0);
      TestMixed(True,1,0,0);TestMixed(True,1.5,0,0);
      TestMixed(True,1,2,0);TestMixed(True,1,0,0.01);
    end;
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
