# PROJECT_STATE - Memória Compartilhada Multi-Agente

- **Status da Sessão:** `PRONTO_PARA_HANDOFF`
- **Último Agente:** `01-orquestrador` (delegou `03`, `04`, `06`, `07`, `08`)
- **Data/Hora (BRT):** `2026-12-04`
- **Branch / Último Commit:** `main` (commit desta entrega)
- **Foco Atual:** Entrega 11 fechada — V2 em 5 fases: cristais com HP/escala/encolhimento, extratores com dano
  e trava de raridade, Rebirth progressivo, fusão 3→1, planta baixa V2 (3 silhuetas + anexo VIP + satélites),
  santuário monumental de Rebirth e pop-ups de alerta. Próximo passo é publicar o place e preencher os `GamePassId`.

## 1. Última Sessão & Handoff

Entrega 11 — V2 em 5 fases.
Handoff: `docs/handoffs/2026-12-04-v2-5-fases.md`. Balanço: `docs/balance/cristais-extratores.md`.

1. **Fase 1 (dados/progressão):** `PlayerStats` aplicado no load/`CharacterAdded`/upgrade/rebirth; Baú VIP
   10.800 s + 15 gemas com `LastVipChestClaim`; Runa Magnética removida; Loja em gemas e `"%d R$"`;
   Rebirth `Nivel=10+R*5` / `floor(10000*2.6^R)` / `+0,50x` aditivo / `10+R*5` gemas; fusão 3→1 (1,65 e 2,50).
2. **Fase 2 (cristais/extratores):** HP por zona×raridade×escala, recompensa só na quebra, encolhimento até
   0,25, respawn 12 s, barra com tier, cooldown 0,90→0,55 autoritativo e trava de raridade com pop-up.
3. **Fase 3 (planta/mapa):** silhuetas 24/6/8 lados, anexo VIP octogonal ao sul da Z1, arco cívico de 5
   estações (mín. 39,69 studs), 3 jazidas, 3 marcas de meteoro, 8 satélites e `Limites` anti-void.
4. **Fase 4 (santuário):** 3 degraus, 4 pilares, obelisco flutuante, 2 anéis girando, Beam e `PlacaRebirth`
   dinâmica nos três altares (`Hud.atualizarPlacaRebirth`).
5. **Fase 5 (alertas):** `AlertPopupController` no topo-centro (`y=154`), funil único para `Hud.aviso`,
   `AetherNotify "Aviso"` e `AetherFx "Alerta"`; correção `Texto` > `Motivo`.
6. **Infra de captura:** `tools/capturar_studio.ps1` não mexe mais na janela em 16:9/F11 (maximizar derrubava
   o Full Screen e gerava `AVISO-studio-sem-F11`).

## 2. Estado Atual dos Sistemas

- `src/shared/GameConfig.luau` — `Cristais` (BaseHP 90/300/1400, shards 5/45/380, mult 1/1,8/3/4,5,
  `RequiredTier`), `Gear` (dano 8/18/42/100/240, cooldown 0,90→0,55, níveis 1/3/5/10/15), `VIP`,
  `Rebirth`, `Fusao` — `[OK]`.
- `src/shared/Economy.luau` — `RolarEscala`, `MaxHP`, `RecompensaFragmentos`, `Extrator`, `PodeQuebrar`,
  `RequisitosRebirth`, `RecompensasRebirth`, `FormatarRobux` — `[OK]`.
- `src/shared/config/PlayerStats.luau` + alias `src/shared/types/PlayerStats.luau` — `WalkSpeed` — `[OK]`.
- `src/server/core/RebirthService.luau` — `Requisitos`/`PodeExecutar`/`Executar` — `[OK]`.
- `src/shared/world/Blueprint.luau` — V2 com `Ilhas`, `AnexoVIP`, `ArcCivico`, `Meteoros`, `Satelites`,
  `Limites`, `Resumo()`; `Validar() = true` (69 pontos, menor par 19,70) — `[OK]`.
- `src/shared/ModelFactory.luau` — `pisoPoligonal`, `ilhaSatelite`, `jazida`, `santuarioRebirth`, ferramentas
  por tier — `[OK]`.
- `src/server/WorldBuilder.luau` — pisos/limites poligonais, deck cívico, aproches, véu 13×16,4, satélites,
  marcas de meteoro, jazidas, santuário na Z1 e placas Z2/Z3 — `[OK]`.
- `src/server/GameServer.luau` — cristais com HP, gear autoritativo, Baú VIP, rebirth, fusão, hooks
  `AetherTeste` (`cristais`, `gear`, `evoluir`, `fundir`, `vip`, `seed`) — `[OK]`.
- `src/server/DataManager.luau` — `LastVipChestClaim`, whitelist de runas, `AplicarStats` — `[OK]`.
- `src/client/Hud.luau` — Rebirth/Fusão/Gear/Loja/Baú VIP, `atualizarPlacaRebirth`, `aviso` delegado — `[OK]`.
- `src/client/ui/AlertPopupController.luau` — banner topo-centro — `[OK]`.
- Contratos: `docs/contracts/{RemoteEvents,DataSchema,GameLoop,Assets,MCP}.md` — atualizados para a V2 `[OK]`.
- Gates: `selene 0/0`, `stylua ok`, `luau-lsp 0/0`, `rojo build ok` — `[OK]` (5/5).
- QA: `docs/qa/2026-12-04-{fase11,gate1-confirmacao,fase20,fase3-final}.md` `[OK]`.
- Tour: `.opencode/screenshots/tour/{fase31_planta,fase32_z1,fase41_altar,fase21_cristal,fase22_gear,fase51_alerta}.png`.

## 3. Pendências Técnicas & Configurações Manuais

- `GamePassId` ainda fictícios — colar IDs reais do Creator Dashboard (11 passes).
- Ativar *Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Publicar o place e reconectar o Rojo para sincronizar a Entrega 11.
- Remover o asset `rbxassetid://203785492` do place (6 avisos de `ContentId`; não vem de `src/`).
- Fotos do tour saíram em `janela-16x9` (1687×949, 16:9) com docks; o operador cancelou a exigência de F11
  nesta rodada. O script foi corrigido para não derrubar o F11, mas a próxima rodada deve ser feita com o Studio
  em Full Screen para gerar evidência sem docks.
- `JanelaGear` abre pelo prompt da bancada: validado em Play (`JanelaGear.Visible` false → true com
  `InputHoldBegin` a 7,35 studs). A automação é instável — em 2 de 3 rodadas o `hold` não pegou (ordem
  `seed` → respawn do personagem). Confirmar manualmente antes de publicar.
- `JanelaGear` com 500 px, botões de melhoria de 34 px (vão 2) e rótulos curtos: as 4 melhorias cabem
  (4×34+3×2 = 142 px) e nenhum nível passa do teto. A base encosta em y=676 de um viewport de 694.
- `BarraCristal` subiu para 6,2 studs e 4,8×1,5: o prompt `[E]` não cobre mais `Tier`/`HP` (validado em foto).
- `AetherTeste.seed` não zera `XP` acima do teto antigo nem `PetsEquipados` (QA: chamar `pet
  {Acao="DesequipadosTodos"}` antes de contar).
- `PhysicsService:RegisterCollisionGroup` falha em hot reload; o `pcall` engole e o portal fica bloqueado até
  reconectar.
- `08` não enxerga `.opencode/` via glob (diretório oculto); usar `Read` com caminho absoluto.
- **Arte (P1):** satélites leem como discos escuros com cone (silhueta de "disco voador"); montanhas do
  horizonte ainda pequenas; pet é esfera lisa.

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P0]` Publicar o place e conferir o Output sem erro de módulo.
2. `[P0]` Preencher os 11 `GamePassId` e ativar *Studio Access to API Services*.
3. `[P1]` Refazer o tour visual com o Studio em F11 (o script já não derruba o modo) — as fotos desta entrega
   saíram em `janela-16x9` (16:9) com docks porque o operador cancelou a exigência de F11 na rodada final.
4. `[P1]` Testes unitários de `Economy` (`tests/unit/Economy.spec.luau`) — `03`.
5. `[P1]` Dar corpo aos satélites (rocha + vegetação em vez de disco/cogumelo) — `06`.
6. `[P1]` Revisar encaixe das lajes das pontes e a folga de 3–4 studs entre piso e muralha — `06`.
7. `[P2]` RNG por servidor e pity de ovos em `Economy.RolarPet`.
8. `[P2]` Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart`.
9. `[P2]` `ViewportFrame` 3D também na janela de Fusão.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados em
`mcp.servers` (V2) e **negados por padrão**. Rokit com rojo 7.7.1, selene 0.28.0, stylua 2.6.0, luau-lsp 1.70.1,
lune 0.8.9 e wally 0.3.2. Os binários vivem em `%USERPROFILE%\.rokit\bin` e **não** estão no PATH herdado pelos
subagentes — use `tools/ci/{types,lint,verify}.ps1`.

O Studio foi deixado em **Edit** (Play encerrado, place não salvo) ao fim da Entrega 11.
