---
id: WIN-015
tipo: acerto
dominio: ci
data: 2026-12-23
commit: f0ccae1
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/auditar_projeto.py, tests/run.luau, tests/economia.spec.luau, tests/harness.luau, docs/qa/auditoria_tecnica_pos_v263.md]
tags: [qa, decisao]
---

# WIN-015 - Auditoria automatica 8 checks e testes Lune no verify

- **Domínio:** ci · **Data:** 2026-12-23 · **Commit de referência:** `f0ccae1` (Fase 2 hardening/testes)
- **Versão de referência:** v263

## O que funcionou

`tools/auditar_projeto.py` (Python stdlib, somente leitura) passou a rodar **8 verificações** determinísticas: tipografia ≥12 px, 6 remotes declarados × referenciados, remotes órfãos, segredos/URLs pagas em arquivos rastreados, `PacotesMoeda` EM BREVE, manifesto SFX 6/15 sem URL assinada, `TODO/FIXME/HACK/print` em `src/` e JSONs de QA em `assets/blender_src/`. Em paralelo, `tests/harness.luau` + `tests/economia.spec.luau` + `tests/run.luau` (Lune 0.8.9) somaram **10 testes puros** (`OK: 10 testes passaram`) de economia, Rebirth, Roleta, Boost, catálogo e sanitização. Ambos rodam junto de `verify.ps1` (5/5) e `atualizar_vault.py --check`.

## Por que deu certo

São checagens baratas, repetíveis e sem Studio: transformam regras de segurança/economia/UI em gate objetivo e determinístico; os testes puros isolam fórmulas e bordas (NaN, ±infinito, teto, negativos, percentuais) sem depender de rede ou de DataStore.

## Quando repetir

Ao fechar cada rodada, rode `python tools/auditar_projeto.py`, `lune run tests/run.luau` e `tools/ci/verify.ps1`; sempre que uma regra virar recorrente, adicione um check em `auditar_projeto.py` ou um teste puro em `tests/` em vez de depender só de revisão manual.

## Referência

- `tools/auditar_projeto.py`, `tests/run.luau`, `docs/qa/auditoria_tecnica_pos_v263.md`, [[Auditoria Tecnica Pos-v263]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Checklist Pre-Publish e Smoke Test]] · [[MOC - QA e Auditorias]] · [[WIN-010 - Evidencia antes de pronto e publicacao como ato separado]]
