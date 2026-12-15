# ocr_translate.ps1 - called by DichAnh.ahk
# Capture a screen region -> Windows OCR (offline) -> translate -> write result to UTF-8 file.
# Engine: 'offline' = local Argos server, 'google' = Google Translate,
#         'auto' = Google when online, otherwise offline.
# Text mode: pass -InFile <UTF-8 text file> to translate typed text
#            (skips the screenshot and OCR steps).
# Output file format:
#   OK\n<engine used>\n<source text>\n<<<VI>>>\n<translation>
#   ERR\n<CODE>\n<details>
param(
    [int]$X, [int]$Y, [int]$W, [int]$H,
    [string]$OutFile,
    [string]$InFile = '',
    [int]$KeepLines = 0,
    [string]$From = 'en',
    [string]$To = 'vi',
    [string]$Engine = 'offline',
    [int]$ArgosPort = 5123
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Write-Result([string]$content) {
    [System.IO.File]::WriteAllText($OutFile, $content, $utf8)
}
function Fail([string]$code, [string]$detail) {
    Write-Result ("ERR`n" + $code + "`n" + $detail)
    exit 1
}

if ($InFile -ne '') {
    # ---------- Text mode: read the typed text ----------
    try { $text = [System.IO.File]::ReadAllText($InFile, $utf8).Trim() }
    catch { Fail 'INPUT' $_.Exception.Message }
} else {
    # ---------- 1. Screenshot ----------
    try {
        Add-Type -AssemblyName System.Drawing
        Add-Type -Name Dpi -Namespace Win32Ocr -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();'
        [void][Win32Ocr.Dpi]::SetProcessDPIAware()   # use real pixels on 125%/150% displays

        $bmp = New-Object System.Drawing.Bitmap($W, $H)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.CopyFromScreen($X, $Y, 0, 0, $bmp.Size)
        $g.Dispose()

        # Upscale small captures: OCR is much more accurate on larger text
        $scale = 1
        if ($W * 3 -le 6000 -and $H * 3 -le 6000 -and $H -lt 200) { $scale = 3 }
        elseif ($W * 2 -le 8000 -and $H * 2 -le 8000) { $scale = 2 }
        if ($scale -gt 1) {
            $big = New-Object System.Drawing.Bitmap(($W * $scale), ($H * $scale))
            $g2 = [System.Drawing.Graphics]::FromImage($big)
            $g2.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g2.DrawImage($bmp, 0, 0, ($W * $scale), ($H * $scale))
            $g2.Dispose(); $bmp.Dispose(); $bmp = $big
        }
        $img = Join-Path $env:TEMP 'ahk_ocr_capture.png'
        $bmp.Save($img, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
    } catch {
        Fail 'CAPTURE' $_.Exception.Message
    }

    # ---------- 2. OCR (Windows.Media.Ocr, runs offline) ----------
    try {
        Add-Type -AssemblyName System.Runtime.WindowsRuntime
        $null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
        $null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
        $null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]
        $null = [Windows.Globalization.Language, Windows.Globalization, ContentType = WindowsRuntime]

        $opName = 'IAsyncOperation' + [char]96 + '1'
        $asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
            $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
            $_.GetParameters()[0].ParameterType.Name -eq $opName
        })[0]
        function Await($op, [Type]$type) {
            $task = $asTaskGeneric.MakeGenericMethod($type).Invoke($null, @($op))
            [void]$task.Wait(-1)
            $task.Result
        }

        $engineOcr = $null
        foreach ($tag in @('en-US', 'en-GB', 'en')) {
            if (-not $engineOcr) {
                try { $engineOcr = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage([Windows.Globalization.Language]::new($tag)) } catch {}
            }
        }
        if (-not $engineOcr) { $engineOcr = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages() }
        if (-not $engineOcr) { Fail 'NOLANG' 'No OCR language installed' }

        $file    = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($img)) ([Windows.Storage.StorageFile])
        $stream  = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
        $decoder = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
        $sbmp    = Await ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
        $result  = Await ($engineOcr.RecognizeAsync($sbmp)) ([Windows.Media.Ocr.OcrResult])
        $stream.Dispose()

        $lines = @($result.Lines | ForEach-Object { $_.Text })
        if ($KeepLines -eq 1) { $text = $lines -join "`n" } else { $text = $lines -join ' ' }
        $text = $text.Trim()
    } catch {
        Fail 'OCR' $_.Exception.Message
    }
}
if ([string]::IsNullOrWhiteSpace($text)) { Fail 'NOTEXT' '' }

# ---------- 3. Translate ----------
function Translate-Google([string]$q) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    if ($q.Length -gt 4500) { $q = $q.Substring(0, 4500) }
    $src = $From
    $url = 'https://translate.googleapis.com/translate_a/single?client=gtx&sl=' + $src +
           '&tl=' + $To + '&dt=t&q=' + [Uri]::EscapeDataString($q)
    $wc = New-Object System.Net.WebClient
    $wc.Encoding = [System.Text.Encoding]::UTF8
    $wc.Headers.Add('User-Agent', 'Mozilla/5.0')
    $json = $wc.DownloadString($url)
    $data = ConvertFrom-Json -InputObject $json
    return ((@($data[0]) | ForEach-Object { $_[0] }) -join '')
}

function Translate-Offline([string]$q) {
    $wc = New-Object System.Net.WebClient
    $wc.Proxy = $null
    $wc.Encoding = [System.Text.Encoding]::UTF8
    $wc.Headers.Add('Content-Type', 'application/json; charset=utf-8')
    $body = ConvertTo-Json -InputObject @{ q = $q } -Compress
    $resp = $wc.UploadString("http://127.0.0.1:$ArgosPort/translate", 'POST', $body)
    return (ConvertFrom-Json -InputObject $resp).translatedText
}

$used = ''
$vi = $null
switch ($Engine) {
    'google' {
        try { $vi = Translate-Google $text; $used = 'Google' } catch { Fail 'NET' $_.Exception.Message }
    }
    'auto' {
        try { $vi = Translate-Google $text; $used = 'Google' }
        catch {
            try { $vi = Translate-Offline $text; $used = 'offline' } catch { Fail 'ARGOS' $_.Exception.Message }
        }
    }
    default {
        try { $vi = Translate-Offline $text; $used = 'offline' } catch { Fail 'ARGOS' $_.Exception.Message }
    }
}

Write-Result ("OK`n" + $used + "`n" + $text + "`n<<<VI>>>`n" + $vi)
exit 0
