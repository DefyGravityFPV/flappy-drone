#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Take,
    [Parameter(Mandatory)][string]$VideoPath
)

$ErrorActionPreference = 'Stop'
$culture = [Globalization.CultureInfo]::InvariantCulture
$capture = (Resolve-Path -LiteralPath $Take).ProviderPath
$frames = Join-Path $capture 'lcd.rgb565'
$audio = Join-Path $capture 'sim-audio.pcm'
$timing = Get-Content -LiteralPath (Join-Path $capture 'timing.txt')
$frameCount = [int]$timing[2]
$duration = $frameCount / 30
if ($frameCount -le 0 -or $duration -gt 180 -or (Get-Item -LiteralPath $frames).Length -ne $frameCount * 480 * 320 * 2) {
    throw 'Invalid framebuffer capture. Expected complete frames for a playthrough of up to three minutes.'
}

function Get-AudioCues([string[]]$InputOptions) {
    $messages = & ffmpeg -hide_banner -nostats -nostdin @InputOptions `
        -af 'silencedetect=noise=-45dB:d=0.06' -f null - 2>&1
    if ($LASTEXITCODE -ne 0) { throw "FFmpeg could not analyze the game audio. $($messages | Select-Object -Last 1)" }
    $onset = $null
    foreach ($match in [regex]::Matches(($messages -join "`n"), 'silence_(start|end): (\d+(?:\.\d+)?)')) {
        $time = [double]::Parse($match.Groups[2].Value, $culture)
        if ($match.Groups[1].Value -eq 'end') {
            $onset = $time
        } elseif ($null -ne $onset) {
            [pscustomobject]@{ Start = $onset; End = $time }
            $onset = $null
        }
    }
}

$events = @(Import-Csv -LiteralPath (Join-Path $capture 'events.csv') | ForEach-Object {
    [double]::Parse($_.time, $culture)
})
if ($events.Count -lt 2 -or $events[0] -lt 0 -or $events[-1] -gt $duration) {
    throw 'Invalid framebuffer cue timestamps.'
}
for ($i = 1; $i -lt $events.Count; $i++) {
    if ($events[$i] -le $events[$i - 1]) { throw 'Framebuffer cue timestamps must be in order.' }
}

$nativeAudio = @('-f', 's16le', '-ar', '32000', '-ac', '1', '-i', $audio)
$cues = @(Get-AudioCues $nativeAudio)
if ($cues.Count -ne $events.Count) {
    throw "Expected $($events.Count) captured game audio cues with a quiet tail. Found $($cues.Count) complete cues."
}

# The SDL audio clock and the framebuffer clock can slip during a take.
# Keep each original PCM cue and place it at its observed video event.
$samplesPerSecond = 32000
$sampleBytes = 2
$lead = 0.010
$tail = 0.020
$pcm = [IO.File]::ReadAllBytes($audio)
$aligned = [byte[]]::new([int][Math]::Ceiling($duration * $samplesPerSecond) * $sampleBytes)
for ($i = 0; $i -lt $events.Count; $i++) {
    $cue = $cues[$i]
    $preroll = [Math]::Min($lead, [Math]::Min($cue.Start, $events[$i]))
    $sourceStart = [int][Math]::Round(($cue.Start - $preroll) * $samplesPerSecond) * $sampleBytes
    $sourceEnd = [int][Math]::Round(($cue.End + $tail) * $samplesPerSecond) * $sampleBytes
    $targetStart = [int][Math]::Round(($events[$i] - $preroll) * $samplesPerSecond) * $sampleBytes
    $targetEnd = $aligned.Length
    if ($i + 1 -lt $events.Count) {
        $targetEnd = [int][Math]::Round(($events[$i + 1] - $lead) * $samplesPerSecond) * $sampleBytes
    }
    $count = [Math]::Min([Math]::Min($pcm.Length, $sourceEnd) - $sourceStart, $targetEnd - $targetStart)
    if ($count -le 0) { throw "Invalid audio span for video cue $($i + 1)." }
    [Buffer]::BlockCopy($pcm, $sourceStart, $aligned, $targetStart, $count)
}

$destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($VideoPath)
if ([IO.Path]::GetExtension($destination) -ine '.mp4') { throw 'The video path must end in .mp4.' }
$directory = [IO.Path]::GetDirectoryName($destination)
[void][IO.Directory]::CreateDirectory($directory)
$temporary = Join-Path $directory ('.flappy-drone-' + [guid]::NewGuid().ToString('N'))
$stage = "$temporary.mp4"
$alignedAudio = "$temporary.tmp"

try {
    [IO.File]::WriteAllBytes($alignedAudio, $aligned)
    & ffmpeg -hide_banner -loglevel error -nostdin `
        -f rawvideo -pixel_format rgb565le -video_size 480x320 -framerate 30 -i $frames `
        -f s16le -ar $samplesPerSecond -ac 1 -i $alignedAudio -map 0:v:0 -map 1:a:0 `
        -vf 'scale=960:640:flags=neighbor,format=yuv420p' `
        -af 'apad,aresample=48000' -c:v libx264 -preset medium -crf 17 -tune animation -c:a aac -b:a 96k `
        -movflags +faststart -t $duration.ToString('F6', $culture) $stage
    if ($LASTEXITCODE -ne 0) { throw 'FFmpeg could not encode the playthrough.' }

    $audible = @(Get-AudioCues @('-i', $stage, '-map', '0:a:0'))
    if ($audible.Count -ne $events.Count) { throw 'The encoded video has the wrong number of game audio cues.' }
    $maxDelta = 0.0
    for ($i = 0; $i -lt $events.Count; $i++) {
        $maxDelta = [Math]::Max($maxDelta, [Math]::Abs($audible[$i].Start - $events[$i]))
    }
    if ($maxDelta -gt 0.100) { throw "The encoded game audio is out of sync by $maxDelta seconds." }

    $probe = & ffprobe -v error -show_entries 'stream=codec_name,codec_type,width,height,pix_fmt,r_frame_rate,sample_rate,channels,duration:format=duration' -of json $stage
    if ($LASTEXITCODE -ne 0) { throw 'FFprobe could not read the encoded video.' }
    $metadata = $probe | ConvertFrom-Json
    $videoTrack = @($metadata.streams | Where-Object codec_type -eq 'video')
    $audioTrack = @($metadata.streams | Where-Object codec_type -eq 'audio')
    if ($videoTrack.Count -ne 1 -or $audioTrack.Count -ne 1 -or $metadata.streams.Count -ne 2 -or
        $videoTrack[0].codec_name -ne 'h264' -or $videoTrack[0].width -ne 960 -or $videoTrack[0].height -ne 640 -or
        $videoTrack[0].pix_fmt -ne 'yuv420p' -or $videoTrack[0].r_frame_rate -ne '30/1' -or
        $audioTrack[0].codec_name -ne 'aac' -or $audioTrack[0].sample_rate -ne '48000' -or $audioTrack[0].channels -ne 1) {
        throw 'The encoded video or audio track does not match the expected playback format.'
    }
    foreach ($reportedDuration in $videoTrack[0].duration, $audioTrack[0].duration, $metadata.format.duration) {
        $seconds = [double]::Parse($reportedDuration, $culture)
        if ($seconds -gt 180 -or [Math]::Abs($seconds - $duration) -gt 0.050) {
            throw 'The encoded track duration differs from the framebuffer capture.'
        }
    }

    [IO.File]::Move($stage, $destination, $true)
    Write-Output "Saved verified playthrough to $destination"
    Write-Output ('Duration {0:F1}s, {1} game audio cues, maximum sync offset {2:F0} ms.' -f $duration, $events.Count, (1000 * $maxDelta))
} finally {
    if ([IO.File]::Exists($stage)) { [IO.File]::Delete($stage) }
    if ([IO.File]::Exists($alignedAudio)) { [IO.File]::Delete($alignedAudio) }
}
