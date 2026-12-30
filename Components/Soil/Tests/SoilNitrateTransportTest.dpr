/// <summary>Nitrate transport of TSoilNitrogen: balance of each layer and dispersion within a day.</summary>
program SoilNitrateTransportTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState, USoilWaterMod,
  USoilNitrogen;
type
  TLayers = array[1..20] of Double;

procedure Near(A, B, Tol: Double; const Msg: string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B)>Tol) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]);
end;

/// <summary>Simulates one day of drainage in OuterSteps parts and checks the balance of each layer.</summary>
procedure Run(OuterSteps: Integer; ImpFactor, Rain: Double; out Amount: TLayers);
var S:TSoilNitrogen;C:TMod;F:string;i,Step:Integer;Theta:Double;Before:TLayers;
begin
  S:=TSoilNitrogen.Create;C:=TMod.Create;F:=TPath.GetTempFileName;
  try
    C.StateIniFile:=TMyIniFile.Create(F);
    C.Time.c:=1/OuterSteps;
    S.OptIniMethod.Option:='parameter';S.OptWriteParsFromTexture.Option:='false';
    S.OptCompMethod.Option:='Diffusion';S.OptLowerBoundary.Option:='FreeFlow';
    S.ShowWarnings:=False;S.Opt_withRoots:=False;S.Imp_factor.v:=ImpFactor;
    S.Max_dt.v:=0.002;S.Min_dt.v:=0.0001;S.max_IterError.v:=1E-9;
    S.SM_GlobMod:=C;S.Init(C);
    S.NetRain.setPointer(@Rain);S.Pot_Evap.v:=0;S.dt.v:=0.002;
    for i:=1 to S.n_comp+1 do begin
      Theta:=S.WPar[i].b_sat-0.02;
      S.theta_arr[i].v:=Theta;S.theta_new[i]:=Theta;S.theta_old[i]:=Theta;
      S.WAmount[i].v:=Theta*S.Thick[i];
      S.psi_arr[i].v:=S.WPar[i].psi_b_f(Theta);S.psi_new[i]:=S.psi_arr[i].v;
      S.NitrateAmount[i].v:=5;
      if i=5 then S.NitrateAmount[i].v:=60;
      if i>=19 then S.NitrateAmount[i].v:=40;
      S.NConc[i].v:=S.NitrateAmount[i].v/S.WAmount[i].v;
    end;
    for Step:=1 to OuterSteps do begin
      for i:=1 to S.n_comp do Before[i]:=S.NitrateAmount[i].v;
      S.CalcRates;
      for i:=1 to S.n_comp do
        Near(S.NitrateAmount[i].v-Before[i],S.NFlow[i].v-S.NFlow[i+1].v,1E-6,
          'Nitrate balance of layer '+IntToStr(i));
    end;
    if S.Wflow_arr[S.n_comp+1].v<=0 then raise Exception.Create('No drainage');
    for i:=1 to S.n_comp do Amount[i]:=S.NitrateAmount[i].v;
  finally S.Free;C.Free;DeleteFile(F);end;
end;

var One, Ten: TLayers; i: Integer;
begin
  try
    Run(1,1,5,One);
    Run(1,0.5,5,One);
    Run(10,0.5,5,Ten);
    /// <summary>The dispersion must not depend on the time elapsed since the start of the outer step.</summary>
    for i:=1 to 20 do Near(One[i],Ten[i],0.02,'Outer step length, layer '+IntToStr(i));
    Writeln('PASS: nitrate balance of all layers and dispersion independent of the outer step');
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
