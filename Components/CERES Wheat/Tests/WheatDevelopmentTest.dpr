/// <summary>Sowing date, time step, measured dates and stage sequence of TDevelopment.</summary>
program WheatDevelopmentTest;
{$APPTYPE CONSOLE}
uses System.SysUtils, System.Math, System.DateUtils, System.IOUtils, UMod, UState, UMeasValue, Development;
type
  TProc = reference to procedure(D: TDevelopment);

var DOY, Temp, DayLen: Double;
  /// <summary>Temperature below the base temperature until this date.</summary>
  ColdUntil: Double = 0;

procedure Near(A, B, Tolerance: Double; const Msg: string);
begin
  if IsNan(A) or IsInfinite(A) or (Abs(A-B)>Tolerance) then
    raise Exception.CreateFmt('%s: %.12g <> %.12g',[Msg,A,B]);
end;

procedure Check(OK: Boolean; const Msg: string);
begin
  if not OK then raise Exception.Create(Msg);
end;

/// <summary>Simulates from StartDate to EndDate with a sinusoidal course of temperature and daylength.</summary>
/// <param name="Setup">Called before initialization.</param>
/// <param name="Daily">Called after every time step.</param>
/// <param name="Final">Called at the end of the simulation.</param>
procedure Run(Sowing: Double; const RecalcOption: string; StartDate, EndDate, dt: Double; Setup, Daily, Final: TProc);
var D: TDevelopment; C: TMod; Dir: string; t: Double;
begin
  Dir:=TPath.Combine(TPath.GetTempPath,TPath.GetGUIDFileName);TDirectory.CreateDirectory(Dir);
  D:=TDevelopment.Create;C:=TMod.Create;
  try
    C.StateIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'state.ini'));
    C.ParamIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'param.ini'));
    C.OptionIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'option.ini'));
    C.ActIniFile:=TMyIniFile.Create(TPath.Combine(Dir,'B.ini'));
    D.Name:='Development1';
    C.ParamIniFile.WriteFloat(D.Name,'sowingdate',Sowing);
    if RecalcOption<>'' then C.OptionIniFile.WriteString(D.Name,'RecalcSowingDate',RecalcOption);
    C.Time.v:=StartDate;C.Time.c:=dt;D.SM_GlobMod:=C;
    if Assigned(Setup) then Setup(D);
    D.Init(C);
    D.TMPM.Search:=False;D.TMPM.setPointer(@Temp);
    D.daylengthp.Search:=False;D.daylengthp.setPointer(@DayLen);
    D.dayofyear.Search:=False;D.dayofyear.setPointer(@DOY);
    t:=StartDate;
    while t<EndDate do begin
      C.Time.v:=t;DOY:=DayOfTheYear(t);
      Temp:=9-8.5*Cos(2*Pi*(DOY-20)/365);DayLen:=13-4.7*Cos(2*Pi*(DOY+10)/365);
      if t<ColdUntil then Temp:=-2;
      D.CalcRates;D.Integrate;
      if Assigned(Daily) then Daily(D);
      t:=t+dt;
    end;
    if Assigned(Final) then Final(D);
  finally D.Free;C.Free;TDirectory.Delete(Dir,True);end;
end;

/// <summary>A day of the year and the corresponding date give the same development.</summary>
procedure TestSowingDate;
var Start, Stop, Sowing, Flower, YellowRipe: Double;
begin
  Start:=EncodeDate(2010,9,1);Stop:=EncodeDate(2011,9,1);Sowing:=EncodeDate(2010,9,20);
  Run(Sowing,'true',Start,Stop,1,nil,procedure(D:TDevelopment) begin
    if D.GlobTime.v<Sowing then Near(D.tsums.v,0,0,'No temperature sum before the sowing date');
  end,procedure(D:TDevelopment) begin
    Near(D.sowingdate.v,Sowing,0,'A date is not changed by the option');
    Near(D.DayOfYearSowingDate.v,263,0,'Day of the year of the sowing date');
    Near(D.DaySSow.v,Stop-Sowing,1E-9,'Days since sowing');
    Flower:=D.DOY_BegFlower.v;YellowRipe:=D.DOY_YellowRipeness.v;
    Check(Flower>100,'Flowering');
  end);
  Run(263,'',Start,Stop,1,nil,procedure(D:TDevelopment) begin
    if D.GlobTime.v<Sowing then Near(D.tsums.v,0,0,'No temperature sum before the sowing day');
  end,procedure(D:TDevelopment) begin
    Near(D.DayOfYearSowingDate.v,263,0,'Day of the year');
    Near(D.DaySSow.v,Stop-Sowing,1E-9,'Days since sowing with day of the year');
    Near(D.DOY_BegFlower.v,Flower,0,'Flowering with day of the year');
    Near(D.DOY_YellowRipeness.v,YellowRipe,0,'Ripeness with day of the year');
  end);
  /// <summary>The property uses the day of the year of a date from another year.</summary>
  Run(EncodeDate(2006,9,20),'false',Start,Stop,1,procedure(D:TDevelopment) begin D.Opt_ReCalcSowingDate:=True;end,nil,
  procedure(D:TDevelopment) begin
    Near(D.sowingdate.v,263,0,'Sowing date converted to day of the year');
    Near(D.DOY_BegFlower.v,Flower,0,'Flowering with date of another year');
  end);
  Writeln('PASS: sowing date and day of the year');
end;

/// <summary>A crop sown before a cold autumn develops in spring, also without any temperature sum in the old year.</summary>
procedure TestColdAutumn;
var Stage: array[Boolean] of Double; DayOfYear: Boolean; Sowing: Double;
begin
  ColdUntil:=EncodeDate(2011,2,1);
  try
    for DayOfYear:=False to True do begin
      if DayOfYear then Sowing:=314 else Sowing:=EncodeDate(2010,11,10);
      Run(Sowing,'',EncodeDate(2010,9,1),EncodeDate(2011,7,1),1,nil,procedure(D:TDevelopment) begin
        if D.GlobTime.v<ColdUntil then Near(D.tsums.v,0,0,'No temperature sum in the cold period');
      end,procedure(D:TDevelopment) begin Stage[DayOfYear]:=D.ec.v;end);
    end;
  finally ColdUntil:=0;end;
  Check(Stage[False]>30,'Development in spring');
  Near(Stage[True],Stage[False],1E-9,'BBCH after a cold autumn');
  Writeln('PASS: sowing before a cold autumn');
end;

/// <summary>The temperature sum until the measured BBCH 30 starts at sowing in both modes.</summary>
procedure TestSumsUntilMeasurement;
var S30: array[Boolean] of Double; DayOfYear: Boolean; Sowing: Double;
begin
  for DayOfYear:=False to True do begin
    if DayOfYear then Sowing:=263 else Sowing:=EncodeDate(2010,9,20);
    Run(Sowing,'',EncodeDate(2010,8,1),EncodeDate(2011,7,1),1,procedure(D:TDevelopment)
    var L: TMeasList;
    begin
      L:=TMeasList.Create('ec','');L.Add(TMeasValue.Create(EncodeDate(2011,4,10),30,-99,'B.ini'));
      D.DataList.AddObject('ec',L);
    end,nil,procedure(D:TDevelopment) begin S30[DayOfYear]:=D.TSum_until_EC_30.v;end);
  end;
  Check(S30[False]>0,'Temperature sum');
  Near(S30[True],S30[False],1E-9,'Temperature sum until BBCH 30');
  Writeln('PASS: temperature sum until the measured BBCH 30');
end;

/// <summary>Days since sowing do not depend on the time step.</summary>
procedure TestTimeStep;
var Sowing, Stop: Double;
begin
  Sowing:=EncodeDate(2010,9,20);Stop:=EncodeDate(2011,9,1);
  Run(Sowing,'',EncodeDate(2010,9,1),Stop,0.5,nil,nil,procedure(D:TDevelopment) begin
    Near(D.DaySSow.v,Stop-Sowing,1E-9,'Days since sowing with half-day steps');
  end);
  Writeln('PASS: days since sowing with half-day steps');
end;

/// <summary>Only the BBCH 30 measurement of the current scenario starts the temperature sum.</summary>
procedure TestMeasuredEC30;
  procedure RunWith(const Scenario: string; Expected: Boolean);
  begin
    Run(EncodeDate(2010,9,20),'',EncodeDate(2010,9,1),EncodeDate(2011,9,1),1,procedure(D:TDevelopment)
    var L: TMeasList;
    begin
      L:=TMeasList.Create('ec','');L.Add(TMeasValue.Create(EncodeDate(2011,4,10),30,-99,Scenario));
      D.DataList.AddObject('ec',L);
    end,nil,procedure(D:TDevelopment) begin
      Check((D.TSumEC30.v>0)=Expected,'Temperature sum since BBCH 30, measurement of '+Scenario);
    end);
  end;
begin
  RunWith('B.ini',True);RunWith('A.ini',False);
  Writeln('PASS: BBCH 30 date of the current scenario');
end;

/// <summary>BBCH does not decrease and follows the stage equations of the documentation.</summary>
procedure TestStages;
var Previous: Double;
begin
  Previous:=0;
  Run(EncodeDate(2010,9,20),'',EncodeDate(2010,9,1),EncodeDate(2011,9,1),1,nil,procedure(D:TDevelopment) begin
    Check(D.ec.v>=Previous-1E-9,'BBCH decreases');Previous:=D.ec.v;
    if D.cumvern.v>0 then Check(D.cumvern.v<D.MaxVernDays.v+1,'Vernalisation days above the maximum');
  end,procedure(D:TDevelopment) begin
    Check(D.ec.v>90,'Ripeness not reached');
    Check(D.cumvern.v>=D.MaxVernDays.v,'Vernalisation days stay at the maximum');
  end);
  Writeln('PASS: sequence of the stages');
end;

begin
  try
    if (ParamCount=0) or (ParamStr(1)='sowing') then TestSowingDate;
    if (ParamCount=0) or (ParamStr(1)='cold') then TestColdAutumn;
    if (ParamCount=0) or (ParamStr(1)='sums') then TestSumsUntilMeasurement;
    if (ParamCount=0) or (ParamStr(1)='step') then TestTimeStep;
    if (ParamCount=0) or (ParamStr(1)='ec30') then TestMeasuredEC30;
    if (ParamCount=0) or (ParamStr(1)='stages') then TestStages;
  except on E:Exception do begin Writeln(E.ClassName+': '+E.Message);Halt(1);end;end;
end.
