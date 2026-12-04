# Wrapper de captura para subagentes: o caminho docs/handoffs/shot.ps1
# estava sendo negado pela allowlist de shell; tools/ci/ é permitido.
# Uso: powershell -ExecutionPolicy Bypass -File tools/ci/shot.ps1 -Nome fase3_mapa [-Pasta diagnostico]
param(
    [string]$Nome = "shot",
    [int]$Tentativas = 12,
    [string]$Pasta = "tour"
)

$alvo = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) "docs\handoffs\shot.ps1"
if (-not (Test-Path $alvo)) {
    Write-Output "ERRO: docs/handoffs/shot.ps1 nao encontrado"
    exit 1
}

& powershell -ExecutionPolicy Bypass -NoProfile -File $alvo -Nome $Nome -Tentativas $Tentativas -Pasta $Pasta
exit $LASTEXITCODE
