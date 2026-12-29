program RootVoronoiTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, URootVoronoi;
procedure Near(A,B: Double; const S: string);
begin if Abs(A-B)>1E-9 then raise Exception.Create(S); end;
function P(X,Y:Double): TVoronoiPoint;
begin Result.X:=X; Result.Y:=Y; end;
procedure Run;
var C: TVoronoiCells; S: TVoronoiPolygon; I: Integer; A: Double;
begin
  C:=BuildRootVoronoi(nil,10,6);
  if Length(C)<>0 then raise Exception.Create('Empty roots');
  C:=BuildRootVoronoi(TVoronoiPolygon.Create(P(5,3)),10,6);
  Near(C[0].Area,60,'Singleton area'); Near(C[0].EquivalentRadius,Sqrt(60/Pi),'Radius');
  C:=BuildRootVoronoi(TVoronoiPolygon.Create(P(2,3),P(6,3)),10,6);
  Near(C[0].Area,24,'Unequal left cell'); Near(C[1].Area,36,'Unequal right cell');
  C:=BuildRootVoronoi(TVoronoiPolygon.Create(P(1,3),P(5,3),P(9,3)),10,6);
  Near(C[0].Area,18,'Collinear first'); Near(C[1].Area,24,'Collinear middle');
  C:=BuildRootVoronoi(TVoronoiPolygon.Create(P(5,3),P(5,3)),10,6);
  Near(C[0].Area,30,'Duplicate shared area'); Near(C[1].Area,30,'Duplicate second');
  C:=BuildRootVoronoi(TVoronoiPolygon.Create(P(0,0),P(10,0),P(0,6),P(10,6)),10,6);
  for I:=0 to High(C) do Near(C[I].Area,15,'Corner symmetry');
  RandSeed:=12345; SetLength(S,100);
  for I:=0 to High(S) do S[I]:=P(Random*10,Random*6);
  C:=BuildRootVoronoi(S,10,6); A:=0;
  for I:=0 to High(C) do begin
    A:=A+C[I].Area;
    if C[I].Area<=0 then raise Exception.Create('Positive random cell');
  end;
  Near(A,60,'Random partition conservation');
  try
    C:=BuildRootVoronoi(TVoronoiPolygon.Create(P(-1,0)),10,6);
  except on E:EArgumentException do Exit; end;
  raise Exception.Create('Invalid site accepted');
end;
begin
  try Run; Writeln('RootVoronoiTest passed');
  except on E:Exception do begin Writeln(E.Message); Halt(1); end; end;
end.
