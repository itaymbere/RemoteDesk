; Script Inno Setup para RemoteDeskIT Agent (Windows 10/11)

#define MyAppName "RemoteDeskIT Agent"
#define MyAppVersion "0.0.1-beta"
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
LicenseFile=TERMOS_DE_USO.txt
InfoBeforeFile=PRIVACIDADE_SEGURANCA.txt

[Languages]
Name: "portuguese"; MessagesFile: "compiler:Languages\Portuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "startup"; Description: "Iniciar automaticamente com o Windows"; GroupDescription: "Opcoes:"

[Files]
Source: "..\target\release\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\start-windows.cmd"; DestDir: "{app}"; Flags: ignoreversion
Source: "icon.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "agent-windows-tray.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "powershell.exe"; Parameters: "-WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\agent-windows-tray.ps1"""; WorkingDir: "{app}"; IconFilename: "{app}\icon.ico"
Name: "{autodesktop}\{#MyAppName}"; Filename: "powershell.exe"; Parameters: "-WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\agent-windows-tray.ps1"""; WorkingDir: "{app}"; IconFilename: "{app}\icon.ico"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "RemoteDeskITAgent"; ValueData: """{app}\{#MyAppExeName}"""; Flags: uninsdeletevalue; Tasks: startup

[Run]
Filename: "cmd.exe"; Parameters: "/c where ffmpeg >nul 2>&1 || winget install Gyan.FFmpeg --silent --accept-package-agreements --accept-source-agreements"; StatusMsg: "Verificando/instalando FFmpeg..."; Flags: runhidden waituntilterminated
Filename: "powershell.exe"; Parameters: "-WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\agent-windows-tray.ps1"""; WorkingDir: "{app}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[Code]
var
  ConfigPage: TInputQueryWizardPage;

procedure InitializeWizard;
begin
  ConfigPage := CreateInputQueryPage(wpSelectTasks,
    'Configuracao do Servidor',
    'Informe os dados de conexao com o servidor RemoteDeskIT',
    'Essas configuracoes serao salvas automaticamente em agent_config.json.');
  ConfigPage.Add('Server URL:', False);
  ConfigPage.Add('Host ID:', False);
  ConfigPage.Add('Host Name:', False);
  ConfigPage.Add('Host Token:', False);

  ConfigPage.Values[0] := 'http://192.168.0.113:8080/api.php';
  ConfigPage.Values[1] := Lowercase(ExpandConstant('{computername}'));
  ConfigPage.Values[2] := ExpandConstant('{computername}');
  ConfigPage.Values[3] := 'changeme-token';
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  JsonContent: String;
begin
  if CurStep = ssPostInstall then
  begin
    JsonContent := '{' + #13#10 +
      '  "server_url": "' + ConfigPage.Values[0] + '",' + #13#10 +
      '  "host_id": "' + ConfigPage.Values[1] + '",' + #13#10 +
      '  "host_name": "' + ConfigPage.Values[2] + '",' + #13#10 +
      '  "host_token": "' + ConfigPage.Values[3] + '",' + #13#10 +
      '  "fps": 15,' + #13#10 +
      '  "bitrate": "1500k"' + #13#10 +
      '}';
    SaveStringToFile(ExpandConstant('{app}\agent_config.json'), JsonContent, False);
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ResultCode: Integer;
begin
  if CurUninstallStep = usUninstall then
  begin
    if MsgBox('Deseja remover o FFmpeg tambem?', mbConfirmation, MB_YESNO) = IDYES then
    begin
      Exec('cmd.exe', '/c winget uninstall Gyan.FFmpeg --silent', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    end;
  end;
end;
