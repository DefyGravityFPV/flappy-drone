#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot '../dist'),
    [string]$LuaArchive,
    [string]$LuaDll
)

$ErrorActionPreference = 'Stop'
if (!$IsWindows -or ![Environment]::Is64BitProcess) { throw 'Use 64-bit PowerShell 7 on Windows.' }
if ($LuaArchive -and $LuaDll) { throw 'Use either -LuaArchive or -LuaDll.' }

$project = Split-Path -Parent $PSScriptRoot
$source = Join-Path $project 'windows'
$build = [IO.Directory]::CreateDirectory((Join-Path $project '.build')).FullName
$work = [IO.Directory]::CreateDirectory((Join-Path $build ('windows-player-' + [guid]::NewGuid().ToString('N')))).FullName
$player = [IO.Directory]::CreateDirectory((Join-Path $work 'FlappyDrone-Windows-x64')).FullName
$output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
$luaVersion = '5.3.6'
$luaSourceHash = 'fc5fd69bb8736323f026672b1b7235da613d7177e72558893a0bdcd320466d60'

function Get-LuaLibrary {
    if ($LuaDll) {
        return (Resolve-Path -LiteralPath $LuaDll).ProviderPath
    }

    if ($LuaArchive) {
        $archivePath = (Resolve-Path -LiteralPath $LuaArchive).ProviderPath
    } else {
        $archivePath = Join-Path $build "lua-$luaVersion.tar.gz"
        if (![IO.File]::Exists($archivePath)) {
            $download = Join-Path $work "lua-$luaVersion.tar.gz"
            Invoke-WebRequest -Uri "https://www.lua.org/ftp/lua-$luaVersion.tar.gz" -OutFile $download -TimeoutSec 45
            if ((Get-FileHash -LiteralPath $download).Hash -ne $luaSourceHash) {
                throw 'The Lua download did not match the published SHA-256.'
            }
            try { [IO.File]::Move($download, $archivePath) }
            catch [IO.IOException] { if (![IO.File]::Exists($archivePath)) { throw } }
        }
    }
    if ((Get-FileHash -LiteralPath $archivePath).Hash -ne $luaSourceHash) {
        throw "The Lua $luaVersion source archive did not match the published SHA-256."
    }

    $installer = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
    if (![IO.File]::Exists($installer)) { throw 'Install Visual Studio C++ Build Tools or supply -LuaDll.' }
    $visualStudio = & $installer -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if (!$visualStudio) { throw 'Install the MSVC x64 build tools or supply -LuaDll.' }
    $vcvars = Join-Path $visualStudio 'VC/Auxiliary/Build/vcvars64.bat'
    if (![IO.File]::Exists($vcvars)) { throw 'The MSVC x64 environment setup file is missing.' }

    & tar.exe -xf $archivePath -C $work
    if ($LASTEXITCODE -ne 0) { throw "Could not unpack Lua $luaVersion." }
    $nativeSource = Join-Path $work "lua-$luaVersion/src"
    Get-ChildItem -LiteralPath $nativeSource -Filter '*.c' -File |
        Where-Object Name -notin 'lua.c', 'luac.c' |
        Sort-Object Name |
        ForEach-Object { "lua-$luaVersion/src/$($_.Name)" } |
        Set-Content -LiteralPath (Join-Path $work 'lua-sources.rsp') -Encoding Ascii

    @'
@echo off
call "%FLAPPY_WINDOWS_VCVARS%" >nul
if errorlevel 1 exit /b 1
cl /nologo /O2 /LD /MT /DLUA_BUILD_AS_DLL /Fe:lua53.dll @lua-sources.rsp
exit /b %errorlevel%
'@ | Set-Content -LiteralPath (Join-Path $work 'compile-lua.cmd') -Encoding Ascii
    $previousVcvars = $env:FLAPPY_WINDOWS_VCVARS
    Push-Location -LiteralPath $work
    try {
        $env:FLAPPY_WINDOWS_VCVARS = $vcvars
        $compileOutput = & cmd.exe /d /c compile-lua.cmd
        if ($LASTEXITCODE -ne 0) { throw ("Lua x64 DLL compilation failed.`n" + ($compileOutput -join "`n")) }
    } finally {
        $env:FLAPPY_WINDOWS_VCVARS = $previousVcvars
        Pop-Location
    }
    return (Join-Path $work 'lua53.dll')
}

$luaLibrary = Get-LuaLibrary
$library = [IO.BinaryReader]::new([IO.File]::OpenRead($luaLibrary))
try {
    if ($library.BaseStream.Length -lt 64 -or $library.ReadUInt16() -ne 0x5a4d) {
        throw 'Expected a Windows x64 lua53.dll.'
    }
    $library.BaseStream.Position = 0x3c
    $signature = $library.ReadUInt32()
    if ($signature -gt ($library.BaseStream.Length - 6)) { throw 'Expected a Windows x64 lua53.dll.' }
    $library.BaseStream.Position = $signature
    if ($library.ReadUInt32() -ne 0x00004550 -or $library.ReadUInt16() -ne 0x8664) {
        throw 'Expected a Windows x64 lua53.dll.'
    }
} finally {
    $library.Dispose()
}

$hostSources = @(Get-ChildItem -LiteralPath $source -Filter '*.cs' -File | Sort-Object Name | ForEach-Object FullName)
if (!$hostSources.Count) { throw 'Windows launcher sources are missing.' }
$csc = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
if (![IO.File]::Exists($csc)) { throw 'The .NET Framework x64 C# compiler was not found.' }
$compilerOptions = @(
    '/nologo', '/optimize+', '/langversion:5', '/platform:x64', '/target:winexe', '/codepage:65001',
    '/reference:System.Drawing.dll', '/reference:System.Windows.Forms.dll',
    '/reference:System.Security.dll', "/out:$player/FlappyDrone.exe"
)
& $csc @compilerOptions @hostSources
if ($LASTEXITCODE -ne 0) { throw 'Windows launcher compilation failed.' }

& (Join-Path $PSScriptRoot 'export-arcade.ps1') -OutputDirectory $work
[void][IO.Directory]::CreateDirectory((Join-Path $player 'cabinet/media'))
$export = Join-Path $work 'arcade-cabinet/flappy-drone'
$payload = [ordered]@{
    'menu.png' = (Join-Path $project 'assets/menu.png')
    'LICENSE.txt' = (Join-Path $project 'LICENSE')
    'LUA-LICENSE.txt' = (Join-Path $source 'native/LUA-LICENSE.txt')
    'lua53.dll' = $luaLibrary
    'cabinet/arcade.lua' = (Join-Path $export 'arcade.lua')
    'cabinet/LICENSE.txt' = (Join-Path $export 'LICENSE.txt')
    'cabinet/media/crash.wav' = (Join-Path $export 'media/crash.wav')
    'cabinet/media/launch.wav' = (Join-Path $export 'media/launch.wav')
    'cabinet/media/point.wav' = (Join-Path $export 'media/point.wav')
}
foreach ($relativePath in $payload.Keys) {
    [IO.File]::Copy($payload[$relativePath], (Join-Path $player $relativePath))
}
$entries = @($payload.Keys) + 'FlappyDrone.exe' | Sort-Object
$timestamp = [DateTimeOffset]::new(2000, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
[void][IO.Directory]::CreateDirectory($output)
$destination = Join-Path $output 'FlappyDrone-Windows-x64.zip'
$stagingZip = Join-Path $output ('.flappy-drone-windows-' + [guid]::NewGuid().ToString('N') + '.tmp')
try {
    $zip = [IO.Compression.ZipFile]::Open($stagingZip, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($relativePath in $entries) {
            $entry = $zip.CreateEntry($relativePath, [IO.Compression.CompressionLevel]::Optimal)
            $entry.LastWriteTime = $timestamp
            $entry.ExternalAttributes = 0
            $file = [IO.File]::OpenRead((Join-Path $player $relativePath))
            try {
                $stream = $entry.Open()
                try { $file.CopyTo($stream) } finally { $stream.Dispose() }
            } finally {
                $file.Dispose()
            }
        }
    } finally {
        $zip.Dispose()
    }
    $zip = [IO.Compression.ZipFile]::OpenRead($stagingZip)
    try {
        if ($zip.Entries.Count -ne $entries.Count) { throw 'Windows ZIP file count changed during packaging.' }
        foreach ($relativePath in $entries) {
            $entry = $zip.GetEntry($relativePath)
            if (!$entry) { throw "Missing Windows ZIP member: $relativePath." }
            $stream = $entry.Open()
            try { $zipHash = (Get-FileHash -InputStream $stream).Hash }
            finally { $stream.Dispose() }
            if ($zipHash -ne (Get-FileHash -LiteralPath (Join-Path $player $relativePath)).Hash) {
                throw "Windows ZIP verification failed for $relativePath."
            }
        }
    } finally {
        $zip.Dispose()
    }
    [IO.File]::Move($stagingZip, $destination, $true)
} finally {
    if ([IO.File]::Exists($stagingZip)) { [IO.File]::Delete($stagingZip) }
}
Write-Output "Packaged and verified $($entries.Count) files at $destination"
Write-Output "Windows player files at $player"
