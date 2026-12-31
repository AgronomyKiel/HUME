/// <summary>
/// Module for leaf area development and senescence in wheat crops.
/// Authors:Arne Ratjen, Henning Kage &amp; Agronomy Group, University of Kiel
/// First edited: x.x.2003
/// Last edited: 02.08.25
/// <References>
/// <item>Ratjen, A.M. (2012). Refined N-Fertilization of Winter Wheat: A model supported approach combining statistical and mechanistic components.
/// PhD. thesis, Univ. Kiel.  https://www.pflanzenbau.uni-kiel.de/de/publikationen/dissertationen/dissertationen-als-pdf/dissertation-ratjen-2013.pdf</item>
/// <item>Ratjen, A.M., Kage, H., 2013. Is mutual shading a decisive factor for differences in overall canopy specific leaf area of winter wheat crops?
/// Field Crop. Res. 149, 338–346. https://doi.org/10.1016/j.fcr.2013.05.015.</item>
/// <item>Ratjen, A.M., Lemaire, G., Kage, H., Plénet, D., Justes, E., 2018. Key variables for simulating leaf area and N status: Biomass based relations versus phenology driven approaches.
/// Eur. J. Agron. 100, 110–117. https://doi.org/10.1016/j.eja.2018.04.008.</item>
/// <item> Ritchie et al. : https://nowlin.css.msu.edu/wheat_book/CHAPTER2.html</item>
/// </References>
/// </summary>

unit UHumeWheatLeafArea;

interface

uses
  UMod,
  UState,
  // vcl.Dialogs,
  SysUtils,
  UHumeWheatDryMatter;

const
  MaxLeafNumber = 25;

type
  /// <summary>
  /// Type for senescence type
  /// </summary>
  TSenescence = (cwt3, concentration);

  /// <summary>
  /// Type 4 leaf layers
  /// </summary>
  TnLeafLayer = 1 .. 4;

  /// <summary>
  /// Module for leaf area development and senescence
  /// </summary>
  THumeWheatLeafArea = class(TSubmodel)
  private
    /// <summary>
    /// unscaled value of parameter p5
    /// </summary>
    p5_: real;
    
    /// <summary>
    /// senescence type either cwt3 (Ceres Wheat 3) or concentration
    /// </summary>
    fSenescence: TSenescence;

    /// <summary>
    /// array for calculation of average transpiration interception ratio over 10 days
    /// </summary>
    avTransIntRatio_arr: array [1 .. 10] of real;
    
    /// <summary>
    /// private field for optional use of age dependent leaf senescence
    /// </summary>
    fUseAgeDependentLeafSenescence: boolean;

    /// <summary>
    /// private field for optional use of light dependent leaf senescence
    /// </summary>
    fUseLightDependentLeafSenescence: boolean;

    /// <summary>
    /// private field for optional use of drought dependent leaf senescence
    /// </summary>
    fUseDroughtDependentLeafSenescence: boolean;
    /// <summary>
    /// True when the legacy published enum property was explicitly assigned.
    /// </summary>
    fLegacyDroughtImpactWasSet: boolean;
    procedure SetDroughtImpact(const Value: TDroughtImpact);
    procedure SetLaiLayers;
    procedure CalcSingleLeafGrowth;
    procedure CalcLeafNumberOnMainStem;
    procedure SetSingleLeafGrowthRatesToZero;
    procedure InitializeLeafAreaOfFirstLeafAtEmergence;
    procedure SumUpSingleLeafAreas;
    function CalcCERESAgeDependentLeafSenescence: real;
    function CalcNDependentLeafSenescence: real;
    function CalcLightDependentLeafSenescence: real;
    function CalcDroughtDependentLeafSenescence: real;
    procedure Calc_rc(exLAI: real; var ro: Extended; Temp_: real;
      var rc: Extended);
    procedure Calc_pETP(ro: Extended; rc: Extended; var pETP_: Extended;
      Net_beam_: real; Sat_def_: real; ra_: real; delta_: real; gamma_: real);
    procedure CalcInterception(const int_stor_: Extended; const exLAI: real;
      const PTI: Extended; var interception_: Extended);
    procedure CalcEvenTransIntRatio;
    procedure CalcRadiationAverage;
    procedure CalcIStage5Tsum;
  protected
    // ----------------
    fDroughtImpact: TDroughtImpact;
    // ----------------
    function s_LAI(Temp_, Sat_def_, Net_beam_, delta_, gamma_, ra_, actTrans_,
      exLAI: real): real;
    function calcPotSLA(Wleaf, dWleaf, BBCH, SLA_old: real): real;
    function calcGAI(EC, LAI: real): real;
    procedure setleaf_arr(PLALR_: real);
    procedure CalcSenescence;
  public

    // --------------------------------------------------------------------
    /// <summary>
    /// senescence rates leaf area of individual leaves
    /// </summary>
    senratesLA: array [1 .. MaxLeafNumber] of real;

    /// <summary>
    /// senescence rates dry matter of individual leaves
    /// </summary>
    senratesDM: array [1 .. MaxLeafNumber] of real;

    /// <summary>
    /// maximum LAI simulated
    /// </summary>
    LAImax: TVar;
    
    /// <summary>
    /// GPLA is the plant green leaf area (PLA - SENLA) [cm2/plant]
    /// </summary>
    GPLA: TVar;
    
    /// <summary>
    /// Leaf number of the primary tiller [n]
    /// </summary>
    LN_: TVar;
    
    /// <summary>
    /// The rate of expansion of leaf area on one plant [cm2/day]
    /// </summary>
    PLAG: TVar;
    
    /// <summary>
    /// plant leaf area growth rate on the main stem (PLAGMS)
    /// </summary>
    PLAGMS: TVar;
    
    /// <summary>
    /// Plant leaf area loss rate [cm2/(plant*d)]
    /// </summary>
    PLALR: TVar;
    
    /// <summary>
    /// Leaf area growth rate of single leaves
    /// </summary>
    PLSCGR: array [1 .. MaxLeafNumber] of TVar;

    /// <summary>
    /// source limited leaf growth rate
    /// </summary>
    V1: TVar;

    /// <summary>
    /// sink limited leaf growth rate
    /// </summary>
    V2: TVar;

    /// <summary>
    /// green area index
    /// </summary>
    GAI: TVar;

    /// <summary>
    /// average specific leaf area of canopy [square cm/g]
    /// </summary>
    potSLA: TVar;

    /// <summary>
    /// average specific leaf area of canopy [square cm/g]
    /// </summary>
    avSLA: TVar;

    /// <summary>
    /// PAR below the canopy, from the ten day average of the incident PAR and the actual LAI [MJ/(m2*d)]
    /// </summary>
    avIcrop: TVar;

    /// <summary>
    /// age induced pot. leaf senescence rate
    /// </summary>
    PLALR_a: TVar;
    
    /// <summary>
    /// drought induced pot. leaf senescence rate
    /// </summary>
    PLALR_d: TVar;
    
    /// <summary>
    /// pot. leaf senescence rate induced by N limitation (during grain filling)
    /// </summary>
    PLALR_n: TVar;
    
    /// <summary>
    /// low radiation induced leaf senescence
    /// </summary>
    PLALR_l: TVar;

    /// <summary>
    /// phenology induced potential leaf senescence rate during grain filling
    /// </summary>
    PLALR_p: TVar;

    /// <summary>
    /// Leaf area index [m2/m2]
    /// </summary>
    LAI: TState;
    
    /// <summary>
    /// Plant leaf area  [cm2/plant]
    /// </summary>
    PLA: TState;
    
    /// <summary>
    /// Leaf area of single leaves
    /// </summary>
    PLSC: array [1 .. MaxLeafNumber] of TState;
    
    /// <summary>
    /// Cumulative senescent leaf area per plant [cm2/plant]
    /// </summary>
    SENLA: TState;
    
    /// <summary>
    /// cumulative phyllochrons since emergence [-]
    /// </summary>
    CUMPH: TState;
    /// <summary>
    /// cumulative degree days during istage 5
    /// </summary>
    SUMDTT5: TState;

    // Parameters
    /// <summary>
    /// maximum senescence rate  [cm2/(plant*d)]
    /// </summary>
    maxPLALR: TPar;
    /// <summary>
    /// intercept specific leaf area due to shading [cm2/g]
    /// </summary>
    aSLA: TPar;
    /// <summary>
    /// slope specific leaf area due to shading [cm2/(g*LAI)]
    /// </summary>
    bSLA: TPar;
    /// <summary>
    /// initial and maximum SLA [cm2/g]
    /// </summary>
    maxSLA: TPar;
    /// <summary>
    /// Parameter for leaf senescence between ISTAGE 2 and 4
    /// </summary>
    PSENLeaf1: TPar;
    /// <summary>
    /// Parameter for leaf senescence
    /// </summary>
    PSENLeaf2: TPar;
    fGAI: TPar;

    // External Variables
    
    /// <summary>
    /// Specific leaf N content [g/m2 leaf]
    /// </summary>
    SLN: TExternV;
    
    /// <summary>
    /// N content of leaves per m2
    /// </summary>
    NLeaf_m2: TExternV;
    
    /// <summary>
    /// growth rate of leaves (g/pl/d)
    /// </summary>
    GROLF: TExternV;
    
    /// <summary>
    /// integer growth stage according to ceres
    /// </summary>
    ISTAGE: TExternV;
    
    /// <summary>
    /// unscaled (0..9) Parameter or length of grain filling period
    /// </summary>
    P5: TExternV;
    
    /// <summary>
    /// number of plants (1/m2)
    /// </summary>
    plants: TExternV;
    
    /// <summary>
    /// mean day temperature
    /// </summary>
    TMPM: TExternV;

    /// <summary>
    /// minimum day temperature
    /// </summary>
    TMPMN: TExternV;

    /// <summary>
    /// maximum day temperature
    /// </summary>
    TMPMX: TExternV;

    /// <summary>
    /// ec stage of crop
    /// </summary>
    EC: TExternV;

    /// <summary>
    /// Senescence rate of leaf dry matter (total) (g/pl/d)
    /// </summary>
    SENL: TExternV;

    /// <summary>
    /// Phyllochronintervall [°d]
    /// </summary>
    Phint: TExternV;
  
    /// <summary>
    /// Tagestemperatur >=0 zur Basistemperatur
    /// </summary>
    TSumInc: TExternV;
  
    /// <summary>
    /// PAR [MJ/m²/d]
    /// </summary>
    PAR: TExternV;
    
    /// <summary>
    /// k for PAR
    /// </summary>
    kPAR: TExternV;
    
    /// <summary>
    /// daily PAR above the canopy of the last 10 days [MJ/m²/d]
    /// </summary>
    Icrop: Array [1 .. 10] of real;
    // Options


    /// <summary>
    /// option for drought impact on leaf senescence
    /// </summary>
    OptDroughtimpact: TOption;

    /// <summary>
    /// option for senescence type either cwt3 (Ceres Wheat 3) or concentration
    /// </summary>
    OptNSenescenceType: TOption;

    /// <summary>
    /// option for optional use of age dependent leaf senescence over winter
    /// </summary>
    UseAgeDependentLeafSenescence: TOption;

    /// <summary>
    /// option for optional use of light dependent leaf senescence
    /// </summary>
    UseLightDependentLeafSenescence: TOption;

    /// <summary>
    /// option for optional use of drought dependent leaf senescence
    /// </summary>
    UseDroughtDependentLeafSenescence: TOption;
    // --------------------------------------------------------------------
    /// <summary>
    /// critical radiation value for leaf area index
    /// </summary>
    Icrit: TPar;
    
    /// <summary>
    /// parameter for SLA calculation
    /// </summary>
    f1_SLA: TPar;
    
    /// <summary>
    /// parameter for SLA calculation
    /// </summary>
    f2_SLA: TPar;
    
    /// <summary>
    /// PAR transmission coefficient
    /// </summary>
    kTransPAR: TPar;
    
    /// <summary>
    /// Minium observed 95er
    /// </summary>
    critSLNtot: TPar;

    /// <summary>
    /// transpiration ratio critical
    /// </summary>
    TRcrit: TPar;
    relLayerM_Int: array [1 .. 3] of TPar;
    relLayerA_Int: array [1 .. 3] of TPar;
    relLayerM_S: array [1 .. 3] of TPar;
    relLayerA_S: array [1 .. 3] of TPar;
    
    /// <summary>
    /// sum of leaf area of all leaves
    /// </summary>
    sumLAL: TVar;

    /// <summary>
    /// sum of green leaf mass of all leaves
    /// </summary>
    sumMLAL: TVar;

    /// <summary>
    /// daily senescence rate of leaf area
    /// </summary>
    fdsen: TVar;

    /// <summary>
    /// sum of single leaf areas
    /// </summary>
    sumPLsc: TVar;
    
    /// <summary>
    /// green leaf mass of layer
    /// </summary>
    MLAL: array [1 .. 4] of TVar;
    
    /// <summary>
    /// Leaf area of a lamina i
    /// </summary>
    LAL: array [1 .. 4] of TVar;
    
    /// <summary>
    /// daily senescence rate of leaf area
    /// </summary>
    DSsen: TVar;
    
    /// <summary>
    /// leaf area index
    /// </summary>
    LLsen: TVar;
    
    /// <summary>
    /// nitrogen content of senescing leaves
    /// </summary>
    Nsen: TVar;

    /// <summary>
    /// smoothed transpiration interception ratio
    /// </summary>
    evenTransIntRatio: TVar;

    /// <summary>
    /// potential transpiration [mm/d]
    /// </summary>
    PotTrans: TExternV;

    /// <summary>
    /// Leaf dry matter per m2 [g/m2]
    /// </summary>
    LFWT_m2: TExternV;

    /// <summary>
    /// Leaf dry matter per plant [g/plant]
    /// </summary>
    LFWT_pl: TExternV;

    /// <summary>
    /// interception rate [mm/d]
    /// </summary>
    interception: TExternV;

    /// <summary>
    /// Actual transpiration [mm/d]
    /// </summary>
    ActTrans: TExternV;

    /// <summary>
    /// Global radiation [MJ/m2/d]
    /// </summary>
    GlobRad: TExternV;

    /// <summary>
    /// extinction coefficient of global radiation [-]
    /// </summary>
    exk_GlobRad: TExternV;

    /// <summary>
    /// ratio of actual to potential transpiration [-]
    /// </summary>
    TransRatio: TExternV;

    /// <summary>
    /// ratio of actual to potential transpiration interception [-]
    /// </summary>
    TransIntRatio: TExternV;

    /// <summary>
    /// net rainfall (rainfall - interception) [-]
    /// </summary>
    NetRain: TExternV;

    /// <summary>
    /// radiation intercepted by the canopy [W/m2]
    /// </summary>
    Rad_Int: TExternV;

    /// <summary>
    /// EC stage at which leaf growth stops
    /// </summary>
    EC_lgend: TExternV;
    // NStoragepool_pl: TExternV;
    NcLAL: array [1 .. 4] of TExternV;

    /// <summary>
    /// areodynamic resistance [-]
    /// </summary>
    ra: TExternV;

    /// <summary>
    /// Saturation deficit [-]
    /// </summary>
    Sat_def: TExternV;

    /// <summary>
    /// air pressure [-]
    /// </summary>
    P: TExternV;

    /// <summary>
    /// specific interception capacity [mm/m2]
    /// </summary>
    sic: TExternV;

    /// <summary>
    /// interception storage [-]
    /// </summary>
    int_stor: TExternV;

    /// <summary>
    /// precipitation [mm/d]
    /// </summary>
    rain: TExternV;

    /// <summary>
    /// canopy resistance under well watered conditions [-]
    /// </summary>
    rc0: TExternV;
   
   
    /// <summary>
    /// constant for calculating potential evapotranspiration
    /// </summary>
    gamma: real;
    
    /// <summary>
    /// slope of saturation vapor pressure curve
    /// </summary>
    delta: real;
    
    
    /// <summary>
    /// sustainable leaf area index
    ///  </summary>
    LAIs: real;
    /// <summary> 10 day average of PAR above the canopy [MJ/(m2*d)] </summary>
    avPAR: real;
    
    /// <summary>
    /// amount of PAR incident on the surface of lamina i
    /// </summary>
    PARi: array [1 .. 4] of TState;

    /// <summary>
    /// method for creating all variables, states and parameters
    /// </summary>
    procedure createAll; override;

    /// <summary>
    /// method for initializing the module
    /// </summary>
    procedure Init(var GlobMod: TMod); override;
    /// <summary> Cache the grain-filling duration after the development-model P5 input is bound. </summary>
    procedure InitAfterBinding(var GlobMod: TMod); override;

    /// <summary>
    /// method for calculating all rates
    /// </summary>
    procedure CalcRates; override;

    /// <summary>
    /// method for integrating all state variables
    /// </summary>
    procedure Integrate; override;

  published
    // -----------------------------------
    Property Var_GPLA: TVar read GPLA write GPLA;
    Property Var_LN_: TVar read LN_ write LN_;
    Property Var_PLAG: TVar read PLAG write PLAG;
    Property Var_PLAGMS: TVar read PLAGMS write PLAGMS;
    Property Var_PLALR: TVar read PLALR write PLALR;
    Property Var_V1: TVar read V1 write V1;
    Property Var_V2: TVar read V2 write V2;
    // Property Par_CLG : TPar read CLG write CLG;
    Property St_LAI: TState read LAI write LAI;
    Property St_PLA: TState read PLA write PLA;
    Property St_SENLA: TState read SENLA write SENLA;
    Property St_CUMPH: TState read CUMPH write CUMPH;
    // Parameters
    Property Ex_GROLF: TExternV read GROLF write GROLF;
    // Property Ex_GROSTM : TExternV read GROSTM write GROSTM;
    Property Ex_ISTAGE: TExternV read ISTAGE write ISTAGE;
    Property Ex_Phint: TExternV read Phint write Phint;
    Property Ex_P5: TExternV read P5 write P5;
    Property Ex_plants: TExternV read plants write plants;
    // Property Ex_SWDF1 : TExternV read SWDF1 write SWDF1;
    // Property Ex_TDU : TExternV read TDU write TDU;
    Property Ex_TMPM: TExternV read TMPM write TMPM;
    Property Ex_TMPMN: TExternV read TMPMN write TMPMN;
    Property Ex_TMPMX: TExternV read TMPMX write TMPMX;
    Property Ex_TSumInc: TExternV read TSumInc write TSumInc;
    /// <summary>
    /// Legacy alias for optUseDroughtDependentLeafSenescence.
    /// </summary>
    property opt_DroughtImpact: TDroughtImpact read fDroughtImpact
      write SetDroughtImpact;
    // -----------------------------------
    property Ex_rc0: TExternV Read rc0 Write rc0;
    property Ex_rain: TExternV Read rain Write rain;
    property Ex_sic: TExternV Read sic Write sic;
    property Ex_Sint_stor: TExternV Read int_stor Write int_stor;
    property Ex_P: TExternV Read P Write P;
    property Ex_Sat_def: TExternV Read Sat_def Write Sat_def;
    property Ex_ra: TExternV Read ra Write ra;
    property Ex_Rad_Int: TExternV Read Rad_Int Write Rad_Int;
    property Ex_NetRain: TExternV Read NetRain Write NetRain;
    property Ex_TransRatio: TExternV Read TransRatio Write TransRatio;
    property Ex_TransIntRatio: TExternV Read TransIntRatio Write TransIntRatio;
    property Ex_exk_GlobRad: TExternV Read exk_GlobRad Write exk_GlobRad;
    property Ex_ActTrans: TExternV Read ActTrans Write ActTrans;
    property Ex_interception: TExternV Read interception Write interception;
    property Ex_PotTrans: TExternV Read PotTrans Write PotTrans;
  end;

procedure Register;

implementation

uses
  Math, Classes;

procedure THumeWheatLeafArea.createAll;
var
  i: integer;
begin
  inherited createAll;
  SetEntityDeclarationClass(THumeWheatLeafArea);
  // -------------------------------------------------------
  VarCreate('LAImax', '[]', 0, true, LAImax, ' maximum LAI simulated');
  VarCreate('GAI', '[]', 0, true, GAI);
  VarCreate('avSLA', '[square cm/g]', 0, true, avSLA);
  VarCreate('GPLA', '[cm2/plant]', 0, true, GPLA,
    'GPLA is the plant green leaf area (PLA - SENLA)');
  VarCreate('LN_', '[n]', 0, true, LN_, 'Leaf number of the primary tiller');
  VarCreate('PLAG', '[cm2/day]', 0, true, PLAG,
    'The rate of expansion of leaf area on one plant');
  VarCreate('PLAGMS', '', 0, true, PLAGMS,
    'plant leaf area growth rate on the main stem (PLAGMS)');
  VarCreate('PLALR', '[cm2/(plant*d)]', 0, true, PLALR,
    'Plant leaf area loss rate');

  VarCreate('PLALR_a', '[cm2/(plant*d)]', 0, true, PLALR_a,
    'age induced pot. leaf senescence rate (according to CeresWheat3)');
  VarCreate('PLALR_d', '[cm2/(plant*d)]', 0, true, PLALR_d,
    'drought induced pot. leaf senescence rate');
  VarCreate('PLALR_n', '[cm2/(plant*d)]', 0, true, PLALR_n,
    'pot. leaf senescence rate induced by N limitation (during grain filling)');
  VarCreate('PLALR_l', '[cm2/(plant*d)]', 0, true, PLALR_l,
    'low radiation induced leaf senescence');
  VarCreate('PLALR_p', '[cm2/(plant*d)]', 0, true, PLALR_p,
    'phenology induced potential leaf senescence rate during grain filling');

  for i := 1 to MaxLeafNumber do
    if i < 10 then
      VarCreate('PLSCGR__' + inttostr(i), '[cm2/plant]', 0, true, PLSCGR[i],
        'Leaf area growth rate of single leaves')
    else
      VarCreate('PLSCGR_' + inttostr(i), '[cm2/plant]', 0, true, PLSCGR[i]);
  VarCreate('V1', '', 0, true, V1, 'source limited leaf growth rate');
  VarCreate('V2', '', 0, true, V2, 'sink limited leaf growth rate');
  // VarCreate('fSLAWR', '',0, true, fSLAWR);
  VarCreate('potSLA', '', 0, true, potSLA,
    'average specific leaf area of canopy');
  VarCreate('avIcrop', '', 0, true, avIcrop, '10 day average of PAR reduced to the level below the actual canopy');

  StateCreate('LAI', '[m2/m2]', 0, true, LAI, 'Leaf area index');
  StateCreate('PLA', '[cm2/plant]', 0, true, PLA, 'Plant leaf area');
  for i := 1 to MaxLeafNumber do
  begin
    if i < 10 then
      StateCreate('PLSC__' + inttostr(i), '[cm2/plant]', 0, true, PLSC[i],
        'Leaf area of single leaves')
    else
      StateCreate('PLSC_' + inttostr(i), '[cm2/plant]', 0, true, PLSC[i],
        'Leaf area of single leaves');
  end;
  StateCreate('SENLA', '[cm2/plant]', 0, true, SENLA,
    'Cumulative senescent leaf area per plant');
  StateCreate('CUMPH', '[-]', 0, true, CUMPH,
    'cumulative phyllochrons since emergence');
  StateCreate('SUMDTT5', '[degree days]', 0, true, SUMDTT5,
    'cumulated temperature sum during ISTAGE 5 (grain filling)');

  // Parameters
  ParCreate('fGAI', '[-]', 0.2, fGAI, 'LAI->GAI (94er 2004)');
  ParCreate('maxPLALR', ' %LAI_max', 5, maxPLALR, 'maximum senescence rate');
  maxPLALR.DocuWebLink :=  'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#nitrogen-stress-nitrogen-induced-leaf-senescence';
  ParCreate('aSLA', '[cm2/g]', 136.69, aSLA,
    'Intercept of function describing effect of shading on average specific leaf area');
  aSLA.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#calculation-of-slapot';
  ParCreate('bSLA', '[cm2/(g*LAI)]', 14.93, bSLA,
    'Slope of function describing effect of shading on average specific leaf area');
  bSLA.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#calculation-of-slapot';
  ParCreate('maxSLA', '[cm2/g]', 250, maxSLA,
    'start values of SLA after emgergence');
  maxSLA.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#calculation-of-slapot';
  ParCreate('PSENLeaf1', '[-]', 0.0003, PSENLeaf1,
    'Parameter for leaf senescence');
  PSENLeaf1.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#leaf-senescence-in-later-stages-bbch-31-71';
  ParCreate('PSENLeaf2', '[-]', 0.0006, PSENLeaf2,
    'Parameter for leaf senescence');
  PSENLeaf2.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#leaf-senescence-in-later-stages-bbch-31-71';
  ParCreate('Icrit', '[MJ/(m2*d)]', 0.8, Icrit,
    'critical radiation value for leaf area index');
  Icrit.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#light-limitation';
  ParCreate('f1_SLA', '[-]', -1.1237, f1_SLA,
    'parameter for SLA calculation, change of ');
  f1_SLA.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#calculation-of-slapot';
  ParCreate('f2_SLA', '[-]', 0.3, f2_SLA, 'parameter for SLA calculation');
  f2_SLA.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#calculation-of-slapot';
  ParCreate('kTransPAR', '[-]', 0.7, kTransPAR, 'PAR transmission coefficient');
  ParCreate('critSLNtot', '[g N/m²]', 0.8, critSLNtot,
    'critical SLN value for leaf senescense');
  critSLNtot.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#nitrogen-stress-nitrogen-induced-leaf-senescence';


  ParCreate('TRCrit', '[-]', 0.8, TRcrit, 'transpiration ratio critical');
  TRcrit.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#drought-stress';
  ExternVCreate('sln', 'g/m2 leaf', statefield, SLN, 'Specific leaf N content');
  ExternVCreate('NLeaf_m2', 'g/m2', statefield, NLeaf_m2,
    'N content of leaves per m2 ground');
  ExternVCreate('GROLF', '[g/(pl*d)]', statefield, GROLF,
    'growth rate of leaves');
  ExternVCreate('ISTAGE', '', statefield, ISTAGE,
    'integer growth stage according to ceres');
  ExternVCreate('P5', '[-]', statefield, P5,
    'Parameter or length of grain filling period');
  ExternVCreate('plants', '', statefield, plants, 'number of plants (1/m2)');
  ExternVCreate('TMPM', '[°C]', statefield, TMPM, 'mean day temperature');
  ExternVCreate('TMPMN', '[°C]', statefield, TMPMN, 'minimum day temperature');
  ExternVCreate('TMPMX', '[°C]', statefield, TMPMX, 'maximum day temperature');
  ExternVCreate('EC', '', statefield, EC, 'ec stage of crop');
  ExternVCreate('SENL', '', ratefield, SENL,
    'Senescence rate of leaf dry matter (total)');
  ExternVCreate('Phint', '[°Cd]', statefield, Phint, 'Phyllochronintervall');
  ExternVCreate('TSumInc', '', statefield, TSumInc,
    'Daily increment of temperature sum');
  ExternVCreate('kPAR', '', statefield, kPAR, 'k for PAR');
  ExternVCreate('PAR', '[MJ/m²*d]', statefield, PAR, 'PAR');
  for i := 1 to 3 do
  begin
    if i = 1 then
      ParCreate('relLayerA_Int' + inttostr(i), '[-]', 0.2976, relLayerA_Int[i]);
    if i = 2 then
      ParCreate('relLayerA_Int' + inttostr(i), '[-]', 0.2562, relLayerA_Int[i]);
    if i = 3 then
      ParCreate('relLayerA_Int' + inttostr(i), '[-]', 0.2404, relLayerA_Int[i]);
  end;
  for i := 1 to 3 do
  begin
    if i = 1 then
      ParCreate('relLayerA_S' + inttostr(i), '[-]', 0.0087, relLayerA_S[i]);
    if i = 2 then
      ParCreate('relLayerA_S' + inttostr(i), '[-]', 0.0187, relLayerA_S[i]);
    if i = 3 then
      ParCreate('relLayerA_S' + inttostr(i), '[-]', -0.0018, relLayerA_S[i]);
  end;
  for i := 1 to 3 do
  begin
    if i = 1 then
      ParCreate('relLayerM_Int' + inttostr(i), '[-]', 0.2916, relLayerM_Int[i]);
    if i = 2 then
      ParCreate('relLayerM_Int' + inttostr(i), '[-]', 0.2694, relLayerM_Int[i]);
    if i = 3 then
      ParCreate('relLayerM_Int' + inttostr(i), '[-]', 0.2504, relLayerM_Int[i]);
  end;
  for i := 1 to 3 do
  begin
    if i = 1 then
      ParCreate('relLayerM_S' + inttostr(i), '[-]', 0.0168, relLayerM_S[i]);
    if i = 2 then
      ParCreate('relLayerM_S' + inttostr(i), '[-]', 0.0161, relLayerM_S[i]);
    if i = 3 then
      ParCreate('relLayerM_S' + inttostr(i), '[-]', -0.0089, relLayerM_S[i]);
  end;
  for i := 1 to 4 do
  begin // Vier Blattetagen
    VarCreate('MLAL' + inttostr(i), '[g/m2]', 0, true, MLAL[i]);
  end;
  for i := 1 to 4 do
  begin // Vier Blattetagen
    VarCreate('LAL_' + inttostr(i), '[m2/m2]', 0, true, LAL[i]);
  end;
  VarCreate('evenTransIntRatio', '[-]', 1, False, evenTransIntRatio,
    'mean of 10 days TransintRatio');
  VarCreate('sumplsc', '[cm2/pl]', 0, False, sumPLsc,
    'sum of single leaf areas');
  VarCreate('sumLAL', '[m2/m2]', 0, False, sumLAL,
    'sum of leaf area of all leaves');
  VarCreate('sumMLAL', '[g/m2]', 0, False, sumMLAL,
    'sum of green leaf mass of all leaves');
  VarCreate('DSsen', 'cm2/(plant*d)', 0, False, DSsen,
    'daily senescence rate of leaf area');
  VarCreate('Nsen', 'cm2/(plant*d)', 0, False, Nsen,
    'fraction of senescent leaf area caused by N limitation');
  VarCreate('LLsen', 'cm2/(plant*d)', 0, False, LLsen,
    'fraction of senescent leaf area caused by light limitation');
  VarCreate('fdsen', '[]', 0, False, fdsen,
    'fraction of senescent leaf area caused by drought');
  // ExternVcreate('Ncmob', '[-]', stateField, Ncmob, 'N content of mobile pool');
  ExternVCreate('EC_lgend', '[-]', statefield, EC_lgend);
  // ExternVcreate('NStoragepool_pl', '[g/plant]', stateField, NStoragepool_pl);
  ExternVCreate('LFWT_m2', '[g/m2]', statefield, LFWT_m2, 'Leaf DM per m2');
  ExternVCreate('LFWT_pl', '[g/pl]', statefield, LFWT_pl, 'Leaf DM per plant');
  ExternVCreate('PotTrans', '[mm.d-1]', statefield, PotTrans,
    'Potential transpiration');
  ExternVCreate('ActTrans', '[mm.d-1]', statefield, ActTrans,
    'Actual transpiration');
  ExternVCreate('interception', '[-]', statefield, interception,
    'Interception');
  ExternVCreate('GlobRad', '[W.m-2]', statefield, GlobRad, 'Global radiation');
  ExternVCreate('exk_GlobRad', '[-]', statefield, exk_GlobRad,
    'Extinction coefficient of global radiation');
  ExternVCreate('SIC', '[mm.m2.m2]', statefield, sic,
    'Specific interception capacity');
  ExternVCreate('TransRatio', '[-]', statefield, TransRatio,
    'Transpiration ratio');
  ExternVCreate('TransIntRatio', '[-]', statefield, TransIntRatio,
    'Transpiration interception ratio');
  ExternVCreate('int_stor', '[-]', statefield, int_stor,
    'Interception storage');
  ExternVCreate('rain', '[mm/d]', statefield, rain, 'Rainfall');
  ExternVCreate('P', '[-]', statefield, P, 'Atmospheric pressure');
  ExternVCreate('sat_def', '[-]', statefield, Sat_def, 'Saturation deficit');
  ExternVCreate('ra', '[-]', statefield, ra, 'Aerodynamic resistance');
  ExternVCreate('rc0', '[-]', statefield, rc0,
    'Canopy resistance under well watered conditions');
  ExternVCreate('NetRain', '[-]', statefield, NetRain,
    'Net rainfall (rainfall - interception)');
  ExternVCreate('Rad_Int', '[W/m2]', statefield, Rad_Int,
    'Global radiation');
  // ExternVCreate('Tiln', '[-]', statefield, Tiln);
  for i := 1 to 4 do
  begin // Vier Blattetagen
    ExternVCreate('NcLAL__' + inttostr(i), '[%]', statefield, NcLAL[i]);
  end;
  for i := 1 to 4 do
  begin // Vier Blattetagen
    StateCreate('PARi' + inttostr(i), '[W/m2]', 0, true, PARi[i]);
  end;
  optCreate('optDroughtimpact', 'DroughtImpact', OptDroughtimpact,
    'Deprecated: use optUseDroughtDependentLeafSenescence');
  OptDroughtimpact.OptionList.Clear;
  OptDroughtimpact.OptionList.Add('DroughtImpact');
  OptDroughtimpact.OptionList.Add('NoDroughtImpact');
  OptCreate('OptNSenescenceType', 'CWT3', OptNSenescenceType,
    'Option for type of N senescence, CWT3 is N insensitive, CERES Wheat type late leaf senescence');
  OptNSenescenceType.OptionList.Clear;
  OptNSenescenceType.OptionList.Add('CWT3');
  OptNSenescenceType.OptionList.Add('Concentration');
  OptNSenescenceType.DocuWebLink := 'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#nitrogen-stress-nitrogen-induced-leaf-senescence';


  optCreate('optUseAgeDependentLeafSenescence', 'false',
    UseAgeDependentLeafSenescence,
    'Option for using age dependent leaf senescence rate');
  UseAgeDependentLeafSenescence.OptionList.Clear;
  UseAgeDependentLeafSenescence.OptionList.Add('true');
  UseAgeDependentLeafSenescence.OptionList.Add('false');
  UseAgeDependentLeafSenescence.DocuWebLink :=
    'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#age';
  // link to documentation

  optCreate('optUseLightDependentLeafSenescence', 'true',
    UseLightDependentLeafSenescence,
    'Option for using Light dependent leaf senescence rate');
  UseLightDependentLeafSenescence.OptionList.Clear;
  UseLightDependentLeafSenescence.OptionList.Add('true');
  UseLightDependentLeafSenescence.OptionList.Add('false');
  UseLightDependentLeafSenescence.DocuWebLink :=
  'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#light-limitation';

  optCreate('optUseDroughtDependentLeafSenescence', 'true',
    UseDroughtDependentLeafSenescence,
    'Option for using Drought dependent leaf senescence rate');
  UseDroughtDependentLeafSenescence.OptionList.Clear;
  UseDroughtDependentLeafSenescence.OptionList.Add('true');
  UseDroughtDependentLeafSenescence.OptionList.Add('false');
  UseDroughtDependentLeafSenescence.DocuWebLink :=
    'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatLeafArea.html#drought-stress';
  // link to documentation

end;

function THumeWheatLeafArea.calcGAI(EC, LAI: real): real;
{
  After booting, GAI is 20% higher than LAI dest. [94er 2004]
  linear transition-phase between BBCH50-60
}
var
  fGAI_: real; // factor vor LAI->GAI
begin
  // fGAI:=0;
  if (EC > 50) then
  begin
    if (EC < 60) then
      fGAI_ := fGAI.v * 0.1 * (EC - 50)
    else
      fGAI_ := fGAI.v;
    calcGAI := LAI * (1 + fGAI_);
  end
  else
    calcGAI := LAI;
end;

procedure THumeWheatLeafArea.setleaf_arr(PLALR_: real);

var
  i, LN_, spos: integer;
  fLWS, sumla: real;

begin
  LN_ := -1;
  sumla := 0;
  for i := MaxLeafNumber downto 1 do
  begin
    sumla := sumla + PLSC[i].v;
    if (PLSC[i].v > 0) and (LN_ < 0) then
    begin
      LN_ := i;
    end;
  end;
  if LN_ = -1 then
    exit;
  // find first leaf pos:
  spos := -1;
  for i := 1 to LN_ do
  begin
    if (PLSC[i].v > 0) then
    begin
      if (spos = -1) then
        spos := i;
    end;
  end;
  PLALR_ := min(PLALR_, sumla);
  while (PLALR_ > 0) do
  begin
    if PLALR_ < PLSC[spos].v then
    begin
      fLWS := (PLSC[spos].v - PLALR_) / PLSC[spos].v;
      PLALR_ := 0;
      PLSC[spos].v := PLSC[spos].v * fLWS;
    end
    else
    begin
      PLALR_ := PLALR_ - PLSC[spos].v;
      PLSC[spos].v := 0;
    end;
    if (PLALR_ > 0) and (spos < LN_) then
      spos := spos + 1
    else if (spos = LN_) then
      PLALR_ := 0; // to prevent rounding errors;
  end;
  sumla := 0;
  for i := MaxLeafNumber downto 1 do
  begin
    sumla := sumla + PLSC[i].v;
  end;
end;

/// <summary>
/// Calculates the potential specific leaf area (SLA) based on the given parameters.
/// </summary>
/// <param name="Wleaf">The current leaf weight.</param>
/// <param name="dWleaf">The change in leaf weight.</param>
/// <param name="BBCH">The BBCH stage of the wheat plant.</param>
/// <param name="SLA_old"> The previous value of specific leaf area (SLA).</param>
/// <returns>The calculated potential specific leaf area (SLA).</returns>
function THumeWheatLeafArea.calcPotSLA(Wleaf, dWleaf, BBCH,
  SLA_old: real): real;

var
  SLA_, SLAs, SLAw, w, LAIe, a, b, SLA_B: real;

begin
  a := aSLA.v; // intercept
  b := bSLA.v; // slope
  SLA_B := maxSLA.v; // start SLA of juvenescent leafs (APSIM, Asseng 2003)
  if (SLA_old = 0) and (BBCH < 20) then
    SLA_ := SLA_B // initialise with high SLA of juvenile leafs
  else
  begin
    w := (Wleaf + dWleaf) * 1E-4; // g->10kg
    LAIe := w * SLA_old; // estimation of LAI
    // SLAs: SLA as a function of LAI(empiric fit see Chapt. 3 Diss. Ratjen)
    SLAs := min(SLA_B, a + b * LAIe); // SLA as a function of LAI
    if SLA_old > SLAs then
    begin
      // transition phase between initial SLA and later phase where
      // mutual shading dominates SLA
      SLAw := SLAs + (SLA_B - SLAs) * exp(f1_SLA.v * LAIe + f2_SLA.v);
      SLA_ := min(SLA_old, SLAw)
    end
    else
      // phase where shading dominates SLA (equates LAI~2)
      SLA_ := SLAs;
  end;
  calcPotSLA := SLA_;
end;

/// <summary>
/// Calculates a sustainable leaf area index (LAI) for which the actual transpiration rate
/// equals the potential transpiration rate.
/// </summary>
/// <param name="Temp_">The temperature in degrees Celsius.</param>
/// <param name="Sat_def_">The saturation deficit.</param>
/// <param name="Net_beam_">The net beam radiation.</param>
/// <param name="delta_">The psychrometric constant.</param>
/// <param name="gamma_">The gamma value.</param>
/// <param name="ra_">The aerodynamic resistance.</param>
/// <param name="actTrans_">The actual transpiration rate.</param>
/// <param name="exLAI">The external leaf area index.</param>
/// <returns>The calculated leaf area index (LAI).</returns>
function THumeWheatLeafArea.s_LAI(Temp_, Sat_def_, Net_beam_, delta_, gamma_,
  ra_, actTrans_, exLAI: real): real;

var
  pETP_: Extended;
  ro, int_stor_: Extended;
  Pot_Evapo_: Extended;
  pot_trans_, delta2, // Iterationsschrittweite
  a, F, exLAI_, b, // Steigung (Ableitung)
  rc, actTransInt, potTransInt, PTI, interception_: Extended;
  // Summe von interception und potentieller Transpirationsrate
  steps: integer;
begin
  b := 0;
  steps := 0;
  int_stor_ := int_stor.v;
  potTransInt := PotTrans.v + interception.v;
  actTransInt := actTrans_ + interception.v;

  // the function to evaluate, i.e. to minimize
  F := potTransInt * TRcrit.v - actTransInt;
  delta2 := LAI.v / 1000;


  // the Newton method is used to find a leaf area index
  // which leads to an actual transpiration rate equal to the potential transpiration

  while Power(F, 2) > 0.000001 do
  begin
    steps := steps + 1;
    if steps > 10 then
    begin
      s_LAI := exLAI;
      exit;
    end;
    if (exLAI = LAI.v) then // first iteration
    begin
      exLAI_ := LAI.v;
      // change LAI for numerical differentiation
      exLAI := LAI.v - (delta2);
    end
    else
    begin
      exLAI_ := exLAI;
      if b <> 0 then
      begin
        // change the value of LAI
        exLAI := exLAI_ - (F / b);
        if (exLAI = LAI.v) then
        begin
          s_LAI := exLAI_;
          exit;
        end;
      end
      else
      begin
        s_LAI := exLAI_;
        exit;
      end;
    end;
    // calculate canopy resistance
    Calc_rc(exLAI, ro, Temp_, rc);

    Calc_pETP(ro, rc, pETP_, Net_beam_, Sat_def_, ra_, delta_, gamma_);

    // calc pot. soil evopration
    Pot_Evapo_ := pETP_ * exp(-exk_GlobRad.v * exLAI);
    if Pot_Evapo_ < 0.0 then
      Pot_Evapo_ := 0.0;

    // calc potential transpiration + interception
    PTI := pETP_ - Pot_Evapo_;

    // calculate interception
    CalcInterception(int_stor_, exLAI, PTI, interception_); // End interception

    // calculate potential Transpiration+Interception
    if pETP_ > 0.0 then
      pot_trans_ := (pETP_ - Pot_Evapo_ - interception_)
    else
      pot_trans_ := 0.0;
    if pot_trans_ < 0.0 then
      pot_trans_ := 0.0;
    potTransInt := pot_trans_ + interception_;
    // End potTrans

    a := F; // save old function value
    // evaluate the goal function, i.e. the LAI which gives

    F := potTransInt * TRcrit.v - actTransInt;
    if Power(a, 2) <= Power(F, 2) then
    begin
      s_LAI := exLAI_;
      exit;
    end;
    if (exLAI - exLAI_) <> 0 then
      // evaluate the gradient numerically
      b := (F - a) / (exLAI - exLAI_)
    else
      break;
  end; // while end
  s_LAI := exLAI;
end; { End sLAI }

procedure THumeWheatLeafArea.CalcSenescence;
var
  dominantRate, strongestOtherRate: real;
begin
  // Calculate each potential mechanism independently. Every helper returns
  // zero when its mechanism is inactive, preventing rates from leaking
  // between the mechanisms.
  PLALR_a.v := 0;
  PLALR_d.v := 0;
  PLALR_n.v := 0;
  PLALR_l.v := 0;
  PLALR_p.v := 0;
  PLALR.v := 0;

  if fUseAgeDependentLeafSenescence then
    PLALR_a.v := CalcCERESAgeDependentLeafSenescence;

  // For later stages age/phenology senescence follows CERES-Wheat.
  if (ISTAGE.v >= 2) and (ISTAGE.v < 4) then
    PLALR_a.v := PSENLeaf1.v * TSumInc.v * GPLA.v
  else if (ISTAGE.v >= 4) and (ISTAGE.v < 5) then
    PLALR_a.v := PSENLeaf2.v * TSumInc.v * GPLA.v;

  if fSenescence = concentration then
    PLALR_n.v := CalcNDependentLeafSenescence;

  // CWT3 grain-filling senescence is phenological, not nitrogen-induced.
  if (fSenescence = cwt3) and (ISTAGE.v >= 5) and (ISTAGE.v < 6) then
    PLALR_p.v := GPLA.v * 2 * SUMDTT5.v * TSumInc.v / (p5_ * p5_);

  if fUseLightDependentLeafSenescence then
    PLALR_l.v := CalcLightDependentLeafSenescence;

  if fUseDroughtDependentLeafSenescence then
    PLALR_d.v := CalcDroughtDependentLeafSenescence;

  // Simultaneous mechanisms do not add: the strongest potential rate
  // determines the actual leaf-area loss.
  dominantRate := max(PLALR_a.v, PLALR_d.v);
  dominantRate := max(dominantRate, PLALR_n.v);
  dominantRate := max(dominantRate, PLALR_l.v);
  dominantRate := max(dominantRate, PLALR_p.v);

  if LAI.v > 0 then
    PLALR.v := min((LAI.v * 1E4) / plants.v, dominantRate)
  else
    PLALR.v := 0;

  // Preserve the established marginal-attribution rule: a mechanism is
  // credited only for loss exceeding the strongest competing mechanism.
  // Equal rates therefore have no exclusive cause.
  strongestOtherRate := max(PLALR_a.v,
    max(PLALR_n.v, max(PLALR_l.v, PLALR_p.v)));
  DSsen.v := max(0, PLALR_d.v - strongestOtherRate);

  strongestOtherRate := max(PLALR_a.v,
    max(PLALR_d.v, max(PLALR_l.v, PLALR_p.v)));
  Nsen.v := max(0, PLALR_n.v - strongestOtherRate);

  strongestOtherRate := max(PLALR_a.v,
    max(PLALR_d.v, max(PLALR_n.v, PLALR_p.v)));
  LLsen.v := max(0, PLALR_l.v - strongestOtherRate);

  if PLALR.v > 0 then
    fdsen.v := DSsen.v / PLALR.v
  else
    fdsen.v := 0;

  SENLA.c := PLALR.v;
end;

procedure THumeWheatLeafArea.SetLaiLayers;
var
  (*
    applying an average plant with four layers (1 = top layer, 4 = bottom layer)
    First leaf growth occurs in layer 1, senescence starts up from layer 4
  *)
  i, lastLAL: integer;
  LAIdiff: real;
  LAI_: real;
begin

  (*
    during vegetative stage, layers are defined by a distribution function
  *)
  if EC.v < 65 then
  begin // distribution is a function of LAI
    LAI_ := max(2, min(6, LAI.v));
    // limiting to range of measurements at anthesis
    // rain-out-shelter exp. HS 103 2010)
    for i := 1 to 4 do
    begin
      // leaf mass and area distribution to single leaf layer as a function of
      // LAI (rain-out-shelter exp. HS 2010)
      if (LFWT_m2.v > 0) and (PLA.v > 0) and (LAI.v > 0) then
      begin
        if (i < 4) then
        begin
          MLAL[i].v := LFWT_m2.v *
            (relLayerM_Int[i].v + relLayerM_S[i].v * LAI_);
          LAL[i].v := LAI.v * (relLayerA_Int[i].v + relLayerA_S[i].v * LAI_);
        end
        else
        begin
          MLAL[i].v := LFWT_m2.v - MLAL[1].v - MLAL[2].v - MLAL[3].v;
          LAL[i].v := LAI.v - LAL[1].v - LAL[2].v - LAL[3].v;
        end;
      end
      else
      begin
        MLAL[i].v := 0;
        LAL[i].v := 0;
      end;
    end; // for Schleife zu
  end
  else
  begin
    (*
      during grain filling the leaf-layer development
      is ruled by the N dynamic
    *)
    if sumLAL.v > 0 then
    begin
      LAIdiff := PLALR.v * plants.v * 1E-4;
      if LAI.v <= 0 then
        LAIdiff := sumLAL.v;
    end
    else
      LAIdiff := 0;
    while LAIdiff > 0 do
    begin
      // find the bottom leaf layer
      lastLAL := -1;
      for i := 4 downto 1 do
      begin
        if (LAL[i].v > 0) then
          if (lastLAL = -1) then
            lastLAL := i;
      end;
      if lastLAL = -1 then
        lastLAL := 1;
      // start senescence from the last leaf layer
      for i := lastLAL downto 1 do
      begin
        if LAIdiff > 0 then
          if LAIdiff <= LAL[i].v then
          begin
            MLAL[i].v := max(0, (LAL[i].v - LAIdiff) / LAL[i].v * MLAL[i].v);
            LAL[i].v := LAL[i].v - LAIdiff;
            LAIdiff := 0;
          end
          else
          begin
            LAIdiff := LAIdiff - LAL[i].v;
            LAL[i].v := 0;
            MLAL[i].v := 0;
            if lastLAL = 1 then
              LAIdiff := 0; // to prevent rounding errors
          end;
        if LAL[i].v = 0 then
          lastLAL := max(1, lastLAL - 1);
      end;
    end;
  end;

  sumMLAL.v := 0;
  sumLAL.v := 0;
  for i := 1 to 4 do
  begin
    sumLAL.v := sumLAL.v + LAL[i].v;
    sumMLAL.v := sumMLAL.v + MLAL[i].v;
  end;
  if sumMLAL.v > 0 then
    avSLA.v := (sumLAL.v / sumMLAL.v) * 1E4
  else
    avSLA.v := 0;
  if EC.v > 65 then
  begin
    // LFWT_m2 is the value at the beginning of the time step. The previous
    // SENL has been subtracted in this step and must not be counted again.
    SENL.v := max(0, (LFWT_m2.v - sumMLAL.v) / plants.v / GlobTime.c - SENL.v);
  end
  else if avSLA.v > 0 then
    SENL.v := min(LFWT_pl.v, PLALR.v / avSLA.v)
  else
    SENL.v := 0;
  if (sumLAL.v > LAI.v) then
    sumLAL.v := sumLAL.v;
end;

procedure THumeWheatLeafArea.SetDroughtImpact(const Value: TDroughtImpact);
begin
  fDroughtImpact := Value;
  fLegacyDroughtImpactWasSet := true;
  fUseDroughtDependentLeafSenescence :=
    Value = UHumeWheatDryMatter.DroughtImpact;

  if UseDroughtDependentLeafSenescence <> nil then
  begin
    if fUseDroughtDependentLeafSenescence then
      UseDroughtDependentLeafSenescence.option := 'true'
    else
      UseDroughtDependentLeafSenescence.option := 'false';
  end;
end;

procedure THumeWheatLeafArea.Init;
var
  i: integer;
  legacyDroughtOptionExists: boolean;
  useLegacyDroughtOption: boolean;
  legacyDroughtImpact: TDroughtImpact;
begin
  legacyDroughtOptionExists := false;
  useLegacyDroughtOption := false;
  legacyDroughtImpact := fDroughtImpact;

  // Capture key presence before inherited InitOptions adds missing defaults.
  if GlobMod <> nil then
  begin
    if GlobMod.OptionIniFile <> nil then
    begin
      legacyDroughtOptionExists := GlobMod.OptionIniFile.ValueExists(Name,
        OptDroughtimpact.Name);
      useLegacyDroughtOption :=
        not GlobMod.OptionIniFile.ValueExists(Name,
          UseDroughtDependentLeafSenescence.Name) and
        (legacyDroughtOptionExists or fLegacyDroughtImpactWasSet);
    end;
  end;

  inherited Init(GlobMod);

  // New configurations use the Boolean option. When it is missing, translate
  // the old INI option or streamed enum property and persist the new key.
  if useLegacyDroughtOption then
  begin
    if legacyDroughtOptionExists then
    begin
      if OptDroughtimpact.option = 'nodroughtimpact' then
        legacyDroughtImpact := UHumeWheatDryMatter.noDroughtImpact
      else
        legacyDroughtImpact := UHumeWheatDryMatter.DroughtImpact;
    end;

    if legacyDroughtImpact = UHumeWheatDryMatter.DroughtImpact then
      UseDroughtDependentLeafSenescence.option := 'true'
    else
      UseDroughtDependentLeafSenescence.option := 'false';

    GlobMod.OptionIniFile.WriteString(Name,
      UseDroughtDependentLeafSenescence.Name,
      UseDroughtDependentLeafSenescence.option);
  end;

  LAI.v := 0;
  PLA.v := 0;
  for i := 1 to MaxLeafNumber do
  begin
    PLSC[i].v := 0;
    senratesLA[i] := 0;
    senratesDM[i] := 0;
  end;
  SENLA.v := 0;
  SUMDTT5.v := 0;
  if (GlobMod = nil) or not GlobMod.InitializingRun then
    p5_ := 430 + P5.v * 20; // Preserve direct Init callers outside the phased runners.
  LAIs := 0;
  avPAR := 0;
  for i := 10 downto 1 do
    Icrop[i] := 0;

  if OptNSenescenceType.option = 'concentration' then
    fSenescence := concentration
  else
    fSenescence := cwt3;

  fUseAgeDependentLeafSenescence :=
    UseAgeDependentLeafSenescence.option = 'true';
  fUseLightDependentLeafSenescence :=
    UseLightDependentLeafSenescence.option = 'true';
  fUseDroughtDependentLeafSenescence :=
    UseDroughtDependentLeafSenescence.option = 'true';

  // Keep the legacy enum property synchronized with the effective option.
  if fUseDroughtDependentLeafSenescence then
    fDroughtImpact := UHumeWheatDryMatter.DroughtImpact
  else
    fDroughtImpact := UHumeWheatDryMatter.noDroughtImpact;

  for i := 10 downto 1 do
    avTransIntRatio_arr[i] := 1;
  potSLA.v := 0;
end;

procedure THumeWheatLeafArea.InitAfterBinding(var GlobMod: TMod);
begin
  inherited InitAfterBinding(GlobMod);
  p5_ := 430 + P5.v * 20;
end;

procedure THumeWheatLeafArea.CalcRates;
begin
  CalcIStage5Tsum;
  SetSingleLeafGrowthRatesToZero;
  CalcLeafNumberOnMainStem;
  // Growth must be calculated before senescence: light-dependent senescence
  // is limited by today's potential leaf-area growth (PLA.c).
  CalcSingleLeafGrowth;
  CalcSenescence;
end;

procedure THumeWheatLeafArea.Integrate;

  procedure CalcPARonLeafLayers;

  var
    F: array [1 .. 4] of real; // cumulative leaf area above lamina i
    LL: TnLeafLayer;

  begin
    // the amount of PAR incident on the sureface of lamina i :
    for LL := low(LL) to high(LL) do
    begin
      case LL of
        1:
          F[LL] := 0;
        2:
          F[LL] := LAL[LL - 1].v;
        3:
          F[LL] := LAL[LL - 1].v + LAL[LL - 2].v;
        4:
          F[LL] := LAL[LL - 1].v + LAL[LL - 2].v + LAL[LL - 3].v;
      end;
      PARi[LL].v := kPAR.v * (Rad_Int.v * 0.5) * kTransPAR.v *
        exp(-kPAR.v * F[LL]);
    end;

  end;

var
  i: integer;

begin
  inherited Integrate;

  InitializeLeafAreaOfFirstLeafAtEmergence;

  // substract senescent leaf tissue from leaf arrays and calc. av. SLA
  setleaf_arr(PLALR.v);

  SumUpSingleLeafAreas;

  if (PLA.v > 0) then
    // Leaf area index as the difference of total and senescent leaf area
    LAI.v := (PLA.v - SENLA.v) * plants.v * 1E-4;

  // After istage 6 leaf area index is zero
  If (ISTAGE.v >= 6) and (LAI.v >= 0) then
    LAI.v := 0;

  // calculate green leaf area per plant
  GPLA.v := (PLA.v - SENLA.v);

  // calculate the level of incident radiation on 4 leaf layers
  CalcPARonLeafLayers;

  SetLaiLayers;

  GAI.v := calcGAI(EC.v, LAI.v);

  // catch the maximum value of leaf area index
  if (LAI.v > LAImax.v) then
    LAImax.v := LAI.v;

end;

procedure THumeWheatLeafArea.CalcIStage5Tsum;
begin
  if (ISTAGE.v >= 5) and (ISTAGE.v < 6) then
    SUMDTT5.c := 0.25 * TMPMN.v + 0.75 * TMPMX.v
  else
    SUMDTT5.c := 0;
end;

procedure THumeWheatLeafArea.CalcRadiationAverage;
var
  i: integer;
  SUM_I: real;
  j: integer;
begin
  // Leaf senescence due to light limition (APSIM I_Wheat Meinke 1998)
  // The incident PAR is averaged over ten days (avPAR). The radiation below the
  // canopy (avIcrop) follows from this average and the actual LAI.
  for i := 9 downto 1 do
  begin
    Icrop[i + 1] := Icrop[i];
  end;
  Icrop[1] := PAR.v;
  avIcrop.v := 0;
  SUM_I := 0;
  for j := 1 to 10 do
  begin
    SUM_I := SUM_I + Icrop[j];
  end;
  avPAR := SUM_I / 10;
  avIcrop.v := avPAR * exp(-kPAR.v * LAI.v);
end;

procedure THumeWheatLeafArea.CalcEvenTransIntRatio;
var
  i: integer;
  SUM_avTIR: real;
begin
  // calc. runnig average of TransIntRatio (avTransIntRatio)
  for i := 9 downto 1 do
  begin
    // shuffle values one slot backwards
    avTransIntRatio_arr[i + 1] := avTransIntRatio_arr[i];
  end;
  avTransIntRatio_arr[1] := TransIntRatio.v;
  SUM_avTIR := 0;
  for i := 1 to 10 do
  begin
    SUM_avTIR := SUM_avTIR + avTransIntRatio_arr[i];
  end;
  evenTransIntRatio.v := SUM_avTIR / 10;
end;

procedure THumeWheatLeafArea.CalcInterception(const int_stor_: Extended;
  const exLAI: real; const PTI: Extended; var interception_: Extended);
var
  maxIntCapacity: Extended;
  availableStorage: Extended;
begin
  // Work on a trial storage value. s_LAI calls this routine repeatedly and
  // only the resulting interception rate is intended to leave the routine.
  maxIntCapacity := exLAI * sic.v;
  availableStorage := int_stor_;

  if maxIntCapacity > availableStorage then
    availableStorage := min(maxIntCapacity,
      availableStorage + rain.v * GlobTime.c);

  if PTI * GlobTime.c > availableStorage then
    interception_ := availableStorage / GlobTime.c
  else
    interception_ := PTI;
end;

procedure THumeWheatLeafArea.Calc_pETP(ro: Extended; rc: Extended;
  var pETP_: Extended; Net_beam_: real; Sat_def_: real; ra_: real; delta_: real;
  gamma_: real);
const
  cp = 1005.0;
begin
  pETP_ := (delta_ * Net_beam_ + ro * cp * Sat_def_ / ra_) /
    (delta_ + gamma_ * (1 + rc / ra_));
  pETP_ := pETP_ / (2.477 * 1E6) * 86400.0;
end;

procedure THumeWheatLeafArea.Calc_rc(exLAI: real; var ro: Extended; Temp_: real;
  var rc: Extended);
begin
  // PenMonteith:
  ro := 1.2917 - 0.00434 * Temp_;
  if exLAI < 1.0 then
    rc := rc0.v
  else if (exLAI >= 1.0) and (exLAI < 2) then
    rc := rc0.v / exLAI
  else if (exLAI >= 2.0) and (exLAI < 6) then
    rc := rc0.v / 2 - (rc0.v / 2 - rc0.v / 3) * ((exLAI - 2) / 4)
  else
    // according to Stockle (????)
    rc := rc0.v / 3;
  if rc < 0.1 then
    rc := 0.1;
end;

function THumeWheatLeafArea.CalcDroughtDependentLeafSenescence: real;
var
  NetBeam: real;
begin
  Result := 0;

  // Leaf senescence due to water limitation (APSIM I_Wheat Meinke 1998).
  // The caller applies the single effective drought-senescence option.
  CalcEvenTransIntRatio;
  if (TransIntRatio.v < TRcrit.v) and (evenTransIntRatio.v < TRcrit.v) then
  begin
    gamma := P.v * 0.000662;
    // 0.000662 = psychrometric constant [1/K]
    delta := 239.0 * 17.4 * 6.11 * exp(17.4 * TMPM.v / (TMPM.v + 239.0)) /
      sqr(TMPM.v + 239.0);
    NetBeam := max(0, 0.6494 * Rad_Int.v - 18.417);

    // Calculate a sustainable LAI whose transpiration ratio equals TRcrit.
    LAIs := s_LAI(TMPM.v, Sat_def.v, NetBeam, delta, gamma, ra.v,
      PotTrans.v * evenTransIntRatio.v, LAI.v);

    if LAI.v > 0 then
      Result := max(0,
        ((LAI.v - LAIs) / 15 * evenTransIntRatio.v * 1E4) / plants.v);
  end;
end;
function THumeWheatLeafArea.CalcLightDependentLeafSenescence: real;
begin
  Result := 0;
  CalcRadiationAverage;

  if (ISTAGE.v >= 2) and (avIcrop.v < Icrit.v) and (EC.v < EC_lgend.v) then
  begin
    // Sustainable LAI: the LAI at which the radiation below the canopy equals
    // Icrit. It is calculated from the radiation above the canopy.
    if avPAR > Icrit.v then
      LAIs := ln(avPAR / Icrit.v) / kPAR.v
    else
      LAIs := 0;

    if LAI.v > 0 then
      Result := max(0, min((((LAI.v - LAIs) / 20) * 1E4) / plants.v,
        // Shading only limits net LAI increase.
        PLA.c));
  end;
end;

function THumeWheatLeafArea.CalcNDependentLeafSenescence: real;
begin
  Result := 0;
  if (SLN.v < critSLNtot.v) and (LAI.v > 0) and (SLN.v > 0) then
    Result := min((LAImax.v * 1E4 / plants.v) * maxPLALR.v / 100,
      (LAI.v * 1E4 / plants.v) * (1 - SLN.v / critSLNtot.v));
end;

function THumeWheatLeafArea.CalcCERESAgeDependentLeafSenescence: real;
begin
  Result := 0.0;
  // if crop is emerged and not shooting then 5th oldest leaf is decaying within one phyllochron
  if (round(ISTAGE.v) >= 1) and (round(ISTAGE.v) <= 2) and (CUMPH.v > 4) and
    (EC.v < 30) then
  // senescence only until EC 30, changed ..
  begin
    if senratesLA[trunc(LN_.v) - 4] = 0 then
    begin
      // First the leaf area of the oldest leaf fraction
      // is fixed as a potential senescence rate when four younger leaves are present
      senratesLA[trunc(LN_.v) - 4] := (PLSC[trunc(LN_.v) - 4].v);
      // the fifth oldest leaf is deceasing
    end;
    // on the level of single plant leaf area, the senescence of the 5th oldes leaf is happening during
    // one phyllochron
    // the leaf loss rate of that leaf age fraction is calculated from the leaf area of this fraction
    // at the beginning of the senescence process and the fraction of the leaf fraction
    // of the effective temperature (T~eff~) and the phyllochron interval (PHINT)
    Result := min(PLSC[trunc(LN_.v) - 4].v / GlobTime.c,
      senratesLA[trunc(LN_.v) - 4] * TSumInc.v / Phint.v);
    // if (SENLA.v / PLA.v > 0.4) then
    // PLALR_a := 0;

    if (LN_.v > 5) and (PLSC[trunc(LN_.v) - 5].v > 0.0) then
    begin
      // if there is any leaf area left on leaves older than the 5th
      Result := Result + PLSC[trunc(LN_.v) - 5].v / GlobTime.c;
    end;

  end; // (round(ISTAGE.v) >= 1) and (round(ISTAGE.v) <= 2) and (CUMPH.v > 4)
end;

procedure THumeWheatLeafArea.SumUpSingleLeafAreas;
var
  i: integer;
begin
  // sum up single leaf areas
  sumPLsc.v := 0;
  for i := 1 to trunc(LN_.v) do
  begin
    sumPLsc.v := sumPLsc.v + PLSC[i].v;
  end;
end;

procedure THumeWheatLeafArea.InitializeLeafAreaOfFirstLeafAtEmergence;
begin
  // for initialisation initial plant leaf area is set to parameter value
  if (ISTAGE.v >= 1) and (PLA.v <= 0) and (ISTAGE.v < 3) then
  begin
    PLA.v := LFWT_pl.v * potSLA.v;
    PLSC[1].v := LFWT_pl.v * potSLA.v;
  end;
end;

procedure THumeWheatLeafArea.SetSingleLeafGrowthRatesToZero;
var
  i: integer;
begin
  // set growth rates of single leaf area to zero
  for i := 1 to MaxLeafNumber do
  begin
    PLSC[i].c := 0.0;
  end;
end;

procedure THumeWheatLeafArea.CalcLeafNumberOnMainStem;
begin
  // rate of change of cumulative phyllochron
  if (ISTAGE.v >= 1) and (ISTAGE.v < 3) then
    CUMPH.c := TSumInc.v / Phint.v
  else
    CUMPH.c := 0;
  // leaf number
  LN_.v := trunc(min(MaxLeafNumber, CUMPH.v + 1));
end;

procedure THumeWheatLeafArea.CalcSingleLeafGrowth;
var
  i: integer;
begin
  for i := 1 to MaxLeafNumber do
  begin
    if i = trunc(LN_.v) then // only one leaf is actually growing
    begin
      // potential specific leaf area (SLA) of leaf i
      if LAI.v > 0 then
        potSLA.v := calcPotSLA(LFWT_pl.v * plants.v, GROLF.v * plants.v,
          EC.v, potSLA.v)
      else
        potSLA.v := calcPotSLA(LFWT_pl.v * plants.v,
          GROLF.v * plants.v, EC.v, 0);
      // leaf area change of leaf i(cm2/pl)
      if GROLF.v > 0 then
      begin
        PLSCGR[i].v := max(0, (LFWT_pl.v + GROLF.v) * potSLA.v - sumPLsc.v);
        PLA.c := PLSCGR[i].v;
      end
      else
      begin
        PLSCGR[i].v := 0;
        // only one leaf is actually growing
        PLA.c := 0;
      end;
    end
    else
      PLSCGR[i].v := 0;
    PLSC[i].c := PLSCGR[i].v;
  end;
end;

procedure Register;
begin
{$IFNDEF NONVISUAL}
  RegisterComponents('Ceres Wheat', [THumeWheatLeafArea]);
{$ENDIF}
end;

end.
