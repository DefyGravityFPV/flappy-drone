#requires -Version 5.1
[CmdletBinding()]
param([string]$SourcePath)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $SourcePath) { $SourcePath = Join-Path $root 'assets/menu.png' }
$source = (Resolve-Path -LiteralPath $SourcePath).ProviderPath
$destination = Join-Path $root 'sd/SCRIPTS/FlappyDrone'
Add-Type -AssemblyName System.Drawing

$width = 480
$stripHeight = 16
$stripCount = 20
$height = $stripHeight * $stripCount
$format = [Drawing.Imaging.PixelFormat]::Format24bppRgb
$image = [Drawing.Image]::FromFile($source)
try {
    $cover = [Drawing.Bitmap]::new($width, $height, $format)
    try {
        $scale = [Math]::Max($width / $image.Width, $height / $image.Height)
        $cropWidth = $width / $scale
        $cropHeight = $height / $scale
        $sourceRect = [Drawing.RectangleF]::new(($image.Width - $cropWidth) / 2,
            ($image.Height - $cropHeight) / 2, $cropWidth, $cropHeight)
        $graphics = [Drawing.Graphics]::FromImage($cover)
        try {
            $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $graphics.DrawImage($image, [Drawing.RectangleF]::new(0, 0, $width, $height),
                $sourceRect, [Drawing.GraphicsUnit]::Pixel)
        } finally { $graphics.Dispose() }

        for ($index = 0; $index -lt $stripCount; $index++) {
            $bounds = [Drawing.Rectangle]::new(0, $index * $stripHeight, $width, $stripHeight)
            $strip = $cover.Clone($bounds, $format)
            try {
                $path = Join-Path $destination ("menu-{0}.bmp" -f ($index + 1))
                $strip.Save($path, [Drawing.Imaging.ImageFormat]::Bmp)
                Write-Output $path
            } finally { $strip.Dispose() }
        }
    } finally { $cover.Dispose() }
} finally { $image.Dispose() }
