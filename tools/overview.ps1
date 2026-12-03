# Coleta um panorama do projeto para o skill visao-projeto.
# Uso: powershell -ExecutionPolicy Bypass -File tools/overview.ps1
$ErrorActionPreference = "Continue"
Set-Location (Split-Path -Parent $PSScriptRoot)

Write-Output "=== DATA ==="
Get-Date -Format "yyyy-MM-dd HH:mm:ss"

Write-Output "`n=== GIT LOG ==="
git log -n 10 --oneline

Write-Output "`n=== GIT STATUS ==="
git status --short

Write-Output "`n=== ARQUIVOS LUAU ==="
$arquivos = Get-ChildItem src -Recurse -Filter *.luau -File
Write-Output "Total: $($arquivos.Count) arquivos, $([math]::Round(($arquivos | Measure-Object Length -Sum).Sum / 1KB, 1)) KB"
$arquivos | Sort-Object Length -Descending | Select-Object -First 5 |
    ForEach-Object { "{0,8:N1} KB  {1}" -f ($_.Length / 1KB), $_.FullName.Replace("$PWD\", "") }

Write-Output "`n=== DOCS ==="
Get-ChildItem docs -Recurse -File | ForEach-Object { $_.FullName.Replace("$PWD\", "") }

Write-Output "`n=== GATES RAPIDOS ==="
$bin = Join-Path $env:USERPROFILE ".rokit\bin"
$env:PATH = "$bin;$env:PATH"

selene src/ 2>&1 | Select-Object -Last 4
stylua --check src/ 2>&1 | Select-Object -First 5

if (Test-Path sourcemap.json) {
    $tipos = luau-lsp analyze --sourcemap=sourcemap.json --definitions=tools/ci/globalTypes.d.luau src/ 2>&1 | Out-String
    Write-Output "luau-lsp: $(([regex]::Matches($tipos, 'TypeError')).Count) erros de tipo"
}
else {
    Write-Output "sourcemap.json ausente: rode 'rojo sourcemap default.project.json -o sourcemap.json'"
}
