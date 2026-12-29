program OutputDirectoryEditTest;
{$APPTYPE GUI}
uses System.SysUtils, System.Classes, System.IOUtils, Winapi.Windows, Winapi.Messages, Vcl.Forms, Vcl.StdCtrls,
  UFORMMOD, UMod, ModLink;
procedure Check(B:Boolean; const S:string);
begin if not B then raise Exception.Create(S); end;
var F:TFormMod; M:TMod; A,B,Disk:TMyIniFile; RootDir, NewDir, AFile,BFile:string; I:Integer;
begin
  Application.Initialize;
  F:=nil; M:=nil;
  try
    RootDir:=IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP'))+'HumeOutputDirectoryEditTest';
    ForceDirectories(RootDir); AFile:=RootDir+'\one.ini'; BFile:=RootDir+'\two.ini';
    F:=TFormMod.CreateNew(nil); M:=TMod.Create(nil);
    F.LMod:=TModLink.Create(F); F.LMod.LinkedModel:=M;
    F.EditOutputDirectory:=TEdit.Create(F); F.EditOutputDirectory.Parent:=F;
    F.EditOutputDirectory.OnChange:=F.EditOutputDirectoryChange;
    A:=TMyIniFile.Create(AFile,TEncoding.UTF8); B:=TMyIniFile.Create(BFile,TEncoding.UTF8);
    M.IniFileNames.AddObject(AFile,A); M.IniFileNames.AddObject(BFile,B); M.ActIniFile:=A;
    A.WriteString(M.Str_SectionName_FileNames,M.Str_SectionTopic_OutputDir,'old-one'); A.UpdateFile;
    B.WriteString(M.Str_SectionName_FileNames,M.Str_SectionTopic_OutputDir,'old-two'); B.UpdateFile;
    M.GM_OutPutPath:='old-one'; F.EditOutputDirectory.Text:='old-one';
    F.EditOutputDirectory.Text:='display-only';
    Check(M.GM_OutPutPath='old-one','Programmatic refresh changes model');
    Check(B.ReadString(M.Str_SectionName_FileNames,M.Str_SectionTopic_OutputDir,'')='old-two','Display refresh changes scenario');
    F.EditOutputDirectory.SelectAll;
    NewDir:=RootDir+'\new-output';
    for I:=1 to Length(NewDir) do SendMessage(F.EditOutputDirectory.Handle, WM_CHAR, Ord(NewDir[I]), 0);
    Check(F.EditOutputDirectory.Text=NewDir,'Native edit text');
    Check(M.GM_OutPutPath=NewDir,'Immediate model update');
    Check(A.ReadString(M.Str_SectionName_FileNames,M.Str_SectionTopic_OutputDir,'')=NewDir,'Active cache updated');
    Check(B.ReadString(M.Str_SectionName_FileNames,M.Str_SectionTopic_OutputDir,'')=NewDir,'Batch cache updated');
    Disk:=TMyIniFile.Create(AFile,TEncoding.UTF8);
    try Check(Disk.ReadString(M.Str_SectionName_FileNames,M.Str_SectionTopic_OutputDir,'')='old-one','Keystrokes write partial paths'); finally Disk.Free; end;
    F.EditOutputDirectoryExit(F.EditOutputDirectory);
    Check(DirectoryExists(NewDir),'Completed output directory created');
    Disk:=TMyIniFile.Create(BFile,TEncoding.UTF8);
    try Check(Disk.ReadString(M.Str_SectionName_FileNames,M.Str_SectionTopic_OutputDir,'')=NewDir,'Completed edit persisted'); finally Disk.Free; end;
    TFile.WriteAllText(RootDir+'\result.txt', 'OutputDirectoryEditTest passed');
  except on E:Exception do begin TFile.WriteAllText(RootDir+'\result.txt', E.Message); Halt(1); end; end;
  F.Free; M.Free;
end.
