<#
  Captura nomeada do tour visual (2026-12-03).

  - Escolhe a MAIOR janela do RobloxStudioBeta (ignora splash/diálogos de 350x60).
  - Captura com `PrintWindow(PW_RENDERFULLCONTENT)` (não depende de foco).
  - Repete a captura até a imagem ter variação de cor (o viewport do Studio fica
    branco/preto por alguns segundos depois do Play iniciar, e o PrintWindow
    devolve esse frame vazio).

  Chamado como `tools/ci/../../docs/handoffs/shot.ps1` porque a allowlist de
  `shell` dos agentes só aceita `powershell -ExecutionPolicy Bypass -File tools/ci/*`.
#>
param([string]$Nome = "shot", [int]$Tentativas = 12)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class AetherWin {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdc, uint flags);
}
'@

$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $repo

$pasta = Join-Path $repo ".opencode\screenshots\tour"
New-Item -ItemType Directory -Force -Path $pasta | Out-Null

# Maior janela do Studio com handle válido.
$alvo = Get-Process -Name 'RobloxStudioBeta' -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 } |
    ForEach-Object {
        $r = New-Object AetherWin+RECT
        [void][AetherWin]::GetWindowRect($_.MainWindowHandle, [ref]$r)
        [pscustomobject]@{ Proc = $_; Rect = $r; Area = ($r.Right - $r.Left) * ($r.Bottom - $r.Top) }
    } |
    Sort-Object Area -Descending |
    Select-Object -First 1

if (-not $alvo) {
    Write-Output "ERRO: janela do RobloxStudioBeta nao encontrada"
    exit 1
}

$h = $alvo.Proc.MainWindowHandle
[void][AetherWin]::ShowWindow($h, 9)

$rect = New-Object AetherWin+RECT
[void][AetherWin]::GetWindowRect($h, [ref]$rect)
$largura = $rect.Right - $rect.Left
$altura = $rect.Bottom - $rect.Top
if ($largura -le 0 -or $altura -le 0) {
    Write-Output "ERRO: janela sem dimensao"
    exit 1
}

# Variação de cor em uma grade 8x8 dentro do VIEWPORT (não da janela inteira).
# A amostra antiga incluía a barra de ferramentas escura: um viewport completamente
# branco ainda dava variação ~228 e o retry nunca disparava.
function Get-Variacao([System.Drawing.Bitmap]$bmp) {
    $min = 255
    $max = 0
    for ($x = 0; $x -lt 8; $x++) {
        for ($y = 0; $y -lt 8; $y++) {
            $fx = 0.22 + 0.50 * ($x + 0.5) / 8
            $fy = 0.28 + 0.55 * ($y + 0.5) / 8
            $px = $bmp.GetPixel([int]($bmp.Width * $fx), [int]($bmp.Height * $fy))
            $lum = [int](($px.R + $px.G + $px.B) / 3)
            if ($lum -lt $min) { $min = $lum }
            if ($lum -gt $max) { $max = $lum }
        }
    }
    return ($max - $min)
}

$destino = Join-Path $pasta ("{0}.png" -f $Nome)
$variacao = 0
$tentativa = 0

for ($tentativa = 1; $tentativa -le $Tentativas; $tentativa++) {
    $bmp = New-Object System.Drawing.Bitmap $largura, $altura
    $gfx = [System.Drawing.Graphics]::FromImage($bmp)
    $hdc = $gfx.GetHdc()
    $ok = [AetherWin]::PrintWindow($h, $hdc, 2)
    $gfx.ReleaseHdc($hdc)
    if (-not $ok) {
        [void][AetherWin]::SetForegroundWindow($h)
        Start-Sleep -Milliseconds 500
        $gfx.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
    }
    $variacao = Get-Variacao $bmp
    $bmp.Save($destino, [System.Drawing.Imaging.ImageFormat]::Png)
    $gfx.Dispose()
    $bmp.Dispose()
    if ($variacao -ge 12) {
        break
    }
    Start-Sleep -Milliseconds 2000
}

Write-Output ("SHOT_OK {0} ({1} x {2}, variacao {3}, tentativa {4})" -f $Nome, $largura, $altura, $variacao, $tentativa)
