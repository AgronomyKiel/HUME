/// <summary>
/// Implements different methods for soil water uptake from a one dimensional soil layer
/// </summary>
/// <remarks>
/// <author>
/// Henning Kage, Dorothee Neukam, Ulf Böttcher & Agronomy Group, University of Kiel
/// </author>
/// </remarks>

unit URootedSoil;

interface

{$IFDEF LINUX}
{$DEFINE NONVISUAL}
{$ENDIF LINUX}

uses
  USoilWaterMod, UMod, UState,
{$IFNDEF NONVISUAL}
  Vcl.Dialogs,
{$ENDIF}
  ULayeredSoil,
  classes,
  UAbstractPlant,
  WFlowFunctions,
  URootGrowthUtils;

const
  /// <summary> Maximum number of soil layers for root water uptake calculation </summary>
  Max_Root_Index = RootLengthDensityLayerCount;

type
  real = double;

  /// <summary>Water amount contributions assigned to the ten RLD classes in each soil layer [cm].</summary>
  TSoilWaterAmountMatrix = array [1 .. Max_Root_Index,
    1 .. RootLengthDensityMomentCount] of real;

  /// <summary>Water uptake rate contributions assigned to the ten RLD classes in each soil layer [cm.d-1].</summary>
  TSoilWaterSinkMatrix = array [1 .. Max_Root_Index,
    1 .. RootLengthDensityMomentCount] of real;

  /// <summary>Options for calculating the sink reduction factor for root water uptake.</summary>
  TSinkTermMethod = (nFK_crit, Psicrit, Psicrit_corr, Feddes, MFP);

  /// <summary>Options for distributing potential MFP uptake over layers or root length density classes.</summary>
  TMFPUptakeDistribution = (MaximumFlow, Empirical);

  /// <summary> Options for calculation of automatic irrigation </summary>
  TAutoirriMethod = (amTransRatio, amProznFKWe, amProznFKActRootedComps);

  /// <summary> Options for calculation of sink reduction factor based on root length distribution and potential water uptake </summary>
  T_Sqrwl_Funct = (ReductionFactor, NoReductionFactor);

  /// <summary> Model component for adding root soil water uptake to the simulation of vertical (1D) soil water transport
  /// The distribution of water uptake over the soil layers and the calculation of drought limited water uptake can
  /// be calculated with different options
  /// </summary>
  TSoilWaterModelR = class(TSoilWaterMod)

  private
    f_Sqrwl_funct: T_Sqrwl_Funct;
    /// <summary>Link to the total root length density moment matrix.</summary>
    fWldMoments: PRootLengthDensityMomentMatrix;

    /// <summary>Link to the effective root length density moment matrix.</summary>
    fEffWldMoments: PRootLengthDensityMomentMatrix;
    /// <summary>Tracks automatic plant coupling separately from explicitly supplied root-module matrices.</summary>
    fMomentsFromPlant: boolean;

    /// <summary> internal variable for summing up all sink terms </summary>
    Sum_Sink: real;

    /// <summary> field for option with or without roots, if false water uptake is calculated without considering root distribution and sink reduction,
    /// if true root distribution and sink reduction are considered </summary>
    FWithRoots: boolean;

    /// <summary> field for automatic irrigation  (yes/no) </summary>
    fAutoirri: boolean;

    /// <summary> field for automatic irrigation method (amTransRatio, amProznFKWe, amProznFKActRootedComps) </summary>
    fAutoirriMethod: TAutoirriMethod;

    /// <summary> source of Psi2 value, could be supplied from plant model </summary>
    fPsi2Opt: TSource;

    /// <summary> field for option to use log scale for sink reduction </summary>
    fpsi_logscale: boolean;

    /// <summary>Field for the sink term calculation method.</summary>
    FSinkTermMethod: TSinkTermMethod;

    /// <summary>Whether MFP uptake is resolved into root length density classes.</summary>
    FWithClasses: boolean;

    /// <summary>Method used to distribute potential MFP uptake.</summary>
    FMFPUptakeDistribution: TMFPUptakeDistribution;

    /// <summary> field for option to write the matrix flux table </summary>
    fWriteMFPTable: boolean;

    /// <summary>Whether SinkRedF has been calculated since the last initialization.</summary>
    fSinkRedFInitialized: boolean;

    /// <summary>Whether the warning about former Feddes parameter names has been given.</summary>
    fFormerFeddesWarned: boolean;

    /// <summary> procedure for setting the with roots option </summary>
    procedure setWithRoots(settrue: boolean);
    procedure CreateOptionsRootedSoil;
    procedure FreeMFPTables;
    procedure InitializeSoilWaterMatrices;
    /// <summary>Updates the actual standard deviation of volumetric soil water content in every layer.</summary>
    procedure CalculateSoilWaterContentStandardDeviations;
    /// <summary>Calculates MFP-limited uptake for every root length density class and soil layer.</summary>
    procedure CalculateSinkMatrix;
    /// <summary>Calculates MFP-limited uptake using one mean root length density per soil layer.</summary>
    procedure CalculateMFPLayerSinks;
    function CalculateEmpiricalSinkWeight(const RootLengthDensity,
      LayerThickness: real; const LayerIndex: integer): real;
    procedure UpdateSoilWaterAmountMatrix(const SurfaceWaterAddition: real);
    /// <summary>Distributes potential transpiration over the rooted layers and applies the sink reduction factors.</summary>
    procedure CalcPotentialSinks;
    /// <summary>Warns once if a value was assigned to a former Feddes parameter name, which has no effect.</summary>
    procedure CheckFormerFeddesParameters;
    /// <summary>Adds automatic irrigation to the first layer if the selected criterion is met.</summary>
    procedure AddIrrigation;
    /// <summary>Adds the irrigation of an internal time step and updates water content and tension of the first layer.</summary>
    /// <remarks>Except for the capacity model, water exceeding saturation is added to the ponded water and, above PondMax, to runoff.</remarks>
    procedure IrrigateFirstLayer;
    procedure CalcnFK;
    /// <summary>Calculates the soil water tension at the root surface of a layer and its differences to the bulk soil.</summary>
    /// <param name="i">Index of the soil layer.</param>
    /// <param name="Psi_Root">Receives the soil water tension at the root surface of layer i [cm].</param>
    procedure CalcPsiRoot(i: Integer; var Psi_Root: TSoilArray);
    /// <summary>Calculates psiRoot, the mean pF value of the rooted layers weighted by their root length.</summary>
    procedure CalcMeanRootZonePsi;
    // function GetWLD(Index:Integer):real; virtual;

  protected
    /// <summary>Applies the available-water limit and keeps class-resolved MFP sinks synchronized with the layer sinks.</summary>
    procedure LimitSinkRatesToAvailableWater; override;

    /// <summary>Adds the automatic irrigation to the global water balance.</summary>
    procedure CalcGlobalWaterBalance; override;

  public

    /// <summary> Option for automatic irrigation yes/no </summary>
    AutoIrriOptStr: Toption;

    /// <summary> Option for method of automatic irrigation (amTransRatio, amProznFKWe, amProznFKActRootedComps) </summary>
    AutoIrriMethodOptStr: Toption;

    /// <summary>Option for the sink term calculation method.</summary>
    SinkTermMethodOptStr: Toption;

    /// <summary>Option to resolve MFP uptake into root length density classes.</summary>
    WithClassesOptStr: Toption;

    /// <summary>Option for distributing potential MFP uptake.</summary>
    MFPUptakeDistributionOptStr: Toption;

    /// <summary> Option to write the matrix flux table </summary>
    WriteMFPTable: Toption;

    /// <summary> Array for soil water content differences between bulk soil and root surface for each soil layer [cm3/cm3] </summary>
    WcontDiff_arr: TSoilvarArray;
    /// <summary> Soil water tension differences between root surface and bulk soil for each soil layer [cm] </summary>
    PsiRootDiff_arr: TSoilvarArray;

    /// <summary> Array for proportional nFK values for each soil layer </summary>
    ProzNFK_arr: TSoilvarArray;

    /// <summary> Array for effective root length density distribution [cm/cm3] </summary>
    ExWld_arr: TSoilExtArray;
    /// <summary>Water amount contributions whose row sum equals WAmount for the soil layer [cm].</summary>
    SoilWaterAmountMatrix: TSoilWaterAmountMatrix;

    /// <summary>Water uptake contributions whose row sum equals Sink_arr for the soil layer [cm.d-1].</summary>
    SinkMatrix: TSoilWaterSinkMatrix;

    /// <summary>Actual standard deviation of volumetric soil water content in each layer [cm3.cm-3].</summary>
    ThetaStdDev_arr: TSoilvarArray;

    // w_influx : TSoilVarArray; /// Wasserinfluxraten [cm3.cm-1.d-1]

    /// <summary> Array for sink reduction factors for each soil layer </summary>
    SinkRedF: TSoilArray;

    /// <summary> mean soil water tension of the rooted layers weighted by root length [pF] </summary>
    psiRoot: TVar;

    /// <summary> water potential at which water uptake by the plant starts to decrease [cm] </summary>
    psi_2: Tpar;

    /// <summary> water potential at which water uptake by the plant stops [cm] </summary>
    psi_3: Tpar;

    /// <summary> root competition factor, 1 leads to proportional potential water uptake by relative root length, 0.5 accounts for root competition </summary>
    CompFactor: Tpar;

    /// <summary> irrigation rate [mm/d] as long as the criterion of the automatic irrigation is met </summary>
    IrriAmount: Tpar;

    /// <summary> critical nFK value [%] for triggering automatic irrigation </summary>
    Autoirri_nFKcrit: Tpar;
    /// <summary> relative plant available water [-] below which water uptake stops with the Psicrit and nFKcrit methods </summary>
    nfk_threshold: Tpar;
    /// <summary> Former name of psi2diff, overwritten with its value in Init </summary>
    feddes_a: Tpar;

    /// <summary> Difference in critical suction head between low and high potential transpiration [cm] </summary>
    psi2diff: Tpar;

    /// <summary> Former name of Trefhigh, overwritten with its value in Init </summary>
    feddes_b: Tpar;
    /// <summary> Upper potential transpiration threshold where psi2 reaches its minimum [mm/d] </summary>
    Trefhigh: Tpar;

    /// <summary> Former name of Treflow, overwritten with its value in Init </summary>
    feddes_c: Tpar;

    /// <summary> Lower potential transpiration threshold where psi2 reaches its maximum [mm/d] </summary>
    Treflow: Tpar;

    /// <summary> mean plant available water of the rooted compartments [%] </summary>
    ProznFK_act_rooted_comps: TVar;
    /// <summary> relative plant available water [-] below which water uptake decreases with the nFKcrit method </summary>
    nFKcrit: Tpar;

    /// <summary> potential transpiration (external variable) </summary>
    PotTrans: TexternV;

    /// <summary> interception (external variable) </summary>
    Interzeption: TexternV;

    /// <summary> actual transpiration rate [mm/d] </summary>
    ActTrans: TVar;

    /// <summary> ratio of actual to potential transpiration </summary>
    TransRatio: TVar;

    /// <summary> ratio of actual to potential sum of transpiration and interception </summary>
    TransIntRatio: TVar;

    /// <summary> ratio of actual evaporation to potential evapotranspiration including interception </summary>
    Eact_ETP: TVar;

    /// <summary> soil water tension at which water uptake starts to decrease [cm], from the parameter psi_2 or the plant model </summary>
    Psi2: TVar;

    /// <summary> actual number of rooted compartments </summary>
    act_rooted_comps: TVar;

    /// <summary> day of emergence (external variable) </summary>
    EmergenceDay: TexternV;

    /// <summary> cumulative automatic irrigation [mm] </summary>
    CumAutoIrrigation: TState;

    /// <summary> cumulative actual evapotranspiration [mm] </summary>
    CumET: TState;
    /// <summary> cumulative potential evapotranspiration [mm] </summary>
    CumETpot: TState;
    /// <summary> cumulative potential transpiration [mm] </summary>
    CumTranspot: TState;

    /// <summary> Option for weighting the distribution of potential uptake by the sink reduction factor </summary>
    f_SqrWl_Option: Toption;

    /// <summary> Option for sink reduction (SinkRedF calculation), log scale true/false </summary>
    psi_logscale: Toption;

    /// <summary> root radius [cm] </summary>
    RootRad: Tpar;

    /// <summary>Fraction of total root length density actively taking up water with the MFP sink method [-].</summary>
    FracActRoots: Tpar;

    /// <summary> array for matrix flux potential calculation </summary>
    MFP_arr: array [0 .. Max_Root_Index] of TMFP_table;
    /// <summary>Links the total and effective RLD moment matrices supplied by a root model.</summary>
    procedure SetRootLengthDensityMomentMatrices(AWldMoments,
      AEffWldMoments: PRootLengthDensityMomentMatrix);

    procedure SetPlantModel(NewPlantModel: TAbstractplant); override;
    procedure CreateAll; override;
    procedure BeforeDestruction; override;

    procedure Init(var GlobMod: TMod); override;

    procedure Calcsink_red_f;
    procedure CalcSinks; override;
    procedure CalcRatesAndIntegrate; override;
    procedure CalcRates; override;
    // procedure Integrate; override;

    /// <summary>Linked total root length density moment matrix.</summary>
    property WldMoments: PRootLengthDensityMomentMatrix read fWldMoments;

    /// <summary>Linked effective root length density moment matrix.</summary>
    property EffWldMoments: PRootLengthDensityMomentMatrix read fEffWldMoments;

    // property Wld_arr[Index : Integer]: real read getWLD;  /// Wurzell�ngendichten [cm.cm-3]

    // procedure Set_GlobMod(value:TMod);override;
  published
    property Ex_PotTrans: TexternV read PotTrans write PotTrans;
    property Ex_Interzeption: TexternV read Interzeption write Interzeption;
    property Ex_EmergenceDay: TexternV read EmergenceDay write EmergenceDay;
    property Par_Psi_2: Tpar read psi_2 write psi_2;
    property Par_psi_3: Tpar read psi_3 write psi_3;
    property Comp_fact: Tpar read CompFactor write CompFactor;
    property Par_nFKcrit: Tpar read nFKcrit write nFKcrit;
    property Par_RootRad: Tpar read RootRad write RootRad;
    property Par_FracActRoots: Tpar read FracActRoots write FracActRoots;
    property St_CumTrans: TState read CumTrans write CumTrans;
    property Var_ActTrans: TVar read ActTrans write ActTrans;
    property Var_TransRatio: TVar read TransRatio write TransRatio;
    property Var_ProznFK_act_rooted_comps: TVar read ProznFK_act_rooted_comps
      write ProznFK_act_rooted_comps;
    property Var_TransIntRatio: TVar read TransIntRatio write TransIntRatio;
    property Psi_Root: TVar read psiRoot write psiRoot;
    // property AutoIrrigate: TAutoIrri read fAutoIrrigate write fAutoIrrigate;
    property AutoirriMethod: TAutoirriMethod read fAutoirriMethod
      write fAutoirriMethod;
    property Opt_WithRoots: boolean read FWithRoots write setWithRoots;
    property OptSinkTermMethod: TSinkTermMethod read FSinkTermMethod
      write FSinkTermMethod;
    property Opt_WithClasses: boolean read FWithClasses write FWithClasses;
    property Opt_MFPUptakeDistribution: TMFPUptakeDistribution
      read FMFPUptakeDistribution write FMFPUptakeDistribution;
    property Opt_Psi2: TSource read fPsi2Opt write fPsi2Opt;
    // Source of Psi2 value
    property OptWriteMFPtable: boolean read fWriteMFPTable write fWriteMFPTable;

  end;

procedure Register;

implementation

uses
  SysUtils, math; // , dialogs;

const
  /// <summary>Defaults of the former Feddes parameter names feddes_a [cm], feddes_b and feddes_c [mm/d].</summary>
  FormerFeddesADefault = 400;
  FormerFeddesBDefault = 5;
  FormerFeddesCDefault = 1;

procedure TSoilWaterModelR.InitializeSoilWaterMatrices;
var
  LayerIndex, MomentIndex: integer;
  WaterAmountPerClass: real;
begin
  for LayerIndex := 1 to Max_Root_Index do
  begin
    if LayerIndex <= n_comp then
      WaterAmountPerClass := WAmount[LayerIndex].v /
        RootLengthDensityMomentCount
    else
      WaterAmountPerClass := 0.0;

    for MomentIndex := 1 to RootLengthDensityMomentCount do
    begin
      SoilWaterAmountMatrix[LayerIndex, MomentIndex] := WaterAmountPerClass;
      SinkMatrix[LayerIndex, MomentIndex] := 0.0;
    end;
  end;
  CalculateSoilWaterContentStandardDeviations;
end;

procedure TSoilWaterModelR.CalculateSoilWaterContentStandardDeviations;
var
  LayerIndex, MomentIndex: integer;
  LocalTheta, MeanTheta, SumSquaredDeviations: real;
begin
  for LayerIndex := 1 to Max_Root_Index do
  begin
    if (LayerIndex <= n_comp) and (Thick[LayerIndex] > 0.0) then
    begin
      MeanTheta := 0.0;
      for MomentIndex := 1 to RootLengthDensityMomentCount do
      begin
        LocalTheta := SoilWaterAmountMatrix[LayerIndex, MomentIndex] *
          RootLengthDensityMomentCount / Thick[LayerIndex];
        MeanTheta := MeanTheta + LocalTheta;
      end;
      MeanTheta := MeanTheta / RootLengthDensityMomentCount;

      SumSquaredDeviations := 0.0;
      for MomentIndex := 1 to RootLengthDensityMomentCount do
      begin
        LocalTheta := SoilWaterAmountMatrix[LayerIndex, MomentIndex] *
          RootLengthDensityMomentCount / Thick[LayerIndex];
        SumSquaredDeviations := SumSquaredDeviations +
          sqr(LocalTheta - MeanTheta);
      end;
      ThetaStdDev_arr[LayerIndex].v :=
        sqrt(SumSquaredDeviations / RootLengthDensityMomentCount);
    end
    else
      ThetaStdDev_arr[LayerIndex].v := 0.0;
  end;
end;

function TSoilWaterModelR.CalculateEmpiricalSinkWeight
  (const RootLengthDensity, LayerThickness: real;
  const LayerIndex: integer): real;
begin
  result := 0.0;
  if (RootLengthDensity <= 0.0) or (LayerThickness <= 0.0) then
    exit;

  result := power(RootLengthDensity * LayerThickness, CompFactor.v);
  if f_Sqrwl_funct = ReductionFactor then
    result := max(0.0, SinkRedF[LayerIndex]) * result;
end;


procedure TSoilWaterModelR.CalculateMFPLayerSinks;
var
  LayerIndex: integer;
  MaximumSinkRate, DistributionWeight: TSoilArray;
  ActiveRootLengthDensity, MatrixFluxPotential, MaximumInflux,
    PotentialLayerSink, PotentialProfileSink, RootCylinderRadius,
    TotalDistributionWeight: real;
begin
  Sum_Sink := 0.0;
  act_rooted_comps.v := 0.0;
  TotalDistributionWeight := 0.0;

  for LayerIndex := 1 to n_comp do
  begin
    Sink_arr[LayerIndex].v := 0.0;
    MaximumSinkRate[LayerIndex] := 0.0;
    DistributionWeight[LayerIndex] := 0.0;

    if (LayerIndex <= act_n_comp) and (ExWld_arr[LayerIndex].v > 0.0) then
    begin
      act_rooted_comps.v := LayerIndex;
      ActiveRootLengthDensity := FracActRoots.v *
        ExWld_arr[LayerIndex].v;

      if (ActiveRootLengthDensity > 0.0) and
        (MFP_arr[LayerIndex] <> nil) then
      begin
        MatrixFluxPotential := max(0.0,
          MFP_arr[LayerIndex].get_sumku(max(0.0, psi_arr[LayerIndex].v)));
        RootCylinderRadius := abstand_func(ActiveRootLengthDensity);
        if (MatrixFluxPotential > 0.0) and
          (0.56 * RootCylinderRadius > RootRad.v) then
        begin
          MaximumInflux := max(0.0, MFP_IWmax(MatrixFluxPotential,
            RootCylinderRadius, RootRad.v));
          MaximumSinkRate[LayerIndex] := MaximumInflux *
            ActiveRootLengthDensity * Thick[LayerIndex];
        end;
      end;

      case FMFPUptakeDistribution of
        MaximumFlow:
          DistributionWeight[LayerIndex] :=
            MaximumSinkRate[LayerIndex];
        Empirical:
          DistributionWeight[LayerIndex] :=
            CalculateEmpiricalSinkWeight(ExWld_arr[LayerIndex].v,
            Thick[LayerIndex], LayerIndex);
      end;
      TotalDistributionWeight := TotalDistributionWeight +
        DistributionWeight[LayerIndex];
    end;
  end;

  PotentialProfileSink := max(0.0, 0.1 * PotTrans.v);
  for LayerIndex := 1 to min(act_n_comp, Max_Root_Index) do
  begin
    if TotalDistributionWeight > 0.0 then
      PotentialLayerSink := PotentialProfileSink *
        DistributionWeight[LayerIndex] / TotalDistributionWeight
    else
      PotentialLayerSink := 0.0;

    Sink_arr[LayerIndex].v := min(MaximumSinkRate[LayerIndex],
      PotentialLayerSink);
    if PotentialLayerSink > 0.0 then
      SinkRedF[LayerIndex] := Sink_arr[LayerIndex].v / PotentialLayerSink
    else
      SinkRedF[LayerIndex] := 0.0;
    Sum_Sink := Sum_Sink + Sink_arr[LayerIndex].v;
  end;
end;


procedure TSoilWaterModelR.CalculateSinkMatrix;
var
  LayerIndex, MomentIndex: integer;
  DistributionWeightMatrix, MaximumSinkMatrix: TSoilWaterSinkMatrix;
  PotentialLayerSink: TSoilArray;
  ActiveRootLengthDensity, LocalTheta, LocalPsi, RootLengthDensity: real;
  MatrixFluxPotential, MaximumInflux, RootCylinderRadius: extended;
  PotentialCellSink, PotentialProfileSink,
    TotalDistributionWeight: real;
begin
  Sum_Sink := 0.0;
  act_rooted_comps.v := 0.0;
  TotalDistributionWeight := 0.0;

  for LayerIndex := 1 to Max_Root_Index do
  begin
    PotentialLayerSink[LayerIndex] := 0.0;
    if LayerIndex <= n_comp then
      Sink_arr[LayerIndex].v := 0.0;

    if (LayerIndex <= act_n_comp) and (ExWld_arr[LayerIndex].v > 0.0) then
      act_rooted_comps.v := LayerIndex;

    for MomentIndex := 1 to RootLengthDensityMomentCount do
    begin
      SinkMatrix[LayerIndex, MomentIndex] := 0.0;
      MaximumSinkMatrix[LayerIndex, MomentIndex] := 0.0;
      DistributionWeightMatrix[LayerIndex, MomentIndex] := 0.0;

      if FWithRoots and (LayerIndex <= act_n_comp) and
        (MFP_arr[LayerIndex] <> nil) then
      begin
        /// <summary>A linked zero row means no active roots; only a missing matrix uses the mean-density fallback.</summary>
        if fEffWldMoments <> nil then
          RootLengthDensity := max(0.0,
            fEffWldMoments^[LayerIndex, MomentIndex])
        else
          RootLengthDensity := max(0.0, ExWld_arr[LayerIndex].v);

        ActiveRootLengthDensity := RootLengthDensity * FracActRoots.v;
        if ActiveRootLengthDensity > 0.0 then
        begin
          // Each matrix cell stores one tenth of the layer water amount.
          LocalTheta := SoilWaterAmountMatrix[LayerIndex, MomentIndex] *
            RootLengthDensityMomentCount / Thick[LayerIndex];
          LocalTheta := max(WPar[LayerIndex].b_rest, min(WPar[LayerIndex].b_sat,
            LocalTheta));
          LocalPsi := WPar[LayerIndex].psi_b_f(LocalTheta);
          MatrixFluxPotential := max(0.0,
            MFP_arr[LayerIndex].get_sumku(LocalPsi));
          RootCylinderRadius := abstand_func(ActiveRootLengthDensity);

          if (MatrixFluxPotential > 0.0) and
            (0.56 * RootCylinderRadius > RootRad.v) then
          begin
            MaximumInflux := max(0.0, MFP_IWmax(MatrixFluxPotential,
              RootCylinderRadius, RootRad.v));
            MaximumSinkMatrix[LayerIndex, MomentIndex] := MaximumInflux *
              ActiveRootLengthDensity * Thick[LayerIndex] /
              RootLengthDensityMomentCount;
          end;
        end;

        case FMFPUptakeDistribution of
          MaximumFlow:
            DistributionWeightMatrix[LayerIndex, MomentIndex] :=
              MaximumSinkMatrix[LayerIndex, MomentIndex];
          Empirical:
            DistributionWeightMatrix[LayerIndex, MomentIndex] :=
              CalculateEmpiricalSinkWeight(RootLengthDensity,
              Thick[LayerIndex] / RootLengthDensityMomentCount, LayerIndex);
        end;
        TotalDistributionWeight := TotalDistributionWeight +
          DistributionWeightMatrix[LayerIndex, MomentIndex];
      end;
    end;
  end;

  PotentialProfileSink := max(0.0, 0.1 * PotTrans.v);
  for LayerIndex := 1 to min(act_n_comp, Max_Root_Index) do
  begin
    for MomentIndex := 1 to RootLengthDensityMomentCount do
    begin
      if TotalDistributionWeight > 0.0 then
        PotentialCellSink := PotentialProfileSink *
          DistributionWeightMatrix[LayerIndex, MomentIndex] /
          TotalDistributionWeight
      else
        PotentialCellSink := 0.0;

      SinkMatrix[LayerIndex, MomentIndex] :=
        min(MaximumSinkMatrix[LayerIndex, MomentIndex], PotentialCellSink);
      PotentialLayerSink[LayerIndex] := PotentialLayerSink[LayerIndex] +
        PotentialCellSink;
      Sink_arr[LayerIndex].v := Sink_arr[LayerIndex].v +
        SinkMatrix[LayerIndex, MomentIndex];
    end;

    if PotentialLayerSink[LayerIndex] > 0.0 then
      SinkRedF[LayerIndex] := Sink_arr[LayerIndex].v /
        PotentialLayerSink[LayerIndex]
    else
      SinkRedF[LayerIndex] := 0.0;
    Sum_Sink := Sum_Sink + Sink_arr[LayerIndex].v;
  end;
end;

procedure TSoilWaterModelR.LimitSinkRatesToAvailableWater;
var
  LayerIndex, MomentIndex: integer;
  OriginalSink, SinkScale, AvailableMomentWater, MaximumMomentSinkRate: real;
  OriginalSinks: TSoilArray;
begin
  for LayerIndex := 1 to n_comp do
    OriginalSinks[LayerIndex] := Sink_arr[LayerIndex].v;

  inherited LimitSinkRatesToAvailableWater;

  if (OptSinkTermMethod = MFP) and FWithClasses then
    for LayerIndex := 1 to min(act_n_comp, Max_Root_Index) do
    begin
      OriginalSink := OriginalSinks[LayerIndex];
      if OriginalSink > 0.0 then
        SinkScale := Sink_arr[LayerIndex].v / OriginalSink
      else
        SinkScale := 0.0;

      Sink_arr[LayerIndex].v := 0.0;
      for MomentIndex := 1 to RootLengthDensityMomentCount do
      begin
        SinkMatrix[LayerIndex, MomentIndex] :=
          max(0.0, SinkMatrix[LayerIndex, MomentIndex] * SinkScale);
        AvailableMomentWater :=
          max(0.0, SoilWaterAmountMatrix[LayerIndex, MomentIndex] -
          PWP_Arr[LayerIndex] * Thick[LayerIndex] /
          RootLengthDensityMomentCount);
        MaximumMomentSinkRate := AvailableMomentWater / dt.v;
        SinkMatrix[LayerIndex, MomentIndex] :=
          min(SinkMatrix[LayerIndex, MomentIndex], MaximumMomentSinkRate);
        Sink_arr[LayerIndex].v := Sink_arr[LayerIndex].v + SinkMatrix
          [LayerIndex, MomentIndex];
      end;
    end;

  Sum_Sink := 0.0;
  for LayerIndex := 1 to act_n_comp do
    Sum_Sink := Sum_Sink + Sink_arr[LayerIndex].v;
end;

procedure TSoilWaterModelR.UpdateSoilWaterAmountMatrix
  (const SurfaceWaterAddition: real);
var
  LayerIndex, MomentIndex: integer;
  MeanNetLayerFlow: real;
begin
  for LayerIndex := 1 to Max_Root_Index do
  begin
    if LayerIndex <= n_comp then
    begin
      // WflowInt_arr contains the rates of the accepted adaptive time step.
      // Its first element includes NetRain and Act_Evap in cm.d-1.
      MeanNetLayerFlow := (WflowInt_arr[LayerIndex].v - WflowInt_arr
        [LayerIndex + 1].v) / RootLengthDensityMomentCount;
      for MomentIndex := 1 to RootLengthDensityMomentCount do
        SoilWaterAmountMatrix[LayerIndex, MomentIndex] := SoilWaterAmountMatrix
          [LayerIndex, MomentIndex] + (MeanNetLayerFlow - SinkMatrix[LayerIndex,
          MomentIndex]) * dt.v;
    end
    else
      for MomentIndex := 1 to RootLengthDensityMomentCount do
        SoilWaterAmountMatrix[LayerIndex, MomentIndex] := 0.0;
  end;

  if SurfaceWaterAddition <> 0.0 then
    for MomentIndex := 1 to RootLengthDensityMomentCount do
      SoilWaterAmountMatrix[1, MomentIndex] := SoilWaterAmountMatrix
        [1, MomentIndex] + SurfaceWaterAddition / RootLengthDensityMomentCount;
  CalculateSoilWaterContentStandardDeviations;
end;

procedure TSoilWaterModelR.SetRootLengthDensityMomentMatrices(AWldMoments,
  AEffWldMoments: PRootLengthDensityMomentMatrix);
begin
  fWldMoments := AWldMoments;
  fEffWldMoments := AEffWldMoments;
  fMomentsFromPlant := false;
end;

procedure TSoilWaterModelR.FreeMFPTables;
var
  LayerIndex: integer;
begin
  for LayerIndex := Low(MFP_arr) to High(MFP_arr) do
    FreeAndNil(MFP_arr[LayerIndex]);
end;

procedure TSoilWaterModelR.BeforeDestruction;
begin
  FreeMFPTables;
  inherited;
end;

procedure TSoilWaterModelR.CreateAll;

var
  i: integer;

begin
  inherited CreateAll;
  SetEntityDeclarationClass(TSoilWaterModelR);
{$IFNDEF NONVISUAL}
  if DebugForm <> NIL then
    DebugForm.MyCreate;
{$ENDIF}
  ParCreate('psi_2', '[cm]', 200, psi_2,
    'soil water tension from which root water uptake reduces if either the FEDDES, psi_crit or psicrit_corr option is chosen');
  ParCreate('psi_3', '[cm]', 15000, psi_3,
    'lower limit of soil water extraction');
  ParCreate('feddes_a', '[cm]', FormerFeddesADefault, feddes_a,
    'former name of psi2diff, no effect');
  ParCreate('psi2diff', '[cm]', 400, psi2diff,
    'decrease of psi_2 at high pot. Transp.');

  ParCreate('feddes_b', '[mm/d]', FormerFeddesBDefault, feddes_b,
    'former name of Trefhigh, no effect');

  ParCreate('Trefhigh', '[mm/d]', 6, Trefhigh,
    'upper transpiration threshold for psi_2 calculation');

  ParCreate('feddes_c', '[mm/d]', FormerFeddesCDefault, feddes_c,
    'former name of Treflow, no effect');

  ParCreate('Treflow', '[mm/d]', 1, Treflow,
    'lower transpiration rate threshold for psi_2 calculation, for lower potential transpiration rates psi_2 is not further increased');

  ParCreate('nfk_threshold', '[-]', 0.01, nfk_threshold,
    'threshold (water buffer) for sink reduction');
  ParCreate('CompFactor', '[-]', 0.5, CompFactor,
    'root competition factor, 1 leads to proportional potential water uptake by relative root length, 0.5 accounts for root competition');
  ParCreate('nFKcrit', '[-]', 0.5, nFKcrit,
    'relative soil water content where root water uptake reduces if the nFKcrit option is chosen');
  ParCreate('IrriAmount', '[mm]', 10, IrriAmount,
    'Irrigation rate per day as long as the criterion of the automatic irrigation is met');
  ParCreate('Autoirri_nFKcrit', '[%]', 60, Autoirri_nFKcrit,
    'Plant available water (nFK) below which irrigation starts with the methods amProznFKWe and amProznFKActRootedComps');
  ParCreate('RootRad', '[cm]', 0.02, RootRad, 'root radius [cm]');
  ParCreate('FracActRoots', '[-]', 0.3, FracActRoots,
    'fraction of total root length density actively taking up water with the MFP sink method');

  ExternVcreate('PotTrans', '[mm.d-1]', stateField, PotTrans,
    'potential transpiration rate');
  ExternVcreate('Interception', '[mm.d-1]', stateField, Interzeption,
    'interception rate');
  ExternVcreate('EmergenceDay', '[-]', stateField, EmergenceDay,
    'day of emergence taken from plant growth module');

  VarCreate('ActTrans', '[mm.d-1]', 0.0, false, ActTrans,
    'Actual transpiration rate');
  VarCreate('TransRatio', '[-]', 0.0, false, TransRatio,
    'relation between actual and potential transpiration');
  VarCreate('TransIntRatio', '[-]', 0.0, false, TransIntRatio,
    'relation between sum of actual transpiration plus interception and potential transpiration');
  VarCreate('Eact_ETP', '[-]', 0.0, false, Eact_ETP,
    'relation between actual evaporation and potential evapotranspiration');
  VarCreate('psiRoot', '[pF]', 0.0, false, psiRoot,
    'root length weighted soil water tension (log scale)');
  VarCreate('Psi2', '[cm]', 0.0, false, Psi2, '');
  VarCreate('act_rooted_comps', '[n]', 0, true, act_rooted_comps,
    'number of actual rooted soil compartments');
  VarCreate('ProznFK_act_rooted_comps', '[%]', 0.0, false,
    ProznFK_act_rooted_comps, '');

  StateCreate('CumAutoIrrigation', '[mm]', 0, true, CumAutoIrrigation);
  /// <summary>Root uptake and the base water balance share the inherited CumTrans state.</summary>
  StateCreate('CumET', '[mm]', 0, true, CumET,
    'cumulative actual evapotranspiration');
  StateCreate('CumETpot', '[mm]', 0, true, CumETpot,
    'cumulative potential evapotranspiration');
  StateCreate('CumTranspot', '[mm]', 0, true, CumTranspot,
    'cumulative potential transpiration');

  for i := 1 to Max_Root_Index do
  begin
    VarCreate('ProzNFK_arr' + ndx_str(i), '[%]', 0.0, false, ProzNFK_arr[i],
      'percentage of available water (nFK) in the soil compartment');
    VarCreate('theta_stdev_' + ndx_str(i), '[cm3.cm-3]', 0.0, false,
      ThetaStdDev_arr[i],
      'actual standard deviation of volumetric soil water content in this soil layer');
  end;

  for i := 1 to n_comp do
  begin
    VarCreate('WcontDiff_arr' + ndx_str(i), '[cm3.cm-3]', 0.0, false,
      WcontDiff_arr[i], 'Difference in water content soil root surface');
    VarCreate('PsiRootDiff_arr' + ndx_str(i), '[cm]', 0.0, false,
      PsiRootDiff_arr[i],
      'Difference in matrix potential at soil root surface');
  end;

  if FWithRoots = true then
  begin
    for i := 1 to n_comp do
    begin
      ExternVcreate('effWLD_' + ndx_str(i), '[cm/cm3]', stateField,
        ExWld_arr[i]);
      VarCreate('WAuf' + ndx_str(i), '[cm.d-1]', 0.0, false, Sink_arr[i],
        'water uptake rate in the soil compartment');
    end;
  end;
  CreateOptionsRootedSoil;

end;

procedure TSoilWaterModelR.setWithRoots(settrue: boolean);
var
  i: integer;
begin
  if settrue then
    for i := 1 to n_comp do
    begin
      if ExWld_arr[i] = nil then
        ExternVcreate('effWLD_' + ndx_str(i), '[cm/cm3]', stateField,
          ExWld_arr[i]);
      if Sink_arr[i] = nil then
        VarCreate('WAuf' + ndx_str(i), '[cm.d-1]', 0.0, false, Sink_arr[i],
          'water uptake rate in the soil compartment');
    end;
  FWithRoots := settrue;
end;

procedure TSoilWaterModelR.Init(var GlobMod: TMod);

var
  i, j: integer;
  f: TextFile;
  fn: string;
begin
  if n_comp > Max_Root_Index then
    raise ERangeError.CreateFmt
      ('%s supports at most %d soil compartments, but n_comp is %d.',
      [ClassName, Max_Root_Index, n_comp]);

  inherited Init(GlobMod);
  if (FracActRoots.v < 0.0) or (FracActRoots.v > 1.0) then
    raise ERangeError.CreateFmt
      ('%s.FracActRoots must be between 0 and 1, but is %s.',
      [ClassName, FloatToStr(FracActRoots.v)]);

  if uppercase(f_SqrWl_Option.Option) = uppercase('NoReductionFactor') then
    f_Sqrwl_funct := NoReductionFactor;
  if uppercase(f_SqrWl_Option.Option) = uppercase('ReductionFactor') then
    f_Sqrwl_funct := ReductionFactor;

  if SameText(SinkTermMethodOptStr.Option, 'Feddes') then
    OptSinkTermMethod := Feddes;
  if SameText(SinkTermMethodOptStr.Option, 'Psicrit') then
    OptSinkTermMethod := Psicrit;
  if SameText(SinkTermMethodOptStr.Option, 'Psicrit_corr') then
    OptSinkTermMethod := Psicrit_corr;
  if SameText(SinkTermMethodOptStr.Option, 'nFKcrit') then
    OptSinkTermMethod := nFK_crit;
  if SameText(SinkTermMethodOptStr.Option, 'MFP') then
    OptSinkTermMethod := MFP;

  FWithClasses := SameText(WithClassesOptStr.Option, 'true');
  if SameText(MFPUptakeDistributionOptStr.Option, 'MaximumFlow') then
    FMFPUptakeDistribution := MaximumFlow
  else
    FMFPUptakeDistribution := Empirical;

  if (OptSinkTermMethod = MFP) and FWithClasses then
    InitializeSoilWaterMatrices;
  if uppercase(AutoIrriMethodOptStr.Option) = uppercase('amTransRatio') then
    AutoirriMethod := amTransRatio;
  if uppercase(AutoIrriMethodOptStr.Option) = uppercase('amProznFKWe') then
    AutoirriMethod := amProznFKWe;
  if uppercase(AutoIrriMethodOptStr.Option)
    = uppercase('amProznFKActRootedComps') then
    AutoirriMethod := amProznFKActRootedComps;

  if lowercase(WriteMFPTable.Option) = 'false' then
    fWriteMFPTable := false
  else
    fWriteMFPTable := true;

  if uppercase(AutoIrriOptStr.Option) = uppercase('yes') then
  begin
    fAutoirri := true;
    EmergenceDay.Search := true;
  end
  else
  begin
    fAutoirri := false;
    EmergenceDay.Search := false;
  end;

  ActTrans.v := 0.0;
  CumTrans.v := 0.0;
  CumTrans.c := 0.0;
  CumETpot.v := 0.0;
  CumET.v := 0.0;
  CumTranspot.v := 0.0;
  TransRatio.v := 1.0;
  TransIntRatio.v := 1.0;
  if self.psi_2.v > self.psi_3.v then
    psi_3.v := psi_2.v * 1.1;

  for i := 1 to n_comp do
    Sink_arr[i].v := 0.0;
  fSinkRedFInitialized := false;
{$IFNDEF NONVISUAL}
  if DebugForm <> NIL then
    DebugForm.Init;
{$ENDIF}
  FreeMFPTables;
  if OptSinkTermMethod = MFP then
    for i := 1 to n_comp do
      MFP_arr[i] := TMFP_table.create(WPar[i]);

  if fWriteMFPTable then
  begin
    if OptSinkTermMethod <> MFP then
      raise EInvalidOp.create
        ('WriteMFPTable requires SinkTermMethod MFP.');

    fn := ExtractFilePath(GlobMod.Get_ControlFileFn) +
      ExtractFileName(GlobMod.ActIniFile.FileName);
    fn := ChangeFileExt(fn, '') + '-MFP_table.csv';
    AssignFile(f, fn);
    Rewrite(f);
    try
      write(f, 'Layer;');
      for j := 0 to 100 do
        write(f, FloatToStr(-1 + j * 5.2 / 100) + ';');
      writeln(f);
      for i := 1 to n_comp do
        writeln(f, IntToStr(i) + '; ' + MFP_arr[i].getline);
    finally
      CloseFile(f);
    end;
  end;

  if lowercase(psi_logscale.Option) = 'false' then
    fpsi_logscale := false
  else
    fpsi_logscale := true;

  CheckFormerFeddesParameters;
  /// <remarks>The former parameter names only show the values of their successors.</remarks>
  feddes_a.v := psi2diff.v;
  feddes_b.v := Trefhigh.v;
  feddes_c.v := Treflow.v;
end;

/// <summary>Calculates sink reduction factors for the Feddes, Psicrit,
/// nFKcrit, Psicrit_corr, and MFP sink methods.</summary>
procedure TSoilWaterModelR.Calcsink_red_f;

var
  red_f, psi2_, psi2_low, rPAW: real;

  Psi_Root: TSoilArray;
  i: integer;

  /// <summary>Calculates the critical soil water tension according to Feddes [cm].</summary>
  /// <param name="PotTrans">Potential transpiration rate [mm/d].</param>
  /// <param name="Psi2">Mean soil water tension at which root water uptake starts to decrease [cm].</param>
  /// <param name="psi2diff">Difference in psi2 between low and high transpiration rates [cm].</param>
  /// <param name="Trefhigh">Potential transpiration rate at which psi2 reaches its minimum [mm/d].</param>
  /// <param name="Treflow">Potential transpiration rate at which psi2 reaches its maximum [mm/d].</param>
  function feddes_psi2(PotTrans, Psi2, psi2diff, Trefhigh, Treflow: real): real;

  var
    psi2_, psi3, psiFK, psi2_hightrans, psi2_lowtrans: real;

  begin
    psi3 := power(10, 4.2);
    psiFK := power(10, 1.8);

    // calculation of an minimum lowered psi2 value under high transpiration conditions
    psi2_hightrans := max(Psi2 - psi2diff / 2, psiFK);
    // calculation of maximum
    psi2_lowtrans := min(Psi2 + psi2diff / 2, psi3);

    // high transpiration > low value of psi2, low transpiration > high value of psi2
    if (PotTrans >= Trefhigh) then
      feddes_psi2 := psi2_hightrans;

    if (PotTrans < Treflow) then
      feddes_psi2 := psi2_lowtrans;
    // linear interpolation of psi2 between low and high transpiration conditions

    if (PotTrans >= Treflow) and (PotTrans < Trefhigh) then
      feddes_psi2 := psi2_lowtrans + (PotTrans - Treflow) / (Trefhigh - Treflow)
        * ((psi2_hightrans - psi2_lowtrans));
  end;

  /// <summary>Calculates the reduction factor from soil water tension thresholds.</summary>
  /// <param name="Psi_Root">Soil water tension in the soil or at the root surface [cm].</param>
  /// <param name="psi_2">Soil water tension at which uptake starts to decrease [cm].</param>
  /// <param name="psi_3">Soil water tension at which uptake stops [cm].</param>
  /// <param name="logscale">Interpolates between the thresholds on a logarithmic scale if true.</param>
  function f_psi_reduction(Psi_Root, psi_2, psi_3: real;
    logscale: boolean): real;

  begin

    if logscale then
    begin
      if Psi_Root < psi_2 then
        result := 1.0
      else if Psi_Root > psi_3 then
        result := 0.0
      else
        result := (log10(Psi_Root) - log10(psi_3)) /
          (log10(psi_2) - log10(psi_3));
    end
    else
    begin
      if Psi_Root < psi_2 then
        result := 1.0
      else if Psi_Root > psi_3 then
        result := 0.0
      else
        result := (Psi_Root - psi_3) / (psi_2 - psi_3);
    end;

  end;

begin
  if (fPsi2Opt = fromPlantmodel) and IsPlantModelSet then
    Psi2.v := Plantmodel.Psi2 // Psi2 from plant model
  else
    Psi2.v := psi_2.v; // Psi2 from parameter

  if OptSinkTermMethod = Feddes then
  begin

    // calculate psi2_ as a function of potential transpiration rate
    psi2_ := feddes_psi2(PotTrans.v, Psi2.v, psi2diff.v, Trefhigh.v, Treflow.v);

    for i := 1 to n_comp do
    begin
      If psi_arr[i].v < psi2_ then
        red_f := 1.0
      else
        red_f := f_psi_reduction(psi_arr[i].v, psi2_, psi_3.v, fpsi_logscale);
      // oxygen limitation according to Feddes
      // If psi_arr[i].v < 1 then  red_f :=max(0.1,psi_arr[i].v);
      // rPAW:= ((theta_arr[i].v-pwp_arr[i]))/nFK_arr[i];
      SinkRedF[i] := red_f;
    end;
  end; // Feddes end

  if OptSinkTermMethod = Psicrit then
  begin
    for i := 1 to n_comp do
    begin
      rPAW := ((theta_arr[i].v - PWP_Arr[i])) / nFK_arr[i];
      If psi_arr[i].v < Psi2.v then
        red_f := 1.0
      else
        red_f := f_psi_reduction(psi_arr[i].v, Psi2.v, psi_3.v, fpsi_logscale);
      If ((red_f < 0.0) or (rPAW < nfk_threshold.v)) then
        red_f := 0.0;
      SinkRedF[i] := red_f;
    end; // Psicrit end
  end;
  if OptSinkTermMethod = nFK_crit then
  begin
    for i := 1 to n_comp do
    begin
      rPAW := ((theta_arr[i].v - PWP_Arr[i])) / nFK_arr[i];
      If rPAW > nFKcrit.v then
        red_f := 1.0
      else
        red_f := rPAW / nFKcrit.v;
      If ((red_f < 0.0) or (rPAW < nfk_threshold.v)) then
        red_f := 0.0;
      SinkRedF[i] := red_f;
    end;
  end; // nFKcrit end
  if (OptSinkTermMethod = Psicrit_corr) or (OptSinkTermMethod = MFP) then
  begin
    for i := 1 to n_comp do
    begin
      if (ExWld_arr[i].v > 0.0) and
        ((OptSinkTermMethod <> MFP) or (FracActRoots.v > 0.0)) then
      begin
        CalcPsiRoot(i, Psi_Root);

        // now using this soil water tension at the root surface for calculating the sink reduction factor
        if (fPsi2Opt = fromPlantmodel) and IsPlantModelSet then
          Psi2.v := Plantmodel.Psi2 // Psi2 from plant model
        else
          Psi2.v := psi_2.v; // Psi2 from parameter
          // limits between 1 and 0
        red_f := min(1, max(0,f_psi_reduction(Psi_Root[i], Psi2.v, psi_3.v, fpsi_logscale)));
        SinkRedF[i] := red_f;
      end
      else
      begin
        SinkRedF[i] := 0.0;
        WcontDiff_arr[i].v := 0.0;
        PsiRootDiff_arr[i].v := 0.0;
      end;
    end;
  end; // Psicrit_corr end
end;

procedure TSoilWaterModelR.CalcSinks;
begin
  inherited CalcSinks;
  if not FWithRoots then
    exit;

  CalcMeanRootZonePsi;
  /// <remarks>The potential sinks use the reduction factors of the previous internal step, which do not exist in the first one.</remarks>
  if not fSinkRedFInitialized then
  begin
    Calcsink_red_f;
    fSinkRedFInitialized := true;
  end;

  if OptSinkTermMethod = MFP then
  begin
    if FWithClasses then
      CalculateSinkMatrix
    else
    begin
      CalculateMFPLayerSinks;
      Calcsink_red_f;
    end;
    exit;
  end;

  CalcPotentialSinks;
  Calcsink_red_f;
end;

procedure TSoilWaterModelR.CalcRatesAndIntegrate;

var
  IntegratedTopWaterAmount: real;

begin
  inherited CalcRatesAndIntegrate;
  IntegratedTopWaterAmount := WAmount[1].v;

  CalcnFK;
  AddIrrigation;

  // calculate the daily values of Transpiration and cumulative transpiration change
  if (OptSinkTermMethod = MFP) and FWithClasses then
    UpdateSoilWaterAmountMatrix(WAmount[1].v - IntegratedTopWaterAmount);
  ActTrans.v := ActTrans.v + Sum_Sink * 10.0 * dt.v; // [mm]
  CumTrans.c := ActTrans.v; // cumTrans.c+sum_sink*10.0*dt.v;
end;

procedure TSoilWaterModelR.CalcRates;
begin
  if FWithRoots = true then
  begin
    ActTrans.v := 0.0;
    CumTrans.c := 0.0;
    CumAutoIrrigation.c := 0.0;
  end;
  // for debugging
  // Pottrans.v := 0.0;
  inherited CalcRates;
  if FWithRoots = true then
    ActTrans.v := ActTrans.v / GlobTime.c;
  If GlobTime.v > GlobMod.Starttime then
  begin // add values to water balance
    CumWaterBalance.c := CumWaterBalance.c + CumTrans.c - CumAutoIrrigation.c;
  end;
  /// <remarks>Without uptake from a rooted soil the ratios are 0 or the share of interception, not 1.</remarks>
  If FWithRoots and (act_rooted_comps.v > 0.0) and (PotTrans.v > 0) then
  begin
    TransRatio.v := max(0, min(1, ActTrans.v / PotTrans.v));
    TransIntRatio.v :=
      max(0, min(1, (ActTrans.v + Interzeption.v) /
      (PotTrans.v + Interzeption.v))); // ar
  end
  else
  begin
    TransRatio.v := 1.0;
    TransIntRatio.v := 1.0;
  end;
  if ((PotTrans.v + Interzeption.v + pot_Evap.v) > 0.0) then
    Eact_ETP.v := Act_Evap.v / (PotTrans.v + Interzeption.v + pot_Evap.v)
  else
    Eact_ETP.v := 1;
  CumET.c := CumTrans.c + Act_Evap.v;
  CumETpot.c := PotTrans.v + pot_Evap.v;
  CumTranspot.c := PotTrans.v;
{$IFNDEF NONVISUAL}
  if DebugModus and (DebugForm <> NIL) then
    DebugForm.update;
{$ENDIF}
end;

procedure TSoilWaterModelR.CalcMeanRootZonePsi;
var
  LayerIndex: integer;
  RootLength, TotalRootLength, WeightedpF: real;
begin
  TotalRootLength := 0.0;
  WeightedpF := 0.0;
  for LayerIndex := 1 to act_n_comp do
  begin
    RootLength := max(0.0, ExWld_arr[LayerIndex].v) * Thick[LayerIndex];
    TotalRootLength := TotalRootLength + RootLength;
    WeightedpF := WeightedpF + RootLength *
      log10(max(1.0, psi_arr[LayerIndex].v));
  end;
  if TotalRootLength > 0.0 then
    psiRoot.v := WeightedpF / TotalRootLength
  else
    psiRoot.v := 0.0;
end;

procedure TSoilWaterModelR.CalcPsiRoot(i: Integer; var Psi_Root: TSoilArray);
var
  SoilWaterDiffusivity: real;
  RootLengthDensityForUptake: real;
  rl: TSoilArray;
  potMaxInflow: TSoilArray;
  HalfDistance: TSoilArray;
  theta_root: TSoilArray;
begin
  RootLengthDensityForUptake := ExWld_arr[i].v;
  if OptSinkTermMethod = MFP then
    RootLengthDensityForUptake := RootLengthDensityForUptake * FracActRoots.v;
  // root length in that layer in cm/ha from RLD [cm.cm-3] to rl in cm.ha-1
  rl[i] := RootLengthDensityForUptake * Thick[i] * 1E8;
  // only the diffusion method calculates Dw_arr, therefore the diffusivity [cm2/s] is derived from the actual water content
  SoilWaterDiffusivity := max(0.0, WPar[i].Dw_f(theta_arr[i].v)) / 86400;
  // water inflow per unit root length at noon [cm3/cm/s], based on the current, already reduced sink term and root length
  potMaxInflow[i] := Water_flow_func(self.Sink_arr[i].v * 10, rl[i], 12, true);
  // average half distance between roots [cm]
  HalfDistance[i] := abstand_func(RootLengthDensityForUptake);
  // soil water content at root surface based on this water inflow and soil water diffusivity [cm3/cm3] with steady state flow assumption
  theta_root[i] := baf(theta_arr[i].v, potMaxInflow[i], SoilWaterDiffusivity, HalfDistance[i], RootRad.v);
  // soil water tension at root surface based on soil water content at root surface and soil water retention curve
  Psi_Root[i] := min(power(10, 4.2), WPar[i].psi_b_f(theta_root[i]));
  // calculation of a soil water content difference between the root surface and the bulk soil
  WcontDiff_arr[i].v := theta_arr[i].v - theta_root[i];
  // calculation of a soil water tension difference between the root surface and the bulk soil
  PsiRootDiff_arr[i].v := Psi_Root[i] - psi_arr[i].v;
end;

procedure TSoilWaterModelR.CalcnFK;
var
  i: Byte;
  Sum_ProzNFK: real;
  HasValidRootLayer: Boolean;
begin
  Sum_ProzNFK := 0.0;
  HasValidRootLayer := false;
  for i := 1 to Max_Root_Index do
    if (ExWld_arr[i] <> nil) and (ExWld_arr[i].v > 0.0) then
    begin
      HasValidRootLayer := true;
      break;
    end;

  if (ProznFK_act_rooted_comps = nil) then
    Exit;

  if (not FWithRoots) or (act_rooted_comps = nil) or (not HasValidRootLayer) then
  begin
    ProznFK_act_rooted_comps.v := 100;
    Exit;
  end;

  // Sind Wurzeln da ?
  for i := 1 to Max_Root_Index do
  begin
    if (ExWld_arr[i] <> nil) and (ProzNFK_arr[i] <> nil) and
      (ExWld_arr[i].v > 0.0) and (nFK_arr[i] > 0.0) then
      ProzNFK_arr[i].v := ((theta_arr[i].v - PWP_Arr[i]) / nFK_arr[i]) * 100;
  end;
  for i := 1 to Max_Root_Index do
  begin
    if (ExWld_arr[i] <> nil) and (ProzNFK_arr[i] <> nil) and
      (ExWld_arr[i].v > 0.0) and (nFK_arr[i] > 0.0) then
      Sum_ProzNFK := Sum_ProzNFK + ProzNFK_arr[i].v;
  end;
  if act_rooted_comps.v <= 0.0 then
    ProznFK_act_rooted_comps.v := 100
  else
    ProznFK_act_rooted_comps.v := Sum_ProzNFK / act_rooted_comps.v;
end;

procedure TSoilWaterModelR.IrrigateFirstLayer;
var
  Excess: real;
begin
  WAmount[1].v := WAmount[1].v + IrriAmount.v / 10 * dt.v;
  CumAutoIrrigation.c := CumAutoIrrigation.c + IrriAmount.v * dt.v;

  Excess := WAmount[1].v - WPar[1].b_sat * Thick[1]; // [cm]
  if (Excess > 0.0) and (Opt_CompMethod <> Capacity) then
  begin
    WAmount[1].v := WAmount[1].v - Excess;
    PondedWater.v := PondedWater.v + Excess * 10.0; // [mm]
    if PondedWater.v > PondMax.v then
    begin
      CumRunoff.c := CumRunoff.c + PondedWater.v - PondMax.v;
      PondedWater.v := PondMax.v;
    end;
  end;

  theta_arr[1].v := WAmount[1].v / Thick[1];
  theta_new[1] := theta_arr[1].v;
  psi_arr[1].v := WPar[1].psi_b_f(theta_arr[1].v);
  psi_new[1] := psi_arr[1].v;
end;

procedure TSoilWaterModelR.AddIrrigation;
begin
  if AutoIrriOptStr.Option = 'yes' then
  begin
    if AutoirriMethod = amTransRatio then
    begin
      if (self.TransRatio.v < 0.99) then
        IrrigateFirstLayer;
    end;
    if AutoirriMethod = amProznFKWe then
    begin
      if (self.ProznFK0_Weff.v < Autoirri_nFKcrit.v) then
        IrrigateFirstLayer;
    end;
    if AutoirriMethod = amProznFKActRootedComps then
    begin
      if (self.ProznFK_act_rooted_comps.v < Autoirri_nFKcrit.v) and (EmergenceDay.v > 0) then
        IrrigateFirstLayer;
    end;
  end;
end;

procedure TSoilWaterModelR.CalcPotentialSinks;
var
  Sqr_Wl_arr: TSoilArray;
  Sum_Sqr_wl: real;
  i: Integer;
begin
  Sum_Sqr_wl := 0.0;

  act_rooted_comps.v := 0.0;
  for i := 1 to act_n_comp do
    if ExWld_arr[i].v > 0.0 then
      act_rooted_comps.v := i;

  if ShowWarnings and (act_rooted_comps.v > self.bil_nr.v) then
{$IFNDEF NONVISUAL}
    showmessage
      ('Number of rooted compartments larger than balance index, computed balance probably not correct');
{$ELSE}
    writeln('Number of rooted compartments larger than balance index, computed balance probably not correct');
{$ENDIF}

  for i := 1 to act_n_comp do
  begin
    Sqr_Wl_arr[i] := CalculateEmpiricalSinkWeight(ExWld_arr[i].v, Thick[i], i);
    Sum_Sqr_wl := Sum_Sqr_wl + Sqr_Wl_arr[i];
  end;

  Sum_Sink := 0.0;
  for i := 1 to act_n_comp do
  begin
    if (Sum_Sqr_wl > 0.0) and (Sqr_Wl_arr[i] > 1E-6) then
      // Convert potential transpiration from mm.d-1 to cm.d-1.
      Sink_arr[i].v := 0.1 * PotTrans.v * Sqr_Wl_arr[i] / Sum_Sqr_wl
    else
      Sink_arr[i].v := 0.0;

    Sink_arr[i].v := max(0.0, Sink_arr[i].v * SinkRedF[i]);
    Sum_Sink := Sum_Sink + Sink_arr[i].v;
  end;

  /// <remarks>No uptake from layers below the groundwater table, also if the table has risen.</remarks>
  for i := act_n_comp + 1 to n_comp do
    Sink_arr[i].v := 0.0;
end;

procedure TSoilWaterModelR.CalcGlobalWaterBalance;
begin
  inherited CalcGlobalWaterBalance;
  global_WaterBalance := global_WaterBalance + CumAutoIrrigation.v;
  CumGlobalWaterBalance.v := global_WaterBalance;
end;

procedure TSoilWaterModelR.CheckFormerFeddesParameters;
var
  Names: string;

  procedure Check(Former, Current: Tpar; const DefaultValue: real);
  begin
    if (abs(Former.v - DefaultValue) > 1E-9) and
      (abs(Former.v - Current.v) > 1E-9) then
    begin
      if Names <> '' then
        Names := Names + ', ';
      Names := Names + Former.name + ' (now ' + Current.name + ')';
    end;
  end;

begin
  if fFormerFeddesWarned or (not ShowWarnings) or
    (OptSinkTermMethod <> Feddes) then
    exit;
  Names := '';
  Check(feddes_a, psi2diff, FormerFeddesADefault);
  Check(feddes_b, Trefhigh, FormerFeddesBDefault);
  Check(feddes_c, Treflow, FormerFeddesCDefault);
  if Names = '' then
    exit;
  fFormerFeddesWarned := true;
{$IFNDEF NONVISUAL}
  showmessage('Values of former parameters have no effect: ' + Names);
{$ELSE}
  writeln('Values of former parameters have no effect: ' + Names);
{$ENDIF}
end;

procedure TSoilWaterModelR.CreateOptionsRootedSoil;
begin
  // fAutoIrrigate := no;
  // option for
  OptCreate('SqrWl_Sink_ReductionFactor', 'NoReductionFactor', f_SqrWl_Option,
    'Option for sink reduction (Sqr_wl_arr calculation), non linear/linear distribution of sink according to relative root length');
  f_SqrWl_Option.OptionList.Add('ReductionFactor');
  f_SqrWl_Option.OptionList.Add('NoReductionFactor');

  OptCreate('AutoIrri', 'no', AutoIrriOptStr,
    'Option for using an automatic irrigation algorithm');
  AutoIrriOptStr.OptionList.Clear;
  AutoIrriOptStr.OptionList.Add('no');
  AutoIrriOptStr.OptionList.Add('yes');

  OptCreate('AutoIrriMethod', 'amProznFKWe', AutoIrriMethodOptStr,
    'Choice for method of automatic irrigation control');
  AutoIrriMethodOptStr.OptionList.Clear;
  AutoIrriMethodOptStr.OptionList.Add('amProznFKWe');
  AutoIrriMethodOptStr.OptionList.Add('amTransRatio');
  AutoIrriMethodOptStr.OptionList.Add('amProznFKActRootedComps');

  OptCreate('SinkTermMethod', 'Feddes', SinkTermMethodOptStr);
  SinkTermMethodOptStr.OptionList.Clear;
  SinkTermMethodOptStr.OptionList.Add('Psicrit');
  SinkTermMethodOptStr.OptionList.Add('Psicrit_corr');
  SinkTermMethodOptStr.OptionList.Add('nFkcrit');
  SinkTermMethodOptStr.OptionList.Add('Feddes');
  SinkTermMethodOptStr.OptionList.Add('MFP');

  OptCreate('WithClasses', 'false', WithClassesOptStr,
    'Resolve MFP uptake into root length density classes within each soil layer');
  WithClassesOptStr.OptionList.Clear;
  WithClassesOptStr.OptionList.Add('false');
  WithClassesOptStr.OptionList.Add('true');

  OptCreate('MFPuptakedistribution', 'empirical',
    MFPUptakeDistributionOptStr,
    'Distribute potential MFP uptake empirically or by relative maximum flow');
  MFPUptakeDistributionOptStr.OptionList.Clear;
  MFPUptakeDistributionOptStr.OptionList.Add('empirical');
  MFPUptakeDistributionOptStr.OptionList.Add('MaximumFlow');
  OptCreate('WriteMFPTable', 'false', WriteMFPTable,
    'Option for MFP tables for each layer as txt-file');
  WriteMFPTable.OptionList.Add('true');
  WriteMFPTable.OptionList.Add('false');

  OptCreate('psi_logscale', 'true', psi_logscale,
    'Option for log scale or linear scale for sink reduction factor calculation');
  psi_logscale.OptionList.Add('true');
  psi_logscale.OptionList.Add('false');
end;

procedure TSoilWaterModelR.SetPlantModel(NewPlantModel: TAbstractplant);
var
  i: integer;
  PlantChanged: boolean;
  NewWldMoments, NewEffWldMoments: PRootLengthDensityMomentMatrix;
begin
  PlantChanged := PlantModel <> NewPlantModel;
  inherited;
  NewWldMoments := nil;
  NewEffWldMoments := nil;
  if NewPlantModel <> nil then
  begin
    NewWldMoments := NewPlantModel.WldMomentsAddress;
    NewEffWldMoments := NewPlantModel.EffWldMomentsAddress;
  end;
  if (NewWldMoments <> nil) or (NewEffWldMoments <> nil) then
  begin
    SetRootLengthDensityMomentMatrices(NewWldMoments, NewEffWldMoments);
    fMomentsFromPlant := true;
  end
  else if PlantChanged or fMomentsFromPlant then
    SetRootLengthDensityMomentMatrices(nil, nil);

  /// <summary>Refresh both links on crop changes; preserve explicit root-module matrices when reinitializing the same mean-only plant.</summary>
  for i := 1 to n_comp do
    if ExWld_arr[i] <> nil then
    begin
      if (NewPlantModel <> nil) and NewPlantModel.withRoots then
      begin
        ExWld_arr[i].Search := false;
        ExWld_arr[i].f_v := @NewPlantModel.p_WLD[i].fv;
        ExWld_arr[i].source := '[' + NewPlantModel.name + ']';
      end
      else
      begin
        ExWld_arr[i].Search := true;
        ExWld_arr[i].f_v := nil;
        ExWld_arr[i].source := '';
      end;
    end;
end;

procedure Register;
begin
{$IFNDEF NONVISUAL}
  RegisterComponents('Simulation', [TSoilWaterModelR]);
{$ENDIF}
end;

end.
