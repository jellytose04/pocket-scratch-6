$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$appDir = Join-Path $root "ios6-app"
New-Item -ItemType Directory -Force -Path $appDir | Out-Null

$size = 1024
$bmp = New-Object System.Drawing.Bitmap($size, $size)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic

# glassy blue background
$rect = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
  $rect,
  [System.Drawing.Color]::FromArgb(255, 97, 175, 238),
  [System.Drawing.Color]::FromArgb(255, 15, 55, 96),
  90)
$g.FillRectangle($bg, $rect)

$glossRect = New-Object System.Drawing.Rectangle(0, 0, $size, [int]($size * 0.5))
$gloss = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
  $glossRect,
  [System.Drawing.Color]::FromArgb(110, 255, 255, 255),
  [System.Drawing.Color]::FromArgb(0, 255, 255, 255),
  90)
$g.FillRectangle($gloss, $glossRect)

$glow = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(24, 255, 255, 255))
$g.FillEllipse($glow, -140, -300, 1300, 800)

$g.ScaleTransform($size / 512.0, $size / 512.0)

$border = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(130, 255, 255, 255), 3.5)
$g.DrawRectangle($border, 6, 6, 500, 500)

$shadow = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(50, 0, 18, 38))
$g.FillEllipse($shadow, 132, 392, 250, 34)

$orange = [System.Drawing.Color]::FromArgb(255, 244, 166, 61)
$orangeDark = [System.Drawing.Color]::FromArgb(255, 207, 119, 25)
$pink = [System.Drawing.Color]::FromArgb(255, 246, 170, 184)
$cream = [System.Drawing.Color]::FromArgb(255, 255, 246, 232)
$ink = [System.Drawing.Color]::FromArgb(255, 54, 38, 25)
$white = [System.Drawing.Color]::White

$leftEar = @(
  [System.Drawing.PointF]::new(126.0, 184.0),
  [System.Drawing.PointF]::new(102.0, 52.0),
  [System.Drawing.PointF]::new(228.0, 126.0)
)
$rightEar = @(
  [System.Drawing.PointF]::new(284.0, 126.0),
  [System.Drawing.PointF]::new(410.0, 52.0),
  [System.Drawing.PointF]::new(386.0, 184.0)
)
$leftInner = @(
  [System.Drawing.PointF]::new(145.0, 146.0),
  [System.Drawing.PointF]::new(132.0, 88.0),
  [System.Drawing.PointF]::new(190.0, 123.0)
)
$rightInner = @(
  [System.Drawing.PointF]::new(322.0, 123.0),
  [System.Drawing.PointF]::new(380.0, 88.0),
  [System.Drawing.PointF]::new(367.0, 146.0)
)

$orangeBrush = New-Object System.Drawing.SolidBrush($orange)
$pinkBrush = New-Object System.Drawing.SolidBrush($pink)
$outline = New-Object System.Drawing.Pen($white, 7)
$outline.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round

$g.FillPolygon($orangeBrush, $leftEar)
$g.FillPolygon($orangeBrush, $rightEar)
$g.DrawPolygon($outline, $leftEar)
$g.DrawPolygon($outline, $rightEar)
$g.FillPolygon($pinkBrush, $leftInner)
$g.FillPolygon($pinkBrush, $rightInner)

# rounded-square head, like a big block
$head = [System.Drawing.RectangleF]::new(118.0, 148.0, 276.0, 238.0)
$radius = 58.0
$headPath = New-Object System.Drawing.Drawing2D.GraphicsPath
$headPath.AddArc($head.X, $head.Y, $radius * 2, $radius * 2, 180, 90)
$headPath.AddArc($head.X + $head.Width - $radius * 2, $head.Y, $radius * 2, $radius * 2, 270, 90)
$headPath.AddArc($head.X + $head.Width - $radius * 2, $head.Y + $head.Height - $radius * 2, $radius * 2, $radius * 2, 0, 90)
$headPath.AddArc($head.X, $head.Y + $head.Height - $radius * 2, $radius * 2, $radius * 2, 90, 90)
$headPath.CloseFigure()

$headBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
  $head,
  [System.Drawing.Color]::FromArgb(255, 250, 178, 74),
  [System.Drawing.Color]::FromArgb(255, 226, 139, 33),
  [System.Drawing.Drawing2D.LinearGradientMode]::Vertical)
$g.FillPath($headBrush, $headPath)
$g.DrawPath($outline, $headPath)

# muzzle
$creamBrush = New-Object System.Drawing.SolidBrush($cream)
$g.FillEllipse($creamBrush, 198, 280, 116, 70)

# eyes
$eyeWhite = New-Object System.Drawing.SolidBrush($white)
$pupil = New-Object System.Drawing.SolidBrush($ink)
$g.FillEllipse($eyeWhite, 196, 223, 44, 60)
$g.FillEllipse($eyeWhite, 272, 223, 44, 60)
$g.FillEllipse($pupil, 210, 240, 20, 33)
$g.FillEllipse($pupil, 286, 240, 20, 33)
$sparkle = New-Object System.Drawing.SolidBrush($white)
$g.FillEllipse($sparkle, 213, 243, 7, 8)
$g.FillEllipse($sparkle, 289, 243, 7, 8)

# nose
$nose = @(
  [System.Drawing.PointF]::new(242.0, 286.0),
  [System.Drawing.PointF]::new(270.0, 286.0),
  [System.Drawing.PointF]::new(256.0, 303.0)
)
$g.FillPolygon($pinkBrush, $nose)
$g.DrawPolygon((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 176, 92, 104), 2.5)), $nose)

# mouth and whiskers
$inkPen = New-Object System.Drawing.Pen($ink, 4)
$inkPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$inkPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawLine($inkPen, 256, 303, 256, 314)
$mouth = New-Object System.Drawing.Drawing2D.GraphicsPath
$mouth.AddBezier(256, 314, 244, 326, 232, 318, 228, 310)
$mouth.AddBezier(256, 314, 268, 326, 280, 318, 284, 310)
$g.DrawPath($inkPen, $mouth)

$whisker = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(220, 255, 255, 255), 3.5)
$whisker.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$whisker.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawLine($whisker, 200, 298, 156, 288)
$g.DrawLine($whisker, 200, 306, 154, 306)
$g.DrawLine($whisker, 202, 314, 158, 324)
$g.DrawLine($whisker, 312, 298, 356, 288)
$g.DrawLine($whisker, 312, 306, 358, 306)
$g.DrawLine($whisker, 310, 314, 354, 324)

# glossy highlight on the head
$highlight = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(55, 255, 255, 255))
$g.FillEllipse($highlight, 160, 172, 150, 54)

# little green flag, bottom right
$pole = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(245, 255, 255, 255), 7)
$pole.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$pole.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawLine($pole, 430, 354, 430, 452)
$flag = @(
  [System.Drawing.PointF]::new(434.0, 358.0),
  [System.Drawing.PointF]::new(486.0, 371.0),
  [System.Drawing.PointF]::new(434.0, 394.0)
)
$greenBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 89, 192, 89))
$greenPen = New-Object System.Drawing.Pen($white, 4)
$g.FillPolygon($greenBrush, $flag)
$g.DrawPolygon($greenPen, $flag)

$g.Dispose()

function Save-Icon([string]$path, [int]$w, [int]$h) {
  $out = New-Object System.Drawing.Bitmap($w, $h)
  $og = [System.Drawing.Graphics]::FromImage($out)
  $og.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $og.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $og.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $og.DrawImage($bmp, 0, 0, $w, $h)
  $out.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $og.Dispose()
  $out.Dispose()
  Write-Output ("Wrote " + $path)
}

Save-Icon (Join-Path $root "icon.png") 144 144
Save-Icon (Join-Path $appDir "Icon.png") 57 57
Save-Icon (Join-Path $appDir "Icon@2x.png") 114 114
Save-Icon (Join-Path $appDir "Icon-72.png") 72 72
Save-Icon (Join-Path $appDir "Icon-72@2x.png") 144 144
Save-Icon (Join-Path $appDir "iTunesArtwork") 512 512

$bmp.Dispose()
