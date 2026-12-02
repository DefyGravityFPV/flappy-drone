# Packaging and deployment flow adapted from Ultra Dot. See LICENSE.

function Get-FlappyDroneFileHash([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    try { (Get-FileHash -InputStream $stream).Hash } finally { $stream.Dispose() }
}

function Get-FlappyDronePayload {
    $project = Split-Path -Parent $PSScriptRoot
    $sourceRoot = Join-Path $project 'sd'
    $notice = 'SCRIPTS/FlappyDrone/LICENSE.txt'
    if ((Get-FlappyDroneFileHash (Join-Path $project 'LICENSE')) -cne
        (Get-FlappyDroneFileHash (Join-Path $sourceRoot $notice))) {
        throw 'The standalone license copy must match the project LICENSE.'
    }
    # Install the launcher last so it is only added after its dependencies.
    $titleBands = 1..20 | ForEach-Object { "SCRIPTS/FlappyDrone/menu-$_.bmp" }
    $rfBands = 1..6 | ForEach-Object { "SCRIPTS/FlappyDrone/rf-lock-$_.bmp" }
    $languages = 'ar cs da de es fi fr he hi hu id it ja ko nl pl pt_br ro ru sk sv th tr uk vi zh_cn zh_tw' -split ' '
    $languagePacks = $languages | ForEach-Object { "SCRIPTS/FlappyDrone/locale-$_.bin" }
    $paths = @($notice, 'SCRIPTS/FlappyDrone/flight.lua',
        'SCRIPTS/FlappyDrone/scene.lua', 'SCRIPTS/FlappyDrone/point.wav',
        'SCRIPTS/FlappyDrone/playfield.bmp', 'SCRIPTS/FlappyDrone/materials.lua',
        'SCRIPTS/FlappyDrone/score-auth.lua', 'SCRIPTS/FlappyDrone/score-store.lua',
        'SCRIPTS/FlappyDrone/radio-language.lua', 'SCRIPTS/FlappyDrone/localized-text.lua', 'SCRIPTS/FlappyDrone/FONT-LICENSES.txt') +
        $titleBands + $rfBands + $languagePacks + 'SCRIPTS/TOOLS/Flappy Drone.lua'
    foreach ($relativePath in $paths) {
        $file = Get-Item -LiteralPath (Join-Path $sourceRoot $relativePath)
        if ($file -isnot [IO.FileInfo]) { throw "Expected the package file $relativePath." }
        [pscustomobject]@{
            RelativePath = $relativePath
            Source = $file.FullName
            Hash = Get-FlappyDroneFileHash $file.FullName
        }
    }
}

function Open-FlappyDroneArchive([string]$Path, [object[]]$Payload) {
    $archive = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        if ($archive.Entries.Count -ne $Payload.Count) { throw 'Unexpected SD package layout.' }
        foreach ($item in $Payload) {
            $entry = $archive.GetEntry($item.RelativePath)
            if (-not $entry) { throw "Missing ZIP entry $($item.RelativePath)." }
            $stream = $entry.Open()
            try { $hash = (Get-FileHash -InputStream $stream).Hash } finally { $stream.Dispose() }
            if ($hash -cne $item.Hash) { throw "ZIP bytes differ from source for $($item.RelativePath)." }
        }
    } catch {
        $archive.Dispose()
        throw
    }
    return $archive
}
