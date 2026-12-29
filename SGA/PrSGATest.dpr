program PrSGATest;

uses
  Forms,
  FormSGATest in 'FormSGATest.pas' {FormMod2},
  UFORMMOD in '..\UFORMMOD.pas' {FormMod};

{$R *.RES}

begin
  Application.Initialize;
  Application.CreateForm(TFormMod2, FormMod2);
  Application.CreateForm(TFormMod, FormMod);
  Application.Run;
end.
