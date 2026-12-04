# Handoff — Entrega 12: pets por UUID, poções, ovos com cooldown, extrator na mão e Sala VIP

- **Data:** 2026-12-04
- **Agente:** 01-orquestrador (delegou 03, 04, 06, 07 e 08)
- **Commit:** nesta entrega (hash em `git log -n 1 --oneline`)

## Status

- [x] Concluído — código, HUD, mapa e QA aprovados
- [ ] **Publish pendente** — o MCP `Roblox_Studio` desta sessão não expõe ferramenta de publish
- [ ] Loja de passes no Creator Dashboard — validar os 11 IDs antes de divulgar

## Objetivo

Fechar o pacote de 5 fases (pets por UUID, poções/boosts, ovos com cooldown + `TriploOvoAuto`,
extrator na mão, HUD/menus, ilhas +40% com Sala VIP) com QA aprovado e o place atualizado.

## Arquivos alterados

- `src/client/Hud.luau` — Poções, Presentes, Códigos, Rebirth, passes esmeralda, auto-close, billboard VIP.
- `src/client/gameplay/EggHatchController.luau` — revelação 1x/3x com fila e alerta.
- `src/client/gameplay/AutoHatchController.luau` — auto-hatch do passe `TriploOvoAuto`.
- `src/client/gameplay/EggHatchBootstrap.client.luau` — liga os dois controllers.
- `src/server/GameServer.luau` — `darFerramenta` no `CharacterAdded`, boosts, ovos com `count`, VIP.
- `src/server/DataManager.luau` — `BoostInventory`, `ActiveBoosts`, `LastEggHatchTime`, `v2_S1`.
- `src/server/WorldBuilder.luau` — ilhas +40%, 3 jazidas/ilha, Sala VIP, baú proxy + decor.
- `src/server/core/BoostService.luau` — compra/ativação/normalização de poções (novo).
- `src/shared/config/BoostConfig.luau` — 6 frascos, `Ordem`, `TetoSegundos`, `CapBonus` (novo).
- `src/shared/ModelFactory.luau` — `assentar` por AABB mundial, `NucleoRei`, santuário VIP.
- `src/shared/Economy.luau` — multiplicadores aditivos `1 + Σ(Mult−1)` e extração com piso.
- `src/shared/GameConfig.luau` — cooldown de ovo 2,4 s (1x) / 3,0 s (3x).
- `src/shared/config/PlayerStats.luau` — `WalkSpeed` com boosts.
- `src/shared/world/Blueprint.luau` — raio 133, centros Z=0/300/600, portais 150/450.
- `docs/contracts/{RemoteEvents,DataSchema,GameLoop}.md` — remotes e schema `v2_S1`.
- `docs/balance/boosts.md` — tabela, empilhamento, teto e ordem de cálculo.
- `docs/qa/2026-12-04-{gate1-v4,gate2,gate3,hud-final,f5-bancada}.md` — evidências.
- `tools/capturar_studio.ps1` — restaura janela minimizada (`SW_RESTORE`) antes de medir.
- `tools/ci/shot.ps1` — wrapper de captura para subagentes sem acesso a `docs/handoffs/`.
- `AGENTS.md`, `PROJECT_STATE.md`, `DEVLOG.md`.

`src/shared/MonetizationConfig.luau` **não** mudou nesta entrega: os 11 `GamePassId` já estavam no repo.

## Testes

| Gate | Resultado |
|---|---|
| `selene src/` | 0 erros / 0 warnings |
| `stylua --check src/` | ok |
| `luau-lsp analyze` | 0/0 |
| `rojo sourcemap` + `rojo build` | ok |
| `verify.ps1` | **5/5 — "Todos os gates passaram"** |
| Play — Bancada | T1 Tool `Tier=1` · T2 prompt abre · T3 auto-close 20 studs · T4 `CharacterAdded` 1 Tool mesmo Tier — **3/3** |
| Play — HUD | 40 GuiObjects, 0 infratores PlayerList/Hotbar — `[HUD OK]` |
| Play — Output | Sem erro de módulo; 6× `ContentId 203785492`, plugin Assistant e fila do DataStore (não reprovam) |
| Screenshots | `.opencode/screenshots/tour/{fase2_*,fase3_mapa,fase3_jazida,fase3_forja,fase3_vip,fase4_pocoes,fase4_presentes,fase4_codigos,fase4_rebirth,fase4_loja}.png` |

## Decisões

- **Pets por UUID:** `PetsEquipados` guarda ids de `Pets` (cópias iguais permitidas); migração única para
  `Schema = "v2_S1"` na chave `AetherForge_v2`.
- **Multiplicadores aditivos:** `1 + Σ(Mult−1)`, cap 2,50; extração nunca abaixo de 0,55.
- **Poções:** 6 frascos (Dano/Ouro/Velocidade × 15/30 min) a 7/20, 5/14 e 4/10 gemas; substituição por tier,
  teto de 7.200 s, frasco mais fraco não renova nem gasta gema.
- **Ovos:** 2,4 s no 1x e 3,0 s no 3x, validado no servidor por `LastEggHatchTime`; `ComprarOvo {Ovo, Count}`.
- **Extrator:** o golpe exige `Tool` com `AetherTool == true` e `Tier == GearTier`; a Tool é recriada no
  `CharacterAdded` sem duplicar.
- **Mapa:** raio 95→133 (+40%), centros Z=0/300/600, portais 150/450; 3 jazidas por ilha (35 cristais).
- **VIP:** baú é proxy invisível com prompt e o visual é `BauDecor` assentado no piso (base 2,80); barreira
  com `Transparency 0,20`; `NucleoRei` 0,25/0,20.
- **HUD:** modais centralizados (Gear 0,68×0,72 · Rebirth 0,64×0,68 · Loja 0,76×0,80), auto-close a 16 studs,
  Presentes 440×300 em grade 2×3, Códigos 380×196, passes em verde esmeralda `(36,130,86)`.
- **Loja:** cards de 56 px + padding 4 (6×60 = 360 px em 367 px de scroll); preço e selo separados.
- **Captura:** o script restaura janela minimizada e, em F11, não toca na janela; subagentes usam
  `tools/ci/shot.ps1`.

## Pendências

1. **[P0] Publish manual:** abrir o place `109182943303424` no Studio e `File → Publish to Roblox`.
   O MCP desta sessão expõe apenas `execute_luau`, `console`, `tree`, `play` e `screenshot`; não há
   ferramenta de publish nem API Luau equivalente. Enquanto isso, repo e jogo publicado estão divergentes.
2. **[P0]** Conferir no Creator Dashboard se os 11 `GamePassId` estão à venda e com os preços da Loja
   (2/5/8/10/25/45/65/95/160/300/500 R$).
3. **[P1]** Ativar *Studio Access to API Services* para o DataStore real (hoje fallback em memória).
4. **[P1]** Remover `rbxassetid://203785492` do place (6 avisos de `ContentId`; não vem de `src/`).
5. **[P1]** Refazer o tour com o Studio em F11 — as fotos desta rodada são `janela-16x9` (1687×949).
6. **[P1]** Testes unitários de `Economy` (`tests/unit/Economy.spec.luau`) — `03`.
7. **[P2]** RNG por servidor e pity de ovos; integrar os FBX; `ViewportFrame` na Fusão.

## Riscos

- **Publish bloqueado:** o place publicado continua na versão anterior. Mitigação: publicar manualmente antes
  de divulgar e reabrir o Rojo para conferir a sincronia.
- **Boosts no cliente:** o timer é desenhado localmente; qualquer divergência de relógio é corrigida no
  próximo `Estado`. O servidor é a única autoridade de `ExpiresAt`.
- **Captura sem F11:** as fotos têm docks; não invalidam layout, mas não servem como evidência de tela cheia.
