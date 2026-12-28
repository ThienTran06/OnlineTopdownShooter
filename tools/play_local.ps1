# Run from PowerShell. This starts only a local loopback match.
[CmdletBinding()]
param(
    [string]$Godot = '',
    [ValidateRange(1024,65535)][int]$Port = 9086,
    [switch]$Preview
)
$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (-not $Godot) {
    $Godot = Join-Path $project '..\..\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'
    if (-not (Test-Path -LiteralPath $Godot)) {
        $Godot = (Get-Command godot -CommandType Application).Source
    }
}
$Godot = (Resolve-Path -LiteralPath $Godot).Path
$logs = Join-Path $env:TEMP ("TopdownFlag-{0}-{1}" -f $Port,(Get-Date -Format yyyyMMdd-HHmmss))
New-Item -ItemType Directory -Path $logs -Force | Out-Null
$scene = 'res://game/network/local_session.tscn'
if ([System.Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains $Port) {
    throw "Port $Port is busy. Close the other clients or choose -Port 9087."
}
Write-Output "Outpost local 127.0.0.1:$Port | logs $logs"
$serverLog = Join-Path $logs 'server.log'
$server = Start-Process -FilePath $Godot -WorkingDirectory $project -WindowStyle Hidden -PassThru -ArgumentList @(
    '--path', '.', '--headless', '--log-file', ('"{0}"' -f $serverLog), $scene, '--', '--server', '--close-empty', "--port=$Port"
)
function Wait-OutpostLog([string]$Pattern) {
    for ($i = 0; $i -lt 120; $i++) {
        if ($server.HasExited) { throw "Server stopped. See $serverLog" }
        if ((Test-Path -LiteralPath $serverLog) -and (Select-String -LiteralPath $serverLog -Quiet -Pattern $Pattern)) { return }
        Start-Sleep -Milliseconds 150
    }
    throw "Timed out waiting for $Pattern. See $logs"
}
Wait-OutpostLog 'LISTEN'
Write-Output "Server PID $($server.Id)"
foreach ($index in 0,1) {
    $clientLog = Join-Path $logs "client-$index.log"
    $options = @('--path', '.', '--windowed', '--resolution', '900x520', '--max-fps', '60',
        '--log-file', ('"{0}"' -f $clientLog), $scene, '--', "--tile=$index", "--port=$Port")
    if ($Preview) { $options += '--preview' }
    $client = Start-Process -FilePath $Godot -WorkingDirectory $project -WindowStyle Normal -PassThru -ArgumentList $options
    Write-Output "Client $index PID $($client.Id)"
    Wait-OutpostLog "seat=$index"
}
Write-Output 'Match ready. Close both windows to stop the local server.'
