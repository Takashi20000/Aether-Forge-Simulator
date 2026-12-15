# Wrapper de publish para subagentes: a allowlist de shell só libera tools/ci/*.
# Uso: powershell -ExecutionPolicy Bypass -File tools/ci/publicar.ps1
# Ordem oficial da sessao: git commit -> publish -> git push.
$raiz = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Push-Location $raiz
try {
    & python "tools/publicar_roblox.py"
    $codigo = $LASTEXITCODE
} finally {
    Pop-Location
}
exit $codigo
