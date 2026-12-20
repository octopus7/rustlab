[CmdletBinding()]
param([string] $Engine = "$env:ProgramFiles\Epic Games\UE_5.9")
$ErrorActionPreference = 'Stop'
$projectDir = Split-Path -Parent $PSScriptRoot
$project = Join-Path $projectDir 'ClassicFXShowcase.uproject'
$version = Get-Content -LiteralPath "$Engine\Engine\Build\Build.version" -Raw | ConvertFrom-Json
if ($version.MajorVersion -ne 5 -or $version.MinorVersion -ne 9) {
    throw 'This project requires Unreal Engine 5.9.'
}
$ubt = Join-Path $Engine 'Engine\Binaries\DotNET\UnrealBuildTool\UnrealBuildTool.exe'
New-Item -ItemType Directory -Path "$projectDir\Saved\Logs", "$projectDir\Content" -Force | Out-Null
& $ubt ClassicFXShowcaseEditor Win64 Development "-Project=$project" -NoHotReloadFromIDE -NoUBA "-Log=$projectDir\Saved\Logs\Build.log"
if ($LASTEXITCODE -ne 0) { throw 'UE 5.9 editor build failed. See Saved/Logs/Build.log.' }
