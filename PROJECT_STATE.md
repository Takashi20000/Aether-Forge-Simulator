# PROJECT_STATE — Memória Compartilhada Multi-Agente

- **Status da Sessão:** `PRONTO_PARA_HANDOFF`
- **Último Agente:** `OpenCode`
- **Data/Hora (BRT):** `2026-12-03`
- **Branch / Último Commit:** `main` (`ea967d5` — `feat: adiciona game feel, fusao, rebirth, runas, meteoro e retencao`)
- **Foco Atual:** Unificação concluída: toolchain Luau, arquitetura multi-agente, monetização 2–500 R$, reforma 3D e HUD.

## 1. Última Sessão & Handoff

Toolchain instalado (Rokit/Selene/Lune/Wally), `selene src/` sem warnings, pontes multi-agente e `/handoff` criados, captura real do Studio implementada e lida, 11 Game Passes integrados, mapa reconstruído com ModelFactory e iluminação cinematográfica, três testes MCP com `[TESTE OK]`. Próximo agente deve reconectar o Rojo no Studio publicado para sincronizar a versão final do HUD e substituir os `GamePassId = 0`.

## 2. Estado Atual dos Sistemas

- `src/shared/`: GameConfig, Economy, MonetizationConfig (11 passes), ModelFactory — `[OK]`.
- `src/server/`: DataManager (v2), WorldBuilder (ilhas/VIP/lighting), GameServer (todas as mecânicas + monetização), MonetizationServer, init.server — `[OK]`.
- `src/client/`: Hud (aba Robux/Vender Agora), Effects, UiTheme, UiIcons, init.client — `[OK]`.
- `tools/`: `capturar_studio.ps1`, `verificar_handoff.ps1` — `[OK]`.
- Config: `rokit.toml`, `selene.toml`, `wally.toml`, `.gitignore` (screenshots ignoradas) — `[OK]`.
- Multi-agente: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.agent/`, `.github/`, `.cursorrules`, `/handoff` — `[OK]`.

## 3. Pendências Técnicas & Configurações Manuais

- `GamePassId = 0` nos 11 passes — colar IDs reais do Creator Dashboard.
- Ativar *Enable Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Reconectar o Rojo no place publicado para sincronizar a última versão do HUD.

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P0]` Colar Game Pass IDs e publicar; arquivos `src/shared/MonetizationConfig.luau`.
2. `[P1]` Reconectar Rojo e auditar HUD com screenshot + `[HUD OK]`.
3. `[P2]` Completar ViewportFrames com `CurrentCamera` auto-enquadrada nos cards.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` conectado ao place publicado, `selene src/` limpo, `tools/capturar_studio.ps1` e `tools/verificar_handoff.ps1` operacionais.
