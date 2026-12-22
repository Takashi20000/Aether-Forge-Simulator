---
id: WIN-011
tipo: acerto
dominio: agentes
data: 2026-12-22
commit: b3cb48a
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [AGENTS.md, CLAUDE.md, PROJECT_STATE.md, DEVLOG.md, tools/verificar_handoff.ps1]
tags: [decisao]
---

# WIN-011 - Ritual de continuidade entre sessoes

- **Domínio:** agentes · **Data:** 2026-12-22 · **Commit de referência:** `b3cb48a`
- **Versão de referência:** v263

## O que funcionou

O ritual de continuidade fechou o ciclo entre agentes: ao iniciar, ler `AGENTS.md` + `PROJECT_STATE.md` e rodar `git status`/`git log -n 3 --oneline`; ao finalizar, atualizar o topo de `PROJECT_STATE.md` (status `..._ENTREGUE_NAO_PUBLICADO`, arquivos, validação, próximos passos) e `DEVLOG.md`, rodar `tools/verificar_handoff.ps1` (`HANDOFF OK`), revisar `git status`/`git diff --cached --name-only`, fazer commit semântico e push, deixando a working tree limpa (fora arquivos ignorados).

## Por que deu certo

Cada sessão seguinte encontra estado real, decisões, arquivos e próximos passos sem arqueologia no histórico; status explícitos distinguem entrega local de release e a checagem de handoff/indexação evita arquivos faltando ou quebrando o gate.

## Quando repetir

Repita no início e no fim de toda sessão: leia estado + Git, registre em `PROJECT_STATE.md`/`DEVLOG.md`, rode handoff e deixe a árvore limpa.

## Referência

- `AGENTS.md` §4/§5, `PROJECT_STATE.md`, `DEVLOG.md`, `tools/verificar_handoff.ps1`, [[Registro de Diretrizes e Principios]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[001 - Context Router (Guia para Agentes)]] · [[ERR-018 - Sessoes concorrentes no Git e risco do git add cego]] · [[MOC - Memoria e ADRs]]
