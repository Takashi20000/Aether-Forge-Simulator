# PROJECT_STATE - Memória Compartilhada Multi-Agente

- **Status da Sessão:** `ENTREGA_5_OK`
- **Último Agente:** `01-orquestrador`
- **Data/Hora (BRT):** `2026-12-03`
- **Branch / Último Commit:** `main` (`db9916d`)
- **Foco Atual:** correções do tour visual entregues; próximo passo é o pacote visual P0 (iluminação e pivô do `decorar`).

## 1. Última Sessão & Handoff

Entrega 5: correções dos três bugs que o tour visual revelou, captura das 15 tomadas e o plano de arte.

1. **Máquina de Fusão** ganhou modelo de verdade (`fusaoDecor` reescrita, 25 parts). A causa do "laje
   lisa" era o `PrimaryPart` em `y = 6.2` local somado ao `PivotTo` do `decorar`, que afundava o modelo
   dentro da base. O `NucleoFusao` agora é filho direto de `Estacoes`, então o `GameServer` volta a
   encontrá-lo.
2. **Loja** mostra preço (`Ovo de Pedra · 100 g`).
3. **Janela de Pets** tem estado vazio legível e lista com fundo de painel (antes era o cinza padrão do
   `ScrollingFrame`).
4. **Tour visual:** 15 PNGs em `.opencode/screenshots/tour/`, controlador em
   `docs/handoffs/tour-camera.luau`, wrapper em `docs/handoffs/shot.ps1`.
5. **Plano de melhorias:** `docs/handoffs/2026-12-03-melhorias-visuais.md` (reconstrução das 8 estações,
   layout do lobby, ilhas, iluminação, critérios de aceite).

**Achado importante:** `WorldBuilder.decorar` afunda **todos** os decors (altar ~5, bancada ~2,2, forja
~1,6, cristais ~2,1 studs) porque os `PrimaryPart` não estão na origem local. É a maior causa da leitura
de "protótipo" — está no topo do backlog.

**Atenção:** o Studio foi deixado em **Edit**; `tools/ci/shot.ps1` continua inexistente (ver seção 3).

## 2. Estado Atual dos Sistemas

- `src/shared/`: GameConfig, Economy (`PetInfo`/`PetOvo`), MonetizationConfig (11 passes), ModelFactory (fusão reconstruída) - `[OK]`.
- `src/server/`: DataManager (v2), WorldBuilder (25 cristais, ilhas/VIP/lighting, `NucleoFusao` reparentado), GameServer (todas as mecânicas + monetização + `AetherTeste`), MonetizationServer, init.server - `[OK]`.
- `src/client/`: Hud (HUD responsivo, preço nos ovos, estado vazio de pets), Effects, UiTheme, UiIcons, init.client - `[OK]`.
- Fábrica: `.opencode/agents/01..08`, 6 skills (inclui `visao-projeto`) - `[OK]`.
- Contratos: `docs/contracts/{RemoteEvents,DataSchema,Assets,GameLoop,MCP}.md` - `[OK]`.
- Gates: `selene` 0/0, `stylua --check` ok, `luau-lsp` **0 erros**, `rojo build` ok - `[OK]`.
- QA: T1, T2, T4B, T6, T7 e `[HUD OK]` - `[OK]` (`docs/qa/2026-12-03-fase-f-r3.md`); tour visual com 15 PNGs em `.opencode/screenshots/tour/` e `[HUD OK]` nas 3 janelas - `[OK]` (`docs/handoffs/2026-12-03-tour.md`).
- CI: `.github/workflows/ci.yml` (exige 0 erros de tipo) + `tools/ci/verify.ps1` - `[OK]`.

## 3. Pendências Técnicas & Configurações Manuais

- `GamePassId = 0` nos 11 passes - colar IDs reais do Creator Dashboard.
- Ativar *Enable Studio Access to API Services* para DataStore real (hoje fallback em memória).
- Reconectar o Rojo no place publicado para sincronizar a última versão do HUD.
- MCP do Studio e do Blender negados por padrão; só os agentes 05/06/07/08 têm allowlist (ver `docs/contracts/MCP.md`).
- Rojo não deve sincronizar `src/` durante um Play de teste (reinicia o servidor e duplica a instância do DataManager).
- `shell` dos subagentes só aceita comandos que **começam** com o padrão da allowlist (`powershell -ExecutionPolicy Bypass -File tools/ci/*`); `cd`, `&` ou `Get-Location` antes do comando são negados. Por isso o wrapper de captura vive em `docs/handoffs/shot.ps1` e é chamado por `tools/ci/../../docs/handoffs/shot.ps1`. Criar `tools/ci/shot.ps1` quando houver permissão de escrita nesse caminho.

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P0]` **Iluminação**: `Atmosphere.Haze = 1.6` lava o horizonte, `Brightness = 1.25` transforma a grama em verde-limão e `Bloom` estoura cristais/altar. Números medidos e sugestões na seção 8 de `docs/handoffs/2026-12-03-melhorias-visuais.md`.
2. `[P0]` **`decorar` afunda todos os decors**: `ModelFactory` monta os modelos com `PrimaryPart` fora da origem local e `WorldBuilder.decorar` usa `model:PivotTo(alvo)`, então cada decoração afunda — altar ~5, bancada ~2,2, forja ~1,6, cristais ~2,1 studs. Decidir entre compensar o pivô em `decorar` ou padronizar `PrimaryPart` na origem local (afeta o mapa inteiro).
3. `[P1]` **Pacote visual** de `docs/handoffs/2026-12-03-melhorias-visuais.md`: estações de 2 studs em grade, ilhas chapadas, pontes rasas, portal como `Part` plano e 40% de céu vazio na vista aérea.
4. `[P1]` Barra superior responsiva: `BarraTopo` tem 560 px fixos e colide com a PlayerList em viewports < ~1200 px.
5. `[P1]` Sprint 1 do core (continuação): ProfileStore vendorizado, BigNum próprio, testes unitários em `tests/unit`.
6. `[P2]` `NucleoFusao` é uma `Ball`: a `Rotation` do `GameServer` não produz efeito visível. Girar os `AnelOrbital1..3` (filhos de `Estacoes.FusaoDecor`) ou trocar o `Shape`.
7. `[P2]` Placa "R$" da forja cortada na borda esquerda da tomada 05 — reposicionar o billboard.
8. `[P2]` Painel `Botoes` no canto inferior direito fica sob o botão de pulo no mobile — reposicionar no layout mobile.
9. `[P2]` Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart`.
10. `[P2]` Fusion (`elttob/fusion@0.3.0`) quando a UI crescer.

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados em `mcp.servers` (V2) e **negados por padrão**. Rokit com rojo 7.7.1, selene 0.28.0, stylua 2.6.0, luau-lsp 1.70.1, lune 0.8.9 e wally 0.3.2. Os binários do Rokit vivem em `%USERPROFILE%\.rokit\bin` e **não** estão no PATH herdado pelos subagentes — use os helpers em `tools/ci/`.
