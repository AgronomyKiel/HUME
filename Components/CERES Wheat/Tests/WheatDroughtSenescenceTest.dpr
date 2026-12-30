/// <summary>Stem dry matter loss of THumeWheatPartitioning with drought induced leaf senescence.</summary>
program WheatDroughtSenescenceTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, UMod, UState, UHumeWheatPartitioning;
type
  TWheat = class(THumeWheatPartitioning)
  end;

procedure Near(A, B: Double; const Msg: string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B)>1E-12) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]);
end;

var W: TWheat; pF: Double;
begin
  try
    W:=TWheat.Create;
    try
      W.PSIroot.Search:=False;W.PSIroot.setPointer(@pF);
      W.PsiSen1.v:=3.6;W.PsiSen2.v:=2.5;
      W.STMWT_pl.v:=2;W.STMWT_pl.c:=0;W.NStem_pl.v:=0.02;
      pF:=3.6;
      Near(W.DroughtInducedStemLoss(0.002),0,'No loss at the threshold');
      pF:=3.8;
      Near(W.DroughtInducedStemLoss(0),0,'No loss without senescent leaf N');
      /// <summary>2 g stem, 10 % of stem N, half of the maximum stress.</summary>
      Near(W.DroughtInducedStemLoss(0.002),0.1,'Loss is positive and proportional to stress');
      pF:=4.2;
      Near(W.DroughtInducedStemLoss(0.002),0.2,'Stress factor is limited to 1');
      W.STMWT_pl.c:=-1.95;
      Near(W.DroughtInducedStemLoss(0.002),0.05,'Loss is limited to the remaining stem');
      W.STMWT_pl.c:=0;W.NStem_pl.v:=0;
      Near(W.DroughtInducedStemLoss(0.002),0,'No division by zero stem N');
      Writeln('PASS: drought induced stem senescence');
    finally W.Free;end;
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
