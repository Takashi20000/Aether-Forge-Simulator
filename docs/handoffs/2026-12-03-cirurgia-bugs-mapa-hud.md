# Handoff — Cirurgia de bugs críticos, mapa determinístico e HUD legível

- **Data:** 2026-12-03
- **Agente:** `01-orquestrador` (delegou `04`, `06`, `07`, `08`)
- **Commit:** pendente

## Status

- [x] Concluído

## Objetivo

Corrigir dois bugs de economia/coleta, substituir o layout aleatório por um `Blueprint` determinístico, reconstruir as áreas com defeito geométrico e ampliar a tipografia do HUD sem trocar o tema.

## Arquivos alterados

- `src/shared/world/Blueprint.luau` — **novo**: fonte única de verdade do layout (47 pontos, `Conflitos()`/`Validar()`).
- `src/shared/ModelFactory.luau` — telhado da casa assentado em `y=8` + beiral, ponte com corrimão alto e `MuralhaInvisivel` de 26 studs, `cristalRei()`.
- `src/server/WorldBuilder.luau` — consome o `Blueprint`; praça de pedra + spawn invisível no centro; pavilhão de passes; obeliscos só na Z3; ilhotas flutuantes e ilhas externas removidas; Sala VIP simétrica com cúpula escalonada; placas ancoradas por bounding box.
- `src/server/GameServer.luau` — `comprarUpgrade` (desconta só o custo), `esconderCristal`/`mostrarCristal` (cluster inteiro).
- `src/client/Hud.luau` — `ajustarTexto` com `UITextSizeConstraint`; pílulas 16–26, botões 18–28, nível 18–30, XP 16–24, `Fechar` 16–22.
- `src/client/ui/CustomPromptController.luau` — prompt `[E]` 16–22 e balão 210×58.
- `docs/qa/2026-12-03-fase1-hotfix.md` — laudo dos dois hotfixes.

## Testes

| Gate | Resultado |
|---|---|
| `selene src/` | 0 erros / 0 warnings (rodado após cada rodada) |
| `stylua --check src/` | ok |
| `luau-lsp analyze` | 0 erros |
| `rojo build` | ok |
| `Blueprint.Validar()` | `[PLANTA OK]`, 47 pontos, nenhum par < 18 studs |
| Play — upgrade | `10.000→9.800`, `5.000.000→4.999.800`, `50→50` (recusa) |
| Play — cristal | `visíveis 8→0`, `Depleted=true`, prompt/luz off → volta em 14 s |
| Screenshot | `master_map_blueprint`, `fase5_z1`, `fase5_forja`, `fase5_vip`, `fase5_ponte`, `fase5_z3` |

## Decisões

- **Blueprint como fonte única.** `WorldBuilder` não tem mais coordenada de estação digitada: tudo vem de `Blueprint.Pontos`, e `Validar()` barra sobreposição antes do desenho.
- **Planta desenhada dentro do Studio**, lendo o próprio módulo (`require(ReplicatedStorage.Shared.world.Blueprint)`), em vez de `tools/gerar_mapa_blueprint.py`: nenhum agente tem Python no PATH e, desenhando do módulo, a imagem nunca divergge do que o jogo constrói.
- **Z2 com Forja em `x=-26` e Ovo em `x=+26`** (52 studs), em vez dos 28 pedidos: com 28 o pedestal do ovo entrava no anel de cristais.
- **Obeliscos só na Z3.** Em Z1/Z2 o anel de raio 58 caía dentro da Sala VIP (46,46) e do pavilhão de passes (-40,40).
- **Praça central com 30 de diâmetro**: 44 encostava na base da forja e engolia os cristais de raio 18.
- **`parteDoCristal` casa pelo nome do Model**: o `CristalReal` precisou ser renomeado no Model **e** na part, senão o prompt do VIP não conecta.
- **Meteoro**: `Highlight` removido (virava anel laranja), rocha de 7–9 studs com 5 lascas de basalto.

## Pendências

1. `[P0]` Publicar o place e revalidar o Output sem os 6 avisos de `rbxassetid://203785492` — `06`/`08`.
2. `[P0]` Preencher os 11 `GamePassId` e ativar *Studio Access to API Services* — humano.
3. `[P1]` `fase5_ponte` ainda depende de enquadramento manual (o portal fica no meio do vão); considerar mover `Portais[1]` para a boca da ponte.
4. `[P1]` Testes unitários de `Economy` em `tests/unit/` — `03`.
5. `[P2]` Brilho da `cristalRei` em Neon ainda satura em telas HDR; avaliar `Material.Glass` com `Reflectance` baixo.

## Riscos

- **Rojo dessincronizado** faz o QA testar código velho: sempre confirmar um símbolo novo (`comprarUpgrade`) antes de concluir um teste.
- **Mochila cheia** bloqueia `Extrair` e gera falso-negativo no teste do cristal: semear `Fragmentos = 0`.
- **`shot.ps1`** só funciona via `tools/ci/../../docs/handoffs/shot.ps1` e com a aba **Client** ativa; a HUD monta ~4 s depois do Play.
