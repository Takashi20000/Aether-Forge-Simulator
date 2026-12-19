# QA — 2026-12-19 — Rodada cirúrgica (meteoro, Diário, Gamepasses, Santuário, Altar, HUD)

## Escopo
Fechamento autônomo/textual sobre a base `4d6f405`: polimento final de Gamepasses, Diário, Rebirth, Santuário de Éter, HUD desktop/mobile, remoção da placa 3D do baú de Códigos (conflito com GUIA), auditoria HUD e evidência visual textual.

## Gates
- `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` → `rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`.
- `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1` → `HANDOFF OK`.
- `build.rbxlx` regerado; Studio reaberto em `build.rbxlx` (Play real).

## Runtime verificado (Studio Play MCP, viewport 1485×764)
### Server
| Item | Medido |
|---|---|
| Meteoro | `Workspace.MeteoroColossal`: 20 peças, 0 colisão; 13 `PedraImpacto*`, `CrateraMeteoro`, `MarcaQueimado`, 4 `BrasaImpacto*`, 3 luzes; pouso no chão (`groundY≈1,0`), sem anel no céu |
| `MapaFixo` | `NormV=4`, `AltarNormV=3`, `OvosNormV=3`, `HorizonteNormV=3`, `ArvoresNormV3=true`; 0 `AnelEter*` |
| Altar | base `3.3400173` vs pedestal `3.3400191` (assentado, colisão ativa) |
| Ovos | billboard 430×132 RichText 2 linhas; prompt em `PromptAnchorOvo`; 3 ovos |
| `EterStatus` | `Ativo=true`, `Restante` decrementando, `Vida/MaxVida=1800`, `Zona=2`; `IrSantuarioEter` teleporta para `(10; 4,88; 310)` |
| Pets | Tita/Dragão/Fênix com MeshParts reais, sem Neon/esferas rosas |
| Console | 0 `MessageError`/Script Error; só avisos esperados DataStore (place local) e `rbxassetid://203785492` |

### Client / UI
- **Gamepasses:** 6 cards em grade 3×2 (3 colunas), status/preço (`2 R$`…`45 R$`)/`COMPRAR`, `Ver todos`; fundo escuro translúcido (sem cinza padrão); selos curtos `MELHOR VALOR` sem sobrepor nome; ícones com respiro.
- **Diário:** modal abre e alterna para Missões via clique real; `CAPÍTULO 1 - Despertar no Núcleo Abissal`; 5 principais + 4 diárias com progresso, recompensa explícita (`·`) e `RESGATAR`/`EM PROGRESSO`.
- **Rebirth:** modal 2 colunas; `Nível: 12 / 15`, `Ouro: 50K / 26K`, barras, `Atual x1,50 → Após x2,00`, `+15 Gemas · +0,50x permanente`, resumo, falta/aviso e botão; botão 20px acima do painel de rodapé, 27px acima da borda do modal.
- **Santuário de Éter:** notificação real abre modal compacto 588×374 em y166..540 (67px abaixo da BarraTopo): `ATIVO AGORA em Vale Cristalino`, `HP 1800 / 1800`, `Colapso em 01:mm`, recompensa `+300 fragmentos`, buff `x1,5 dano`, rodapé e botões `IR ATÉ O CRISTAL`/`FECHAR`.
- **HUD desktop:** `BarraTopo` centralizada; `GUIA` em pílula escura de alto contraste; 5 botões principais sem ícone duplicado; selo `GRÁTIS!` sem cortar `Roleta da Sorte` (runtime: badge x1409.., rótulo até 1408); ícone XP sem sobrepor `x24 ouro | x4 XP` (ícone termina 55,1; texto inicia 57,0). Placa 3D do baú de Códigos removida a pedido (conflitava visualmente com GUIA/chips); prompt do baú permanece visível.

### `tools/qa/auditar_hud.luau` (Client, 56 GuiObjects visíveis)
- `OverlapsInterativos = []`
- `TextosTruncados = []`
- `ForaDaTelaOuSafeArea`: `BarraTopo`/pílulas no topo-centro acima de `GuiInset.Y=58` (posição aprovada) e filhos 2D da `BillboardGui` `AetherPrompt` (billboard de mundo sem posição 2D).
- `InvasoesZonasMobile`: `Botoes`/lineares legados em `PuloInferiorDireito` no desktop (`TouchEnabled=false`); no layout touch `aplicarLayoutResponsivo` usa `margemBaixo=156` e escala 0,62–0,72, colocando `Botoes` acima da zona de pulo (150×150). `AetherPrompt` é BillboardGui, não ocupa a tela.
- Observação: o script é 2D e não desconta `IgnoreGuiInset`/BillboardGui; os apontamentos acima são falsos positivos geométricos, sem sobreposição real nas capturas 16:9.

### Visão textual (`python tools/analisar_print.py --modelo gemini-helium --saida json`)
| Captura | Resultado |
|---|---|
| `gamepasses_v2.png`/`gamepasses_final.png` | inicialmente cinza/recorte; após correções `nota_geral: ok`, 0 problemas |
| `diario_v2.png`/`diario_final.png` | inicialmente tela preta (ZIndex); após correções só rolagem cortando na borda (lista rolável) |
| `rebirth_final3.png` | sem sobreposição; aponta apenas contraste/aproximação do rodapé (geometria medida: folga 20px) |
| `santuario_final2.png` | `nota_geral: ok`; único ponto baixo: contraste do rodapé |
| `desktop_hud_final.png`/`desktop_hud_final4.png` | sem esferas rosas/anel; achados reais corrigidos (`GRÁTIS!`, ícone XP, placa do baú); restantes são proximidades visuais sem sobreposição medida |

## Capturas 16:9
- `.opencode/screenshots/etapa_b/` e cópia em `debug_screenshots/etapa_b/`:
  - `desktop_hud_final.png`, `desktop_hud_final4.png`
  - `gamepasses_v2.png`, `gamepasses_final.png`
  - `diario_v2.png`, `diario_final.png`
  - `rebirth_final3.png`
  - `santuario_final2.png`, `santuario_eter.png`

## Resultado
`[TESTE OK]` — correções aplicadas, gates 5/5, Play MCP sem erros de script, auditoria HUD sem overlaps/truncamentos reais; `[HUD OK]` com ressalvas documentadas de falso positivo do auditor 2D. **Publish NÃO executado** (instrução explícita). Pendências: publicar manualmente via `tools/publicar_roblox.py` quando autorizado; opcional validar em dispositivo móvel real/emulação de toque.
