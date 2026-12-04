# PROJECT_STATE - Memória Compartilhada Multi-Agente

- **Status da Sessão:** `AGUARDANDO_PUBLISH`
- **Último Agente:** `01-orquestrador` (delegou `03`, `04`, `06`, `07`, `08`)
- **Data/Hora (BRT):** `2026-12-04`
- **Branch / Último Commit:** `main` (commit da Entrega 12)
- **Foco Atual:** Entrega 12 fechada em código e QA — pets por UUID, poções/boosts, ovos com cooldown e
  `TriploOvoAuto`, extrator na mão, HUD/menus, ilhas +40% e Sala VIP. Falta apenas o **Publish manual**:
  o MCP desta sessão não expõe ferramenta de publish.

## 1. Última Sessão & Handoff

Entrega 12 — pacote de 5 fases.
Handoff: `docs/handoffs/2026-12-04-entrega12-pets-pocoes-ovos-vip.md`. Balanço: `docs/balance/boosts.md`.

1. **Fase 1 (dados/economia):** `PetsEquipados` só por UUID; multiplicadores `1 + Σ(Mult−1)` (cap 2,50);
   poções persistidas em `BoostInventory`/`ActiveBoosts` com `ExpiresAt` e remotes `BuyBoostPotion` /
   `ActivateBoostPotion`; ovos com cooldown 2,4 s (1x) e 3,0 s (3x) via `LastEggHatchTime`;
   `ComprarOvo {Ovo, Count}` aceita 1/3; golpe exige `Tool` com `AetherTool` e `Tier == GearTier`;
   11 `GamePassId` reais no repo. `Schema = "v2_S1"` na chave `AetherForge_v2`.
2. **Fase 2 (gameplay):** `EggHatchController` (revelação 1x/3x), `AutoHatchController` (`TriploOvoAuto`),
   "Vender Agora" funcional, alerta visual + destaque do slot 1 e `AvisoExtrator`.
3. **Fase 3 (mapa/VIP):** ilhas com raio 95→133 (+40%), centros Z=0/300/600 e portais 150/450; 3 jazidas por
   ilha (35 cristais: 34 `Cristal_Z*` + `CristalReal`, 9 jazidas); Sala VIP sem frestas com porta só VIP,
   baú proxy invisível + `BauDecor` no piso (base 2,80), barreira 0,20 e `NucleoRei` 0,25/0,20.
4. **Fase 4 (HUD):** modais centralizados (Gear 0,68×0,72 · Rebirth 0,64×0,68 · Loja 0,76×0,80), auto-close
   a 16 studs, Pets no HUD do ovo + 1x/3x/Auto, Presentes em `UIGridLayout` 2×3 (440×300), Códigos ricos
   (380×196), passes em verde esmeralda `(36,130,86)`, Loja/Inventário de Poções com selos de timer.
   Loja compactada para célula 56 + padding 4: 6ª linha inteira (360 px em 367 px de scroll).
5. **Fase 5 (QA):** Bancada 3/3 + `CharacterAdded` (T1 Tool `Tier=1`; T2 prompt abre; T3 auto-close;
   T4 respawn sem duplicata); `[HUD OK]` (40 GuiObjects, 0 infratores PlayerList/Hotbar);
   `verify.ps1` 5/5; laudos em `docs/qa/2026-12-04-*.md`; 4 fotos do mapa e 5 do HUD em
   `.opencode/screenshots/tour/`.

## 2. Estado Atual dos Sistemas

- `src/shared/GameConfig.luau` — `Cristais`, `Gear` (dano 8/18/42/100/240, cooldown 0,90→0,55), `Ovos`
  (2,4 s / 3,0 s no 3x), `VIP`, `Rebirth`, `Fusao` — `[OK]`.
- `src/shared/Economy.luau` — `RolarEscala`, `MaxHP`, `RecompensaFragmentos`, multiplicadores aditivos,
  `Extrator` (piso 0,55), `PodeQuebrar`, `RequisitosRebirth`, `FormatarRobux` — `[OK]`.
- `src/shared/config/BoostConfig.luau` — 6 frascos (7/20, 5/14, 4/10 gemas), `Ordem`, `TetoSegundos`
  7.200, `CapBonus` 2,50 — `[OK]`.
- `src/server/core/BoostService.luau` — compra, ativação, normalização e substituição por tier — `[OK]`.
- `src/shared/config/PlayerStats.luau` + alias `src/shared/types/PlayerStats.luau` — `WalkSpeed` com poções — `[OK]`.
- `src/server/DataManager.luau` — `v2_S1`, `BoostInventory`, `ActiveBoosts`, `LastEggHatchTime`,
  `LastVipChestClaim`, whitelist de runas, `AplicarStats` — `[OK]`.
- `src/server/core/RebirthService.luau` — `Requisitos`/`PodeExecutar`/`Executar` — `[OK]`.
- `src/shared/world/Blueprint.luau` — ilhas raio 133, centros Z=0/300/600, portais 150/450, `Validar() = true` — `[OK]`.
- `src/shared/ModelFactory.luau` — `assentar` por AABB mundial, `NucleoRei` 0,25/0,20, santuário, jazidas,
  ferramentas por tier — `[OK]`.
- `src/server/WorldBuilder.luau` — 3 ilhas, pontes 124/176/424/476, 3 jazidas/ilha, Sala VIP (barreira 0,20,
  baú proxy + decor na base 2,80, Cristal Real base 4,06), estações e altares — `[OK]`.
- `src/server/GameServer.luau` — `darFerramenta` no `CharacterAdded`, cristais com HP, gear autoritativo,
  ovos com `count`, boosts, Baú VIP, rebirth, fusão, hooks `AetherTeste` — `[OK]`.
- `src/client/gameplay/EggHatchController.luau` — fila de revelação 1x/3x + alerta — `[OK]`.
- `src/client/gameplay/AutoHatchController.luau` — auto-hatch do passe `TriploOvoAuto` — `[OK]`.
- `src/client/Hud.luau` — Poções, Presentes, Códigos, Rebirth, Loja compacta, passes esmeralda, auto-close,
  billboard do baú VIP — `[OK]`.
- `src/client/ui/AlertPopupController.luau` — banner topo-centro — `[OK]`.
- Contratos: `docs/contracts/{RemoteEvents,DataSchema,GameLoop,Assets,MCP}.md` — `v2_S1` e remotes novos `[OK]`.
- Gates: `selene 0/0` · `stylua ok` · `luau-lsp 0/0` · `rojo sourcemap ok` · `rojo build ok` — `[OK]` (5/5).
- QA: `docs/qa/2026-12-04-{gate1-v4,gate2,gate3,hud-final,f5-bancada}.md` `[OK]`.
- Handoff: `docs/handoffs/2026-12-04-entrega12-pets-pocoes-ovos-vip.md` `[OK]`.

## 3. Pendências Técnicas & Configurações Manuais

- **Publish bloqueado (P0):** o MCP `Roblox_Studio` desta sessão expõe apenas `execute_luau`, `console`,
  `tree`, `play` e `screenshot` — não há ferramenta de publish nem API Luau equivalente. O place
  `109182943303424` **não foi publicado**; exige `File → Publish to Roblox` no Studio. Repo e jogo
  publicado estão divergentes até esse passo.
- Conferir no Creator Dashboard os 11 `GamePassId` (já preenchidos em `MonetizationConfig`) antes de divulgar
  a Loja: 2/5/8/10/25/45/65/95/160/300/500 R$.
- Ativar *Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Remover o asset `rbxassetid://203785492` do place (6 avisos de `ContentId`; não vem de `src/`).
- Fotos do tour em `janela-16x9` (1687×949), não F11 — o operador cancelou a exigência nesta rodada.
  O script foi corrigido para **restaurar janela minimizada** (`SW_RESTORE`) e não tocar na janela em F11.
- Subagentes sem acesso a `docs/handoffs/` usam o wrapper `tools/ci/shot.ps1` (repassa ao script original).
- `AetherTeste.seed` não zera `XP` acima do teto antigo nem `PetsEquipados` (chamar
  `pet {Acao="DesequipadosTodos"}` antes de contar).
- `PhysicsService:RegisterCollisionGroup` falha em hot reload; o `pcall` engole e o portal fica bloqueado até
  reconectar.
- `08` não enxerga `.opencode/` via glob (diretório oculto); usar `Read` com caminho absoluto.
- **Arte (P1):** satélites leem como discos escuros com cone; montanhas do horizonte pequenas; pet é esfera lisa.

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P0]` **Publicar o place manualmente** (`File → Publish to Roblox`) e conferir o Output sem erro de módulo.
2. `[P0]` Validar os 11 `GamePassId` no Creator Dashboard e ativar *Studio Access to API Services*.
3. `[P1]` Refazer o tour visual com o Studio em F11 (o script já não derruba o modo).
4. `[P1]` Testes unitários de `Economy` (`tests/unit/Economy.spec.luau`) — `03`.
5. `[P1]` Dar corpo aos satélites (rocha + vegetação em vez de disco) — `06`.
6. `[P1]` Revisar encaixe das lajes das pontes e a folga de 3–4 studs entre piso e muralha — `06`.
7. `[P2]` RNG por servidor e pity de ovos em `Economy.RolarPet`.
8. `[P2]` Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart`.
9. `[P2]` `ViewportFrame` 3D também na janela de Fusão.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados em
`mcp.servers` (V2) e **negados por padrão**. Rokit com rojo 7.7.1, selene 0.28.0, stylua 2.6.0, luau-lsp 1.70.1,
lune 0.8.9 e wally 0.3.2. Os binários vivem em `%USERPROFILE%\.rokit\bin` e **não** estão no PATH herdado pelos
subagentes — use `tools/ci/{types,lint,verify}.ps1`.

O Studio foi deixado em **Edit** (Play encerrado, place não salvo/publicado) ao fim da Entrega 12.
