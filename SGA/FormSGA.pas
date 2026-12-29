/// <summary> Form and model connection for parameter estimation with a genetic algorithm </summary>
unit FormSGA;

interface

uses
  Windows, Messages, SysUtils, Classes, vcl.Graphics, vcl.Controls, vcl.Forms, vcl.Dialogs,
  vcl.StdCtrls, vcl.ComCtrls, NumEdit, vcl.ExtCtrls, VCLTee.TeeProcs, VCLTee.TeEngine, VCLTee.Chart, VCLTee.series,
  OverlayImage, MathImge, UState, UMod, UMeasValue, vcl.Grids, AdvGrid, vcl.Buttons, BaseGrid,
  VclTee.TeeGDIPlus, UGeneticOptimizer;

type

  /// <summary> Estimates model parameters with TGeneticOptimizer. Minimizes the weighted sum of
  /// squared differences between simulated and measured values of the data series selected
  /// for optimization, using all scenarios of the control file. </summary>
  TModelOptimizer = class(TObject)
  private
    FOptimizer: TGeneticOptimizer;
    FParNames: TArray<string>;
    FValues: TArray<Double>;
    FReport: TStringList;
    FNData: Integer;
    FReferenceSum: Double;
    FOnGeneration: TProc<Integer>;
    function RunModel(const Values: TArray<Double>): Double;
    function SumOfSquares: Double;
    function Weight(MeasValue: TMeasValue): Double;
    function FindParameter(const FullName: string): TPar;
    procedure SetParameterValues;
    procedure ReportGeneration(Generation: Integer);
  public
    /// <summary> Model to be optimized </summary>
    Model: TMod;

    constructor Create;
    destructor Destroy; override;

    /// <summary> Removes all parameters and results. </summary>
    procedure Clear;

    /// <summary> Adds a parameter, named SubModel.Parameter, with its permitted range. </summary>
    procedure AddParameter(const FullName: string; const AMin, AMax: Double);

    /// <summary> Runs the optimization and one final simulation with the best values, which
    /// writes the usual output files. Afterwards the parameters have their previous values. </summary>
    procedure Optimize;

    /// <summary> Modelling efficiency (Nash and Sutcliffe) for a sum of squares: 1 is a perfect
    /// agreement, 0 is as good as the mean of each data series. </summary>
    function Efficiency(const ASumOfSquares: Double): Double;

    /// <summary> Settings and results of the genetic algorithm </summary>
    property Optimizer: TGeneticOptimizer read FOptimizer;
    /// <summary> Text report of the last optimization </summary>
    property Report: TStringList read FReport;
    /// <summary> Number of measured values used </summary>
    property NData: Integer read FNData;
    /// <summary> Called after each generation </summary>
    property OnGeneration: TProc<Integer> read FOnGeneration write FOnGeneration;
  end;

  TFormGAOpt = class(TForm)
    Button1: TButton;
    PageControl1: TPageControl;
    TabSheetTextOutput: TTabSheet;
    Memo1: TMemo;
    TabSheetOptparams: TTabSheet;
    Labelpopulationsize: TLabel;
    Labelmaxgenerations: TLabel;
    Labelcrossoverprobability: TLabel;
    Labelmutationprobability: TLabel;
    IntEditPopSize: TIntEdit;
    IntEditMaxGen: TIntEdit;
    FloatEditCrossProb: TFloatEdit;
    FloatEditMutProb: TFloatEdit;
    TabsheetFitness: TTabSheet;
    Chart1: TChart;
    TabSheetParameter: TTabSheet;
    ChartParms: TChart;
    TabSheet3DOut: TTabSheet;
    AdvStringGridParams: TAdvStringGrid;
    TabSheet3: TTabSheet;
    SrcLabel: TLabel;
    DstLabel: TLabel;
    IncludeBtnPar: TSpeedButton;
    IncAllBtnPar: TSpeedButton;
    ExcludeBtnPar: TSpeedButton;
    ExAllBtnPar: TSpeedButton;
    Label1: TLabel;
    Label2: TLabel;
    IncludeBtnData: TSpeedButton;
    IncAllBtnData: TSpeedButton;
    ExcludeBtnData: TSpeedButton;
    ExAllBtnData: TSpeedButton;
    Label3: TLabel;
    Label4: TLabel;
    SrcListPar: TListBox;
    DstListPar: TListBox;
    SrcListData: TListBox;
    DstListData: TListBox;
    LabelWeightOption: TLabel;
    Label5: TLabel;
    ComboBoxWeightOption: TComboBox;
    StatusBar1: TStatusBar;
    MathImage1: TMathImage;

    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure IncludeBtnParClick(Sender: TObject);
    procedure IncAllBtnParClick(Sender: TObject);
    procedure ExcludeBtnParClick(Sender: TObject);
    procedure ExAllBtnParClick(Sender: TObject);
    procedure IncludeBtnDataClick(Sender: TObject);
    procedure IncAllBtnDataClick(Sender: TObject);
    procedure ExcludeBtnDataClick(Sender: TObject);
    procedure ExAllBtnDataClick(Sender: TObject);
    procedure SetItem(List: TListBox; Index: Integer);
    function GetFirstSelection(List: TCustomListBox): Integer;
    procedure MoveSelected(List: TCustomListBox; Items: TStrings);
    procedure SetButtons;

    procedure UpdateParaValueListBox;
    procedure FormGAActivate;
  private
    { Private-Deklarationen }
    BestSeries, MedianSeries: TFastLineSeries;
    ParSeries: TArray<TFastLineSeries>;
    function GridNumber(Column, Row: Integer): Double;
    procedure WriteGridHeader;
    procedure SelectDataSeries;
    procedure PrepareCharts;
    procedure ShowGeneration(Generation: Integer);
  public
    { Public-Deklarationen }
    SGA: TModelOptimizer;

  end;

var

  FormGAOpt: TFormGAOpt;

implementation

{$R *.DFM}

uses
  math;

const
  ReportFileName = 'GA_report.txt';
  // columns of the parameter table
  ColName = 0;
  ColUnits = 1;
  ColValue = 2;
  ColMin = 3;
  ColMax = 4;
  ColBest = 5;

{ TModelOptimizer }

constructor TModelOptimizer.Create;
begin
  inherited Create;
  FReport := TStringList.Create;
  FOptimizer := TGeneticOptimizer.Create(RunModel);
  FOptimizer.OnGeneration := ReportGeneration;
end;

destructor TModelOptimizer.Destroy;
begin
  FOptimizer.Free;
  FReport.Free;
  inherited;
end;

procedure TModelOptimizer.Clear;
begin
  FOptimizer.ClearParameters;
  FParNames := nil;
  FReport.Clear;
end;

function TModelOptimizer.FindParameter(const FullName: string): TPar;
var
  SubModName: string;
  Success: Boolean;
begin
  Model.GetParameter(FullName, Result, SubModName, Success);
  if not Success then
    raise EArgumentException.CreateFmt('Parameter %s not found', [FullName]);
end;

procedure TModelOptimizer.AddParameter(const FullName: string; const AMin, AMax: Double);
begin
  FOptimizer.AddParameter(FullName, AMin, AMax, FindParameter(FullName).v);
  FParNames := FParNames + [FullName];
end;

function TModelOptimizer.Weight(MeasValue: TMeasValue): Double;
var
  StdError: Double;
begin
  // same weights as in the Marquardt optimization
  case Model.LMOptions.WeightOptions of
    OptDefaultWeight:
      StdError := MeasValue.meas * Model.LMOptions.DefaultError;
    OptMeasErrorWeight:
      StdError := MeasValue.err;
  else
    StdError := 1;
  end;
  if StdError = 0 then
    raise EInvalidOperation.Create('The measured values have no error values. ' +
      'Please select another weight option');
  Result := 1 / Sqr(StdError);
end;

function TModelOptimizer.SumOfSquares: Double;
var
  i, j, k, n: Integer;
  SubMod: TSubmodel;
  Series: TMeasList;
  Value: TMeasValue;
  SumWeights, SumValues, SumSquares, w: Double;
begin
  Result := 0;
  FNData := 0;
  FReferenceSum := 0;
  for i := 0 to Model.SubModStrList.Count - 1 do
  begin
    SubMod := Model.SubModel[i];
    // SomethingMeasured is not checked here, because it only describes the last scenario
    for j := 0 to SubMod.DataList.Count - 1 do
    begin
      Series := TMeasList(SubMod.DataList.Objects[j]);
      if not Series.SelForOpt then
        Continue;
      SumWeights := 0;
      SumValues := 0;
      SumSquares := 0;
      n := 0;
      for k := 0 to Series.Count - 1 do
      begin
        Value := TMeasValue(Series.Items[k]);
        // Source is only set for values compared with a simulated value. Simulated values of
        // zero are included, otherwise such results would look better than they are.
        if Value.Source = '' then
          Continue;
        w := Weight(Value);
        Result := Result + w * Sqr(Value.sim - Value.meas);
        SumWeights := SumWeights + w;
        SumValues := SumValues + w * Value.meas;
        SumSquares := SumSquares + w * Sqr(Value.meas);
        Inc(n);
      end;
      if n > 0 then
        FReferenceSum := FReferenceSum + SumSquares - Sqr(SumValues) / SumWeights;
      Inc(FNData, n);
    end;
  end;
end;

procedure TModelOptimizer.SetParameterValues;
var
  i: Integer;
begin
  for i := 0 to High(FParNames) do
    FindParameter(FParNames[i]).v := FValues[i];
end;

function TModelOptimizer.RunModel(const Values: TArray<Double>): Double;
var
  i: Integer;
  Pars: TArray<TPar>;
begin
  SetLength(Pars, Length(FParNames));
  for i := 0 to High(FParNames) do
  begin
    Pars[i] := FindParameter(FParNames[i]);
    // SelForOpt keeps the model from reading the value from the parameter file
    Pars[i].SelForOpt := True;
  end;
  FValues := Values;
  SetParameterValues;

  Model.f_GlobalOutput := nil;
  // some submodels read parameters from an Ini-file themselves, therefore the values are
  // set again after the initialization of each scenario
  Model.AfterInitAllSubMods := SetParameterValues;
  try
    Model.run;
    // a completed run has already freed this object
    Model.f_GlobalOutput := nil;
    Result := SumOfSquares;
  except
    on E: Exception do
    begin
      // the interrupted run left these files open, which would stop the next run
      FreeAndNil(Model.f_GlobalOutput);
      for i := 0 to Model.SubModStrList.Count - 1 do
        Model.SubModel[i].closeOutputfiles;
      // a combination of parameter values for which the model cannot be calculated
      if E is EMathError then
        Exit(TGeneticOptimizer.FailedCost);
      raise;
    end;
  end;
  if IsNan(Result) or IsInfinite(Result) then
    Result := TGeneticOptimizer.FailedCost;

  for i := 0 to High(FParNames) do
    if FindParameter(FParNames[i]) <> Pars[i] then
      raise EInvalidOperation.CreateFmt('Parameter %s cannot be optimized, ' +
        'because its submodel creates it again in each run', [FParNames[i]]);
  if FNData = 0 then
    raise EInvalidOperation.Create('None of the selected data series can be compared with ' +
      'the simulation. They need measured values within the simulated period and the ' +
      'same name as a state or variable of their submodel');
end;

function TModelOptimizer.Efficiency(const ASumOfSquares: Double): Double;
begin
  if FReferenceSum > 0 then
    Result := 1 - ASumOfSquares / FReferenceSum
  else
    Result := 0;
end;

procedure TModelOptimizer.ReportGeneration(Generation: Integer);
var
  Line: string;
  Value: Double;
begin
  Line := Format('%10d %14.6g %14.6g %10.4f', [Generation, FOptimizer.BestCost,
    FOptimizer.MedianCost, Efficiency(FOptimizer.BestCost)]);
  for Value in FOptimizer.BestValues do
    Line := Line + Format(' %14.6g', [Value]);
  FReport.Add(Line);
  if Assigned(FOnGeneration) then
    FOnGeneration(Generation);
end;

procedure TModelOptimizer.Optimize;
var
  i: Integer;
  Pars: TArray<TPar>;
  SavedValues: TArray<Double>;
  SavedSelection: TArray<Boolean>;
  SavedOutput: TContOutput;
  SavedSuppress, SavedWriteRes: Boolean;
  Line: string;
begin
  SetLength(Pars, Length(FParNames));
  SetLength(SavedValues, Length(FParNames));
  SetLength(SavedSelection, Length(FParNames));
  for i := 0 to High(FParNames) do
  begin
    Pars[i] := FindParameter(FParNames[i]);
    SavedValues[i] := Pars[i].v;
    SavedSelection[i] := Pars[i].SelForOpt;
  end;
  SavedOutput := Model.OptContOutput;
  SavedSuppress := Model.SuppressContOutput;
  SavedWriteRes := Model.WriteResIni;

  FReport.Clear;
  FReport.Add('Parameter estimation with a genetic algorithm');
  FReport.Add('');
  FReport.Add(Format('Population size        %d', [FOptimizer.PopulationSize]));
  FReport.Add(Format('Generations            %d', [FOptimizer.Generations]));
  FReport.Add(Format('Crossover probability  %g', [FOptimizer.CrossoverRate]));
  FReport.Add(Format('Mutation probability   %g', [FOptimizer.MutationRate]));
  FReport.Add('');
  Line := Format('%10s %14s %14s %10s', ['Generation', 'Best SumSqr', 'Median SumSqr',
    'Efficiency']);
  for i := 0 to High(FParNames) do
    Line := Line + Format(' %14s', [FParNames[i]]);
  FReport.Add(Line);

  try
    Model.SuppressContOutput := True;
    Model.WriteResIni := False;
    FOptimizer.Run;
    if FOptimizer.BestCost >= TGeneticOptimizer.FailedCost then
      raise EInvalidOperation.Create('No simulation with valid results. ' +
        'Please check the limits of the parameters');
    // final run with the best values and the output selected by the user
    Model.SuppressContOutput := SavedSuppress;
    Model.WriteResIni := SavedWriteRes;
    if RunModel(FOptimizer.BestValues) >= TGeneticOptimizer.FailedCost then
    begin
      Line := '';
      for i := 0 to High(FParNames) do
        Line := Line + Format(' %s = %g', [FParNames[i], FOptimizer.BestValues[i]]);
      raise EInvalidOperation.Create('The final simulation with the best values failed, ' +
        'its output is incomplete. Best values:' + Line);
    end;
  finally
    Model.AfterInitAllSubMods := nil;
    Model.SuppressContOutput := SavedSuppress;
    Model.WriteResIni := SavedWriteRes;
    Model.OptContOutput := SavedOutput;
    for i := 0 to High(Pars) do
    begin
      Pars[i].v := SavedValues[i];
      Pars[i].SelForOpt := SavedSelection[i];
    end;
  end;

  FReport.Add('');
  FReport.Add(Format('Simulations: %d, measured values: %d', [FOptimizer.Evaluations, FNData]));
end;

{ TFormGAOpt }

procedure TFormGAOpt.FormCreate(Sender: TObject);
begin
  SGA := TModelOptimizer.Create;
  SGA.OnGeneration := ShowGeneration;

  BestSeries := TFastLineSeries.Create(Self);
  BestSeries.ParentChart := Chart1;
  BestSeries.Title := 'Best';
  MedianSeries := TFastLineSeries.Create(Self);
  MedianSeries.ParentChart := Chart1;
  MedianSeries.Title := 'Median';

  IntEditPopSize.Value := 60;
  IntEditMaxGen.Value := 50;
  FloatEditCrossProb.Text := FloatToStr(SGA.Optimizer.CrossoverRate);
  FloatEditMutProb.Text := FloatToStr(SGA.Optimizer.MutationRate);
  WriteGridHeader;
end;

procedure TFormGAOpt.FormDestroy(Sender: TObject);
begin
  FreeAndNil(SGA);
end;

function TFormGAOpt.GridNumber(Column, Row: Integer): Double;
begin
  Result := StrToFloat(AdvStringGridParams.Cells[Column, Row]);
end;

procedure TFormGAOpt.WriteGridHeader;
begin
  with AdvStringGridParams do
  begin
    Cells[ColName, 0] := 'Name';
    Cells[ColUnits, 0] := 'Units';
    Cells[ColValue, 0] := 'Value';
    Cells[ColMin, 0] := 'Min';
    Cells[ColMax, 0] := 'Max';
    Cells[ColBest, 0] := 'Best';
  end;
end;

procedure TFormGAOpt.SelectDataSeries;
var
  i, j: Integer;
  SubMod: TSubmodel;
begin
  for i := 0 to SGA.Model.SubModStrList.Count - 1 do
  begin
    SubMod := SGA.Model.SubModel[i];
    for j := 0 to SubMod.DataList.Count - 1 do
      TMeasList(SubMod.DataList.Objects[j]).SelForOpt :=
        DstListData.Items.IndexOf(SubMod.Name + '.' + SubMod.DataList[j]) >= 0;
  end;
end;

procedure TFormGAOpt.PrepareCharts;
var
  i: Integer;
begin
  BestSeries.Clear;
  MedianSeries.Clear;
  for i := 0 to High(ParSeries) do
    ParSeries[i].Free;
  SetLength(ParSeries, DstListPar.Items.Count);
  for i := 0 to High(ParSeries) do
  begin
    ParSeries[i] := TFastLineSeries.Create(Self);
    ParSeries[i].ParentChart := ChartParms;
    ParSeries[i].Title := DstListPar.Items[i];
  end;
  MathImage1.Clear;
  if DstListPar.Items.Count < 2 then
    Exit;
  // the first two parameters within their limits and the efficiency from -1 to 1
  MathImage1.d3AspectRatio := False;
  MathImage1.d3SetWorld(GridNumber(ColMin, 1), GridNumber(ColMin, 2), -1,
    GridNumber(ColMax, 1), GridNumber(ColMax, 2), 1);
  MathImage1.Canvas.Pen.Color := clBlack;
  MathImage1.d3DrawAxes(DstListPar.Items[0], DstListPar.Items[1], 'efficiency',
    5, 5, 5, 0, 0, 0, True);
end;

procedure TFormGAOpt.ShowGeneration(Generation: Integer);
var
  i, X, Y: Integer;
  Values: TArray<Double>;

  function PlotValue(const SumOfSquares: Double): Double;
  begin
    // very poor results would hide the differences between the good ones
    Result := Max(-1, SGA.Efficiency(SumOfSquares));
  end;

begin
  Values := SGA.Optimizer.BestValues;
  BestSeries.AddXY(Generation, PlotValue(SGA.Optimizer.BestCost));
  MedianSeries.AddXY(Generation, PlotValue(SGA.Optimizer.MedianCost));
  for i := 0 to High(Values) do
    ParSeries[i].AddXY(Generation, Values[i]);
  if Length(Values) >= 2 then
  begin
    MathImage1.d3Window(Values[0], Values[1], PlotValue(SGA.Optimizer.BestCost), X, Y);
    MathImage1.Canvas.Pen.Color := clRed;
    MathImage1.Canvas.Ellipse(X - 4, Y - 4, X + 5, Y + 5);
  end;
  Chart1.Repaint;
  StatusBar1.Panels[0].Text := Format('Generation %d of %d, best efficiency %.4f',
    [Generation, SGA.Optimizer.Generations, SGA.Efficiency(SGA.Optimizer.BestCost)]);
  StatusBar1.Update;
end;

procedure TFormGAOpt.Button1Click(Sender: TObject);
var
  i: Integer;
  StartTime: TDateTime;
  Best: TArray<Double>;
begin
  if DstListPar.Items.Count = 0 then
  begin
    ShowMessage('No parameters selected !');
    Exit;
  end;
  if DstListData.Items.Count = 0 then
  begin
    ShowMessage('No Data selected !');
    Exit;
  end;

  StatusBar1.Panels[0].Text := '';
  StatusBar1.Panels[1].Text := '';
  SGA.Clear;
  SGA.Optimizer.PopulationSize := IntEditPopSize.Value;
  SGA.Optimizer.Generations := IntEditMaxGen.Value;
  SGA.Optimizer.CrossoverRate := FloatEditCrossProb.Value;
  SGA.Optimizer.MutationRate := FloatEditMutProb.Value;
  if ComboBoxWeightOption.ItemIndex >= 0 then
    SGA.Model.LMOptions.WeightOptions := TWeightOptions(ComboBoxWeightOption.ItemIndex);
  for i := 0 to DstListPar.Items.Count - 1 do
  begin
    AdvStringGridParams.Cells[ColBest, i + 1] := '';
    SGA.AddParameter(DstListPar.Items[i],
      GridNumber(ColMin, i + 1), GridNumber(ColMax, i + 1));
  end;
  SelectDataSeries;
  PrepareCharts;

  PageControl1.ActivePage := TabsheetFitness;
  StartTime := Now;
  Button1.Enabled := False;
  Screen.Cursor := crHourGlass;
  try
    try
      SGA.Optimize;
    except
      StatusBar1.Panels[0].Text := 'Optimization stopped by an error';
      raise;
    end;
    StatusBar1.Panels[0].Text := Format('Optimization completed, efficiency %.4f',
      [SGA.Efficiency(SGA.Optimizer.BestCost)]);
    StatusBar1.Panels[1].Text := 'Opt.Time : ' + TimeToStr(Now - StartTime);
  finally
    Screen.Cursor := crDefault;
    Button1.Enabled := True;
  end;

  Best := SGA.Optimizer.BestValues;
  for i := 0 to High(Best) do
    AdvStringGridParams.Cells[ColBest, i + 1] := FloatToStrF(Best[i], ffGeneral, 8, 2);
  Memo1.Lines.Assign(SGA.Report);
  if DirectoryExists(SGA.Model.GM_OutPutPath) then
    SGA.Report.SaveToFile(IncludeTrailingPathDelimiter(SGA.Model.GM_OutPutPath) +
      ReportFileName);
end;

procedure TFormGAOpt.IncludeBtnParClick(Sender: TObject);
var
  Index: Integer;
begin
  Index := GetFirstSelection(SrcListPar);
  MoveSelected(SrcListPar, DstListPar.Items);
  SetItem(SrcListPar, Index);
  UpdateParaValueListBox;
end;

procedure TFormGAOpt.IncAllBtnParClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to SrcListPar.Items.Count - 1 do
    DstListPar.Items.AddObject(SrcListPar.Items[I],
      SrcListPar.Items.Objects[I]);
  SrcListPar.Items.Clear;
  SetItem(SrcListPar, 0);
  UpdateParaValueListBox;
end;

procedure TFormGAOpt.ExcludeBtnParClick(Sender: TObject);
var
  Index: Integer;
begin
  Index := GetFirstSelection(DstListPar);
  MoveSelected(DstListPar, SrcListPar.Items);
  SetItem(DstListPar, Index);
  UpdateParaValueListBox;
end;

procedure TFormGAOpt.ExAllBtnParClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to DstListPar.Items.Count - 1 do
    SrcListPar.Items.AddObject(DstListPar.Items[I],
      DstListPar.Items.Objects[I]);
  DstListPar.Items.Clear;
  SetItem(DstListPar, 0);
  UpdateParaValueListBox;
end;

procedure TFormGAOpt.IncludeBtnDataClick(Sender: TObject);
var
  Index: Integer;
begin
  Index := GetFirstSelection(SrcListData);
  MoveSelected(SrcListData, DstListData.Items);
  SetItem(SrcListData, Index);
end;

procedure TFormGAOpt.IncAllBtnDataClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to SrcListData.Items.Count - 1 do
    DstListData.Items.AddObject(SrcListData.Items[I],
      SrcListData.Items.Objects[I]);
  SrcListData.Items.Clear;
  SetItem(SrcListData, 0);
end;

procedure TFormGAOpt.ExcludeBtnDataClick(Sender: TObject);
var
  Index: Integer;
begin
  Index := GetFirstSelection(DstListData);
  MoveSelected(DstListData, SrcListData.Items);
  SetItem(DstListData, Index);
end;

procedure TFormGAOpt.ExAllBtnDataClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to DstListData.Items.Count - 1 do
    SrcListData.Items.AddObject(DstListData.Items[I],
      DstListData.Items.Objects[I]);
  DstListData.Items.Clear;
  SetItem(DstListData, 0);
end;

procedure TFormGAOpt.SetItem(List: TListBox; Index: Integer);
var
  MaxIndex: Integer;
begin
  with List do begin
    SetFocus;
    MaxIndex := List.Items.Count - 1;
    if Index = LB_ERR then Index := 0
    else if Index > MaxIndex then Index := MaxIndex;
    Selected[Index] := True;
  end;
  SetButtons;
end;

function TFormGAOpt.GetFirstSelection(List: TCustomListBox): Integer;
begin
  for Result := 0 to List.Items.Count - 1 do
    if List.Selected[Result] then Exit;
  Result := LB_ERR;
end;

procedure TFormGAOpt.MoveSelected(List: TCustomListBox; Items: TStrings);
var
  I: Integer;
begin
  for I := List.Items.Count - 1 downto 0 do
    if List.Selected[I] then begin
      Items.AddObject(List.Items[I], List.Items.Objects[I]);
      List.Items.Delete(I);
    end;
end;

procedure TFormGAOpt.UpdateParaValueListBox;
var
  i: Integer;
  SubModName: string;
  Success: Boolean;
  Par: TPar;
begin
  with AdvStringGridParams do
  begin
    RowCount := Max(2, DstListPar.Items.Count + 1);
    for i := ColName to ColBest do
      Cells[i, 1] := '';
    for i := 0 to DstListPar.Items.Count - 1 do
    begin
      SGA.Model.GetParameter(DstListPar.Items[i], Par, SubModName, Success);
      if not Success then
        Continue;
      Cells[ColName, i + 1] := Par.Name;
      Cells[ColUnits, i + 1] := Par.Units;
      Cells[ColValue, i + 1] := FloatToStrF(Par.v, ffGeneral, 8, 2);
      // Min and Max are proposals for the range, to be adapted by the user
      Cells[ColMin, i + 1] := FloatToStrF(Min(Par.v / 5, Par.v * 5), ffGeneral, 5, 2);
      Cells[ColMax, i + 1] := FloatToStrF(Max(Par.v / 5, Par.v * 5), ffGeneral, 5, 2);
      Cells[ColBest, i + 1] := '';
    end;
  end;
end;

procedure TFormGAOpt.SetButtons;
var
  SrcEmptyPar, DstEmptyPar,
    SrcEmptyData, DstEmptyData: Boolean;
begin
  SrcEmptyPar := SrcListPar.Items.Count = 0;
  DstEmptyPar := DstListPAr.Items.Count = 0;
  SrcEmptyData := SrcListData.Items.Count = 0;
  DstEmptyData := DstListData.Items.Count = 0;
  IncludeBtnPar.Enabled := not SrcEmptyPar;
  IncAllBtnPar.Enabled := not SrcEmptyPar;
  ExcludeBtnPar.Enabled := not DstEmptyPar;
  ExAllBtnPar.Enabled := not DstEmptyPar;
  IncludeBtnData.Enabled := not SrcEmptyData;
  IncAllBtnData.Enabled := not SrcEmptyData;
  ExcludeBtndata.Enabled := not DstEmptyData;
  ExAllBtnData.Enabled := not DstEmptyData;
end;

procedure TFormGAOpt.FormGAActivate;
var
  i, j: Integer;
  SubMod: TSubmodel;
begin
  SrcListPar.Clear;
  SrcListData.Clear;
  DstListPar.Clear;
  DstListData.Clear;
  ComboBoxWeightOption.ItemIndex := Ord(SGA.Model.LMOptions.WeightOptions);

  for i := 0 to SGA.Model.SubModStrList.Count - 1 do
  begin
    SubMod := SGA.Model.SubModel[i];
    for j := 0 to SubMod.ParStrList.Count - 1 do
      SrcListPar.Items.Add(SubMod.Name + '.' + SubMod.ParStrList[j]);
    for j := 0 to SubMod.DataList.Count - 1 do
      SrcListData.Items.Add(SubMod.Name + '.' + SubMod.DataList[j]);
  end;
  UpdateParaValueListBox;
  SetButtons;
end;

end.
