#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [string]$SdRoot,
    [string]$ZipPath,
    [switch]$NoEject
)

$ErrorActionPreference = 'Stop'
if (-not $ZipPath) { $ZipPath = Join-Path $PSScriptRoot '../dist/FlappyDrone-EdgeTX.zip' }
. (Join-Path $PSScriptRoot 'payload.ps1')

function Show-DeployBanner {
    $banner = @'
.--------------------------------------------------------------------------.
|                                                                          |
|   ##### ##     ###  ####  ####  ## ##   ####  ####   ###  ##  # #####    |
|   ##    ##    ## ## ## ## ## ## ## ##   ## ## ## ## ## ## ### # ##       |
|   ####  ##    ##### ####  ####   ###    ## ## ####  ## ## ## ## ####     |
|   ##    ##    ## ## ##    ##      #     ## ## ## ## ## ## ##  # ##       |
|   ##    ##### ## ## ##    ##      #     ####  ## ##  ###  ##  # #####    |
|                                                                          |
'--------------------------------------------------------------------------'
'@
    Write-Host ''
    if ([Console]::IsOutputRedirected -or (Test-Path Env:NO_COLOR)) {
        Write-Host $banner
        Write-Host ''
        return
    }

    $rows = $banner -split '\r?\n'
    $palette = 0x70C5CE, 0x8FDC58, 0xF4E979, 0xFFD251, 0xFFA14D, 0xFF895C
    $consoleColors = 'Cyan', 'Green', 'Yellow', 'Yellow', 'DarkYellow', 'Red'
    $trueColor = $Host.UI.SupportsVirtualTerminal
    $escape = [char]27
    # A terminal row is about twice the height of a column's width.
    $rowWeight = 2
    $last = $rows[0].Length - 1 + $rowWeight * ($rows.Count - 1)
    $shades = for ($offset = 0; $offset -le $last; $offset++) {
        $position = $offset / $last * ($palette.Count - 1)
        if ($trueColor) {
            $lower = [int][Math]::Floor($position)
            $from = $palette[$lower]
            $to = $palette[[Math]::Min($lower + 1, $palette.Count - 1)]
            $fraction = $position - $lower
            $rgb = foreach ($shift in 16, 8, 0) {
                $start = ($from -shr $shift) -band 255
                $end = ($to -shr $shift) -band 255
                [int][Math]::Round($start + ($end - $start) * $fraction)
            }
            "${escape}[38;2;$($rgb -join ';')m"
        } else {
            $consoleColors[[int][Math]::Round($position)]
        }
    }

    for ($row = 0; $row -lt $rows.Count; $row++) {
        $line = $rows[$row]
        $rowOffset = $rowWeight * $row
        if ($trueColor) {
            $colored = [Text.StringBuilder]::new()
            for ($column = 0; $column -lt $line.Length; $column++) {
                [void]$colored.Append($shades[$rowOffset + $column]).Append($line[$column])
            }
            Write-Host "$colored${escape}[0m"
        } else {
            # Write-Host restores the console color after each run.
            $column = 0
            while ($column -lt $line.Length) {
                $shade = $shades[$rowOffset + $column]
                $end = $column + 1
                while ($end -lt $line.Length -and $shades[$rowOffset + $end] -eq $shade) { $end++ }
                Write-Host $line.Substring($column, $end - $column) -ForegroundColor $shade -NoNewline
                $column = $end
            }
            Write-Host ''
        }
    }
    Write-Host ''
}

Show-DeployBanner

# Windows PowerShell uses the .NET Framework ZIP and overwrite APIs.
$isDesktop = $PSVersionTable.PSEdition -eq 'Desktop'
if ($isDesktop) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem, Microsoft.VisualBasic
}

function Get-StorageItem([string]$Path, [type]$ExpectedType) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($item -and (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item -isnot $ExpectedType)) {
        throw "Unexpected type or link at $Path."
    }
    return $item
}

function Eject-EdgeTXDrive([string]$DriveRoot) {
    $shell = New-Object -ComObject Shell.Application
    $thisPC = $shell.NameSpace(17) # This PC
    $drive = if ($thisPC) { $thisPC.ParseName($DriveRoot.TrimEnd('\')) }
    if (-not $drive) { throw "Windows Explorer could not find $DriveRoot." }

    $drive.InvokeVerb('Eject')
    $wait = [Diagnostics.Stopwatch]::StartNew()
    $volume = [IO.DriveInfo]::new($DriveRoot)
    while ($volume.IsReady) {
        if ($wait.Elapsed.TotalSeconds -ge 12) { throw "$DriveRoot is still mounted." }
        Start-Sleep -Milliseconds 250
    }
}

$isWindowsHost = $isDesktop -or $IsWindows
if ($isWindowsHost -and $SdRoot -match '^[A-Za-z]:$') { $SdRoot += '\' }
$rootItem = Get-StorageItem $SdRoot ([IO.DirectoryInfo])
if (-not $rootItem) { throw "EdgeTX SD root does not exist: $SdRoot." }
$root = $rootItem.FullName
$driveLetter = $root.TrimEnd('\')
$ejectAfterInstall = $isWindowsHost -and -not $NoEject -and
    $driveLetter -match '^[A-Za-z]:$' -and $driveLetter -ine $env:SystemDrive
$marker = Join-Path $root 'edgetx.sdcard.version'
$radioFolders = (Test-Path -LiteralPath (Join-Path $root 'RADIO') -PathType Container) -and
    (Test-Path -LiteralPath (Join-Path $root 'MODELS') -PathType Container)
if (-not ((Test-Path -LiteralPath $marker -PathType Leaf) -or $radioFolders)) {
    throw "Select an EdgeTX SD root with edgetx.sdcard.version or the RADIO and MODELS folders."
}

foreach ($folder in 'SCRIPTS', 'SCRIPTS/FlappyDrone', 'SCRIPTS/TOOLS') {
    [void](Get-StorageItem (Join-Path $root $folder) ([IO.DirectoryInfo]))
}
$payload = @(Get-FlappyDronePayload)
$install = foreach ($item in $payload) {
    $destination = Join-Path $root $item.RelativePath
    $existing = Get-StorageItem $destination ([IO.FileInfo])
    $cache = if ([IO.Path]::GetExtension($destination) -ceq '.lua') {
        Get-StorageItem ([IO.Path]::ChangeExtension($destination, '.luac')) ([IO.FileInfo])
    }
    [pscustomobject]@{
        Destination = $destination
        Item = $item
        AlreadyInstalled = $existing -and (Get-FlappyDroneFileHash $destination) -ceq $item.Hash
        Cache = $cache
        Stage = $null
    }
}
$zip = (Resolve-Path -LiteralPath $ZipPath).ProviderPath
$archive = Open-FlappyDroneArchive $zip $payload
$action = if ($ejectAfterInstall) { 'Install and verify Flappy Drone, then eject' } else { 'Install and verify Flappy Drone' }
try {
    if (-not $PSCmdlet.ShouldProcess($root, $action)) { return }

    foreach ($file in $install) {
        if ($file.AlreadyInstalled) { continue }
        $directory = Split-Path -Parent $file.Destination
        [void][IO.Directory]::CreateDirectory($directory)
        $file.Stage = Join-Path $directory ('.flappy-drone-' + [guid]::NewGuid().ToString('N') + '.tmp')
        $entry = $archive.GetEntry($file.Item.RelativePath)
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $file.Stage)
        if ((Get-FlappyDroneFileHash $file.Stage) -cne $file.Item.Hash) {
            throw "Staged bytes differ for $($file.Item.RelativePath)."
        }
        $handle = [IO.File]::Open($file.Stage, 'Open', 'ReadWrite', 'None')
        try { $handle.Flush($true) } finally { $handle.Dispose() }
    }

    foreach ($file in $install) {
        if ($file.Stage) {
            if ($isDesktop) {
                [Microsoft.VisualBasic.FileIO.FileSystem]::MoveFile($file.Stage, $file.Destination, $true)
            } else {
                [IO.File]::Move($file.Stage, $file.Destination, $true)
            }
        }
        # EdgeTX prefers newer bytecode and breaks timestamp ties in its favor.
        # Four seconds clears the FAT timestamp granularity.
        if ($file.Cache -and [IO.File]::GetLastWriteTimeUtc($file.Destination) -le $file.Cache.LastWriteTimeUtc) {
            [IO.File]::SetLastWriteTimeUtc($file.Destination, $file.Cache.LastWriteTimeUtc.AddSeconds(4))
            if ([IO.File]::GetLastWriteTimeUtc($file.Destination) -le $file.Cache.LastWriteTimeUtc) {
                throw "Could not give the deployed Lua precedence over $($file.Cache.Name)."
            }
        }
        if ((Get-FlappyDroneFileHash $file.Destination) -cne $file.Item.Hash) {
            throw "Installed bytes differ for $($file.Item.RelativePath)."
        }
    }
} finally {
    $archive.Dispose()
    foreach ($file in $install) {
        if ($file.Stage -and [IO.File]::Exists($file.Stage)) { [IO.File]::Delete($file.Stage) }
    }
}
Write-Output "Installed and verified $($payload.Count) Flappy Drone files at $root"
if ($ejectAfterInstall) {
    try {
        Eject-EdgeTXDrive $root
    } catch {
        throw "Ejection failed. $($_.Exception.Message) Close any windows using the drive and eject it from Windows before unplugging."
    }
    Write-Output "Ejected $root."
}
