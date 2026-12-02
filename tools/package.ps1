#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot '../dist'),
    [string]$CompanionBin,
    [switch]$SkipPlaythrough
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'payload.ps1')

$payload = @(Get-FlappyDronePayload)
$output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
[void][IO.Directory]::CreateDirectory($output)
$destination = Join-Path $output 'FlappyDrone-EdgeTX.zip'
$stage = Join-Path $output ('.flappy-drone-' + [guid]::NewGuid().ToString('N') + '.tmp')
# Store a fixed DOS-compatible timestamp because ZIP fields omit timezone information.
$timestamp = [DateTimeOffset]::new(2000, 1, 1, 0, 0, 0, [TimeSpan]::Zero)

try {
    $archive = [IO.Compression.ZipFile]::Open($stage, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($item in $payload) {
            $entry = $archive.CreateEntry($item.RelativePath, [IO.Compression.CompressionLevel]::NoCompression)
            $entry.LastWriteTime = $timestamp
            $entry.ExternalAttributes = 0
            $source = [IO.File]::OpenRead($item.Source)
            try {
                $stream = $entry.Open()
                try { $source.CopyTo($stream) } finally { $stream.Dispose() }
            } finally { $source.Dispose() }
        }
    } finally { $archive.Dispose() }

    $verified = Open-FlappyDroneArchive $stage $payload
    $verified.Dispose()
    [IO.File]::Move($stage, $destination, $true)
} finally {
    if ([IO.File]::Exists($stage)) { [IO.File]::Delete($stage) }
}
Write-Output "Packaged and verified $($payload.Count) files at $destination"
& (Join-Path $PSScriptRoot 'export-arcade.ps1') -OutputDirectory $output

if (-not $SkipPlaythrough) {
    $capture = @{
        ZipPath = $destination
        VideoPath = Join-Path $output 'FlappyDrone-Playthrough.mp4'
        RecordPlaythrough = $true
    }
    if ($PSBoundParameters.ContainsKey('CompanionBin')) { $capture.CompanionBin = $CompanionBin }
    & (Join-Path $PSScriptRoot 'native-tx15/run.ps1') @capture
}
