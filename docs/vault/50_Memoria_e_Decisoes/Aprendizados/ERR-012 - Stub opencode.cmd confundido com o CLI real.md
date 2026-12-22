---
id: ERR-012
tipo: erro
dominio: agentes
gravidade: media
data: 2026-12-22
commit: c68cc48
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [DEVLOG.md, PROJECT_STATE.md, docs/tooling/pipeline-figma.md, AGENTS.md, CLAUDE.md]
tags: [bug]
---

# ERR-012 - Stub opencode.cmd confundido com o CLI real

- **Domínio:** agentes · **Gravidade:** media · **Status:** resolvido
- **Data:** 2026-12-22 · **Commit de referência:** `c68cc48`
- **Versão de referência:** v263

## Sintoma

`where opencode` apontava para `C:\Users\w\AppData\Local\opencode-infinite\bin\opencode.cmd`, tratado como CLI do OpenCode; comandos de MCP (`mcp list`/`mcp auth`) não funcionavam e levavam à conclusão errada de que os MCPs haviam caído. Além disso, `claude mcp list` mostrava `figma Needs authentication` mesmo com o OpenCode conectado.

## Causa raiz

O `opencode.cmd` é apenas um **stub do launcher** `opencodeinf`, não o CLI real do OpenCode Desktop; e cada cliente (OpenCode x Claude Code) guarda seu próprio OAuth de MCP.

## Correção aplicada

- CLI real: `C:\Users\w\AppData\Local\Programs\ai.opencode.desktop\resources\opencode-cli.exe` (**opencode v2.62.7**), que suporta `mcp list`/`mcp auth` e respondeu `figma connected`, `blender connected` e `sfxmint connected`.
- Registrado em `AGENTS.md` §8, `CLAUDE.md`, `docs/tooling/pipeline-figma.md`, [[Registro de Diretrizes e Principios]] e no memory-graph; no Claude Code o Figma pede OAuth via `/mcp` → `figma` → Authenticate.

## Regra preventiva

Na próxima vez, valide MCPs/CLI pelo `opencode-cli.exe` (não pelo stub `opencode.cmd`) e teste no cliente certo (OAuth separado).

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Registro de Diretrizes e Principios]] · [[Pipeline Figma para Luau]] · [[001 - Context Router (Guia para Agentes)]]
