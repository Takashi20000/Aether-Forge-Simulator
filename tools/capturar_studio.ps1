# Captura a janela do Roblox Studio para .opencode/screenshots/latest.png.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class Win32Capture {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdcBlt, uint flags);
}
'@
$proc = Get-Process -Name 'RobloxStudioBeta' -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $proc) { Write-Output 'ERRO: RobloxStudioBeta nao encontrado'; exit 1 }
$rect = New-Object Win32Capture+RECT
[Win32Capture]::GetWindowRect($proc.MainWindowHandle, [ref]$rect) | Out-Null
$largura = $rect.Right - $rect.Left
$altura = $rect.Bottom - $rect.Top
if ($largura -le 0 -or $altura -le 0) { Write-Output 'ERRO: janela sem dimensao'; exit 1 }
$bmp = New-Object System.Drawing.Bitmap $largura, $altura
$gfx = [System.Drawing.Graphics]::FromImage($bmp)
$hdc = $gfx.GetHdc()
$ok = [Win32Capture]::PrintWindow($proc.MainWindowHandle, $hdc, 2)
$gfx.ReleaseHdc($hdc)
if (-not $ok) {
    [Win32Capture]::SetForegroundWindow($proc.MainWindowHandle) | Out-Null
    Start-Sleep -Milliseconds 400
    $gfx.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
}
$destino = Join-Path (Get-Location) '.opencode\screenshots'
New-Item -ItemType Directory -Force -Path $destino | Out-Null
$arquivo = Join-Path $destino 'latest.png'
$bmp.Save($arquivo, [System.Drawing.Imaging.ImageFormat]::Png)
$gfx.Dispose(); $bmp.Dispose()
Write-Output "CAPTURA_OK: $arquivo ($largura x $altura)"
