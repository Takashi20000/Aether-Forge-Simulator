---
id: WIN-010
tipo: acerto
dominio: ci
data: 2026-12-22
commit: b3cb48a
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/ci/verify.ps1, tools/verificar_handoff.ps1, tools/atualizar_vault.py, tools/publicar_roblox.py, PROJECT_STATE.md, DEVLOG.md, docs/vault/60_QA_e_Auditorias/Checklist Pre-Publish e Smoke Test.md]
tags: [qa, decisao]
---

# WIN-010 - Evidencia antes de pronto e publicacao como ato separado

- **Domínio:** ci · **Data:** 2026-12-22 (política consolidada; gates desde `68d71e3`) · **Commit de referência:** `b3cb48a`
- **Versão de referência:** v263

## O que funcionou

Toda entrega passou a exigir evidência antes de declarar pronto: `tools/ci/verify.ps1` **5/5** (`rojo sourcemap`, `selene 0/0`, `stylua`, `luau-lsp 0/0`, `rojo build`), `tools/verificar_handoff.ps1` **`HANDOFF OK`**, `python tools/atualizar_vault.py --check` verde, Play via MCP com `MessageError = 0` (avisos esperados de DataStore local) e prints 16:9. No ciclo pós-v263, publicar tornou-se ato separado e explícito: a v263 (`3cce5c0`) permaneceu congelada e nenhum publish foi executado nas rodadas locais (`bd70b37`, `b3cb48a` e esta), mesmo com `validate` 5/5.

## Por que deu certo

Critérios verificáveis (gates, Output, prints, `--check`) eliminam "achismo" antes do pronto; separar entrega de publish evita colocar no ar mudança sem QA ou sem aprovação e mantém repositório e jogo com versões rastreáveis (registro de base/status `..._NAO_PUBLICADO`).

## Quando repetir

Repita em toda entrega: rode gates/checklist e colete evidência antes de dizer pronto; só execute `tools/publicar_roblox.py` como ato final, com aprovação explícita e após commit.

## Referência

- [[ADR-011 - Publicacao Manual Controlada]], [[Checklist Pre-Publish e Smoke Test]], `tools/ci/verify.ps1`, `tools/verificar_handoff.ps1`, `PROJECT_STATE.md`.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-002 - Baseline luau-lsp 45 erros e gates falhando]] · [[Registro de Diretrizes e Principios]] · [[MOC - QA e Auditorias]]
