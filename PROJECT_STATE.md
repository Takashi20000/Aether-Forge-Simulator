# PROJECT_STATE - Memória Compartilhada Multi-Agente

- **Status da Sessão:** `PRONTO_PARA_HANDOFF`
- **Último Agente:** `01-orquestrador` (delegou `03`, `04`, `06`, `07`, `08`)
- **Data/Hora (BRT):** `2026-12-04`
- **Branch / Último Commit:** `main` (commit desta entrega)
- **Foco Atual:** Entrega 10 fechada — portais físicos bidirecionais sem teleporte, ilhas +60% com estações
  completas nas 3 zonas, pets ancorados com cópias iguais, Extrator 3D por tier, Sala VIP octogonal e HUD
  separado das estações. Próximo passo é publicar o place e preencher os `GamePassId`.

## 1. Última Sessão & Handoff

Entrega 10 — reconstrução em 5 fases.
Handoff: `docs/handoffs/2026-12-04-reconstrucao-5-fases.md`.

1. **Fase 1 (gameplay):** pets `Anchored` + raycast de solo; `petCorpos` virou lista e `Equipar` aceita cópias
   iguais até o total possuído; cooldown `0,50→0,38 s` por tier com teto de 15% de combo e `-15%` do Extrator;
   Etéreo exige Zona 2 **e** Nv.5; Tool 3D com 5 tiers (`ferramenta`) + `Beam`/partículas; meteoro sorteia as
   3 zonas com recompensa ×1/1,5/2.
2. **Fase 2 (planta):** ilhas de 190 studs (raio 95) em `0/224/448`, `Blueprint` com 64 pontos e estações em
   todas as zonas. `master_map_blueprint.png` desenhada do módulo: `Validar = true`, menor par 19,28.
3. **Fase 3 (mundo):** portais com véu `ForceField` + `CollisionGroup` por jogador (sem `CFrame` warp),
   estação no chão (`y = 1`), 7 casas temáticas, santuário VIP octogonal em `(50,50)`, Cristal do Rei
   roxo/dourado, horizonte com montanhas, colunas de luz e poeira etérea.
4. **Fase 4 (HUD):** `FRENESI`, `BtGear` e `BtRobux` removidos; `JanelaFusao`/`JanelaRebirth` separadas;
   Loja com 11 Game Passes descritos; menu de Pets em 3 faixas; Presentes com prêmio e cronômetro.
5. **Fase 5 (QA):** `verify.ps1` 5/5, bateria T1–T5 aprovada (`docs/qa/2026-12-04-gate3-final.md`).

## 2. Estado Atual dos Sistemas

- `src/shared/GameConfig.luau` — zonas `0/224/448`, `RaioIlha = 190`, portais `112/336`, cooldowns por tier,
  `Extrator.{Raio=13, ZonaBonus=2, PoderPorTier=0.15}`, `Meteoro.{RaioZona, MultiplicadorZona}` — `[OK]`.
- `src/shared/world/Blueprint.luau` — 64 pontos, `Validar()/Conflitos()` — `[OK]`.
- `src/shared/ModelFactory.luau` — casas por bioma, santuário VIP, barreira, horizonte, 5 tiers + Extrator — `[OK]`.
- `src/server/WorldBuilder.luau` — 3× estações, casas temáticas, portais, VIP, cenário — `[OK]`.
- `src/server/GameServer.luau` — pets, cooldown, Etéreo, meteoro, portais por grupo, ganchos de teste — `[OK]`.
- `src/server/DataManager.luau` — `PetsEquipados` com cópias — `[OK]`.
- `src/client/Hud.luau` + `init.client.luau` — Loja/Pets/Presentes/Fusão/Rebirth — `[OK]`.
- Contratos: `docs/contracts/{RemoteEvents,DataSchema,GameLoop,Assets,MCP}.md` — `[OK]`.
- Gates: `selene 0/0`, `stylua ok`, `luau-lsp 0/0`, `rojo build ok` — `[OK]`.
- QA: `docs/qa/2026-12-04-gate3-final.md` (T1–T5) e `docs/qa/2026-12-04-entrega10-visual.md` (mundo + HUD) — `[OK]`.
- Tour: `master_map_blueprint` + `fase10_{z1b,z2,z3,portal3,vip2,pets5,presentes3,loja5,hud4}` em
  `.opencode/screenshots/tour/` — `[OK]`.

## 3. Pendências Técnicas & Configurações Manuais

- `GamePassId` ainda fictícios — colar IDs reais do Creator Dashboard (11 passes).
- Ativar *Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Publicar o place e reconectar o Rojo para sincronizar a Entrega 10.
- Remover o asset `rbxassetid://203785492` do place (6 avisos de `ContentId`; não vem de `src/`).
- `shot.ps1` só roda como `tools/ci/../../docs/handoffs/shot.ps1` (allowlist de shell); `screen_capture` do MCP
  não grava PNG no repositório.
- `AetherTeste.seed` **não** limpa `PetsEquipados`: QA deve chamar `pet {Acao="DesequiparTodos"}` antes de contar.
- `PhysicsService:RegisterCollisionGroup` falha em hot reload; o `pcall` engole e o portal fica bloqueado até
  reconectar.
- `08` não enxerga `.opencode/` via glob (diretório oculto); usar `Read` com caminho absoluto.
- **Arte (P1):** a ilha de 190 studs ficou vazia para o tamanho das estações/casas; as montanhas do horizonte
  leem como fragmentos flutuando acima do mar de nuvens; o corpo do pet é uma esfera lisa (sem patas/cauda).
- **HUD:** as janelas de 0,68 de largura cobrem parte do painel de moedas (é o comportamento correto de
  "janela acima do HUD", mas o painel fica escondido enquanto ela está aberta).

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P0]` Publicar o place e conferir o Output sem erro de módulo.
2. `[P0]` Preencher os 11 `GamePassId` e ativar *Studio Access to API Services*.
3. `[P1]` Aumentar a escala das montanhas distantes (leem pequenas a 900 studs) e revisar o bloom do santuário.
4. `[P1]` Facetar o núcleo do Cristal do Rei (hoje é prisma hexagonal liso) — `ModelFactory`.
5. `[P1]` Testes unitários de `Economy` (`tests/unit/Economy.spec.luau`) — `03`.
6. `[P2]` RNG por servidor e pity de ovos em `Economy.RolarPet`.
7. `[P2]` Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart`.
8. `[P2]` `ViewportFrame` 3D também na janela de Fusão.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados em
`mcp.servers` (V2) e **negados por padrão**. Rokit com rojo 7.7.1, selene 0.28.0, stylua 2.6.0, luau-lsp 1.70.1,
lune 0.8.9 e wally 0.3.2. Os binários vivem em `%USERPROFILE%\.rokit\bin` e **não** estão no PATH herdado pelos
subagentes — use `tools/ci/{types,lint,verify}.ps1`.

O Studio foi deixado em **Edit** (Play encerrado, place não salvo) ao fim da Entrega 10.
