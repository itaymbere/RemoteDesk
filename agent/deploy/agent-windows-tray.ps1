Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$AppDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ExePath = Join-Path $AppDir "ag-remotedesk-agent.exe"
if (-not (Test-Path $ExePath)) {
    $DevExe = Join-Path (Split-Path $AppDir -Parent) "target\release\ag-remotedesk-agent.exe"
    if (Test-Path $DevExe) { $ExePath = $DevExe }
}
$CfgPath = Join-Path $AppDir "agent_config.json"
$IconPath = Join-Path $AppDir "icon.ico"

$script:AgentProc = $null

function Start-Agent {
    if ($script:AgentProc -and -not $script:AgentProc.HasExited) { return }
    if (-not (Test-Path $ExePath)) {
        [System.Windows.Forms.MessageBox]::Show("Executavel nao encontrado: $ExePath", "RemoteDeskIT")
        return
    }
    $script:AgentProc = Start-Process -FilePath $ExePath -WorkingDirectory (Split-Path -Parent $ExePath) -WindowStyle Hidden -PassThru
}

function Stop-Agent {
    Get-Process -Name "ag-remotedesk-agent" -ErrorAction SilentlyContinue | Stop-Process -Force
    $script:AgentProc = $null
}

function Show-ConfigDialog {
    $cfg = @{
        server_url = "http://localhost:8080/api.php"
        host_id    = $env:COMPUTERNAME.ToLower()
        host_name  = $env:COMPUTERNAME
        host_token = "changeme-token"
        fps        = 15
        bitrate    = "1500k"
    }
    if (Test-Path $CfgPath) {
        try {
            $loaded = Get-Content $CfgPath -Raw | ConvertFrom-Json
            if ($loaded.server_url) { $cfg.server_url = $loaded.server_url }
            if ($loaded.host_id)    { $cfg.host_id    = $loaded.host_id }
            if ($loaded.host_name)  { $cfg.host_name  = $loaded.host_name }
            if ($loaded.host_token) { $cfg.host_token = $loaded.host_token }
            if ($loaded.fps)        { $cfg.fps        = $loaded.fps }
            if ($loaded.bitrate)    { $cfg.bitrate    = $loaded.bitrate }
        } catch {}
    }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = "RemoteDeskIT - Configuracoes"
    $form.Size = New-Object System.Drawing.Size(420, 310)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = "FixedDialog"
    $form.MaximizeBox = $false

    $fields = @(
        @{ Label = "Server URL:"; Key = "server_url"; Y = 20 },
        @{ Label = "Host ID:";    Key = "host_id";    Y = 55 },
        @{ Label = "Host Name:";  Key = "host_name";  Y = 90 },
        @{ Label = "Host Token:"; Key = "host_token"; Y = 125 },
        @{ Label = "FPS:";        Key = "fps";        Y = 160 },
        @{ Label = "Bitrate:";    Key = "bitrate";    Y = 195 }
    )
    $boxes = @{}
    foreach ($f in $fields) {
        $lbl = New-Object System.Windows.Forms.Label
        $lbl.Text = $f.Label
        $lbl.Location = New-Object System.Drawing.Point(15, $f.Y)
        $lbl.Size = New-Object System.Drawing.Size(90, 22)
        $form.Controls.Add($lbl)

        $tb = New-Object System.Windows.Forms.TextBox
        $tb.Text = [string]$cfg[$f.Key]
        $tb.Location = New-Object System.Drawing.Point(110, $f.Y)
        $tb.Size = New-Object System.Drawing.Size(280, 22)
        $form.Controls.Add($tb)
        $boxes[$f.Key] = $tb
    }

    $btnSave = New-Object System.Windows.Forms.Button
    $btnSave.Text = "Salvar e Reiniciar"
    $btnSave.Location = New-Object System.Drawing.Point(110, 235)
    $btnSave.Size = New-Object System.Drawing.Size(140, 28)
    $btnSave.Add_Click({
        $newCfg = [ordered]@{
            server_url = $boxes["server_url"].Text.Trim()
            host_id    = $boxes["host_id"].Text.Trim()
            host_name  = $boxes["host_name"].Text.Trim()
            host_token = $boxes["host_token"].Text.Trim()
            fps        = [int]$boxes["fps"].Text
            bitrate    = $boxes["bitrate"].Text.Trim()
        }
        $newCfg | ConvertTo-Json | Set-Content -Path $CfgPath -Encoding UTF8
        Stop-Agent
        Start-Agent
        $form.Close()
    })
    $form.Controls.Add($btnSave)
    [void]$form.ShowDialog()
}

$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Text = "RemoteDeskIT Agent"
$tray.Icon = [System.Drawing.SystemIcons]::Application
if (Test-Path $IconPath) {
    try { $tray.Icon = New-Object System.Drawing.Icon($IconPath) } catch {}
}
$tray.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip

$miStart = New-Object System.Windows.Forms.ToolStripMenuItem("Iniciar Agente")
$miStart.Add_Click({ Start-Agent })
[void]$menu.Items.Add($miStart)

$miStop = New-Object System.Windows.Forms.ToolStripMenuItem("Parar Agente")
$miStop.Add_Click({ Stop-Agent })
[void]$menu.Items.Add($miStop)

$miRestart = New-Object System.Windows.Forms.ToolStripMenuItem("Reiniciar Agente")
$miRestart.Add_Click({ Stop-Agent; Start-Agent })
[void]$menu.Items.Add($miRestart)

[void]$menu.Items.Add("-")

$miCfg = New-Object System.Windows.Forms.ToolStripMenuItem("Configuracoes...")
$miCfg.Add_Click({ Show-ConfigDialog })
[void]$menu.Items.Add($miCfg)

[void]$menu.Items.Add("-")

$miExit = New-Object System.Windows.Forms.ToolStripMenuItem("Sair")
$miExit.Add_Click({
    Stop-Agent
    $tray.Visible = $false
    [System.Windows.Forms.Application]::Exit()
})
[void]$menu.Items.Add($miExit)

$tray.ContextMenuStrip = $menu
Start-Agent
[System.Windows.Forms.Application]::Run()
