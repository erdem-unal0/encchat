; Inno Setup script for the encchat Windows installer.
;
; Build after `cargo build --release -p encchat-cli -p encchat-server`:
;   ISCC.exe /DAppVersion=0.1.0 packaging\windows\encchat.iss
;
; The installer is per-user (no admin prompt): it installs under
; %LOCALAPPDATA%\Programs\encchat, adds <app>\bin to the user PATH, and ships
; both the terminal client and the blind relay.

#ifndef AppVersion
  #define AppVersion "0.1.0"
#endif

[Setup]
AppId={{35B64D01-EBBD-486E-A7F8-61E4A7AB84A1}
AppName=encchat
AppVersion={#AppVersion}
AppVerName=encchat {#AppVersion}
AppPublisher=erdem-unal0
AppPublisherURL=https://github.com/erdem-unal0/encchat
AppSupportURL=https://github.com/erdem-unal0/encchat/issues
AppUpdatesURL=https://github.com/erdem-unal0/encchat/releases
DefaultDirName={localappdata}\Programs\encchat
DefaultGroupName=encchat
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=..\..\dist
OutputBaseFilename=encchat-{#AppVersion}-windows-x64-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
UninstallDisplayName=encchat {#AppVersion}
UninstallDisplayIcon={app}\bin\encchat.exe
ChangesEnvironment=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "addtopath"; Description: "Add encchat to my user PATH"; GroupDescription: "Integration:"; Flags: checkedonce

[Files]
Source: "..\..\target\release\encchat.exe"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "..\..\target\release\encchat-server.exe"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "..\..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\LICENSE-MIT"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\LICENSE-APACHE"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\encchat (terminal)"; Filename: "{cmd}"; Parameters: "/k ""{app}\bin\encchat.exe"" --help"; WorkingDir: "{userprofile}"; Comment: "Open a terminal with the encchat client"
Name: "{group}\Uninstall encchat"; Filename: "{uninstallexe}"

[Run]
Filename: "{cmd}"; Parameters: "/k ""{app}\bin\encchat.exe"" --help"; Description: "Open a terminal with encchat"; Flags: postinstall nowait skipifsilent unchecked

[Registry]
; PathAdded is set to 1 only when this installer actually edited the user PATH.
Root: HKCU; Subkey: "Software\encchat"; ValueType: dword; ValueName: "PathAdded"; ValueData: "0"; Flags: uninsdeletekey

[Code]
const
  EnvironmentKey = 'Environment';

function BinDir: string;
begin
  Result := ExpandConstant('{app}\bin');
end;

procedure AddToUserPath;
var
  OldPath, NewPath: string;
begin
  if not RegQueryStringValue(HKCU, EnvironmentKey, 'Path', OldPath) then
    OldPath := '';

  if Pos(';' + Lowercase(BinDir) + ';', ';' + Lowercase(OldPath) + ';') > 0 then
    Exit;

  if OldPath = '' then
    NewPath := BinDir
  else
    NewPath := OldPath + ';' + BinDir;

  if RegWriteExpandStringValue(HKCU, EnvironmentKey, 'Path', NewPath) then
    RegWriteDWordValue(HKCU, 'Software\encchat', 'PathAdded', 1);
end;

procedure RemoveFromUserPath;
var
  OldPath, NewPath: string;
  Added: Cardinal;
begin
  if not RegQueryDWordValue(HKCU, 'Software\encchat', 'PathAdded', Added) then
    Exit;
  if Added <> 1 then
    Exit;

  if not RegQueryStringValue(HKCU, EnvironmentKey, 'Path', OldPath) then
    Exit;

  // Wrap in ';' so only a complete PATH entry matches, then drop it.
  NewPath := ';' + OldPath + ';';
  StringChangeEx(NewPath, ';' + BinDir + ';', ';', True);
  if (Length(NewPath) > 0) and (NewPath[1] = ';') then
    Delete(NewPath, 1, 1);
  if (Length(NewPath) > 0) and (NewPath[Length(NewPath)] = ';') then
    Delete(NewPath, Length(NewPath), 1);

  RegWriteExpandStringValue(HKCU, EnvironmentKey, 'Path', NewPath);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and WizardIsTaskSelected('addtopath') then
    AddToUserPath;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  // usUninstall runs before the uninstaller removes the PathAdded marker.
  if CurUninstallStep = usUninstall then
    RemoveFromUserPath;
end;
