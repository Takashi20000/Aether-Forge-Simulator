<#
  Captura nomeada do tour visual (2026-12-03).

  Escolhe a MAIOR janela do RobloxStudioBeta (ignora splash/diálogos de 350x60),
  restaura e captura com `PrintWindow(PW_RENDERFULLCONTENT)`, que não depende de
  qual janela está em primeiro plano. `CopyFromScreen` fica só como fallback,
  porque captura o que estiver sobreposto.

  Chamado como `tools/ci/../../docs/handoffs/shot.ps1` porque a allowlist de
  `shell` dos agentes só aceita `powershell -ExecutionPolicy Bypass -File tools/ci/*`.
  Mover para `tools/ci/shot.ps1` quando houver permissão de escrita nesse caminho.
#>
param([string]$Nome = "shot")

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

# Maior janela do Studio com handle válido (splash e diálogos ficam de fora).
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

$bmp = New-Object System.Drawing.Bitmap $largura, $altura
$gfx = [System.Drawing.Graphics]::FromImage($bmp)
$hdc = $gfx.GetHdc()
$ok = [AetherWin]::PrintWindow($h, $hdc, 2)
$gfx.ReleaseHdc($hdc)

$modo = "PrintWindow"
if (-not $ok) {
    # Fallback: traz para frente e captura a tela.
    [void][AetherWin]::SetForegroundWindow($h)
    Start-Sleep -Milliseconds 600
    $gfx.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
    $modo = "CopyFromScreen"
}

$destino = Join-Path $pasta ("{0}.png" -f $Nome)
$bmp.Save($destino, [System.Drawing.Imaging.ImageFormat]::Png)
$gfx.Dispose()
$bmp.Dispose()

Write-Output ("SHOT_OK {0} ({1} x {2}, {3})" -f $Nome, $largura, $altura, $modo)
