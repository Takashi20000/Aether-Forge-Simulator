# Auditoria rapida de handoff para o proximo agente.
$ErrorActionPreference = 'Stop'
Write-Output '=== HANDOFF CHECK ==='
Write-Output "DATA: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Output "AGENTE: OpenCode"
Write-Output '--- git status ---'
git status --short
Write-Output '--- git log ---'
git log -n 3 --oneline
Write-Output '--- arquivos de memoria ---'
foreach ($f in @('AGENTS.md','PROJECT_STATE.md','DEVLOG.md','README.md')) {
    if (Test-Path $f) { Write-Output "OK  $f" } else { Write-Output "FALTA $f" }
}
Write-Output '--- Luau strict ---'
$ruim = @()
Get-ChildItem 'src' -Filter '*.luau' -Recurse | ForEach-Object {
    $linha = (Get-Content $_.FullName -TotalCount 1)
    if ($linha -ne '--!strict') { $ruim += $_.FullName }
}
if ($ruim.Count -eq 0) { Write-Output 'HANDOFF OK' } else { Write-Output "HANDOFF ERRO: $($ruim -join ', ')" }
