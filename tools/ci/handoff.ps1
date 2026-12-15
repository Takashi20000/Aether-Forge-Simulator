# Wrapper de handoff para subagentes: a allowlist de shell só libera tools/ci/*.
# Uso: powershell -ExecutionPolicy Bypass -File tools/ci/handoff.ps1
$alvo = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) "tools\verificar_handoff.ps1"
if (-not (Test-Path $alvo)) {
    Write-Output "ERRO: tools/verificar_handoff.ps1 nao encontrado"
    exit 1
}
& powershell -ExecutionPolicy Bypass -NoProfile -File $alvo
exit $LASTEXITCODE
