---
id: ERR-018
tipo: erro
dominio: git
gravidade: media
data: 2026-12-22
commit: bd70b37
status: mitigado
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [PROJECT_STATE.md, DEVLOG.md, .gitignore, tools/verificar_handoff.ps1]
tags: [bug, decisao]
---

# ERR-018 - Sessões concorrentes no Git e risco do git add cego

- **Domínio:** git · **Gravidade:** media · **Status:** mitigado (regra de stage escopado)
- **Data:** 2026-12-22 · **Commit de referência:** `bd70b37`
- **Versão de referência:** v263

## Sintoma

Durante a rodada `bd70b37` (recalibração de `PacotesMoeda`), o mesmo working tree já continha alterações de outra sessão concorrente (`tools/blender_pipeline/gerar_cristal_eter_instavel.py`, `.obsidian/graph.json`) e o diretório `?? assets/refs-ui/` sem rastreamento. Registrado no `PROJECT_STATE.md` e `DEVLOG.md` ("Fora do commit: ... alterações concorrentes de outra sessão"). Um `git add .` cego misturaria escopos, arquivos de outra sessão e possíveis binários/segredos no mesmo commit.

## Causa raiz

Múltiplas sessões/agentes operando simultaneamente no mesmo working tree do repositório, combinadas com o hábito de adicionar tudo com `git add .` sem revisar o índice.

## Correção aplicada

- **Stage escopado:** cada rodada adiciona apenas os arquivos que ela própria alterou (`git add <arquivos>`), revisa `git status` e `git diff --cached --name-only` antes do commit e deixa fora o que é de outra sessão.
- **Fora do Git:** `assets/refs-ui/`, `debug_screenshots/`, `assets/blender_src/` (binários), `assets/sfx/*.ogg|mp3|wav|flac`, logs, `.opencode/`, `.obsidian/workspace*.json` e clones externos permanecem ignorados e não entram no palco.
- **Registro explícito:** `PROJECT_STATE.md`/`DEVLOG.md` anotam o que ficou fora do commit e qual era a base (`bd70b37`, `b3cb48a`).
- **Commits pequenos e semânticos:** um escopo por commit, com push ao final.

## Regra preventiva

Na próxima vez, nunca use `git add .` cego em sessão concorrente; adicione arquivo por arquivo, revise `git status` e `git diff --cached --name-only` e deixe fora qualquer alteração de outra sessão ou artefato ignorado.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Registro de Diretrizes e Principios]] · [[001 - Context Router (Guia para Agentes)]] · [[Checklist Pre-Publish e Smoke Test]]
