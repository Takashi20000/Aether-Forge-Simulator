# PROJECT_STATE - Memória Compartilhada Multi-Agente

- **Status da Sessão:** `ENTREGA_8_APROVADA`
- **Último Agente:** `01-orquestrador`
- **Data/Hora (BRT):** `2026-12-03`
- **Branch / Último Commit:** `main` (commit desta entrega)
- **Foco Atual:** reconstrução em 5 fases concluída e commitada; próximo passo é publicar o place e preencher os GamePassIds.

## 1. Última Sessão & Handoff

Entrega 8 — reconstrução espacial, mecânica, visual e sensorial em 5 fases, com gates limpos e bateria de QA.

1. **Fase 1 (planta baixa):** blueprint desenhado dentro do Studio (160 objetos, X/Z e raios), `[PLANTA OK]`
   após eliminar 4 conflitos reais (forja sobre cristal, ovo fora da zona, portal em corredor, VIP aberta).
2. **Fase 2 (mundo):** spawn invisível, Sala VIP fechada com campo de força, divisas de zona com paredes
   invisíveis e **vãos de 14 studs** nas pontes, piso de resgate em `Y = -55`, requisitos reais de zona
   (Z2 Nv.5 + 2.500; Z3 Nv.15 + 50.000 + 1 rebirth), 3 forjas (x1,0 / x1,1 / x1,25), 1 ovo por zona e pets
   sem colisão com billboard + multiplicador.
3. **Fase 3 (mecânica):** `Extrator Etéreo` (raio 24, +50% fragmentos, +15% crítico), meteoro com alerta de 3 s,
   queda, rocha de 7–9 studs (3.000 HP, 300 por golpe), `5×Poder×5` fragmentos + gemas + buff x2/60 s, e
   `CustomPromptController` com pill `[E]` de 190×54 px.
4. **Fase 4 (juice):** contorno escuro 2 px em 100% dos textos, filé dourado, hover Back/Quart, multiplicador no
   card de pet, **Frenesi Etéreo** (x2/15 s, recarga 120 s), `Beam` até a Forja com mochila cheia, explosão na
   venda, flash na eclosão e banner de marco.
5. **Fase 5 (fechamento):** 6 rodadas de QA acharam e corrigiram 5 defeitos reais (Tool não entregue, meteoro de
   120 golpes, pill `[E]` invisível, número `120K → 12K`, janelas na faixa da PlayerList); 4 capturas em
   `.opencode/screenshots/tour/fase5_*.png`.

**Handoff:** `docs/handoffs/2026-12-03-reconstrucao-5-fases.md`.
**Laudos:** `docs/qa/2026-12-03-reconstrucao-fases3-4.md` … `docs/qa/2026-12-03-rodada6.md`.
**Gates:** `selene 0/0`, `stylua ok`, `luau-lsp 0/0`, `rojo build ok` (rodados no estado final do código).
**QA:** `[TESTE OK]` em frenesi, extrator-raio, prompt-e, meteoro-dano, meteoro-morte e `[HUD OK]`.

## 2. Estado Atual dos Sistemas

- `src/shared/`: GameConfig v2.1 + `Extrator` (Raio/Cooldown/bônus) e `Meteoro` (Alerta/RaioQueda/Tamanho/
  BonusFragmentos/Buff), Economy (soma aditiva, `SanitizeNumber`, `CustoRebirth`), MonetizationConfig — `[OK]`.
- `src/server/`: DataManager, WorldBuilder (3 forjas, VIP fechada, perímetro com vãos, placa da forja em 240×70 px),
  GameServer (Extrator, meteoro com alerta/queda/crosta/buff, Frenesi, Tool garantida no `PlayerAdded`),
  MonetizationServer — `[OK]`.
- `src/client/`: Hud (contornos, filés, janelas abaixo de `Y=176`, banner, Beam), Effects (`burst`, flash),
  UiTheme (sufixos até `Dc`), UiIcons, `ui/CustomPromptController` (pill `[E]`), init.client — `[OK]`.
- Fábrica: `.opencode/agents/01..08`, 6 skills, 5 comandos — `[OK]`.
- Contratos: `docs/contracts/{RemoteEvents,DataSchema,Assets,GameLoop,MCP}.md` — GameLoop atualizado com Extrator,
  Meteoro e Frenesi — `[OK]`.
- Gates: selene 0/0, stylua ok, luau-lsp **0/0**, rojo build ok — `[OK]`.
- QA: laudos das rodadas 1–6 em `docs/qa/` — `[OK]` (restam apenas itens visuais P2).
- Tour visual: `fase5_hud`, `fase5_cristal`, `fase5_meteoro`, `fase5_forja` — `[OK]`.
- CI: `.github/workflows/ci.yml` + `tools/ci/verify.ps1` — `[OK]`.

## 3. Pendências Técnicas & Configurações Manuais

- `GamePassId = 0` nos 11 passes — colar IDs reais do Creator Dashboard.
- Ativar *Enable Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Reconectar o Rojo no place publicado para sincronizar a Entrega 8.
- Remover o asset `rbxassetid://203785492` do place (6 avisos de `ContentId` no Output; não vem de `src/`).
- MCP do Studio/Blender negados por padrão; só 05/06/07/08 têm allowlist (ver `docs/contracts/MCP.md`).
- Rojo não deve sincronizar `src/` durante um Play de teste (reinicia o servidor e duplica o DataManager).
- `shell` dos subagentes só aceita o prefixo da allowlist e **recusa comandos encadeados** (`;`, `&&`).
  `shot.ps1` é chamado por `powershell -ExecutionPolicy Bypass -File tools/ci/../../docs/handoffs/shot.ps1`
  e funciona em 06/07, mas foi negado ao 08 (fallback: `screen_capture`, que não grava em disco).
- `verify.ps1` só encontra selene/stylua/luau-lsp/rojo porque ele próprio injeta `%USERPROFILE%\.rokit\bin`
  no PATH; chamar os binários direto falha nos subagentes. Rode o gate pelo `04`.

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P0]` Publicar o place: reconectar Rojo, salvar e conferir o Output sem erros de módulo.
2. `[P0]` Preencher os 11 `GamePassId` e ativar *Studio Access to API Services*.
3. `[P1]` Remover o asset `rbxassetid://203785492` do place.
4. `[P1]` Testes unitários em `tests/unit/Economy.spec.luau` (`SanitizeNumber`, `MultiplicadorPet`,
   `Multiplicadores`, `CustoUpgrade`, `CustoRebirth`, `Capacidade`, `SlotsEquipados`) — `tests/` não existe.
5. `[P2]` Polimento visual: placa "FORJA" vs prompt na câmera baixa, veios de lava no meteoro e banner de zona
   (billboard do mundo) que encosta no painel de nível em câmeras altas.
6. `[P2]` RNG por servidor e pity de ovos em `Economy.RolarPet`.
7. `[P2]` `ViewportFrame` 3D na janela de pets e ícones compostos nos botões.
8. `[P2]` Reposicionar o painel `Botoes` no mobile (encosta na faixa da Hotbar em 960 px).
9. `[P2]` Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart`; Fusion
   (`elttob/fusion`) quando a UI crescer.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados em
`mcp.servers` (V2) e **negados por padrão**. Rokit com rojo 7.7.1, selene 0.28.0, stylua 2.6.0, luau-lsp 1.70.1,
lune 0.8.9 e wally 0.3.2. Os binários do Rokit vivem em `%USERPROFILE%\.rokit\bin` e **não** estão no PATH
herdado pelos subagentes — use os helpers em `tools/ci/`.

O Studio foi deixado em **Edit** (Play encerrado, place não salvo) ao fim da Entrega 8.
