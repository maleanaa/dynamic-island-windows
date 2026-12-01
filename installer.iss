; Dynamic Island – Inno-Setup-Installer (pro Benutzer, ohne Admin)
; Build: build.ps1  ->  dist\DynamicIsland-Setup.exe

#define AppName      "Dynamic Island"
#define AppExe       "DynamicIsland.exe"
#define AppVersion   "1.3.0"
#define AppPublisher "Dynamic Island"

[Setup]
AppId={{4F2C9D71-8E3A-4B5C-9D6E-1A2B3C4D5E6F}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={localappdata}\DynamicIsland
DefaultGroupName={#AppName}
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=dist
OutputBaseFilename=DynamicIsland-Setup
Compression=lzma2
SolidCompression=yes
CloseApplications=yes
RestartApplications=no
UninstallDisplayIcon={app}\{#AppExe}
WizardStyle=modern
DisableProgramGroupPage=yes

[Tasks]
Name: "desktopicon"; Description: "Desktop-Verknüpfung erstellen"; GroupDescription: "Zusätzliche Verknüpfungen:"

[Files]
Source: "dist\DynamicIsland\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Registry]
; Autostart bei Windows-Anmeldung (wie install.ps1)
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; \
    ValueType: string; ValueName: "DynamicIsland"; ValueData: """{app}\{#AppExe}"""; Flags: uninsdeletevalue

[Code]
// Nach der Installation (auch stillschweigend beim Update) neu starten
procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
begin
  if CurStep = ssPostInstall then
    Exec(ExpandConstant('{app}\' + '{#AppExe}'), '', '', SW_SHOWNORMAL, ewNoWait, ResultCode);
end;
