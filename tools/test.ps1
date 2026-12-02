[CmdletBinding()]
param(
    [string]$LuaPath = 'lua5.3',
    [switch]$Quick
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$lua = (Get-Command $LuaPath -CommandType Application).Source
$fixture = Join-Path $root ('.build/replay-' + [guid]::NewGuid().ToString('N'))
Push-Location -LiteralPath $root
try {
    if ($Quick) {
        & $lua tools/replay.lua
    } else {
        $zip = Join-Path $root 'dist/FlappyDrone-EdgeTX.zip'
        if (!(Test-Path -LiteralPath $zip -PathType Leaf)) {
            throw 'Run tools/package.ps1 to build the SD ZIP first.'
        }
        Expand-Archive -LiteralPath $zip -DestinationPath $fixture
        & $lua tools/replay.lua $fixture
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Lua replay failed with exit code $LASTEXITCODE."
    }
    if (-not $Quick) {
        & $lua tools/controller-test.lua $fixture
        if ($LASTEXITCODE -ne 0) {
            throw "Packaged controller profile replay failed with exit code $LASTEXITCODE."
        }
        & $lua tools/radio-language-test.lua $fixture
        if ($LASTEXITCODE -ne 0) {
            throw "Radio language detection replay failed with exit code $LASTEXITCODE."
        }
        & $lua tools/localized-game-test.lua $fixture
        if ($LASTEXITCODE -ne 0) {
            throw "Localized game replay failed with exit code $LASTEXITCODE."
        }
        & $lua tools/score-test.lua $fixture
        if ($LASTEXITCODE -ne 0) {
            throw "Authenticated standalone score replay failed with exit code $LASTEXITCODE."
        }
        & $lua tools/human-flight.lua $fixture
        if ($LASTEXITCODE -ne 0) {
            throw "Human-paced flight model failed with exit code $LASTEXITCODE."
        }
        $arcade = Join-Path $root 'dist/arcade-cabinet/flappy-drone'
        if (!(Test-Path -LiteralPath (Join-Path $arcade 'arcade.lua') -PathType Leaf)) {
            throw 'Run tools/package.ps1 to export the arcade package first.'
        }
        $arcadeFixture = Join-Path $fixture 'arcade'
        Copy-Item -LiteralPath $arcade -Destination $arcadeFixture -Recurse
        & $lua tools/arcade-test.lua $arcadeFixture $fixture
        if ($LASTEXITCODE -ne 0) {
            throw "Arcade API replay failed with exit code $LASTEXITCODE."
        }
    }
} finally {
    Pop-Location
}
