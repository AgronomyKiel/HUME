/// <summary> Real-coded genetic algorithm for the minimization of an objective function with
/// bounded parameters. The unit does not depend on the model or on the user interface. </summary>
unit UGeneticOptimizer;

interface

uses
  System.SysUtils;

type

  /// <summary> Function to be minimized. Receives one value for each parameter. </summary>
  TObjectiveFunction = reference to function(const Values: TArray<Double>): Double;

  /// <summary> Name and permitted range of a parameter </summary>
  TParameterRange = record
    Name: string;
    MinValue: Double;
    MaxValue: Double;
    StartValue: Double;
  end;

  /// <summary> One candidate solution. Genes are parameter values scaled to the range 0 to 1. </summary>
  TCandidate = record
    Genes: TArray<Double>;
    Cost: Double;
  end;

  /// <summary> Genetic algorithm working directly with real numbers instead of bit strings.
  /// Parents are chosen in tournaments, so that only the order of the objective values matters
  /// and no fitness scaling is needed. Children are created by blend crossover and normally
  /// distributed mutations, which become smaller towards the last generation. The best
  /// candidates always survive, so the best solution found is never lost. </summary>
  TGeneticOptimizer = class
  private
    FRanges: TArray<TParameterRange>;
    FPopulation: TArray<TCandidate>;
    FObjective: TObjectiveFunction;
    FOnGeneration: TProc<Integer>;
    FPopulationSize: Integer;
    FGenerations: Integer;
    FCrossoverRate: Double;
    FMutationRate: Double;
    FSeed: Integer;
    FEvaluations: Integer;
    procedure CheckSettings;
    procedure Evaluate(var Candidate: TCandidate);
    procedure CreateFirstPopulation;
    procedure CreateNextPopulation(const Progress: Double);
    procedure SortPopulation;
    function SelectParent: Integer;
    function ValuesOf(const Candidate: TCandidate): TArray<Double>;
    function GetBestCost: Double;
    function GetMedianCost: Double;
  public const
    /// <summary> Objective value of candidates for which no valid result was calculated </summary>
    FailedCost = 1E300;
    /// <summary> Number of best candidates taken over unchanged </summary>
    EliteCount = 2;
    /// <summary> Number of candidates competing to become a parent </summary>
    TournamentSize = 3;
  public
    constructor Create(const AObjective: TObjectiveFunction);

    /// <summary> Adds a parameter. The start value becomes part of the first population. </summary>
    procedure AddParameter(const AName: string; const AMin, AMax, AStart: Double);

    /// <summary> Removes all parameters. </summary>
    procedure ClearParameters;

    /// <summary> Searches the minimum of the objective function. </summary>
    procedure Run;

    /// <summary> Parameter values of the best solution found so far </summary>
    function BestValues: TArray<Double>;

    /// <summary> Objective value of the best solution found so far </summary>
    property BestCost: Double read GetBestCost;
    /// <summary> Median objective value of the actual population </summary>
    property MedianCost: Double read GetMedianCost;
    /// <summary> Number of evaluations of the objective function </summary>
    property Evaluations: Integer read FEvaluations;

    property PopulationSize: Integer read FPopulationSize write FPopulationSize;
    property Generations: Integer read FGenerations write FGenerations;
    /// <summary> Probability that two parents are combined (0 to 1) </summary>
    property CrossoverRate: Double read FCrossoverRate write FCrossoverRate;
    /// <summary> Probability of a mutation for each parameter of a child (0 to 1) </summary>
    property MutationRate: Double read FMutationRate write FMutationRate;
    /// <summary> Start of the random number sequence. 0 gives a different sequence in each run. </summary>
    property Seed: Integer read FSeed write FSeed;
    /// <summary> Called after each generation, with 0 for the first population </summary>
    property OnGeneration: TProc<Integer> read FOnGeneration write FOnGeneration;
  end;

implementation

uses
  System.Math, System.Generics.Collections, System.Generics.Defaults;

const
  // Children can lie outside the range between their parents by this fraction of the distance
  BlendExtension = 0.5;
  // Standard deviation of mutations, as a fraction of the parameter range
  FirstMutationWidth = 0.2;
  LastMutationWidth = 0.002;

/// <summary> Reflects a gene at the limits of its range. </summary>
function KeepInRange(Gene: Double): Double;
begin
  if Gene < 0 then
    Gene := -Gene;
  if Gene > 1 then
    Gene := 2 - Gene;
  Result := EnsureRange(Gene, 0, 1);
end;

constructor TGeneticOptimizer.Create(const AObjective: TObjectiveFunction);
begin
  inherited Create;
  FObjective := AObjective;
  FPopulationSize := 40;
  FGenerations := 50;
  FCrossoverRate := 0.9;
  FMutationRate := 0.2;
end;

procedure TGeneticOptimizer.AddParameter(const AName: string; const AMin, AMax,
  AStart: Double);
var
  Range: TParameterRange;
begin
  if not (AMin < AMax) then
    raise EArgumentException.CreateFmt(
      'Parameter %s: the minimum must be smaller than the maximum', [AName]);
  Range.Name := AName;
  Range.MinValue := AMin;
  Range.MaxValue := AMax;
  Range.StartValue := AStart;
  FRanges := FRanges + [Range];
end;

procedure TGeneticOptimizer.ClearParameters;
begin
  FRanges := nil;
  FPopulation := nil;
end;

procedure TGeneticOptimizer.CheckSettings;
begin
  if Length(FRanges) = 0 then
    raise EArgumentException.Create('No parameters selected');
  if FPopulationSize < 2 * EliteCount then
    raise EArgumentException.CreateFmt('The population size must be at least %d',
      [2 * EliteCount]);
  if FGenerations < 1 then
    raise EArgumentException.Create('The number of generations must be at least 1');
  if not (InRange(FCrossoverRate, 0, 1) and InRange(FMutationRate, 0, 1)) then
    raise EArgumentException.Create('Probabilities must be between 0 and 1');
end;

function TGeneticOptimizer.ValuesOf(const Candidate: TCandidate): TArray<Double>;
var
  i: Integer;
begin
  SetLength(Result, Length(FRanges));
  for i := 0 to High(FRanges) do
    Result[i] := FRanges[i].MinValue + Candidate.Genes[i] *
      (FRanges[i].MaxValue - FRanges[i].MinValue);
end;

procedure TGeneticOptimizer.Evaluate(var Candidate: TCandidate);
var
  SavedRandSeed: Integer;
begin
  // The objective function can use or reset the global random numbers as well. Without
  // restoring them, all children could be created with the same random numbers.
  SavedRandSeed := RandSeed;
  try
    Candidate.Cost := FObjective(ValuesOf(Candidate));
  finally
    RandSeed := SavedRandSeed;
  end;
  Inc(FEvaluations);
  if IsNan(Candidate.Cost) or IsInfinite(Candidate.Cost) then
    Candidate.Cost := FailedCost;
end;

procedure TGeneticOptimizer.CreateFirstPopulation;
var
  i, j, Other, Swap: Integer;
  Section: TArray<Integer>;
begin
  SetLength(FPopulation, FPopulationSize);
  SetLength(Section, FPopulationSize);
  for i := 0 to High(FPopulation) do
    SetLength(FPopulation[i].Genes, Length(FRanges));

  // The range of each parameter is divided into as many sections as there are candidates
  // and each section is used once. This covers the range more evenly than random values.
  for j := 0 to High(FRanges) do
  begin
    for i := 0 to High(Section) do
      Section[i] := i;
    for i := High(Section) downto 1 do
    begin
      Other := Random(i + 1);
      Swap := Section[i];
      Section[i] := Section[Other];
      Section[Other] := Swap;
    end;
    for i := 0 to High(FPopulation) do
      FPopulation[i].Genes[j] := (Section[i] + Random) / FPopulationSize;
  end;

  // The start values are a candidate as well
  for j := 0 to High(FRanges) do
    FPopulation[0].Genes[j] := EnsureRange((FRanges[j].StartValue - FRanges[j].MinValue) /
      (FRanges[j].MaxValue - FRanges[j].MinValue), 0, 1);

  for i := 0 to High(FPopulation) do
    Evaluate(FPopulation[i]);
end;

procedure TGeneticOptimizer.SortPopulation;
begin
  TArray.Sort<TCandidate>(FPopulation, TComparer<TCandidate>.Construct(
    function(const Left, Right: TCandidate): Integer
    begin
      // CompareValue would treat nearly equal values as equal and could lose the best one
      if Left.Cost < Right.Cost then
        Result := -1
      else if Left.Cost > Right.Cost then
        Result := 1
      else
        Result := 0;
    end));
end;

function TGeneticOptimizer.SelectParent: Integer;
var
  i: Integer;
begin
  // The population is sorted, so the smallest index wins the tournament
  Result := Random(FPopulationSize);
  for i := 2 to TournamentSize do
    Result := Min(Result, Random(FPopulationSize));
end;

procedure TGeneticOptimizer.CreateNextPopulation(const Progress: Double);
var
  Children: TArray<TCandidate>;
  Mother, Father, i, j: Integer;
  Width, Lower, Distance: Double;
  Combine: Boolean;
begin
  Width := FirstMutationWidth * Power(LastMutationWidth / FirstMutationWidth, Progress);
  SetLength(Children, FPopulationSize);
  for i := 0 to EliteCount - 1 do
    Children[i] := FPopulation[i];

  for i := EliteCount to High(Children) do
  begin
    Mother := SelectParent;
    Father := SelectParent;
    Combine := Random < FCrossoverRate;
    SetLength(Children[i].Genes, Length(FRanges));
    for j := 0 to High(FRanges) do
    begin
      Children[i].Genes[j] := FPopulation[Mother].Genes[j];
      if Combine then
      begin
        Lower := Min(FPopulation[Mother].Genes[j], FPopulation[Father].Genes[j]);
        Distance := Abs(FPopulation[Mother].Genes[j] - FPopulation[Father].Genes[j]);
        Children[i].Genes[j] := Lower + Distance *
          (Random * (1 + 2 * BlendExtension) - BlendExtension);
      end;
      if Random < FMutationRate then
        Children[i].Genes[j] := Children[i].Genes[j] + RandG(0, Width);
      Children[i].Genes[j] := KeepInRange(Children[i].Genes[j]);
    end;
    Evaluate(Children[i]);
  end;
  FPopulation := Children;
end;

procedure TGeneticOptimizer.Run;
var
  Generation: Integer;
begin
  CheckSettings;
  if FSeed <> 0 then
    RandSeed := FSeed
  else
    Randomize;
  FEvaluations := 0;

  for Generation := 0 to FGenerations do
  begin
    if Generation = 0 then
      CreateFirstPopulation
    else
      CreateNextPopulation(Generation / FGenerations);
    SortPopulation;
    if Assigned(FOnGeneration) then
      FOnGeneration(Generation);
  end;
end;

function TGeneticOptimizer.BestValues: TArray<Double>;
begin
  Result := ValuesOf(FPopulation[0]);
end;

function TGeneticOptimizer.GetBestCost: Double;
begin
  Result := FPopulation[0].Cost;
end;

function TGeneticOptimizer.GetMedianCost: Double;
begin
  Result := FPopulation[FPopulationSize div 2].Cost;
end;

end.
