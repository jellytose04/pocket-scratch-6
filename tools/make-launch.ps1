# Generates the native app's portrait launch images from icon.png.
# Run from the project root on Windows:
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/make-launch.ps1
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$iconPath = Join-Path $root "icon.png"
$outDir = Join-Path $root "native\Resources"
$icon = [System.Drawing.Image]::FromFile($iconPath)

function New-LaunchImage([int]$w, [int]$h, [int]$iconSize, [int]$titleSize, [int]$subSize, [string]$outPath) {
    $bmp = New-Object System.Drawing.Bitmap($w, $h)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        $rect,
        [System.Drawing.Color]::FromArgb(255, 245, 242, 234),
        [System.Drawing.Color]::FromArgb(255, 227, 221, 208),
        90.0)
    $g.FillRectangle($brush, $rect)
    $brush.Dispose()

    $iconX = [int](($w - $iconSize) / 2)
    $iconY = [int]($h * 0.31)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.DrawImage($icon, $iconX, $iconY, $iconSize, $iconSize)

    $accent = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 76, 151, 255))
    $g.FillRectangle($accent, [int]($w * 0.38), [int]($h * 0.545), [int]($w * 0.24), [Math]::Max(2, [int]($h * 0.006)))
    $accent.Dispose()

    $titleFont = New-Object System.Drawing.Font("Arial", $titleSize, [System.Drawing.FontStyle]::Bold)
    $subFont = New-Object System.Drawing.Font("Arial", $subSize, [System.Drawing.FontStyle]::Regular)
    $dark = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 45, 45, 45))
    $muted = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 105, 105, 105))
    $format = New-Object System.Drawing.StringFormat
    $format.Alignment = [System.Drawing.StringAlignment]::Center
    $format.LineAlignment = [System.Drawing.StringAlignment]::Center

    $titleRect = New-Object System.Drawing.RectangleF(0, [float]($h * 0.57), $w, [float]($titleSize * 1.6))
    $g.DrawString("Pocket Scratch 6", $titleFont, $dark, $titleRect, $format)
    $subRect = New-Object System.Drawing.RectangleF(0, [float]($h * 0.65), $w, [float]($subSize * 1.8))
    $g.DrawString("native block studio for iOS 6", $subFont, $muted, $subRect, $format)

    $titleFont.Dispose()
    $subFont.Dispose()
    $dark.Dispose()
    $muted.Dispose()
    $format.Dispose()
    $g.Dispose()
    $bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "Wrote $outPath"
}

New-LaunchImage 320 480 96 20 12 (Join-Path $outDir "Default.png")
New-LaunchImage 640 960 192 40 24 (Join-Path $outDir "Default@2x.png")

$icon.Dispose()
