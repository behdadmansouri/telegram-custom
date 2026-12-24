; Telegram Custom installer, adapted from tdesktop's Telegram/build/setup.iss.
; Per user, no administrator rights, own AppId, so it lives next to the
; official app. Not signed: we have no code signing certificate.
; ISCC /DAppVersion=7.5.2 /DBuild=b1 /DDist=<app folder> /DTree=<tdesktop> /DOut=<folder> /DOutName=<name> setup.iss

#define AppName "Telegram Custom"
#define AppExe "TelegramCustom.exe"
#define AppUrl "https://github.com/behdadmansouri/telegram-custom"

[Setup]
; Same GUID as AppId in patch 0015 (core/version.h).
AppId={{ABFC8282-C77C-4258-ACA7-E0F184637739}
AppName={#AppName}
AppVersion={#AppVersion} {#Build}
AppVerName={#AppName} {#AppVersion} {#Build}
AppPublisher=Telegram Custom (unofficial, not affiliated with Telegram)
AppPublisherURL={#AppUrl}
AppSupportURL={#AppUrl}
AppUpdatesURL={#AppUrl}/releases
VersionInfoVersion={#AppVersion}.0
DefaultDirName={userappdata}\{#AppName}
DefaultGroupName={#AppName}
AllowNoIcons=yes
DisableDirPage=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=force
SetupIconFile={#Tree}\Telegram\Resources\art\icon256.ico
UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\{#AppExe}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
OutputDir={#Out}
OutputBaseFilename={#OutName}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "it";      MessagesFile: "compiler:Languages\Italian.isl"
Name: "es";      MessagesFile: "compiler:Languages\Spanish.isl"
Name: "de";      MessagesFile: "compiler:Languages\German.isl"
Name: "nl";      MessagesFile: "compiler:Languages\Dutch.isl"
Name: "pt_BR";   MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "ru";      MessagesFile: "compiler:Languages\Russian.isl"
Name: "fr";      MessagesFile: "compiler:Languages\French.isl"
Name: "ua";      MessagesFile: "compiler:Languages\Ukrainian.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#Dist}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
; The app looks for exactly this Start Menu path (patch 0015) to show notifications.
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"
Name: "{userdesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Registry]
; Written by the app itself (link handler registration); removed with it.
Root: HKCU; Subkey: "Software\TelegramCustom"; Flags: dontcreatekey uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\tgcustom.tg"; Flags: dontcreatekey uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\tgcustom.ton"; Flags: dontcreatekey uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\tgcustom.tonsite"; Flags: dontcreatekey uninsdeletekey
Root: HKCU; Subkey: "Software\RegisteredApplications"; ValueType: none; ValueName: "{#AppName}"; Flags: dontcreatekey uninsdeletevalue

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

; Like the official uninstaller, this removes the local data (login, cache).
; Cloud chats are on Telegram's servers. PrepareToInstall below keeps {app}
; from ever being the official app's folder.
[UninstallDelete]
Type: files; Name: "{app}\log.txt"
Type: files; Name: "{app}\log_start*.txt"
Type: filesandordirs; Name: "{app}\DebugLogs"
Type: filesandordirs; Name: "{app}\tdata"
Type: filesandordirs; Name: "{app}\tdumps"
Type: filesandordirs; Name: "{app}\modules"
Type: dirifempty; Name: "{app}"

[Code]
function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  if FileExists(ExpandConstant('{app}\Telegram.exe'))
      or (CompareText(ExpandConstant('{app}'), ExpandConstant('{userappdata}\Telegram Desktop')) = 0) then
    Result := 'This folder belongs to the official Telegram Desktop. Please go back and choose another one, so the two apps keep their data apart.';
end;

// tg:// and friends: only when they still open this copy of the app.
procedure RemoveLinkHandler(Protocol: String);
var
  Key, Command: String;
begin
  Key := 'Software\Classes\' + Protocol;
  if RegQueryStringValue(HKEY_CURRENT_USER, Key + '\shell\open\command', '', Command)
      and (Pos(Lowercase(ExpandConstant('{app}\{#AppExe}')), Lowercase(Command)) > 0) then
    RegDeleteKeyIncludingSubkeys(HKEY_CURRENT_USER, Key);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ResultCode: Integer;
begin
  if CurUninstallStep = usUninstall then
  begin
    // Quits a running copy, removes its autostart and Send To links.
    Exec(ExpandConstant('{app}\{#AppExe}'), '-cleanup', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    RemoveLinkHandler('tg');
    RemoveLinkHandler('ton');
    RemoveLinkHandler('tonsite');
  end;
end;
