<#
.SYNOPSIS
  Coleta diaria dos 15 SFX CC0 do SFXMint para o Aether Forge (sem commitar).

.DESCRIPTION
  - Le SFXMINT_API_KEY do ambiente do processo ou do escopo User do Windows (nunca imprime).
  - Consulta `python tools/sfxmint_fetch.py --status --quiet` sem rede.
  - Se 15/15 prontos: grava COMPLETO (15/15) no log e remove a tarefa agendada.
  - Senao: roda `--baixar --quiet`, registra log com timestamp e, se baixou audio novo,
    atualiza os blocos AUTO da vault com `tools/atualizar_vault.py`.
  - -DryRun: apenas consulta status e registra; nao baixa nem consome cota.
  - Nunca executa git commit/push nem publica o jogo.
#>
param(
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$Raiz = Split-Path -Parent $PSScriptRoot
Set-Location $Raiz

$Log = Join-Path $Raiz "assets\sfx\sfxmint_daily.log"
$TaskName = "AetherForge-SFXMint-Daily"

function Write-Log {
    param([string]$Texto)
    $linha = "[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Texto
    $pasta = Split-Path -Parent $Log
    if (-not (Test-Path $pasta)) {
        New-Item -ItemType Directory -Force -Path $pasta | Out-Null
    }
    Add-Content -Path $Log -Value $linha -Encoding UTF8
    Write-Output $linha
}

# Task Scheduler pode rodar com PATH reduzido: resolve o python.exe absoluto primeiro.
$Python = $null
$CandidatosPython = @(
    "C:\Users\w\AppData\Local\Programs\Python\Python312\python.exe",
    (Join-Path $env:LOCALAPPDATA "Programs\Python\Python312\python.exe"),
    (Join-Path $env:LOCALAPPDATA "Programs\Python\Python311\python.exe")
)
foreach ($candidato in $CandidatosPython) {
    if ($candidato -and (Test-Path -LiteralPath $candidato)) {
        $Python = $candidato
        break
    }
}
if (-not $Python) {
    $cmd = Get-Command python.exe -ErrorAction SilentlyContinue
    if ($cmd) {
        $Python = $cmd.Source
    }
}
if (-not $Python) {
    Write-Log "ERRO: python.exe nao encontrado (PATH reduzido do Task Scheduler)."
    exit 2
}

# Le a chave do escopo User se o processo (Task Scheduler) nao a tiver.
if (-not $env:SFXMINT_API_KEY) {
    $chave = [Environment]::GetEnvironmentVariable("SFXMINT_API_KEY", "User")
    if ($chave) {
        $env:SFXMINT_API_KEY = $chave
    }
}

$statusLinha = (& $Python "tools/sfxmint_fetch.py" --status --quiet 2>&1 | Out-String).Trim()
$statusCodigo = $LASTEXITCODE
if ($statusCodigo -ne 0) {
    Write-Log "ERRO ao consultar status (exit $statusCodigo): $statusLinha"
    exit $statusCodigo
}

$m = [regex]::Match($statusLinha, "SFXMint:\s*(\d+)/(\d+)\s+prontos")
if ($m.Success) {
    $prontos = [int]$m.Groups[1].Value
    $total = [int]$m.Groups[2].Value
} else {
    $prontos = 0
    $total = 15
}

if ($total -gt 0 -and $prontos -ge $total) {
    Write-Log "COMPLETO ($prontos/$total) - $statusLinha"
    if (-not $DryRun) {
        try {
            $tarefa = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
            if ($tarefa) {
                Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
                Write-Log "Tarefa $TaskName removida automaticamente (coleta 15/15 concluida)."
            }
        } catch {
            Write-Log "AVISO: nao foi possivel remover a tarefa ${TaskName}: $($_.Exception.Message)"
        }
    }
    exit 0
}

if ($DryRun) {
    Write-Log "DRYRUN - sem download | $statusLinha"
    exit 0
}

$extensoes = @(".ogg", ".mp3", ".wav")
$antes = @(
    Get-ChildItem (Join-Path $Raiz "assets\sfx") -File -ErrorAction SilentlyContinue |
        Where-Object { $extensoes -contains $_.Extension.ToLower() }
).Count

$saida = (& $Python "tools/sfxmint_fetch.py" --baixar --quiet 2>&1 | Out-String).Trim()
$codigo = $LASTEXITCODE

$depois = @(
    Get-ChildItem (Join-Path $Raiz "assets\sfx") -File -ErrorAction SilentlyContinue |
        Where-Object { $extensoes -contains $_.Extension.ToLower() }
).Count

Write-Log "baixar (exit $codigo): $saida"

if ($depois -gt $antes) {
    try {
        $vault = (& $Python "tools/atualizar_vault.py" 2>&1 | Out-String).Trim()
        Write-Log "vault atualizado apos $($depois - $antes) audio(s) novo(s)"
    } catch {
        Write-Log "AVISO: falha ao atualizar vault: $($_.Exception.Message)"
    }
}

if ($codigo -ne 0) {
    exit $codigo
}
exit 0
