---
id: home-aether-forge
tipo: painel
dominio: home
status: ativo
versao_ref: v264
atualizado_em: 2026-12-23
arquivos_fonte: [PROJECT_STATE.md, DEVLOG.md, src/shared/GameConfig.luau, assets/sfx/manifesto_sfx.json, docs/GUIA_AUTOMATION.md]
tags: [home, indice, aether-forge]
aliases: ["Home Aether Forge", "Início — Aether Forge"]
cssclasses: [lf-home, vault-hub, aether-dashboard]
---

# 000 - Home Aether Forge

> [!aether-route] Painel de comando · v264 (5d2da70) publicada em 23/12/2026 · branch `feat/mega-refino-v265` pronta (sem publish) · vault v4.4 / Obsidian v4.4 local

## Status Atual

%% AUTO:START %%
> [!aether-status] Resumo da rodada
> - **Versão publicada de referência:** v264 (`5d2da70`) — publicada em 23/12/2026
> - **Vault:** 136 notas · 4 canvas · 7 templates · 12 ADRs · 31 ERR · 22 WIN
> - **Módulos Luau (`server`/`client`/`shared`):** 12/24/25
> - **SFX SFXMint:** 10/15 prontos · 5/15 faltando (reset 00:00 UTC / 21:00 BRT)
> - **Áudio (ADR-006):** `PlaybackSpeed` 0.92–1.08 em `hit`/`footstep`/`pickup`, cooldown por evento e teto de vozes
> - **Gates da rodada:** `verify.ps1` 5/5 · `verificar_handoff.ps1` HANDOFF OK · `atualizar_vault.py --check` OK
%% AUTO:END %%

## Acesso Rápido

> [!aether-route] Rotas por tarefa (leia 1–2 notas + fontes reais, nunca a vault inteira)
> - [[001 - Context Router (Guia para Agentes)|Context Router]] — tabela completa de rotas por tarefa para agentes.
> - [[002 - Glossario e Convencoes|Glossário e Convenções]] — vocabulário do jogo, Luau `--strict`, gates e política de áudio.
> - [[MOC - Arquitetura|MOC — Arquitetura]] — servidor, cliente, shared, remotes, DataStore e segurança.
> - [[MOC - Sistemas de Gameplay|MOC — Sistemas de Gameplay]] — mineração, mochila, pets, ovos, fusão, diário, roleta, poções, runas, códigos, presentes, rebirth, Éter/Meteoro, loja e ADM.
> - [[MOC - UI e UX|MOC — UI e UX]] — design system, telas, safe zones e Figma.
> - [[MOC - Arte 3D e Audio|MOC — Arte 3D & Áudio]] — pipeline Blender + híbrido Meshy + 15 skills core, catálogo 3D, SFXMint e animações.
> - [[MOC - Memoria e ADRs|MOC — Memória e ADRs]] — ADR-001 a ADR-012, história, lições ERR/WIN e templates.
> - [[MOC - QA e Auditorias|MOC — QA e Auditorias]] — auditoria Mega Refino v265, auditoria HUD, auditoria técnica pós-v263, checklist pré-publish e smoke test.
> - [[MOC - Roadmap|MOC — Roadmap]] — próximos ciclos pós-v263 e backlog.

## História e Aprendizados

> [!aether-historia] Memória histórica, diretrizes e aprendizados (grade 2×2)
> - [[Linha do Tempo Completa do Projeto|Linha do Tempo Completa]] — eras 0–6, commits `82e919d`…`b3cb48a` e lacunas.
> - [[Licoes Aprendidas e Bugs Resolvidos|Lições (ERR/WIN)]] — índice por 10 domínios (27 ERR + 20 WIN); consulte com `--licoes <dominio>`.
> - [[Registro de Diretrizes e Principios|Registro de Diretrizes]] — o que vale hoje x o que foi substituído.
> - [[Absorcao do Cofre Legado e Relatorios|Absorção do Cofre Legado]] — mapa de `vault/`, notas legadas e `docs/qa/`.

## Canvas Visuais

> [!aether-route] Mapas visuais e templates
> - [[docs/vault/99_Canvas/Arquitetura Aether Forge.canvas|Canvas — Arquitetura Aether Forge]]
> - [[docs/vault/99_Canvas/Loop de Gameplay.canvas|Canvas — Loop de Gameplay]]
> - [[docs/vault/99_Canvas/Ecossistema de Agentes e Ferramentas.canvas|Canvas — Ecossistema de Agentes e Ferramentas]]
> - [[docs/vault/99_Canvas/Linha do Tempo e Licoes.canvas|Canvas — Linha do Tempo e Lições]]
> - Templates: [[Template - Sistema]], [[Template - ADR]], [[Template - Asset 3D]], [[Template - Bug Post-Mortem]], [[Template - Aprendizado (ERR e WIN)]], [[Template - Lote QA]], [[Template - Novo Pet]].

## Trava Ativa

> [!aether-trava] 3 travas + 2 regras (v264 publicada em 23/12/2026; sem publish sem aprovação)
> - **Trava 1 · Controller congelado (ADR-003):** não tocar em `src/client/ClientAnimationController.client.luau` sem animações reais aprovadas — [[ADR-003 - Trava em ClientAnimationController|ADR-003]].
> - **Trava 2 · Publicação manual (ADR-011):** a v264 (`5d2da70`) é a versão publicada atual (substitui a v263 `3cce5c0`); nenhum publish sem aprovação explícita — novos ajustes aguardam o próximo publish controlado — [[ADR-011 - Publicacao Manual Controlada|ADR-011]].
> - **Trava 3 · Áudio e IDs reais (ADR-006):** zero sons irritantes; `PlaybackSpeed` aleatório entre **0.92 e 1.08** em todo `hit`, `footstep` e `pickup`, cooldown por evento e teto de vozes; SFXMint 3 downloads/dia (reset 00:00 UTC / 21:00 BRT, tarefa `AetherForge-SFXMint-Daily` às 21:05) e nunca inventar `rbxassetid://` — [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)|ADR-006]].
> - **Regra 1 · Contexto sob demanda (ADR-004):** roteie pelo [[001 - Context Router (Guia para Agentes)|Context Router]], rode `python tools/atualizar_vault.py --licoes <dominio>` antes da tarefa e `--resumo-agente` (< 560 tokens) — [[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)|ADR-004]].
> - **Regra 2 · Segredos e Git:** nunca commitar `.env`, chaves, tokens, `.bak`, `workspace*.json`, logs ou binários; commits com stage escopado, revisão de `git diff --cached` e nunca `git add .` — [[ERR-018 - Sessoes concorrentes no Git e risco do git add cego|ERR-018]].

## Notas Legadas Preservadas

> [!aether-rule] Histórico (status: histórico)
> Os seis arquivos da raiz de `docs/vault/` foram preservados, marcados com `status: historico` e agrupados em cinza no grafo (`tag:#historico`). Use a Home e os MOCs acima como rota principal; o mapa de absorção está em [[Absorcao do Cofre Legado e Relatorios|Absorção do Cofre Legado]].
> - [[docs/vault/00 - Painel Aether Forge|00 - Painel Aether Forge]]
> - [[docs/vault/01 - Arquitetura e Sistemas|01 - Arquitetura e Sistemas]]
> - [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]]
> - [[docs/vault/03 - Design System UI|03 - Design System UI]]
> - [[docs/vault/04 - Roadmap e Modelos 3D|04 - Roadmap e Modelos 3D]]
> - [[docs/vault/05 - Pets e Mundo|05 - Pets e Mundo]]

## Biblioteca Externa e Guias

> [!aether-route] Fora do repositório e automação
> - [[Indice LihFolk Vault V2 (59 Secoes)|Índice LihFolk Vault V2 (59 Seções)]] — clone em `C:\Projetos\_referencias\lihfolk-v2-vault` (CC BY 4.0); nenhuma nota copiada.
> - [[Indice Blender Skills (Core + Catalogo)|Índice Blender Skills (Core + Catálogo)]] — clone em `C:\Projetos\_referencias\blender-skills` (MIT); 15 skills core espelhadas localmente em `.opencode/skills/` (ignorado).
> - [[docs/GUIA_AUTOMATION|Guia de Automação (OpenCode)]] — como criar, listar, pausar e agendar automações neste projeto.
> - [[docs/vault/80_Biblioteca_Externa/Referencia Second Brain e LLM Wiki|Referência — Second Brain, LLM Wiki e Crew]] — veredito 3/3: skill `llm-wiki`, `raw/` imutável, `--analise-grafo`, Crew (`tools/crew.py`) e escrita SHA-256 (`--dry-run`, rollback).
> - [[docs/vault/95_Fontes_Brutas/README|Fontes Brutas (raw)]] — camada raw imutável (IA lê, nunca edita nem apaga).
> - [[docs/vault/50_Memoria_e_Decisoes/Crew/README|Crew — Logbook Compartilhado]] — registro de 1 linha ao fechar rodada e leitura de outros agentes ao abrir sessão.
