---
id: ERR-019
tipo: erro
dominio: agentes
gravidade: media
data: 2026-12-22
commit: 7297ab8
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [.obsidian/app.json, tools/atualizar_vault.py, docs/tooling/guia-obsidian.md, PROJECT_STATE.md, DEVLOG.md]
tags: [bug, ui]
---

# ERR-019 - Spellcheck em inglês e marcadores AUTO visíveis no Obsidian

- **Domínio:** agentes · **Gravidade:** media · **Status:** resolvido (vault v2.1)
- **Data:** 2026-12-22 · **Commit de referência:** `7297ab8` (vault v2.1)
- **Versão de referência:** v263

## Sintoma

No cofre Obsidian, o corretor ortográfico em inglês sublinhava quase todas as palavras em português (notas sem acentuação PT-BR), e os marcadores `<!-- AUTO:START --> … <!-- AUTO:END -->` dos blocos gerados apareciam como texto visível na leitura, sujando a Home e as notas.

## Causa raiz

`.obsidian/app.json` mantinha `spellcheck` no padrão (inglês) e o motor da vault usava comentários HTML, que o Obsidian renderiza como texto; além disso, os acentos foram removidos das notas na primeira versão para evitar problemas de codificação.

## Correção aplicada

- `.obsidian/app.json`: `spellcheck=false` e `userIgnoreFilters` para estado/ruído.
- `tools/atualizar_vault.py`: todos os 8 blocos migrados para `%% AUTO:START %%` / `%% AUTO:END %%` (comentários ocultos no Obsidian); marcadores legados `<!-- AUTO:START -->`/`<!-- AUTO:END -->` passaram a ser rejeitados pelo `--check` e o `spellcheck=false` é validado.
- Acentuação PT-BR aplicada em todas as notas (corpo, templates e geradores), preservando nomes de arquivo e alvos de wikilinks e adicionando `aliases` YAML para busca.
- Validado com `python tools/atualizar_vault.py --check` e prints reais do cofre (`debug_screenshots/tooling/obsidian_vault_home_v2.png`).

## Regra preventiva

Na próxima vez, use `%% AUTO:START/END %%` (nunca `<!-- AUTO -->` visível) e mantenha `spellcheck=false` validado pelo `--check`.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[002 - Glossario e Convencoes]] · [[docs/tooling/guia-obsidian|Guia do Obsidian]] · [[Registro de Diretrizes e Principios]]
