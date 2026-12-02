#requires -Version 7.0
[CmdletBinding(DefaultParameterSetName = 'Check')]
param(
    [Parameter(ParameterSetName = 'Hash', Mandatory)]
    [switch]$SourceHash,
    [Parameter(ParameterSetName = 'Check')]
    [switch]$Strict
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$translationRoot = Join-Path $root 'docs/readme'
$english = [IO.File]::ReadAllText((Join-Path $root 'README.md')).Replace("`r`n", "`n")
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $bytes = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($english))
    $digest = [BitConverter]::ToString($bytes).Replace('-', '').ToLowerInvariant()
} finally {
    $sha.Dispose()
}

if ($SourceHash) {
    Write-Output $digest
    return
}

$marker = "<!-- Source README.md SHA256: $digest -->"
$stale = $false
$selectorPattern = '(?s)\A<details>\n<summary(?: lang="[a-zA-Z0-9-]+")?>🌐 [^\n]+ · <strong(?: dir="rtl")?>(?<active>[^<>\n]+)</strong></summary>\n\n(?<choices><p>.*?</p>)\n</details>(?=\n|\z)'
$selector = [regex]::Match($english, $selectorPattern)
$choices = $selector.Groups['choices'].Value
$englishLabel = '<strong lang="en">English</strong>'
$links = [regex]::Matches($choices, '<a href="docs/readme/(?<name>README\.[a-zA-Z0-9-]+\.md)"(?<attrs>[^<>]*)>(?<label>[^<>]+)</a>')
$listed = @($links | ForEach-Object { $_.Groups['name'].Value })
$available = @(Get-ChildItem -LiteralPath $translationRoot -Filter 'README.*.md' -File | Select-Object -ExpandProperty Name)
if ($selector.Groups['active'].Value -cne 'English' -or !$choices.Contains($englishLabel) -or $choices -match '<br\s*/?>' -or
    !$listed.Count -or !$available.Count -or (Compare-Object $listed $available -CaseSensitive)) {
    Write-Warning 'The English README needs a collapsible selector with English highlighted and one link for every translated edition.'
    $stale = $true
}

$otherChoices = $choices.Replace('href="docs/readme/', 'href="')
$otherChoices = $otherChoices.Replace($englishLabel, '<a href="../../README.md" lang="en">English</a>')
foreach ($link in $links) {
    $name = $link.Groups['name'].Value
    $path = Join-Path $translationRoot $name
    if (![IO.File]::Exists($path)) {
        Write-Warning "$name is linked but missing."
        $stale = $true
        continue
    }

    $translation = [IO.File]::ReadAllText($path).Replace("`r`n", "`n")
    $firstLine, $body = $translation.Split("`n", 2)
    if ($firstLine -cne $marker) {
        Write-Warning "$name needs review against the current README.md."
        $stale = $true
    }

    $active = '<strong' + $link.Groups['attrs'].Value + '>' + $link.Groups['label'].Value + '</strong>'
    $relativeLink = $link.Value.Replace('href="docs/readme/', 'href="')
    $expected = $otherChoices.Replace($relativeLink, $active)
    $actual = [regex]::Match(([string]$body).TrimStart(), $selectorPattern)
    if ($actual.Groups['active'].Value -cne $link.Groups['label'].Value -or $actual.Groups['choices'].Value -cne $expected) {
        Write-Warning "$name needs the shared selector with its own language highlighted."
        $stale = $true
    }
}

if ($stale -and $Strict) {
    exit 1
}
if (!$stale) {
    Write-Output "All $($listed.Count) README translations match the English source marker and language selector."
}
