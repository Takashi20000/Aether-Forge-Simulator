# Reinicia o rojo serve e confirma a porta 34872.
# Uso: powershell -ExecutionPolicy Bypass -File tools/ci/rojo_resync.ps1
$ErrorActionPreference = "Continue"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

$bin = Join-Path $env:USERPROFILE ".rokit\bin"
$env:PATH = "$bin;$env:PATH"

Get-Process rojo -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 600

$exe = Join-Path $bin "rojo.exe"
if (-not (Test-Path $exe)) {
    Write-Output "ROJO_ERRO: rojo.exe nao encontrado em $bin"
    exit 1
}

Start-Process -FilePath $exe -ArgumentList "serve" -WorkingDirectory $root -WindowStyle Hidden
Start-Sleep -Seconds 2

$cliente = New-Object System.Net.Sockets.TcpClient
try {
    $cliente.Connect("127.0.0.1", 34872)
    Write-Output "ROJO_SERVE=ONLINE"
}
catch {
    Write-Output "ROJO_SERVE=OFFLINE"
    exit 1
}
finally {
    $cliente.Close()
}

Write-Output "ROJO_OK: aguarde o plugin do Studio reconectar (Connect) e rode o Gate 1."
