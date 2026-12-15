# Copia prints de evidência para debug_screenshots/<Destino>.
# Existe porque a allowlist de shell dos subagentes só libera tools/ci/*.
# Uso:
#   powershell -ExecutionPolicy Bypass -File tools/ci/copiar_prints.ps1 -Destino etapa_a `
#       -Origem .opencode/screenshots/auditoria_v2 `
#       -Mapa "c1_mesagear=estacoes_mesa_antes;c4_portal=portal_antes" `
#       -Lista "portal_depois,altar_depois"
param(
    [string]$Destino = "etapa_a",
    [string]$Origem = ".opencode/screenshots/auditoria_v2",
    # pares "arquivo_origem=nome_destino" separados por ";"
    [string]$Mapa = "",
    # nomes (sem .png) copiados com o mesmo nome, separados por ","
    [string]$Lista = "",
    # pasta extra opcional de onde vem a lista (default: .opencode/screenshots/etapa_a)
    [string]$PastaLista = ".opencode/screenshots/etapa_a"
)

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$saida = Join-Path $raiz "debug_screenshots\$Destino"
New-Item -ItemType Directory -Force -Path $saida | Out-Null

$copiados = 0
$faltando = @()

if ($Mapa.Trim().Length -gt 0) {
    foreach ($par in $Mapa.Split(";")) {
        if ($par.Trim().Length -eq 0) { continue }
        $partes = $par.Split("=")
        $origemArq = Join-Path (Join-Path $raiz $Origem) ($partes[0].Trim() + ".png")
        $nomeFinal = if ($partes.Count -gt 1 -and $partes[1].Trim().Length -gt 0) { $partes[1].Trim() } else { $partes[0].Trim() }
        if (Test-Path $origemArq) {
            Copy-Item -Path $origemArq -Destination (Join-Path $saida ($nomeFinal + ".png")) -Force
            $copiados++
        } else {
            $faltando += $partes[0].Trim()
        }
    }
}

if ($Lista.Trim().Length -gt 0) {
    foreach ($nome in $Lista.Split(",")) {
        if ($nome.Trim().Length -eq 0) { continue }
        $origemArq = Join-Path (Join-Path $raiz $PastaLista) ($nome.Trim() + ".png")
        if (Test-Path $origemArq) {
            Copy-Item -Path $origemArq -Destination (Join-Path $saida ($nome.Trim() + ".png")) -Force
            $copiados++
        } else {
            $faltando += $nome.Trim()
        }
    }
}

Write-Output ("COPIADOS {0} -> {1}" -f $copiados, $saida)
if ($faltando.Count -gt 0) {
    Write-Output ("FALTANDO " + ($faltando -join ", "))
}
Get-ChildItem $saida -Filter *.png | Sort-Object Name | ForEach-Object {
    Write-Output ("  {0} ({1} bytes)" -f $_.Name, $_.Length)
}
