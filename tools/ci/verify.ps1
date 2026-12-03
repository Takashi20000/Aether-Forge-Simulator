# Gates locais do Aether Forge Simulator.
# Uso: powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1
param(
    [switch]$SkipTypes,
    [switch]$SkipBuild,
    [int]$MaxTypeErrors = 45
)

$ErrorActionPreference = "Continue"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

$bin = Join-Path $env:USERPROFILE ".rokit\bin"
$env:PATH = "$bin;$env:PATH"

$defs = Join-Path $root "tools\ci\globalTypes.d.luau"
$results = @()

function Invoke-Gate {
    param([string]$Name, [scriptblock]$Action)
    Write-Host ""
    Write-Host "=== $Name ===" -ForegroundColor Cyan
    & $Action
    if ($LASTEXITCODE -eq 0) {
        $script:results += [pscustomobject]@{ Gate = $Name; Status = "OK" }
    }
    else {
        $script:results += [pscustomobject]@{ Gate = $Name; Status = "FALHOU ($LASTEXITCODE)" }
    }
}

if (-not (Test-Path $defs)) {
    Write-Host "Baixando definicoes do Roblox para o luau-lsp..." -ForegroundColor Yellow
    New-Item -ItemType Directory -Force (Split-Path $defs) | Out-Null
    Invoke-WebRequest -Uri "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau" -OutFile $defs
}

Invoke-Gate "rojo sourcemap" { rojo sourcemap default.project.json -o sourcemap.json }
Invoke-Gate "selene" { selene src/ }
Invoke-Gate "stylua" { stylua --check src/ }

if (-not $SkipTypes) {
    Write-Host ""
    Write-Host "=== luau-lsp ===" -ForegroundColor Cyan
    $typeOut = & luau-lsp analyze --sourcemap=sourcemap.json --definitions=tools/ci/globalTypes.d.luau src/ 2>&1 | Out-String
    Write-Host $typeOut
    $typeErrors = ([regex]::Matches($typeOut, "TypeError")).Count
    if ($typeErrors -le $MaxTypeErrors) {
        Write-Host "Erros de tipo: $typeErrors (baseline permitido: $MaxTypeErrors)" -ForegroundColor Yellow
        $results += [pscustomobject]@{ Gate = "luau-lsp"; Status = "OK ($typeErrors/$MaxTypeErrors)" }
    }
    else {
        $results += [pscustomobject]@{ Gate = "luau-lsp"; Status = "FALHOU ($typeErrors > $MaxTypeErrors)" }
    }
}

if (-not $SkipBuild) {
    Invoke-Gate "rojo build" { rojo build default.project.json -o build.rbxlx }
}

Write-Host ""
Write-Host "=== RESUMO ===" -ForegroundColor Cyan
$results | Format-Table -AutoSize

$failed = $results | Where-Object { $_.Status -notlike "OK*" }
if ($failed) {
    Write-Host "Gates com falha: $($failed.Gate -join ', ')" -ForegroundColor Red
    exit 1
}

Write-Host "Todos os gates passaram." -ForegroundColor Green
exit 0
