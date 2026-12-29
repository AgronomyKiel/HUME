program RootRandomPersistenceTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, UMod, U2DSoilBaseClasses, URootVoronoi, URootObject;
procedure Check(B:Boolean; const S:string);
begin if not B then raise Exception.Create(S); end;
procedure Near(A,B:Double; const S:string);
begin Check(Abs(A-B)<1E-9,S); end;
procedure Run;
var M:TSubmodRoot2D; Clock:TMod; P:TVoronoiPolygon;
  I, SeedAfterFirst:Integer; R:TRootObjectIn2D; CV, RLDCV:Double;
begin
  M:=TSubmodRoot2D.Create; Clock:=TMod.Create;
  try
    M.dimensionX.v:=20; M.dimensionY.v:=12;
    M.dim_x.v:=10; M.dim_y.v:=4;
    M.gridWidth.v:=2; M.gridHeight.v:=3;
    M.verticMargin.v:=2; M.horizMargin.v:=1;
    M.IniMethod.Option:='inppar'; M.RootDistribution.Option:='random';
    M.WithMargins.Option:='withoutmargin'; M.OutputXY.Option:='no';
    M.ParMRLD.v:=0.1; RandSeed:=12345;
    M.Init(Clock); SetLength(P,M.RootList.Count);
    for I:=0 to High(P) do begin
      R:=TRootObjectIn2D(M.RootList.Objects[I]); P[I].X:=R.x; P[I].Y:=R.y;
    end;
    CV:=M.VoronoiRadiusCV.v; RLDCV:=M.VoronoiRLDCV.v;
    SeedAfterFirst:=RandSeed;
    M.IniTheta.v:=0.25; M.Depth.v:=20;
    M.Init(Clock);
    Check(RandSeed=SeedAfterFirst,'Repeated Init does not consume global RNG');
    for I:=0 to High(P) do begin
      R:=TRootObjectIn2D(M.RootList.Objects[I]);
      Near(R.x,P[I].X,'Repeated X'); Near(R.y,P[I].Y,'Repeated Y');
    end;
    Near(M.VoronoiRadiusCV.v,CV,'Repeat radius CV');
    Near(M.VoronoiRLDCV.v,RLDCV,'Repeat RLD CV');
    M.ParMRLD.v:=0.2; M.Init(Clock);
    Check(M.RootList.Count=48,'Density increases root count');
    Check(RandSeed=SeedAfterFirst,'Density change retains realization');
    for I:=0 to High(P) do begin
      R:=TRootObjectIn2D(M.RootList.Objects[I]);
      Near(R.x,P[I].X,'Density retains X prefix'); Near(R.y,P[I].Y,'Density retains Y prefix');
    end;
    M.ParMRLD.v:=0.1; M.Init(Clock);
    Near(M.VoronoiRLDCV.v,RLDCV,'Density restoration restores statistics');
    M.WithMargins.Option:='withmargin'; M.Init(Clock);
    M.WithMargins.Option:='withoutmargin'; M.Init(Clock);
    Check(M.RootList.Count=Length(P),'Margins restore surrounding roots');
    Near(M.VoronoiRLDCV.v,RLDCV,'Margin restoration restores statistics');
    M.dimensionX.v:=40; M.ParMRLD.v:=0.05; M.Init(Clock);
    for I:=0 to High(P) do begin
      R:=TRootObjectIn2D(M.RootList.Objects[I]);
      Near(R.x,2*P[I].X,'Domain resizes same realization'); Near(R.y,P[I].Y,'Domain Y unchanged');
    end;
    M.dimensionX.v:=20; M.ParMRLD.v:=0.1;
    M.RootDistribution.Option:='regular'; M.Init(Clock);
    M.RootDistribution.Option:='random'; M.Init(Clock);
    Check(TRootObjectIn2D(M.RootList.Objects[0]).x<>P[0].X,'Option switch draws new realization');
    Check(Length(M.VoronoiCells)=M.RootList.Count,'New cells rebuilt');
    CV:=M.VoronoiRLDCV.v;
    M.CalculateRootVoronoi; Near(M.VoronoiRLDCV.v,CV,'New statistics current');
    Writeln('RootRandomPersistenceTest passed');
  finally M.Free; Clock.Free; end;
end;
begin try Run; except on E:Exception do begin Writeln(E.Message); Halt(1); end; end; end.
