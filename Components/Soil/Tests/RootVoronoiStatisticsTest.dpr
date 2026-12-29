program RootVoronoiStatisticsTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, U2DSoilBaseClasses, URootObject;
procedure Near(A,B:Double; const S:string);
begin if Abs(A-B)>1E-9 then raise Exception.Create(S); end;
procedure Run;
var M:TSubmodRoot2D; R:TRootObjectIn2D; A,B,LegacyArea:Double;
begin
  M:=TSubmodRoot2D.Create;
  try
    M.dimensionX.v:=10; M.dimensionY.v:=6;
    M.verticMargin.v:=0; M.horizMargin.v:=0;
    R:=TRootObjectIn2D.Create; R.x:=2; R.y:=3; R.area:=123;
    LegacyArea:=R.area;
    M.RootList.AddObject('1',R);
    R:=TRootObjectIn2D.Create; R.x:=6; R.y:=3;
    M.RootList.AddObject('2',R);
    M.CalculateRootVoronoi;
    A:=Sqrt(24/Pi); B:=Sqrt(36/Pi);
    Near(M.VoronoiRadiusMean.v,(A+B)/2,'Radius mean');
    Near(M.VoronoiRadiusSD.v,(B-A)/2,'Population SD');
    Near(M.VoronoiRadiusCV.v,(B-A)/(A+B),'Radius CV');
    Near(M.VoronoiRLDCV.v,0.2,'Inverse-area RLD CV');
    Near(TRootObjectIn2D(M.RootList.Objects[0]).area,LegacyArea,'Legacy area preserved');
    M.verticMargin.v:=3; M.CalculateRootVoronoi;
    Near(M.VoronoiRadiusMean.v,B,'Central root only');
    Near(M.VoronoiCells[1].Area,36,'Margin root still competes');
    Near(M.VoronoiRadiusCV.v,0,'Singleton CV');
    Near(M.VoronoiRLDCV.v,0,'Singleton RLD CV');
    M.RootList.Clear; M.CalculateRootVoronoi;
    Near(M.VoronoiRadiusMean.v,0,'Empty mean');
    Near(M.VoronoiRadiusSD.v,0,'Empty SD');
    Near(M.VoronoiRadiusCV.v,0,'Empty CV');
    Near(M.VoronoiRLDCV.v,0,'Empty RLD CV');
  finally M.Free; end;
end;
begin
  try Run; Writeln('RootVoronoiStatisticsTest passed');
  except on E:Exception do begin Writeln(E.Message); Halt(1); end; end;
end.
