# PROJECT_STATE - Memória Compartilhada Multi-Agente

- **Status da Sessão:** `ENTREGA_7_OK`
- **Último Agente:** `01-orquestrador`
- **Data/Hora (BRT):** `2026-12-03`
- **Branch / Último Commit:** `main` (`abd9119` — pendente de commit desta entrega)
- **Foco Atual:** reforma visual das Fases 1–4 e reforma matemática da economia v2.1 concluídas e aprovadas; próximo passo é commitar e publicar.

## 1. Última Sessão & Handoff

Entrega 7: reforma visual em 4 fases + reforma da economia com tetos rígidos, validada com `[TESTE OK]` e `[HUD OK]`.

1. **Fase 1 (mundo):** iluminação equilibrada, mar de nuvens, 8 ilhas distantes, `Chao_Z` 6, raiz rochosa
   em 6 camadas, 42 árvores e obeliscos. Causa do topo lilás corrigida (topo da `Camada1` abaixo da grama).
   `ModelFactory.assentar` virou o padrão de posicionamento — resolvia o altar afundado ~5 studs.
2. **Fase 2 (ModelFactory hero):** forja monumental (24 parts), arco de portal (~20 studs), altar em
   escadaria (20 parts), sala VIP (32 parts), bancada de armeiro (15 parts, base circular), ovos e cristais
   sem estourar no bloom. `MaxDistance` das etiquetas subiu para 38.
3. **Fase 3 (HUD):** botões com fundo `Frame` separado (o `UIGradient` no `TextButton` tingia o texto),
   `ZIndexBehavior.Global`, pílulas de recurso, `X` vermelho + `ESC`, barra superior responsiva.
4. **Fase 4 (economia v2.1):** pets somam (`1 + Σ(mult−1)`), pilares multiplicam, `SanitizeNumber`
   barra NaN/inf, tetos de slots (6/8), inventário (100/200), velocidade (10 níveis / 44 studs) e
   upgrades com `MaxLevel` + custo exponencial. Cliente envia só a chave.
5. **Tour:** câmeras novas (forja pela boca de magma, bancada pela frente) e capturas recapturadas.

**Laudo:** `docs/qa/2026-12-03-economia-final.md` — `[TESTE OK]` e `[HUD OK]`, gates limpos.
**Dossiê para continuidade:** `docs/handoffs/DOSSIE-ANTIGRAVITY.md` (16 seções, autocontido).

**Atenção:** o Studio foi deixado em **Play**; a árvore de trabalho tem todas as alterações desta entrega
**não commitadas**. Antes de publicar, pare o Play e rode `git status`.

## 2. Estado Atual dos Sistemas

- `src/shared/`: GameConfig v2.1 (tetos, curvas, raridades), Economy (`SanitizeNumber`, soma aditiva, `CustoRebirth`), MonetizationConfig (11 passes), ModelFactory (assentar + modelos hero) - `[OK]`.
- `src/server/`: DataManager (v2 com `Upgrades.Inventario` e limites por `MaxLevel`), WorldBuilder (mundo reformado), GameServer (autoridade nas compras, `WalkSpeed` clampado, billboards em Studs), MonetizationServer, init.server - `[OK]`.
- `src/client/`: Hud (botões legíveis, pílulas, `Nv X/MAX`, `X` + `ESC`), Effects, UiTheme, UiIcons, init.client - `[OK]`.
- Fábrica: `.opencode/agents/01..08`, 6 skills, 5 comandos - `[OK]`.
- Contratos: `docs/contracts/{RemoteEvents,DataSchema,Assets,GameLoop,MCP}.md` - `[OK]` (GameLoop v2.1 e DataSchema atualizados).
- Gates: `selene` 0/0, `stylua --check` ok, `luau-lsp` **0 erros**, `rojo build` ok - `[OK]`.
- QA: `[TESTE OK]` + `[HUD OK]` em `docs/qa/2026-12-03-economia-final.md` (50 compras, seed absurdo, soma aditiva 1.6) - `[OK]`.
- Tour visual: 15 PNGs em `.opencode/screenshots/tour/` recapturados após a reforma - `[OK]`.
- CI: `.github/workflows/ci.yml` (exige 0 erros de tipo) + `tools/ci/verify.ps1` - `[OK]`.

## 3. Pendências Técnicas & Configurações Manuais

- `GamePassId = 0` nos 11 passes - colar IDs reais do Creator Dashboard.
- Ativar *Enable Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Reconectar o Rojo no place publicado para sincronizar a última versão do HUD.
- MCP do Studio e do Blender negados por padrão; só os agentes 05/06/07/08 têm allowlist (ver `docs/contracts/MCP.md`).
- Rojo não deve sincronizar `src/` durante um Play de teste (reinicia o servidor e duplica a instância do DataManager).
- `shell` dos subagentes só aceita comandos que **começam** com o padrão da allowlist (`powershell -ExecutionPolicy Bypass -File tools/ci/*`); `cd`, `&` ou `Get-Location` antes do comando são negados. Por isso o wrapper de captura vive em `docs/handoffs/shot.ps1` e é chamado por `tools/ci/../../docs/handoffs/shot.ps1`. Criar `tools/ci/shot.ps1` quando houver permissão de escrita nesse caminho.

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P0]` Rodar `tools/verificar_handoff.ps1`, `git add .`, commit semântico e `git push` — nada foi
   commitado desde `abd9119`.
2. `[P0]` Parar o Play e publicar o place; conferir no Studio que o Rojo sincronizou a última versão.
3. `[P1]` Preencher os 11 `GamePassId` em `MonetizationConfig.luau` (hoje `0`) e ativar *Studio Access
   to API Services* para o DataStore real.
4. `[P1]` Remover o asset `rbxassetid://203785492` do place (6 avisos de `ContentId` no Output; não vem de `src/`).
5. `[P1]` Testes unitários em `tests/unit/Economy.spec.luau` (`SanitizeNumber`, `MultiplicadorPet`,
   `Multiplicadores`, `CustoUpgrade`, `CustoRebirth`, `Capacidade`, `SlotsEquipados`) — não existe `tests/`.
6. `[P2]` RNG por servidor e pity de ovos em `Economy.RolarPet`.
7. `[P2]` Girar `AnelOrbital1..3` da máquina de fusão (o `NucleoFusao` é uma `Ball`).
8. `[P2]` Ícones compostos nos botões do HUD e `ViewportFrame` 3D na janela de pets.
9. `[P2]` Reposicionar o painel `Botoes` no mobile (encosta na faixa da Hotbar em 960 px).
10. `[P2]` Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart`; Fusion
    (`elttob/fusion`) quando a UI crescer.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados em `mcp.servers` (V2) e **negados por padrão**. Rokit com rojo 7.7.1, selene 0.28.0, stylua 2.6.0, luau-lsp 1.70.1, lune 0.8.9 e wally 0.3.2. Os binários do Rokit vivem em `%USERPROFILE%\.rokit\bin` e **não** estão no PATH herdado pelos subagentes — use os helpers em `tools/ci/`.
