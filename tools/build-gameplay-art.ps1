#requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$art = Join-Path $root 'assets/gameplay'
$runtime = Join-Path $root 'sd/SCRIPTS/FlappyDrone'
$rgb = [Drawing.Imaging.PixelFormat]::Format24bppRgb

function Resize-Art($source, [Drawing.Rectangle]$bounds, [int]$width, [int]$height, $format) {
    $bitmap = [Drawing.Bitmap]::new($width, $height, $format)
    $canvas = [Drawing.Graphics]::FromImage($bitmap)
    try {
        $canvas.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $canvas.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
        $canvas.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
        $target = [Drawing.Rectangle]::new(0, 0, $width, $height)
        $canvas.DrawImage($source, $target, $bounds, [Drawing.GraphicsUnit]::Pixel)
        return $bitmap
    } catch {
        $bitmap.Dispose()
        throw
    } finally { $canvas.Dispose() }
}

function Protect-PipeRailColor($bitmap) {
    # The playthrough pilot identifies the rails from the LCD. Reserve their RGB565 value.
    $canvas = [Drawing.Rectangle]::new(0, 0, $bitmap.Width, $bitmap.Height)
    $bits = $bitmap.LockBits($canvas, [Drawing.Imaging.ImageLockMode]::ReadWrite, $rgb)
    $row = [byte[]]::new(3 * $bitmap.Width)
    try {
        for ($y = 0; $y -lt $bitmap.Height; $y++) {
            $address = [IntPtr]::Add($bits.Scan0, $y * $bits.Stride)
            [Runtime.InteropServices.Marshal]::Copy($address, $row, 0, $row.Length)
            for ($i = 0; $i -lt $row.Length; $i += 3) {
                if (($row[$i] -band 248) -eq 72 -and ($row[$i + 1] -band 252) -eq 64 -and
                    ($row[$i + 2] -band 248) -eq 120) { $row[$i] -= 8 }
            }
            [Runtime.InteropServices.Marshal]::Copy($row, 0, $address, $row.Length)
        }
    } finally { $bitmap.UnlockBits($bits) }
}

function Write-Rgb565Bitmap($bitmap, [string]$path) {
    $width = $bitmap.Width
    $height = $bitmap.Height
    $stride = (2 * $width + 3) -band -4
    $pixelBytes = $stride * $height
    $pixelOffset = 14 + 40 + 12
    $row = [byte[]]::new(3 * $width)
    $padding = [byte[]]::new($stride - 2 * $width)
    $bounds = [Drawing.Rectangle]::new(0, 0, $width, $height)
    $bits = $bitmap.LockBits($bounds, [Drawing.Imaging.ImageLockMode]::ReadOnly, $rgb)
    try {
        $stream = [IO.File]::Create($path)
        try {
            $writer = [IO.BinaryWriter]::new($stream)
            try {
                # BMP file header, BITMAPINFOHEADER, and the BI_BITFIELDS channel masks.
                $writer.Write([uint16]0x4D42)
                $writer.Write([int]($pixelOffset + $pixelBytes))
                $writer.Write([int]0)
                $writer.Write([int]$pixelOffset)
                $writer.Write([int]40)
                $writer.Write([int]$width)
                $writer.Write([int]$height)
                $writer.Write([uint16]1)
                $writer.Write([uint16]16)
                $writer.Write([int]3)
                $writer.Write([int]$pixelBytes)
                $writer.Write([byte[]]::new(16))
                $writer.Write([int]0xF800)
                $writer.Write([int]0x07E0)
                $writer.Write([int]0x001F)
                for ($y = $height - 1; $y -ge 0; $y--) {
                    $address = [IntPtr]::Add($bits.Scan0, $y * $bits.Stride)
                    [Runtime.InteropServices.Marshal]::Copy($address, $row, 0, $row.Length)
                    for ($i = 0; $i -lt $row.Length; $i += 3) {
                        $b = $row[$i] -shr 3
                        $g = ($row[$i + 1] -band 252) -shl 3
                        $r = ($row[$i + 2] -band 248) -shl 8
                        $writer.Write([uint16]($r -bor $g -bor $b))
                    }
                    $writer.Write($padding)
                }
            } finally { $writer.Dispose() }
        } finally { $stream.Dispose() }
    } finally { $bitmap.UnlockBits($bits) }
}

$skyline = [Drawing.Bitmap]::new((Join-Path $art 'skyline.png'))
try {
    $bounds = [Drawing.Rectangle]::new(0, 0, $skyline.Width, $skyline.Height)
    $backdrop = Resize-Art $skyline $bounds 480 232 $rgb
    try {
        Protect-PipeRailColor $backdrop
        $backdrop.Save((Join-Path $runtime 'playfield.bmp'), [Drawing.Imaging.ImageFormat]::Bmp)
    } finally { $backdrop.Dispose() }
} finally { $skyline.Dispose() }

$copper = [Drawing.Bitmap]::new((Join-Path $art 'copper.png'))
try {
    $bounds = [Drawing.Rectangle]::new(0, 0, $copper.Width, $copper.Height)
    $texture = Resize-Art $copper $bounds 52 64 $rgb
    try {
        # Broad material bands preserve the cylinder lighting with nine rectangle draws.
        $edges = 0, 3, 7, 12, 18, 24, 31, 38, 45, 52
        $pipe = for ($band = 0; $band -lt $edges.Count - 1; $band++) {
            $start = $edges[$band]
            $width = $edges[$band + 1] - $start
            $r = $g = $b = 0
            for ($y = 0; $y -lt $texture.Height; $y++) {
                for ($x = $start; $x -lt $start + $width; $x++) {
                    $sample = $texture.GetPixel($x, $y)
                    $r += $sample.R
                    $g += $sample.G
                    $b += $sample.B
                }
            }
            $pixels = $width * $texture.Height
            $r = [int]($r / $pixels * 0.88 + 31)
            $g = [int]($g / $pixels * 0.90 + 9)
            $b = [int]($b / $pixels * 0.92 + 8)
            $color = ($r -shl 16) -bor ($g -shl 8) -bor $b
            '    {' + ($start + 1) + ', ' + $width + ', ' + ('0x{0:x6}' -f $color) + '},'
        }
    } finally { $texture.Dispose() }
} finally { $copper.Dispose() }

$material = @(
    '-- Generated by tools/build-gameplay-art.ps1 from assets/gameplay. See LICENSE.'
    'return {'
    '  pipe = {'
    $pipe
    '  },'
    '}'
)
[IO.File]::WriteAllText((Join-Path $runtime 'materials.lua'), ($material -join "`n") + "`n")

$rfArt = [Drawing.Bitmap]::new((Join-Path $art 'rf-lock.png'))
try {
    $width = 120
    $height = 96
    $cropWidth = [int][Math]::Min($rfArt.Width, $rfArt.Height * $width / $height)
    $cropHeight = [int][Math]::Min($rfArt.Height, $rfArt.Width * $height / $width)
    $bounds = [Drawing.Rectangle]::new([int](($rfArt.Width - $cropWidth) / 2),
        [int](($rfArt.Height - $cropHeight) / 2), $cropWidth, $cropHeight)
    $rfCard = Resize-Art $rfArt $bounds $width $height $rgb
    try {
        $bandHeight = 16
        for ($index = 0; $index -lt $height / $bandHeight; $index++) {
            $bounds = [Drawing.Rectangle]::new(0, $index * $bandHeight, $width, $bandHeight)
            $band = $rfCard.Clone($bounds, $rgb)
            try { Write-Rgb565Bitmap $band (Join-Path $runtime ('rf-lock-{0}.bmp' -f ($index + 1))) }
            finally { $band.Dispose() }
        }
    }
    finally { $rfCard.Dispose() }
} finally { $rfArt.Dispose() }

Write-Output 'Built the skyline, shared copper pipe colors, and six 120 x 16 RF lockout bands.'
