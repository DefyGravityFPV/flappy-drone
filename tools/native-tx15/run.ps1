#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$CompanionBin = (Join-Path ${env:ProgramFiles(x86)} 'EdgeTX/Companion 3.0/bin'),
    [string]$ZipPath = (Join-Path $PSScriptRoot '../../dist/FlappyDrone-EdgeTX.zip'),
    [string]$OutputRoot = (Join-Path $PSScriptRoot '../../.build/native-tx15'),
    [string]$VideoPath = (Join-Path $PSScriptRoot '../../dist/FlappyDrone-Playthrough.mp4'),
    [switch]$MeasureLua,
    [switch]$MissingMenuStrip,
    [switch]$MissingPlayfield,
    [switch]$RecordPlaythrough,
    [switch]$ScoreReset
)

$ErrorActionPreference = 'Stop'
if (-not $IsWindows -or -not [Environment]::Is64BitProcess) {
    throw 'Use 64-bit PowerShell 7 on Windows.'
}
if ($RecordPlaythrough) {
    if ($MeasureLua -or $MissingMenuStrip -or $MissingPlayfield) {
        throw 'Record the release playthrough separately from the Lua and missing-art probes.'
    }
    [void](Get-Command ffmpeg, ffprobe -CommandType Application)
}
if ($ScoreReset -and ($RecordPlaythrough -or $MeasureLua -or $MissingMenuStrip -or $MissingPlayfield)) {
    throw 'Run the score reset replay separately from recording and art probes.'
}

$bin = (Resolve-Path -LiteralPath $CompanionBin).ProviderPath
# The managed host calls C++ exports using the layouts verified for this build.
$testedHashes = [ordered]@{
    'libedgetx-tx15-simulator.dll' = '8AD491A795E65D2D6EB0CF89A837AA555E6EC8221191F75E613DF28E3FB33C55'
    'Qt6Core.dll' = 'B95236241CE0B825857064A386B9A22B0F28FA24F3E246AD63528E87C2688B94'
    'SDL2.dll' = '019FA5E93340EFEB1D75153E97B5D46D624643843DA6A889FCC426B314F8F709'
}
foreach ($name in $testedHashes.Keys) {
    if ((Get-FileHash -LiteralPath (Join-Path $bin $name)).Hash -cne $testedHashes[$name]) {
        throw "Expected the verified Windows Companion 3.0.0 build (22b948b2) for $name."
    }
}

if ($RecordPlaythrough -and -not $PSBoundParameters.ContainsKey('ZipPath')) {
    & (Join-Path $PSScriptRoot '../package.ps1') -SkipPlaythrough
}

$run = Join-Path $OutputRoot ('run-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$run = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($run)
$card = Join-Path $run 'sd'
if ($card -match '[^\u0000-\u00ff]') {
    throw 'Choose an output path representable in Latin-1 for this Companion build.'
}
foreach ($folder in 'RADIO', 'MODELS', 'THEMES', 'WIDGETS', 'SCRIPTS/TOOLS') {
    [void][IO.Directory]::CreateDirectory((Join-Path $card $folder))
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'radio.yml') -Destination (Join-Path $card 'RADIO/radio.yml')
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'model.yml') -Destination (Join-Path $card 'MODELS/model1.yml')
'2.12.6' | Set-Content -LiteralPath (Join-Path $card 'edgetx.sdcard.version') -Encoding utf8NoBOM

& (Join-Path $PSScriptRoot '../deploy.ps1') -SdRoot $card -ZipPath $ZipPath -NoEject
if ($MissingMenuStrip) {
    $missing = Join-Path $card 'SCRIPTS/FlappyDrone/menu-6.bmp'
    if (-not [IO.File]::Exists($missing)) { throw 'The tested package must contain all menu strips.' }
    [IO.File]::Delete($missing)
    Write-Output 'Removed menu-6.bmp from this disposable simulator copy.'
}
if ($MissingPlayfield) {
    $missing = Join-Path $card 'SCRIPTS/FlappyDrone/playfield.bmp'
    if (-not [IO.File]::Exists($missing)) { throw 'The tested package must contain the playfield bitmap.' }
    [IO.File]::Delete($missing)
    Write-Output 'Removed playfield.bmp from this disposable simulator copy.'
}
if ($MeasureLua) {
    $launcher = Join-Path $card 'SCRIPTS/TOOLS/Flappy Drone.lua'
    $source = [IO.File]::ReadAllText($launcher).TrimEnd()
    $entry = 'return { init = init, run = run }'
    if (-not $source.EndsWith($entry, [StringComparison]::Ordinal)) {
        throw 'The test probe could not locate the launcher entry.'
    }
    $probe = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'measure.lua') -Raw
    [IO.File]::WriteAllText($launcher, $source.Substring(0, $source.Length - $entry.Length) + $probe)
    Write-Output 'Lua tracing is enabled on this disposable simulator copy.'
}
Add-Type -Path (Join-Path $PSScriptRoot 'NativeTx15.cs'), (Join-Path $PSScriptRoot 'Playthrough.cs')
Write-Output "Companion 3.0.0 (22b948b2) TX-15 simulator. Isolated SD and captures at $run"
[FlappyDroneNativeTx15]::Run($bin, $card, $run, $MissingMenuStrip.IsPresent, $RecordPlaythrough.IsPresent, $MissingPlayfield.IsPresent, $ScoreReset.IsPresent)
if ($MeasureLua) {
    Get-Content -LiteralPath (Join-Path $card 'SCRIPTS/FlappyDrone/measure.txt')
}
if ($RecordPlaythrough) {
    & (Join-Path $PSScriptRoot 'encode-playthrough.ps1') -Take $run -VideoPath $VideoPath
    [IO.File]::Delete((Join-Path $run 'lcd.rgb565'))
    [IO.File]::Delete((Join-Path $run 'sim-audio.pcm'))
}
