inherited FormMod2: TFormMod2
  Left = 195
  Top = 104
  Caption = 'FormMod2'
  StyleElements = [seFont, seClient, seBorder]
  TextHeight = 15
  inherited PageControl: TPageControl
    inherited TabSheetGlobal: TTabSheet
      inherited GroupBoxIniFileEdits: TGroupBox
        inherited GroupBoxControlFileName: TGroupBox
          inherited EditControlFile: TEdit
            StyleElements = [seFont, seClient, seBorder]
          end
        end
        inherited GroupBoxEndtime: TGroupBox
          inherited EditEndTime: TEdit
            StyleElements = [seFont, seClient, seBorder]
          end
        end
        inherited GroupBoxTimestep: TGroupBox
          inherited EditTimeStep: TEdit
            StyleElements = [seFont, seClient, seBorder]
          end
        end
        inherited GroupBoxStateIniFile: TGroupBox
          inherited EditStateIniFileName: TEdit
            StyleElements = [seFont, seClient, seBorder]
          end
        end
        inherited GroupBoxPamIniFileName: TGroupBox
          inherited EditParamIniFileName: TEdit
            StyleElements = [seFont, seClient, seBorder]
          end
        end
        inherited GroupBoxWeatherFile: TGroupBox
          inherited EditWeatherfile: TEdit
            StyleElements = [seFont, seClient, seBorder]
          end
        end
      end
      inherited GroupBoxStarttime: TGroupBox
        inherited EditStartTime: TEdit
          StyleElements = [seFont, seClient, seBorder]
        end
      end
      inherited GroupBoxWeatherDates: TGroupBox
        inherited LabelWeatherDataFirstEntry: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
        inherited FWDLabel: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
        inherited LabelWeatherDataLatEntry: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
        inherited LWDLabel: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
      end
      inherited GroupBoxOutput: TGroupBox
        inherited GroupBoxOutputDirectory: TGroupBox
          inherited EditOutputDirectory: TEdit
            StyleElements = [seFont, seClient, seBorder]
          end
        end
        inherited GroupBoxContinousOutput: TGroupBox
          inherited ComboBoxContOutput: TComboBox
            StyleElements = [seFont, seClient, seBorder]
          end
        end
      end
    end
    inherited TabSheetModelDiagram: TTabSheet
      object Mod1: TMod
        Left = 336
        Top = 192
        Width = 105
        Height = 73
        Cursor = crHandPoint
        GM_ControlFile = 'M:\HUME\Demo\loggrowth.fn'
        GM_OutPutPath = 'C:\TEMP'
        TimeStep = 1.000000000000000000
        StartTime = 36161.000000000000000000
        EndTime = 100.000000000000000000
        Reg_fn = 'regression.dat'
        WriteResIni = True
        ModTime.Name = 'Time'
        ModTime.Opt_writetoFile = True
        ModTime.Opt_SelForSensOut = False
        ModTime.Opt_PlotToGraph = False
        ModTime.Opt_WriteFinalValue = False
        ModTime.Digits = 2
        ModTime.Precision = 6
        ModTime.GlobalOutput = False
        LMOptions.IniLambda = 0.001000000000000000
        LMOptions.Divisor = 100.000000000000000000
        LMOptions.WeightOptions = OptNoWeight
        LMOptions.DefaultError = 0.100000000000000000
        LMOptions.OptOption = optOnlyActIni
        SensOpt.MaxValue = 10.000000000000000000
        SensOpt.MinValue = 1.000000000000000000
        SensOpt.Steps = 5
        SensOpt.DPar = 1.000000000000000000
        SensOpt.Sens_fn = 'Sens.dat'
        Title = 'Mod1'
        OptContOutput = NoContOutput
        Str_SectionName_TimeInit = 'TimeInit'
        Str_SectionName_FileNames = 'FileNames'
        Str_SectionName_SimOptions = 'SimOptions'
        Str_SectionName_MeasurementFiles = 'MeasurementFiles'
        Str_SectionName_UpdateFiles = 'UpdateFiles'
        Str_SectionName_OutPutFiles = 'OutPutFiles'
        Str_SectionTopic_SimStart = 'Startzeit'
        Str_SectionTopic_SimEnd = 'Endzeit'
        Str_SectionTopic_TimeStep = 'TimeStep'
        Str_SectionTopic_ContOutput = 'ContOutput'
        Str_SectionTopic_StateIniFN = 'StateIniFN'
        Str_SectionTopic_ParamIniFN = 'ParamIniFN'
        Str_SectionTopic_WeatherFileFN = 'WeatherFileFN'
        Str_SectionTopic_OptionIniFN = 'OptionsIniFN'
        Str_SectionTopic_OutputDir = 'OutPutDir'
        ReInitAfterRun = True
        ShowDateFormat = True
        Parent = TabSheetModelDiagram
        StatusBar = StatusBarMain
      end
      object GrowthCurve1: TGrowthCurve
        Left = 528
        Top = 120
        Width = 132
        Height = 50
        Cursor = crHandPoint
        SM_GlobMod = Mod1
        CompIndex = 0
        FN_ratefn = 'C:\TEMP\rate\GrowthCurve1_rat.csv'
        FN_Statefn = 'C:\TEMP\state\GrowthCurve1_dat.csv'
        DebugModus = False
        OptContOutput = True
        Parent = TabSheetModelDiagram
        Ex_Temp.Name = 'Temp'
        Ex_Temp.Opt_writetoFile = True
        Ex_Temp.Opt_SelForSensOut = False
        Ex_Temp.Units = '['#176'C]'
        Ex_Temp.Opt_PlotToGraph = False
        Ex_Temp.Opt_WriteFinalValue = False
        Ex_Temp.Digits = 0
        Ex_Temp.Precision = 0
        Ex_Temp.GlobalOutput = False
        Ex_Temp.Ex = RateField
        Ex_Temp.Search = True
        Ex_Temp.C_f = 1.000000000000000000
        Par_SowingDate.Name = 'SowingDate'
        Par_SowingDate.Opt_writetoFile = True
        Par_SowingDate.Opt_SelForSensOut = False
        Par_SowingDate.Opt_PlotToGraph = False
        Par_SowingDate.Opt_WriteFinalValue = False
        Par_SowingDate.Digits = 2
        Par_SowingDate.Precision = 6
        Par_SowingDate.GlobalOutput = False
        Par_SowingDate.v = 34335.000000000000000000
        Par_SowingDate.opt_SelForSens = False
        Par_SowingDate.max = 3433500.000000000000000000
        Par_HarvestDate.Name = 'HarvestDate'
        Par_HarvestDate.Opt_writetoFile = True
        Par_HarvestDate.Opt_SelForSensOut = False
        Par_HarvestDate.Opt_PlotToGraph = False
        Par_HarvestDate.Opt_WriteFinalValue = False
        Par_HarvestDate.Digits = 2
        Par_HarvestDate.Precision = 6
        Par_HarvestDate.GlobalOutput = False
        Par_HarvestDate.v = 34669.000000000000000000
        Par_HarvestDate.opt_SelForSens = False
        Par_HarvestDate.max = 3466900.000000000000000000
        Par_Capacity.Name = 'Capacity'
        Par_Capacity.Opt_writetoFile = True
        Par_Capacity.Opt_SelForSensOut = False
        Par_Capacity.Opt_PlotToGraph = False
        Par_Capacity.Opt_WriteFinalValue = False
        Par_Capacity.Digits = 2
        Par_Capacity.Precision = 6
        Par_Capacity.GlobalOutput = False
        Par_Capacity.v = 100.000000000000000000
        Par_Capacity.opt_SelForSens = False
        Par_Capacity.max = 10000.000000000000000000
        Par_BaseTemp.Name = 'BaseTemp'
        Par_BaseTemp.Opt_writetoFile = True
        Par_BaseTemp.Opt_SelForSensOut = False
        Par_BaseTemp.Opt_PlotToGraph = False
        Par_BaseTemp.Opt_WriteFinalValue = False
        Par_BaseTemp.Digits = 2
        Par_BaseTemp.Precision = 6
        Par_BaseTemp.GlobalOutput = False
        Par_BaseTemp.opt_SelForSens = False
        Par_rgr.Name = 'rgr'
        Par_rgr.Opt_writetoFile = True
        Par_rgr.Opt_SelForSensOut = False
        Par_rgr.Opt_PlotToGraph = False
        Par_rgr.Opt_WriteFinalValue = False
        Par_rgr.Digits = 2
        Par_rgr.Precision = 6
        Par_rgr.GlobalOutput = False
        Par_rgr.v = 0.015000000000000000
        Par_rgr.opt_SelForSens = False
        Par_rgr.max = 1.500000000000000000
        Par_gr.Name = 'gr'
        Par_gr.Opt_writetoFile = True
        Par_gr.Opt_SelForSensOut = False
        Par_gr.Opt_PlotToGraph = False
        Par_gr.Opt_WriteFinalValue = False
        Par_gr.Digits = 2
        Par_gr.Precision = 6
        Par_gr.GlobalOutput = False
        Par_gr.v = 0.015000000000000000
        Par_gr.opt_SelForSens = False
        Par_gr.max = 1.500000000000000000
        Par_Richards_F.Name = 'Richards_f'
        Par_Richards_F.Opt_writetoFile = True
        Par_Richards_F.Opt_SelForSensOut = False
        Par_Richards_F.Opt_PlotToGraph = False
        Par_Richards_F.Opt_WriteFinalValue = False
        Par_Richards_F.Digits = 2
        Par_Richards_F.Precision = 6
        Par_Richards_F.GlobalOutput = False
        Par_Richards_F.v = 1.500000000000000000
        Par_Richards_F.opt_SelForSens = False
        Par_Richards_F.max = 150.000000000000000000
        Par_IniValue.Name = 'IniValue'
        Par_IniValue.Opt_writetoFile = False
        Par_IniValue.Opt_SelForSensOut = False
        Par_IniValue.Opt_PlotToGraph = False
        Par_IniValue.Opt_WriteFinalValue = False
        Par_IniValue.Digits = 2
        Par_IniValue.Precision = 6
        Par_IniValue.GlobalOutput = False
        Par_IniValue.v = 0.010000000000000000
        Par_IniValue.opt_SelForSens = False
        Par_IniValue.max = 1.000000000000000000
        Opt_CurveType = Logistisch
        St_SimValue.Name = 'Product'
        St_SimValue.Opt_writetoFile = True
        St_SimValue.Opt_SelForSensOut = False
        St_SimValue.Opt_PlotToGraph = False
        St_SimValue.Opt_WriteFinalValue = False
        St_SimValue.Digits = 2
        St_SimValue.Precision = 6
        St_SimValue.GlobalOutput = False
        St_SimValue.v = 0.010000000000000000
      end
      object GrowthCurve2: TGrowthCurve
        Left = 192
        Top = 88
        Width = 161
        Height = 50
        Cursor = crHandPoint
        SM_GlobMod = Mod1
        CompIndex = 1
        FN_ratefn = 'C:\TEMP\rate\GrowthCurve2_rat.csv'
        FN_Statefn = 'C:\TEMP\state\GrowthCurve2_dat.csv'
        DebugModus = False
        OptContOutput = True
        Parent = TabSheetModelDiagram
        Ex_Temp.Name = 'Temp'
        Ex_Temp.Opt_writetoFile = True
        Ex_Temp.Opt_SelForSensOut = False
        Ex_Temp.Units = '['#176'C]'
        Ex_Temp.Opt_PlotToGraph = False
        Ex_Temp.Opt_WriteFinalValue = False
        Ex_Temp.Digits = 0
        Ex_Temp.Precision = 0
        Ex_Temp.GlobalOutput = False
        Ex_Temp.Ex = RateField
        Ex_Temp.Search = True
        Ex_Temp.C_f = 1.000000000000000000
        Par_SowingDate.Name = 'SowingDate'
        Par_SowingDate.Opt_writetoFile = True
        Par_SowingDate.Opt_SelForSensOut = False
        Par_SowingDate.Opt_PlotToGraph = False
        Par_SowingDate.Opt_WriteFinalValue = False
        Par_SowingDate.Digits = 2
        Par_SowingDate.Precision = 6
        Par_SowingDate.GlobalOutput = False
        Par_SowingDate.v = 34335.000000000000000000
        Par_SowingDate.opt_SelForSens = False
        Par_SowingDate.max = 3433500.000000000000000000
        Par_HarvestDate.Name = 'HarvestDate'
        Par_HarvestDate.Opt_writetoFile = True
        Par_HarvestDate.Opt_SelForSensOut = False
        Par_HarvestDate.Opt_PlotToGraph = False
        Par_HarvestDate.Opt_WriteFinalValue = False
        Par_HarvestDate.Digits = 2
        Par_HarvestDate.Precision = 6
        Par_HarvestDate.GlobalOutput = False
        Par_HarvestDate.v = 34669.000000000000000000
        Par_HarvestDate.opt_SelForSens = False
        Par_HarvestDate.max = 3466900.000000000000000000
        Par_Capacity.Name = 'Capacity'
        Par_Capacity.Opt_writetoFile = True
        Par_Capacity.Opt_SelForSensOut = False
        Par_Capacity.Opt_PlotToGraph = False
        Par_Capacity.Opt_WriteFinalValue = False
        Par_Capacity.Digits = 2
        Par_Capacity.Precision = 6
        Par_Capacity.GlobalOutput = False
        Par_Capacity.v = 100.000000000000000000
        Par_Capacity.opt_SelForSens = False
        Par_Capacity.max = 10000.000000000000000000
        Par_BaseTemp.Name = 'BaseTemp'
        Par_BaseTemp.Opt_writetoFile = True
        Par_BaseTemp.Opt_SelForSensOut = False
        Par_BaseTemp.Opt_PlotToGraph = False
        Par_BaseTemp.Opt_WriteFinalValue = False
        Par_BaseTemp.Digits = 2
        Par_BaseTemp.Precision = 6
        Par_BaseTemp.GlobalOutput = False
        Par_BaseTemp.opt_SelForSens = False
        Par_rgr.Name = 'rgr'
        Par_rgr.Opt_writetoFile = True
        Par_rgr.Opt_SelForSensOut = False
        Par_rgr.Opt_PlotToGraph = False
        Par_rgr.Opt_WriteFinalValue = False
        Par_rgr.Digits = 2
        Par_rgr.Precision = 6
        Par_rgr.GlobalOutput = False
        Par_rgr.v = 0.015000000000000000
        Par_rgr.opt_SelForSens = False
        Par_rgr.max = 1.500000000000000000
        Par_gr.Name = 'gr'
        Par_gr.Opt_writetoFile = True
        Par_gr.Opt_SelForSensOut = False
        Par_gr.Opt_PlotToGraph = False
        Par_gr.Opt_WriteFinalValue = False
        Par_gr.Digits = 2
        Par_gr.Precision = 6
        Par_gr.GlobalOutput = False
        Par_gr.v = 0.015000000000000000
        Par_gr.opt_SelForSens = False
        Par_gr.max = 1.500000000000000000
        Par_Richards_F.Name = 'Richards_f'
        Par_Richards_F.Opt_writetoFile = True
        Par_Richards_F.Opt_SelForSensOut = False
        Par_Richards_F.Opt_PlotToGraph = False
        Par_Richards_F.Opt_WriteFinalValue = False
        Par_Richards_F.Digits = 2
        Par_Richards_F.Precision = 6
        Par_Richards_F.GlobalOutput = False
        Par_Richards_F.v = 1.500000000000000000
        Par_Richards_F.opt_SelForSens = False
        Par_Richards_F.max = 150.000000000000000000
        Par_IniValue.Name = 'IniValue'
        Par_IniValue.Opt_writetoFile = False
        Par_IniValue.Opt_SelForSensOut = False
        Par_IniValue.Opt_PlotToGraph = False
        Par_IniValue.Opt_WriteFinalValue = False
        Par_IniValue.Digits = 2
        Par_IniValue.Precision = 6
        Par_IniValue.GlobalOutput = False
        Par_IniValue.v = 0.010000000000000000
        Par_IniValue.opt_SelForSens = False
        Par_IniValue.max = 1.000000000000000000
        Opt_CurveType = Logistisch
        St_SimValue.Name = 'Product'
        St_SimValue.Opt_writetoFile = True
        St_SimValue.Opt_SelForSensOut = False
        St_SimValue.Opt_PlotToGraph = False
        St_SimValue.Opt_WriteFinalValue = False
        St_SimValue.Digits = 2
        St_SimValue.Precision = 6
        St_SimValue.GlobalOutput = False
        St_SimValue.v = 0.010000000000000000
      end
    end
    inherited TabSheetParameter: TTabSheet
      inherited ToolBarParSheet: TToolBar
        inherited LabelparamFileName: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
        inherited EditParamFileName: TEdit
          StyleElements = [seFont, seClient, seBorder]
        end
      end
    end
    inherited TabSheetState: TTabSheet
      inherited ToolBarStateSheet: TToolBar
        inherited LabelStateFileName: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
        inherited EditStateFileName: TEdit
          StyleElements = [seFont, seClient, seBorder]
        end
      end
    end
    inherited TabSheetOptions: TTabSheet
      inherited ToolBarOptions: TToolBar
        inherited LabelOptionsFilename: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
        inherited EditOptionsFileName: TEdit
          StyleElements = [seFont, seClient, seBorder]
        end
      end
    end
    inherited TabSheetData: TTabSheet
      inherited ToolBarDataPage: TToolBar
        inherited LabelDataFileNameDesc: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
        inherited EditDataFileName: TEdit
          StyleElements = [seFont, seClient, seBorder]
        end
      end
    end
    inherited TabSheetResultTab: TTabSheet
      inherited ToolBarPageTable: TToolBar
        inherited LabelOutputdatafile: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
        inherited EditOutputdatafilename: TEdit
          StyleElements = [seFont, seClient, seBorder]
        end
      end
    end
    inherited TabSheetGraphResult: TTabSheet
      inherited ToolBarPlotPage: TToolBar
        inherited LabelTimeSeriesOption: TLabel
          StyleElements = [seFont, seClient, seBorder]
        end
        inherited ComboBoxTimeAxisOption: TComboBox
          StyleElements = [seFont, seClient, seBorder]
        end
      end
    end
    inherited TabSheetDocumentation: TTabSheet
      inherited ToolBarDocu: TToolBar
        inherited EditDokuFilename: TEdit
          StyleElements = [seFont, seClient, seBorder]
        end
      end
      inherited MemoModelDocu: TMemo
        StyleElements = [seFont, seClient, seBorder]
      end
    end
  end
  inherited PanelMainFormHeader: TPanel
    StyleElements = [seFont, seClient, seBorder]
    inherited LabelActIniFileDesc: TLabel
      StyleElements = [seFont, seClient, seBorder]
    end
    inherited LabelSubModelCombobox: TLabel
      StyleElements = [seFont, seClient, seBorder]
    end
    inherited ComboBoxSubMod: TComboBox
      StyleElements = [seFont, seClient, seBorder]
    end
    inherited ComboBoxIniFile: TComboBox
      StyleElements = [seFont, seClient, seBorder]
    end
  end
  inherited LMod: TModLink
    LinkedModel = Mod1
  end
end
