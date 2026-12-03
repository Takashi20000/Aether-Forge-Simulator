# PROJECT_STATE - Memória Compartilhada Multi-Agente

- **Status da Sessão:** `FABRICA_CONFIGURADA`
- **Último Agente:** `OpenCode`
- **Data/Hora (BRT):** `2026-12-03`
- **Branch / Último Commit:** `main` (`371627f`) + bootstrap da fábrica **não commitado**
- **Foco Atual:** Equipe de 8 agentes, 5 skills, contratos e gates automatizados.

## 1. Última Sessão & Handoff

Foi montada a fábrica de desenvolvimento: 8 subagentes com fronteiras de arquivo e allowlist de MCP, 5 skills (`roblox-luau`, `incremental-balance`, `roblox-ui`, `blender-lowpoly`, `qa-gates`), contratos em `docs/contracts/`, GDD/balance/QA e pipeline de gates (`tools/ci/verify.ps1` + GitHub Actions). O toolchain agora inclui `stylua` e `luau-lsp` via Rokit. Os 4 agentes antigos (`orquestrador`, `worker`, `auditor`, `statekeeper`) foram substituídos pelos 8 novos. Os 13 arquivos de `src/` passaram por `stylua` (somente formatação).

**Atenção:** as mudanças funcionais das Fases A–D continuam **não commitadas** junto com o bootstrap.

## 2. Estado Atual dos Sistemas

- `src/shared/`: GameConfig, Economy, MonetizationConfig (11 passes), ModelFactory - `[OK]`.
- `src/server/`: DataManager (v2), WorldBuilder (ilhas/VIP/lighting), GameServer (todas as mecânicas + monetização), MonetizationServer, init.server - `[OK]`.
- `src/client/`: Hud (aba Robux/Vender Agora), Effects, UiTheme, UiIcons, init.client - `[OK]`.
- Fábrica: `.opencode/agents/01..08`, `.opencode/skills/*` - `[OK]`.
- Contratos: `docs/contracts/{RemoteEvents,DataSchema,Assets,GameLoop,MCP}.md` - `[OK]`.
- Gates: `selene` 0/0, `stylua --check` ok, `luau-lsp` 45/45 (baseline), `rojo build` ok - `[OK]`.
- CI: `.github/workflows/ci.yml` + `tools/ci/verify.ps1` - `[OK]`.

## 3. Pendências Técnicas & Configurações Manuais

- `GamePassId = 0` nos 11 passes - colar IDs reais do Creator Dashboard.
- Ativar *Enable Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Reconectar o Rojo no place publicado para sincronizar a última versão do HUD.
- MCP do Studio e do Blender agora negados por padrão; só os agentes 05/06/07/08 têm allowlist (ver `docs/contracts/MCP.md`).
- Baseline de tipos: 45 erros em `Hud.luau`, `GameServer.luau` e `Economy.luau` (ver `docs/qa/TIPOS_BASELINE.md`).

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P0]` Revisar e commitar o bootstrap + Fases A–D (rodar `tools/ci/verify.ps1`).
2. `[P0]` Rodar a Fase F: testes 1, 2, 4B, 6, 7 e auditoria `[HUD OK]` com o `08-revisor-qa`.
3. `[P1]` Corrigir overbright do spawn/cristais e a faixa escura do mar de nuvens.
4. `[P1]` Sprint 1 do core: ProfileStore, BigNum próprio, zerar baseline de tipos.
5. `[P2]` Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart`.
6. `[P2]` Fusion (`elttob/fusion@0.3.0`) quando a UI crescer.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados em `mcp.servers` (V2) e **negados por padrão**. Rokit com rojo 7.7.1, selene 0.28.0, stylua 2.6.0, luau-lsp 1.70.1, lune 0.8.9 e wally 0.3.2.
