---
name: QA Gates
description: Matriz de testes, gates G0–G6, leitura de Output, screenshots e definição de pronto
---

# QA Gates

Use este skill antes de declarar qualquer entrega concluída.

## Gates

| Gate | Critério | Comando |
|---|---|---|
| **G0 — Estático** | `selene` 0/0, `stylua --check` OK | `selene src/` · `stylua --check src/` |
| **G1 — Tipos/Testes** | `luau-lsp` ≤ baseline (45 até a Sprint 1, depois 0), testes unitários verdes | `luau-lsp analyze --sourcemap=sourcemap.json --definitions=tools/ci/globalTypes.d.luau src/` · `lune run tests/unit` |
| **G2 — Runtime** | Play sem erro de módulo, RemoteEvents sem erro, save/load OK | `start_stop_play` + `get_console_output` |
| **G3 — Performance** | FPS mobile ≥ 30, sem vazamento de conexões, heartbeat estável | F9 / `Stats` no Play |
| **G4 — Dados** | session lock, migração, fallback de API Services, sem dupe | teste de compra dupla e reconexão |
| **G5 — Assets** | tri budget, escala, colisão, moderação | laudo do `05-modelador-blender` |
| **G6 — Visual** | HUD sem sobreposição, legibilidade, screenshot antes/depois | auditoria `[HUD OK]` |

## Build e sync

```powershell
rojo build default.project.json -o build.rbxlx
rojo sourcemap default.project.json -o sourcemap.json
```

`sourcemap.json` e `build.rbxlx` não são versionados.

## Matriz de testes do jogo

| ID | Teste | Esperado |
|---|---|---|
| 1 | Extrair cristal por clique e por prompt | carga sobe, cristal regenera |
| 2 | Vender na forja | ouro sobe, carga zera, XP aplicado |
| 3 | Comprar 3 ovos iguais e fundir | 3 → 1 do estágio seguinte |
| 4 | Comprar gear e evoluir | poder/cooldown mudam, ouro debita |
| 4B | Comprar upgrade de mochila/velocidade | capacidade/velocidade mudam |
| 5 | Rebirth no nível 8 com 25k | rebirth +1, bônus aplicado, progresso resetado |
| 6 | Resgatar código válido e repetido | primeira vez credita, segunda recusa |
| 7 | Meteoro | anúncio, recompensa, sem duplicar |
| 8 | Game Pass | `MestreForja` libera "Vender Agora" |
| 9 | Morte/queda | respawn no spawn, sem perder dados |
| 10 | Mobile 1280×720 | `[HUD OK]`, botões ≥ 44 px |

## Leitura de Output

- Erro de módulo, `attempt to index nil`, RemoteEvent sem handler = **reprova**.
- `StudioAccessToApisNotAllowed` é aviso esperado em Studio sem API Services.
- `DataStore` em memória: registrar no laudo, não reprovar.
- Todo teste imprime `[TESTE OK] <nome>` ou `[TESTE FALHOU] <nome> :: <motivo>`.

## Laudo

Salve em `docs/qa/<AAAA-MM-DD>-<tarefa>.md`:

```markdown
# QA — <tarefa>
- Data: <data>
- Commit: <hash>
- Gates: selene 0/0 · stylua ok · luau-lsp 0 · rojo ok
- Runtime: <erros | nenhum>
- HUD: [HUD OK] | [HUD ERRO] <elemento>
- Screenshot: <caminho>
- Veredito: APROVADO | REPROVADO
- Pendências: <lista>
```

## Definição de pronto

Lint 0/0 · tipos ≤ baseline (`docs/qa/TIPOS_BASELINE.md`) · build OK · Play sem erros · screenshot anexado · budget de performance respeitado · contratos e `PROJECT_STATE.md` atualizados.
