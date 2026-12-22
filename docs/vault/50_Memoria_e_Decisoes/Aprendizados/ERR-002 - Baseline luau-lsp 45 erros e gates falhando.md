---
id: ERR-002
tipo: erro
dominio: ci
gravidade: alta
data: 2026-12-03
commit: 68d71e3
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/qa/TIPOS_BASELINE.md, docs/qa/2026-12-03-fase-f.md, tools/ci/verify.ps1, tools/ci/types.ps1, DEVLOG.md]
tags: [bug, decisao]
---

# ERR-002 - Baseline luau-lsp 45 erros e gates falhando

- **Domínio:** ci · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-03 · **Commit de referência:** `68d71e3` ("fix(tipos): zera 45 erros do luau-lsp e adiciona helpers de gate")
- **Versão de referência:** v263

## Sintoma

Na fundação da fábrica multi-agente, `luau-lsp analyze` reportava **45 erros** (`Hud.luau` 21, `GameServer.luau` 16, `Economy.luau` 8); `stylua --check` acusava **13 arquivos** fora do padrão e os gates não fechavam 5/5. Registro em `docs/qa/TIPOS_BASELINE.md`.

## Causa raiz

Tipagem frouxa acumulada desde os primeiros scripts (tabelas sem tipos, retornos ambíguos) e formatação divergente; os gates ainda não tinham um baseline zerado nem wrappers padronizados.

## Correção aplicada

- `68d71e3` zerou os 45 erros de `luau-lsp` e adicionou helpers de gate; `stylua src/` reformatou os 13 arquivos.
- `TIPOS_BASELINE.md` passou a registrar **ZERADO — 0 erros**; `tools/ci/types.ps1`, `lint.ps1`, `format.ps1` e `verify.ps1` padronizaram a execução.
- Gate final: `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`).

## Regra preventiva

Na próxima vez, trate tipos como gate zerado (0/0) e rode `tools/ci/verify.ps1` 5/5 antes de encerrar — não aceite baseline de erros como dívida.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Checklist Pre-Publish e Smoke Test]] · [[MOC - QA e Auditorias]] · [[Registro de Diretrizes e Principios]]
