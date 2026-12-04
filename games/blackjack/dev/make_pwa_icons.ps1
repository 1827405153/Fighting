param(
    [string]$OutDir = "E:\DSH\DSH Working\SourceCode\blackjack\build\pwa",
    [int[]]$Sizes = @(180, 192, 512)
)

Add-Type -AssemblyName System.Drawing

function New-Icon([int]$size, [string]$path) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # 背景：深墨绿
    $bg = New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml("#0A2B22"))
    $g.FillRectangle($bg, 0, 0, $size, $size)

    # 金色圆角内框
    $pad = [int]($size * 0.06)
    $penW = [Math]::Max(2.0, $size * 0.014)
    $gold = New-Object System.Drawing.Pen ([System.Drawing.ColorTranslator]::FromHtml("#D4AF37"), $penW)
    $r = [int]($size * 0.16)
    $path2 = New-Object System.Drawing.Drawing2D.GraphicsPath
    $x = $pad; $y = $pad; $w = $size - 2*$pad; $h = $size - 2*$pad
    $path2.AddArc($x, $y, $r, $r, 180, 90)
    $path2.AddArc($x + $w - $r, $y, $r, $r, 270, 90)
    $path2.AddArc($x + $w - $r, $y + $h - $r, $r, $r, 0, 90)
    $path2.AddArc($x, $y + $h - $r, $r, $r, 90, 90)
    $path2.CloseFigure()
    $g.DrawPath($gold, $path2)

    # "21" 衬线字
    $fontSize = [single]($size * 0.44)
    $font = New-Object System.Drawing.Font("Georgia", $fontSize, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $brush = New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml("#F3E3A3"))
    $fmt = New-Object System.Drawing.StringFormat
    $fmt.Alignment = [System.Drawing.StringAlignment]::Center
    $fmt.LineAlignment = [System.Drawing.StringAlignment]::Center
    $rect = New-Object System.Drawing.RectangleF(0, 0, $size, $size)
    $g.DrawString("21", $font, $brush, $rect, $fmt)

    # 顶部小红菱形
    $red = New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml("#C8102E"))
    $d = $size * 0.045
    $cx = $size / 2.0; $cy = $size * 0.17
    $g.FillPolygon($red, [System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF($cx, ($cy - $d))),
        (New-Object System.Drawing.PointF(($cx + $d), $cy)),
        (New-Object System.Drawing.PointF($cx, ($cy + $d))),
        (New-Object System.Drawing.PointF(($cx - $d), $cy))
    ))

    $g.Dispose()
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "  icon: $(Split-Path $path -Leaf) ${size}x${size}"
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
foreach ($s in $Sizes) {
    New-Icon -size $s -path (Join-Path $OutDir "icon-$s.png")
}
# iOS 主屏幕图标固定用 apple-touch-icon.png（180x180）
Copy-Item (Join-Path $OutDir "icon-180.png") (Join-Path $OutDir "apple-touch-icon.png") -Force
Write-Host "PWA 图标生成完成 -> $OutDir"
