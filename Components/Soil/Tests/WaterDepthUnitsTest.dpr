program WaterDepthUnitsTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, UMod, USubmodRoot2DH2O, USubModRoot1DH2O;
type TWater=class(TSubmodRoot2DH2O)
protected function WaterDiffusivity(X,Y:integer; ATheta:double):double; override;
end;
function TWater.WaterDiffusivity(X,Y:integer; ATheta:double):double;
begin Result:=0; end;
procedure Near(A,B:double; const Msg:string);
begin if Abs(A-B)>1E-9*Max(1,Abs(B)) then raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]); end;
procedure Run;
var C:TMod; M:TWater; R:TSubmodRoot1DH2O; I:integer; A,V:double;
begin
 C:=TMod.Create; M:=TWater.Create; R:=TSubmodRoot1DH2O.Create;
 try
  M.dim_x.v:=2; M.dim_y.v:=2; M.gridWidth.v:=1; M.gridHeight.v:=1;
  M.Depth.v:=10; M.IniTheta.v:=0.3; M.RootRadius.v:=0.02;
  M.ParMRLD.v:=0.5; M.IniMethod.Option:='inppar'; M.RootDistribution.Option:='random';
  M.OutputXY.Option:='no'; M.PotentialWaterUptake.v:=0.001;
  R.Depth.v:=10; R.IniTheta.v:=0.3; R.RootRadius.v:=0.02; R.ParMRLD.v:=0.5;
  R.PotentialWaterUptake.v:=0.001;
  for I:=1 to 2 do begin
   M.dimensionX.v:=4*I; M.dimensionY.v:=2*I; M.Init(C);
   A:=M.Area.v; V:=A/4*10;
   Near(M.WAmount.v,3,'2D initial depth');
   Near(M.getWaterRasterData.CellWaterVolume[1,1],0.3*V,'full cell volume');
   Near(M.getWaterRasterData.CellWaterAmount,0.3*V,'mean full cell volume');
   C.Time.c:=0.1; M.CalcRates;
   Near(M.ActualWaterUptake.v,0.001,'2D area-independent extraction');
   Near(M.CumulativeWaterUptake.v,0.0001,'2D cumulative depth');
   Near(M.WAmount.v,2.9999,'2D storage depth');
   Near(M.getWaterRasterData.LastWaterUptake,0.0001*A,'grid removal volume');
   Near(M.getWaterRasterData.StorageChange,-0.0001*A,'grid storage volume change');
   Near(M.WaterBalanceError.v,0,'normalized balance');
   M.Integrate; Near(M.WAmount.v,2.9999,'no double integration');
   R.ContRad.v:=Sqrt(A/Pi); R.Init(C); C.Time.c:=0.1; R.CalcRates;
   Near(R.ActualWaterUptake.v,M.ActualWaterUptake.v,'1D/2D rate agreement');
   Near(R.CumulativeWaterUptake.v,M.CumulativeWaterUptake.v,'1D/2D cumulative agreement');
   Near(R.WAmount.v,M.WAmount.v,'1D/2D storage agreement');
  end;
  Writeln('PASS: ground-area-independent cm storage and cm/day rates, full cm3 cell accounting and 1D/2D agreement');
 finally R.Free; M.Free; C.Free; end;
end;
begin try Run; except on E:Exception do begin Writeln(E.Message);Halt(1);end;end;end.