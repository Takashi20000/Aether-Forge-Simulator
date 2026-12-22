---
id: painel-aether-forge
tipo: painel
dominio: home
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [PROJECT_STATE.md, DEVLOG.md, docs/vault/00_Home/000 - Home Aether Forge.md]
tags: [aether-forge, home, indice]
---

# 00 - Painel Aether Forge

Mapa de entrada do cofre. O jogo publicado esta na **versao 263** (Lotes 0–4 concluidos). O `src/client/ClientAnimationController.client.luau` segue intocado e qualquer publicacao exige aprovacao explicita.

## Estado e historico

- [[PROJECT_STATE|Estado do projeto]] — ultimas entregas, arquivos, validacoes e pendencias.
- [[DEVLOG|DEVLOG]] — historico cronologico de arquitetura, testes e correcoes.
- [[docs/qa/2026-12-21-lote-4-admin-polimento-final|Lote 4 — Admin, i18n e polimento final (v263)]] — PUBLICADO_V263; unico residual: `Loja > Moedas` aguardando Developer Products reais (`EM BREVE`).
- [[docs/qa/2026-12-21-lote-3-secundarios-rebirth-santuario-mobile|Lote 3 — menus secundarios, Rebirth, Santuario e safe zones mobile]].
- [[docs/qa/2026-12-21-lote-2-menus-principais|Lote 2 — Roleta, Pets/Fusao, Loja e Diario]].
- [[docs/qa/2026-12-20-lote-0-1-design-system-prompts|Lotes 0–1 — Design System, Ovos, pilha de topo e Meteoro]].
- [[docs/qa/2026-12-20-auditoria-completa-hud|Auditoria completa da HUD]] e [[docs/qa/2026-12-20-fechamento-v260|Fechamento v260]].
- [[docs/qa/MATRIZ_TESTES|Matriz de testes]] e [[docs/qa/TIPOS_BASELINE|Baseline de tipos]].

## Notas do cofre

- [[docs/vault/01 - Arquitetura e Sistemas|01 - Arquitetura e Sistemas]] — modulos de `src/client`, `src/server`, `src/shared` e fluxo de dados.
- [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]] — numeros reais de configs, formulas, roleta, boosts, missoes, diario e Game Passes.
- [[docs/vault/03 - Design System UI|03 - Design System UI]] — tema escuro, `UiTheme`, `UiIcons`, tipografia e safe zones mobile.
- [[docs/vault/04 - Roadmap e Modelos 3D|04 - Roadmap e Modelos 3D]] — proximos passos pos-v263 (Moedas, animacoes, SFX, modelos).
- [[docs/vault/05 - Pets e Mundo|05 - Pets e Mundo]] — ovos, especies, raridades, zonas, Meteoro e Santuario de Eter.

## Pipelines de ferramentas

- [[docs/tooling/pipeline-blender|Pipeline Blender]] — MCP `mcp-for-blender`, script headless, FBX/GLB, rig e animacao.
- [[docs/tooling/pipeline-figma|Pipeline Figma]] — MCP remoto, tokens para `UiTheme`, PNGs para `IconsConfig`.
- [[docs/tooling/pipeline-sfxmint|Pipeline SFXMint]] — 15 sons CC0 curados, download com chave e upload Roblox.
- [[docs/tooling/guia-obsidian|Guia do Obsidian]] — cofre, filtros e relacao com memory-graph/Graphify.

## Arquitetura e planejamento

- [[docs/ARCHITECTURE|Arquitetura (documento base)]] — parte e alvo; use os arquivos reais de `src/` como fonte da verdade.
- [[docs/ROADMAP|Roadmap]] — sprints e gates G0–G6.
- [[docs/gdd/GDD|GDD]] — visao geral do jogo.
- [[docs/balance/BALANCE|Balanceamento]] — notas de balanceamento.

## Regras rapidas

1. Todo `.luau` comeca com `--!strict`; comentarios curtos em portugues.
2. Numeros de economia vivem em `src/shared/GameConfig.luau`, `Economy.luau` e configs em `src/shared/config/`.
3. Gates antes de fechar: `tools/ci/verify.ps1` (`selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`) e `tools/verificar_handoff.ps1` (`HANDOFF OK`).
4. Publicar somente com aprovacao e nunca no mesmo commit de tooling.
5. Segredos (`.env`, chaves, tokens) nunca entram no repositorio nem em notas.
