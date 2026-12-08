; Script Inno Setup para RemoteDeskIT Agent (Windows 10/11)

#define MyAppName "RemoteDeskIT Agent"
#define MyAppVersion "0.0.1"
#define MyAppPublisher "RemoteDeskIT"
#define MyAppExeName "ag-remotedesk-agent.exe"

[Setup]
AppId={{8E9A4B12-4F3C-4B9E-9A1D-7C2E5F8A1234}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\RemoteDeskIT
DefaultGroupName={#MyAppName}
OutputDir=..\..\dist
OutputBaseFilename=RemoteDeskIT-Agent-Setup-{#MyAppVersion}
Compression=lzma
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
SetupIconFile=icon.ico

[Languages]
Name: "portuguese"; MessagesFile: "compiler:Languages\Portuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "startup"; Description: "Iniciar automaticamente com o Windows"; GroupDescription: "Opcoes:"

[Files]
Source: "..\target\release\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\start-windows.cmd"; DestDir: "{app}"; Flags: ignoreversion
Source: "icon.ico"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\icon.ico"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\icon.ico"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "RemoteDeskITAgent"; ValueData: """{app}\{#MyAppExeName}"""; Flags: uninsdeletevalue; Tasks: startup

[Run]
Filename: "cmd.exe"; Parameters: "/c where ffmpeg >nul 2>&1 || winget install Gyan.FFmpeg --silent --accept-package-agreements --accept-source-agreements"; StatusMsg: "Verificando/instalando FFmpeg..."; Flags: runhidden waituntilterminated
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
