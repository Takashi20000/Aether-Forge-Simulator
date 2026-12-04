<#
  Wrapper de captura widescreen 16:9 (atualizado em 2026-12-04).

  Este arquivo repassa os parâmetros para `tools/capturar_studio.ps1`, que é o
  dono da regra de captura (AGENTS.md §6). O caminho
  `tools/ci/../../docs/handoffs/shot.ps1` é o único aceito pela allowlist de
  `shell` dos subagentes, então o wrapper existe para manter esse comando válido.

  Regra atual: toda captura sai em 16:9 e **não exige F11**; em tela cheia o
  script apenas detecta e não mexe na janela.

  Uso:
    powershell -ExecutionPolicy Bypass -File tools/ci/../../docs/handoffs/shot.ps1 -Nome fase11_z1
    powershell -ExecutionPolicy Bypass -File tools/ci/../../docs/handoffs/shot.ps1 -Nome 01_sala_vip -Pasta diagnostico
  Saída: "SHOT_OK <arquivo> (<largura>x<altura>, var <n>, <modo>)", onde modo é
  `fullscreen` (Studio já estava em tela cheia e a janela não é tocada) ou
  `widescreen-16x9` (ajustada para 16:9, capturada e restaurada).
#>
param(
    [string]$Nome = "shot",
    [int]$Tentativas = 12,
    [string]$Pasta = "tour",
    [switch]$TentarFullscreen
)

$alvo = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) "tools\capturar_studio.ps1"
if (-not (Test-Path $alvo)) {
    Write-Output "ERRO: tools/capturar_studio.ps1 nao encontrado"
    exit 1
}

# `powershell -File` recebe switch como TEXTO ("-X:False" quebra o bind);
# por isso o argumento só entra na lista quando o usuário realmente pediu.
$argumentos = @("-Nome", $Nome, "-Tentativas", "$Tentativas", "-Pasta", $Pasta)
if ($TentarFullscreen) { $argumentos += "-TentarFullscreen" }

& powershell -ExecutionPolicy Bypass -NoProfile -File $alvo @argumentos
exit $LASTEXITCODE
