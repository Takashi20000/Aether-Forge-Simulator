# Handoff — Entrega 13: Missões por capítulo, Admin/whitelist, VIP e remodelagem 3D

- **Data:** 2026-12-04
- **Agente:** 01-orquestrador (delegou 02, 03, 04, 06, 07, 08)
- **Commit:** nesta entrega (hash em `git log -n 1 --oneline`)

## Status

- [x] Concluído — código, gates 5/5, `[HUD OK]` e QA aprovado com ressalvas
- [x] Publish manual confirmado pelo operador (MCP não expõe ferramenta de publish)

## Objetivo

Corrigir as 18 inconsistências visuais/físicas/de persistência e entregar Missões Principais + Diárias,
Painel de Admin com whitelist/OP, economia `K`–`Dc`, VIP acessível, cristais ancorados e tradução PT-BR.

## Arquivos alterados

- `src/server/DataManager.luau` — `UnlockedZones`, `OuroGanho`, `Missoes` (tabela), migração segura.
- `src/server/core/QuestService.luau` + `src/shared/config/QuestConfig.luau` — 15 missões, 8 diárias, gating.
- `src/shared/math/BigNum.luau` + `src/shared/Economy.luau` — sufixos `K…Dc`, formatação sem clamp.
- `src/server/core/AdminService.luau` + `src/shared/config/AdminConfig.luau` — whitelist e 13 comandos.
- `src/server/GameServer.luau` — boot com `GetPlayers()`, hooks de missões, VIP, zonas, meteoro, cristal.
- `src/server/WorldBuilder.luau` + `src/shared/ModelFactory.luau` — VIP, altar, portais, Forja/Bancada/3 Ovos, placas.
- `src/client/Hud.luau` — abas de Missões/Admin, `ocultarRebirth`, scrim, `>>`, acentos.
- `src/client/gameplay/{PortalController,AdminController,AdminBootstrap.client,EggHatchController}.luau`.
- `docs/contracts/{DataSchema,GameLoop,RemoteEvents,Admin}.md`.
- `docs/gdd/{missoes,admin}.md`, `docs/balance/economia-abreviada.md`.
- `docs/qa/2026-12-04-{fase1-quests-admin,fase2-estrutura,entrega-final}.md`.
- `tools/ci/{format,rojo_resync,shot}.ps1`, `tools/capturar_studio.ps1`.
- `AGENTS.md`, `PROJECT_STATE.md`, `DEVLOG.md`.

## Testes

| Gate | Resultado |
|---|---|
| `selene src/` | 0 erros / 0 warnings |
| `stylua --check src/` | ok |
| `luau-lsp analyze` | 0/0 |
| `rojo sourcemap` + `rojo build` | ok |
| `verify.ps1` | **5/5** |
| Play — funcional | 18 pontos auditados; `[TESTE OK]` em zonas, VIP, cristal, meteoro, missões, BigNum, Admin, textos, modelos |
| HUD | **`[HUD OK]`** — 503 GuiObjects, 0 infratores PlayerList/Hotbar |
| Fotos | 4/6 lidas em 16:9: `fase4_vip`, `fase4_missoes`, `fase4_admin`, `fase4_portal_altar` |
| Output | Sem erro de módulo; avisos conhecidos (`ContentId`, plugin Assistant, fila do DataStore) |

## Decisões

- UnlockedZones é permanente: uma vez gravada, a área nunca volta a bloquear por gasto/rebirth/relogin.
- Capítulo N só libera com 5/5 resgatadas do anterior **e** zona correspondente; 5 Gemas por missão.
- Diárias: pool de 8, 4 por dia (`os.time()//86400`, sorteo determinístico), resgate individual.
- `Economy.Formatar` delega ao BigNum sem clamp — o clamp de `LimiteGlobal` causava `1e33 → 1M`.
- Admin: OP `186553542` é o único que muta a whitelist; `890676801` é Admin; comum não recebe UI.
- Cristal: `GroundY` no spawn + `PivotTo(CFrame.new(x, groundY + ext.Y/2, z) * rot)` após cada `ScaleTo`.
- Portal: véu 13,8×16,6 com sobreposição e `PortalLintel_i` (sem colisão) fechando o vão superior.
- Hud: `Escurecimento` só fica visível se houver `Janela*` visível; `ocultarRebirth` ao abrir modais.
- Capturas em 16:9 porque o operador liberou a ressalva do F11.

## Pendências

1. `[P1]` Fotos `fase4_ovos` e `fase4_forja_bancada` (câmera voltou à 3ª pessoa no MCP).
2. `[P1]` Cosméticos: barra de missão sob `RESGATADO`, fonte da placa VIP, frestas verticais do véu,
   Admin cobrindo a coluna de Rebirth.
3. `[P1]` Ativar *Studio Access to API Services*; remover `rbxassetid://203785492`.
4. `[P2]` Testes unitários, RNG/pity, FBX e `ViewportFrame` de Fusão.

## Riscos

- Rojo WebSocket cai com `400`; plugin requer reconexão manual (`tools/ci/rojo_resync.ps1` reinicia o serve).
- MCP não publica; se o place for reaberto com árvore antiga, republish manualmente.
- `AetherTeste.cristalBase` pode devolver `nil` sem cristal por perto; meça `PivoY − ExtY/2` direto.
