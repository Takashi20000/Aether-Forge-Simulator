# Formata todos os .luau do projeto com o stylua do Rokit.
# Uso: powershell -ExecutionPolicy Bypass -File tools/ci/format.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

$bin = Join-Path $env:USERPROFILE ".rokit\bin"
$env:PATH = "$bin;$env:PATH"

stylua src/
exit $LASTEXITCODE
