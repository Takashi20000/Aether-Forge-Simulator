---
id: ERR-003
tipo: erro
dominio: ci
gravidade: media
data: 2026-12-03
commit: 68d71e3
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/ci/types.ps1, tools/ci/lint.ps1, tools/ci/verify.ps1, tools/ci/format.ps1, tools/ci/rojo_resync.ps1, tools/ci/shot.ps1, docs/qa/gates.ps1, PROJECT_STATE.md]
tags: [bug, decisao]
---

# ERR-003 - Binários do Rokit fora do PATH de subagentes

- **Domínio:** ci · **Gravidade:** media · **Status:** resolvido
- **Data:** 2026-12-03 · **Commit de referência:** `68d71e3` (helpers de gate)
- **Versão de referência:** v263

## Sintoma

Em sessões de subagente (05–08), comandos de gate chamados diretamente (`rojo`, `selene`, `stylua`, `luau-lsp`) falhavam por não estarem no PATH do processo: os binários do Rokit ficam em `C:\Users\w\.rokit\bin`, fora do PATH padrão (registrado em `PROJECT_STATE.md` e no cabeçalho de `docs/qa/gates.ps1`).

## Causa raiz

O toolchain é instalado pelo Rokit em `%USERPROFILE%\.rokit\bin`, mas cada subagente/herança de processo não recebe esse diretório no PATH; chamadas diretas dependiam do ambiente do operador.

## Correção aplicada

- Wrappers em `tools/ci/` (`types.ps1`, `lint.ps1`, `verify.ps1`, `format.ps1`, `rojo_resync.ps1`, `shot.ps1`) prepõem `C:\Users\w\.rokit\bin` ao PATH e encapsulam os gates.
- `docs/qa/gates.ps1` repete o ajuste para o revisor QA (`$env:PATH = "C:\Users\w\.rokit\bin;$env:PATH"`).
- Resultado: `verify.ps1` 5/5 executado por qualquer agente; `rokit` 1.2.0 com `rojo 7.7.1`, `selene 0.28.0`, `stylua 2.6.0` e `luau-lsp 1.70.1`.

## Regra preventiva

Na próxima vez, rode gates pelos wrappers de `tools/ci/` (não chame `rojo`/`selene`/`luau-lsp` direto em subagente) para não depender do PATH do processo.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Checklist Pre-Publish e Smoke Test]] · [[ERR-002 - Baseline luau-lsp 45 erros e gates falhando]] · [[MOC - QA e Auditorias]]
