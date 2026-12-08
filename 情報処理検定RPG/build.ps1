# 用語リスト案.csv と 主人公.jpg を template.html に埋め込んで、index.html を作ります。
# 「用語リストを反映する.bat」から実行されます。
$ErrorActionPreference = 'Stop'
$dir = $PSScriptRoot
$csv = Join-Path $dir '用語リスト案.csv'
$img = Join-Path $dir '主人公.jpg'
$tpl = Join-Path $dir 'template.html'
$out = Join-Path $dir 'index.html'

# --- 用語（列の順番：No, エリア, 用語, 意味, 確認メモ） ---
$rows = Import-Csv $csv -Encoding UTF8
$terms = @()
foreach ($r in $rows) {
    $v = @($r.PSObject.Properties | ForEach-Object { [string]$_.Value })
    if ($v.Count -ge 4 -and $v[2].Trim() -and $v[3].Trim()) {
        $terms += [pscustomobject]@{ no = $v[0].Trim(); area = $v[1].Trim(); term = $v[2].Trim(); mean = $v[3].Trim() }
    }
}
$json = ConvertTo-Json @($terms) -Compress -Depth 3

# --- 主人公の画像（小さくして埋め込む） ---
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Image]::FromFile($img)
$w = 360; $h = [int]($src.Height * $w / $src.Width)
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.DrawImage($src, 0, 0, $w, $h)
$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$ep = New-Object System.Drawing.Imaging.EncoderParameters 1
$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 85L
$ms = New-Object System.IO.MemoryStream
$bmp.Save($ms, $codec, $ep)
$b64 = [Convert]::ToBase64String($ms.ToArray())
$g.Dispose(); $bmp.Dispose(); $src.Dispose(); $ms.Dispose()

# --- 組み立て ---
$html = [IO.File]::ReadAllText($tpl, [Text.Encoding]::UTF8)
$html = $html.Replace('/*__TERMS__*/[]', $json).Replace('__HERO_IMG__', "data:image/jpeg;base64,$b64")
[IO.File]::WriteAllText($out, $html, (New-Object Text.UTF8Encoding $false))

Write-Host ""
Write-Host "できました： index.html （用語 $($terms.Count) 語）"
Write-Host "index.html をダブルクリックすると遊べます。"
