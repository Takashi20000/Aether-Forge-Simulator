# Roda selene e stylua com o PATH do Rokit.
# Uso: powershell -ExecutionPolicy Bypass -File tools/ci/lint.ps1
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root
$env:PATH = "$(Join-Path $env:USERPROFILE '.rokit\bin');$env:PATH"

Write-Output "=== selene ==="
selene src/
Write-Output "=== stylua --check ==="
stylua --check src/
