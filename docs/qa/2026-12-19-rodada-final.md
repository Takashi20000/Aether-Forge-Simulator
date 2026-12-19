# QA — 2026-12-19 — Rodada final (norm 3D V3 + HUD sem travamento + evidência textual)

## Escopo
Fechamento autônomo/textual das pendências em cima das mudanças não commitadas (base `abf958a`):
- Normalização 3D no boot do `MapaFixo` (guard versionado `NormV=3`), árvores sem tilt, placa preta do Santuário removida, âncora presente, forja sem base, bancadas 1.30x/8x8/orientadas, altar assentado, ovos 1.35x com RichText por raridade, base do meteoro e moeda ~2 studs (já aplicados).
- HUD: fallback de viewport, reuso de cards de passe, toast único no canto superior direito, cache de abas do AdminPanel, 1 conexão de ViewportSize por câmera na Roleta, folga ADM x Lateral, ícones-texto sem truncamento, cristal sem breathing.

## Evidência de execução (Play MCP real, build estático limpo sem Rojo)
- Studio: `build.rbxlx` copiado para `qa_build.rbxlx` (gitignored), Play Solo em `qa_build.rbxlx` sem `rojo serve`.
- Viewport real: `1485x764`; `AetherHud.AbsoluteSize = 1485x706`; `GuiInset.Y = 58`.

### Server (runtime)
| Item | Medido |
|---|---|
| `MapaFixo` atributos | `NormV=3`, `ArvoresNormV3=true` |
| `PlacaSantuarioEter` | ausente (`false`) |
| `AncoraPlacaSantuarioEter` | presente (`true`) |
| Bases de forja (`ForjaBase/Z2/Z3`) | `[]` (removidas) |
| `Forja` viva (prompt) | `true` |
| `BancadaDecor` | 3x scale `1.29` (~1.30), largura `14.2` |
| Proxies `BancadaGear*` | 3x largura `8` |
| Altar `Visual_3d_03_AltarRebirth` base | `3.36` (piso `Plataforma` `3.34`) |
| Ovos (altura / RichText) | Pedra `2.2` / Cristalino `2.6` / Cosmico `2.4`; RichText `true` nos 3 |
| Árvores | `63` total, `0` com UpVector.Y < 0.98 |
| `Baseplate` | removido |

### Client (HUD)
- `[HUD OK]` pela regra do projeto (PlayerList `X > vp.X-220 e Y<160`; Hotbar `|cx-vp.X/2|<340 e y+h>vp.Y-90`, canto inferior direito não conta): **0 violações**, `56` visíveis.
- `TextosTruncados`: **0**.
- Posições: `BarraTopo` x397 y7 w569 h91; `GuiaObjetivo` x531 y115 w422 h22; `BtAdmin` x11 y117 w66 h25; `Lateral` x11 y162 w231 h121 (folga 20px); `Botoes` x1144 y535 w325 h161; `BarraMochilaHUD` x613 y601 w257 h16.
- Prompt 3D `AetherPrompt` (`[E] Abrir Códigos`) projetado em `(568, 268)` — sem sobrepor BarraTopo (`y≤98`), Guia (`y 115..137`) ou mochila (`y≥601`).
- Smoke `Hud.alternar` (abre/fecha, `Escurecimento` liga/desliga): `Pets`, `Loja`, `Runas`, `Presentes`, `CodigosHub`, `Config`, `Fusao`, `Gear`, `Pocoes` (→Loja), `Diario` (DiarioPanel) e `Roleta` — **11/11 OK**, sem erros.
- Console Server e Client: **0 `MessageError` / Script Error**; somente avisos esperados (DataStore em place local, `rbxassetid://203785492`).

### `tools/qa/auditar_hud.luau` (executado no Client)
- `OverlapsInterativos = []`.
- `TextosTruncados = []` (após `TextScaled` nos ícones dos 5 botões).
- `InvasoesZonasMobile`: apenas `Botoes`/legados na zona `PuloInferiorDireito` em desktop (`TouchEnabled=false`; no layout touch a margem é 156–160px) e filhos da `BillboardGui` `AetherPrompt` reportando `(0,0)` (BillboardGui não tem posição 2D de tela).
- `ForaDaTelaOuSafeArea`: `BarraTopo`/pílulas no topo-centro acima de `GuiInset.Y=58` (posicionamento aprovado v229, topo-centro livre de botões nativos) e filhos da `BillboardGui`.

### Visão (`python tools/analisar_print.py`)
- Env carregado da User env (`GEMINI_API_KEY` presente, `VISION_MODEL=gemini-3.5-flash-lite`; chave não impressa/gravada).
- Executado em 5 capturas 16:9 (`play_normv3.png`, `play_normv3_final.png`, `play_final_guia.png`, `play_final_v241.png`, `play_final_v242.png`).
- Resultado: respostas contraditórias entre execuções — o mesmo layout foi acusado de "ADM sobrepõe menu nativo/GUIA sobrepõe prompt" e, em outra execução, descrito como "não há sobreposição real, apenas proximidade". As posições medidas (`AbsolutePosition`/`WorldToViewportPoint`) não confirmam as sobreposições relatadas.
- Achado reproduzível entre execuções: proximidade `ADM` x `Lateral`. Corrigido: folga lógica 8→24px (medida 20px em tela).
- Conclusão: a evidência autoritativa é a medição geométrica + `auditar_hud.luau`; o modelo de visão não foi usado para aprovar/reprovar sozinho.

## Capturas 16:9
- `debug_screenshots/etapa_b/play_final_v242.png` (final, 1687x949, var 254)
- `debug_screenshots/etapa_b/play_final_v241.png`
- `debug_screenshots/etapa_b/play_normv3_final.png`
- `debug_screenshots/etapa_b/play_normv3.png`

## Gates
- `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` → sourcemap OK, selene OK, stylua OK, luau-lsp **0/0**, rojo build OK.
- `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1` → HANDOFF OK.

## Resultado
`[TESTE OK]` — 3D/HUD comprovados por medição no Play MCP real sem erros de script. Entrega: commit `d617435`, Publish versão **257** (HTTP 200), push.
