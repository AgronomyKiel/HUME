///<unit>
///  <name>UState</name>
///  <summary>
///    Defines core data types and classes for representing state variables, parameters, and external variables in a crop simulation model.
///    Provides a standardized way to handle variables that change over time (states), fixed model parameters, and variables imported from other modules or the environment.
///  </summary>
///  <remarks>
///    <item>
///      <desc>TState</desc>
///      <info>Type or class for state variables (e.g., leaf area, biomass) updated during simulation.</info>
///    </item>
///    <item>
///      <desc>TFlow</desc>
///      <info>Flow between two state variables, or between a state variable and the environment of the model.</info>
///    </item>
///    <item>
///      <desc>TPar / TPAR</desc>
///      <info>Types or classes for model parameters (constants or tunable values).</info>
///    </item>
///    <item>
///      <desc>TExternV</desc>
///      <info>Types or classes for external variables (inputs from other modules, weather, soil, etc.).</info>
///    </item>
///    <item>
///      <desc>TOption</desc>
///      <info>Type for model options or switches (e.g., to enable/disable certain processes).</info>
///    </item>
///    <item>
///      <desc>TVAR</desc>
///      <info>General-purpose variable type, often for intermediate or calculated values.</info>
///    </item>
///  </remarks>
unit UState;
{$IFDEF LINUX}
{$DEFINE NONVISUAL}
{$ENDIF LINUX}
{$IFDEF CONSOLE}
{$DEFINE NONVISUAL}
{$ENDIF CONSOLE}

interface

uses
  classes,
  {$IFNDEF NONVISUAL}
  Vcl.Dialogs,
  {$ENDIF}
  sysutils;

type
  /// <summary>Setting all floating points to double as a standard.</summary>
  real = double;

  /// <summary>Enumeration type for pointers, important for external state variables and external values where the name of a state variable can refer to the state or its rate of change.</summary>
  TExValue = (RateField, StateField);

  {$IFDEF NONVISUAL}
  THumeEntity = class(TObject)
  {$ELSE}

  /// <summary>THumeEntity is the base class for all objects representing either numerical values (states, variables, parameters, constants) or options.</summary>
  /// <remarks>Provides basic functionality for variables (parameters, state variables) and external "driving forces". If the destination is a console app it derives from TObject; otherwise it derives from TPersistent for IDE/GUI use.</remarks>
   THumeEntity = class(TPersistent)
  {$ENDIF}

  private
    /// <summary>Name field</summary>
    N { ame }: string;
    /// <summary>Field for comments/explanation.</summary>
    FComment: string;
    /// <summary>Private field for the name of the Entity.</summary>
    fName: string;
    /// <summary>Field submodel to which the Entity belongs.</summary>
    fSubmod: string;
    /// <summary>Field documentation link.</summary>
    fDocuWebLink: string;
    /// <summary>Class in which the entity was registered.</summary>
    FDeclarationClassName: string;
    /// <summary>Unit containing the registration class.</summary>
    FDeclarationUnitName: string;
    /// <summary>Source file inferred from the registration unit.</summary>
    FDeclarationSourceFile: string;
  public
    /// <summary>Units of the entity.</summary>
    U { nits }: string;
    /// <summary>Indicates if the entity is indexed (array).</summary>
    Indexed: boolean;
    /// <summary>Lower bound for indexed entities.</summary>
    lowerbound: integer;
    /// <summary>Upper bound for indexed entities.</summary>
    upperbound: integer;
    /// <summary>Flag for initialisation from file.</summary>
    ReadFromIniFile: boolean;
    /// <summary>Flag for output to text file.</summary>
    WriteToFile: boolean;
    /// <summary>Flag for output to Ini file.</summary>
    WriteToIniFile: boolean;
    /// <summary>Flag for selection for output.</summary>
    SelForSensOut : boolean;
    /// <summary>Flag for initialisation from file; false indicates need for alternative initialisation.</summary>
    WasReadFromFile: boolean;
    /// <summary>Class recorded when the entity is registered with its submodel.</summary>
    property DeclarationClassName: string read FDeclarationClassName
      write FDeclarationClassName;
    /// <summary>Delphi unit recorded when the entity is registered with its submodel.</summary>
    property DeclarationUnitName: string read FDeclarationUnitName
      write FDeclarationUnitName;
    /// <summary>Source file name derived and stored when the entity is registered.</summary>
    property DeclarationSourceFile: string read FDeclarationSourceFile
      write FDeclarationSourceFile;
  published
    /// <summary>Name of the object.</summary>
    property Name: string read N write N;
    /// <summary>Name of the submodule.</summary>
    property SubModName: string read fSubmod write fSubmod;
    /// <summary>Comment or description.</summary>
    property Comment: string read FComment write FComment;
    /// <summary>DocuWebLink.</summary>
    property DocuWebLink: string read fDocuWebLink write fDocuWebLink;
    /// <summary>Flag indicating whether to write output to a text file.</summary>
    property Opt_writetoFile: boolean read WriteToFile write WriteToFile;
    /// <summary>Flag indicating selection for sensitivity analysis output.</summary>
    property Opt_SelForSensOut : boolean read SelForSensOut write SelForSensOut;
    /// <summary>Units associated with the object.</summary>
    property Units: string read U write U;
  end;

/// <summary> TOption is a class representing an option with a string value and a list of possible options. </summary>
  TOption = class(THumeEntity)
  private
    /// <summary>The private field for the option string.</summary>
    fOption: string;

    /// <summary>Getter for the option string.</summary>
    function getOption: string;

    /// <summary>Setter for the option string.</summary>
    procedure setOption(const Option: string);
  public
    
    /// <summary>Default string/option for the option.</summary>
    DefaultString: string;
    /// <summary>A list of possible options.</summary>
    OptionList: TStringList;

    /// <summary>Enables the file-open button in the model editor.</summary>
    IsFileInput: Boolean;
    /// <summary>Enables a save dialog for an output filename, including new files.</summary>
    IsFileOutput: Boolean;
    /// <summary>File-open dialog filter; empty accepts all files.</summary>
    FileFilter: string;

    /// <summary>Initializes the option with a name, default value, and comment.</summary>
    constructor create(name: string; Default: string; c: string);
    destructor Destroy; override;
  published

    /// <summary>Property to access the option string.</summary>
    property Option: string read getOption write setOption;

  end;

  /// <summary>THumeNumEntity is a base class for numerical entities in the model, such as variables and external values.</summary>
  /// <remarks>Extends THumeEntity with properties for numerical values, units, and flags for plotting and output.</remarks>
  THumeNumEntity = class(THumeEntity)

  private
    /// <summary>Number of digits.</summary>
    FDigits: integer;
    /// <summary>Number of digits after the decimal separator.</summary>
    FPrecision: integer;
    /// <summary>Getter for the numerical value.</summary>
    function get_value: real; virtual;
    /// <summary>Setter for the numerical value.</summary>
    procedure set_value(value: real); virtual;
  public
    /// <summary>Private field with numerical value of the entity.</summary>
    fv: real;
    /// <summary>Default value for parameters or states (initial value).</summary>
    DefaultValue: real;
    /// <summary>Flag for graphical output.</summary>
    PlotToGraph: boolean;
    /// <summary>Flag for selection to global output file.</summary>
    fGlobalOutput:boolean;
    /// <summary>Flag for extra output of final values in file.</summary>
    WriteFinalValue: boolean;
    /// <summary>Flag indicating if measured data are available.</summary>
    IsMeasured: boolean;
    /// <summary>Writes the declaration code for the entity into a source code file.</summary>
    procedure write_declaration(var f: textfile);
    /// <summary>Writes the property code for the entity into a source code file.</summary>
    procedure write_property(var f: textfile);
    /// <summary>Writes the creation code for the entity into a source code file.</summary>
    procedure write_Create(var f: textfile); virtual;

  published
    constructor create;
    /// <summary>Property for optional plotting to graph.</summary>
    property Opt_PlotToGraph: boolean read PlotTograpH write PlotTograpH;

    /// <summary>Property for the optional output of final values.</summary>
    property Opt_WriteFinalValue
      : boolean read WriteFinalValue write WriteFinalValue;

    /// <summary>Property for the digits used in output.</summary>
    /// <remarks>Default is 2 digits.</remarks>
    property Digits: integer read FDigits write FDigits;

    /// <summary>Property for the precision of the numerical value.</summary>
    property Precision: integer read FPrecision write FPrecision;

    /// <summary>Property for the flag indicating if the entity is written to a global output file.</summary>
    property GlobalOutput: boolean read fGlobalOutput write fGlobalOutput;

    /// <summary>Property for the numerical value of the entity.</summary>
    property v: real read get_value write set_value;

  end;

  /// <summary>TVar is a class representing a variable, i.e. a value that can be calculated for each time step in the model from other variables, state variables or parameters.</summary>
  /// <remarks>Extends THumeNumEntity and provides methods for automatic source code generation for initialization and rate calculation.</remarks>
  TVar = class(THumeNumEntity)
  private
    function get_value: real; override;
    procedure set_value(value: real); override;

  public
    /// <summary>String containing source code for rate calculation.</summary>
    RateSTring: string;
    /// <summary>String containing source code for initialization.</summary>
    IniString: String;

    /// <summary>Writes the creation code for the variable into a source code file.</summary>
    procedure write_Create(var f: textfile); override;

    /// <summary>Writes the initialization code for the variable into a source code file.</summary>
    procedure write_Init(var f: textfile);

    /// <summary>Writes the initialization code for the variable into a source code file.</summary>
    procedure write_Rate(var f: textfile);

    /// <summary>Writes the initialization code for the variable into an R source code file.</summary>
    procedure write_RInit(var f: textfile);

    /// <summary>Writes the rate calculation code for the variable into an R source code file.</summary>
    procedure write_RRate(var f: textfile);
  published
    /// <summary>Creates a variable with name, units, value and comment.</summary>
    /// <param name="na">Name of the variable.</param>
    /// <param name="un">Units of the variable.</param>
    /// <param name="va">Initial value of the variable.</param>
    /// <param name="c">Comment or description.</param>
    constructor create(na, un: string; va: real; c: string);
  end;

  /// <summary>TPar is a class representing a parameter variable in the model, which can be selected for optimization or sensitivity analysis.</summary>
  /// <remarks>Extends TVar and adds properties for maximum and minimum expected values, error, and selection flags.</remarks>

  TPar = class(TVar)
  private
    /// <summary>Maximum expected value (added 12.01.05 for GA optimisation).</summary>
    fmax: real;
    /// <summary>Minimum expected value.</summary>
    fmin: real;

    public

    /// <summary>Selected for optimization?</summary>
    SelForOpt: boolean;

    /// <summary>Selected for sensitivity analysis?</summary>
    SelForSens: boolean;

    /// <summary>Uncertainty value.</summary>
    error: real;

  public
    
    /// <summary>Creates a parameter with name, units, value, error and comment.</summary>
    /// <param name="na">Name of the parameter.</param>
    /// <param name="un">Units of the parameter.</param>
    /// <param name="va">Initial value of the parameter.</param>
    /// <param name="error">Uncertainty value.</param>
    /// <param name="c">Comment or description.</param>
    constructor create(na, un: string; va, error: real; c: string);
  published
    /// <summary>Property for selection for sensitivity analysis.</summary>
    property opt_SelForSens: boolean read SelForSens write SelForSens;

    /// <summary>Property for the maximum expected value of the parameter.</summary>
    property max:real read fmax write fmax;

    /// <summary>Property for the minimum expected value of the parameter.</summary>
    /// <remarks>Marquardt optimisation resets fitted values below this bound to the bound.</remarks>
    property min:real read fmin write fmin;

  end;

  /// <summary>TState is a class representing a state variable in the model, which has an initial value and a rate of change.</summary>
  /// <remarks>Extends TVar and provides a constructor for creating state variables with initial value, change rate, and comment.</remarks>
  TState = class(TVar)
  private
    /// <summary>Net rate of all flows connected to the state in the actual time step.</summary>
    FFlowRate: real;
    /// <summary>Rate c as set by the submodel, before the flows were added.</summary>
    FOwnRate: real;
    /// <summary>Rate c after the flows were added.</summary>
    FTotalRate: real;
    /// <summary>True while c contains the flows of a time step.</summary>
    FFlowsApplied: boolean;
    /// <summary>Requested outflow by flows without limitation.</summary>
    FFixedOutflow: real;
    /// <summary>Requested outflow by flows limited to the available amount.</summary>
    FLimitedOutflow: real;
    /// <summary>Submodel in which the state is registered.</summary>
    FOwner: TObject;
    FConnectedFlows: TList;
  public
    /// <summary>Initial value.</summary>
    iv : real;
    /// <summary>Change rate of state variable.</summary>
    c { hange }: real;

    destructor Destroy; override;

    /// <summary>Restores the rate set by the submodel. Called before a new rate calculation.</summary>
    /// <remarks>A rate changed since the flows were added is kept.</remarks>
    procedure RemoveFlows;
    /// <summary>Forgets the flows of the last time step without changing c. Called at initialization.</summary>
    procedure ResetFlows;
    /// <summary>Net rate of all flows connected to the state, part of c after TMod.ApplyAllFlows.</summary>
    property FlowRate: real read FFlowRate;
    /// <summary>Submodel in which the state is registered, nil for the time variable of TMod.</summary>
    property Owner: TObject read FOwner write FOwner;


    /// <summary>Creates a state variable with name, units, initial value, change rate and comment.</summary>
    /// <param name="na">Name of the state variable.</param>
    /// <param name="un">Units of the state variable.</param>
    /// <param name="va">Initial value.</param>
    /// <param name="cr">Change rate.</param>
    /// <param name="comm">Comment or description.</param>
    constructor create(na, un: string; va, cr: real; comm  : string);

  end;

  /// <summary>TFlow is a flow between two state variables, following Forrester's concept of levels and rates.</summary>
  /// <remarks>
  /// The value v [units of the source per unit of time] is calculated by the submodel in CalcRates.
  /// TMod.ApplyAllFlows then subtracts v from the rate of the source and adds v * TransferFactor
  /// to the rate of the sink, in addition to the rates set by the submodels.
  /// A missing source or sink (nil) stands for the environment of the model.
  /// A flow is also registered as a variable, so that it is available for output and as external value.
  /// </remarks>
  TFlow = class(TVar)
  private
    FSource: TState;
    FSink: TState;
    FTransferFactor: real;
    FLimitToSource: boolean;
    FDemand: real;
    FSourceLost, FSinkLost: boolean;
    procedure SetEndpoint(var Endpoint: TState; NewState: TState);
    procedure SetSource(Value: TState);
    procedure SetSink(Value: TState);
    /// <summary>State losing mass: the source, or the sink if v is negative.</summary>
    function Donor: TState;
    /// <summary>Raises an exception if the flow is not defined correctly.</summary>
    procedure Check;
  public
    /// <summary>Creates a flow with name, units, source, sink, transfer factor and comment.</summary>
    /// <param name="na">Name of the flow.</param>
    /// <param name="un">Units of the flow.</param>
    /// <param name="ASource">State variable losing v, nil for a flow from the environment.</param>
    /// <param name="ASink">State variable gaining v * AFactor, nil for a flow to the environment.</param>
    /// <param name="AFactor">Transfer factor.</param>
    /// <param name="comm">Comment or description.</param>
    constructor create(na, un: string; ASource, ASink: TState; AFactor: real;
      comm: string);
    /// <summary>Adds the flows to the rates of the connected state variables.</summary>
    /// <param name="Flows">List of TFlow objects of the whole model.</param>
    /// <param name="dt">Time step, needed for flows with LimitToSource.</param>
    class procedure ApplyFlows(Flows: TList; dt: real);
    destructor Destroy; override;
    /// <summary>Indicates whether an endpoint was destroyed and has yet to be explicitly rebound.</summary>
    function HasLostEndpoint: boolean;
    /// <summary>State variable losing v; nil: flow from the environment of the model.</summary>
    /// <remarks>States of other submodels have to be connected in InitAfterBinding.</remarks>
    property Source: TState read FSource write SetSource;
    /// <summary>State variable gaining v * TransferFactor; nil: flow to the environment of the model.</summary>
    property Sink: TState read FSink write SetSink;
    /// <summary>Part of the flow reaching the sink, e.g. below 1 for respiration losses, or a unit conversion.</summary>
    /// <remarks>Default is 1. A negative flow requires a factor of 1.</remarks>
    property TransferFactor: real read FTransferFactor write FTransferFactor;
    /// <summary>Reduces the flow if the source would become negative within the time step.</summary>
    /// <remarks>Default is false. All limited flows leaving a state are reduced by the same factor.
    /// Inflows by other flows in the same time step are not counted as available.</remarks>
    property LimitToSource: boolean read FLimitToSource write FLimitToSource;
    /// <summary>Flow calculated by the submodel, before a reduction by LimitToSource.</summary>
    property Demand: real read FDemand;
  end;

  /// <summary>TExternV is a class representing an external variable in the model. Values of model elements outside a submodel are called "external variables" and can be accessed via pointers.</summary>
  /// <remarks>The default method for setting the link to the external variable is to search for it in the model by its name. Extends THumeNumEntity and provides methods for getting and setting the value, as well as creating the external variable with a name, units, and an external value type.</remarks>
  TExternV = class(THumeNumEntity)

  private
    /// <summary>Indicates if the external variable is searched for in the model. If not, it is assumed to be set by connecting two submodels by a direct link.</summary>
    fSearch: boolean;

    /// <summary>External value type.</summary>
    f_Ex: TExValue;

    /// <summary>Conversion factor.</summary>
    Conversion_f: real;

    /// <summary>Source of the external variable, e.g. a file or a submodel.</summary>
    fSource: string;

    /// <summary>Getter for the numerical value of the external variable.</summary>
    function get_value: real; override;
    /// <summary>Setter for the numerical value of the external variable.</summary>
    procedure set_value(value: real); override;

  public
    /// <summary>Name of the external variable.</summary>
    F_N: string;

    /// <summary>Pointer to the external variable.</summary>
    f_v: ^real;

    /// <summary>Creates an external variable with a name, units, external value type, and comment.</summary>
    /// <param name="Nname">Name of the external variable.</param>
    /// <param name="NUnits">Units of the external variable.</param>
    /// <param name="ExV">Type of external value.</param>
    /// <param name="c">Comment or description.</param>
    constructor create(Nname, NUnits: string; ExV: TExValue; c: string);
    // function v:real;
    // function get_value:real;
    procedure setPointer(NewPointer: Pointer);
  published
    /// <summary>Type of external value.</summary>
    property Ex: TExValue read f_Ex write f_Ex;
    /// <summary>Flag indicating if the external variable is searched for in the model.</summary>
    property Search: boolean read fSearch write fSearch;
    /// <summary>Conversion factor.</summary>
    property C_f: real read Conversion_f write Conversion_f;
    /// <summary>Source of the external variable.</summary>
    property Source: string read fSource write fSource;
    // property Link : THumeEntity read f_link;

  end;


implementation

uses
  UModUtils;

constructor TOption.create(name: string; Default: string; c: string);

begin
  inherited create; // call THumeEntity.create
  OptionList := TStringList.create;
  IsFileInput := False;
  IsFileOutput := False;
  FileFilter := '';
  N := del_blank(name); // Name
  Option := default; // Value
  DefaultString := default;
  ReadFromIniFile := true; // read from Ini file
  WriteToFile := true;
  WriteToIniFile := true;
  Comment := c;
end;



destructor TOption.Destroy;
begin
  OptionList.Free;
  inherited;
end;

constructor THumeNumEntity.create;
begin
  inherited;
  IsMeasured := false;
  fGlobalOutput := false;
end;


/// <summary>Instantiates a variable object.</summary>
/// <param name="na">Name of the variable.</param>
/// <param name="un">Units of the variable.</param>
/// <param name="va">Floating point value.</param>
/// <param name="c">Comment or explanation string.</param>
constructor TVar.create(na, un: string; va: real; c: string);

begin
  inherited create; // call THumeEntity.create
  N := del_blank(na); // Name
  U := del_blank(un); // Units
  v := va; // Value
  DefaultValue := va;
  ReadFromIniFile := false; // do not read from Ini file
  WriteToFile := true;
  WriteToIniFile := true;
  SelForSensOut := false;
  WasReadFromFile := false;
  WriteFinalValue := false;
  Comment := c;
  FDigits := 2;
  FPrecision := 6;
end;

function THumeNumEntity.get_value: real;

begin
  result := fv;
end;

procedure THumeNumEntity.set_value(value: real);
begin
  fv := value;

end;

procedure THumeNumEntity.write_declaration;

begin
  if Indexed = false then
    writeln(f, '  ', Name, ' : ', ClassName, ';   // ', Comment)
  else
    writeln(f, '  ', Name, '[', inttostr(lowerbound), '..',
      inttostr(upperbound), ']', ' : ', ClassName, ';   // ', Comment)
end;

procedure THumeNumEntity.write_property;

var
  ID_str: string;
begin
  if ClassName = 'TVar' then
    ID_str := 'Var_'
  else if ClassName = 'TState' then
    ID_str := 'St_'
  else if ClassName = 'TPar' then
    ID_str := 'Par_'
  else if ClassName = 'TExternV' then
    ID_str := 'Ex_'
  else if ClassName = 'TOption' then
    ID_str := 'Opt_';

  writeln(f, '  Property ', ID_str, Name, ' : ', ClassName, ' read ', name,
    ' write ', name, ';');
end;

procedure THumeNumEntity.write_Create;

begin
  writeln(f, '  ExternVCreate(''', Name, ''', ''', U, ''',', 'statefield, ',
    Name, ');');
  // writeln(f, '  ExternVCreate(''', Name, ''', ''', Units, ''',', floattostrf(v, ffgeneral,6,3), ', true, ', Name,');  ');
end;

function TVar.get_value: real;
begin
  result := fv;
end;

procedure TVar.set_value(value: real);

begin
  fv := value;
end;

procedure TVar.write_Create;

begin
  if not Indexed then begin
    if ClassName = 'TVar' then
      writeln(f, '  VarCreate(''', Name, ''', ''', Units, ''',',
        floattostrf(v, ffgeneral, 6, 3), ', true, ', Name, ', ''', Comment,
        ''');  ')
    else if ClassName = 'TState' then
      writeln(f, '  StateCreate(''', Name, ''', ''', Units, ''',',
        floattostrf(v, ffgeneral, 6, 3), ', true,', Name, ', ''', Comment,
        ''');')
    else if ClassName = 'TPar' then
      writeln(f, '  ParCreate(''', Name, ''', ''', Units, ''',',
        floattostrf(v, ffgeneral, 6, 3), ',', Name, ', ''', Comment, ''');')
    else if ClassName = 'TexternV' then
      writeln(f, '  ExternVCreate(''', Name, ''', ''', Units, 'statefield',
        Name, ', ''', Comment, ''');')
    else if ClassName = 'TOption' then
      writeln(f, '  OptCreate(''', Name, ''', ''', Name, ');');
  end else begin
    writeln(f, '  for i := ', inttostr(lowerbound), ' to ',
      inttostr(upperbound), ' do');
    if ClassName = 'TVar' then
      writeln(f, '    VarCreate(''', Name, '_', '''', '+', 'inttostr(i)', ',',
        '''', Units, '''', ',', '0.0, true, ', Name, '[i]);  ')
    else if ClassName = 'TState' then
      writeln(f, '    StateCreate(''', Name, '_', '''', '+', 'inttostr(i)',
        ',', '''', Units, '''', ',', '0.0, true, ', Name, '[i]);  ')
    else if ClassName = 'TPar' then
      writeln(f, '    ParCreate(''', Name, '_', '''', '+', 'inttostr(i)', ',',
        '''', Units, '''', ',', '0.0, true, ', Name, '[i]);  ')
    else if ClassName = 'TexternV' then
      writeln(f, '    ExternVCreate(''', Name, '_', '''', '+', 'inttostr(i)',
        ',', '''', Units, '''', ',', 'Statefield', Name, '[i]);  ')
    else if ClassName = 'TOption' then
      writeln(f, '    OptCreate(''', Name, '_', '''', '+', 'inttostr(i)', ',',
        '''', '', '''', Name, '[i]);  ');

  end;
end;

procedure TVar.write_Init;

begin
  if ClassName = 'TState' then
    writeln(f, '  ', name, '.v := ', IniString, ';')
  else if ClassName = 'TVar' then
    writeln(f, '  ', name, '.v := ', RateSTring, ';');
end;


procedure TVar.write_RInit;

begin
  if ClassName = 'TState' then
    writeln(f, '  ', name, ' <- ', IniString)
  else if ClassName = 'TVar' then
    writeln(f, '  ', name, ' <- ', RateSTring);
end;




procedure TVar.write_Rate;

begin

  if ClassName = 'TVar' then
    writeln(f, '  ', { name, '.v := ', } RateSTring, ';')
  else if ClassName = 'TState' then
    writeln(f, '  ', { name, '.c := ', } RateSTring, ';');

end;




procedure TVar.write_RRate;

begin

  if ClassName = 'TVar' then
    writeln(f, '  ', { name, ' <- ', } RateSTring)
  else if ClassName = 'TState' then
    writeln(f, '  ', { name, 'c <- ', } RateSTring);

end;



/// <summary>Instantiates a parameter object.</summary>
/// <param name="na">Name of the parameter.</param>
/// <param name="un">Units of the parameter.</param>
/// <param name="va">Initial value.</param>
/// <param name="error">Error value.</param>
/// <param name="c">Comment or description.</param>
constructor TPar.create(na, un: string; va, error: real; c: string);

begin
  inherited create(na, un, va, c); // call TVar.create
  WriteToFile := false;
  SelForOpt := false; // can be selected later for optimization
  self.SelForOpt := false; // can be selected for sensitivity analysis
  ReadFromIniFile := true; // read from Ini file
  self.error := error; // the argument hides the field of the same name
  // Default bounds span from zero to 100 times the default value.
  if va >= 0 then
  begin
    min := 0.0;
    max := 100*va;
  end
  else
  begin
    min := 100*va;
    max := 0.0;
  end;
end;

/// <summary>Instantiates a state variable object.</summary>
/// <param name="na">Name of the state variable.</param>
/// <param name="un">Units of the state variable.</param>
/// <param name="va">Initial value.</param>
/// <param name="cr">Rate of change.</param>
/// <param name="comm">Comment or description.</param>
constructor TState.create(na, un: string; va, cr: real; comm: string);

begin
  inherited create(na, un, va, comm); // call TVar.create
  c := cr;
  ReadFromIniFile := true; // read from Ini file
end;

procedure TState.RemoveFlows;
begin
  if FFlowsApplied and (c = FTotalRate) then
    c := FOwnRate;
  ResetFlows;
end;

procedure TState.ResetFlows;
begin
  FFlowsApplied := false;
  FFlowRate := 0;
  FFixedOutflow := 0;
  FLimitedOutflow := 0;
end;

destructor TState.Destroy;
var
  Flow: TFlow;
begin
  if FConnectedFlows <> nil then
  begin
    while FConnectedFlows.Count > 0 do
    begin
      Flow := TFlow(FConnectedFlows.Last);
      if Flow.Source = Self then
      begin
        Flow.Source := nil;
        Flow.FSourceLost := true;
      end;
      if Flow.Sink = Self then
      begin
        Flow.Sink := nil;
        Flow.FSinkLost := true;
      end;
      Flow.v := 0;
    end;
    FConnectedFlows.Free;
  end;
  inherited;
end;

/// <summary>Instantiates a flow object.</summary>
constructor TFlow.create(na, un: string; ASource, ASink: TState; AFactor: real;
  comm: string);
begin
  inherited create(na, un, 0, comm); // call TVar.create
  Source := ASource;
  Sink := ASink;
  FTransferFactor := AFactor;
  FLimitToSource := false;
end;

destructor TFlow.Destroy;
begin
  Source := nil;
  Sink := nil;
  inherited;
end;

procedure TFlow.SetEndpoint(var Endpoint: TState; NewState: TState);
begin
  if Endpoint = NewState then
    Exit;
  if NewState <> nil then
  begin
    if NewState.FConnectedFlows = nil then
      NewState.FConnectedFlows := TList.Create;
    NewState.FConnectedFlows.Add(Self);
  end;
  if Endpoint <> nil then
    Endpoint.FConnectedFlows.Remove(Self);
  Endpoint := NewState;
end;

procedure TFlow.SetSource(Value: TState);
begin
  SetEndpoint(FSource, Value);
  FSourceLost := false;
end;

procedure TFlow.SetSink(Value: TState);
begin
  SetEndpoint(FSink, Value);
  FSinkLost := false;
end;

function TFlow.HasLostEndpoint: boolean;
begin
  Result := FSourceLost or FSinkLost;
end;

function TFlow.Donor: TState;
begin
  if v >= 0 then
    result := FSource
  else
    result := FSink;
end;

procedure TFlow.Check;
begin
  if HasLostEndpoint then
    raise EInvalidOperation.CreateFmt
      ('Flow "%s" has a destroyed endpoint', [Name]);
  if (FSource = nil) and (FSink = nil) then
    raise EInvalidOperation.CreateFmt
      ('Flow "%s" has neither a source nor a sink', [Name]);
  if FSource = FSink then
    raise EInvalidOperation.CreateFmt
      ('Source and sink of flow "%s" are identical', [Name]);
  if FTransferFactor < 0 then
    raise EInvalidOperation.CreateFmt
      ('The transfer factor of flow "%s" is negative', [Name]);
  if (v < 0) and (FTransferFactor <> 1) then
    raise EInvalidOperation.CreateFmt
      ('Flow "%s" is negative, this requires a transfer factor of 1', [Name]);
end;

class procedure TFlow.ApplyFlows(Flows: TList; dt: real);
var
  i: integer;
  Flow: TFlow;
  State: TState;
  Available: real;

  procedure AddToRate(AState: TState);
  begin
    if (AState = nil) or AState.FFlowsApplied then
      exit;
    AState.FOwnRate := AState.c;
    AState.c := AState.c + AState.FFlowRate;
    AState.FTotalRate := AState.c;
    AState.FFlowsApplied := true;
  end;

begin
  // check all flows first, so that an invalid flow leaves all rates unchanged
  for i := 0 to Flows.Count - 1 do
    TFlow(Flows[i]).Check;
  for i := 0 to Flows.Count - 1 do
  begin
    Flow := TFlow(Flows[i]);
    if Flow.FSource <> nil then
      Flow.FSource.RemoveFlows;
    if Flow.FSink <> nil then
      Flow.FSink.RemoveFlows;
  end;
  // sum up the requested outflows of each state
  for i := 0 to Flows.Count - 1 do
  begin
    Flow := TFlow(Flows[i]);
    Flow.FDemand := Flow.v;
    State := Flow.Donor;
    if State <> nil then
      if Flow.FLimitToSource then
        State.FLimitedOutflow := State.FLimitedOutflow + abs(Flow.v)
      else
        State.FFixedOutflow := State.FFixedOutflow + abs(Flow.v);
  end;
  // reduce the limited flows and add all flows to the balance of the states
  for i := 0 to Flows.Count - 1 do
  begin
    Flow := TFlow(Flows[i]);
    State := Flow.Donor;
    if Flow.FLimitToSource and (State <> nil) and (dt > 0) then
    begin
      Available := State.v / dt + State.c - State.FFixedOutflow;
      if Available <= 0 then
        Flow.v := 0
      else if State.FLimitedOutflow > Available then
        Flow.v := Flow.v * (Available / State.FLimitedOutflow);
    end;
    if Flow.FSource <> nil then
      Flow.FSource.FFlowRate := Flow.FSource.FFlowRate - Flow.v;
    if Flow.FSink <> nil then
      Flow.FSink.FFlowRate := Flow.FSink.FFlowRate +
        Flow.v * Flow.FTransferFactor;
  end;
  for i := 0 to Flows.Count - 1 do
  begin
    AddToRate(TFlow(Flows[i]).FSource);
    AddToRate(TFlow(Flows[i]).FSink);
  end;
end;

/// <summary>Instantiates an external variable object.</summary>
/// <param name="Nname">Name of the external variable.</param>
/// <param name="NUnits">Units of the external variable.</param>
/// <param name="ExV">Type of external value.</param>
/// <param name="c">Comment or description.</param>
constructor TExternV.create(Nname, NUnits: string; ExV: TExValue; c: string);

begin
  inherited create; // call THumeEntity.create
  Name := Nname;
  Units := NUnits;
  Ex := ExV;
  Conversion_f := 1;
  WriteToFile := true;
  fSearch := true;
  Comment := c;
end;

  { function TExternV.v:real;

  begin
  If f_v <> nil then
  result := f_v^*Conversion_f
  else begin
  result := 0.0 ;
  // showmessage('error');
  end;
  end; }

function TExternV.get_value;

begin
  if f_v <> nil then
    result := f_v^ * Conversion_f
  else begin
    result := 0.0;
    // showmessage('Error: Wert von '+Name+' nicht verf�gbar');
  end;

end;

procedure TExternV.set_value(value: real);
begin
  if f_v <> nil then
    f_v^ := value;
end;

/// <summary>Set pointer of the "value" variable.</summary>
/// <param name="NewPointer">Pointer to the external value.</param>
procedure TExternV.setPointer(NewPointer: Pointer);
begin
  if NewPointer <> nil then
    f_v := NewPointer
  else
    {$IFNDEF NONVISUAL}
    ShowMessage('Error during Pointer-Initalisation of: ' + self.name);
    {$ENDIF}
end;

function TOption.getOption;
begin
  result := lowercase(fOption);
end;

procedure TOption.setOption;
begin
  fOption := lowercase(Option);
end;

end.

