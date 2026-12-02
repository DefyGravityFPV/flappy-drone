#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$LuaPath,
    [string]$FontCache,
    [string]$OutputDirectory,
    [switch]$Download
)

$ErrorActionPreference = 'Stop'
if (!$FontCache) { $FontCache = Join-Path $PSScriptRoot '../.build/radio-fonts' }
if (!$OutputDirectory) { $OutputDirectory = Join-Path $PSScriptRoot '../sd/SCRIPTS/FlappyDrone' }
$FontCache = [IO.Directory]::CreateDirectory($FontCache).FullName
$output = [IO.Directory]::CreateDirectory($OutputDirectory).FullName
foreach ($font in Import-Csv -LiteralPath (Join-Path $PSScriptRoot 'radio-fonts.tsv') -Delimiter '|') {
    $file = Join-Path $FontCache $font.File
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) {
        if (!$Download) { throw "Cache $($font.File) in -FontCache first, or rerun with -Download." }
        Invoke-WebRequest -UseBasicParsing -Uri $font.Url -OutFile $file
    }
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $font.Sha256) {
        throw "Font checksum does not match tools/radio-fonts.tsv: $($font.File)"
    }
}

$scratch = [IO.Directory]::CreateDirectory((Join-Path $PSScriptRoot ('../.build/radio-font-build-' + [guid]::NewGuid().ToString('N')))).FullName
$export = Join-Path $scratch 'export.lua'
$script = @'
local path, scratch = ...
local catalog = assert(loadfile(path))()
local fonts = {
    ar = "NotoSansArabic-Regular.ttf", he = "NotoSansHebrew-Regular.ttf",
    hi = "NotoSansDevanagari-Regular.ttf", th = "NotoSansThai-Regular.ttf",
    ja = "NotoSansJP-Regular.otf", ko = "NotoSansKR-Regular.otf",
    zh_cn = "NotoSansSC-Regular.otf", zh_tw = "NotoSansTC-Regular.otf",
}
local keys = {}
for key in pairs(catalog.en) do keys[#keys + 1] = key end
table.sort(keys)
for code, labels in pairs(catalog) do
    if code ~= "en" then
        assert(string.match(code, "^[a-z][a-z]$") or string.match(code, "^[a-z][a-z]_[a-z][a-z]$"))
        local file = assert(io.open(scratch .. "/" .. code .. ".tsv", "wb"))
        file:write(fonts[code] or "NotoSans-Regular.ttf", "\n")
        for _, key in ipairs(keys) do
            local label = assert(labels[key], code .. " is missing " .. key)
            assert(not string.find(key, "[\t\r\n]") and not string.find(label, "[\t\r\n]"))
            file:write(key, "\t", label, "\n")
        end
        file:close()
    end
end
'@
[IO.File]::WriteAllText($export, $script, [Text.UTF8Encoding]::new($false))
& $LuaPath $export (Join-Path $PSScriptRoot 'locale-strings.lua') $scratch
if ($LASTEXITCODE -ne 0) { throw 'Could not export the locale strings.' }
$ffmpeg = (Get-Command ffmpeg -CommandType Application -ErrorAction Stop).Source
Add-Type -Path (Join-Path $PSScriptRoot 'FontRasterizer.cs')
$built = [IO.Directory]::CreateDirectory((Join-Path $scratch 'packs')).FullName
[FontRasterizer]::Write($scratch, $FontCache, $built, $ffmpeg)
Get-ChildItem -LiteralPath $built -Filter 'locale-*.bin' -File | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $output -Force
}
Write-Output "Localized bitmap packs written to $output"
