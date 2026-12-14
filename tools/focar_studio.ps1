# Traz o Roblox Studio para o primeiro plano.
# O viewport só renderiza com a janela em foco; PrintWindow e o screen_capture
# do MCP devolvem frame velho ou falham quando outra janela está na frente.
# SetForegroundWindow sozinho falha por foreground lock: anexamos a thread de
# input da janela atual, promovemos o Studio e desanexamos.
Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public class FocoStudio {
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr pid);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool attach);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int max);
}
"@

$processo = Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 } |
    Select-Object -First 1
if (-not $processo) {
    Write-Error "Nenhuma janela do Roblox Studio encontrada."
    exit 1
}

$janela = $processo.MainWindowHandle
$atual = [FocoStudio]::GetForegroundWindow()
$threadAtual = [FocoStudio]::GetCurrentThreadId()
$threadAtualJanela = [FocoStudio]::GetWindowThreadProcessId($atual, [IntPtr]::Zero)

[FocoStudio]::AttachThreadInput($threadAtual, $threadAtualJanela, $true) | Out-Null
[FocoStudio]::ShowWindow($janela, 3) | Out-Null
[FocoStudio]::BringWindowToTop($janela) | Out-Null
[FocoStudio]::SetForegroundWindow($janela) | Out-Null
[FocoStudio]::AttachThreadInput($threadAtual, $threadAtualJanela, $false) | Out-Null

Start-Sleep -Milliseconds 600
$depois = [FocoStudio]::GetForegroundWindow()
$titulo = New-Object System.Text.StringBuilder 512
[FocoStudio]::GetWindowText($depois, $titulo, 512) | Out-Null
if ($depois -eq $janela) {
    Write-Output "FOCO_OK $($titulo.ToString())"
} else {
    Write-Output "FOCO_FALHOU atual=$($titulo.ToString())"
    exit 1
}
