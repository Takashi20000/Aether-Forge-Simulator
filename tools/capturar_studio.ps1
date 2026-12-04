# Captura de tela do Roblox Studio em widescreen 16:9 (sem exigir F11).
#
# Regra do projeto (AGENTS.md §6): a evidência visual é sempre 16:9 e a viewport
# não pode estar espremida por docks/ribbon. O script:
#   1. escolhe a MAIOR janela do RobloxStudioBeta (o splash do plugin tem 350x60);
#   2. mede a proporção atual; se já estiver em 16:9 (tolerância 3,5%) não toca
#      na janela (foco/resize podem derrubar o Full Screen do operador);
#   3. fora de 16:9, redimensiona a janela para 16:9 dentro da área útil;
#   4. captura com PrintWindow(PW_RENDERFULLCONTENT), repetindo enquanto a
#      imagem sair chapada (o viewport fica branco por alguns segundos no Play);
#   5. grava .opencode/screenshots/<Pasta>/<nome>.png e .../latest.png;
#   6. restaura apenas o que mudou (tamanho anterior da janela).
#
# Parâmetros:
#   -Nome        nome do arquivo (default "shot")
#   -Tentativas  quantas capturas tentar até a imagem ter variação (default 12)
#   -Pasta       subpasta em .opencode/screenshots (default "tour"; use
#                "diagnostico" para os prints de diagnóstico)
#
# Pré-requisito operacional: nenhum. O F11 deixou de ser exigido em 2026-12-04;
# em tela cheia o script apenas detecta e captura, fora dela ajusta para 16:9.

param(
    [string]$Nome = "shot",
    [int]$Tentativas = 12,
    [string]$Pasta = "tour",
    [switch]$TentarFullscreen
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @'
using System;
using System.Runtime.InteropServices;
public class AetherFullScreen {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdcBlt, uint flags);
    // Foco real: SetForegroundWindow sozinho é ignorado quando o processo está em background.
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool fAttach);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, int dx, int dy, uint dwData, UIntPtr dwExtraInfo);
    // Redimensiona a janela para uma proporção fixa (16:9) antes da captura.
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
}
'@

$VK_F11 = [byte]0x7A
$KEYEVENTF_KEYUP = [uint32]0x0002
$MOUSEEVENTF_LEFTDOWN = [uint32]0x0002
$MOUSEEVENTF_LEFTUP = [uint32]0x0004

# Força o Studio para o primeiro plano de verdade (anexa a fila de input do
# thread que está em foco). Sem isso o SendKeys/F11 vai para outra janela.
function Set-FocoForcado {
    param([IntPtr]$Janela, [switch]$SemMaximizar)
    $atual = [AetherFullScreen]::GetForegroundWindow()
    $idAtual = [uint32]0
    $idAlvo = [uint32]0
    [AetherFullScreen]::GetWindowThreadProcessId($atual, [ref]$idAtual) | Out-Null
    [AetherFullScreen]::GetWindowThreadProcessId($Janela, [ref]$idAlvo) | Out-Null
    $eu = [AetherFullScreen]::GetCurrentThreadId()
    if ($idAtual -ne [uint32]0 -and $idAtual -ne $eu) {
        [AetherFullScreen]::AttachThreadInput($eu, $idAtual, $true) | Out-Null
    }
    [AetherFullScreen]::BringWindowToTop($Janela) | Out-Null
    [AetherFullScreen]::SetForegroundWindow($Janela) | Out-Null
    # Maximizar derruba o Full Screen (F11) do Studio: só fazemos quando pedido.
    if (-not $SemMaximizar) {
        [AetherFullScreen]::ShowWindow($Janela, 3) | Out-Null
    }
    Start-Sleep -Milliseconds 250
    if ($idAtual -ne [uint32]0 -and $idAtual -ne $eu) {
        [AetherFullScreen]::AttachThreadInput($eu, $idAtual, $false) | Out-Null
    }
}

# Clica no centro do viewport: o F11 do Studio só responde com o viewport focado.
function Invoke-CliqueViewport {
    param([IntPtr]$Janela)
    $r = New-Object AetherFullScreen+RECT
    if (-not [AetherFullScreen]::GetWindowRect($Janela, [ref]$r)) { return }
    $x = $r.Left + [int](($r.Right - $r.Left) / 2)
    $y = $r.Top + [int](($r.Bottom - $r.Top) * 0.55)
    [AetherFullScreen]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 120
    [AetherFullScreen]::mouse_event($MOUSEEVENTF_LEFTDOWN, 0, 0, 0, [UIntPtr]::Zero)
    [AetherFullScreen]::mouse_event($MOUSEEVENTF_LEFTUP, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 150
}

function Send-F11 {
    [AetherFullScreen]::keybd_event($VK_F11, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [AetherFullScreen]::keybd_event($VK_F11, 0, $KEYEVENTF_KEYUP, [UIntPtr]::Zero)
}

# Maior janela visível do processo: evita capturar o splash de 350x60.
function Get-MaiorJanelaStudio {
    param([uint32]$PidAlvo)
    # Variáveis de escopo de script: o callback do EnumWindows não fecha sobre locais.
    $script:melhorJanela = [IntPtr]::Zero
    $script:melhorArea = 0
    $callback = [AetherFullScreen+EnumWindowsProc]{
        param($hWnd, $lParam)
        $dono = [uint32]0
        [AetherFullScreen]::GetWindowThreadProcessId($hWnd, [ref]$dono) | Out-Null
        if ($dono -eq $PidAlvo -and [AetherFullScreen]::IsWindowVisible($hWnd)) {
            $r = New-Object AetherFullScreen+RECT
            if ([AetherFullScreen]::GetWindowRect($hWnd, [ref]$r)) {
                $w = $r.Right - $r.Left
                $h = $r.Bottom - $r.Top
                $area = $w * $h
                if ($w -gt 600 -and $area -gt $script:melhorArea) {
                    $script:melhorArea = $area
                    $script:melhorJanela = $hWnd
                }
            }
        }
        return $true
    }
    [AetherFullScreen]::EnumWindows($callback, [IntPtr]::Zero) | Out-Null
    return $script:melhorJanela
}

# Variação de luminância por amostragem: imagem chapada (branco/preto) reprova.
function Get-Variacao {
    param([System.Drawing.Bitmap]$Bmp)
    $min = 255
    $max = 0
    $passoX = [Math]::Max(1, [int]($Bmp.Width / 48))
    $passoY = [Math]::Max(1, [int]($Bmp.Height / 32))
    for ($x = 0; $x -lt $Bmp.Width; $x += $passoX) {
        for ($y = 0; $y -lt $Bmp.Height; $y += $passoY) {
            $c = $Bmp.GetPixel($x, $y)
            $lum = [int](($c.R * 0.299) + ($c.G * 0.587) + ($c.B * 0.114))
            if ($lum -lt $min) { $min = $lum }
            if ($lum -gt $max) { $max = $lum }
        }
    }
    return ($max - $min)
}

$proc = Get-Process -Name "RobloxStudioBeta" -ErrorAction SilentlyContinue |
    Sort-Object -Property @{ Expression = { $_.MainWindowHandle -ne 0 }; Descending = $true } |
    Select-Object -First 1
if (-not $proc) { Write-Output "ERRO: RobloxStudioBeta nao encontrado"; exit 1 }

$janela = Get-MaiorJanelaStudio -PidAlvo ([uint32]$proc.Id)
if ($janela -eq [IntPtr]::Zero) { $janela = $proc.MainWindowHandle }
if ($janela -eq [IntPtr]::Zero) { Write-Output "ERRO: janela do Studio nao localizada"; exit 1 }

# Minimizada: GetWindowRect devolve a faixa de ~160x28 do título. Restaura
# antes de medir; sem isso a captura grava só os botões da janela.
if ([AetherFullScreen]::IsIconic($janela)) {
    [AetherFullScreen]::ShowWindow($janela, 9) | Out-Null  # SW_RESTORE
    Start-Sleep -Milliseconds 700
}

$estavaMaximizada = [AetherFullScreen]::IsZoomed($janela)
$rectOriginal = New-Object AetherFullScreen+RECT
[AetherFullScreen]::GetWindowRect($janela, [ref]$rectOriginal) | Out-Null
$mexeuNaJanela = $false
$emTelaCheia = $false
$capturou = $false

# Tela cheia real: a janela cobre o monitor inteiro (inclusive a barra de tarefas).
# Maximizar não conta — o F11 do Studio é mais alto que uma janela maximizada.
Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
$monitor = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
function Test-TelaCheia {
    param([IntPtr]$Janela)
    $r = New-Object AetherFullScreen+RECT
    [AetherFullScreen]::GetWindowRect($Janela, [ref]$r) | Out-Null
    $larg = $r.Right - $r.Left
    $alt = $r.Bottom - $r.Top
    return ($r.Left -le 1 -and $r.Top -le 1 -and
        $larg -ge ($monitor.Width - 2) -and $alt -ge ($monitor.Height - 2))
}

try {
    # 1) Confere a proporção atual. Em 16:9 (tolerância 3,5%) não tocamos na
    #    janela: foco/resize derrubam o Full Screen (F11) do Studio.
    $rectAtual = New-Object AetherFullScreen+RECT
    [AetherFullScreen]::GetWindowRect($janela, [ref]$rectAtual) | Out-Null
    $largAtual = [Math]::Max(1, $rectAtual.Right - $rectAtual.Left)
    $altAtual = [Math]::Max(1, $rectAtual.Bottom - $rectAtual.Top)
    $proporcao = $largAtual / $altAtual
    $emTelaCheia = Test-TelaCheia -Janela $janela

    if ([Math]::Abs($proporcao - (16 / 9)) -gt 0.035) {
        # 2) Fora do widescreen: redimensiona para 16:9 dentro da área útil.
        $util = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
        $altAlvo = [int]($util.Height * 0.92)
        $largAlvo = [int][Math]::Round($altAlvo * 16 / 9)
        if ($largAlvo -gt $util.Width) {
            $largAlvo = [int]($util.Width * 0.94)
            $altAlvo = [int][Math]::Round($largAlvo * 9 / 16)
        }
        $x = $util.X + [int](($util.Width - $largAlvo) / 2)
        $y = $util.Y + [int](($util.Height - $altAlvo) / 2)
        # SWP_NOZORDER | SWP_NOACTIVATE
        [AetherFullScreen]::SetWindowPos($janela, [IntPtr]::Zero, $x, $y, $largAlvo, $altAlvo, 0x0014) | Out-Null
        $mexeuNaJanela = $true
        Start-Sleep -Milliseconds 700
    }

    $rect = New-Object AetherFullScreen+RECT
    [AetherFullScreen]::GetWindowRect($janela, [ref]$rect) | Out-Null
    $largura = $rect.Right - $rect.Left
    $altura = $rect.Bottom - $rect.Top
    if ($largura -le 0 -or $altura -le 0) { Write-Output "ERRO: janela sem dimensao"; exit 1 }

    $destino = Join-Path (Get-Location) ".opencode\screenshots"
    # Subpasta sanitizada: evita path traversal e mantém `tour` como padrão.
    $subpasta = if ([string]::IsNullOrWhiteSpace($Pasta)) { "tour" } else { $Pasta.Trim() }
    if ($subpasta -match "\.\.") {
        Write-Output "ERRO: pasta de saida invalida"
        exit 1
    }
    $saida = Join-Path $destino $subpasta
    New-Item -ItemType Directory -Force -Path $destino | Out-Null
    New-Item -ItemType Directory -Force -Path $saida | Out-Null

    $arquivo = Join-Path $saida "$Nome.png"
    $variancia = 0
    for ($i = 1; $i -le $Tentativas; $i++) {
        $bmp = New-Object System.Drawing.Bitmap $largura, $altura
        $gfx = [System.Drawing.Graphics]::FromImage($bmp)
        $hdc = $gfx.GetHdc()
        $ok = [AetherFullScreen]::PrintWindow($janela, $hdc, 2)  # PW_RENDERFULLCONTENT
        $gfx.ReleaseHdc($hdc)
        if (-not $ok) {
            # Fallback: cópia de tela (exige a janela em primeiro plano).
            [AetherFullScreen]::SetForegroundWindow($janela) | Out-Null
            Start-Sleep -Milliseconds 250
            $gfx.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
        }
        $variancia = Get-Variacao -Bmp $bmp
        if ($variancia -ge 12 -or $i -eq $Tentativas) {
            $bmp.Save($arquivo, [System.Drawing.Imaging.ImageFormat]::Png)
            $bmp.Save((Join-Path $destino "latest.png"), [System.Drawing.Imaging.ImageFormat]::Png)
            $gfx.Dispose()
            $bmp.Dispose()
            $capturou = $true
            break
        }
        $gfx.Dispose()
        $bmp.Dispose()
        Start-Sleep -Milliseconds 300
    }
}
finally {
    # Restaura só o que mudamos — em F11 não mexemos em nada.
    if ($mexeuNaJanela) {
        if ($estavaMaximizada) {
            [AetherFullScreen]::ShowWindow($janela, 3) | Out-Null  # SW_MAXIMIZE
        }
        else {
            $l = $rectOriginal.Right - $rectOriginal.Left
            $a = $rectOriginal.Bottom - $rectOriginal.Top
            [AetherFullScreen]::SetWindowPos(
                $janela, [IntPtr]::Zero, $rectOriginal.Left, $rectOriginal.Top, $l, $a, 0x0014
            ) | Out-Null
        }
    }
}

if (-not $capturou) { Write-Output "ERRO: captura nao concluida"; exit 1 }
$modo = if ($emTelaCheia) { "fullscreen" } else { "widescreen-16x9" }
Write-Output "SHOT_OK $arquivo ($largura x $altura, var $variancia, $modo)"
