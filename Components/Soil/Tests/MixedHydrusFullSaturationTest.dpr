program MixedHydrusFullSaturationTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState, USoilWaterMod;
type
  TCheckedWater = class(TSoilWaterMod)
  public
    CheckedSteps: Integer;
    MaximumDefect: Double;
    FixedPressure, FixedTheta, FixedAmount: Double;
    procedure CalcRatesAndIntegrate; override;
  end;
procedure Near(A,B,Tolerance:Double; const Msg:string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B)>Tolerance) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]);
end;
procedure TCheckedWater.CalcRatesAndIntegrate;
var Before:array[1..20] of Double;
  i:Integer; Change,Expected,TotalChange,TotalSink:Double;
begin
  for i:=1 to n_comp do Before[i]:=WAmount[i].v;
  inherited;
  TotalChange:=0;TotalSink:=0;
  for i:=1 to n_comp do begin
    Change:=WAmount[i].v-Before[i];
    Expected:=(WflowInt_arr[i].v-WflowInt_arr[i+1].v-Sink_arr[i].v)*dt.v;
    MaximumDefect:=Max(MaximumDefect,Abs(Change-Expected));
    Near(Change,Expected,2E-8,'Each accepted layer conserves water');
    TotalChange:=TotalChange+Change;
    TotalSink:=TotalSink+Sink_arr[i].v;
    if theta_arr[i].v>WPar[i].b_sat+1E-12 then
      raise Exception.Create('Water content exceeds saturation');
  end;
  Near(TotalChange,(WflowInt_arr[1].v-WflowInt_arr[n_comp+1].v-TotalSink)*dt.v,
    1E-7,'Each accepted whole-profile balance');
  if SameText(OptLowerBoundary.Option,'FreeFlow') then begin
    Near(psi_new[n_comp+1],psi_new[n_comp],0,'Iterative bottom pressure gradient');
    Near(psi_arr[n_comp+1].v,psi_arr[n_comp].v,0,'Accepted bottom pressure gradient');
    Near(theta_arr[n_comp+1].v,theta_arr[n_comp].v,0,'Accepted bottom water content');
  end else if SameText(OptLowerBoundary.Option,'NoFlux') then
    Near(WflowInt_arr[n_comp+1].v,0,0,'Closed bottom');
  if SameText(OptLowerBoundary.Option,'ConstContent') then begin
    Near(psi_arr[n_comp+1].v,FixedPressure,0,'Prescribed pressure unchanged');
    Near(psi_new[n_comp+1],FixedPressure,0,'Prescribed pressure iterate unchanged');
    Near(theta_arr[n_comp+1].v,FixedTheta,0,'Prescribed content unchanged');
    Near(WAmount[n_comp+1].v,FixedAmount,0,'Prescribed boundary amount unchanged');
  end;
  Inc(CheckedSteps);
end;
procedure Run(const Boundary:string; InitialPressure,RainMultiplier:Double;
  ForceRetry,UnequalHelper:Boolean);
var S:TCheckedWater;C:TMod;F:string;i,Day:Integer;
  Rain,InitialStorage,Storage,OriginalTolerance,PondBefore,StorageBefore:Double;
begin
  S:=TCheckedWater.Create;C:=TMod.Create;F:=TPath.GetTempFileName;
  try
    C.StateIniFile:=TMyIniFile.Create(F); C.Time.c:=0.01;
    S.SM_GlobMod:=C;
    S.OptIniMethod.Option:='parameter';S.OptWriteParsFromTexture.Option:='false';
    S.OptCompMethod.Option:='MixedHydrus';S.OptLowerBoundary.Option:=Boundary;
    S.Max_dt.v:=0.001;S.Min_dt.v:=0.0001;S.max_IterError.v:=1E-8;
    OriginalTolerance:=S.max_IterError.v;
    if ForceRetry then S.IterMax.v:=2;
    S.ShowWarnings:=False; S.Init(C);
    if UnequalHelper then S.Thick[S.n_comp+1]:=S.Thick[S.n_comp+1]*1.7;
    InitialStorage:=0;
    for i:=1 to S.n_comp+1 do begin
      S.theta_arr[i].v:=S.WPar[i].b_sat;
      S.theta_new[i]:=S.WPar[i].b_sat;
      S.WAmount[i].v:=S.theta_arr[i].v*S.Thick[i];
      S.psi_arr[i].v:=InitialPressure;S.psi_new[i]:=InitialPressure;
      if i<=S.n_comp then InitialStorage:=InitialStorage+S.WAmount[i].v;
    end;
    S.FixedPressure:=S.psi_arr[S.n_comp+1].v;
    S.FixedTheta:=S.theta_arr[S.n_comp+1].v;
    S.FixedAmount:=S.WAmount[S.n_comp+1].v;
    Rain:=RainMultiplier*S.WPar[S.n_comp].Ks*10;
    S.NetRain.setPointer(@Rain);
    for Day:=1 to 3 do begin
      PondBefore:=S.PondedWater.v;
      StorageBefore:=0;
      for i:=1 to S.n_comp do StorageBefore:=StorageBefore+S.WAmount[i].v;
      S.CalcRates;
      Near(S.SumOfInternalTimeSteps.v,C.Time.c,1E-14,'Exact outer interval');
      Near(Rain*C.Time.c-S.CumEvap.c-S.CumRunoff.c-10*S.Wflow_arr[1].v,
        S.PondedWater.v-PondBefore,2E-7,'Rain, surface flux, ponding and runoff balance');
      Storage:=0;
      for i:=1 to S.n_comp do Storage:=Storage+S.WAmount[i].v;
      InitialStorage:=InitialStorage+(S.Wflow_arr[1].v-S.Wflow_arr[S.n_comp+1].v);
      Near(Storage,InitialStorage,2E-7,'Accumulated profile storage and accepted fluxes');
      Near((Storage-StorageBefore)*10+S.PondedWater.v-PondBefore,
        Rain*C.Time.c-S.CumEvap.c-S.CumRunoff.c-10*S.Wflow_arr[S.n_comp+1].v,
        2E-6,'Whole water balance including surface storage');
      Near(S.max_IterError.v,OriginalTolerance,0,'Convergence tolerance was not relaxed');
    end;
    if S.CheckedSteps<3 then raise Exception.Create('Internal step checks not exercised');
    Writeln('PASS: ',Boundary,' initial tension=',InitialPressure:0:1,
      ' rain/Ks=',RainMultiplier:0:1,' retry=',ForceRetry,' unequal helper=',UnequalHelper,
      ' checked steps=',S.CheckedSteps,' max layer defect=',S.MaximumDefect:0:12);
  finally S.Free;C.Free;DeleteFile(F);end;
end;
begin
  try
    Run('FreeFlow',-5,0,False,False);
    Run('FreeFlow',-100,0,True,True);
    Run('FreeFlow',-5,1,False,False);
    Run('FreeFlow',-5,2,False,False);
    Run('ConstContent',-5,0,False,True);
    Run('NoFlux',-5,0,False,False);
    Run('NoFlux',-100,0.01,True,True);
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
