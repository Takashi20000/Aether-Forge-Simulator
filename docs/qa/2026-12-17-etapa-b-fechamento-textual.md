# QA — Etapa B fechamento textual (2026-12-17)

## Resumo
- Tipo: correções cirúrgicas de UI/mobile + ponte de visão textual + validação Play MCP parcial (sem API de visão).
- Contexto: sessão autônoma textual; sem anexos/visão no modelo principal.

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
- Studio: `797195ab-b753-4f03-a6d0-2298503484d1` (Aether Forge Simulator, Edit, placeId 109182943303424).
- Ação: close/open local `build.rbxlx` (`studio_id 23a87619-...`), start play, wait, get console, stop play.
- Resultado console: sem `Error/Exception/Traceback/Script/MessageError` filtrados.
- Avisos esperados (Studio local sem publish/DataStore API): `[DataManager] GetDataStore falhou ... em memória` e `[AdminService] GetDataStore falhou ... Whitelist em memória`.
- Aviso visual asset não-bloqueante observado: `ContentId rbxassetid://203785492 failed due to: Asset type does not match requested type` (pré-existente; não causado por este patch).

## Evidência visual textual (sem imagem inline)
- Capturas 16:9 por `tools/capturar_studio.ps1` (somente caminho PNG):
  - `debug_screenshots/etapa_b/etapa_b_1280x720.png` (origem `.opencode/screenshots/tour/etapa_b_1280x720.png`, 1687x949)
  - `debug_screenshots/etapa_b/etapa_b_mobile_like.png` (origem `.opencode/screenshots/tour/etapa_b_mobile_like.png`, 1687x949)
- Auditoria HUD no Play via `execute_luau` (Client): sem overlaps interativos visíveis; invasões detectadas concentradas em prompt/chat nativos/AetherPrompt e posicionamento do menu em viewport de desktop (não foi possível simular 844x390/667x375 por emulação de device no MCP nesta sessão). Ajustes aplicados após primeira auditoria (menu responsivo/compacto, prompt reposicionado). 
- `tools/analisar_print.py` NÃO executado: variáveis de ambiente de visão ausentes (`VISION_API_KEY/GEMINI_API_KEY/VISION_MODEL`).

## O que foi validado por código/busca
- `criarBarraCristal` sem `AlwaysOnTop` e com offset/maxDistance ajustados.
- Tool hotbar tier 5 usa `NomeHotbar`; cliente reconhece `AetherTool` por atributo.
- Roleta com `CoreUISafeInsets` + `IgnoreGuiInset=false` + `UIScale` responsivo.
- Fluxo Poções abre Loja aba Poções; aba Poções renderiza por `BoostConfig.Ordem/Itens` com estoque/cronômetro/USAR/COMPRAR.
- Gamepasses grade 3 colunas + Ver todos (11 passes em `MonetizationConfig`).
- Runas têm `JanelaRunas` e compra por remote `Runa`.
- Admin server-side protegido por `AdminService.PodeAdmin` / `Executar`.

## Pendências (não bloqueiam commit local, bloqueiam publish automático por regra)
- Rodar `analisar_print.py` nos PNGs quando `VISION_MODEL` + chave estiverem definidos.
- Validar mobile real 1280x720 / 844x390 / 667x375 com device emulation (ou capturas por viewport mobile real) e confirmar zonas livres (topo esquerdo, thumbstick 170x170, jump 150x150).
- Executar publish somente após evidência visual mobile completa: `python tools/publicar_roblox.py`.
