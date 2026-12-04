# PROJECT_STATE - Memória Compartilhada Multi-Agente

- **Status da Sessão:** `PRONTO_PARA_HANDOFF`
- **Último Agente:** `01-orquestrador` (delegou `04`, `06`, `07`, `08`)
- **Data/Hora (BRT):** `2026-12-03`
- **Branch / Último Commit:** `main` (commit desta entrega)
- **Foco Atual:** Entrega 9 fechada — bugs de economia/coleta corrigidos, mapa determinístico, Sala VIP/Cristal do Rei
  reconstruídos, void blindado e HUD legível. Próximo passo é publicar o place e preencher os `GamePassId`.

## 1. Última Sessão & Handoff

Entrega 9 — cirurgia de bugs críticos + reconstrução arquitetônica determinística + tipografia do HUD.
Handoff: `docs/handoffs/2026-12-03-cirurgia-bugs-mapa-hud.md`.

1. **Fase 1 (hotfix):** `comprarUpgrade` desconta só o custo do saldo bruto (antes o saldo era reescrito a partir do
   `SanitizeNumber` com teto de 1e6); `esconderCristal`/`mostrarCristal` desligam cluster inteiro
   (`Depleted`, transparência, colisão, luz, partículas, billboard, prompt, click) e restauram com fade.
   QA no Play: `10.000→9.800`, `5.000.000→4.999.800`, `50→50`; cristal `8→0` visíveis e volta em 14 s.
2. **Fase 2 (planta):** novo `src/shared/world/Blueprint.luau` — 47 pontos, `DistanciaMinima = 18`,
   `Conflitos()`/`Validar()`, zero `math.random`. `master_map_blueprint.png` desenhada dentro do Studio a partir
   do módulo: `[PLANTA OK]`.
3. **Fase 3 (3D):** `WorldBuilder` consome o `Blueprint`; praça de pedra com spawn invisível no centro; pavilhão
   exclusivo de game passes; 3 casas só nos cantos; obeliscos só na Z3; ilhas externas e ilhotas flutuantes
   removidas; telhados assentados em `y=8,05`; Sala VIP com cúpula escalonada e `cristalRei()`; `MuralhaInvisivel`
   de 26 studs nas pontes; placas ancoradas por bounding box.
4. **Fase 4 (HUD):** `ajustarTexto` com `UITextSizeConstraint` — pílulas 16–26, botões 18–28, nível 18–30,
   XP 16–24, prompt `[E]` 16–22; tema escuro + filete dourado preservado.
5. **Fase 5 (fechamento):** 6 capturas lidas (`master_map_blueprint`, `fase5_z1`, `fase5_forja`, `fase5_vip`,
   `fase5_ponte`, `fase5_z3`), veredito do `08` em `docs/qa/2026-12-03-entrega9-final.md`.

## 2. Estado Atual dos Sistemas

- `src/shared/world/Blueprint.luau` — fonte única do layout (praça, forja, bancada, fusão, altar, ovos, passes,
  VIP, casas, cristais, obeliscos, pontes) — `[OK]`.
- `src/shared/ModelFactory.luau` — casa com telhado trigonométrico, ponte com muralha invisível, `cristalRei()` —
  `[OK]`.
- `src/server/WorldBuilder.luau` — consome o Blueprint; `areaProtegida` de 16–26 studs; cúpula e pináculo da VIP —
  `[OK]`.
- `src/server/GameServer.luau` — `comprarUpgrade`, `esconderCristal`/`mostrarCristal`, Extrator, meteoro, frenesi —
  `[OK]`.
- `src/client/Hud.luau` — `ajustarTexto` aplicado a pílulas, botões, topo e `Fechar` — `[OK]`.
- `src/client/ui/CustomPromptController.luau` — pill 210×58, texto 16–22 — `[OK]`.
- Contratos: `docs/contracts/{RemoteEvents,DataSchema,Assets,GameLoop,MCP}.md` — `[OK]`.
- Gates: `selene 0/0`, `stylua ok`, `luau-lsp 0/0`, `rojo build ok` — `[OK]`.
- QA: `docs/qa/2026-12-03-fase1-hotfix.md`, `docs/qa/2026-12-03-entrega9-final.md` — `[OK]`.
- Tour visual: 6 PNGs em `.opencode/screenshots/tour/` — `[OK]`.

## 3. Pendências Técnicas & Configurações Manuais

- `GamePassId = 0` nos 11 passes — colar IDs reais do Creator Dashboard.
- Ativar *Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Publicar o place e reconectar o Rojo para sincronizar a Entrega 9.
- Remover o asset `rbxassetid://203785492` do place (6 avisos de `ContentId` no Output; não vem de `src/`).
- MCP do Studio/Blender negados por padrão; só 05/06/07/08 têm allowlist (ver `docs/contracts/MCP.md`).
- Rojo não deve sincronizar `src/` durante um Play de teste (reinicia o servidor e duplica o DataManager).
- `shell` dos subagentes recusa comandos encadeados (`;`, `&&`). `shot.ps1` só funciona como
  `powershell -ExecutionPolicy Bypass -File tools/ci/../../docs/handoffs/shot.ps1 -Nome <nome>`.
- `verify.ps1` injeta `%USERPROFILE%\.rokit\bin` no PATH; chamar selene/stylua/luau-lsp direto falha nos subagentes.
- `08` não enxerga arquivos novos do repo via glob (`src/shared/world/`) — confirmar com `Read` no caminho exato.

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P0]` Publicar o place e conferir o Output sem erros de módulo.
2. `[P0]` Preencher os 11 `GamePassId` e ativar *Studio Access to API Services*.
3. `[P1]` Mover `Portais[1]`/`Portais[2]` da metade do vão para a boca da ponte (hoje o arco fica em `(0,7,90)`
   e domina qualquer foto da ponte) — `06`.
4. `[P1]` Testes unitários de `Economy` (`tests/unit/Economy.spec.luau`) — `03`.
5. `[P2]` `cristalRei` satura em branco com Neon + luz; avaliar `Material.Glass` com `Reflectance` baixo ou cor
   mais âmbar — `06`.
6. `[P2]` Lanternas (raio 52) são o único prop de vegetação fora do `areaProtegida`; adicionar à exclusão — `06`.
7. `[P2]` RNG por servidor e pity de ovos em `Economy.RolarPet`.
8. `[P2]` `ViewportFrame` 3D na janela de pets e ícones compostos nos botões.
9. `[P2]` Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart`.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados em
`mcp.servers` (V2) e **negados por padrão**. Rokit com rojo 7.7.1, selene 0.28.0, stylua 2.6.0, luau-lsp 1.70.1,
lune 0.8.9 e wally 0.3.2. Os binários do Rokit vivem em `%USERPROFILE%\.rokit\bin` e **não** estão no PATH
herdado pelos subagentes — use os helpers em `tools/ci/`.

O Studio foi deixado em **Edit** (Play encerrado, place não salvo) ao fim da Entrega 9.
