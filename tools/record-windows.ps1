#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$ZipPath = (Join-Path $PSScriptRoot '../dist/FlappyDrone-Windows-x64.zip'),
    [string]$VideoPath = (Join-Path $PSScriptRoot '../dist/FlappyDrone-Windows-Playthrough.mp4')
)

$ErrorActionPreference = 'Stop'
if (!$IsWindows -or ![Environment]::Is64BitProcess) { throw 'Use 64-bit PowerShell 7 on Windows.' }
$project = Split-Path -Parent $PSScriptRoot
$sources = Join-Path $project 'windows/tests'
$root = [IO.Directory]::CreateDirectory((Join-Path $project ('.build/windows-recording-' + [guid]::NewGuid().ToString('N')))).FullName
$player = Join-Path $root 'player'
$frames = [IO.Directory]::CreateDirectory((Join-Path $root 'capture')).FullName
$destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($VideoPath)
$compiler = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
$ffmpeg = (Get-Command ffmpeg -CommandType Application -ErrorAction Stop).Source
$ffprobe = (Get-Command ffprobe -CommandType Application -ErrorAction Stop).Source

Expand-Archive -LiteralPath (Resolve-Path -LiteralPath $ZipPath).ProviderPath -DestinationPath $player
$model = [IO.File]::ReadAllText((Join-Path $project 'tools/human-pilot.lua'))
$flight = [IO.File]::ReadAllText((Join-Path $project 'sd/SCRIPTS/FlappyDrone/flight.lua'))
$steps = [IO.File]::ReadAllText((Join-Path $sources 'flight-plan.lua'))
$plan = Join-Path $root 'flight-plan.lua'
[IO.File]::WriteAllText($plan, "local model = (function()`n$model`nend)()`nlocal flight = (function()`n$flight`nend)()`n$steps")
$capture = Join-Path $player 'RecordWindows.exe'
& $compiler /nologo /optimize+ /platform:x64 /reference:System.Drawing.dll /reference:System.Windows.Forms.dll "/out:$capture" (Join-Path $sources 'RecordWindows.cs')
if ($LASTEXITCODE -ne 0) { throw 'Could not compile the Windows capture driver.' }
& $capture $player $plan $frames
if ($LASTEXITCODE -ne 0) { throw 'The packaged Windows capture failed.' }

$video = Join-Path $root 'playthrough.mp4'
& $ffmpeg -hide_banner -loglevel error -framerate 30 -i (Join-Path $frames 'frame-%04d.png') `
    -i (Join-Path $frames 'capture.wav') -c:v libx264 -preset fast -crf 18 -pix_fmt yuv420p `
    -c:a aac -b:a 96k -movflags +faststart -shortest $video
if ($LASTEXITCODE -ne 0) { throw 'Could not encode the Windows playthrough.' }
$probe = & $ffprobe -v error -show_entries 'stream=codec_type:format=duration' -of json $video | ConvertFrom-Json
if ($LASTEXITCODE -ne 0 -or $probe.streams.codec_type -notcontains 'video' -or $probe.streams.codec_type -notcontains 'audio' `
    -or [double]$probe.format.duration -le 0 -or [double]$probe.format.duration -gt 180) {
    throw 'The recording must contain video and sound and run for no more than three minutes.'
}
[void][IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
[IO.File]::Move($video, $destination, $true)
Write-Output "Windows playthrough with game audio ($($probe.format.duration) seconds): $destination"
