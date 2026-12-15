# Build a fresh editor-only project from a General SFX --export folder.
# The destination project is deliberately outside this script's responsibilities.
[CmdletBinding()]
param(
    [string[]] $Ids,
    [string] $Engine = "$env:ProgramFiles\Epic Games\UE_5.8",
    [string] $BuildRoot = (Join-Path $PSScriptRoot 'Builds')
)

$ErrorActionPreference = 'Stop'
$export = Split-Path -Parent $PSScriptRoot
$ubt = Join-Path $Engine 'Engine\Binaries\DotNET\UnrealBuildTool\UnrealBuildTool.exe'
$editor = Join-Path $Engine 'Engine\Binaries\Win64\UnrealEditor.exe'
foreach ($program in $ubt, $editor) {
    if (!(Test-Path -LiteralPath $program -PathType Leaf)) { throw "Missing $program. Set -Engine to the UE 5.8 installation." }
}

$available = @(Get-ChildItem -LiteralPath $export -Directory | Where-Object {
    $_.Name -cmatch '^[a-z0-9][a-z0-9_-]*$' -and
    (Test-Path -LiteralPath (Join-Path $_.FullName "$($_.Name)_niagara.toml") -PathType Leaf)
} | ForEach-Object { $_.Name })
if (!$Ids) { $Ids = $available }
if (!$Ids) { throw "No exported World effects found in $export" }
$Ids = @($Ids | Select-Object -Unique)
foreach ($id in $Ids) {
    if ($available -cnotcontains $id) { throw "Unknown World effect '$id'." }
}
if (!(Test-Path -LiteralPath (Join-Path $export 'import_world.py') -PathType Leaf)) {
    throw 'Start with a complete generalsfx --export folder.'
}

$parent = [IO.Directory]::CreateDirectory($BuildRoot).FullName
$run = Join-Path $parent ('UE-' + [Guid]::NewGuid().ToString('N').Substring(0, 10))
New-Item -ItemType Directory -Path $run | Out-Null
Write-Host "Building $($Ids.Count) World effect(s) in $run"
$module = Join-Path $run 'Source\GeneralFXBuilder'
New-Item -ItemType Directory -Path $module | Out-Null
New-Item -ItemType Directory -Path "$run\Config" | Out-Null
New-Item -ItemType Directory -Path "$run\Content" | Out-Null
$project = Join-Path $run 'GeneralFXBuilder.uproject'
Copy-Item -LiteralPath "$PSScriptRoot\GeneralFXBuilder.uproject.in" -Destination $project
Copy-Item -LiteralPath "$PSScriptRoot\GeneralFXBuilderEditor.Target.cs" -Destination "$run\Source"
foreach ($name in 'GeneralFXBuilder.cpp', 'GeneralFXBuilder.h', 'GeneralFXBuilder.Build.cs') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $module
}
foreach ($name in 'generate.py', 'materials.py', 'sequences.py', 'Playback.hlsl') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $run
}
@{ export = $export; ids = @($Ids) } | ConvertTo-Json | Set-Content -LiteralPath "$run\request.json" -Encoding UTF8
@"
[DerivedDataCacheGraphs]
SFXLocal=(EnginePak=InstalledEnginePak, Local(Path=%GAMEDIR%DerivedDataCache, DeleteUnused=false))

[/Script/EngineSettings.GameMapsSettings]
GameDefaultMap=/Engine/Maps/Entry
EditorStartupMap=/Engine/Maps/Entry
"@ | Set-Content -LiteralPath "$run\Config\DefaultEngine.ini" -Encoding ASCII

& $ubt GeneralFXBuilderEditor Win64 Development "-Project=$project" -NoHotReloadFromIDE -NoUBA "-Log=$run\Build.log"
if ($LASTEXITCODE) { throw "C++ build failed. See $run\Build.log" }

# Sequencer evaluates spawnables in an editor world. A NullRHI commandlet
# does not provide the active Niagara GPU simulation needed by these tracks.
$log = Join-Path $run 'Generate.log'
# The UE Python argument parser interprets backslash sequences such as \t.
$scriptPath = (Join-Path $run 'generate.py').Replace('\', '/')
$arguments = @(
    ('"' + $project + '"'), ('-ExecutePythonScript="' + $scriptPath + '"'),
    ('-UserDir="' + $run + '\User"'), ('-abslog="' + $log + '"'),
    '-unattended', '-RenderOffscreen', '-d3d12', '-NoShaderDistribution',
    '-NoSplash', '-NoRestoreOpenAssetTabs', '-NoLoadStartupPackages',
    '-NoSourceControl', '-NoSound', '-nop4', '-NoCrashDialog', '-NoLiveCoding',
    '-NoAnalytics', '-nozenautolaunch', '-ddc=SFXLocal'
)
$process = Start-Process -FilePath $editor -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
$result = Join-Path $run 'result.json'
if ($process.ExitCode -ne 0 -or !(Test-Path -LiteralPath $result -PathType Leaf) -or
    (Select-String -LiteralPath $log -Pattern ': Error:|Fatal error|Failed to compile Material' -Quiet)) {
    Select-String -LiteralPath $log -Pattern 'LogPython: Error|: Error:|Fatal error|Failed to compile Material' |
        Select-Object -Last 16 | ForEach-Object { Write-Host $_.Line }
    throw "UE generation failed. See $log"
}
$summary = Get-Content -LiteralPath $result -Raw | ConvertFrom-Json
Write-Host "$($summary.assets) assets created. Copy Content/GeneralSFX with the folder structure intact."
Write-Output "$run\Content\GeneralSFX"
