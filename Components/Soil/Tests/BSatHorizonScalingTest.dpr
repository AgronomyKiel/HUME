program BSatHorizonScalingTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.IOUtils, UMod, UState, USoilWaterMod;
procedure Near(A, B: Double; const Msg: string);
begin
  if Abs(A-B) > 1E-10 * Max(1.0, Abs(B)) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g', [Msg, A, B]);
end;
procedure Run;
const Bounds: array[1..6] of Integer = (2,5,8,11,15,20);
var S: TSoilWaterMod; Clock: TMod; TempFile: string;
  Factors, BaseSat: array[1..6] of TPar;
  TextureSat: array[1..21] of Double;
  i,h,Version: Integer;
begin
  S := TSoilWaterMod.Create; Clock := TMod.Create;
  TempFile := TPath.GetTempFileName;
  try
    Clock.StateIniFile := TMyIniFile.Create(TempFile); Clock.Time.c := 1;
    S.OptIniMethod.Option := 'parameter'; S.OptWriteParsFromTexture.Option := 'false';
    S.HoriNdx1.v := 2; S.HoriNdx2.v := 5; S.HoriNdx3.v := 8;
    S.HoriNdx4.v := 11; S.HoriNdx5.v := 15; S.HoriNdx6.v := 20;
    Factors[1]:=S.bsat_scaling1; Factors[2]:=S.bsat_scaling2; Factors[3]:=S.bsat_scaling3;
    Factors[4]:=S.bsat_scaling4; Factors[5]:=S.bsat_scaling5; Factors[6]:=S.bsat_scaling6;
    BaseSat[1]:=S.b_sat1; BaseSat[2]:=S.b_sat2; BaseSat[3]:=S.b_sat3;
    BaseSat[4]:=S.b_sat4; BaseSat[5]:=S.b_sat5; BaseSat[6]:=S.b_sat6;
    if not SameText(S.b_sat_scaling.Option,'unique_b_sat_scaling') then
      raise Exception.Create('Incorrect default option');
    for h:=1 to 6 do begin
      Near(Factors[h].v,1,'Default individual factor');
      Factors[h].v := 0.8 + h*0.04;
      BaseSat[h].v := 0.4 + h*0.005;
    end;
    S.FVGParsFromTextOption.Option := 'frompar'; S.bsat_scaling.v := 0.9;
    S.Init(Clock);
    for i:=1 to 21 do begin
      h:=1; while (h<6) and (i>Bounds[h]) do Inc(h);
      Near(S.WPar[i].b_sat, BaseSat[h].v*0.9,'Legacy common factor');
    end;
    S.b_sat_scaling.Option := 'single_b_sat_scaling';
    S.Init(Clock);
    for i:=1 to 21 do begin
      h:=1; while (h<6) and (i>Bounds[h]) do Inc(h);
      Near(S.WPar[i].b_sat, BaseSat[h].v*Factors[h].v,'Individual factor and horizon boundary');
    end;
    S.Init(Clock);
    for h:=1 to 6 do begin
      Near(BaseSat[h].v,0.4+h*0.005,'Base parameter unchanged');
      Near(S.WPar[Bounds[h]].b_sat, BaseSat[h].v*Factors[h].v,'No repeated scaling');
    end;
    S.FVGParsFromTextOption.Option := 'fromtexture';
    for Version:=1 to 2 do begin
      if Version=1 then S.Texture_versionOption.Option:='rr'
      else S.Texture_versionOption.Option:='ka';
      S.b_sat_scaling.Option := 'unique_b_sat_scaling'; S.bsat_scaling.v := 1;
      S.Init(Clock);
      for i:=1 to 21 do TextureSat[i] := S.WPar[i].b_sat;
      S.bsat_scaling.v := 0.7; S.Init(Clock);
      for i:=1 to 21 do Near(S.WPar[i].b_sat,TextureSat[i],'Legacy texture unchanged');
      S.b_sat_scaling.Option := 'Single_b_sat_scaling'; S.Init(Clock);
      for i:=1 to 21 do begin
        h:=1; while (h<6) and (i>Bounds[h]) do Inc(h);
        Near(S.WPar[i].b_sat,TextureSat[i]*Factors[h].v,'Individual texture scaling');
      end;
    end;
    S.FVGParsFromTextOption.Option := 'frompar';
    S.b_sat_scaling.Option := 'unique_b_sat_scaling'; S.Init(Clock);
    Near(S.WPar[21].b_sat,BaseSat[6].v*0.7,'Switch back to common scaling');
    Writeln('PASS: legacy default, six individual horizons, boundary layer, repeated initialization, RR/KA texture and mode switching');
  finally S.Free; Clock.Free; DeleteFile(TempFile); end;
end;
begin
  try Run; except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
