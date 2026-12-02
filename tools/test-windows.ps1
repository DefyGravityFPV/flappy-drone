#requires -Version 7.0
[CmdletBinding()]
param([string]$ZipPath = (Join-Path $PSScriptRoot '../dist/FlappyDrone-Windows-x64.zip'))

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$build = Join-Path $root ('.build/windows-smoke-' + [guid]::NewGuid().ToString('N'))
$card = Join-Path $build 'player'
Expand-Archive -LiteralPath $ZipPath -DestinationPath $card
$csc = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
$windows = Join-Path $root 'windows'
$hostSources = @(Get-ChildItem -LiteralPath $windows -Filter '*.cs' -File | ForEach-Object FullName)
$tests = Join-Path $windows 'tests'
$sharedOptions = @('/nologo', '/langversion:5', '/platform:x64', '/codepage:65001', '/reference:System.Security.dll')
$inputCheck = Join-Path $build 'WindowsControlsTest.exe'
Copy-Item -LiteralPath (Join-Path $card 'lua53.dll') -Destination $build
& $csc @sharedOptions /reference:System.Drawing.dll /reference:System.Windows.Forms.dll /main:WindowsControlsTest "/out:$inputCheck" $hostSources (Join-Path $tests 'ControllerInputTests.cs') (Join-Path $tests 'WindowsControlsTest.cs')
if ($LASTEXITCODE -ne 0) { throw 'Could not compile the Windows controls replay.' }
& $inputCheck $card $build
if ($LASTEXITCODE -ne 0) { throw 'The Windows controls replay failed.' }

$scoreCheck = Join-Path $build 'DesktopBestTest.exe'
& $csc @sharedOptions "/out:$scoreCheck" (Join-Path $windows 'DesktopBest.cs') (Join-Path $tests 'DesktopBestTest.cs')
if ($LASTEXITCODE -ne 0) { throw 'Could not compile the Windows score test.' }
& $scoreCheck (Join-Path $build 'scores')
if ($LASTEXITCODE -ne 0) { throw 'The Windows score test failed.' }

$launchCheck = Join-Path $build 'WindowsLaunchTest.exe'
& $csc @sharedOptions /reference:System.Drawing.dll /reference:System.Windows.Forms.dll "/out:$launchCheck" (Join-Path $tests 'WindowsLaunchTest.cs')
if ($LASTEXITCODE -ne 0) { throw 'Could not compile the packaged Windows cold-start test.' }
& $launchCheck $card $build
if ($LASTEXITCODE -ne 0) { throw 'The packaged Windows cold-start test failed.' }
Write-Output "Windows controls preview and disposable fixtures at $build"
