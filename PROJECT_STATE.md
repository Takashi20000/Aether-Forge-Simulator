# PROJECT_STATE - Memória Compartilhada Multi-Agente

- **Status da Sessão:** `FASE_F_OK`
- **Último Agente:** `01-orquestrador`
- **Data/Hora (BRT):** `2026-12-03`
- **Branch / Último Commit:** `main` (`e2a7b85`)
- **Foco Atual:** Fase F aprovada (T1, T2, T4B, T6, T7 e `[HUD OK]`); próximo gate é o polimento visual e o core (ProfileStore/BigNum).

## 1. Última Sessão & Handoff

Fase F concluída com Play real no place `109182943303424` (viewport 1600×793): T1, T2, T4B, T6 e T7 passaram, a auditoria de HUD deu `[HUD OK]` sem colisões e o screenshot foi anexado em `.opencode/screenshots/latest.png`. Antes disso, a Sprint 1 zerou os 45 erros de tipo do `luau-lsp` (Hud 21, GameServer 16, Economy 8) sem mudar comportamento.

Três problemas estruturais foram resolvidos nesta sessão:

1. Subagentes não viam `selene`/`stylua`/`luau-lsp` (Rokit fora do PATH) — criados `tools/ci/types.ps1` e `tools/ci/lint.ps1`.
2. `execute_luau` do MCP roda em VM isolada e não alcança o servidor vivo — criada a `ReplicatedStorage.AetherTeste` (RemoteFunction **só no Studio**) com `seed`/`estado`.
3. A regra de auditoria do HUD era grosseira (marcava o painel de botões como se estivesse sob a Hotbar) — passou a considerar só a faixa central.

**Atenção:** o Studio foi deixado em **Edit**, working tree limpa.

## 2. Estado Atual dos Sistemas

- `src/shared/`: GameConfig, Economy (`PetInfo`/`PetOvo`), MonetizationConfig (11 passes), ModelFactory - `[OK]`.
- `src/server/`: DataManager (v2), WorldBuilder (25 cristais, ilhas/VIP/lighting), GameServer (todas as mecânicas + monetização + `AetherTeste`), MonetizationServer, init.server - `[OK]`.
- `src/client/`: Hud (HUD responsivo, sem colisão com PlayerList), Effects, UiTheme, UiIcons, init.client - `[OK]`.
- Fábrica: `.opencode/agents/01..08`, 6 skills (inclui `visao-projeto`) - `[OK]`.
- Contratos: `docs/contracts/{RemoteEvents,DataSchema,Assets,GameLoop,MCP}.md` - `[OK]`.
- Gates: `selene` 0/0, `stylua --check` ok, `luau-lsp` **0 erros**, `rojo build` ok - `[OK]`.
- QA: T1, T2, T4B, T6, T7 e `[HUD OK]` - `[OK]` (`docs/qa/2026-12-03-fase-f-r3.md`).
- CI: `.github/workflows/ci.yml` (exige 0 erros de tipo) + `tools/ci/verify.ps1` - `[OK]`.

## 3. Pendências Técnicas & Configurações Manuais

- `GamePassId = 0` nos 11 passes - colar IDs reais do Creator Dashboard.
- Ativar *Enable Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Reconectar o Rojo no place publicado para sincronizar a última versão do HUD.
- MCP do Studio e do Blender negados por padrão; só os agentes 05/06/07/08 têm allowlist (ver `docs/contracts/MCP.md`).
- Rojo não deve sincronizar `src/` durante um Play de teste (reinicia o servidor e duplica a instância do DataManager).
- Subagentes reportaram `shell` negado mesmo com `tools/ci/*` na allowlist; se persistir, o orquestrador roda os gates centralmente.

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P1]` Corrigir overbright do spawn/cristais (o cristal da zona 1 aparece como blob branco) e a faixa escura do mar de nuvens.
2. `[P1]` **Máquina de Fusão não tem modelo**: `Estacoes.MaquinaFusao` é uma laje lisa; só o `NucleoFusao` gira. Precisa de `ModelFactory` como a forja e a bancada.
3. `[P1]` **Loja de ovos sem preço**: `Hud.luau` monta o botão com `"Comprar " .. chave` e omite `Config.Ovos[chave].Preco`.
4. `[P1]` **Janela de Pets sem estado vazio**: com 0 pets a grade fica cinza sem texto explicativo.
5. `[P1]` Barra superior responsiva: `BarraTopo` tem 560 px fixos e colide com a PlayerList em viewports < ~1200 px.
6. `[P1]` Sprint 1 do core (continuação): ProfileStore vendorizado, BigNum próprio, testes unitários em `tests/unit`.
7. `[P2]` Aplicar os offsets de câmera do tour (aérea mais próxima, bancada acima do cristal, altar pelos fundos, portal mais perto) em `docs/handoffs/2026-12-03-tour.md`.
8. `[P2]` Painel `Botoes` no canto inferior direito fica sob o botão de pulo no mobile — reposicionar no layout mobile.
9. `[P2]` Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart`.
10. `[P2]` Fusion (`elttob/fusion@0.3.0`) quando a UI crescer.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados em `mcp.servers` (V2) e **negados por padrão**. Rokit com rojo 7.7.1, selene 0.28.0, stylua 2.6.0, luau-lsp 1.70.1, lune 0.8.9 e wally 0.3.2. Os binários do Rokit vivem em `%USERPROFILE%\.rokit\bin` e **não** estão no PATH herdado pelos subagentes — use os helpers em `tools/ci/`.
