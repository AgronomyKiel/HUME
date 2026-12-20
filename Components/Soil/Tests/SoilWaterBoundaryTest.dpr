program SoilWaterBoundaryTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState, USoilWaterMod;
type
  TBoundaryWater = class(TSoilWaterMod)
  private
    Checking: Boolean;
    FixedTheta, FixedPsi, FixedAmount: Double;
  protected
    procedure SynchronizeFreeFlowBoundary; override;
  public
    SyncCount, StepCount: Integer;
    procedure CheckHelper;
    procedure BeginChecks;
    procedure CalcRatesAndIntegrate; override;
  end;
procedure Near(A,B,Tol:Double; const Msg:string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B)>Tol) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]);
end;
procedure TBoundaryWater.CheckHelper;
var N:Integer;
begin
  N:=n_comp;
  if SameText(OptLowerBoundary.Option,'FreeFlow') then begin
    Near(theta_new[N+1],theta_new[N],0,'FreeFlow iterative theta');
    Near(psi_new[N+1],psi_new[N],0,'FreeFlow iterative pressure');
    Near(theta_arr[N+1].v,theta_arr[N].v,0,'FreeFlow helper theta');
    Near(psi_arr[N+1].v,psi_arr[N].v,0,'FreeFlow helper pressure');
    Near(WAmount[N+1].v,theta_arr[N].v*Thick[N+1],0,'FreeFlow helper amount');
  end else begin
    Near(theta_arr[N+1].v,FixedTheta,0,'ConstContent theta unchanged');
    Near(theta_new[N+1],FixedTheta,0,'ConstContent iterative theta unchanged');
    Near(psi_arr[N+1].v,FixedPsi,0,'ConstContent pressure unchanged');
    Near(psi_new[N+1],FixedPsi,0,'ConstContent iterative pressure unchanged');
    Near(WAmount[N+1].v,FixedAmount,0,'ConstContent amount unchanged');
  end;
end;
procedure TBoundaryWater.SynchronizeFreeFlowBoundary;
begin
  inherited;
  if Checking then begin Inc(SyncCount); CheckHelper;end;
end;
procedure TBoundaryWater.BeginChecks;
begin
  FixedTheta:=theta_arr[n_comp+1].v;
  FixedPsi:=psi_arr[n_comp+1].v;
  FixedAmount:=WAmount[n_comp+1].v;
  Checking:=True;
  SynchronizeFreeFlowBoundary;
end;
procedure TBoundaryWater.CalcRatesAndIntegrate;
var OldAmount:Double; Q:Double;
begin
  OldAmount:=WAmount[n_comp].v;
  inherited;
  Inc(StepCount);
  CheckHelper;
  if SameText(OptLowerBoundary.Option,'FreeFlow') then begin
    if Opt_CompMethod=Diffusion then Q:=avg_Ku[n_comp+1]
    else Q:=avg_Ku[n_comp];
    Near(WflowInt_arr[n_comp+1].v,Q,1E-10,'FreeFlow is pure gravity drainage');
    // Recover the original bottom row from its LU factors: a constant iterate
    // must cancel every gradient term, leaving only the normalized storage.
    if Opt_CompMethod in [Diffusion,Richards] then
      Near(diag[n_comp]+lower[n_comp]*(upper[n_comp-1]+diag[n_comp-1]),
        1,1E-8,'FreeFlow matrix row annihilates a constant gradient');
    Near(theta_arr[n_comp+1].v,theta_arr[n_comp].v,0,'Accepted theta equality');
    Near(psi_arr[n_comp+1].v,psi_arr[n_comp].v,0,'Accepted pressure equality');
  end;
  Near(WAmount[n_comp].v-OldAmount,
    (WflowInt_arr[n_comp].v-WflowInt_arr[n_comp+1].v-Sink_arr[n_comp].v)*dt.v,
    1E-7,'Bottom-layer conservation');
end;
procedure Run(const Method,Boundary:string; Uneven,Saturated:Boolean);
var S:TBoundaryWater; C:TMod;F:string; i,j:Integer; P,Theta:Double;
begin
  S:=TBoundaryWater.Create;C:=TMod.Create;F:=TPath.GetTempFileName;
  try
    C.StateIniFile:=TMyIniFile.Create(F); C.Time.c:=0.01;
    S.OptIniMethod.Option:='potentials';
    S.OptWriteParsFromTexture.Option:='false';
    S.OptCompMethod.Option:=Method;S.OptLowerBoundary.Option:=Boundary;
    S.Max_dt.v:=0.001;S.Min_dt.v:=0.0001;S.max_IterError.v:=1E-11;
    S.ShowWarnings:=False;S.SM_GlobMod:=C;
    for i:=1 to S.n_comp+1 do begin
      P:=300+i*10;
      if i=S.n_comp+1 then P:=900;
      if Saturated and (i>=S.n_comp-3) then P:=0;
      C.StateIniFile.WriteFloat(S.Name,S.psi_arr[i].Name,P);
    end;
    S.Init(C);
    if SameText(Boundary,'FreeFlow') then S.CheckHelper;
    if Uneven then begin
      // Exercise boundary storage with a helper thickness different from the last active cell.
      S.Thick[S.n_comp+1]:=S.Thick[S.n_comp+1]*1.7;
      S.WAmount[S.n_comp+1].v:=S.theta_arr[S.n_comp+1].v*S.Thick[S.n_comp+1];
    end;
    if Saturated and SameText(Boundary,'FreeFlow') then begin
      // Start from a signed, pressurized iterate as produced by MixedHydrus.
      for i:=S.n_comp-3 to S.n_comp do begin
        Theta:=S.WPar[i].b_sat;
        S.theta_arr[i].v:=Theta;S.theta_new[i]:=Theta;
        S.WAmount[i].v:=Theta*S.Thick[i];
        S.psi_arr[i].v:=-5;S.psi_new[i]:=-5;
      end;
    end;
    S.BeginChecks;
    if Saturated and SameText(Boundary,'FreeFlow') then begin
      Near(S.psi_arr[S.n_comp+1].v,-5,0,'Saturated signed pressure retained');
      Near(S.theta_arr[S.n_comp+1].v,S.WPar[S.n_comp].b_sat,0,'Pressurized helper remains saturated');
    end;
    for j:=1 to 3 do S.CalcRates;
    if S.StepCount<3 then raise Exception.Create('Internal step checks not exercised');
    if S.SyncCount<=S.StepCount then raise Exception.Create('Iteration checks not exercised');
    Writeln('PASS: ',Method,' ',Boundary,' uneven=',Uneven,' saturated=',Saturated,
      ' steps=',S.StepCount,' iteration/helper checks=',S.SyncCount);
  finally S.Free;C.Free;DeleteFile(F);end;
end;
var M,B:Integer;
const Methods:array[0..3] of string=('Diffusion','Richards','Mixed','MixedHydrus');
  Boundaries:array[0..1] of string=('FreeFlow','ConstContent');
begin
  try
    for M:=0 to 3 do for B:=0 to 1 do begin
      Run(Methods[M],Boundaries[B],False,False);
      Run(Methods[M],Boundaries[B],True,False);
    end;
    Run('MixedHydrus','FreeFlow',False,True);
    Run('MixedHydrus','FreeFlow',True,True);
    Run('MixedHydrus','ConstContent',False,True);
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
