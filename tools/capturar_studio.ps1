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

# Maior janela visivel do Roblox Studio cujo titulo bate com o alvo esperado.
# Evita capturar splash (350x60) e evita janela errada (outra instancia/place).
function Get-MaiorJanelaStudio {
    param([string[]]$TitulosAceitos)
    $script:melhorJanela = [IntPtr]::Zero
    $script:melhorArea = 0
    $script:melhorTitulo = ""
    $script:encontradas = @()
    $callback = [AetherFullScreen+EnumWindowsProc]{
        param($hWnd, $lParam)
        $dono = [uint32]0
        [AetherFullScreen]::GetWindowThreadProcessId($hWnd, [ref]$dono) | Out-Null
        if ($dono -eq 0 -or -not [AetherFullScreen]::IsWindowVisible($hWnd)) { return $true }
        $proc = Get-Process -Id $dono -ErrorAction SilentlyContinue
        if (-not $proc -or $proc.ProcessName -ne "RobloxStudioBeta") { return $true }
        $titulo = $proc.MainWindowTitle
        if ([string]::IsNullOrWhiteSpace($titulo)) { return $true }
        $okTitulo = $false
        foreach ($t in $TitulosAceitos) {
            if ($titulo.ToLower().Contains($t.ToLower())) { $okTitulo = $true; break }
        }
        $r = New-Object AetherFullScreen+RECT
        if (-not [AetherFullScreen]::GetWindowRect($hWnd, [ref]$r)) { return $true }
        $w = $r.Right - $r.Left
        $h = $r.Bottom - $r.Top
        $area = $w * $h
        if ($w -le 600 -or $h -le 200) { return $true }
        $script:encontradas += ("$titulo ($w x $h)")
        if (-not $okTitulo) { return $true }
        if ($area -gt $script:melhorArea) {
            $script:melhorArea = $area
            $script:melhorJanela = $hWnd
            $script:melhorTitulo = $titulo
        }
        return $true
    }
    [AetherFullScreen]::EnumWindows($callback, [IntPtr]::Zero) | Out-Null
    return @{
        Janela = $script:melhorJanela
        Titulo = $script:melhorTitulo
        Area = $script:melhorArea
        Encontradas = $script:encontradas
    }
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

$proc = Get-Process -Name "RobloxStudioBeta" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $proc) { Write-Output "ERRO: RobloxStudioBeta nao encontrado"; exit 1 }

$alvoTitulos = @("build.rbxlx", "Aether Forge Simulator")
# Override opcional de QA: restringe a captura a janela com este titulo.
if (-not [string]::IsNullOrWhiteSpace($env:AETHER_SHOT_TITULO)) {
    $alvoTitulos = @($env:AETHER_SHOT_TITULO)
}
$infoJanela = Get-MaiorJanelaStudio -TitulosAceitos $alvoTitulos
$janela = [IntPtr]$infoJanela.Janela
if ($janela -eq [IntPtr]::Zero) {
    $lista = if ($infoJanela.Encontradas.Count -gt 0) { ($infoJanela.Encontradas -join " | ") } else { "(nenhuma janela visivel grande)" }
    Write-Output "ERRO: janela alvo do Roblox Studio nao encontrada. Esperado titulo contendo: $($alvoTitulos -join ' ou '). Janelas visiveis: $lista"
    exit 1
}
# Minimizada: GetWindowRect devolve a faixa de ~160x28 do titulo. Restaura
# antes de medir; sem isso a captura grava so os botoes da janela.
if ([AetherFullScreen]::IsIconic($janela)) {
    [AetherFullScreen]::ShowWindow($janela, 9) | Out-Null  # SW_RESTORE
    Start-Sleep -Milliseconds 700
}

# Traz a janela alvo para primeiro plano antes de medir/capturar.
Set-FocoForcado -Janela $janela -SemMaximizar
Start-Sleep -Milliseconds 350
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

    $repo = (Get-Location).Path
    $destinoLegacy = Join-Path $repo ".opencode\screenshots"
    # Subpasta sanitizada: evita path traversal.
    $subpasta = if ([string]::IsNullOrWhiteSpace($Pasta)) { "tour" } else { $Pasta.Trim() }
    if ($subpasta -match "\.\.") {
        Write-Output "ERRO: pasta de saida invalida"
        exit 1
    }
    if ([System.IO.Path]::IsPathRooted($subpasta)) {
        $saida = $subpasta
    } elseif ($subpasta -match "[/\\\\]") {
        # Caminho solicitado relativo a raiz do repo (ex: debug_screenshots/etapa_b).
        $saida = Join-Path $repo $subpasta
    } else {
        # Compatibilidade: tour/diagnostico continuam em .opencode/screenshots/<pasta>.
        $saida = Join-Path $destinoLegacy $subpasta
    }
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
        if ($variancia -ge 12) {
            $bmp.Save($arquivo, [System.Drawing.Imaging.ImageFormat]::Png)
            $bmp.Save((Join-Path $saida "latest.png"), [System.Drawing.Imaging.ImageFormat]::Png)
            $gfx.Dispose()
            $bmp.Dispose()
            $capturou = $true
            break
        }
        if ($i -eq $Tentativas) {
            # Ultima tentativa: salva para diagnostico mas reprova como captura invalida.
            $bmp.Save($arquivo, [System.Drawing.Imaging.ImageFormat]::Png)
            $gfx.Dispose()
            $bmp.Dispose()
        } else {
            $gfx.Dispose()
            $bmp.Dispose()
        }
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

if (-not $capturou) {
    Write-Output "ERRO: captura invalida/monocromatica (var $variancia). Provavel janela errada ou viewport em branco. Arquivo: $arquivo"
    exit 1
}
$modo = if ($emTelaCheia) { "fullscreen" } else { "widescreen-16x9" }
Write-Output "SHOT_OK $arquivo ($largura x $altura, var $variancia, $modo, alvo=$($infoJanela.Titulo))"





