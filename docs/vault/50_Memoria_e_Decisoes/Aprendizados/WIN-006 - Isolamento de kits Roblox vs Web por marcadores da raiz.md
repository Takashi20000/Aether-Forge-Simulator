---
id: WIN-006
tipo: acerto
dominio: agentes
data: 2026-12-22
commit: c68cc48
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [C:/Users/w/.config/opencode/AGENTS.md, C:/Users/w/.config/opencode/KIT_ROBLOX.md, C:/Users/w/.config/opencode/KIT_WEB.md, docs/vault/50_Memoria_e_Decisoes/ADR-009 - Isolamento de Kits (Roblox vs Web).md]
tags: [decisao]
---

# WIN-006 - Isolamento de kits (Roblox vs Web) por marcadores da raiz

- **Domínio:** agentes · **Data:** 2026-12-22 · **Commit de referência:** `c68cc48` (formalizado em ADR-009)
- **Versão de referência:** v263

## O que funcionou

Antes de agir, a raiz é inspecionada: marcadores **Roblox** (`default.project.json`, `*.project.json`, `.luau`, `src/ServerScriptService`, `src/ReplicatedStorage`, `src/StarterPlayer`) x **Web** (`package.json`, `index.html`, `*.html`, `vite.config.*`, `next.config.*`, `src/*.tsx|jsx|css`). Apenas o kit correspondente é carregado (`KIT_ROBLOX.md` ou `KIT_WEB.md` com suas skills); se os dois conjuntos existirem, escolhe-se pelo pedido explícito e, se ambíguo, pergunta-se antes de carregar qualquer kit.

## Por que deu certo

Evita carregar skills/gates do tipo errado (ex.: Vite/SEO em projeto Roblox, ou Rojo/selene em projeto Web), reduz o custo de contexto e mantém a decisão declarada e auditável (ADR-009).

## Quando repetir

Repita no início de toda sessão: declare o kit ativo pelos marcadores da raiz e nunca carregue o kit oposto.

## Referência

- [[ADR-009 - Isolamento de Kits (Roblox vs Web)]], `C:\Users\w\.config\opencode\AGENTS.md`, `KIT_ROBLOX.md`, `KIT_WEB.md`.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[001 - Context Router (Guia para Agentes)]] · [[Registro de Diretrizes e Principios]] · [[MOC - Memoria e ADRs]]
