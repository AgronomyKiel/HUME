unit Winterruebe;

interface

uses
  Windows, Messages, SysUtils, Classes,
  UMod, UState, UAbstractPlant, ULayeredSoil,
  USimpleRootModDM;

Type

TSLA_Calc = (Daylength_TSum,TSum);
TSugar_Calc = (Sugarpartioning , potential);
TLAI_Source = (internal, external_fit);
TLUE_Calc = (Radfactor, No_Radfactor);
TBolting_Calc = (Bolting, Non_Bolting);
TSowingDate_Calc = (simulated, parameter);
TCO2_Calc = (elevated, present);


/// <summary>
/// Class for sugar beet crop growth
/// Authors: Finn Grossmann, Helge Stephan, Henning Kage, Till Rose; Agronomy Group, University of Kiel
/// <References>
/// <item>Grossmann, Finn (2026) PhD thesis. </item>
/// <item> Stephan, Helge (2014) Examining the yield potential of winter sugar beet with a process-orientated dynamic simulation model, PhD thesis </item>
/// <item> Stephan, Helge; Böttcher, Ulf; Sieling, Klaus; Kage, Henning (2020):
/// Yield potential of non-bolting winter sugar beet in Germany. In: Eur. J. Agron. 115, S. 126035. DOI: 10.1016/j.eja.2020.126035. </item>
/// <item> Stephan, H.; Boetttcher, U.; Kage, H. (2015): Specific leaf area development of autumn-sown sugar beet (Beta vulgaris L.) on different sowing dates in northern Germany.
/// J. Agric. Sci. 153 (7), S. 1292–1301. DOI: 10.1017/S0021859614001087. </item>
/// <item> Stephan, Helge; Böttcher, Ulf; Sieling, Klaus; Kage, Henning (2020): Yield potential of non-bolting winter sugar beet in Germany.
/// Eur. J. Agron. 115, S. 126035. DOI: 10.1016/j.eja.2020.126035. </item>
/// <item> Stephan, H.; Boetttcher, U.; Kage, H. (2015): Specific leaf area development of autumn-sown sugar beet (Beta vulgaris L.)
/// on different sowing dates in northern Germany.
/// J. Agric. Sci. 153 (7), S. 1292–1301. DOI: 10.1017/S0021859614001087. </item>
/// <item> Großmann, F., H. Kage, D. Hackenberg, and T. Rose. 2026. From Traits to Parameters: Genotype and Water Regime
/// Effects on Sugar Beet (Beta vulgaris L.) Crop Model Parameterization.
/// Journal of Agronomy and Crop Science 212, no. 5: e70232. https://doi.org/10.1111/jac.70232 </item>
/// </References>
/// </summary>



TWinterruebe = class(TAbstractPlant)

private
  I_arr : array[1..10] of real;
  I_drought : array[1..10] of real;
  I_mtemp : array[1..10] of real;
  LAImarray : Array [1..10] of real;
  IsSowingDateSet : boolean;

protected
    function GetLAI: THumeNumEntity; override;
    function GetCropHeight: THumeNumEntity; override;
    function GetNUptakeRate: THumeNumEntity; override;
    function GetWLD(Index: Integer): THumeNumEntity; override;
    function GetSumRootLength: THumeNumEntity; override;
    function GetSumRootLength_eff: THumeNumEntity; override;
    function getExtCoeffPAR: real; override;
    function getExtCoeffGlobRad: real; override;
    function chifromangle: real; virtual;
    function ext_coef_DiffuseEllipsoidal: real; virtual;
    function dailyGlobalRadiation: real; virtual;
    function FractionDiffuseDay: real; virtual;
    function dailyToHourlySun: real; virtual;
    function ExcelDateToDayOfYear: real; virtual;

public
  BodBedeck : TVar;
  /// <summary>
  /// Days since sowing
  /// </summary>
  Day : Tvar;
  /// <summary>
  /// mean daily PAR
  /// </summary>
  Av_PAR : TVar;
  /// <summary>
  /// Fraction of total growth allocated to shoots
  /// </summary>
  fLEAF : TVar;
  fRoot : TVar;
  GlobStr : TVar;
  /// <summary>
  /// PAR radiation intercepted by the canopy [MJ m-2 d-1]
  /// </summary>
  IntPar : TVar;
  /// <summary>
  /// LAI for early development
  /// </summary>
  LAIe : TVar;
  LAI_ : TVar ;
  /// <summary>
  /// Daily leaf dry matter growth rate [g m-2 d-1]
  /// </summary>
  LeafGr : TVar;
  Luftfeuchte : TVar;
  /// <summary>
  /// Mean Temperature over ten days
  /// </summary>
  Mean_Temp : TVar;
  /// <summary>
  /// Mean PAR over ten days
  /// </summary>
  Mean_PAR : TVar;
  /// <summary>
  /// Mean Tact/Tpot over ten days
  /// </summary>
  Mean_Transratio : TVar;
  NLeafGr : TVar;
  NoptLeaf : TVar;
  NoptRoot : TVar;
  NPetGr : TVar;
  NPrLeaf : TVar;
  NPrPet : TVar;
  NPrRoot : TVar;
  NRootGr : TVar;
  Ntot : TVar;
  NtotGR : TVar;
  /// <summary>
  /// Daily petiole dry matter growth rate [g m-2 d-1]
  /// </summary>
  PetGr : TVar;
  Rain : TVar;
  /// <summary>
  /// Daily growth rate of the root [g m-2 d-1]
  /// </summary>
  Root_GR : TVar;
  /// <summary>
  /// Daily growth rate of the shoot	[g m-2 d-1]
  /// </summary>
  ShootGR : TVar;
  Shoot_frost_lostGR : TVar;
  /// <summary>
  /// Specific Leaf Area  [cm²/g]
  /// </summary>
  SLA : TVar;
  /// <summary>
  /// Specific Leaf Area of new leaves [cm²/g]
  /// </summary>
  SLAnew : TVar;
  /// <summary>
  /// Specific Leaf Area on average [cm²/g]
  /// </summary>
  SLAav : TVar;
  /// <summary>
  /// Daily sugar growth rate [g m-2 d-1]
  /// </summary>
  SugarGR : TVar;
  /// <summary>
  /// Temperature factor of the trapezoidal function for LUE
  /// </summary>
  Tempfact : TVar;
  /// <summary>
  /// Mean temperature factor
  /// </summary>
  Tempfact_mean : TVar;
  /// <summary>
  /// Trapezoidal function for LUE
  /// </summary>
  trapez_f : TVar;
  /// <summary>
  /// Total dry matter growth rate [g m-2]
  /// </summary>
  TotTMgRate : TVar;
  /// <summary>
  /// Proportion for Vernalisation
  /// </summary>
  Vfactor : TVar;
  /// <summary>
  /// Average PAR over ten days [MJ/m²/d] under the crop
  /// </summary>
  I_av :TVar;
  fTM : TVar;
  LAIm : TVar;
  /// <summary>
  /// Temperature below zero [°C]
  /// </summary>
  Tminus : TVar;
  /// <summary>
  /// Test variable for checking calculations
  /// </summary>
  Test_Variable : TVar;
  /// <summary>
  /// Mean daily temperature of the previous day
  /// </summary>
  Temp_past : TVar;
  /// <summary>
  /// Beet crown temperature
  /// </summary>
  RT : TVar;
  /// <summary>
  /// Minimum beet crown temperature
  /// </summary>
  RTmin : TVar;
  SowingDate_used : TVar;
  k1 : TVar;
  /// <summary>
  /// factor for adjusting LUE for CO2-effect
  /// </summary>
  CO2_factor : TVar;
  Sowing_possible : TVar;
  TT : TVar;
  Height : TVar;
  DummyVar : TVar;
  extinction_coef_diffuse: TVar;
  sum_absorbed_radiation: TVar;
  sum_actual_radiation: TVar;
  daily_fraction_intercepted: TVar;
  daily_extinction_coefficient: TVar;
  chi: TVar;
  daily_transmission: TVar;
  /// <summary>
  /// Extinction coefficient for PAR (only valid if EvapotranspirationModel uses Option Opt_Exk_Glob = fromPlantModel)
  /// </summary>
  Par_ExtCoeffPAR: TVar;
  /// <summary>
  /// Reference: Campbell, G. (1990). Derivation of an angle density function for canopies with ellipsoidal leaf angle distributions Agricultural and Forest Meteorology  49(3), 173-176.
  /// </summary>
  chi_ratio: TVar;
  /// <summary>
  /// Reference: Campbell, G. S., &amp; Norman, J. (2012). An introduction to environmental biophysics. Springer Science &amp; Business Media.
  /// </summary>
  normalized_ellipse_area: TVar;
  /// <summary>
  /// Reference: Campbell, G. S., &amp; Norman, J. (2012). An introduction to environmental biophysics. Springer Science &amp; Business Media.
  /// </summary>
  extinction: TVar;
  f: TVar;
  e: TVar;
  atmosphere_trans: TVar;
  fraction_diffuse: TVar;
  daily_surface_radiation: TVar;
  declination: TVar;
  day_length: TVar;
  sin_elevation_integral: TVar;
  daily_global_radiation: TVar;
  daily_global_radiation_: TVar;
  sinus_elevation: array[1..24] of real;
  radiation_actual: array[1..24] of real;
  direct_radiation: array[1..24] of real;
  diffuse_radiation: array[1..24] of real;
  absorbed_diffuse_radiation: array[1..24] of real;
  absorbed_direct_radiation: array[1..24] of real;
  absorbed_radiation: array[1..24] of real;
  elevation: array[1..24] of real;
  extinction_coef_direct: array[1..24] of real;

    fRootModel: TSimpleRootModDM{TSimpleRootModDM};

  // Constant Variables

  // State Variables
  DayofYear : TState;
  /// <summary>
  /// Leaf dry matter [g m-2]
  /// </summary>
  DMleaf : TState;
  /// <summary>
  /// Petiole dry matter [g m-2]
  /// </summary>
  DMPetioles : TState;
  /// <summary>
  /// Root dry matter [g m-2]
  /// </summary>
  DMRoot : TState;
  /// <summary>
  /// Shoot dry matter [g m-2]
  /// </summary>
  DMShoot : TState;
  /// <summary>
  /// Functional dry matter [g m-2] (Shoot + Fineroot): F.Großmann
  /// </summary>
  DMFunctional : TState;
  /// <summary>
  /// Sugar yield [g m-2]
  /// </summary>
  DMSugar : TState;
  NLeaf : TState;
  NPet : TState;
  NRoot : TState;
  /// <summary>
  /// Total dry matter [g m-2]
  /// </summary>
  DMtot : TState;
  /// <summary>
  /// Temperature-sum above 3°C
  /// </summary>
  TSumLAI : TState;
  /// <summary>
  /// Sum of the PAR [MJ/m²/d]
  /// </summary>
  SumPAR : TState;
  /// <summary>
  /// Sum of Global Radiation
  /// </summary>
  SumGlobRad : TState;
  /// <summary>
  /// Sum of temperature factors
  /// </summary>
  SumTempfact : TState;
  Sum_Day : TState    ;
  /// <summary>
  /// Sum of Vernalisation
  /// </summary>
  SumVernalisation : TState ;
  /// <summary>
  /// Vernalisation
  /// </summary>
  Vernalisation : TState;
  /// <summary>
  /// Shade-induced senescent leaf area [m²/m²]
  /// </summary>
  LAIs : TState;
  /// <summary>
  /// Senescent shoot dry matter due to shading [g/m²]
  /// </summary>
  DMdeads : TState;
  /// <summary>
  /// Senescent shoot dry matter due to frost [g/m²]
  /// </summary>
  DMdeadf : TState;
  LAI : TState ;
  /// <summary>
  /// Temperature sum below zero [°Cd]
  /// </summary>
  TempSumMinus : TState;
  /// <summary>
  /// Retranslocated leaf dry matter [g/m2]
  /// </summary>
  DMRetranslocation : TState;
  /// <summary>
  /// Consecutive days of complete drought; F. Großmann
  /// </summary>
  TotalDroughtSeries : TState;

   // Parameters
  A_SLA : TPAr;
  B_SLA : TPar;
  C_SLA : TPar;
  D_SLA : TPar;
  SLAdrought : TPar;
  PARdrought : TPar;
  Bstd : TPar;
  RGRL : TPar;
  SEMERG : TPar;
  SPC : TPar;
  ST : TPar;
  LUE : TPar;
  LUE_dec : TPar;
  Pnl1 : TPar;
  Pnl2 : TPar;
  PnR1 : TPar;
  PnR2 : TPar;
  LA0 : TPar;
  LAIkrit : TPar;
  LPl : TPar;
  Vm : TPar;
  /// <summary>
  /// Drought stress coefficient for Vm
  /// </summary>
  Vmdrought : TPar;
  K : TPar;
  fla : TPar;
  flb : TPar;
  Vernalisation_Threshold : TPar;
  /// <summary>
  /// Trapezoidal function for LUE
  /// </summary>
  x0 : Tpar;
  /// <summary>
  /// Trapezoidal function for LUE
  /// </summary>
  x1 : Tpar;
  /// <summary>
  /// Trapezoidal function for LUE
  /// </summary>
  x2 : Tpar;
  /// <summary>
  /// Trapezoidal function for LUE
  /// </summary>
  x3 : Tpar;
  pfTm_q10 :TPar;
  pfTm_opt: TPar;
  /// <summary>
  /// Incident radiation required to maintain DMShoot (at pfTm_opt)
  /// </summary>
  PARm : TPar;
  /// <summary>
  /// Incident radiation required to maintain DMShoot (at pfTm_opt) in spring
  /// </summary>
  PARmsp : TPar;
  /// <summary>
  /// Fraction of senescent LAI that is degraded
  /// </summary>
  Degradation_SenLAI: TPar;
  /// <summary>
  /// Number of days over which PARm is averaged
  /// </summary>
  Days_PAR_mean : TPar;
  /// <summary>
  /// SLA of senescent leaves [cm²/g]
  /// </summary>
  SLADead : TPar;
  /// <summary>
  /// Temperature threshold for winter senescence [cm²/g]
  /// </summary>
  fTminus : TPar;
  /// <summary>
  /// LUE in spring
  /// </summary>
  LUEsp : TPar;
  /// <summary>
  /// Earliest sowing date based on vernalisation risk
  /// </summary>
  Sowing_possible_vernalisationhazard : TPar;
  transmissivity: TPar;
  /// <summary>
  /// water potential at which water uptake by the plant starts to decrease (only valid if SoilWaterModel uses Option Opt_Psi2=fromPlantModel)
  /// </summary>
  Par_Psi2    : TPar;
  /// <summary>
  /// Canopy resistance at potential transpiration (only valid if EvapotranspirationModel uses Option Opt_rc0=fromPlantModel)
  /// </summary>
  Par_rc0     : TPar;
  rad     : TPar;
  /// <summary>
  /// latitude
  /// </summary>
  latitude     : TPar;
  /// <summary>
  /// Flerchinger, G. N., Xiao, W., Sauer, T. J., &amp; Yu, Q. (2009). Simulation of within-canopy radiation exchange. NJAS-Wageningen Journal of Life Sciences, 57(1), 5-15.
  /// </summary>
  A     : TPar;
  /// <summary>
  /// Flerchinger, G. N., Xiao, W., Sauer, T. J., &amp; Yu, Q. (2009). Simulation of within-canopy radiation exchange. NJAS-Wageningen Journal of Life Sciences, 57(1), 5-15.
  /// </summary>
  B     : TPar;
  /// <summary>
  /// Flerchinger, G. N., Xiao, W., Sauer, T. J., &amp; Yu, Q. (2009). Simulation of within-canopy radiation exchange. NJAS-Wageningen Journal of Life Sciences, 57(1), 5-15.
  /// </summary>
  C     : TPar;
  /// <summary>
  /// mean daily angle of the sun
  /// </summary>
  sun_angle : TPar;
  /// <summary>
  /// mean leaf angle from beet canopy
  /// </summary>
  leaf_angle     : TPar;

  // External Variables

  GlobRad : TExternV;
  Tmpm : TExternV;
  Tmpmn : TExternV;
  Transratio : TExternV;
  CumTrans : TExternV;
  CumTranspot : TExternV;
  ActTrans : TExternV;
  Sat_def : TExternV;
  Rainfall : TExternV;
  /// <summary>
  /// external variable for fitting LUE
  /// </summary>
  ExFitLAI : TExternV;
  ExCropHeight: TExternV;
  ExKeff: TExternV;
  exWLD_arr: TSoilExtArray;
  ExDoY : TExternV;
  Daylength : TExternV;
  Soil_Temp1: TExternV;
  Snow_Depth: TExternV;
  ProzNFK0_30: TExternV;
  CO2pp: TExternV;

  //Boolean
  V: Boolean;
  D: Boolean;

  // OPTIONS
  // Options for SLA-calculation-method
  SLA_Calc : TOption;
  SLA_Calc_Choice :  TSLA_Calc;
  // Options for Sugar-calculation-method
  Sugar_Calc : TOption;
  Sugar_Calc_Choice :  TSugar_Calc;
//   Options for LAI-Source
  LAI_Source : TOption;
  LAI_Source_Choice :  TLAI_source;
//   Options for LUE-Calculation
  LUE_Calc : TOption;
  LUE_Calc_Choice :  TLUE_Calc;
  //   Options for Spring-Habitus
  Bolting_Calc : TOption;
  Bolting_Calc_Choice :  TBolting_Calc;
  //   Options for Sowing Date
  SowingDate_Calc : TOption;
  SowingDate_Calc_Choice :  TSowingDate_Calc;
    //   Options for Elevated CO2
  CO2_Calc : TOption;
  CO2_Calc_Choice :  TCO2_Calc;

  procedure CreateAll; override;
  procedure Init(var GlobMod: TMod); override;
  procedure CalcRates; override;
  procedure integrate; override;

published
  Property Var_BodBedeck : TVar read BodBedeck write BodBedeck;
  Property Var_Day : TVar read Day write Day;
  Property Var_Av_PAR : TVar read Av_PAR write Av_PAR;
  Property Var_fLEAF : TVar read fLEAF write fLEAF;
  Property Var_fRoot : TVar read fRoot write fRoot;
  Property Var_GlobStr : TVar read GlobStr write GlobStr;
  Property Var_IntPar : TVar read IntPar write IntPar;
  Property Var_LAI_ : TVar read LAI_ write LAI_;
  Property Var_LAIe : TVar read LAIe write LAIe;
  Property Var_LeafGr : TVar read LeafGr write LeafGr;
  Property Var_Luftfeuchte : TVar read Luftfeuchte write Luftfeuchte;
  Property Var_Mean_temp : TVar read Mean_temp write Mean_temp;
  Property Var_Mean_PAR : TVar read Mean_PAR write Mean_PAR;
  Property Var_Mean_Transratio : TVar read Mean_Transratio write Mean_Transratio;
  Property Var_NLeafGr : TVar read NLeafGr write NLeafGr;
  Property Var_NoptLeaf : TVar read NoptLeaf write NoptLeaf;
  Property Var_NoptRoot : TVar read NoptRoot write NoptRoot;
  Property Var_NPetGr : TVar read NPetGr write NPetGr;
  Property Var_NPrLeaf : TVar read NPrLeaf write NPrLeaf;
  Property Var_NPrPet : TVar read NPrPet write NPrPet;
  Property Var_NPrRoot : TVar read NPrRoot write NPrRoot;
  Property Var_NRootGr : TVar read NRootGr write NRootGr;
  Property Var_Ntot : TVar read Ntot write Ntot;
  Property Var_NtotGR : TVar read NtotGR write NtotGR;
  Property Var_PetGr : TVar read PetGr write PetGr;
  Property Var_Rain : TVar read Rain write Rain;
  Property Var_ROOT_GR : TVar read ROOT_GR write ROOT_GR;
  Property Var_ShootGR : TVar read ShootGR write ShootGR;
  Property Var_hoot_frost_lostGR : TVar read Shoot_frost_lostGR write Shoot_frost_lostGR;
  Property Var_SLA : TVar read SLA write SLA;
  Property Var_SLAnew : TVar read SLAnew write SLAnew;
  Property Var_SLAav : TVar read SLAav write SLAav;
  Property Var_SugarGR : TVar read SugarGR write SugarGR;
  Property Var_Tempfact  : TVar read Tempfact  write Tempfact ;
  Property Var_Tempfact_mean  : TVar read Tempfact_mean  write Tempfact_mean ;
  Property Var_TotTMgRate : TVar read TotTMgRate write TotTMgRate;
  Property Var_I_av : TVar read I_av write I_av;
  Property Var_VFactor : TVar read VFactor write VFactor;
  Property Var_fTM : TVar read fTM write fTM;
  Property Var_LAIm : TVar read LAIm write LAIm;
  Property Var_Tminus : TVar read Tminus write Tminus;
  Property Var_Test_Variable : TVar read Test_Variable write Test_Variable;
  Property Var_Temp_past : TVar read Temp_past write Temp_past;
  Property Var_RT : TVar read RT write RT;
  Property Var_RTmin : TVar read RTmin write RTmin;
  Property Var_SowingDate_used : TVar read SowingDate_used write SowingDate_used;
  Property Var_k1 : TVar read k1 write k1;
  Property Var_CO2_factor : TVar read CO2_factor write CO2_factor;
  Property Var_Sowing_possible : TVar read Sowing_possible write Sowing_possible;
  Property Var_TT : TVar read TT write TT;
  property Var_PAR_ExtCoeffPAR : TVar read PAR_ExtCoeffPAR write PAR_ExtCoeffPAR;
  property Var_chi_ratio : TVar read chi_ratio write chi_ratio;
  property Var_normalized_ellipse_area : TVar read normalized_ellipse_area write normalized_ellipse_area;
  property Var_extinction : TVar read extinction write extinction;
  property Var_f : TVar read f write f;
  property Var_e : TVar read e write e;
  property Var_declination : TVar read declination write declination;
  property Var_day_length : TVar read day_length write day_length;
  property Var_sin_elevation_integral : TVar read sin_elevation_integral write sin_elevation_integral;
  property Var_daily_global_radiation : TVar read daily_global_radiation write daily_global_radiation;
  property Var_daily_global_radiation_ : TVar read daily_global_radiation_ write daily_global_radiation_;
  property Var_atmosphere_trans : TVar read atmosphere_trans write atmosphere_trans;
  property Var_fraction_diffuse : TVar read fraction_diffuse write fraction_diffuse;
  property Var_daily_surface_radiation : TVar read daily_surface_radiation write daily_surface_radiation;
  property Var_extinction_coef_diffuse  : TVar read extinction_coef_diffuse write extinction_coef_diffuse;
  property Var_sum_absorbed_radiation : TVar read sum_absorbed_radiation write sum_absorbed_radiation;
  property Var_sum_actual_radiation : TVar read sum_actual_radiation write sum_actual_radiation;
  property Var_daily_fraction_intercepted : TVar read daily_fraction_intercepted write daily_fraction_intercepted;
  property Var_daily_extinction_coefficient : TVar read daily_extinction_coefficient write daily_extinction_coefficient;
  property Var_chi : TVar read chi write chi;
  property Var_daily_transmission : TVar read daily_transmission write daily_transmission;

  property Par_latitude: TPar read latitude write latitude;
  property Par_A: TPar read A write A;
  property Par_B: TPar read B write B;
  property Par_C: TPar read C write C;
  property Par_leaf_angle: TPar read leaf_angle write leaf_angle;
  property Par_sun_angle: TPar read sun_angle write sun_angle;
  property Par_transmissivity: TPar read transmissivity write transmissivity;
  Property St_DayofYear : TState read DayofYear write DayofYear;
  Property St_Sum_Day : TState read Sum_Day write Sum_Day;
  Property St_DMleaf : TState read DMleaf write DMleaf;
  Property St_DMPetioles : TState read DMPetioles write DMPetioles;
  Property St_DMRoot : TState read DMRoot write DMRoot;
  Property St_DMShoot : TState read DMShoot write DMShoot;
  Property St_DMFunctional : TState read DMFunctional write DMFunctional;
  Property St_DMSugar : TState read DMSugar write DMSugar;
  Property St_NLeaf : TState read NLeaf write NLeaf;
  Property St_NPet : TState read NPet write NPet;
  Property St_NRoot : TState read NRoot write NRoot;
  Property St_DMtot : TState read DMtot write DMtot;
  Property St_TSumLAI : TState read TSumLAI write TSumLAI;
  Property St_SumPAR : TState read SumPAR write SumPAR;
  Property ST_SumGlobRad : TState read SumGlobRad write SumGlobRad;
  Property ST_SumTempfact : TState read SumTempfact write SumTempfact;
  Property ST_SumVernalisation : TState read SumVernalisation write SumVernalisation;
  Property ST_Vernalisation : TState read Vernalisation write Vernalisation;
  Property St_LAIs : TState read LAIs write LAIs;
  Property St_DMdeads : TState read DMdeads write DMdeads;
  Property St_DMdeadf : TState read DMdeadf write DMdeadf;
  Property St_LAI : TState read LAI write LAI;
  Property St_TempSumMinus : TState read TempSumMinus write TempSumMinus;

  // OPTIONS
  Property Opt_SLA_Calc : Toption read sla_calc write sla_calc;
  Property Opt_Sugar_Calc : Toption read Sugar_calc write Sugar_calc;
  Property Opt_LAI_Source : Toption read LAI_Source write LAI_Source;
  Property Opt_LUE_Calc : Toption read LUE_calc write LUE_calc;
  Property Opt_SowingDate_Calc : Toption read SowingDate_calc write SowingDate_calc;
  Property Opt_CO2_Calc : Toption read CO2_calc write CO2_calc;

   Property RootModel: TSimpleRootModDM{TSimpleRootModDM} read fRootModel write fRootModel;

  // Properties External Variables
   Property Ex_GlobRad : TExternV read GlobRad write GlobRad;
   Property Ex_Tmpm : TExternV read Tmpm write Tmpm;
   Property Ex_Transratio : TExternV read Transratio write Transratio;
   Property Ex_CumTrans : TExternV read CumTrans write CumTrans;
   Property Ex_CumTranspot : TExternV read CumTranspot write CumTranspot;
   Property Ex_ActTrans : TExternV read ActTrans write ActTrans;
   Property Ex_Sat_def : TExternV read Sat_def write Sat_def;
   Property Ex_ExFitLAI : TExternV read ExFitLAI write ExFitLAI;
   Property Ex_ExCropHeight: TExternV read ExCropHeight write ExCropHeight;
   Property Ex_Keff: TExternV read ExKeff write ExKeff;
   Property EX_ExDoY: TExternV read ExDoY write ExDoY;
   Property Ex_Daylength: TExternV read Daylength write Daylength;
   Property Ex_Soil_Temp1: TExternV read Soil_Temp1 write Soil_Temp1;
   Property Ex_Snow_Depth: TExternV read Snow_Depth write Snow_Depth;
   Property Ex_co2pp : TExternV read co2pp write co2pp;

  end;  // SubmodelName

procedure Register;

implementation
uses math;

procedure TWinterruebe.createAll;
var
  i,u : integer;
  ndx_str : string;

begin
  inherited createAll;
  VarCreate('BodBedeck', '',0, true, BodBedeck, '');
  VarCreate('Day', '',0, true, Day, 'Days since sowing');
  VarCreate('Av_PAR', '',0, true, Av_PAR , 'Average PAR');
  VarCreate('fLEAF', '',0, true, fLEAF, 'Fraction of total growth allocated to shoots');
  VarCreate('fRoot', '',0, true, fRoot, '');
  VarCreate('GlobStr', '',0, true, GlobStr, '');
  VarCreate('IntPar', '[MJ m-2 d-1]',0, true, IntPar, 'PAR radiation intercepted by the canopy [MJ m-2 d-1]');
  VarCreate('LAIe', '',0, true, LAIe, 'LAI for early development');
  VarCreate('LeafGr', '[g m-2 d-1]',0, true, LeafGr, 'Daily leaf dry matter growth rate [g m-2 d-1]');
  VarCreate('Luftfeuchte', '',0, true, Luftfeuchte, '');
  VarCreate('Mean_Temp', '',0, true, Mean_Temp, '');
  VarCreate('Mean_PAR', '',0, true, Mean_PAR, '');
  VarCreate('Mean_Transratio', '',0, true, Mean_Transratio, '');
  VarCreate('NLeafGr', '',0, true, NLeafGr, '');
  VarCreate('NoptLeaf', '',0, true, NoptLeaf, '');
  VarCreate('NoptRoot', '',0, true, NoptRoot, '');
  VarCreate('NPetGr', '',0, true, NPetGr, '');
  VarCreate('NPrLeaf', '',0, true, NPrLeaf, '');
  VarCreate('NPrPet', '',0, true, NPrPet, '');
  VarCreate('NPrRoot', '',0, true, NPrRoot, '');
  VarCreate('NRootGr', '',0, true, NRootGr, '');
  VarCreate('Ntot', '',0, true, Ntot, '');
  VarCreate('NtotGR', '',0, true, NtotGR, '');
  VarCreate('PetGr', '[g m-2 d-1]',0, true, PetGr, 'Daily petiole dry matter growth rate [g m-2 d-1]');
  VarCreate('Rain', '',0, true, Rain, '');
  VarCreate('ROOT_GR', '[g m-2 d-1]',0, true, ROOT_GR, 'Daily growth rate of the root [g m-2 d-1]');
  VarCreate('ShootGR', '[g m-2 d-1]',0, true, ShootGR, 'Daily growth rate of the shoot	[g m-2 d-1]');
  VarCreate('Shoot_frost_lostGR', '[g m-2 d-1]',0, true, Shoot_frost_lostGR, 'Daily growth rate of the shoot	[g m-2 d-1]');
  VarCreate('SLA', '',0, true, SLA, 'Specific Leaf Area');
  VarCreate('SLAnew', '',0, true, SLAnew, 'Specific Leaf Area');
  VarCreate('SLAav', '',0, true, SLAav, 'Specific Leaf Area');
  VarCreate('SugarGR', '[g m-2 d-1]',0, true, SugarGR, 'Daily sugar growth rate [g m-2 d-1]');
  VarCreate('TotTMgRate', '[g m-2]',0, true, TotTMgRate, 'Total dry matter growth rate [g m-2]');
  VarCreate('Tempfact', '[-]',0, true, Tempfact, 'Trapezoidal function for LUE');
  VarCreate('Tempfact_mean', '[-]',0, true, Tempfact_mean, 'meantempfact');
  VarCreate('I_av', '',0, true, I_av, 'Average PAR');
  VarCreate('LAI_', '',0, true, LAI_, 'Leaf Area Index');
  VarCreate('VFactor', '',0, true, VFactor, 'Vernalisationsanteil');
  VarCreate('fTM', '',0, true, fTM, 'fTM');
  VarCreate('LAIm', '',0, true, LAIm, 'Potential LAI supported by radiation averaged over Days_PAR_mean days');
  VarCreate('Tminus', '[°C]',0, true, Tminus,'Temperature below zero');
  VarCreate('Test_Variable', '[-]',0, true, Test_Variable,'Testvariable');
  VarCreate('Temp_past', '[°C]',0, true, Temp_past,'Temperature of the previous day');
  VarCreate('RT', '[°C]',0, true, RT,'Beet crown temperature');
  VarCreate('RTmin', '[°C]',0, true, RTmin,'Minimum beet crown temperature');
  VarCreate('SowingDate_used', '[]',0, true, SowingDate_used,'');
  VarCreate('k1', '',0, true, k1,'');
  VarCreate('CO2_factor', '[-]',1, true,  CO2_factor);
  VarCreate('Sowing_possible','', 0, true, Sowing_possible, '');
  VarCreate('TT', '',0, true, TT,'');
  VarCreate('Height', '',0, true, Height,'');
  VarCreate('DummyVar', '',0, true, DummyVar);
  VarCreate('PAR_ExtCoeffPAR', '',1, true, PAR_ExtCoeffPAR, '');
  VarCreate('chi_ratio', '',1, true, chi_ratio, '');
  VarCreate('normalized_ellipse_area', '',1, true, normalized_ellipse_area, '');
  VarCreate('extinction', '',1, true, extinction, '');
  VarCreate('f', '',1, true, f, 'coef');
  VarCreate('e', '',1, true, e, 'coef');
  VarCreate('day_length', '',12, true, day_length, 'day_length');
  VarCreate('sin_elevation_integral', '',1, true, sin_elevation_integral, '');
  VarCreate('daily_global_radiation', '',1, true, daily_global_radiation, '');
  VarCreate('daily_global_radiation_', '',1, true, daily_global_radiation_, '');
  VarCreate('atmosphere_trans', '',1, true, atmosphere_trans, 'atmospheric transmission');
  VarCreate('fraction_diffuse', '',1, true, fraction_diffuse, 'fraction of diffuse radiation');
  VarCreate('daily_surface_radiation', '',1, true, daily_surface_radiation, 'daily_surface_radiation');
  VarCreate('extinction_coef_diffuse', '',1, true, extinction_coef_diffuse, 'extinction_coef_diffuse');
  VarCreate('sum_absorbed_radiation', '',1, true, sum_absorbed_radiation, 'coef');
  VarCreate('sum_actual_radiation', '',1, true, sum_actual_radiation, 'coef');
  VarCreate('daily_fraction_intercepted', '',1, true, daily_fraction_intercepted, 'coef');
  VarCreate('daily_extinction_coefficient', '',1, true, daily_extinction_coefficient, 'coef');
  VarCreate('chi', '',1, true, chi, 'chi');
  VarCreate('daily_transmission', '',1, true, daily_transmission, 'daily_transmission');
  VarCreate('declination', '',1, true, declination, '');

  StateCreate('DayofYear', '',0, true,DayofYear, '');
  StateCreate('DMleaf', '[g m-2]',0, true,DMleaf, 'Leaf dry matter [g m-2]');
  StateCreate('DMPetioles', '[g m-2]',0, true,DMPetioles, 'Petiole dry matter [g m-2]');
  StateCreate('DMRoot', '[g m-2]',0, true,DMRoot, 'Root dry matter [g m-2]');
  StateCreate('DMSugar', '[g m-2]',0, true,DMSugar, 'Sugar yield [g m-2]');
  StateCreate('NLeaf', '',0, true,NLeaf, '');
  StateCreate('NPet', '',0, true,NPet, '');
  StateCreate('NRoot', '',0, true,NRoot, '');
  StateCreate('DMtot', '[g m-2]',0, true,DMtot, 'Total dry matter [g m-2]');
  StateCreate('DMShoot', '[g m-2]',0, true,DMShoot, 'Shoot dry matter [g m-2]');
  StateCreate('DMFunctional', '[g m-2]',0, true,DMFunctional, 'Functional dry matter [g m-2]');
  StateCreate('Temperature_sum', '',0, true,TSumLAI, 'Temperature sum [°Cd]');
  StateCreate('Sum_intercepted_PAR', '',0, true,SumPAR, 'Sum intercepted PAR');
  StateCreate('Sum_Global-Radiation', '', 0, true, SumGlobRad,' Sum global radiation');
  StateCreate('Sum_Temperatur-factor', '', 0, true, SumTempfact,' Sum temperature-factor');
  StateCreate('Sum_Day', '', 0, true, Sum_Day,' Day');
  StateCreate('SumVernalisation', '', 0, true, SumVernalisation,' SumVernalisation');
  StateCreate('Vernalisation', '', 0, true, Vernalisation,' Vernalisation');
  StateCreate('LAIs', 'm²/m²',0, true,LAIs,'Shade-induced senescent leaf area');
  StateCreate('DMdeads', 'g/m²',0, true, DMdeads,'Senescent dry matter due to shading');
  StateCreate('DMdeadf', 'g/m²',0, true, DMdeadf,'Senescent dry matter due to frost');
  StateCreate('LAI', 'm²/m²',0, true, LAI,'LAI');
  StateCreate('TempSumMinus', '[°Cd]',0, true,TempSumMinus,'Temperature sum');
  StateCreate('DMRetranslocation', '[g/m2]',0, true,DMRetranslocation,'Retranslocated dry matter');
  StateCreate('TotalDroughtSeries', '[d]',0, true,TotalDroughtSeries,'Consecutive days without water');

  // Parameters
  ParCreate('SLA_parameter_a', '',112.06, A_sla,'Start value for SLA-function');
  ParCreate('SLA_parameter_b', '',29.07, B_sla);
  ParCreate('SLA_parameter_c', '',-4.43, C_sla);
  ParCreate('SLA_parameter_d', '',-3.28, D_sla);
  ParCreate('SLAdrought', '',1, SLAdrought);
  ParCreate('Plants/m2', '',15, Bstd);
  ParCreate('Vm', '',0.8, Vm,'Allocation coefficient for shoot dry matter');
  ParCreate('Vmdrought', '',1, Vmdrought,'Dry stress coefficient for Vm');
  ParCreate('K', '',124, K,'Allocation coefficient for shoot dry matter');
  ParCreate('fla', '',1.782, fla,'Allocation coefficient for leaf dry matter');
  ParCreate('flb', '',-4.399, flb,'Allocation coefficient for leaf dry matter');
  ParCreate('LA0', '',0.84, LA0,'cm² leaf area of each plant at emergence');
  ParCreate('Critical_LAI', '',0.75, LAIkrit,'LAI for only temperatur depending leaf area expansion');
  ParCreate('Light_Use_efficiency', '',4.03, LUE);
  ParCreate('LUE_decay-factor','',0.1, LUE_dec);
  ParCreate('LPL', '',0.03, LPL, 'Factor for dry matter loss due to frost');
  ParCreate('Pnl1', '',0.056893, Pnl1);
  ParCreate('Pnl2', '',-0.004157, Pnl2);
  ParCreate('PnR1', '',0.0286, PnR1);
  ParCreate('PnR2', '',-0.00343, PnR2);
  ParCreate('RGRL', '',0.0156, RGRL,'Relative leaf growth rate');
  ParCreate('Cd_emergence', '',130, SEMERG,'°Cd needed for 50% emergence');
  ParCreate('SPC', '',0.0009581, SPC,'Sugar partitioning-coefficient');
  ParCreate('Basis_temperature', '',3, ST);
  ParCreate('Vernalisation_Threshold','',180, Vernalisation_Threshold,'Vernalisation requirement (maximum 2.8 per day)');
  ParCreate('x0', '',0, x0);
  ParCreate('x1', '',10, x1);
  ParCreate('x2', '',25, x2);
  ParCreate('x3', '',35, x3);
  ParCreate('pfTm_opt', '°C', 20, pfTM_opt,'Optimum temperature for fTm according to Arrhenius');
  ParCreate('pfTm_Q10', '', 2, pfTm_Q10,'Q10 value for fTm according to Arrhenius');
  ParCreate('PARm', 'MJ PAR/m²',0.0734535, PARm,'Radiation required for maintenance');
  ParCreate('PARmsp', 'MJ PAR/m²',0.02, PARmsp,'Radiation required for maintenance in spring');
  ParCreate('Degradation_SenLAI', '', 0.18, Degradation_SenLAI,'Fraction of senescent leaf area that is degraded');
  ParCreate('SLADead', 'cm²/g', 500 , SLADead,'SLA of senescent leaves [cm²/g]');
  ParCreate('Days_PAR_mean', '', 3, Days_PAR_mean,'Number of days over which PARm is averaged');
  ParCreate('fTminus', '°C', 20 , fTminus,'Temperature threshold for winter senescence');
  ParCreate('LUEsp', 'g DM/MJ PAR m²', 4.03 , LUEsp,'Light use efficiency in spring');
  ParCreate('Sowing_possible_vernalisationhazard', '', 44036 , Sowing_possible_vernalisationhazard,'Sowing_possible_vernalisationhazard');
  ParCreate('rad', '', 0.01745329, rad, 'pi/180');
  ParCreate('latitude', '', 54, latitude, 'latitude');
  ParCreate('A', '', 1.46, A, 'coef');
  ParCreate('A', '', 1.46, A, 'coef');
  ParCreate('B', '', 0.65, B, 'coef');
  ParCreate('transmissivity', '', 1, transmissivity, 'transmissivity');
  ParCreate('leaf_angle', '°', 52, leaf_angle, 'mean leaf angle from the beet canopy');

  //  OPTIONS
  //  SLA-calculation
  Optcreate('SLA_calc', 'Daylength_TSum', SLA_calc, 'Different SLA calculation procedures');
  SLA_calc.OptionList.Add('Daylength_TSum');
  SLA_calc.OptionList.Add('TSum');
  //  Sugar-calculation
   Optcreate('Sugar_calc', 'Sugarpartioning', Sugar_calc, 'Different Sugar calculation procedures');
  Sugar_calc.OptionList.Add('Sugarpartioning');
  Sugar_calc.OptionList.Add('potential');
  //  LAI-calculation
  Optcreate('LAI_source', 'Internal', LAI_source, 'Use external LAI?');
  LAI_source.OptionList.Add('Internal');
  LAI_source.OptionList.Add('External');
  //  LUE-calculation
  Optcreate('LUE_calc', 'Radfactor', LUE_calc, 'Different LUE calculation procedures');
  LUE_calc.OptionList.Add('Radfactor');
  LUE_calc.OptionList.Add('No_Radfactor');
  //  Bolting
  Optcreate('Bolting', 'Non-bolting', Bolting_calc, 'Different bolting calculation procedures');
  Bolting_calc.OptionList.Add('Bolting');
  Bolting_calc.OptionList.Add('Non-bolting');
  //  SowingDate
  Optcreate('SowingDate_calc', 'simulated', SowingDate_calc, 'Should sowing date be simulated in season or fixed by parameter?');
  SowingDate_calc.OptionList.Add('simulated');
  SowingDate_calc.OptionList.Add('parameter');
    //  Elevated CO2
  Optcreate('CO2_calc', 'elevated', CO2_calc, 'Partial CO2 air pressure');
  CO2_calc.OptionList.Add('elevated');
  CO2_calc.OptionList.Add('present');

  // External Variable

  ExternVCreate('GlobRad', '',statefield, GlobRad);
  ExternVCreate('Tmpm', '',statefield, Tmpm);
  ExternVCreate('Tmpmn', '',statefield, Tmpmn);
  ExternVCreate('Transratio', '',statefield, Transratio);
  ExternVCreate('CumTrans', '',statefield, CumTrans);
  ExternVCreate('CumTranspot', '',statefield, CumTranspot);
  ExternVCreate('ActTrans', '',statefield, ActTrans);
  ExternVCreate('Sat_def', '',statefield, Sat_def);
  ExternVCreate('ExFitLAI', '', statefield, ExFitLAI);
  ExternVCreate('Height', '', statefield, ExCropHeight);
  ExternVCreate('Keff', '', statefield, ExKeff);
  ExternVCreate('DayofYear_', '', statefield, ExDoY);
  ExternVCreate('Daylength', '', statefield, Daylength);
  ExternVCreate('SoilTemp__1', '', statefield, Soil_Temp1);
  ExternVCreate('Zs', '', statefield, Snow_Depth);
  ExternVCreate('ProzNFK0_30', '', statefield, ProzNFK0_30);
  ExternVCreate('co2pp', '',statefield, co2pp);

  if WithRoots = true then begin
    for i := 1 to 20 do begin
      if i < 9 then
        ndx_str := '_'+IntTostr(i)
      else
        ndx_str := IntTostr(i);

      ExternVCreate('effWLD_'+inttostr(i),'[cm/cm3]',StateField, exWLD_arr[i]);
    end;
  end;


end;


procedure TWinterruebe.init(var GlobMod: TMod);

  var
  I:integer;

begin
  inherited init(GlobMod);
  DayofYear.v := 0;
  Av_PAR.v := 0 ;
  Sum_Day.c := 0;
  DMleaf.v := 0;
  DMPetioles.v := 0;
  DMRoot.v := 0;
  DMFineRoot.v := 0;
  DMSugar.v := 0;
  NLeaf.v := 0;
  NPet.v := 0;
  NRoot.v := 0;
  DMtot.v := 0;
  DMShoot.v := 0;
  TSumLAI.v := 0;
  SumPAR.v := 0;
  SumGlobRad.v := 0;
  LAI_.v := 0;
  LAI.v := 0;
  RT.v := 0;
  RTmin.v := 0;
  IsSowingDateset := false;
  SowingDate_used.v := 10000000000000;
  DMRetranslocation.v := 0;
  TotalDroughtSeries.v := 0;

  // 10-day mean of global radiation and temperature

  for I:= 1 to 10 do
    I_arr[i] := GlobStr.v/2  ;
  for I:= 1 to 10 do
    I_mtemp[i] := Tmpm.v/2  ;
  for I := 1 to 10 do
    I_drought[i] := Transratio.v/2  ;


  // OPTIONS
  //SLA-calculation
  if uppercase(SLA_Calc.option) = uppercase('Daylength_TSum') then
    SLA_Calc_choice := Daylength_TSum;
  if uppercase(SLA_Calc.option) = uppercase('TSum') then
    SLA_Calc_choice := TSum;
  // Sugar-calculation
   if uppercase(Sugar_Calc.option) = uppercase('Sugarpartioning') then
    Sugar_Calc_choice := Sugarpartioning;
  if uppercase(Sugar_Calc.option) = uppercase('potential') then
    Sugar_Calc_choice := potential;
  // LAI-calculation
   if uppercase(LAI_Source.option) = uppercase('External') then
    LAI_Source_choice := External_fit;
  if uppercase(LAI_Source.option) = uppercase('Internal') then
    LAI_Source_choice := Internal;
   // LUE-calculation
   if uppercase(LUE_Calc.option) = uppercase('Radfactor') then
    LUE_Calc_choice := Radfactor;
  if uppercase(LUE_Calc.option) = uppercase('No_Radfactor') then
    LUE_Calc_choice := No_Radfactor;
    // Bolting-calculation
   if uppercase(Bolting_Calc.option) = uppercase('Bolting') then
    Bolting_Calc_choice := Bolting;
  if uppercase(Bolting_Calc.option) = uppercase('Non-bolting') then
    Bolting_Calc_choice := Non_bolting;
    // Bolting-calculation
   if uppercase(Bolting_Calc.option) = uppercase('Bolting') then
    Bolting_Calc_choice := Bolting;
  if uppercase(Bolting_Calc.option) = uppercase('Non-bolting') then
    Bolting_Calc_choice := Non_bolting;
    // SowingDate-calculation
   if uppercase(SowingDate_Calc.option) = uppercase('simulated') then
    SowingDate_Calc_choice := simulated;
  if uppercase(SowingDate_Calc.option) = uppercase('parameter') then
    SowingDate_Calc_choice := parameter;
        // CO2-Effect-calculation
   if uppercase(CO2_Calc.option) = uppercase('elevated') then
    CO2_Calc_choice := elevated;
  if uppercase(CO2_Calc.option) = uppercase('present') then
    CO2_Calc_choice := present;

end;


function TWinterruebe.ExcelDateToDayOfYear: real;
var
  Year, Month, Day: Word;
  DelphiDate: TDateTime;
begin
  DelphiDate := globtime.v; // Convert the Excel date to a Delphi date
  DecodeDate(DelphiDate, Year, Month, Day);
  Result := Trunc(DelphiDate - EncodeDate(Year, 1, 1)) + 1; // Calculate the day of the year
end;



function TWinterruebe.chifromangle: real;
begin
  Result := Power(9.65 / (leaf_angle.v * (Pi/180)), 1 / 1.65) - 3;
end;


function TWinterruebe.ext_coef_DiffuseEllipsoidal: real;
begin
  Result := ((Power(chifromangle, 1.46) / (Power(chifromangle, 1.46) + 1)) * Power(LAI.v, 0.65) + 1.9) / (Power(LAI.v, 0.65) + 1.9);
end;

function TWinterruebe.dailyGlobalRadiation: real;
var
  coef_f: real; coef_e: real;
begin
  declination.v := ArcSin(Sin(-23.45 * (Pi/180)) * Cos((360 * (ExcelDateToDayOfYear + 10) / 365) * (Pi/180))) / (Pi/180);

  coef_f := Sin(latitude.v * (Pi/180)) * Sin(declination.v * (Pi/180));
  coef_e := Cos(latitude.v * (Pi/180)) * Cos(declination.v * (Pi/180));
  day_length.v := 12 * (1 + (2 / Pi) * ArcSin(coef_f / coef_e));
  sin_elevation_integral.v := coef_f * day_length.v + ((24 * coef_e) / Pi) * Cos((ExcelDateToDayOfYear / 12 - 1) * (Pi / 2) * (Pi/180));
  daily_global_radiation_.v := 1367 * transmissivity.v * sin_elevation_integral.v * 3600 * (1 + 0.033 * Cos(2 * Pi * ((ExcelDateToDayOfYear - 10) / 365)));
  daily_global_radiation.v := daily_global_radiation_.v / 1000000;
  Result :=  daily_global_radiation.v;
end;

function TWinterruebe.FractionDiffuseDay: real;
//var
 //atmosphere_trans: real;
begin
  atmosphere_trans.v := GlobStr.v / dailyGlobalRadiation;

  if atmosphere_trans.v < 0.07 then
    fraction_diffuse.v := 1
  else if (atmosphere_trans.v >= 0.07) and (atmosphere_trans.v < 0.35) then
    fraction_diffuse.v := 1 - 2.3 * Sqr(atmosphere_trans.v - 0.07)
  else if (atmosphere_trans.v >= 0.35) and (atmosphere_trans.v < 0.75) then
    fraction_diffuse.v := 1.33 - 1.46 * atmosphere_trans.v
  else
    fraction_diffuse.v := 0.23;

  Result :=   fraction_diffuse.v;

end;


function TWinterruebe.dailyToHourlySun: real;
var
  i: Integer;  coef_f: real; coef_e: real; day_length: real;  sin_elevation_integral: real; daily_global_radiation_: real; declination: real;
  normalized_ellipse_area: real;
begin
  chi.v := chifromangle;
  declination := ArcSin(Sin(-23.45 * (Pi/180)) * Cos((360 * (ExcelDateToDayOfYear + 10) / 365) * (Pi/180))) / (Pi/180);
  coef_f := Sin(latitude.v * (Pi/180)) * Sin(declination * (Pi/180));
  coef_e := Cos(latitude.v * (Pi/180)) * Cos(declination * (Pi/180));
  day_length := 12 * (1 + (2 / Pi) * ArcSin(coef_f / coef_e));
  sin_elevation_integral := coef_f * day_length + ((24 * coef_e) / Pi) * Cos((ExcelDateToDayOfYear / 12 - 1) * (Pi / 2) * (Pi/180));
  daily_global_radiation_ := 1367 * transmissivity.v * sin_elevation_integral * 3600 * (1 + 0.033 * Cos(2 * Pi * ((ExcelDateToDayOfYear - 10) / 365)));
  daily_global_radiation.v := daily_global_radiation_ / 1000000;
  atmosphere_trans.v := GlobStr.v / daily_global_radiation.v;

  extinction_coef_diffuse.v := ext_coef_DiffuseEllipsoidal;

  for i := 1 to 24 do
  begin
    sinus_elevation[i] := coef_f + coef_e * Cos(15 * (i - 12) * (Pi/180));
    elevation[i] := ArcSin(sinus_elevation[i]);
    extinction_coef_direct[i] := Sqrt(Sqr(chifromangle) + Sqr(Tan(1 - elevation[i] * (Pi/180)))) / chifromangle + 1.774 * Power(chifromangle + 1.182, -0.733);
    radiation_actual[i] := 1367 * atmosphere_trans.v * sinus_elevation[i] * (1 + 0.033 * Cos(2 * Pi * ((ExcelDateToDayOfYear - 10) / 365)));
    direct_radiation[i] := radiation_actual[i] * (1 - FractionDiffuseDay);
    diffuse_radiation[i] := radiation_actual[i] * FractionDiffuseDay;

    absorbed_diffuse_radiation[i] := diffuse_radiation[i] * (1 - Exp(-extinction_coef_diffuse.v * LAI.v));
    absorbed_direct_radiation[i] := direct_radiation[i] * (1 - Exp(-extinction_coef_direct[i] * LAI.v));
    absorbed_radiation[i] := absorbed_diffuse_radiation[i] + absorbed_direct_radiation[i];
  end;

  sum_absorbed_radiation.v := 0;
  sum_actual_radiation.v := 0;

  for i := 1 to 24 do
  begin
    sum_absorbed_radiation.v := sum_absorbed_radiation.v + absorbed_radiation[i];
    sum_actual_radiation.v := sum_actual_radiation.v + radiation_actual[i];
  end;

  daily_fraction_intercepted.v := sum_absorbed_radiation.v / sum_actual_radiation.v;
  if daily_fraction_intercepted.v > 0.999 then
  daily_fraction_intercepted.v := 0.999;
  daily_transmission.v := 1-  daily_fraction_intercepted.v;
  if LAI.v < 0.25 then
    daily_extinction_coefficient.v := 0.7 else
    daily_extinction_coefficient.v := -Ln(daily_transmission.v) / LAI.v;

  Result := daily_extinction_coefficient.v;
end;


function TWinterruebe.getExtCoeffPAR: real;
begin
  Par_ExtCoeffPAR.v :=  dailyToHourlySun;
  result := Par_ExtCoeffPAR.v;
end;

 function TWinterruebe.getExtCoeffGlobRad: real;
begin
  {C.F. Green 1987: Nitrogen nutrition and wheat growth in relation to absorbed solar
                    radiation. Agricultural and Forest Meteorology 41, 207-248
                    ExtCoeffPAR / ExtCoeffGlobRad = 1.35}
  result := Par_ExtCoeffPAR.v / 1.35;
end;

function TWinterruebe.GetLAI: THumeNumEntity;
begin
  result := LAI;
end;
function TWinterruebe.GetCropHeight: THumeNumEntity;
begin
  result := Height;
end;
function TWinterruebe.GetNUptakeRate: THumeNumEntity;
begin
  result := NtotGR;
end;
function TWinterruebe.GetWLD(Index: Integer): THumeNumEntity;
begin
  if withRoots and (RootModel <> nil)
  then
    result := RootModel.effWLD_Arr[Index]
  else
    result := DummyVar;
end;
function TWinterruebe.GetSumRootLength: THumeNumEntity;
begin
  if withRoots and (RootModel <> nil)
  then
    result := RootModel.SRL
  else
    result := DummyVar;
end;
function TWinterruebe.GetSumRootLength_eff: THumeNumEntity;
begin
  if withRoots and (RootModel <> nil)
  then
    result := RootModel.SRL_eff
  else
    result := DummyVar;
end;


procedure TWinterruebe.CalcRates;
var
  I,J,U: Integer;
  /// <summary>
  /// LAI supported by maintenance radiation, averaged over Days_PAR_mean days
  /// </summary>
  LAIm_ave : real;

begin

  // Mean PAR over 10 days
 //************************************

   for I :=5 downto 2 do
     I_mtemp[i] := I_mtemp[i-1];
   I_mtemp[1] := Tmpm.v;
   Mean_Temp.v :=1;
   for i := 1 to 5 do
       Mean_Temp.v := Mean_Temp.v+I_mtemp[i];
   Mean_Temp.v:= (Mean_Temp.v/5);
 // Mean_Temp = mean temperature over 10 days.

  // Mean PAR over 10 days
 //************************************


          for I :=5 downto 2 do
       I_arr[i] := I_arr[i-1];
       I_arr[1] := Globstr.v*0.5;
     Mean_PAR.v :=1;
     for i := 1 to 5 do
     Mean_PAR.v := Mean_PAR.v+I_arr[i];
     Mean_PAR.v:= (Mean_PAR.v/5);
 // Mean_PAR = mean PAR over 10 days.

   // Mean Tact/Tpot over 10 days
 //************************************

     for I :=5 downto 2 do
       I_drought[i] := I_drought[i-1];
       I_drought[1] := Transratio.v  ;
     Mean_Transratio.v := 0;
     for i := 1 to 5 do
     Mean_Transratio.v := Mean_Transratio.v + I_drought[i];
     Mean_Transratio.v := (Mean_Transratio.v/5);

 //Earliest possible sowing date

  if self.SowingDate_Calc_Choice = parameter then
  begin
      SowingDate_used.v := sowingdate.v;
  end;

  if self.SowingDate_Calc_Choice = simulated then
  begin
     if  (globtime.v-1 >= Sowing_possible_vernalisationhazard.v)
     and (tmpm.v >= 6) and (ProzNFK0_30.v <= 105) and (Soil_Temp1.v >= 10.5) then begin
       if IsSowingDateset = false then begin
         SowingDate_used.v := globtime.v-1;
         IsSowingDateset := true;
         self.RootModel.SowingDate.v:= SowingDate_used.v;
       end
     end
        else
  begin
    if (globtime.v = 150) then
    begin
    if IsSowingDateset = false then
    begin
      SowingDate_used.v := globtime.v-1;
      IsSowingDateset := true; // Mark the fallback sowing date as set when globtime.v = 150.
    end;
    end;
  end;
  end;

//begin
//    Transratio.v := 1;
//end;

  // Sowing suitability criteria according to DWD / F. Großmann



  begin
      if (tmpm.v >= 6) and (ProzNFK0_30.v <= 105) and (Soil_Temp1.v >= 10.5) then
      Sowing_possible.v := 1
      else     Sowing_possible.v := 0;

  end;


   //CO2-Effect according Vanuytrechet and Thorburn 2017

  if self.CO2_Calc_Choice = present then
  begin
      CO2_factor.v := 1.0;
  end;

  if self.CO2_Calc_Choice = elevated then
  begin
      TT.v := (163- TMPM.v)/(5-0.1*TMPM.v);
      CO2_factor.v := ((CO2pp.v - TT.v)*(350+2*TT.v))/
                      ((CO2pp.v+2*TT.v)*(350-TT.v));
    end;


  // Allow a model lead-in period for adjusting the water balance model
 //************************************************************************
  if  globtime.v >= SowingDate_used.v then
    begin


  // Trapezoidal function for temperature limitation
 //************************************
If Tmpm.v < max(Tmpm.v-ST.v,0)
      then Tempfact.v := 0
      else If Tmpm.v <= x1.v
           then Tempfact.v := max((Tmpm.v-ST.v)/(x1.v-ST.v),0)
           else if Tmpm.v <= x2.v
                then Tempfact.v := 1
                else if Tmpm.v <= x3.v
                     then Tempfact.v := (x3.v-Tmpm.v)/(x3.v-x2.v)
                     else Tempfact.v := 0;

 // Vernalisation  *1
//************************************
 if tmpm.v < 14 then
  VFactor.v :=(max(0,(( -1.256+((1.26+0.131*Tmpm.v)*power(0.9357,Tmpm.v)))))*24)/2.835005
  else
  VFactor.v := 0;
 if tmpm.v>23 then
  VFactor.v := -1;
 SumVernalisation.c := VFactor.v;
  Vernalisation.c := min(1,(SumVernalisation.c/Vernalisation_threshold.v));


  // Calculate sums
 //***********************************
  TSumLAI.c :=  max(Tmpm.v-ST.v,0);

  Tminus.v := min (0, TMPM.v+2);
  TempSumMinus.c := -Tminus.v;

  GlobStr.v :=  GlobRad.v*86400/1e6;
  SumGlobRad.c := GlobStr.v;
  Day.v := globtime.v-SowingDate_used.v ;
  Sum_Day.c := Day.v ;

   // Calculate averages
  //***********************************

  if globtime.v > SowingDate_used.v Then
    Av_PAR.v := (SumGlobRad.v/Sum_Day.c)*0.5
  else Av_PAR.v :=0;

   // Dry matter production
  //**********************************
  If  TSumLAI.v>SEMERG.v then
     LAIe.v :=   min(1,LA0.v*Bstd.v*exp(RGRL.v*(TSumLAI.v-SEMERG.v))/10000)
  else  LAIe.v :=   0  ;

  if LAI_Source_Choice = internal then begin
    If  LAIe.v<LAIkrit.v then
        IntPar.v :=   0.5*GlobStr.v*(1-exp(-ExtCoeffPAR*LAIe.v))
        else
            IntPar.v :=   0.5*GlobStr.v*(1-exp(-ExtCoeffPAR*LAI.v));
           end;

  if LAI_Source_Choice = external_fit then begin
        IntPar.v :=   0.5*GlobStr.v*(1-exp(-ExtCoeffPAR*ExFitLAI.v));
     end;

  SumPAR.c := IntPAR.v;

  if self.LUE_Calc_Choice = Radfactor then begin
  If  LAIe.v<0.2 then
     TotTMgRate.v :=   IntPar.v*LUE.v
  else  TotTMgRate.v :=   IntPar.v*(LUE.v-LUE_dec.v*(0.5*GlobStr.v))*Transratio.v*Tempfact.v*CO2_factor.v+ DMRetranslocation.c; // -(jr.v*TMPMN.v);   //+ DMRetranslocation.c
  end;

  begin
    if Transratio.v = 0 then
    TotalDroughtSeries.v :=  TotalDroughtSeries.v + 1
    else if TotalDroughtSeries.v < 21 then
    TotalDroughtSeries.v := 0   else
    TotalDroughtSeries.v := 21
  end;

  if self.LUE_Calc_Choice = No_Radfactor then begin

    if (Vernalisation.v >= 1) then begin

      If  LAIe.v<0.2 then
         TotTMgRate.v := IntPar.v*LUEsp.v
      else  TotTMgRate.v := IntPar.v*LUEsp.v*Transratio.v*Tempfact.v*CO2_factor.v//-(jr.v*TMPMN.v);// + DMRetranslocation.c;

    end;

    if (Vernalisation.v < 1) then begin
      If  LAIe.v<0.2 then
         TotTMgRate.v := IntPar.v*LUE.v
      else     if TotalDroughtSeries.v < 21 then
          TotTMgRate.v := IntPar.v*LUE.v*Transratio.v*Tempfact.v*CO2_factor.v  //-(jr.v*TMPMN.v);//+ DMRetranslocation.c;
      else
          TotTMgRate.v := 0;
    end;
  end;

  DMtot.c :=  TotTMgRate.v+DMShoot.c*0.135;

   // Spring development
  //*****************************************

  IF (Vernalisation.v >= 1) then begin

  DMRoot.c := ((1 + (Vmdrought.v * (1 - Transratio.v))) * Vm.v * DMtot.v / (K.v + DMtot.v)) * DMtot.c
            + DMtot.v * DMtot.c * ((1 + (Vmdrought.v * (1 - Transratio.v))) * Vm.v * K.v / Power(K.v + DMtot.v, 2));

  DMShoot.c:= DMtot.c-DMroot.c;

    if DMFineRoot.v < 115 then begin
      DMFineRoot.c:= DMshoot.c*0.15
    end
  else begin
    DMFineRoot.c:= 0;
  end;

  //Winter leaf loss due to frost  *4
 //******************************************
  If TempSumMinus.v >= fTminus.v
  then
    DMdeadf.c := min(DMShoot.v*TempSumMinus.c*LPL.v,DMShoot.c+DMLeaf.v)
  else
    DMdeadf.c := 0;

  DMShoot.c := DMShoot.c-DMdeadf.c;

  // Senescence due to shading  *2
 //************************************
  fTM.v := power(pfTm_Q10.v, (TMPM.v-pfTm_opt.v)/10);

// calculation of "sustainable" LAI from level of PAR radiation
  If (GlobStr.v*0.5) >= PARmsp.v*fTm.v then
    LAIm.v  := Transratio.v*((1/-ExtCoeffPAR) * ln((PARmsp.v*fTm.v) / Mean_PAR.v))
  else LAIm.v := 0;

 // Boxcar approach: move old values one day back
    for i:= 9 downto 1 do LAImarray[i+1]:= LAImarray[i];
 // first value of array is actual sustainable LAI
  LAImarray[1] := LAIm.v;

  LAIm_ave := 0;

// double iteration, maximal values are selected from 10 day array
  if LAI.v>0 then for i := 1 to round(Days_PAR_mean.v) do begin
    LAIm_ave := LAImarray[1];
    for j := 1 to i-1 do LAIm_ave := max(LAIm_ave, LAImarray[j+1]);
    end;

  LAIs.c := min(LAI.v,(max(0,(LAI.v-LAIm.v)*Degradation_SenLAI.v)));
  //LAIs.c := min(LAI.v,(max(0,(LAI.v-(Trunc((((TSumLAI.v - (800 + SEMERG.v))/30))*0.08*SLA.v/10000))))));
  DMDeads.c := LAIs.c/SLADead.v*10000  ;


  //Dry matter allocation
  DMLeaf.c := DMShoot.c*1/(1+exp(-0.1729)*1.0792*power(DMleaf.v,(1.0792-1)));  //Spring partitioning parameters (bolting beet)

  if (DMshoot.c<0) and (DMshoot.c-DMleaf.c < -DMpetioles.v) then
    DMleaf.c := DMshoot.c+DMpetioles.v;


  DMpetioles.c := DMShoot.c-DMLeaf.c ;

  end;

   // Summer/autumn development
  //******************************************

  //Root allocation following a rectangular hyperbola //F.Großmann
      DMRoot.c := (1 + (Vmdrought.v * (1 - Transratio.v))) * Vm.v *
      (DMtot.v) / (K.v + (DMtot.v)) * (DMtot.c) +
      (DMtot.v) * (DMtot.c) * (((1 + (Vmdrought.v * (1 - Transratio.v)))
      * Vm.v) * K.v / Power(K.v + (DMtot.v), 2));


      // Limit to DMtot.c

  DMRoot.c := min(DMRoot.c, DMtot.c);


    DMfunctional.c:= DMTot.c - DMroot.c;        //DMfunctional as DMShoot + DMFineRoot; F. Großmann


  //Parallel development of Leaf and fineroot dry matter according Windt 1995

  if DMShoot.c < 0 then begin
   DMFineRoot.c:= DMShoot.C*0.15;
  end
  else begin
    DMFineRoot.c:= DMfunctional.c*0.13
  end;

    DMshoot.c:= DMfunctional.c - DMFineRoot.c;

  //Winter leaf loss due to frost  *4
 //*********************************************
  If TempSumMinus.v >= fTminus.v
  then
    DMdeadf.c := min(DMShoot.v*TempSumMinus.c*LPL.v,DMShoot.c+DMLeaf.v)
  else
    DMdeadf.c := 0;

  DMShoot.c := DMShoot.c - DMdeadf.c;

  // Senescence due to shading   *2
 //************************************
  fTM.v := power(pfTm_Q10.v, (TMPM.v-pfTm_opt.v)/10);

  If PARm.v = 0 then PARm.v := 0.00001;
  If (GlobStr.v*0.5) >= PARm.v*fTm.v then
    LAIm.v  :=  ((1/ExtCoeffPAR) * ln(Mean_PAR.v/(PARm.v * fTm.v)))
  else LAIm.v := 0;

   for i:= 9 downto 1 do LAImarray[i+1]:= LAImarray[i];
  LAImarray[1] := LAIm.v;

  LAIm_ave := 0;

  if LAI.v>0 then for i := 1 to round(Days_PAR_mean.v) do begin
    LAIm_ave := LAImarray[1];
    for j := 1 to i-1 do LAIm_ave := max(LAIm_ave, LAImarray[j+1]);
  end;

  LAIs.c := min(LAI.v,(max(0,(LAI.v-LAIm.v)*Degradation_SenLAI.v)));
  DMDeads.c := LAIs.c/SLADead.v*10000;
  // Major part of dying leaves is retranslocated
  if TotalDroughtSeries.v < 21 then
  DMRetranslocation.c := LAIs.c/SLA.v*10000 - LAIs.c/SLADead.v*10000
  else
   DMRetranslocation.c := 0;

  //Dry matter allocation
  DMLeaf.c := DMShoot.c*1/(1+exp(flb.v)*fla.v*power(DMleaf.v,(fla.v-1)));


  if (DMshoot.c<0) and (DMshoot.c-DMleaf.c < -DMpetioles.v)  then
    DMleaf.c := DMshoot.c+DMpetioles.v;
    DMpetioles.c := DMShoot.c-DMLeaf.c ;
  end;

  if DMshoot.v>0 then
  begin
   DMLeaf.c := DMLeaf.c - DMDeads.c*(Dmleaf.v+DMleaf.c)/(DMShoot.v+DMshoot.c);
   DMpetioles.c := DMpetioles.c -DMDeads.c*(DMpetioles.v+DMpetioles.c)/(DMShoot.v+DMShoot.c);
  end;
   DMShoot.c := DMShoot.c - DMDeads.c;
   DMSugar.c :=  SugarGR.v;
   DMtot.c := DMtot.c - DMDeads.c*1.15-DMdeadf.c;

    // OPTIONS

  // Options Sugar-calculation-method
  if self.Sugar_Calc_Choice = Sugarpartioning then
  begin
     SugarGR.v :=  DMtot.c*((SPC.v*DMtot.v)/(1+SPC.v*DMtot.v));
  end;
  if self.sugar_Calc_choice = potential then
  begin
     SugarGR.v := 0.76*DMroot.c ;
  end;
  // Options SLA-calculation-method
  if self.SLA_Calc_Choice = Daylength_TSum then
  begin
  if TSumLai.v >0  then
  if LAI.v < 0.25 then
    SLA.v :=max(90, A_sla.v+B_sla.v*Mean_temp.v+C_sla.v*Mean_PAR.v+D_sla.v*Mean_temp.v*ln(TsumLai.v)-(SLAdrought.v*(1-Transratio.v))) //Empirically derived function
  else
    SLA.v := max(90,
          min(SLA.v + 2,
            max(SLA.v - 2,
              A_sla.v + B_sla.v*Mean_temp.v + C_sla.v*Mean_PAR.v
              + D_sla.v*Mean_temp.v*ln(TsumLai.v)
              - (SLAdrought.v *
                   min(1.0,
                       max(0.0, 1 - Transratio.v))
                )
            )
          )
        )
  else
    SLA.v := 350;
  end;

  if self.SLA_Calc_Choice = TSum then
  begin
  if TSumLAI.v >0 then
  SLA.v := min(300,120.1 +(46021.8 /TSumLAI.v))
  else
  SLA.v := 350;
  LAI.c := (DMleaf.c*SLA.v/10000);
  end;

    If  DMtot.v<=0 then
     fRoot.v :=   0
  else  fRoot.v :=   DMRoot.v/DMtot.v  ;

    // Test variable for testing new functions
    if Soil_Temp1.v<=1 then
    Test_variable.v :=-0.461+0.708*Soil_Temp1.v+0.138*Tmpm.v+0.06*Temp_past.v+0.028*(Snow_Depth.v*100)-0.061*Soil_Temp1.v*Temp_past.v+0.009*Tmpm.v*Temp_past.v
  else
    Test_variable.v := 0;

    // Calculate minimum beet crown temperature   *3

  if Soil_Temp1.v<=1 then
    RT.v :=-0.461+0.708*Soil_Temp1.v+0.138*Tmpm.v+0.06*Temp_past.v+0.028*(Snow_Depth.v*100)-0.061*Soil_Temp1.v*Temp_past.v+0.009*Tmpm.v*Temp_past.v
  else
    RT.v := 0;

 Temp_past.v := Tmpm.v ;

 if RT.v<= RTmin.v then
    RTmin.v := RT.v ;

    // Reinitialise LAI after leaves are killed by frost
    if (Mean_Temp.v>=x0.v) and (LAI.v<0.025) and (Day.v> 190)  then
    DMleaf.v := 3;

      if SumGlobRad.v>0 then
      Tempfact_mean.v :=SumTempfact.v/SumGlobRad.v
      else
      Tempfact_mean.v :=0  ;

 end; // End of the model lead-in condition




procedure TWinterruebe.integrate;
begin
  inherited;

  LAI.v := (DMleaf.v*SLA.v/10000);
  Height.v:= LAI.v/10;

  if DMleaf.v =0 then
  SLAav.v := 0
  else
  SLAav.v := LAI.v/DMleaf.v*10000;

  if TotalDroughtSeries.v >= 21 then begin
     doharvest := TRUE;
     LAI.v := 0;
  end;
end;


procedure Register;
begin
{$IFNDEF NONVISUAL}
  RegisterComponents('Simulation', [TWinterruebe]);
 {$ENDIF}
end;

end.

 {--------------------------------------------------------------------------
 References for the various methods:
*1  Milford, G.F.J., Jarvis, P.J., Walters, C., 2010. A vernalization-intensity model to
    predict bolting in sugar beet. J. Agric. Sci. 148, 127–137.

*2  B. Gabrielle, P. Denoroy, G. Gosse, E. Justes, M.N. Andersen 1998:
    A model of leaf area development and senescence for winter oilseed rape
    Field Crops Research 57, 209–222

*3  Reinsdorf, E., Koch, H.-J., 2013. Modeling crown temperature of winter sugar beet
    and its application in risk assessment for frost killing in Central Europe. Agric.
    For. Meteorol. 182–183, 21–30.

*4  Müller et al. 2008 (unpub.)

*5  Qi et al. 2005. The Broom`s Barn sugar beet growth model and its adaption to
    soils with varied available water content. European Journal of Agronomy 23, 108-122, 2005

  }
