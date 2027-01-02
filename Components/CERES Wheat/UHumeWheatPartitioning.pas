/// <summary>
/// Module for carbon and nitrogen partitioning at the organ level (root, stem, leaves, grains) in wheat.
/// Implements C translocation to grains based on experimental results (see Appendix, Ratjen Diss. 2012).
/// N concentrations in organs during vegetative growth are from U. Böttcher and Meyer-Schatz (unpublished),
/// with modifications for drought stress according to 2010 experimental results (see Ratjen Diss. Appendix).
/// Leaf N distribution is calculated for specific leaf layers at anthesis, based on 2010 experimental results (see Ratjen Diss. Appendix).
/// N dynamics are modeled similarly to Bertheloot 2008 (see Ratjen Diss. Appendix).
/// Implements sigmoid grain filling (October 2015).
/// Partitioning of N deficit follows Ratjen & Kage 2016 (JACS).
///
/// <item> Main authors: A.M. Ratjen, U. Böttcher, D. Neukam, H. Kage et al.
/// Restructured and commented by H. Kage, 2024.</item>
///
/// First edited: x.x.2003
/// Last edited: 02.08.25
/// <References>
/// <item>Ratjen, A.M. (2012). Refined N-Fertilization of Winter Wheat: A model supported approach combining statistical and mechanistic components.
/// PhD. thesis, Univ. Kiel.  https://www.pflanzenbau.uni-kiel.de/de/publikationen/dissertationen/dissertationen-als-pdf/dissertation-ratjen-2013.pdf</item>
/// <item>Ratjen, A. M., Neukam, D., & Kage, H. (2016). A Simple Drought-Sensitive Model for Leaf :  Stem Partitioning of Wheat.
/// Journal of Agronomy and Crop Science, 202(4), 300-308. https://doi.org/10.1111/jac.12165</item>
/// <item>Ratjen, A.M., Lemaire, G., Kage, H., Plénet, D., Justes, E., 2018. Key variables for simulating leaf area and N status: Biomass based relations versus phenology driven approaches.
/// Eur. J. Agron. 100, 110–117. https://doi.org/10.1016/j.eja.2018.04.008.</item>
/// <item> Ritchie et al. : https://nowlin.css.msu.edu/wheat_book/CHAPTER2.html</item>
/// </References>
/// </summary>
unit UHumeWheatPartitioning;

interface

uses
  SysUtils,
  Classes,
  /// <summary> component for soil nitrogen supply </summary>
  USoilNitrogenUp,
  Development,
  /// <summary> component for dry matter production </summary>
  UHumeWheatDryMatter,
  /// <summary> component for leaf area growth </summary>
  UHumeWheatLeafArea,
  /// <summary> component for root growth </summary>
  USimpleRootModDM,
  /// <summary> basic module </summary>
  UMod,
  /// <summary> class module for HumeEntities </summary>
  UState,
  /// <summary> ancestor class for plant models </summary>
  UAbstractPlant;

type
  // enumeration types for model options

  /// <summary> Type of grain filling algorithm, cwt3: according to ceres wheat 3, pothi: potential harvest index </summary>
  TRSWT = (gf_cwt3, gf_pothi);

  /// <summary> option for drought impact, with or whithout drough stress </summary>
  TDroughtImpact = (DroughtImpact, NoDroughtImpact);

  /// <summary> option for nitrogen impact </summary>
  TNImpact = (NImpact, NoNImpact);

  /// <summary> two options for partitioning of shoot/root according to Ceres Wheat or Kage 2000 </summary>
  TPTF_version = (PTF_CERES, PTF_Kage);

  /// <summary> option for harvest index calculation </summary>
  THIcalcversion = (HI_Ratjen, HI_Rose);

  /// <summary>
  /// Module for carbon and nitrogen partitioning at the organ level (root, stem, leaves, grains) in wheat.
  /// Implements C translocation to grains based on experimental results (see Appendix, Ratjen Diss. 2012).
  /// N concentrations in organs during vegetative growth are adapted from TSubPartitioningVegNew (U. Böttcher, Meyer-Schatz), with modifications for drought stress according to 2010 experimental results (see Ratjen Diss. Appendix).
  /// Leaf N distribution is calculated for specific leaf layers at anthesis, based on 2010 experimental results (see Ratjen Diss. Appendix).
  /// N dynamics are modeled similarly to Bertheloot 2008 (see Ratjen Diss. Appendix).
  /// Implements sigmoid grain filling (October 2015).
  /// Partitioning of N deficit follows Ratjen & Kage 2016 (JACS).
  /// Main authors: A.M. Ratjen, U. Böttcher, D. Neukam, H. Kage et al.
  /// Restructured and commented by H. Kage, 2024.
  /// </summary>
  THumeWheatPartitioning = class(TAbstractPlant)
  private
    /// <summary> Type of grain filling algorithm </summary>
    fRSWT: TRSWT;
    /// <summary> change rate of N-storage pool leaf </summary>
    dNSP_l: real;
    /// <summary> change rate of N-storage pool stem </summary>
    dNSP_s: real;
    /// <summary> structural leaf N per square meter </summary>
    NLStruc_m2: real;
    /// <summary> CumPAR for Q45 </summary>
    PAR_arr: array [1 .. 45] of real;
    /// <summary> CumMTemp for Q45 </summary>
    MTEMP_arr: array [1 .. 45] of real; // ProzN, critN: real;
    Nph_c: real;
    NDeg: real;
    NSyn: real;
    Np2, nc_: real;

    /// <summary> minimum stem weight per plant for translocation and senescence calculations, determined at stage 37 </summary>
    swmin_min: real;
    /// <summary> Relative grain fraction captured once at the start of logistic grain filling. </summary>
    FInitialRHI: real;
    FInitialRHISet: Boolean;
    SumGRHI: real;
    SumTempHI: real;
    Ndsen: real;

    procedure CreateAllVars;
    procedure CreateAllStates;
    procedure CreateAllExternV;
    procedure CreateAllPars;
    procedure CreateAllOptions;
    /// <summary> Clear conditional rates and flow diagnostics before the emergence gate. </summary>
    procedure ResetRatesAndFlows;
    /// <summary> Prepare current remobilization and CARBO, then add seed-reserve mobilization before allocation. </summary>
    procedure CalcAssimilateSupply;
    /// <summary> Capture the first positive stem mass from EC 37 as the fixed structural floor. </summary>
    procedure CaptureStructuralStemMinimum;
    /// <summary> Update QHI, the selected HI target and grain number before calculating grain growth. </summary>
    procedure CalcGrainFillingRates;
    /// <summary> Adjust stem and senescent dry-matter rates using Ndsen after CalcNRates. </summary>
    procedure CalcDroughtInducedStemSenescence;
    /// <summary> Calculate uncapped and capped soil N demand from final organ rates after all adjustments. </summary>
    procedure CalcPlantNDemand;
    procedure CalcSeedReserveChange;
    procedure CalcLeafNChange;
    procedure InitStatesAfterEmergence;
    procedure CalcNStem;
    procedure CalcSenescenceAndTranslocation;
    procedure TransferToSenescentPools;

    /// <summary> calculates the harvest index according to the empirical approach by Ratjen </summary>
    procedure CalcQHI;

    procedure CalcPotHI;
    // not going into the mobile N pool;

  protected
    fDroughtImpact: TDroughtImpact;
    fNImpact: TNImpact;
    /// <summary> Linked development model supplying growth stages and phenological parameters. </summary>
    fDevelopmentModel: TDevelopment; //
    /// <summary> Linked dry-matter model supplying assimilates and canopy radiation parameters. </summary>
    fDrymatterModel: THumeWheatDryMatter;
    /// <summary> Linked leaf-area model supplying canopy geometry, leaf-layer masses, and incident radiation. </summary>
    fLeafAreaModel: THumeWheatLeafArea;
    /// <summary> Linked root model supplying root-distribution information. </summary>
    fRootModel: TSimpleRootModDM;
    procedure setDevelopmentModel(AModel: TDevelopment);
    procedure setDrymatterModel(AModel: THumeWheatDryMatter);
    procedure setLeafAreaModel(AModel: THumeWheatLeafArea);
    procedure SetLai(NewLAI: THumeNumEntity); override;
    function GetLAI: THumeNumEntity; override;
    function GetWLD(Index: Integer): THumeNumEntity; override;
    function GetSumRootLength: THumeNumEntity; override;
    function GetSumRootLength_eff: THumeNumEntity; override;
    function GetCropHeight: THumeNumEntity; override;
    function GetNUptakeRate: THumeNumEntity; override;
    procedure SetCropHeight(NewCropHeight: THumeNumEntity); override;
    function getExtCoeffPAR: real; // override;

    /// <summary> Stem dry matter lost with drought induced leaf senescence, g/(pl*d). </summary>
    /// <remarks> Proportional to the share of senescent leaf N in stem N. The effect increases from 0 at the root zone pF PsiSen1 with the slope PsiSen2 up to 1. </remarks>
    /// <param name="SenescentLeafN"> N in leaf tissue which died by drought, g/pl. </param>
    function DroughtInducedStemLoss(const SenescentLeafN: real): real;

  public
    /// <summary> parameter for leaf stem DM partitioning under N limitation Ratjen & Kage 2015 (2016?) </summary>
    NNIcrit: TPar;
    /// <summary> parameter for  leaf stem DM partitioning under N limitation Ratjen & Kage 2015 (2016?) </summary>
    NNIinc: TPar;

    /// <summary> parameter for nitrogen deficiency allocation </summary>
    pNdefAllo: TPar;
    /// <summary> Maximum daily release of root N above the structural N due to an N deficit, as fraction of this N [1/d] </summary>
    maxNRootRelease: TPar;

    /// <summary> maximum nitrogen nutrition index </summary>
    maxNNI: TPar;

    /// <summary> intercept parameter for empirical HI approach according to Ratjen </summary>
    QHI_INT: TPar;

    /// <summary> slope parameter for empirical HI approach according to Ratjen </summary>
    QHI_INC: TPar;

    /// <summary> critical drought impact parameter </summary>
    DroughtImpact_crit: TPar;
    /// <summary> intercept parameter for empirical HI approach according to Rose </summary>
    pintercept: TPar;
    /// <summary> slope parameter for biomass post anthesis effect on empirical HI approach according to Rose </summary>
    pBioPostAnth: TPar;
    /// <summary> slope parameter for biomass pre anthesis effect on empirical HI approach according to Rose </summary>
    pBioPreAnth: TPar;
    /// <summary> quadratic parameter for biomass pre anthesis effect on empirical HI approach according to Rose </summary>
    pBioPreAnth2: TPar;

    /// <summary> initial ratio of RootN/ShootN </summary>
    fRootN_ini: TPar;
    /// <summary> minimum ratio of RootN/ShootN </summary>
    fRootN_min: TPar;
    /// <summary> TSUM of min rootN </summary>
    TTfRootN: TPar;
    /// <summary> end EC for leaf growth </summary>
    EC_LGend: TPar;
    /// <summary> end EC of the demand for luxury N; effective until the start of grain filling at most </summary>
    EC_LuxNend: TPar;
    /// <summary> maximum stem N-concentration (%) </summary>
    maxNcStem: TPar;

    /// <summary> rel. rate of phot. N degradation </summary>
    RND: TPar;
    /// <summary> mobilisation constant for seed reseves </summary>
    k_SEEDRV: TPar;

    /// <summary> critical soil water potential </summary>
    psi_crit: TPar;

    /// <summary> for calculation of kf (allometric leaf/stem partitioning) as function of drought stress </summary>
    psi_s: TPar;

    /// <summary> parameter for calculation of senescence due to drought stress </summary>
    PsiSen1: TPar;
    /// <summary> parameter for calculation of senescence due to drought stress </summary>
    PsiSen2: TPar;
    /// <summary> rel. rate of phot. N synthesis </summary>
    RNS: TPar;

    /// <summary> Michaelis-Menten cons. to mobile N </summary>
    K1: TPar;

    /// <summary> Michaelis-Menten cons. to PARi </summary>
    K2: TPar;
    /// <summary> Remobilizable fraction of senescent dry matter (%) </summary>
    pDMTrans: TPar;
    /// <summary> lowest stem N-concentration (%) </summary>
    NcStemMin: TPar;
    /// <summary> Parameter of the stem nitrogen dilution function </summary>
    NcStem_a: TPar;
    /// <summary> Parameter of the stem nitrogen dilution function </summary>
    NcStem_b: TPar;
    /// <summary> growth rate parameter for the leaf N-concentration in winter </summary>
    rgr_NcLeafWinter: TPar;
    /// <summary> growth rate parameter for the stem N-concentration in winter </summary>
    rgr_NcStemWinter: TPar;
    
    /// <summary> lowest leaf N-concentration until spring (%) </summary>
    NcLeafMin: TPar;
    /// <summary> Critical EC stage below which leaf nitrogen concentration follows NcLeafWinter </summary>
    ECcritNcLeaf: TPar;

    /// <summary> initial fine root weight (g/plant) </summary>
    fFineRoot0: TPar;

    /// <summary> decay rate of fine root fraction (1/day) </summary>
    FFineRootDec: TPar;
    /// <summary> number of plants per square meter </summary>
    Plants: TPar;

    /// <summary> relative growth rate of grain N </summary>
    rgr_GrainN: TPar;
    /// <summary> fit parameter for calculation of GPSM </summary>
    GM4: TPar;
    /// <summary> fit parameter for calculation of GPSM </summary>
    GM4_2: TPar;
    /// <summary> initial seed weight (g/pl) </summary>
    Ini_SEEDRV: TPar;
    /// <summary> Allometry factor leaf-stem </summary>
    h: TPar;
    /// <summary> Allometry factor leaf-stem </summary>
    g: TPar;
    /// <summary> LAI-dependent slopes of the photosynthetic leaf-N distribution across the first three leaf layers. </summary>
    relLayerN_S: array [1 .. 3] of TPar;
    /// <summary> Intercepts of the photosynthetic leaf-N distribution across the first three leaf layers. </summary>
    relLayerN_int: array [1 .. 3] of TPar;
    /// <summary> Initial dry mass per grain in mg, used for early grain growth and grain-N initialization. </summary>
    iniGRNWT: TPar;
    /// <summary> duration of endosperm cell devision phase </summary>
    dECDP: TPar;
    /// <summary> Legacy minimum harvest-index parameter; registered but not used by the current allocation calculations. </summary>
    HImin: TPar;
    // pRGFILL:   TPar;
    /// <summary> slope of the leaf N dilution curve </summary>
    NcLeafVf1: TPar;
    /// <summary> Intercept of the leaf N dilution curve </summary>
    NcLeafVf2: TPar;
    /// <summary> Maximum daily plant nitrogen uptake demand in kg N per hectare, used to cap the soil-model demand. </summary>
    maxNupTake: TPar;

    /// <summary> initial leaf area per plant </summary>
    iniLA: TPar;

    /// <summary> N amount in roots per plant [g/plant] </summary>
    NRoot_pl: TState;
    /// <summary> N in senescent leaves [g/plant] </summary>
    NSen_pl: TState;
    /// <summary> Senescent leaf weight [g/plant] </summary>
    Senwt_pl: TState;
    /// <summary> Stem weight of an average tiller after terminal spikelet  [g] </summary>
    STMWT_pl: TState;

    /// <summary> N amount in grains per plant [g/plant] </summary>
    NGrain_pl: TState;
    /// <summary> Shoot nitrogen amount (g/plant) </summary>
    NShoot_pl: TState;
    /// <summary> plant height [m] </summary>
    CropHeight: TState;
    /// <summary> Reserve carbohydrates in seed for use by plant in seedling stage [g/plant] </summary>
    SEEDRV: TState;
    /// <summary> Radiation-dependent winter leaf nitrogen concentration (%) </summary>
    NcLeafWinter: TState;
    /// <summary> Radiation-dependent winter stem nitrogen concentration (%) </summary>
    NcStemWinter: TState;
    /// <summary> Weight of grains [g/plant] </summary>
    GRNWT_pl: TState;
    /// <summary> Leaf weight of all leaves on a plant [g/plant] </summary>
    LFWT_pl: TState;
    /// <summary> Temperature sum </summary>
    TEMPsum: TState;
    // DMFineRoot: TState; // Root weight - [g/m2]
    /// <summary> Root weight - [g/plant] </summary>
    RTWT_pl: TState;
    /// <summary> leaf N amount (g/plant) </summary>
    NLeaf_pl: TState;
    /// <summary> stem N amount (g/plant) </summary>
    NStem_pl: TState;
    /// <summary> intermediate storage pool (g N/pl) </summary>
    NStoragepool_pl: TState;
    /// <summary> NUptake from the soil (cum. NDemand) [kg/ha] </summary>
    NUptake: TState;

    // NUptakeRate_pot: TVar; // Potential nitrogen uptake rate, g/(m2*d)
    /// <summary> Fraction of photosynthesis partitioned to above ground plant parts [-] </summary>
    PTF: TVar;
    /// <summary> Daily stem growth  [g/(plant.d] </summary>
    GROSTM: TVar;
    /// <summary> pot. N-uptake - act. N-uptake </summary>
    Ndef: TVar;
    /// <summary> total flux of assimliates for growth (CARBO+SEEDRV) </summary>
    Assiflow: TVar;
    /// <summary> Nitrogen nutrition index calculated from actual shoot N concentration relative to the critical dilution curve. </summary>
    NNI: TVar;
    /// <summary> fraction of assimilates allocated to fine roots </summary>
    FFineroot: TVar;

    /// <summary> structural N amount in stem [g/plant] </summary>
    NStemstruc_pl: TVar;

    // total N deficit per plant
    /// <summary> Legacy per-plant nitrogen-deficit field; the current deficit calculation uses a local scalar of the same name. </summary>
    Ndef_pl: TVar;

    /// <summary> nitrogen nutrition index at EC60 </summary>
    NNI60: TVar;

    /// <summary> residual stem weight [g/plant] </summary>
    RSWT: TVar;

    /// <summary> N storage pool in leaves [g/plant] </summary>
    NSP_l: TVar;
    /// <summary> N storage pool in stem [g/plant] </summary>
    NSP_S: TVar;

    /// <summary> sum of nitrogen  of all leaves </summary>
    sumNLAL: TVar;
    /// <summary> intermediate storage pool (g/m2) </summary>
    NStoragepool_m2: TVar;
    /// <summary> leaf weight per square meter [g/m2] </summary>
    LFWT_m2: TVar;
    /// <summary> Ratio of Leaf and Stem dry weight and inverse </summary>
    Leaf_Stem_WT_Ratio, Stem_Leaf_WT_Ratio: TVar;
    /// <summary> Potential linear-phase grain-N accumulation coefficient per million grains and degree day. </summary>
    GN_NRate: TVar;

    /// <summary> sum of thermal time since start of grainfilling [°Cd] </summary>
    SUMDTTGF: TVar;
    /// <summary> leaf N-concentration (%) </summary>
    NcLeaf: TVar;
    /// <summary> Leaf senscence rate [g/(plant.d] </summary>
    SENL: TVar;
    /// <summary> optimum N concentration stem(%) </summary>
    NoptStem: TVar;
    /// <summary> optimum N concentration leaf(%) </summary>
    Nc_optLeaf: TVar;
    /// <summary> fraction of shoot growth into stem dry matter </summary>
    fStem: TVar;
    /// <summary> Total photosynthetic nitrogen in the four leaf layers, expressed per plant. </summary>
    NLphot_pl: TVar;
    /// <summary> stem N-concentration (%) </summary>
    NcStem: TVar;
    /// <summary> Shoot nitrogen concentration (%) </summary>
    NcShoot: TVar;
    /// <summary> Stem weight per square meter [g/m2] </summary>
    STMWT_m2: TVar;
    /// <summary> Dead Leaf weight per square meter [g/m2] </summary>
    SENWT_m2: TVar;
    // Nmob_m2:   TVar;        // N available in the common pool (J. Bertheloot et al. 2008)
    /// <summary> Total Shoot drymatter ((STMWT + LFWT + SENWT + GRNWT + DMTrans)) </summary>
    TSDM_m2: TVar;
    /// <summary> stem N-amount (g/m²) </summary>
    NStem_m2: TVar;
    /// <summary> Remobilizable dry matter (g/plant) </summary>
    DMTrans_pl: TVar;
    /// <summary> weight of tops  [g/plant] (LFWT + STMWT + SEEDRV + GRNWT) </summary>
    TOPWT_pl: TVar;
    /// <summary> Shoot dry mass per square metre including leaf, stem, seed reserves, and grain, but excluding senescent material. </summary>
    TOPWT_m2: TVar;
    /// <summary> Daily leaf growth [g/plant/d] </summary>
    GROLF: TVar;
    /// <summary> Radiation-to-temperature quotient calculated from the preceding 45 daily values before grain filling. </summary>
    Q45: TVar;
    /// <summary> N concentration at the end of leaf growth </summary>
    NcLeaf_ECLGE: TVar;
    // NUPRate: TVar;
    /// <summary> Early estimate of grains per plant used to initialize grain dry mass and nitrogen. </summary>
    GPPVAR: TVar;
    /// <summary> Maximum shoot nitrogen amount per square metre used to calculate luxury nitrogen uptake. </summary>
    maxNShoot_m2: TVar;
    /// <summary> Fraction of total green leaf-layer dry mass in canopy layer 1. </summary>
    relTM_L1: TVar;
    /// <summary> Fraction of total green leaf-layer dry mass in canopy layer 2. </summary>
    relTM_L2: TVar;
    /// <summary> Fraction of total green leaf-layer dry mass in canopy layer 3. </summary>
    relTM_L3: TVar;
    /// <summary> Fraction of total green leaf-layer dry mass in canopy layer 4. </summary>
    relTM_L4: TVar;
    /// <summary> Fraction of total leaf area index in canopy layer 1. </summary>
    relBF_L1: TVar;
    /// <summary> Fraction of total leaf area index in canopy layer 2. </summary>
    relBF_L2: TVar;
    /// <summary> Fraction of total leaf area index in canopy layer 3. </summary>
    relBF_L3: TVar;
    /// <summary> Fraction of total leaf area index in canopy layer 4. </summary>
    relBF_L4: TVar;
    /// <summary> Number of grains per plant calculated from grain number per square metre and plant density. </summary>
    GPP: TVar;
    /// <summary> Structural nitrogen concentration in percent of dry mass, calculated from developmental stage. </summary>
    NcStruc: TVar;
    /// <summary> Registered stem nitrogen concentration diagnostic at the end of leaf growth; not assigned by the current calculations. </summary>
    NcStem_ECLGE: TVar;
    /// <summary> nitrogen harvest index </summary>
    NHI: TVar;
    /// <summary> nitrogen demand (kg/ha/d) </summary>
    NDemand: TVar;
    /// <summary> Rate of grain fill - [mg/(Plant*day)] </summary>
    RGFILL: TVar;
    /// <summary> thousand kernel weight [g] </summary>
    TKM: TVar;

    /// <summary> Sum of structural nitrogen in the leaf layers, expressed per plant. </summary>
    NLStruc_pl: TVar;
    /// <summary> Shoot nitrogen amount (g/m2) </summary>
    NShoot_m2: TVar;
    /// <summary> nitrogen concentration in straw </summary>
    NcStraw: TVar;
    /// <summary> grain N amount [g/m2] </summary>
    NGrain_m2: TVar;
    /// <summary> calculated mobile N concentration </summary>
    Ncmob: TVar;
    /// <summary> Potential accumulated grain nitrogen per plant; a demand trajectory rather than an additional actual nitrogen pool. </summary>
    potGrainN_pl: TState;
    /// <summary> Potential daily grain dry-mass increment per plant before stem-reserve limitation. </summary>
    potGROGRN: TVar;
    /// <summary> kernels per m2 [n] </summary>
    GPSM: TVar;
    /// <summary> Actual daily growth of the grain  [g/(Plant*day)] </summary>
    GROGRN: TVar;
    /// <summary> grain yield [dt/ha] </summary>
    GRYD: TVar;
    /// <summary> Harvest index </summary>
    HI: TVar;
    /// <summary> potential harvest index </summary>
    potHI: TVar;
    /// <summary> grain N concentration </summary>
    NcGrain: TVar;
    /// <summary> initial grain N per grain </summary>
    pINIGN: TVar;
    /// <summary> Grain protein concentration in percent, calculated as grain nitrogen concentration multiplied by 5.7. </summary>
    ProtGrain: TVar;
    /// <summary> grain weight per square meter [g/m2] as DM </summary>
    GRNWT_m2: TVar;
    /// <summary> Grain nitrogen amount in kg N per hectare. </summary>
    KernelN: TVar;
    /// <summary> specific leaf N [g/m2] </summary>
    SLN: TVar;
    /// <summary> optimum SLN </summary>
    optSLN: TVar;
    /// <summary> Ratio of mobile leaf nitrogen to photosynthetic leaf nitrogen, used to calculate stem nitrogen release. </summary>
    R: TVar;
    /// <summary> N in dead leaves [g/m2] </summary>
    NSEN_m2: TVar;
    /// <summary> Photo-Thermal-Ratio [MJ/°C] </summary>
    QHI: TVar;
    /// <summary> Remobilizable nitrogen amount (g/plant) </summary>
    NTrans_pl: TVar;
    /// <summary> leaf N amount (g/m2) </summary>
    NLeaf_m2: TVar;
    /// <summary> Root nitrogen amount (g/m2) </summary>
    NRoot_m2: TVar;
    /// <summary> N demand per plant [g/(pl*d)] </summary>
    NDemand_pl: TVar;
    /// <summary> limited N uptake from soil model </summary>
    ActNUptake_m2: TVar;
    /// <summary> Per-plant nitrogen balance residual after redistributing the soil nitrogen uptake deficit. </summary>
    Nbal: TVar;
    /// <summary> pot. Plant N demand limited by maxNupTake </summary>
    PlantNDemand_rate_limited_m2: TVar;
    /// <summary> actual N uptake rate </summary>
    actPlantNupTake_m2: TVar;
    /// <summary> Shoot leaf area index copied from the linked leaf-area model. </summary>
    LAIShoot: TVar;
    /// <summary> Minimum retained stem dry mass per plant; initialized from EC 37 and updated from EC 60 for the pothi reserve option. </summary>
    SWMIN_pl: TVar;
    // minimum stem weight, used for translocation and senescence calculations, determined at stage 37

    /// <summary> days from BBCH65 unitil LAI=0; </summary>
    DaysEffGF: TVar;
    /// <summary> Accumulated mean temperature on calls after EC 64 with positive leaf area index. </summary>
    TSUMEffGF: TVar;
    /// <summary> Current global radiation assigned during effective grain filling; despite its name, the current code does not accumulate it. </summary>
    GlobRadSum: TVar;
    /// <summary> Photo-Thermal-Ratio during BBCH65 until LAI=0; </summary>
    QEffGF: TVar;
    /// <summary> adjustment factor for leaf/stem partitioning due to drought </summary>
    kf_d,
    /// <summary> adjustment factor for leaf/stem paritioning due to N limitation </summary>
    kf_n: TVar;
    /// <summary> photosynthetic N in lamina i </summary>
    NphLeaf: array [1 .. 4] of TVar;

    /// <summary> biomass pre anthesis </summary>
    BioPreAnthesis: TVar;
    /// <summary> biomass post anthesis </summary>
    BioPostAnthesis: TVar;
    /// <summary> harvest index according to the empirical approach by Ratjen </summary>
    HI_Ratjen: TVar;
    /// <summary> harvest index according to the empirical approach by Rose </summary>
    HI_Rose: TVar;
    /// <summary> translocated Biomass per m2 (g/m2) </summary>
    Translocation: TVar;
    /// <summary> translocated Biomass per plant (g/plant) </summary>
    Translocation_pl: TVar;

    /// <summary> Fraction of leaf senescence attributed to drought, supplied by the leaf-area model. </summary>
    fdsen: TExternV;
    /// <summary> Transpiration supply ratio used to adjust root-shoot allocation under drought stress. </summary>
    TransIntRatio: TExternV;
    /// <summary> average daily air temperature </summary>
    TEMPM: TExternV;
    /// <summary> Development stage according do CERES </summary>
    XSTAGE: TExternV;
    /// <summary> Development stage according do CERES </summary>
    ISTAGE: TExternV;
    /// <summary> Calendar day of year used for seasonal nitrogen-concentration calculations. </summary>
    DayOfYear: TExternV;
    /// <summary> Root-zone soil water potential expressed as pF, used for drought-dependent partitioning and senescence. </summary>
    PSIroot: TExternV;
    /// <summary> Development-model parameter converted to the thermal-time duration of grain filling. </summary>
    P5: TExternV;
    /// <summary> Legacy external intercepted-radiation field; not registered or used by the current calculations in this unit. </summary>
    Rad_Int: TExternV;
    /// <summary> *effective* extinction coefficient for photosynthetically active radiation </summary>
    kPAR: TExternV;
    /// <summary> Total dry mass of the green leaf layers per square metre, supplied by the leaf-area model. </summary>
    SumMLAL: TExternV;
    /// <summary> Sum of leaf area indices across the four leaf layers, supplied by the leaf-area model. </summary>
    SumLAL: TExternV;
    /// <summary> Potential specific leaf area supplied by the leaf-area model and used to initialize leaf dry mass. </summary>
    potSLA: TExternV;
    /// <summary> extinction coefficient for photosynthetically active radiation </summary>
    exk_PAR: TExternV;
    /// <summary> leaf area index </summary>
    LAI: TExternV;
    /// <summary> Daily carbohydrate production (g/pl/d) </summary>
    CARBO: TExternV;

    /// <summary> Daily global radiation used for seasonal nitrogen-concentration changes and the photothermal quotients. </summary>
    GlobRad: TExternV;
    /// <summary> Leaf area index of each of the four canopy leaf layers, supplied by the leaf-area model. </summary>
    LAL: array [1 .. 4] of TExternV;
    /// <summary> Nitrogen concentration in percent of dry mass for each of the four leaf layers. </summary>
    NcLAL: array [1 .. 4] of TVar;
    /// <summary> Structural nitrogen amount per square metre of ground in each of the four leaf layers. </summary>
    NLeaf_struc: array [1 .. 4] of TVar;
    /// <summary> Photosynthetically active radiation incident on each leaf layer, supplied by the leaf-area model for nitrogen synthesis. </summary>
    PARi: array [1 .. 4] of TExternV;
    /// <summary> green leaf mass of layer </summary>
    MLAL: array [1 .. 4] of TExternV;

    /// <summary> Selects the minimum stem-weight calculation: fixed CWT3 structural floor or dynamic pothi reserve constraint. </summary>
    optRSWT: TOption;
    /// <summary> Controls drought effects on root-shoot and leaf-stem dry-matter partitioning. </summary>
    OptDroughtimpact: TOption;
    /// <summary> Controls nitrogen-deficiency effects on partitioning and redistribution of unmet nitrogen demand. </summary>
    OptNimpact: TOption;
    /// <summary> Selects the Ratjen or Rose dynamic potential harvest-index target for grain filling. </summary>
    OptHIcalcversion: TOption;

    /// <summary> average specific leaf area </summary>
    avSLA: TExternV;
    /// <summary> EC-Stage </summary>
    EC: TExternV;

    procedure setRootModel(AModel: TSimpleRootModDM);
    procedure createAll; override;
    procedure Init(var GlobMod: TMod); override;
    procedure CalcVars; override;
    procedure CalcRates; override;
    procedure Integrate; override;
    procedure CalcNNI;
    procedure CalcQ45;
    procedure CalcGPSM;
    procedure CalcGRFILL;
    procedure CalcNRates;
    procedure setNimpact;
    procedure CalcAllometricLeafStemPartitioning;
    procedure CalcRootDMandN;

  published
    Property Var_NUptakeRate: TVar read PlantNDemand_rate_limited_m2
      write PlantNDemand_rate_limited_m2;
    Property St_RTWT: TState read RTWT_pl write RTWT_pl;
    Property Var_GROLF: TVar read GROLF write GROLF;
    Property Var_AssiFlow: TVar read Assiflow write Assiflow;
    Property Ex_GlobRad: TExternV read GlobRad write GlobRad;
    property Ex_avSLA: TExternV Read avSLA Write avSLA;
    property Ex_PSIroot: TExternV Read PSIroot Write PSIroot;
    property Ex_SumMLAL: TExternV Read SumMLAL Write SumMLAL;
    property Ex_SumLAL: TExternV Read SumLAL Write SumLAL;
    property Ex_kPAR: TExternV Read kPAR Write kPAR;
    property Ex_Rad_Int: TExternV Read Rad_Int Write Rad_Int;
    property Ex_P5: TExternV Read P5 Write P5;
    property Ex_EC: TExternV read EC write EC;
    property Par_EC_LGend: TPar read EC_LGend write EC_LGend;
    Property Ex_ISTAGE: TExternV read ISTAGE write ISTAGE;
    Property St_LFWT: TState read LFWT_pl write LFWT_pl;
    Property Par_Plants: TPar read Plants write Plants;
    Property St_STMWT: TState read STMWT_pl write STMWT_pl;
    Property Var_GROSTM: TVar read GROSTM write GROSTM;
    property Par_FFineRoot0: TPar read fFineRoot0 write fFineRoot0;
    property Par_FFineRootDec: TPar read FFineRootDec write FFineRootDec;
    Property St_TempSum: TState read TEMPsum write TEMPsum;
    property opt_DroughtImpact: TDroughtImpact read fDroughtImpact
      write fDroughtImpact;
    property opt_NImpact: TNImpact read fNImpact write fNImpact;
    // Property St_DMFineRoot: TState read DMFineRoot write DMFineRoot;
    Property Ex_CARBO: TExternV read CARBO write CARBO;
    Property Ex_TEMPM: TExternV read TEMPM write TEMPM;
    Property Var_LFWT_m2: TVar read LFWT_m2 write LFWT_m2;
    Property Ex_exk_PAR: TExternV read exk_PAR write exk_PAR;
    Property DevelopmentModel: TDevelopment read fDevelopmentModel
      write setDevelopmentModel;
    Property DrymatterModel: THumeWheatDryMatter read fDrymatterModel
      write setDrymatterModel;
    Property LeafAreaModel: THumeWheatLeafArea read fLeafAreaModel
      write setLeafAreaModel;
    Property RootModel: TSimpleRootModDM read fRootModel write setRootModel;
    Property Var_LAIShoot: TVar read LAIShoot write LAIShoot;

  end;

procedure Register;

implementation

uses Math;

procedure THumeWheatPartitioning.setDevelopmentModel(AModel: TDevelopment);
begin
  fDevelopmentModel := AModel;
  EC.Search := false;
  EC.f_v := @DevelopmentModel.EC.fv;
  EC.Source := '[' + DevelopmentModel.Name + ']';
  ISTAGE.Search := false;
  ISTAGE.f_v := @DevelopmentModel.ISTAGE.fv;
  ISTAGE.Source := '[' + DevelopmentModel.Name + ']';
  XSTAGE.Search := false;
  XSTAGE.f_v := @DevelopmentModel.XSTAGE.fv;
  XSTAGE.Source := '[' + DevelopmentModel.Name + ']';
  // P5STAGE.Search := false;
  // P5STAGE.f_v := @DevelopmentModel.P5STAGE.fv;
  // P5STAGE.Source := '['+DevelopmentModel.Name+']';

  if LeafAreaModel is THumeWheatLeafArea then
  begin
    LeafAreaModel.EC.Search := false;
    LeafAreaModel.EC.setPointer(@DevelopmentModel.EC.fv);
    LeafAreaModel.EC.Source := '[' + DevelopmentModel.Name + ']';
    LeafAreaModel.ISTAGE.Search := false;
    LeafAreaModel.ISTAGE.setPointer(@DevelopmentModel.ISTAGE.fv);
    LeafAreaModel.ISTAGE.Source := '[' + DevelopmentModel.Name + ']';
    LeafAreaModel.P5.Search := false;
    LeafAreaModel.P5.setPointer(@DevelopmentModel.P5.fv);
    LeafAreaModel.P5.Source := '[' + DevelopmentModel.Name + ']';
    LeafAreaModel.Phint.Search := false;
    LeafAreaModel.Phint.setPointer(@DevelopmentModel.Phint.fv);
    LeafAreaModel.Phint.Source := '[' + DevelopmentModel.Name + ']';
    LeafAreaModel.TSumInc.Search := false;
    LeafAreaModel.TSumInc.setPointer(@DevelopmentModel.Teff.fv);
    LeafAreaModel.TSumInc.Source := '[' + DevelopmentModel.Name + ']';
  end;

end;

procedure THumeWheatPartitioning.setDrymatterModel(AModel: THumeWheatDryMatter);
begin
  fDrymatterModel := AModel;
  CARBO.Search := false;
  CARBO.f_v := @DrymatterModel.CARBO.fv;
  CARBO.Source := '[' + DrymatterModel.Name + ']';
  exk_PAR.Search := false;
  exk_PAR.f_v := @DrymatterModel.kPar_eff.fv;
  exk_PAR.Source := '[' + DrymatterModel.Name + ']';

  DrymatterModel.Plants.Search := false;
  DrymatterModel.Plants.setPointer(@Plants.fv);
  DrymatterModel.Plants.Source := '[' + Name + ']';
  DrymatterModel.NcLeaf.Search := false;
  DrymatterModel.NcLeaf.setPointer(@NcLeaf.fv);
  DrymatterModel.NcLeaf.Source := '[' + Name + ']';
  DrymatterModel.SLN.Search := false;
  DrymatterModel.SLN.setPointer(@SLN.fv);
  DrymatterModel.SLN.Source := '[' + Name + ']';

  if LeafAreaModel is THumeWheatLeafArea then
  begin
    LeafAreaModel.kPAR.Search := false;
    LeafAreaModel.kPAR.setPointer(@DrymatterModel.kPAR.fv);
    LeafAreaModel.kPAR.Source := '[' + DrymatterModel.Name + ']';
    LeafAreaModel.PAR.Search := false;
    LeafAreaModel.PAR.setPointer(@DrymatterModel.PAR.fv);
    LeafAreaModel.PAR.Source := '[' + DrymatterModel.Name + ']';
    DrymatterModel.LAI.Search := false;
    DrymatterModel.LAI.setPointer(@LeafAreaModel.LAI.fv);
    DrymatterModel.LAI.Source := '[' + LeafAreaModel.Name + ']';
  end;
end;

procedure THumeWheatPartitioning.setLeafAreaModel(AModel: THumeWheatLeafArea);
var
  i: Integer;
begin
  fLeafAreaModel := AModel;
  fdsen.Search := false;
  fdsen.f_v := @LeafAreaModel.fdsen.fv;
  fdsen.Source := '[' + LeafAreaModel.Name + ']';
  LAI.Search := false;
  LAI.f_v := @LeafAreaModel.LAI.fv;
  LAI.Source := '[' + LeafAreaModel.Name + ']';
  for i := 1 to 4 do
  begin
    LAL[i].Search := false;
    LAL[i].f_v := @LeafAreaModel.LAL[i].fv;
    LAL[i].Source := '[' + LeafAreaModel.Name + ']';
    MLAL[i].Search := false;
    MLAL[i].f_v := @LeafAreaModel.MLAL[i].fv;
    MLAL[i].Source := '[' + LeafAreaModel.Name + ']';
    PARi[i].Search := false;
    PARi[i].f_v := @LeafAreaModel.PARi[i].fv;
    PARi[i].Source := '[' + LeafAreaModel.Name + ']';
  end;
  potSLA.Search := false;
  potSLA.f_v := @LeafAreaModel.potSLA.fv;
  potSLA.Source := '[' + LeafAreaModel.Name + ']';
  SumLAL.Search := false;
  SumLAL.f_v := @LeafAreaModel.SumLAL.fv;
  SumLAL.Source := '[' + LeafAreaModel.Name + ']';
  SumMLAL.Search := false;
  SumMLAL.f_v := @LeafAreaModel.SumMLAL.fv;
  SumMLAL.Source := '[' + LeafAreaModel.Name + ']';
  LeafAreaModel.LFWT_m2.Search := false;
  LeafAreaModel.LFWT_m2.setPointer(@LFWT_m2.fv);
  LeafAreaModel.LFWT_m2.Source := '[' + Name + ']';
  LeafAreaModel.EC_LGend.Search := false;
  LeafAreaModel.EC_LGend.setPointer(@EC_LGend.fv);
  LeafAreaModel.EC_LGend.Source := '[' + Name + ']';
  LeafAreaModel.GROLF.Search := false;
  LeafAreaModel.GROLF.setPointer(@GROLF.fv);
  LeafAreaModel.GROLF.Source := '[' + Name + ']';
  LeafAreaModel.LFWT_pl.Search := false;
  LeafAreaModel.LFWT_pl.setPointer(@LFWT_pl.fv);
  LeafAreaModel.LFWT_pl.Source := '[' + Name + ']';
  for i := 1 to 4 do
  begin
    LeafAreaModel.NcLAL[i].Search := false;
    LeafAreaModel.NcLAL[i].setPointer(@NcLAL[i].fv);
    LeafAreaModel.NcLAL[i].Source := '[' + Name + ']';
  end;
  LeafAreaModel.Plants.Search := false;
  LeafAreaModel.Plants.setPointer(@Plants.fv);
  LeafAreaModel.Plants.Source := '[' + Name + ']';
  LeafAreaModel.SENL.Search := false;
  LeafAreaModel.SENL.setPointer(@SENL.fv);
  LeafAreaModel.SENL.Source := '[' + Name + ']';

  if DevelopmentModel is TDevelopment then
  begin
    LeafAreaModel.EC.Search := false;
    LeafAreaModel.EC.setPointer(@DevelopmentModel.EC.fv);
    LeafAreaModel.EC.Source := '[' + DevelopmentModel.Name + ']';
    LeafAreaModel.ISTAGE.Search := false;
    LeafAreaModel.ISTAGE.setPointer(@DevelopmentModel.ISTAGE.fv);
    LeafAreaModel.ISTAGE.Source := '[' + DevelopmentModel.Name + ']';
    LeafAreaModel.P5.Search := false;
    LeafAreaModel.P5.setPointer(@DevelopmentModel.P5.fv);
    LeafAreaModel.P5.Source := '[' + DevelopmentModel.Name + ']';
    LeafAreaModel.Phint.Search := false;
    LeafAreaModel.Phint.setPointer(@DevelopmentModel.Phint.fv);
    LeafAreaModel.Phint.Source := '[' + DevelopmentModel.Name + ']';
    LeafAreaModel.TSumInc.Search := false;
    LeafAreaModel.TSumInc.setPointer(@DevelopmentModel.Teff.fv);
    LeafAreaModel.TSumInc.Source := '[' + DevelopmentModel.Name + ']';
  end;

  if DrymatterModel is THumeWheatDryMatter then
  begin
    LeafAreaModel.kPAR.Search := false;
    LeafAreaModel.kPAR.setPointer(@DrymatterModel.kPAR.fv);
    LeafAreaModel.kPAR.Source := '[' + DrymatterModel.Name + ']';
    LeafAreaModel.PAR.Search := false;
    LeafAreaModel.PAR.setPointer(@DrymatterModel.PAR.fv);
    LeafAreaModel.PAR.Source := '[' + DrymatterModel.Name + ']';
    DrymatterModel.LAI.Search := false;
    DrymatterModel.LAI.setPointer(@LeafAreaModel.LAI.fv);
    DrymatterModel.LAI.Source := '[' + LeafAreaModel.Name + ']';
    // DrymatterModel.SumDTT5.Search := false;
    // DrymatterModel.SumDTT5.setPointer(@LeafAreaModel.SumDTT5.fv);
    // DrymatterModel.SumDTT5.Source := '['+LeafAreaModel.Name+']';
  end;
end;

procedure THumeWheatPartitioning.setRootModel(AModel: TSimpleRootModDM);
begin
  fRootModel := AModel;
  withRoots := true;
  OptWithRoots.Option := 'true';
  RootModel.DMFineRoot.Search := false;
  RootModel.DMFineRoot.setPointer(@DMFineRoot.fv);
  RootModel.DMFineRoot.Source := '[' + Name + ']';
  RootModel.DMroot_inc.Search := false;
  RootModel.DMroot_inc.setPointer(@DMFineRoot.c);
  RootModel.DMroot_inc.Source := '[' + Name + ']';
  RootModel.SowingDate := SowingDate;
end;

procedure THumeWheatPartitioning.SetLai(NewLAI: THumeNumEntity);

begin
  p_LAI := NewLAI;
end;

function THumeWheatPartitioning.GetLAI: THumeNumEntity;
begin
  result := LAIShoot;
end;

function THumeWheatPartitioning.GetCropHeight: THumeNumEntity;

begin
  result := CropHeight;
end;

procedure THumeWheatPartitioning.SetCropHeight(NewCropHeight: THumeNumEntity);

begin
  p_CropHeight := NewCropHeight;
end;

function THumeWheatPartitioning.getExtCoeffPAR: real;
begin
  result := exk_PAR.v;
end;

procedure THumeWheatPartitioning.createAll;

begin
  inherited createAll;
  SetEntityDeclarationClass(THumeWheatPartitioning);
  CreateAllVars;
  CreateAllStates;
  CreateAllExternV;
  CreateAllPars;
  CreateAllOptions;

end;

procedure THumeWheatPartitioning.CalcAllometricLeafStemPartitioning;

var
  fStem_, StemWeightEnd_m2

    : real;

begin
  if (EC.v < EC_LGend.v) and (LFWT_pl.v > 0) then
  begin
    // kf_d discribes the influence of psi-root to stem partitioning
    if (fDroughtImpact = DroughtImpact) then
      // linear increase of kf_d with increasing drought stress
      kf_d.v := max(1, 1 + (PSIroot.v - psi_crit.v) * psi_s.v)
      // kf_d := 1
    else
      kf_d.v := 1;
    if (fNImpact = NImpact) and (NNI.v > 0) then
      // linear increase of kf_n with increasing N stress
      kf_n.v := max(1, 1 + (NNIcrit.v - NNI.v) * NNIinc.v)
    else
      kf_n.v := 1;
    // stem fraction under non stressed condition from allometric leaf stem partitioning
    fStem_ := (1 - 1 / (1 + exp(h.v) * power(LFWT_m2.v, g.v - 1) * g.v));
    // adjustement of stem fraction due to drought and N stress
    fStem.v := min(1, fStem_ * max(kf_d.v, kf_n.v));
    // calculate stem and leaf weight rates of change
    // StemWeightEnd_m2 := exp(h.v)*power((LFWT_pl.v*Plants.v+LFWT_pl.c*Plants.v*GlobTime.c), g.v);

    STMWT_pl.c := Assiflow.v * fStem.v;
    // STMWT_pl.c := (StemWeightEnd_m2-STMWT_pl.v*Plants.v)/Plants.v;
    LFWT_pl.c := Assiflow.v - STMWT_pl.c;

  end
  else
  begin
    STMWT_pl.c := Assiflow.v;
    fStem.v := 1;
    LFWT_pl.c := 0.0;
  end;
  GROLF.v := LFWT_pl.c;
end;

procedure THumeWheatPartitioning.CalcRootDMandN;
begin

  // the fraction of assimilates allocated to fine roots is calculated from
  // a linear decrease of fine root mass with increasing temperature sum

  // Kage unpublished ....Ch. 10 Habil.
  FFineroot.v := max(0, (fFineRoot0.v - FFineRootDec.v * TEMPsum.v));

  // the fraction of assimilates allocated to the shoot therefor is

  PTF.v := min(1, 1 - FFineroot.v);

  // the fraction of assimilates allocated to the shoot is adjusted due to drought stress, i.e. it is decreased
  If (fDroughtImpact = DroughtImpact) and (ISTAGE.v < 5) then
    PTF.v := PTF.v - 0.1 * (1 - TransIntRatio.v);
  // to increase root mass under drough stress

  // to increase root mass under nitrogen shortage
  If (fNImpact = NImpact) and (ISTAGE.v < 5) then
    PTF.v := PTF.v - 0.1 * (1 - NNI.v);

  // after these adjustments of PTF the fraction of assimilates allocated to the fine roots is calculated again
  FFineroot.v := max(0, 1 - PTF.v);

  // calculation of nitrogen uptake of the fine roots
  if (TEMPsum.v < TTfRootN.v) and (EC.v <= 90) then
    NRoot_pl.c := (NShoot_pl.v * (fRootN_ini.v - (fRootN_ini.v - fRootN_min.v) *
      (TEMPsum.v / TTfRootN.v))) - NRoot_pl.v
  else
    NRoot_pl.c := 0;

  // N released from the roots (NRoot_pl.c < 0) is added to the mobile N in CalcNRates

  DMFineRoot.c := Assiflow.v * Plants.v * FFineroot.v; // per m2
  RTWT_pl.c := Assiflow.v * FFineroot.v; // per plant
  Assiflow.v := Assiflow.v - RTWT_pl.c; // substract root growth
end;

/// <summary> Calculates both empirical harvest-index targets and updates available stem reserves. </summary>
procedure THumeWheatPartitioning.CalcPotHI;

begin
  /// <summary> Potential harvest-index targets are defined only from EC 60 onward. </summary>
  if EC.v < 60 then
  begin
    potHI.v := 0;
    HI_Ratjen.v := 0;
    HI_Rose.v := 0;
    Translocation.v := 0;
    Translocation_pl.v := 0;
    RSWT.v := max(0, STMWT_m2.v - SWMIN_pl.v * Plants.v);
    Exit;
  end;

  /// <summary> Ratjen: potential harvest index from the radiation-to-temperature quotient. </summary>
  HI_Ratjen.v := QHI_INC.v * QHI.v + QHI_INT.v;

  /// <summary> Evaluate Rose throughout grain filling; retain the raw empirical estimate for diagnostics. </summary>
  Translocation.v := pintercept.v + pBioPostAnth.v * BioPostAnthesis.v +
    pBioPreAnth.v * BioPreAnthesis.v + pBioPreAnth2.v * sqr(BioPreAnthesis.v);
  if Plants.v > 0 then
    Translocation_pl.v := Translocation.v / Plants.v
  else
    Translocation_pl.v := 0;
  if (BioPreAnthesis.v + BioPostAnthesis.v) > 0 then
    HI_Rose.v := (BioPostAnthesis.v + Translocation.v) /
      (BioPreAnthesis.v + BioPostAnthesis.v)
  else
    HI_Rose.v := 0;

  /// <summary> Select the dynamic target used by both grain demand and stem reserve availability. </summary>
  if OptHIcalcversion.Option = 'rose' then
    potHI.v := max(0, min(1, HI_Rose.v))
  else
    potHI.v := HI_Ratjen.v;

  if (fRSWT = gf_pothi) and (EC.v >= 60) and (Plants.v > 0) then
    SWMIN_pl.v := max(swmin_min,
      (STMWT_m2.v - (TSDM_m2.v * potHI.v - GRNWT_m2.v)) / Plants.v);

  // RSWT: stem reserves during grain filling in g/m²
  RSWT.v := max(0, STMWT_m2.v - (SWMIN_pl.v * Plants.v));

end;

/// <summary> Calculates the QHI (Harvest Index) for the wheat partitioning. </summary>
procedure THumeWheatPartitioning.CalcQHI;
begin
  begin
    SumGRHI := GlobRad.v + SumGRHI;
    SumTempHI := TEMPM.v + SumTempHI;
    QHI.v := SumGRHI / SumTempHI;
  end;
end;

procedure THumeWheatPartitioning.TransferToSenescentPools;
begin
  begin
    Senwt_pl.c := STMWT_pl.v + LFWT_pl.v;
    LFWT_pl.c := -LFWT_pl.v;
    STMWT_pl.c := -STMWT_pl.v;
    // root N is not part of the straw and remains in NRoot_pl
    NSen_pl.c := NStoragepool_pl.v + NStem_pl.v + NLeaf_pl.v;
    NStem_pl.c := -NStem_pl.v;
    NLeaf_pl.c := -NLeaf_pl.v;
    NStoragepool_pl.c := -NStoragepool_pl.v;
    NSP_l.v := 0;
    NSP_S.v := 0;
    NLphot_pl.v := 0;
    NLStruc_pl.v := 0;
  end;
end;

procedure THumeWheatPartitioning.CalcSenescenceAndTranslocation;
var
  LeafLossRatio, StemLoss: real;

begin
  StemLoss := 0;
  LFWT_pl.c := max(-LFWT_pl.v, LFWT_pl.c - SENL.v);

  // to ensure allometric growth relations
  if (EC.v < 37) and (SENL.v > 0) then
  begin
    LeafLossRatio := SENL.v / LFWT_pl.v;
    StemLoss := min(LeafLossRatio * STMWT_pl.v, STMWT_pl.v + STMWT_pl.c);
    STMWT_pl.c := STMWT_pl.c - StemLoss;
  end;
  // correction of net change of leaf dry matter due to senescence
  DMTrans_pl.v := SENL.v * pDMTrans.v / 100;
  // translocatable fraction of DM change  g/(pl*d)
  Senwt_pl.c := SENL.v * (1 - pDMTrans.v / 100) + StemLoss;
  // non translocatable fraction of DM remains as dead leaves, together with the dead stems
  NLeaf_pl.c := NLeaf_pl.c - SENL.v * NcLeaf.v / 100;
end;

procedure THumeWheatPartitioning.CalcNStem;
var
  NearOptNCStem: Double;
begin
  // a near optimal N concentration in the stem is the dilution curve
  NearOptNCStem := 0.98 * (1 / (NcStem_a.v + NcStem_b.v * STMWT_m2.v));

  // Ncstem is initially set to a value of 4.01% N in DM

  if NcStemWinter.v >= NearOptNCStem then
  begin
    NoptStem.v := 1 / (NcStem_a.v + NcStem_b.v * STMWT_m2.v);
    NcStemWinter.c := 0;
  end
  else
  begin
    if DayOfYear.v < 150 then
      if TEMPM.v > 0 then
        NcStemWinter.c := (NcStemWinter.v - NcStemMin.v) * rgr_NcStemWinter.v *
          GlobRad.v * (1 - (NcStemWinter.v - NcStemMin.v) /
          (1 / (NcStem_a.v + NcStem_b.v * STMWT_m2.v) - NcStemMin.v));
    NoptStem.v := NcStemWinter.v;
  end;
  // structural N concentration as minimum
  NoptStem.v := max(NcStruc.v, NoptStem.v);
  NStem_pl.c := max(0, // 'dilution curve' will not reduce total N
    STMWT_pl.c * NoptStem.v / 100 + (NoptStem.v / 100 * STMWT_pl.v -
    NStem_pl.v));
end;

/// <summary> Initializes the states after emergence. </summary>
procedure THumeWheatPartitioning.InitStatesAfterEmergence;
begin
  begin
    // initialize leaf and stem weight
    LFWT_pl.v := iniLA.v / potSLA.v;

    // stem weight from allometric leaf stem partitioning, Leaf weight is calculated to DM per m2
    STMWT_pl.v := exp(g.v * ln(LFWT_pl.v * Plants.v) + h.v) / Plants.v;
    SEEDRV.v := Ini_SEEDRV.v;
    NLeaf_pl.v := LFWT_pl.v * Nc_optLeaf.v / 100;
    NStem_pl.v := STMWT_pl.v * NoptStem.v / 100;
    NShoot_pl.v := NStoragepool_pl.v + NLeaf_pl.v + NStem_pl.v + NGrain_pl.v;
    NRoot_pl.v := NShoot_pl.v * fRootN_ini.v;
  end;
end;

procedure THumeWheatPartitioning.CalcLeafNChange;
begin
  if EC.v >= ECcritNcLeaf.v then
  begin
    Nc_optLeaf.v := NcLeafVf1.v * LFWT_m2.v + NcLeafVf2.v;
    NcLeafWinter.c := 0;
  end
  else
  begin
    if DayOfYear.v < 150 then
      if TEMPM.v > 0 then
        // transitional phase between autumn and spring
        NcLeafWinter.c := (NcLeafWinter.v - NcLeafMin.v) * rgr_NcLeafWinter.v *
          GlobRad.v * (1 - (NcLeafWinter.v - NcLeafMin.v) /
          (NcLeafVf1.v * LFWT_m2.v + NcLeafVf2.v - NcLeafMin.v));
    Nc_optLeaf.v := NcLeafWinter.v;
  end;
  NLeaf_pl.c := LFWT_pl.c * Nc_optLeaf.v / 100 + Nc_optLeaf.v / 100 * LFWT_pl.v
    - NLeaf_pl.v;
end;

/// <summary> Calculates the change in seed reserve for the Hume Wheat Partitioning component. </summary>
procedure THumeWheatPartitioning.CalcSeedReserveChange;
begin
  if (ISTAGE.v < 2) and (SEEDRV.v > 0) then
  begin
    SEEDRV.c := -k_SEEDRV.v * SEEDRV.v;
    Assiflow.v := Assiflow.v - SEEDRV.c;
  end
  else
    // addition of seed reserves to assiflow
    SEEDRV.c := 0;
end;

procedure THumeWheatPartitioning.CreateAllOptions;
begin

  OptCreate('optRSWT', 'CWT3', optRSWT,
    'method for calculating the minimum stem weight available for grain filling');
  optRSWT.OptionList.Clear;
  optRSWT.OptionList.Add('pothi');
  optRSWT.OptionList.Add('CWT3');

  OptCreate('optDroughtimpact', 'DroughtImpact', OptDroughtimpact,
    'Option for inclusion of drought stress effects in leaf-stem partitioning');
  OptDroughtimpact.OptionList.Clear;
  OptDroughtimpact.OptionList.Add('DroughtImpact');
  OptDroughtimpact.OptionList.Add('NoDroughtImpact');

  OptCreate('optNimpact', 'NoNImpact', OptNimpact,
    'Option for inclusion of nitrogen deficiency effects in leaf-stem partitioning');
  OptNimpact.OptionList.Clear;
  OptNimpact.OptionList.Add('NImpact');
  OptNimpact.OptionList.Add('NoNImpact');

  OptCreate('optHIcalcversion', 'ratjen', OptHIcalcversion,
    'Method for the dynamic potential harvest index used during grain filling');
  OptHIcalcversion.OptionList.Clear;
  OptHIcalcversion.OptionList.Add('ratjen');
  OptHIcalcversion.OptionList.Add('rose');
  OptHIcalcversion.DocuWebLink :=
    'https://agronomykiel.github.io/HUME/Components/CERES%20Wheat/Documentation/THumeWheatPartitioning.html#potential-harvest-index'

end;

procedure THumeWheatPartitioning.CreateAllPars;
var
  i: Integer;
begin
  for i := 1 to 4 do
  begin
    // Lamina N distribution according to Bertheloot 2008 observed at LAI4
    if i = 1 then
      ParCreate('relLayerN_S' + IntToStr(i), '[-]', 0.0104, relLayerN_S[i],
        'slope parameter for relative N distribution in leaf layer ' +
        IntToStr(i));
    if i = 2 then
      ParCreate('relLayerN_S' + IntToStr(i), '[-]', 0.017, relLayerN_S[i],
        'slope parameter for relative N distribution in leaf layer ' +
        IntToStr(i));
    if i = 3 then
      ParCreate('relLayerN_S' + IntToStr(i), '[-]', -0.0071, relLayerN_S[i],
        'slope parameter for relative N distribution in leaf layer ' +
        IntToStr(i));
    if i = 1 then
      ParCreate('relLayerN_Int' + IntToStr(i), '[%]', 0.3305, relLayerN_int[i],
        'intercept parameter for relative N distribution in leaf layer ' +
        IntToStr(i));
    if i = 2 then
      ParCreate('relLayerN_Int' + IntToStr(i), '[%]', 0.2783, relLayerN_int[i],
        'intercept parameter for relative N distribution in leaf layer ' +
        IntToStr(i));
    if i = 3 then
      ParCreate('relLayerN_Int' + IntToStr(i), '[%]', 0.2292, relLayerN_int[i],
        'relative N distribution in leaf layer ' + IntToStr(i));
  end;
  ParCreate('maxNNI', '[-]', 1.5, maxNNI, 'maximum N nutrition index');
  ParCreate('pNdefAllo', '[-]', 0.63, pNdefAllo,
    'fraction of N defizit allocated to the stem');
  ParCreate('maxNRootRelease', '[d-1]', 0.1, maxNRootRelease,
    'maximum fraction of the releasable root N released per day due to an N deficit');
  ParCreate('k_SEEDRV', '[-]', 0.15, k_SEEDRV,
    'degradation rate of seed reserves during emergence and early growth');
  // mobilisation constant for seed reserves
  ParCreate('h', '[-]', -2.13, h,
    'parameter for allometric leaf/stem partitioning');
  // Meyer-Schatz DBU Endbericht
  ParCreate('g', '[-]', 1.46, g,
    'parameter for allometric leaf/stem partitioning');
  // Meyer-Schatz DBU Endbericht
  ParCreate('psi_s', '[1/pF]', 0.2956942, psi_s,
    'for calculation of kf (allometric leaf/stem partitioning) as function of drought stress');
  ParCreate('psi_crit', '[pF]', 2.24499, psi_crit,
    'for calculation of kf (allometric leaf/stem partitioning) as function of drought stress');
  ParCreate('NNIcrit', '[-]', 1.377, NNIcrit,
    'parameter for leaf stem partitioning under N limitation');
  ParCreate('NNIinc', '[-]', 0.595, NNIinc,
    'parameter for leaf stem partitioning under N limitation');
  ParCreate('Ini_SEEDRV', '[g/seed]', 0.05, Ini_SEEDRV, 'initial seed weight');
  ParCreate('rgr_NcLeafWinter', '[-]', 0.02, rgr_NcLeafWinter,
    'relative growth rate parameter of leaf N concentration in winter');
  ParCreate('rgr_NcStemWinter', '[-]', 0.02, rgr_NcStemWinter,
    'relative growth rate parameter of stem N concentration in winter');
  ParCreate('NcLeafVf1', '[%*m²/g]', -0.0061, NcLeafVf1,
    'Slope of optimum leaf N concentration per g leaf dry matter');
  // Based on data from 950506 N4
  ParCreate('NcLeafVf2', '[% DM]', 5.9543, NcLeafVf2,
    'Intercept of linear leaf N concentration function under optimum N supply');
  // Based on data from 950506 N4
  ParCreate('rgr_GrainN', '[-]', 0.005, rgr_GrainN);
  ParCreate('dECDP', '[°cd]', 250, dECDP,
    'duration of endosperm cell devision phase');
  ParCreate('RND', '[1/°cd]', 0.008, RND, 'rel. rate of phot. N degradation');
  ParCreate('RNS', '[1/°cd]', 0.0015, RNS, 'rel. rate of phot. N synthesis');
  ParCreate('QHI_INT', '[-]', 0.2786, QHI_INT,
    'Intercept of regression between QHI and HI for calculation of potHI');
  ParCreate('QHI_INC', '[-]', 0.196, QHI_INC,
    'Slope of regression between QHI and HI for calculation of potHI');
  ParCreate('ECcritNcLeaf', '[-]', 27, ECcritNcLeaf,
    'BBCH stage from which optimum leaf N concentration starts to decrease with leaf dry matter');
  ParCreate('iniGRNWT', '[mg/grain]', 3.5, iniGRNWT,
    'initial grain weight (CW 3)');
  ParCreate('iniLA', '[cm2/pl]', 5, iniLA, 'initial leaf area per plant');
  // ParCreate('GPSM_EXP', '[-]', 2.6233, GPSM_EXP,
  // 'parameter for calculation of GPSM see Diss Ratjen');
  ParCreate('k1', '[kg/kg]', 0.0018, K1, 'Michaelis-Menten cons. to mobile N');
  ParCreate('k2', '[J/(m2*s)]', 10, K2, 'Michaelis-Menten cons. to PARi');
  ParCreate('GM4', '[-]', 144.6, GM4,
    'adjustment of grain number per sqare meter');
  ParCreate('GM4_2', '[-]', 2.6233, GM4_2,
    'exponential adjustment of grain number per sqare meter');
  // ParCreate('piniGN', '[mg/1K grains]', 210, piniGN,
  // 'initial grain N of a single grain at the beginning of the endosperm cell division phase');
  // ParCreate('pRGFILL', '[-]', 0.00127, pRGFILL);
  ParCreate('EC_LGend', '[-]', 39, EC_LGend,
    'EC stage at which leaf growth ends');
  ParCreate('EC_LuxNend', '[-]', 39, EC_LuxNend,
    'EC stage at which the demand for luxury N ends');
  ParCreate('NcStemMin', '[%]', 4, NcStemMin,
    'minimum N concentration in stem');
  ParCreate('HImin', '[-]', 0.51, HImin);
  ParCreate('NcLeafMin', '[%]', 4.5, NcLeafMin);
  ParCreate('Plants', '[plants/m2]', 350, Plants);
  ParCreate('pDMTrans', '[%]', 25, pDMTrans);
  ParCreate('maxNcStem', '[%]', 7, maxNcStem,
    'maximum N concentration in stem');
  // Ratjen & Kage submitted 2015
  ParCreate('NcStem_a', '[-]', 0.1475, NcStem_a);
  // Based on data from 950506 N4
  ParCreate('NcStem_b', '[-]', 0.0011, NcStem_b);
  // Based on data from 950506 N4
  ParCreate('fFineRoot0', '[-]', 0.653, fFineRoot0,
    'fraction of assimilates allocated to fine roots at emergence');
  // Parameter from Kage's habilitation thesis, Chapter 10
  ParCreate('fFineRootDec', '[-]', 0.000501, FFineRootDec,
    'decrease of fraction of assimilates allocated to fine roots with increasing temperature sum');
  // Parameter from Kage's habilitation thesis, Chapter 10
  ParCreate('PsiSen1', '[pF]', 3.6, PsiSen1,
    'parameter for calculation of senescence due to drought stress');
  ParCreate('PsiSen12', '[1/pF]', 2.5, PsiSen2,
    'parameter for calculation of senescence due to drought stress');
  ParCreate('fRootN_ini', '[-]', 0.4, fRootN_ini,
    'fraction of N in roots at emergence');
  ParCreate('fRootN_min', '[-]', 0.1, fRootN_min,
    'minimum fraction of N in roots');
  ParCreate('TTfRootN', '[-]', 2000, TTfRootN,
    'Tsum at which fRootN_min is reached');
  ParCreate('maxNupTake', '[kgN/ha]', 6, maxNupTake,
    'parameter to avoid unrealistic high N uptake if maxNupTake is faulty');

  ParCreate('pintercept', '[-]', 33.989, pintercept,
    'intercept parameter for empirical HI approach according to Rose');
  ParCreate('pBioPostAnth', '[-]', -0.48536, pBioPostAnth,
    'slope parameter for biomass post anthesis effect on empirical HI approach according to Rose');
  ParCreate('pBioPreAnth', '[-]', 0.50254, pBioPreAnth,
    'slope parameter for biomass pre anthesis effect on empirical HI approach according to Rose');
  ParCreate('pBioPreAnth2', '[-]', -0.000046665, pBioPreAnth2,
    'quadratic parameter for biomass pre anthesis effect on empirical HI approach according to Rose');

end;

procedure THumeWheatPartitioning.CreateAllExternV;
var
  i: Integer;
begin
  ExternVCreate('avSLA', '[cm2/g]', statefield, avSLA,
    'Average Specific Leaf Area [cm2/g]');
  ExternVCreate('TransintRatio', '[-]', statefield, TransIntRatio,
    'Ratio of actual to potential transpiration+interception');
  ExternVCreate('GlobRad', '[W/m2]', statefield, GlobRad, 'Global radiation');
  ExternVCreate('P5', '[-]', statefield, P5,
    'Parameter for duration of grain filling phase, used for calculation of potHI');
  ExternVCreate('SumMLAL', '[cm2/m2]', statefield, SumMLAL,
    'sum of leaf area of all leaves');
  ExternVCreate('SumLAL', '[g N/m2]', statefield, SumLAL,
    'sum of green leaf mass of all leaves');
  ExternVCreate('kPAR', '[-]', statefield, kPAR,
    'extinction coefficient for photosynthetically active radiation');
  ExternVCreate('fdsen', '[-]', statefield, fdsen, 'fraction of senescence');
  ExternVCreate('PSIroot', '[pF]', statefield, PSIroot,
    'mean soil water tension of the rooted layers weighted by root length');
  ExternVCreate('potSLA', '[cm2/g]', statefield, potSLA,
    'potential Specific Leaf Area');
  ExternVCreate('EC', '[-]', statefield, EC, 'EC stage');
  ExternVCreate('ISTAGE', '[-]', statefield, ISTAGE,
    'integer development stage according to CERES-Wheat stages');
  ExternVCreate('XSTAGE', '[-]', statefield, XSTAGE,
    'floating point development stage according to CERES-Wheat stages');
  ExternVCreate('CARBO', '[g/Plant/day]', statefield, CARBO,
    'daily net carbohydrate supply for partitioning');
  ExternVCreate('TMPM', '[°C]', statefield, TEMPM,
    'Daily mean temperature in degree Celsius');
  ExternVCreate('DayOfYear', '[-]', statefield, DayOfYear);
  ExternVCreate('LAI', '[m2/m2]', statefield, LAI, 'Leaf Area Index');
  ExternVCreate('kpar_eff', '[-]', statefield, exk_PAR,
    'extinction coefficient for photosynthetically active radiation');
  // extinction coefficient for photosynthetically active radiation
  for i := 1 to 4 do
  begin
    // for leaf layers 1 to 4
    ExternVCreate('LAL_' + IntToStr(i), '[m2/m2]', statefield, LAL[i],
      'Leaf Area per leaf layer ' + IntToStr(i));
  end;
  for i := 1 to 4 do
  begin
    // for leaf layers 1 to 4
    ExternVCreate('PARi' + IntToStr(i), '[W/m2]', statefield, PARi[i],
      ' Photosynthetically active radiation at leaf layer ' + IntToStr(i));
  end;
  for i := 1 to 4 do
  begin
    // for leaf layers 1 to 4
    ExternVCreate('MLAL' + IntToStr(i), '[g/m2]', statefield, MLAL[i],
      'green leaf mass of layer ' + IntToStr(i));
  end;
end;

procedure THumeWheatPartitioning.CreateAllStates;
begin
  StateCreate('NStoragepool_pl', '[g N/plant]', 0, true, NStoragepool_pl,
    'Amount of nitrogen in storage pool per plant');
  StateCreate('NRoot_pl', '[g N/plant]', 0, true, NRoot_pl,
    'Root nitrogen amount per plant');
  // StateCreate('DMFineRoot', '[g/m2]', 0, true, DMFineRoot);
  StateCreate('CropHeight', '[m]', 0, true, CropHeight, 'Crop height');
  StateCreate('NUptake', '[kg/ha]', 0, true, NUptake, 'N uptake per hectare');
  StateCreate('NShoot_pl', '[g N/plant]', 0, true, NShoot_pl,
    'Nitrogen per plant');
  StateCreate('STMWT_pl', '[g DM/plant]', 0, true, STMWT_pl,
    'Stem dry weight per plant');
  StateCreate('NGrain_pl', '[g N/plant]', 0, true, NGrain_pl,
    'Grain nitrogen amount per plant');
  StateCreate('GRNWT_pl', '[g DM/plant]', 0, true, GRNWT_pl,
    'Grain dry weight per plant');
  StateCreate('potGrainN_pl', '[g N/plant]', 0, true, potGrainN_pl, 
  'Potential grain nitrogen amount per plant');
  StateCreate('LFWT_pl', '[g DM/plant]', 0, true, LFWT_pl,
    'Leaf dry weight per plant');
  StateCreate('TempSum', '[°Cd]', 0, true, TEMPsum, 'Temperature sum since sowing');
  StateCreate('RTWT_pl', '[g DM/plant]', 0, true, RTWT_pl,
    'Root dry weight per plant');
  StateCreate('SEEDRV', '[g DM/plant]', 0, true, SEEDRV,
    'Seed reserve dry weight per plant');
  StateCreate('NcLeafWinter', '[%]', 4.51, true, NcLeafWinter, 
  'Radiation-dependent winter leaf nitrogen concentration (%)');
  StateCreate('NcStemWinter', '[%]', 4.01, true, NcStemWinter, 
  'Radiation-dependent winter stem nitrogen concentration (%)');
  StateCreate('NLeaf_pl', '[g N/plant]', 0, true, NLeaf_pl,
    'Leaf nitrogen per plant');
  StateCreate('NStem_pl', '[g N/plant]', 0, true, NStem_pl,
    'Stem nitrogen per plant');
  StateCreate('Senwt_pl', '[g N/plant]', 0, true, Senwt_pl,
    'Senescing dry weight per plant');
  StateCreate('NSen_pl', '[g N/plant]', 0, true, NSen_pl,
    'Senescing nitrogen per plant');
end;

procedure THumeWheatPartitioning.CreateAllVars;
var
  i: Integer;
begin
  VarCreate('maxNShoot_m2', '[g N/m2]', 0, true, maxNShoot_m2,
    'maximum shoot N');
  VarCreate('GPPVAR', '[grains/plant]', 0, true, GPPVAR,
    'estimation of grains per plant');
  // VarCreate('NUptakeRate_pot', 'g m-2 d-1', 0, true, NUptakeRate_pot,
  // 'pot. N-Nup rate (g.m-2.d-1)');
  VarCreate('Ndef', '[g N/m2]', 0, true, Ndef, 'N deficiency');
  VarCreate('Ndef_pl', '[g N/plant]', 0, true, Ndef_pl,
    'N deficiency per plant');
  VarCreate('FFINEROOT', '[-]', 0, true, FFineroot,
    'fraction assimilates allocated to fine root growth');
  VarCreate('GROLF', '[g DM/plant/d]', 0, true, GROLF,
    'growth rate of leaf dry matter');
  VarCreate('Assiflow', '[g DM/plant/d]', 0, true, Assiflow,
    'assimilate flow for DM partitioning');
  VarCreate('NSP_l', '[kg N/ha]', 0, true, NSP_l, 'N storage pool leaf');
  VarCreate('NSP_s', '[kg N/ha]', 0, true, NSP_S, 'N storage pool stem');
  VarCreate('GROSTM', '[g/plant/d]', 0, true, GROSTM,
    'growth rate of stem dry matter');
  VarCreate('NcStraw', '[%]', 0, true, NcStraw, 'N concentration in straw');
  VarCreate('SENL', '[g/plant/d]', 0, true, SENL);
  VarCreate('LFWT_m2', '[g/m2]', 0, true, LFWT_m2, 'Leaf dry weight per m2');
  VarCreate('Leaf_Stem_WT_Ratio', '[-]', 0, true, Leaf_Stem_WT_Ratio,
    'Ratio of Leaf and Stem dry weight');
  VarCreate('Stem_Leaf_WT_Ratio', '[-]', 0, true, Stem_Leaf_WT_Ratio,
    'Ratio of Stem and Leaf dry weight');
  VarCreate('NSEN_m2', '[g N/m2]', 0, true, NSEN_m2,
    'Nitrogen in senescing plant parts per m2');
  VarCreate('NLeaf_m2', '[g N/m2]', 0, true, NLeaf_m2,
    'Nitrogen in senescing leaves per m2');
  VarCreate('NRoot_m2', '[g N/m2]', 0, true, NRoot_m2,
    'Nitrogen in roots per m2');
  VarCreate('relTM_L1', '[]', 0, true, relTM_L1);
  VarCreate('relTM_L2', '[]', 0, true, relTM_L2);
  VarCreate('relTM_L3', '[]', 0, true, relTM_L3);
  VarCreate('relTM_L4', '[]', 0, true, relTM_L4);
  VarCreate('relBF_L1', '[]', 0, true, relBF_L1);
  VarCreate('relBF_L2', '[]', 0, true, relBF_L2);
  VarCreate('relBF_L3', '[]', 0, true, relBF_L3);
  VarCreate('relBF_L4', '[]', 0, true, relBF_L4);
  VarCreate('NShoot_m2', '[g N/m2]', 0, true, NShoot_m2,
    'Nitrogen in shoot per m²');
  VarCreate('SLN', '[g N/m2 leaf]', 0, true, SLN,
    'over all specific leaf nitrogen');
  VarCreate('optSLN', '[g N/m2 leaf]', 0, true, optSLN,
    'SLN at Ncleaf = Nc_optLeaf');
  VarCreate('Ncmob', '[]', 0, true, Ncmob);
  VarCreate('TKM', '[g/kKernel]', 0, true, TKM, 'Thousand kernel mass');
  VarCreate('RGFILL', '[mg/Plant/day]', 0, true, RGFILL);
  VarCreate('R', '[-]', 0, true, R, 'Ratio mobileN /photN');
  VarCreate('potGROGRN', '[g/Plant/day]', 0, true, potGROGRN,
    'potential N growth in grains');
  VarCreate('RSWT', '[g/m2]', 0, true, RSWT,
    'stem reserves during grain filling');
  VarCreate('Q45', '[-]', 0, true, Q45, '');
  VarCreate('GROGRN', '[g/Plant/day]', 0, true, GROGRN, 'Actual daily growth of the grain');
  VarCreate('NcStem', '[%]', 0, true, NcStem, 'N concentration in stem');
  VarCreate('GRYD', '[dt/ha]', 0, true, GRYD, 'grain yield in dt/ha');
  VarCreate('GPSM', '[k/m2]', 0, true, GPSM, 'grains per square meter');
  VarCreate('NNI', '[-]', 0, true, NNI, 'Nitrogen Nutrition Index');
  VarCreate('NcLeaf', '[%]', 0, true, NcLeaf, 'N concentration in leaves');
  VarCreate('NcShoot', '[%]', 0, true, NcShoot, 'N concentration in shoot');
  VarCreate('NTrans_pl', '[g/plant]', 0, true, NTrans_pl,
    'translocated N per plant');
  VarCreate('NcLeaf_ECLGE', '', 0, true, NcLeaf_ECLGE,
    'leaf N concentration at the end of leaf growth');
  VarCreate('STMWT_m2', '[g/m2]', 0, true, STMWT_m2, 'Stem dry weight per m2');
  VarCreate('SWMIN_pl', '[g/pl]', 0, true, SWMIN_pl,
    'minimum stem dry weight per plant, used for translocation calculation and senescence');
  VarCreate('SENWT_m2', '[g/m2]', 0, true, SENWT_m2,
    'Senescing dry weight per m2');
  VarCreate('NDemand', '[kg/ha/d]', 0, true, NDemand,
    'Nitrogen demand per hectare');
  VarCreate('NStemstruc_pl', '[g/plant]', 0, true, NStemstruc_pl);
  VarCreate('NNI60', '[-]', 0, true, NNI60);
  VarCreate('TSDM_m2', '[g/m2]', 0, true, TSDM_m2,
    'Total shoot DM per m² (STMWT + LFWT + SENWT + GRNWT + DMTrans)');
  VarCreate('GRNWT_m2', '[g/m2]', 0, true, GRNWT_m2, 'Grain dry weight per m2');
  VarCreate('HI', '[-]', 0, true, HI, 'Harvest index');
  VarCreate('potHI', '[-]', 0, true, potHI,
    'selected dynamic potential harvest index (Ratjen or Rose)');
  VarCreate('NGrain_m2', '[g/m2]', 0, true, NGrain_m2,
    'Nitrogen in grains in g per m2');
  VarCreate('NcGrain', '[%]', 0, true, NcGrain, 'N concentration in grains');
  VarCreate('NDemand_pl', '[g/(pl*d)]', 0, true, NDemand_pl,
    'Nitrogen demand per plant');
  VarCreate('ProtGrain', '[%]', 0, true, ProtGrain,
    'Protein content in grains');
  VarCreate('KernelN', '[kg/ha]', 0, true, KernelN, 'Nitrogen in kernels');
  VarCreate('NHI', '[-]', 0, true, NHI, 'Nitrogen harvest index');
  VarCreate('NLStruc_pl', '[g/plant]', 0, true, NLStruc_pl);
  VarCreate('NcStem_ECLGE', '[g/plant]', 0, true, NcStem_ECLGE);
  // VarCreate('NupRate', '[g/m2]', 0, true, NUPRate, 'daily N-uptake rate');
  VarCreate('GN_NRate', '[g/plant]', 0, true, GN_NRate,
    'linear N uptake after endosperm cell division phase');
  VarCreate('NStem_m2', '[g/m2]', 0, true, NStem_m2, 'Nitrogen in stem per m2');
  VarCreate('NStoragepool_m2', '[g/m2]', 0, true, NStoragepool_m2,
    'Nitrogen in storage pool per m2');
  VarCreate('GPP', '[grains/plant]', 0, true, GPP, 'grains per plant');
  VarCreate('SUMDTTGF', '[°Cd]', 0, true, SUMDTTGF,
    'sum of thermal time since start of grainfilling');
  VarCreate('fStem', '[-]', 0, true, fStem, 'stem fraction of shoot DM');
  VarCreate('PTF', '[-]', 0, true, PTF,
    'Fraction of photosynthesis partitioned to above ground plant parts');
  VarCreate('Nc_optLeaf', '[%]', 0, true, Nc_optLeaf,
    'optimum leaf N concentration');
  VarCreate('NoptStem', '[%]', 0, true, NoptStem,
    'optimum stem N concentration');
  VarCreate('TOPWT_pl', '[g/plant]', 0, true, TOPWT_pl,
    'Shoot dry weight per plant ((LFWT + STMWT + SEEDRV + GRNWT)  )');
  VarCreate('TOPWT_m2', '[g/m2] ', 0, true, TOPWT_m2,
    'Shoot dry weight per m2');
  VarCreate('Nbal', '[g/plant] ', 0, true, Nbal,
    'N balance per plant (control variable)');
  VarCreate('QHI', '[MJ/°C]', 0, true, QHI,
    'Photo-Thermal-Ratio during grain filling');
  VarCreate('ActNUptake_m2', '[g/m2/d]', 0, true, ActNUptake_m2,
    'actual N uptake rate per m2');
  VarCreate('PlantNDemand_rate_limited_m2', '[g/m2/d]', 0, true,
    PlantNDemand_rate_limited_m2, 'pot. Plant N demand limited by maxNupTake');
  VarCreate('LAIShoot', '[m2/m2]', 0, true, LAIShoot,
    'Leaf Area Index of the shoot, excluding ear area index');
  VarCreate('actPlantNupTake_m2', '[g/m2/d]', 0, true, actPlantNupTake_m2,
    'actual plant N uptake rate');
  VarCreate('kf_d', '[-]', 1, false, kf_d,
    'adjustment factor for leaf/stem partioning under drought');
  VarCreate('kf_n', '[-]', 1, false, kf_n,
    'adjustment factor for leaf/stem partioning under N limitation');
  for i := 1 to 4 do
  begin
    // for leaf layers 1 to 4
    VarCreate('NcLAL__' + IntToStr(i), '[%]', 0, true, NcLAL[i],
      'N concentration in leaf layer ' + IntToStr(i));
  end;
  for i := 1 to 4 do
  begin
    // for leaf layers 1 to 4
    VarCreate('NphLeaf' + IntToStr(i), '[g N/m2]', 0, true, NphLeaf[i],
      'N uptake in leaf layer ' + IntToStr(i));
  end;
  for i := 1 to 4 do
  begin
    // for leaf layers 1 to 4
    VarCreate('NLeaf_Struc' + IntToStr(i), '[g/m2]', 0, true, NLeaf_struc[i],
      'structural N content in leaf layer ' + IntToStr(i));
  end;
  VarCreate('NLphot_pl', '[g N/plant]', 0, true, NLphot_pl,
    'N content in photosynthetically active leaves per plant');
  // ParCreate('piniGN', '[mg/1K grains]', 210, piniGN,
  VarCreate('piniGN', '[mg/1K grains]', 0, true, pINIGN,
    'initial grain N content');
  VarCreate('NcStruc', '[-]', 0, true, NcStruc,
    'structural N fraction of total N in plant');
  VarCreate('sumNLAL', '[g N/plant]', 0, true, sumNLAL,
    'sum of structural N in all leaf layers');
  VarCreate('DMTrans_pl', '[g DM/plant]', 0, true, DMTrans_pl,
    'translocated dry matter per plant');
  // no impact, just for labeling
  VarCreate('DaysEffGF', '[d]', 0, true, DaysEffGF,
    'days from BBCH65 unitil LAI=0');
  VarCreate('TSUMEffGF', '[C°]', 0, true, TSUMEffGF,
    'thermal time from BBCH65 unitil LAI=0');
  VarCreate('GlobRadSum', '[MJ]', 0, true, GlobRadSum,
    'sum of global radiation');
  VarCreate('QEffGF', '[MJ/C°]', 0, true, QEffGF,
    'Photo-Thermal-Ratio during BBCH65 until LAI=0');

  VarCreate('BioPreAnthesis', '[g DM/m2]', 0, true, BioPreAnthesis,
    'biomass per m2 at anthesis');
  VarCreate('BioPostAnthesis', '[g DM/m2]', 0, true, BioPostAnthesis,
    'net biomass accumulation per m2 since anthesis');
  VarCreate('HI_Rose', '[-]', 0, true, HI_Rose,
    'potential harvest index calculated with empirical approach according to Rose');
  VarCreate('HI_Ratjen', '[-]', 0, true, HI_Ratjen,
    'potential harvest index calculated with empirical approach according to Ratjen');
  VarCreate('Translocation', '[g DM/m2]', 0, true, Translocation,
    'amount of translocated dry matter per m2');
  VarCreate('Translocation_pl', '[g DM/plant]', 0, true, Translocation_pl,
    'amount of translocated dry matter per plant');

end;

/// <summary> Calculates the variables for the Hume Wheat Partitioning component. Execution is before rate calculations </summary>
procedure THumeWheatPartitioning.CalcVars;
begin
  inherited;
  If (ISTAGE.v < 5) then
    If (ISTAGE.v >= 1) and (LFWT_pl.v <= 0) and (EC.v < 20) then
      InitStatesAfterEmergence;

  STMWT_m2.v := STMWT_pl.v * Plants.v;
  SENWT_m2.v := Senwt_pl.v * Plants.v;
  NSEN_m2.v := NSen_pl.v * Plants.v;
  LFWT_m2.v := LFWT_pl.v * Plants.v;
  if (LFWT_m2.v <> 0) and (STMWT_m2.v <> 0) and (EC.v <= 65) then
  begin
    Leaf_Stem_WT_Ratio.v := LFWT_m2.v / STMWT_m2.v;
    Stem_Leaf_WT_Ratio.v := STMWT_m2.v / LFWT_m2.v;
  end
  else
  begin
    Leaf_Stem_WT_Ratio.v := 0;
    Stem_Leaf_WT_Ratio.v := 0;
  end;

  NShoot_pl.v := NLeaf_pl.v + NStem_pl.v + NStoragepool_pl.v + NGrain_pl.v;
  TOPWT_pl.v := LFWT_pl.v + STMWT_pl.v + SEEDRV.v + GRNWT_pl.v;
  NStoragepool_m2.v := NStoragepool_pl.v * Plants.v;
  NSEN_m2.v := NSen_pl.v * Plants.v;

  TOPWT_m2.v := TOPWT_pl.v * Plants.v;
  NShoot_m2.v := NShoot_pl.v * Plants.v;
  NLeaf_m2.v := NLeaf_pl.v * Plants.v;
  NRoot_m2.v := NRoot_pl.v * Plants.v;
  NStem_m2.v := NStem_pl.v * Plants.v;

  if LFWT_pl.v > 0 then
    NcLeaf.v := NLeaf_pl.v / LFWT_pl.v * 100
  else
    NcLeaf.v := 0; // aktuelle leaf N-concentration
  if (EC.v >= EC_LGend.v) and (NcLeaf_ECLGE.v = 0) then
    NcLeaf_ECLGE.v := NcLeaf.v;
  if STMWT_pl.v > 0 then
    NcStem.v := NStem_pl.v / STMWT_pl.v * 100
  else
    NcStem.v := 0;
  // actual Stem N-concentration
  if TOPWT_m2.v > 0 then
    NcShoot.v := NShoot_m2.v / TOPWT_m2.v * 100
  else
    NcShoot.v := 0;
  if GPSM.v > 0 then
  begin
    TKM.v := (GRNWT_pl.v * Plants.v) / GPSM.v * 1000;
    GRYD.v := ((GRNWT_pl.v * Plants.v) / 10) / 0.86; // 14% residual moisture
  end
  else
  begin
    TKM.v := 0;
    GRYD.v := 0;
  end;

  if LAI.v > 0 then
  begin
    SLN.v := NLeaf_m2.v / LAI.v;
    optSLN.v := ((Nc_optLeaf.v / 100) * LFWT_m2.v) / LAI.v
  end
  else
  begin
    SLN.v := 0;
    optSLN.v := 0;
  end;
  GRNWT_m2.v := GRNWT_pl.v * Plants.v;
  NGrain_m2.v := NGrain_pl.v * Plants.v;
  if (NShoot_m2.v + NSEN_m2.v) > 0 then
    NHI.v := NGrain_m2.v / (NShoot_m2.v + NSEN_m2.v)
  else
    NHI.v := 0;
  TSDM_m2.v := STMWT_m2.v + LFWT_m2.v + SENWT_m2.v + GRNWT_m2.v + DMTrans_pl.v
    * Plants.v;
  /// <summary> Use current grain and shoot totals, including the empty-crop case. </summary>
  if TSDM_m2.v > 0 then
    HI.v := GRNWT_m2.v / TSDM_m2.v
  else
    HI.v := 0;
  if (SENWT_m2.v > 0) then
    NcStraw.v := (NSen_pl.v / Senwt_pl.v) * 100
  else
    NcStraw.v := 0;
  if (GRNWT_pl.v > 0) then
  begin
    NcGrain.v := 100 * (NGrain_pl.v / GRNWT_pl.v);
    ProtGrain.v := NcGrain.v * 5.7;
    KernelN.v := NGrain_m2.v * 10; // kgN/ha
  end
  else
  begin
    NcGrain.v := 0;
    ProtGrain.v := 0;
    KernelN.v := 0;
  end;
  if SumMLAL.v > 0 then
  begin
    relTM_L1.v := MLAL[1].v / SumMLAL.v;
    relTM_L2.v := MLAL[2].v / SumMLAL.v;
    relTM_L3.v := MLAL[3].v / SumMLAL.v;
    relTM_L4.v := MLAL[4].v / SumMLAL.v;
  end
  else
  begin
    relTM_L1.v := 0;
    relTM_L2.v := 0;
    relTM_L3.v := 0;
    relTM_L4.v := 0;
  end;
  if SumLAL.v > 0 then
  begin
    relBF_L1.v := LAL[1].v / SumLAL.v;
    relBF_L2.v := LAL[2].v / SumLAL.v;
    relBF_L3.v := LAL[3].v / SumLAL.v;
    relBF_L4.v := LAL[4].v / SumLAL.v;
  end
  else
  begin
    relBF_L1.v := 0;
    relBF_L2.v := 0;
    relBF_L3.v := 0;
    relBF_L4.v := 0;
  end;

  NDemand.v := NDemand_pl.v * Plants.v * 10; // kg/ha

  if ((EC.v > 64) and (LAI.v > 0)) then
  begin
    // no impact, just for labeling
    DaysEffGF.v := DaysEffGF.v + 1;
    TSUMEffGF.v := TSUMEffGF.v + TEMPM.v;
    GlobRadSum.v := GlobRad.v;
    QEffGF.v := GlobRadSum.v / TSUMEffGF.v;
  end;

  /// <summary> Update the anthesis reference and the net biomass accumulation since anthesis. </summary>
  if EC.v <= 65 then
  begin
    BioPreAnthesis.v := TSDM_m2.v;
    BioPostAnthesis.v := 0;
  end
  else
    BioPostAnthesis.v := TSDM_m2.v - BioPreAnthesis.v;

end;

/// <summary> Clear conditional rates and flow diagnostics before the emergence gate. </summary>
procedure THumeWheatPartitioning.ResetRatesAndFlows;

var
 i : integer;
begin
  /// <summary> Reset rates and flow diagnostics even when the crop has not emerged. </summary>
  for i := 0 to StateStrList.Count - 1 do
    TState(StateStrList.Objects[i]).c := 0;  TEMPsum.c := 0;

  /// set selected variables to zero as well
  Assiflow.v := 0;
  DMTrans_pl.v := 0;
  GROLF.v := 0;
  GROGRN.v := 0;
  potGROGRN.v := 0;
  NDemand_pl.v := 0;
  NDemand.v := 0;
  PlantNDemand_rate_limited_m2.v := 0;
  Ndsen := 0;
end;

/// <summary> Prepare current remobilization and CARBO, then add seed-reserve mobilization before allocation. </summary>
procedure THumeWheatPartitioning.CalcAssimilateSupply;
begin
  /// <summary> Calculate today's remobilization before it enters today's assimilate flow. </summary>
  // Leaf mass that has already been transferred (maturity) cannot be lost again.
  SENL.v := max(0, min(SENL.v, LFWT_pl.v));
  DMTrans_pl.v := SENL.v * pDMTrans.v / 100;
  Assiflow.v := CARBO.v + DMTrans_pl.v; // daily assimilation + translocation  seed reserves are added later
  CalcSeedReserveChange;
end;

/// <summary> Capture the first positive stem mass from EC 37 as the fixed structural floor. </summary>
procedure THumeWheatPartitioning.CaptureStructuralStemMinimum;
begin
  /// <summary> Capture the fixed structural stem floor at the first positive stem mass from EC 37. </summary>
  if (EC.v >= 37) and (swmin_min <= 0) and (STMWT_pl.v > 0) then
  begin
    swmin_min := STMWT_pl.v;
    SWMIN_pl.v := swmin_min;
  end;
end;

/// <summary> Update QHI, the selected HI target and grain number before calculating grain growth. </summary>
procedure THumeWheatPartitioning.CalcGrainFillingRates;
begin
  // calc. of translocatable carbon fraction of the stem according to
  if (EC.v > 50) and (EC.v < 75) then
    CalcQHI;

  /// <summary> Both reserve options use the potential harvest index for logistic grain filling. </summary>
  CalcPotHI;

  /// <summary> The 45 day quotient is updated until flowering, before it is used for grain number. </summary>
  CalcQ45;
  if (GPSM.v <= 0) and (EC.v >= 40) then
    CalcGPSM;
  if (EC.v >= 40) and (EC.v < 90) then
    CalcGRFILL
  else
  begin
    GROGRN.v := 0;
    GRNWT_pl.c := 0;
  end;
end;

/// <summary> Adjust stem and senescent dry-matter rates using Ndsen after CalcNRates. </summary>
procedure THumeWheatPartitioning.CalcDroughtInducedStemSenescence;
var
  StemLoss: real;
begin
  // reduce also stem mass if drought induced leaf senescence occurs.
  StemLoss := DroughtInducedStemLoss(Ndsen);
  Senwt_pl.c := Senwt_pl.c + StemLoss;
  STMWT_pl.c := STMWT_pl.c - StemLoss;
end;

function THumeWheatPartitioning.DroughtInducedStemLoss
  (const SenescentLeafN: real): real;
var
  StressFactor: real;
begin
  result := 0.0;
  if (SenescentLeafN > 0) and (NStem_pl.v > 0) and (PSIroot.v > PsiSen1.v) then
  begin
    StressFactor := min(1.0, (PSIroot.v - PsiSen1.v) * PsiSen2.v);
    result := STMWT_pl.v * (SenescentLeafN / NStem_pl.v) * StressFactor;
    /// <remarks>Not more than the stem mass remaining after the other rates of this time step.</remarks>
    result := max(0.0, min(result, STMWT_pl.v + STMWT_pl.c));
  end;
end;

/// <summary> Calculate uncapped and capped soil N demand from final organ rates after all adjustments. </summary>
procedure THumeWheatPartitioning.CalcPlantNDemand;
begin
  /// <summary> Reconcile soil demand with the final rates, including maturity transfers. </summary>
  // N demand of the plant (net N uptake from soil)  g/(pl*d)
  NDemand_pl.v := max(NStem_pl.c + NLeaf_pl.c + NGrain_pl.c + NSen_pl.c +
    NStoragepool_pl.c + NRoot_pl.c, 0);
  // interface soil model
  // limited in order to avoid unrealistic high N-uptake rates
  PlantNDemand_rate_limited_m2.v := min(maxNupTake.v / 10, // X kgN/ha
    NDemand_pl.v * Plants.v); // theoretical demand

  NDemand.v := NDemand_pl.v * Plants.v * 10;
end;

procedure THumeWheatPartitioning.CalcRates;

begin
  ResetRatesAndFlows;
  LAIShoot.v := LAI.v;
  if GlobTime.v >= SowingDate.v then
  begin
    TEMPsum.c := max(TEMPM.v, 0); // rate of change of temperature sum
  end;

  /// <summary> All growth, senescence, grain filling, and N demand calculations require emergence. </summary>
  if ISTAGE.v >= 1 then
  begin
    CalcAssimilateSupply;
    CaptureStructuralStemMinimum;
    CalcRootDMandN;
    CalcAllometricLeafStemPartitioning;
    CalcLeafNChange;
    CalcNStem;
    CalcSenescenceAndTranslocation;
    CalcGrainFillingRates;
    CalcNRates;
    CalcDroughtInducedStemSenescence;
    // transfer of shoot N and C to senescent pool at the end of grain filling
    if (EC.v > 90) and (STMWT_pl.v > 0) then
      TransferToSenescentPools;

    CalcPlantNDemand;
  end;
end;

procedure THumeWheatPartitioning.setNimpact;
(*
  distribute N deficit to organs (leaf,stem), according to Ratjen & Kage 2015
  63% of the N-deficit is allocated to the stem fraction
*)
var
  // Ndef_pl, changed to TVar object hk
  Ndef_pl_, diff, NRoot_pl_c, Nleaf_pl_c, Nstem_pl_c, Ngrain_pl_c,
    NStoragepool_pl_c, Ndef_Stem_pl, Ndef_pl_shoot, Ndef_Leaf_pl, minNstem_pl,
    minNroot_pl, NRoot_lim, maxdNroot, maxdNStem, fL, fR: real;

  i: Integer;
begin
  if (Ndef.v > 0) then
  begin
    // Ndeficit per plant
    Ndef_pl.v := Ndef.v / Plants.v;
    Ndef_pl_ := Ndef_pl.v;

    // some internal copies of change rates
    NRoot_pl_c := NRoot_pl.c;
    Nleaf_pl_c := NLeaf_pl.c;
    Nstem_pl_c := NStem_pl.c;
    Ngrain_pl_c := NGrain_pl.c;
    NStoragepool_pl_c := NStoragepool_pl.c;

    // minimum N requirement for stem and root
    minNstem_pl := (STMWT_pl.v) * (NcStruc.v / 100);
    minNroot_pl := RTWT_pl.v * (NcStruc.v / 100);

    // maximum possible change rates
    maxdNroot := max(0, NRoot_pl.v - minNroot_pl);
    maxdNStem := max(0, NStem_pl.v - minNstem_pl);

    // fraction of root biomass to leaf + stem biomass
    if (NShoot_pl.v > 0) and ((STMWT_pl.v + LFWT_pl.v) > 0) then
      fR := RTWT_pl.v / (STMWT_pl.v + LFWT_pl.v)
    else
      fR := 0;

    /// <remarks>
    /// A root N gain is limited to the root share of the actual N uptake. Otherwise the
    /// shoot would supply the N which the roots need to reach their target ratio, e.g.
    /// after the end of the luxury N uptake. The reduction never exceeds the deficit,
    /// so that no other organ receives more N than it demands.
    /// </remarks>
    if NRoot_pl.c > 0 then
    begin
      NRoot_pl.c := min(NRoot_pl.c, max(NRoot_pl.c - Ndef_pl.v,
        max(0, NDemand_pl.v - Ndef_pl.v) * fR / (1 + fR)));
      Ndef_pl.v := Ndef_pl.v - (NRoot_pl_c - NRoot_pl.c);
    end;
    NRoot_lim := NRoot_pl.c;

    // N storage pool change from substracting the remaining Ndef from N storage pool
    NStoragepool_pl.c := max(-NStoragepool_pl.v, NStoragepool_pl.c - Ndef_pl.v);
    Ndef_pl.v := Ndef_pl.v - (NStoragepool_pl_c - NStoragepool_pl.c);

    // now subtract N def. of the root - (assuming proportionality to organs)
    // Ndeficit of the root is proportional to the fraction of root biomass to leaf + stem biomass
    // change rate of root N content is corrected for the Ndeficit fraction attributed to the root
    /// <remarks>
    /// The roots release at most the fraction maxNRootRelease of their N above the structural
    /// N per day, in addition to a release due to the falling target ratio of root N to
    /// shoot N. The stem and the leaves bear the remaining deficit.
    /// </remarks>
    NRoot_pl.c := max(-maxdNroot, max(min(0, NRoot_lim) - maxNRootRelease.v * maxdNroot,
      NRoot_pl.c - Ndef_pl.v * fR));

    // substracting the already allocated root def. from total def.
    Ndef_pl_shoot := Ndef_pl.v + (NRoot_pl.c - NRoot_lim);

    // Ndeficit of the stem is calculated from the parameter pNdefAllo.v (default 0.63) and the remaining Ndeficit is allocated to the leaf
    Ndef_Stem_pl := Ndef_pl_shoot * pNdefAllo.v;

    // Ndeficit of the leaf is calculated from the remaining Ndeficit after stem allocation
    Ndef_Leaf_pl := Ndef_pl_shoot - Ndef_Stem_pl;

    // grains (no negative N flow)
    // Change rate of grain N content is corrected for the Ndeficit fraction attributed to the grains
    if (NGrain_pl.c > 0) then
    begin
      NGrain_pl.c := min(Ngrain_pl_c,
        max(0, NGrain_pl.c - Ndef_Stem_pl * (NGrain_pl.v /
        (NStem_pl.v + NGrain_pl.v))));
      Ndef_Stem_pl := Ndef_Stem_pl + (NGrain_pl.c - Ngrain_pl_c);
    end;

    NStem_pl.c := max(-maxdNStem, Nstem_pl_c - Ndef_Stem_pl);
    Ndef_Stem_pl := Ndef_Stem_pl + (NStem_pl.c - Nstem_pl_c);
    // possible difference to the leaf fraction
    Ndef_Leaf_pl := Ndef_Leaf_pl + Ndef_Stem_pl;
    // Leaf
    NLeaf_pl.c := NLeaf_pl.c - Ndef_Leaf_pl;
    Ndef_Leaf_pl := Ndef_Leaf_pl + (NLeaf_pl.c - Nleaf_pl_c);
    // rel. change rate of leaf N
    if ((Nleaf_pl_c + NLeaf_pl.v) > 0) then
      fL := (NLeaf_pl.c + NLeaf_pl.v) / (Nleaf_pl_c + NLeaf_pl.v)
    else
      fL := 0;

    // allocate photosynthetic N in the leaf layers
    if (GPSM.v > 0) and (fL < 1) then
      for i := 1 to 4 do
      begin
        NphLeaf[i].v := NphLeaf[i].v * fL;
      end;
    Nbal.v := (NStem_pl.c + NLeaf_pl.c + NGrain_pl.c + NStoragepool_pl.c +
      NRoot_pl.c) - (Nstem_pl_c + Nleaf_pl_c + Ngrain_pl_c + NStoragepool_pl_c +
      NRoot_pl_c) + Ndef_pl_;

    // actual plant N uptake rate per m2
    actPlantNupTake_m2.v := max(NStem_pl.c + NLeaf_pl.c + NGrain_pl.c +
      NSen_pl.c + NStoragepool_pl.c + NRoot_pl.c, 0) * Plants.v;

    // total N uptake in kg/ha/d (10 is conversion factor from g/m2 to kg/ha)
    NUptake.c := actPlantNupTake_m2.v * 10;

  end
  else
  begin // not limited by soil
    actPlantNupTake_m2.v := PlantNDemand_rate_limited_m2.v;
    NUptake.c := actPlantNupTake_m2.v * 10;
  end;

end;

procedure THumeWheatPartitioning.CalcNRates;
(*
  N-translocation during grain filling phase:
  - leaf N fractions:
  - photosynthetic
  - structural
  - mobile
  - mobile N fraction is calculated for each individual layer
  - the amount of mobile N as well as leaf shading are controling synthesis or
  degeneration of photosynthetic leaf N (Thornley 1998, Bertheloot 2008)
  - N uptake to the grains only from mobile N pool
  - therefore a strong sink (grain N) lowers the N synthesis rate through
  - ratio of mobile to photosynthetic N pool in leaves (r) controls the N release
  of the stem
  - none structural N from senescent leaf tissue goes to the mobile N pool
  (except for N from drought accelerated leaf senescence)
*)
var
  i: Integer;
  LAI_, XSTAGE_, maxNStem: real;
  NLStrucOld, // structural leaf N of the previous step, g/plant
  LeafNRelease, // non structural N of senescent tissue of one layer, g/plant
  LayerNdsen, // part of LeafNRelease lost by drought induced senescence, g/plant
  LeafNDemand, // N demand of the green leaves, g/(plant*d)
  fPhot, // ratio of current to previous photosynthetic leaf N
  GrainNFromStem: real; // initial grain N taken from the stem, g/(plant*d)
begin
  // calculating nitrogen nutrition index (NNI)
  CalcNNI;
  Ndsen := 0;
  XSTAGE_ := max(5, XSTAGE.v);
  // needed for NcStruc (refers to grain filling phase)

  // calculating fraction of structural N according to Ceres Wheat
  NcStruc.v := 2.97 - 0.455 * XSTAGE_;

  // calculating structural N in the stem
  NStemstruc_pl.v := STMWT_pl.v * NcStruc.v / 100;
  // calculation of structural N per leaf layer
  NLStrucOld := NLStruc_pl.v;
  NLStruc_pl.v := 0;
  for i := 1 to 4 do
  begin
    if LFWT_pl.v + LFWT_pl.c > 0 then
    begin
      NLeaf_struc[i].v := MLAL[i].v * (NcStruc.v / 100);
      NLStruc_pl.v := NLStruc_pl.v + NLeaf_struc[i].v / Plants.v;
    end
    else
    begin
      NLeaf_struc[i].v := 0;
    end;
  end;

  // calculating structural N in m2
  NLStruc_m2 := NLStruc_pl.v * Plants.v;
  { ***calculating initial grain N***
    'piniGN' is the amount of N for a single grain at the begin of
    endosperm cell division phase (Bertheloot 2008)
  }
  GrainNFromStem := 0;
  if (EC.v > 50) and (potGrainN_pl.v <= 0) then
  // sliding N accumulation of initial grain N from BBHC 40 to 65
  begin
    // initial N concentration of grains is proportional to leaf N concentration
    if (pINIGN.v = 0) then
      pINIGN.v := NcLeaf.v * iniGRNWT.v * 10;
    NGrain_pl.c := pINIGN.v * (1 / 1E6) * GPPVAR.v *
      min(1, (EC.v - 50) / (65 - 50)) - NGrain_pl.v;
    // initial N comes from the stem fraction
    GrainNFromStem := NGrain_pl.c;
    if GPSM.v > 0 then
      potGrainN_pl.v := NGrain_pl.v;
  end;

  if GPSM.v <= 0 then
  begin // before grain filling
    // the none structural fraction of leaf N is translocatable
    NTrans_pl.v := max(0, (SENL.v * (NcLeaf.v - NcStruc.v) / 100));
    // N released from the roots is translocatable as well
    NTrans_pl.v := NTrans_pl.v + max(0, -NRoot_pl.c);
    (*
      - translocatable fraction of leaf N change  g/(pl*d)
      - in the next lines we are now loooking if there is some translocatable N
      left for the N storage pool
      first we substract N stem
    *)
    if (NStem_pl.c > 0) and (NTrans_pl.v + NStoragepool_pl.v > 0) then
      NTrans_pl.v := NTrans_pl.v - NStem_pl.c;
    // N translocation to stem growth
    if NStem_pl.c < 0 then // should normally not occure
      NTrans_pl.v := NTrans_pl.v - NStem_pl.c;
    // negative changes of N in stem is stored .... then Nleaf
    // The N of the senescent leaves is considered separately. A negative demand
    // is N released by the green leaves, used after the end of leaf growth.
    LeafNDemand := NLeaf_pl.c + SENL.v * NcLeaf.v / 100;
    if ((LeafNDemand > 0) and (NTrans_pl.v + NStoragepool_pl.v > 0)) or
      ((LeafNDemand < 0) and (EC.v >= EC_LGend.v)) then
      NTrans_pl.v := NTrans_pl.v - LeafNDemand;
    // N translocation to leaf growth
    // if the N demand for growth is larger than translocatable N + Storagepool
    // then all of the storagepool is used
    if NTrans_pl.v + NStoragepool_pl.v < 0 then
      NTrans_pl.v := -NStoragepool_pl.v;
    // if not all translocatable N is used for stem or leaf growth the remainder
    // is stored
    NStoragepool_pl.c := NTrans_pl.v;
    // The transfer to the grains is no release into the storage pool and is
    // therefore subtracted after the calculation of NTrans_pl.
    NStem_pl.c := NStem_pl.c - GrainNFromStem;
    // difine the initial amount of mobile N fraction for stem and leaf
    // (NSP_s; NSP_l) later needed for the calculation of stem N release
    // at grain filling
    if NLeaf_pl.v > 0 then
    begin
      NSP_l.v := NStoragepool_pl.v * (NLeaf_pl.v / (NStem_pl.v + NLeaf_pl.v));
      NSP_S.v := NStoragepool_pl.v - NSP_l.v;
    end
    else
    begin
      NSP_l.v := 0;
      NSP_S.v := 0;
    end;
    // leaf distrubution as a function of LAI
    LAI_ := max(2, min(6, LAI.v));
    // limiting to range of measuremants at anthesis
    // rain-out-shelter exp. HS 103 2010)
    for i := 1 to 4 do
    begin
      if (MLAL[i].v > 0) and (LFWT_m2.v > 0) then
      begin
        if (i < 4) then
          NphLeaf[i].v := (relLayerN_int[i].v + relLayerN_S[i].v * LAI_) *
            (NLeaf_m2.v - (LFWT_m2.v * NcStruc.v / 100))
        else
          NphLeaf[i].v := NLeaf_m2.v - NphLeaf[1].v - NphLeaf[2].v -
            NphLeaf[3].v - NLeaf_struc[1].v - NLeaf_struc[2].v - NLeaf_struc[3]
            .v - NLeaf_struc[4].v; // prevent rounding errors
      end
      else
        NphLeaf[i].v := 0;
    end;
    NLphot_pl.v := (NphLeaf[1].v + NphLeaf[2].v + NphLeaf[3].v + NphLeaf[4].v)
      / Plants.v;
  end
  else
  // ******** start of grain filling
  begin
    if GN_NRate.v = 0 then
    begin
      // first day: the pools were distributed before the N changes of the
      // previous step and are adapted to the current storage and leaf N
      if NLeaf_pl.v > 0 then
        NSP_l.v := NStoragepool_pl.v * (NLeaf_pl.v / (NStem_pl.v + NLeaf_pl.v))
      else
        NSP_l.v := 0;
      NSP_S.v := NStoragepool_pl.v - NSP_l.v;
      if NLphot_pl.v > 0 then
      begin
        fPhot := max(0, NLeaf_pl.v - NLStrucOld) / NLphot_pl.v;
        for i := 1 to 4 do
          NphLeaf[i].v := NphLeaf[i].v * fPhot;
        NLphot_pl.v := NLphot_pl.v * fPhot;
      end;
      // intermediate value: relative N accumulation during linear phase (per 10^6 grains and �Cd)
      GN_NRate.v := pINIGN.v * power(1 + rgr_GrainN.v, dECDP.v) * rgr_GrainN.v;
    end;
    // N released from the roots enters the mobile N of the stem
    NSP_S.v := NSP_S.v + max(0, -NRoot_pl.c);
    // Structural N that is neither in the green leaves nor in the senescent
    // tissue has been released by the falling structural N concentration.
    NSP_l.v := NSP_l.v + NLStrucOld - NLStruc_pl.v - SENL.v * NcStruc.v / 100;
    // The stem pool covers a deficit of the mobile leaf N.
    if NSP_l.v < 0 then
    begin
      NSP_S.v := max(0, NSP_S.v + NSP_l.v);
      NSP_l.v := 0;
    end;
    // adjustment of the leaf N for each layer by subtracting senescent leaf N
    for i := 1 to 4 do
    begin
      if (NLeaf_struc[i].v > 0) and (NcLAL[i].v > 0) then
      begin
        nc_ := (NphLeaf[i].v + NLeaf_struc[i].v) / MLAL[i].v * 100;
        // when the leaf mass of the layer is shrunken, the N concentration has changed
        if nc_ > NcLAL[i].v then
        begin
          Np2 := (MLAL[i].v * NcLAL[i].v) / 100;
          // the fraction of leaf tissue died by drought stress (fdsen= dsen/plar)
          // will not release N to the mobile N-pool
          LeafNRelease := (NphLeaf[i].v - (Np2 - NLeaf_struc[i].v)) / Plants.v;
          LayerNdsen := LeafNRelease * fdsen.v;
          Ndsen := Ndsen + LayerNdsen;
          NSP_l.v := NSP_l.v + LeafNRelease - LayerNdsen;
          // already released, must not be counted again in dNSP_l
          NLphot_pl.v := NLphot_pl.v - LeafNRelease;
          NphLeaf[i].v := Np2 - NLeaf_struc[i].v;
        end;
      end;
    end;
    // N uptake of the grains
    if potGrainN_pl.v > 0 then
    begin
      // exponential N accumulation until linear rate is achieved
      potGrainN_pl.c := (pINIGN.v * GPP.v * power(1 + rgr_GrainN.v,
        min(dECDP.v, SUMDTTGF.v)) * (1 / 1E6)) + // exponential uptake
        (GN_NRate.v * GPP.v * max(0, SUMDTTGF.v - dECDP.v) * (1 / 1E6)) -
      // linear uptake
        potGrainN_pl.v;
      // N accumulation during grain filling phase is limited by mobile N supply
      if EC.v < 90 then
        NGrain_pl.c := min((NSP_S.v + NSP_l.v), potGrainN_pl.c)
      else
        NGrain_pl.c := 0;
      // update of mobile N pools..
      if NGrain_pl.c > 0 then
      begin
        dNSP_s := max(-NSP_S.v, -NGrain_pl.c);
        // N translocation from stem first
        dNSP_l := max(-NSP_l.v, -(NGrain_pl.c + dNSP_s));
        NSP_l.v := max(0, NSP_l.v + dNSP_l);
        NSP_S.v := max(0, NSP_S.v + dNSP_s);
      end;
    end
    else
    begin
      potGrainN_pl.c := 0;
      NGrain_pl.c := 0;
    end;
    // calulating rate for photosynthetic N synthesis and degeneration for each leaf layer
    if (STMWT_pl.v + LFWT_pl.v) > 0 then
      Ncmob.v := (NSP_l.v + NSP_S.v) / (STMWT_pl.v + LFWT_pl.v)
    else
      Ncmob.v := 0;
    for i := 1 to 4 do // four leaf layers
    begin
      NDeg := (NphLeaf[i].v / 1000) * RND.v; // g->kg
      NSyn := RNS.v * (MLAL[i].v / 1000) * (Ncmob.v / (Ncmob.v + K1.v)) *
        (PARi[i].v / (PARi[i].v + K2.v));
      Nph_c := min(NphLeaf[i].v * 0.05, (NSyn - NDeg) * TEMPM.v * 1E3);
      if ((LFWT_pl.v + LFWT_pl.c) > 0) then
        NphLeaf[i].v :=
          max(0, min(MLAL[i].v * (NcLeafVf2.v / 100) - NLeaf_struc[i].v,
          NphLeaf[i].v + Nph_c))
      else
        NphLeaf[i].v := 0;
    end;
    // updating leaf N translocation
    dNSP_l := NLphot_pl.v - (NphLeaf[1].v + NphLeaf[2].v + NphLeaf[3].v +
      NphLeaf[4].v) / Plants.v;
    NSP_l.v := max(0, NSP_l.v + dNSP_l);
    NLphot_pl.v := (NphLeaf[1].v + NphLeaf[2].v + NphLeaf[3].v + NphLeaf[4].v)
      / Plants.v;
    NLeaf_pl.c := NLphot_pl.v + NLStruc_pl.v - NLeaf_pl.v;
    if (NLphot_pl.v > 0) and (NStem_pl.v - NStemstruc_pl.v > 0) then
      R.v := NSP_l.v / NLphot_pl.v // r= mob/ph
    else
      R.v := 0;
    // calculate the mobile fraction of stem N
    if NLphot_pl.v > 0 then
    begin
      dNSP_s := max(0, min(NStem_pl.v - NStemstruc_pl.v,
        max(0, (NStem_pl.v - NStemstruc_pl.v) * R.v - NSP_S.v)));
      NStem_pl.c := -dNSP_s;
    end
    else
    begin
      // transfer all mobile stem N to the storagepool
      // if leaves are total senescent
      dNSP_s := max(0, (NStem_pl.v - NStemstruc_pl.v));
      NStem_pl.c := -dNSP_s;
    end;
    NSP_S.v := max(0, NSP_S.v + dNSP_s);
    // updating change of mobile fraction
    NStoragepool_pl.c := max(-NStoragepool_pl.v, (NSP_S.v + NSP_l.v) -
      NStoragepool_pl.v);
  end; // ********
  // updating N concentration of the layers
  sumNLAL.v := 0;
  for i := 1 to 4 do
  begin
    if MLAL[i].v > 0 then
    begin
      NcLAL[i].v := ((NphLeaf[i].v + NLeaf_struc[i].v) / MLAL[i].v) * 100;
      sumNLAL.v := sumNLAL.v + NphLeaf[i].v + NLeaf_struc[i].v;
    end
    else
      NcLAL[i].v := 0;
  end;
  // calculation of senescent N pool (straw fraction)
  NSen_pl.c := SENL.v * (NcStruc.v / 100) + Ndsen;
  // transfer senescent stem N to the senescent pool
  if (NStem_pl.v > 0) and (STMWT_pl.v = 0) then
  begin
    NStem_pl.c := -NStem_pl.v;
    NSen_pl.c := NSen_pl.c + NStem_pl.v;
  end;
  // partitioning of luxury N uptake, at most until the start of grain filling
  if (NShoot_m2.v < maxNShoot_m2.v) and (EC.v < EC_LuxNend.v) and
    (GPSM.v <= 0) then
  begin
    maxNStem := (STMWT_pl.v * maxNcStem.v / 100);
    NStem_pl.c := NStem_pl.c + min(maxNStem - NStem_pl.v - NStem_pl.c,
      ((maxNShoot_m2.v - NShoot_m2.v) * pNdefAllo.v) / Plants.v);
    NLeaf_pl.c := NLeaf_pl.c + ((maxNShoot_m2.v - (NShoot_pl.v * Plants.v)) *
      (1 - pNdefAllo.v)) / Plants.v;
  end;
  if ((LAI.v / 5 + 0.05) - CropHeight.v > 0) then
    CropHeight.c := LAI.v / 5 + 0.05 - CropHeight.v
  else // first proxy for crop height
    CropHeight.c := 0;

end;

procedure THumeWheatPartitioning.Integrate;

begin
  /// <summary> Uptake and deficit diagnostics describe this timestep only. </summary>
  Ndef.v := 0;
  Ndef_pl.v := 0;
  Nbal.v := 0;
  ActNUptake_m2.v := 0;
  actPlantNupTake_m2.v := 0;
  NUptake.c := 0;
  if (SoilNitrogenMod <> nil) and (SoilNitrogenMod is TSoilNitrogenUp) then
  begin
    ActNUptake_m2.v := TSoilNitrogenUp(SoilNitrogenMod).ActNUptake.v / 10;
    if (ActNUptake_m2.v < (NDemand_pl.v * Plants.v)) and (fNImpact = NImpact)
      and (EC.v < 90) then
    begin
      Ndef.v := (NDemand_pl.v * Plants.v) - ActNUptake_m2.v; // kg/ha -> g/m2
      setNimpact
    end
    else
    begin
      NUptake.c := PlantNDemand_rate_limited_m2.v * 10; // g/m2  -> kg/ha
      actPlantNupTake_m2.v := NUptake.c / 10;
      Nbal.v := 0;
    end;
  end;

  inherited Integrate;

  if (EC.v >= 99) and (not harvested) then
  begin
    C_Residues.v := (TOPWT_m2.v + DMFineRoot.v) * 0.45;
    // TOPTWT_m2.v := 0.0;
    // DMFineRoot.v := 0.0;
    N_Residues.v := NSEN_m2.v;
    // NShoot_m2.v := 0.0;

    DoHarvest := true;
  end;

  N_Residues.v := NRoot_m2.v + NStem_m2.v + NLeaf_m2.v + NSEN_m2.v;
  // dneukam: added on 2021-10-26
  C_Residues.v := (DMFineRoot.v + STMWT_m2.v + LFWT_m2.v + SENWT_m2.v) * 0.45;

end;

/// <summary> <summary> </summary>
/// <summary> Initializes the THumeWheatPartitioning module. </summary>
/// <summary> </summary> </summary>
/// <summary> <param name="GlobMod">The TMod object representing the global module.</param> </summary>
procedure THumeWheatPartitioning.Init(var GlobMod: TMod);
var
  i: Integer;
begin
  inherited Init(GlobMod);
  SumGRHI := 0;
  SumTempHI := 0;
  SWMIN_pl.v := 0;
  swmin_min := 0;
  FInitialRHI := 0;
  FInitialRHISet := false;
  if OptDroughtimpact.Option = 'nodroughtimpact' then
    fDroughtImpact := NoDroughtImpact
  else
    fDroughtImpact := DroughtImpact;

  if OptNimpact.Option = 'nonimpact' then
    fNImpact := NoNImpact
  else
    fNImpact := NImpact;

  if optRSWT.Option = 'cwt3' then
    fRSWT := gf_cwt3
  else
    fRSWT := gf_pothi;

  dNSP_l := 0;
  dNSP_s := 0;
  NLStruc_m2 := 0;
  Ndsen := 0;
  // ProzN := 0;
  // critN := 0;
  Nph_c := 0;
  NDeg := 0;
  NSyn := 0;
  nc_ := 0;
  Np2 := 0;
  for i := 45 downto 1 do
  begin
    PAR_arr[i] := 0;
    MTEMP_arr[i] := 0;
  end;

  BioPreAnthesis.v := 0.0;
  BioPostAnthesis.v := 0.0;
  HI_Ratjen.v := 0;
  HI_Rose.v := 0;
  potHI.v := 0;
  Translocation.v := 0;
  Translocation_pl.v := 0;

end;

/// <summary> <summary> </summary>
/// <summary> Calculates the GRFILL (Grain Fill) for the THumeWheatPartitioning class. </summary>
/// <summary> </summary> </summary>
procedure THumeWheatPartitioning.CalcGRFILL;
var
  RHI_ini, // initial relative HI, i.e. HI/potHI at the start of grain filling
  r_RHI, // intrinsic rate of logistic RHI increase
  K_RHI, // maximum value of the logistic grain filling, simplified to 1
  b_RHI, // b value of the logistic grain filling
  Xmid, // inflection point at end of endosperm phase
  Xm, // unscaled P5 parameter, grain filling duration in degree days
  TargetBiomass_pl, LogisticNow, LogisticEnd, LogisticSpan, RHI
  // relative harvest index
    : real;

begin
  potGROGRN.v := 0;
  GROGRN.v := 0;
  GRNWT_pl.c := 0;
  // ***calculating initial grain weight ***
  if (EC.v > 40) and (GPSM.v <= 0) then
  // sliding N and C accumulation of initial grain N & C from EC 40 to 65
  begin
    GRNWT_pl.c := (iniGRNWT.v / 1000) * GPPVAR.v *
      min(1, (EC.v - 40) / (65 - 40)) - GRNWT_pl.v;
    // initial weight comes from the stem fraction
    STMWT_pl.c := STMWT_pl.c - GRNWT_pl.c;

  end
  else
  begin
    if GPSM.v > 0 then
    begin
      SUMDTTGF.v := SUMDTTGF.v + max(0, TEMPM.v);
      /// <summary> A nonpositive target or missing biomass cannot support logistic grain filling. </summary>
      if (potHI.v <= 0) or (TOPWT_pl.v <= 0) or (dECDP.v <= 0) or (GPP.v <= 0)
        or (iniGRNWT.v <= 0) then
        Exit;
      // logistic grain filling; side condition: at the end of grain filling
      Xm := (P5.v + 21.5) / 0.05;
      // unscaled P5 parameter (length of grain filling in degree days)
      if Xm <= 0 then
        Exit;
      // dECDP: Duration of endosperm cell devision phase
      Xmid := dECDP.v; // inflection point at end of endosperm phase
      TargetBiomass_pl := TOPWT_pl.v + Senwt_pl.v;
      if TargetBiomass_pl <= 0 then
        Exit;
      /// <summary> Anchor the curve to actual grain mass at the transition, using the grain-demand biomass basis. </summary>
      if not FInitialRHISet then
      begin
        /// <summary> A small positive floor avoids a logarithm of zero for an empty initial grain pool. </summary>
        FInitialRHI :=
          max(1E-12, min(1, GRNWT_pl.v / (TargetBiomass_pl * potHI.v)));
        FInitialRHISet := true;
      end;
      RHI_ini := FInitialRHI;
      /// <summary> Normalize the logistic curve to its initial fraction at zero and exactly one at Xm. </summary>
      if (RHI_ini >= 1) or (SUMDTTGF.v >= Xm) then
        RHI := 1
      else if SUMDTTGF.v <= 0 then
        RHI := RHI_ini
      else
      begin
        r_RHI := ln(1 / RHI_ini - 1) / Xmid;
        K_RHI := 1;
        b_RHI := (K_RHI - RHI_ini) / RHI_ini;
        LogisticNow := K_RHI /
          (1 + b_RHI * exp(max(-700, min(700, -r_RHI * SUMDTTGF.v))));
        LogisticEnd := K_RHI /
          (1 + b_RHI * exp(max(-700, min(700, -r_RHI * Xm))));
        LogisticSpan := LogisticEnd - RHI_ini;
        /// <summary> At an initial fraction of one half the logistic is constant; use its linear limit. </summary>
        if abs(LogisticSpan) < 1E-10 then
          RHI := RHI_ini + (1 - RHI_ini) * SUMDTTGF.v / Xm
        else
          RHI := RHI_ini + (1 - RHI_ini) * (LogisticNow - RHI_ini) /
            LogisticSpan;
        RHI := max(RHI_ini, min(1, RHI));
      end;

      // potential grain growth is calculated TOPWT per plant + senescent weight
      // times the potential HI and acutal relative HI minus the actual grain weight per plant
      potGROGRN.v := TargetBiomass_pl * potHI.v * RHI - GRNWT_pl.v;

      // actual grain growth is limited by the potential (sink limited) grain growth and
      // the source limitation calculated from the difference of actual to minimum stem weigth
      GROGRN.v := max(0, min(potGROGRN.v, STMWT_pl.v - SWMIN_pl.v));
      STMWT_pl.c := STMWT_pl.c - GROGRN.v;
      // substract grain weight change from stem weight change
      GRNWT_pl.c := GROGRN.v;
      // grain weight change from grain growth variable GROGRN
    end;
  end;
end;

/// <summary> <summary> </summary>
/// <summary> Calculates the value of Q45, i.e. the radiation/thermal quotient 45 days. </summary>
/// <summary> </summary> </summary>
procedure THumeWheatPartitioning.CalcQ45;
var
  i: Integer;
  SUMPAR, // sum of PAR values over 45 days before flowering
  SUMMTEMP // sum of mean temperature values over 45 days before flowering
    : real;
begin
  if (EC.v >= 20) and (EC.v < 60) then
  begin
    // move the values of the arrays one position down
    for i := 44 downto 1 do
    begin
      PAR_arr[i + 1] := PAR_arr[i];
      MTEMP_arr[i + 1] := MTEMP_arr[i];
    end;
    // add the current values to the top of the arrays
    PAR_arr[1] := GlobRad.v * 0.48;
    MTEMP_arr[1] := max(0, TEMPM.v);

    // calculate the sum of the values in the arrays
    SUMPAR := 0;
    SUMMTEMP := 0;
    for i := 1 to 45 do
    begin
      SUMPAR := SUMPAR + PAR_arr[i];
      SUMMTEMP := SUMMTEMP + MTEMP_arr[i];
    end;

    // calculate Q45
    if SUMMTEMP > 0 then
      Q45.v := SUMPAR / SUMMTEMP
    else
      Q45.v := 0;
  end;
end;

/// <summary> Calculates the Normalized Nitrogen Index (NNI) for wheat partitioning. </summary>
procedure THumeWheatPartitioning.CalcNNI;
var
  cNmax, critN, PercN: real;
begin
  if (TSDM_m2.v > 0) and ((NShoot_m2.v + NSEN_m2.v) > 0) then
  begin
    if (TSDM_m2.v / 100 < 1.55) then
      critN := 4.4
    else
      // criticial N concentration according to Justes et al. (1994)  https://doi.org/10.1006/anbo.1994.1133
      critN := 5.35 * power(TSDM_m2.v / 100, -0.442);

    // actual N concentration in the shoot
    PercN := ((NShoot_m2.v + NSEN_m2.v) / TSDM_m2.v) * 100;
    // calculation of the NNI
    NNI.v := max(0, PercN / critN);

    // at the beginning of flowering NNI is stored
    if (EC.v >= 60) and (NNI60.v <= 0) then
      NNI60.v := NNI.v;
    cNmax := critN * maxNNI.v;
    if (EC.v < EC_LuxNend.v) then
      maxNShoot_m2.v := (cNmax / 100) * TSDM_m2.v;
  end;
end;

/// <summary> Calculates the grain per square meter (GPSM). </summary>
procedure THumeWheatPartitioning.CalcGPSM;
begin
  // first estimation of grains per plant for calculating initial value of grain N
  if (EC.v >= 40) and (NNI60.v <= 0) then
    if ln(TOPWT_m2.v * Q45.v) > 0 then // no negative values allowed to
      GPPVAR.v := (GM4.v * power(ln(TOPWT_m2.v * Q45.v), GM4_2.v)) / Plants.v
    else
      GPPVAR.v := 10;
  if (GPSM.v <= 0) and (EC.v >= 65) then
  begin
    // according to Ratjen et al. 2012 (Field Crops Research, 133:167-175.)
    GPSM.v := (GM4.v * power(ln(TOPWT_m2.v * min(1, NNI60.v) * Q45.v),
      GM4_2.v));
    GPP.v := GPSM.v / Plants.v;
    GPPVAR.v := GPP.v;
  end;

end;

function THumeWheatPartitioning.GetWLD(Index: Integer): THumeNumEntity;
begin
  if withRoots and (RootModel <> nil) then
    result := RootModel.WLD_Arr[Index];
end;

function THumeWheatPartitioning.GetSumRootLength: THumeNumEntity;
begin
  if withRoots and (RootModel <> nil) then
    result := RootModel.SRL;
end;

function THumeWheatPartitioning.GetSumRootLength_eff: THumeNumEntity;
begin
  if withRoots and (RootModel <> nil) then
    result := RootModel.SRL_eff;
end;

function THumeWheatPartitioning.GetNUptakeRate: THumeNumEntity;
begin
  result := self.PlantNDemand_rate_limited_m2;
end;

procedure Register;
begin
{$IFNDEF NONVISUAL}
  RegisterComponents('Ceres Wheat', [THumeWheatPartitioning]);
{$ENDIF}
end;

end.
