unit PlantIntegrator;

interface

uses
  Windows, Messages, SysUtils, Classes, vcl.Graphics, vcl.Controls, vcl.Forms,
  vcl.Dialogs,
  UMod, ULayeredSoil, Ustate, UAbstractPlant;

const
  Maxplants = 6;

type
  TExPlantArr = array [1 .. Maxplants] of TExternV;
  TexPlantMatr = array [1 .. Maxplants, 1 .. Max_comp] of TExternV;

  TPlantIntegrator = class(TSubmodel)
  private
    { Private-Deklarationen }
    fNPlants, fNLayers: integer;
    fLAIName, fPlantHeightName, fNuptake: string;
    /// <summary> Creates missing inputs and variables for the actual number of plants and layers.
    /// Inputs of plants and layers not used are excluded from the search. </summary>
    procedure CreatePlantEntities;
    procedure SetNPlants(const Value: integer);
    procedure SetNLayers(const Value: integer);
  protected
    { Protected-Deklarationen }
  public
    LAI, PlantHeight, NUptake: TVar;
    WLD_arr, effWLD_arr, WL_arr, effWL_arr: TSoilVarArray;

    exLAI, exNUptake, exPlantHeight: TExPlantArr;
    exWLD, exWL, exeffWLD, exeffWL: TexPlantMatr;

    procedure createAll; override;

    Constructor create(AOwner: TComponent); override;
    // procedure Set_GlobMod(value:TMod);


    // procedure Init(var GlobMod:Tmod); override;

    procedure CalcRates; override;

    { Public-Deklarationen }
  published
    { Published-Deklarationen }
    /// <summary> Number of plants to be summed up (1 to Maxplants) </summary>
    property NPlants: integer read fNPlants write SetNPlants;
    /// <summary> Number of soil layers (1 to Max_comp) </summary>
    property NLayers: integer read fNLayers write SetNLayers;

  end;

procedure Register;

implementation

procedure TPlantIntegrator.createAll;

begin
  // creates the options ContOutput and FinalOutput needed by Init
  inherited CreateAll;
  SetEntityDeclarationClass(TPlantIntegrator);
  VarCreate('LAI', '[-]', 0.0, false, LAI);
  VarCreate('PlantNDemand', '[gN.m-2.d-1]', 0.0, false, NUptake);
  VarCreate('CropHeight', '[-]', 0.0, false, PlantHeight);
  CreatePlantEntities;
end;

procedure TPlantIntegrator.CreatePlantEntities;

var
  i, j: integer;
  PlantUsed, LayerUsed: boolean;

  procedure CreateLayerVar(const VarName: string; var Variable: TVar);
  begin
    if Variable = nil then
    begin
      VarCreate(VarName, '[-]', 0.0, false, Variable);
      Variable.WriteToFile := false;
    end;
  end;

begin
  for i := 1 to NPlants do
  begin
    ExternVCreate('LAI' + inttostr(i), '[]', StateField, exLAI[i]);
    ExternVCreate('PlantNDemand' + inttostr(i), '[]', RateField, exNUptake[i]);
    ExternVCreate('CropHeight' + inttostr(i), '[]', StateField,
      exPlantHeight[i]);
    for j := 1 to NLayers do
    begin
      ExternVCreate('Sal' + inttostr(i) + 'WLD_' + inttostr(j), '[]',
        StateField, exWLD[i, j]);
      ExternVCreate('Sal' + inttostr(i) + 'WL_' + inttostr(j), '[]', StateField,
        exWL[i, j]);
      ExternVCreate('Sal' + inttostr(i) + 'effWLD_' + inttostr(j), '[]',
        StateField, exeffWLD[i, j]);
      ExternVCreate('Sal' + inttostr(i) + 'effWL_' + inttostr(j), '[]',
        StateField, exeffWL[i, j]);

    end;

  end;

  for i := 1 to NLayers do
  begin
    CreateLayerVar('WLD_' + inttostr(i), WLD_arr[i]);
    CreateLayerVar('WL_' + inttostr(i), WL_arr[i]);
    CreateLayerVar('effWLD_' + inttostr(i), effWLD_arr[i]);
    CreateLayerVar('effWL_' + inttostr(i), effWL_arr[i]);
  end;

  // Inputs left from a larger number of plants or layers must not be bound
  for i := 1 to Maxplants do
  begin
    PlantUsed := i <= NPlants;
    if exLAI[i] <> nil then
    begin
      exLAI[i].Search := PlantUsed;
      exNUptake[i].Search := PlantUsed;
      exPlantHeight[i].Search := PlantUsed;
    end;
    for j := 1 to Max_comp do
      if exWLD[i, j] <> nil then
      begin
        LayerUsed := PlantUsed and (j <= NLayers);
        exWLD[i, j].Search := LayerUsed;
        exWL[i, j].Search := LayerUsed;
        exeffWLD[i, j].Search := LayerUsed;
        exeffWL[i, j].Search := LayerUsed;
      end;
  end;

end;

procedure TPlantIntegrator.SetNPlants(const Value: integer);
begin
  if (Value < 1) or (Value > Maxplants) then
    raise EArgumentOutOfRangeException.CreateFmt(
      'NPlants must be between 1 and %d', [Maxplants]);
  fNPlants := Value;
  CreatePlantEntities;
end;

procedure TPlantIntegrator.SetNLayers(const Value: integer);
begin
  if (Value < 1) or (Value > Max_comp) then
    raise EArgumentOutOfRangeException.CreateFmt(
      'NLayers must be between 1 and %d', [Max_comp]);
  fNLayers := Value;
  CreatePlantEntities;
end;

Constructor TPlantIntegrator.create(AOwner: TComponent);

begin
  fNPlants := 2;
  fNLayers := 20;
  inherited create(AOwner);
end;

procedure TPlantIntegrator.CalcRates;

var
  i, j: integer;
begin
  LAI.V := 0.0;
  NUptake.V := 0.0;
  PlantHeight.V := 0.0;
  for j := 1 to NLayers do
  begin
    WLD_arr[j].V := 0.0;
    WL_arr[j].V := 0.0;
    effWLD_arr[j].V := 0.0;
    effWL_arr[j].V := 0.0;
  end;

  for i := 1 to NPlants do
  begin
    LAI.V := LAI.V + exLAI[i].V;
    NUptake.V := NUptake.V + exNUptake[i].V;
    PlantHeight.V := PlantHeight.V + exPlantHeight[i].V;

    for j := 1 to NLayers do
    begin
      WLD_arr[j].V := WLD_arr[j].V + exWLD[i, j].V;
      WL_arr[j].V := WL_arr[j].V + exWL[i, j].V;
      effWLD_arr[j].V := effWLD_arr[j].V + exeffWLD[i, j].V;
      effWL_arr[j].V := effWL_arr[j].V + exeffWL[i, j].V;
    end;

  end;

end;

procedure Register;
begin
  RegisterComponents('Simulation', [TPlantIntegrator]);
end;

end.
