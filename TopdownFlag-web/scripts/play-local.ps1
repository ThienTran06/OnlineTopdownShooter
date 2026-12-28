param(
    [string]$Godot = $env:GODOT_BIN,
    [int]$Port = 3012,
    [switch]$Rebuild
)
$ErrorActionPreference = 'Stop'
if (-not $Godot) {
    $editor = Get-Command godot -ErrorAction SilentlyContinue
    if ($editor) { $Godot = $editor.Source }
}
if (-not $Godot -or -not (Test-Path -LiteralPath $Godot -PathType Leaf)) {
    throw 'Pass -Godot with the full path of the Godot 4.7.2 console executable.'
}
$env:GODOT_BIN = (Resolve-Path -LiteralPath $Godot).Path
$env:PORT = "$Port"
$env:HOST = '127.0.0.1'
$env:TOPDOWNFLAG_ORIGIN = "http://127.0.0.1:$Port"
Set-Location (Join-Path $PSScriptRoot '..')
if ($Rebuild) {
    $project = (Resolve-Path '..').Path
    $export = Join-Path (Get-Location) 'public/game'
    New-Item -ItemType Directory -Path $export -Force | Out-Null
    & $env:GODOT_BIN --headless --path $project --import
    if ($LASTEXITCODE -ne 0) { throw 'Import failed.' }
    & $env:GODOT_BIN --headless --path $project --export-release 'Web Demo' (Join-Path $export 'index.html')
    if ($LASTEXITCODE -ne 0) { throw 'Godot Web export failed.' }
    npm.cmd run prepare:game
    if ($LASTEXITCODE -ne 0) { throw 'Game packaging failed.' }
    npm.cmd run build
    if ($LASTEXITCODE -ne 0) { throw 'Site build failed.' }
}
if (-not (Test-Path -LiteralPath 'public/game/release.json') -or -not (Test-Path -LiteralPath 'public/game/index.pck') -or -not (Test-Path -LiteralPath 'dist/index.html')) {
    throw 'Build first with -Rebuild and a Godot 4.7.2 Web export template.'
}
Write-Output "Outpost  $env:TOPDOWNFLAG_ORIGIN/play"
node server.mjs
