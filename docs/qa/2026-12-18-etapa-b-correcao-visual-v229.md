# QA — Etapa B correção visual v229 (2026-12-18)

## Escopo
- Correção textual/cirúrgica dos 4 bugs visuais reportados na captura da v229 (sem visão/anexo no modelo; sem reverter Etapa A/B1-B7).

## Gates locais
- `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` => PASSOU
  - rojo sourcemap: OK
  - selene: 0 errors / 0 warnings / 0 parse errors
  - stylua --check: OK
  - luau-lsp analyze: 0/0
  - rojo build: OK (`build.rbxlx`)
- `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1` => `HANDOFF OK`
- `python -m py_compile tools/analisar_print.py` => exit 0
- `python -m py_compile tools/preparar_lote2.py` => exit 0

## Play MCP (Roblox Studio)
- Studio local encontrado/aberto: `build.rbxlx` (MCP `Roblox_Studio`), Play real start/stop.
- Console: sem `Error/Exception/Traceback/Script/MessageError` filtrados.
- Avisos esperados (Studio local sem publish/DataStore): DataStore/AdminService em memória.
- Captura 16:9 textual (PNG em disco): `debug_screenshots/etapa_b/etapa_b_fix_1280x720.png` (origem `.opencode/screenshots/tour/etapa_b_fix_1280x720.png`).
- `tools/qa/auditar_hud.luau` executado via `execute_luau` (Client), porém `ViewportSize` reportado `1x1` pelo MCP nesta sessão; JSON geométrico resultante não confiável para prova visual/mobile.
- `tools/analisar_print.py` NÃO executado: `VISION_API_KEY/GEMINI_API_KEY/VISION_MODEL` ausentes no ambiente.

## Mudanças (confirmadas por código)
- `src/client/Hud.luau`: BtAdmin abaixo da BarraTopo e fora do Lateral (Lateral desce só quando admin visível); Botoes 354px/linhas equilibradas + legados UIGrid 3x2; badges reais (sem nome do botão), GRÁTIS! só com giro grátis; BarraTopo centralizada na faixa segura; Lateral simplificado (Mult+Próximo Rebirth); GuiaObjetivo em pílula; layout responsivo com guarda de viewport inválida e safe areas.
- Rechecagem dos 5 pontos cegos: HP cristal Billboard ok (`GameServer.luau`), NomeHotbar/atributo tool ok (`GameConfig.luau`/`GameServer.luau`/`init.client.luau`), Roleta safe area+MinSize ok (`RoletaController.luau`), janelas legadas sem fluxo principal, admin server-side ok.

## Pendências (bloqueiam publish por regra)
- Validar visualmente 1280x720 / 844x390 / 667x375 com viewport real (MCP device/emulation ou Play real) e/ou rodar `python tools/analisar_print.py --imagem debug_screenshots/etapa_b/etapa_b_fix_1280x720.png --foco "..."` com env vars de visão.
- Só após evidência visual confiável: `python tools/publicar_roblox.py`.
