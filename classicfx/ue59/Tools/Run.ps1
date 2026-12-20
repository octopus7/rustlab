[CmdletBinding()]
param(
    [ValidateSet('Import','Stage','Preview','Record','Frames')] [string] $Mode = 'Import',
    [string] $Engine = "$env:ProgramFiles\Epic Games\UE_5.9",
    [string] $BakeRoot = "$PSScriptRoot\..\Bake",
    [string] $CaptureRoot = "$PSScriptRoot\..\..\captures\ue59",
    [ValidateSet('Eye','Bird','Cut')] [string] $View = 'Eye',
    [ValidateRange(0,299)] [int] $StartFrame = 0,
    [ValidateRange(1,300)] [int] $FrameCount = 300,
    [switch] $UHD,
    [switch] $NoDistortion
)
$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $PSScriptRoot
$project = Join-Path $dir 'ClassicFXShowcase.uproject'
$version = Get-Content -LiteralPath "$Engine\Engine\Build\Build.version" -Raw | ConvertFrom-Json
if ($version.MajorVersion -ne 5 -or $version.MinorVersion -ne 9) {
    throw 'Unreal Engine 5.9 is required.'
}
$editor = Join-Path $Engine 'Engine\Binaries\Win64\UnrealEditor.exe'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$log = Join-Path $dir "Saved\Logs\$Mode-$stamp.log"
$arguments = @(('"' + $project + '"'))
$generate = $Mode -in 'Import','Stage'
if ($generate) {
    $source = (Resolve-Path -LiteralPath $BakeRoot).Path
    if (!(Test-Path -LiteralPath "$source\manifest.toml")) { throw 'Missing bake manifest.' }
    $script = (Join-Path $PSScriptRoot 'import_bake.py').Replace('\','/')
    $arguments += @('/Engine/Maps/Entry', ('-ExecutePythonScript="' + $script + '"'))
    if ($Mode -eq 'Stage') { $arguments += '-ClassicFXStageOnly' }
} else {
    if (!(Test-Path -LiteralPath "$dir\Content\ClassicFX\Maps\Showcase.umap")) { throw 'Import the showcase first.' }
    $output = [IO.Directory]::CreateDirectory("$CaptureRoot\$View-$stamp").FullName
    $count = if ($Mode -eq 'Preview') { 1 } else { $FrameCount }
    $width = if ($UHD) { 3840 } else { 1280 }
    $height = if ($UHD) { 2160 } else { 720 }
    $arguments += @('/Game/ClassicFX/Maps/Showcase', '-game', '-windowed', '-ForceRes',
        "-ResX=$width", "-ResY=$height", '-NoScreenMessages', '-NoTextureStreaming',
        ('-ClassicFXCapture="' + $output + '"'), "-ClassicFXFrames=$count", '-ClassicFXFps=60',
        "-ClassicFXStartFrame=$StartFrame", "-ClassicFXView=$View", '-ExecCmds="r.ScreenshotDelegate 1"')
    if ($NoDistortion) { $arguments += '-ClassicFXNoDistortion' }
}
$arguments += @(('-UserDir="' + $dir + '\User"'), ('-abslog="' + $log + '"'),
    '-unattended', '-RenderOffscreen', '-d3d12', '-NoShaderDistribution', '-NoSplash',
    '-NoRestoreOpenAssetTabs', '-NoLoadStartupPackages', '-NoSourceControl', '-NoSound', '-nop4',
    '-NoCrashDialog', '-NoLiveCoding', '-NoAnalytics', '-nozenautolaunch', '-ddc=ClassicFXLocal')
Write-Host "UE 5.9 $Mode log $log"
$previous = $env:CLASSICFX_BAKE
try {
    if ($generate) { $env:CLASSICFX_BAKE = $source }
    $proc = Start-Process -FilePath $editor -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
} finally {
    $env:CLASSICFX_BAKE = $previous
}
$errors = 'LogPython: Error|LogShowcase: Error|LogClassicFXClip: Error|Fatal error|Failed to compile Material|ShaderCompileWorker failed'
if ($proc.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or (Select-String -LiteralPath $log -Pattern $errors -Quiet)) {
    Select-String -LiteralPath $log -Pattern $errors | Select-Object -Last 20 | ForEach-Object { Write-Host $_.Line }
    throw "Unreal $Mode failed. Inspect $log"
}
if ($generate) {
    if (!(Select-String -LiteralPath $log -Pattern 'CLASSICFX_IMPORT_OK' -Quiet)) { throw "Import did not complete. Check $log" }
    Write-Output "$dir\Content\ClassicFX"
} else {
    if (@(Get-ChildItem -LiteralPath $output -Filter '*.png').Count -ne $count) { throw "Incomplete capture. Check $log" }
    if ($Mode -eq 'Record') {
        & ffmpeg -loglevel error -n -framerate 60 -start_number 1 -i "$output\%04d.png" -frames:v $count -c:v libx264 -crf 15 -preset medium -pix_fmt yuv420p -movflags +faststart "$output\ClassicFX-UE59-$View-$($height)p.mp4"
        if ($LASTEXITCODE -ne 0) { throw 'FFmpeg encode failed.' }
    }
    Write-Output $output
}
