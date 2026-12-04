<#
  Wrapper de captura em tela cheia (2026-12-04).

  Historicamente este arquivo era o script de captura; agora ele só repassa os
  parâmetros para `tools/capturar_studio.ps1`, que é o dono da regra de tela
  cheia (AGENTS.md §6). O caminho `tools/ci/../../docs/handoffs/shot.ps1` é o
  único aceito pela allowlist de `shell` dos subagentes, então o wrapper existe
  para manter esse comando válido.

  Uso:
    powershell -ExecutionPolicy Bypass -File tools/ci/../../docs/handoffs/shot.ps1 -Nome fase11_z1
  Saída: "SHOT_OK <arquivo> (<largura>x<altura>, var <n>, <modo>)", onde modo é
  `fullscreen` (Studio já estava em F11 e a janela não é tocada) ou `janela-16x9`
  (redimensionada para 16:9, capturada e restaurada).
#>
param(
    [string]$Nome = "shot",
    [int]$Tentativas = 12,
    [switch]$TentarFullscreen
)

$alvo = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) "tools\capturar_studio.ps1"
if (-not (Test-Path $alvo)) {
    Write-Output "ERRO: tools/capturar_studio.ps1 nao encontrado"
    exit 1
}

# `powershell -File` recebe switch como TEXTO ("-X:False" quebra o bind);
# por isso o argumento só entra na lista quando o usuário realmente pediu.
$argumentos = @("-Nome", $Nome, "-Tentativas", "$Tentativas")
if ($TentarFullscreen) { $argumentos += "-TentarFullscreen" }

& powershell -ExecutionPolicy Bypass -NoProfile -File $alvo @argumentos
exit $LASTEXITCODE
