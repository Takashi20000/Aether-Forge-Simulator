---
id: home-aether-forge
tipo: painel
dominio: home
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [PROJECT_STATE.md, DEVLOG.md, src/shared/GameConfig.luau, assets/sfx/manifesto_sfx.json, docs/GUIA_AUTOMATION.md]
tags: [home, indice, aether-forge]
aliases: ["Home Aether Forge", "Início — Aether Forge"]
cssclasses: [lf-home, vault-hub, aether-dashboard]
---

# 000 - Home Aether Forge

> [!aether-route] Painel de comando do Aether Forge Simulator
> Versão publicada de referência: **v263** (`3cce5c0`), congelada. Esta rodada é local (vault v2.3 — história completa, diretrizes, ERR/WIN e `--licoes`; sem publish) e **não publicou nada**.

## Status Atual

%% AUTO:START %%
> [!aether-status] Resumo da rodada
> - **Versão publicada de referência:** v263 (`3cce5c0`) — congelada, sem publish nesta rodada
> - **Vault:** 107 notas · 4 canvas · 7 templates · 12 ADRs · 20 ERR · 11 WIN
> - **Módulos Luau (`server`/`client`/`shared`):** 10/23/17
> - **SFX SFXMint:** 3/15 prontos · 12/15 faltando (reset 00:00 UTC / 21:00 BRT)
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
> - [[MOC - Arte 3D e Audio|MOC — Arte 3D & Áudio]] — pipeline Blender + 15 skills core, catálogo 3D, SFXMint e animações.
> - [[MOC - Memoria e ADRs|MOC — Memória e ADRs]] — ADR-001 a ADR-012, história, lições ERR/WIN e templates.
> - [[MOC - QA e Auditorias|MOC — QA e Auditorias]] — auditoria HUD, checklist pré-publish e smoke test.
> - [[MOC - Roadmap|MOC — Roadmap]] — próximos ciclos pós-v263 e backlog.
> - [[Linha do Tempo Completa do Projeto|Linha do Tempo Completa]] — eras 0–6, commits `82e919d`…`b3cb48a` e lacunas.
> - [[Licoes Aprendidas e Bugs Resolvidos|Lições (ERR/WIN)]] — índice por 10 domínios (20 ERR + 11 WIN); consulte com `--licoes <dominio>`.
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

> [!aether-rule] ClientAnimationController congelado (ADR-003)
> - **Não tocar** em `src/client/ClientAnimationController.client.luau` sem animações reais aprovadas ([[ADR-003 - Trava em ClientAnimationController|ADR-003]]).
> - **Sem publish** sem aprovação explícita: a v263 (`3cce5c0`) permanece publicada; melhorias de código das rodadas pós-v263 aguardam o próximo publish controlado ([[ADR-011 - Publicacao Manual Controlada|ADR-011]]).
> - **Áudio (ADR-006):** zero sons irritantes; `PlaybackSpeed` aleatório entre **0.92 e 1.08** em todo `hit`, `footstep` e `pickup`, com cooldown por evento e teto de vozes ([[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)|ADR-006]]).
> - **SFXMint:** 3 downloads/dia (reset 00:00 UTC / 21:00 BRT); automação Windows `AetherForge-SFXMint-Daily` às 21:05; nunca inventar `rbxassetid://`.
> - **Contexto sob demanda:** use o [[001 - Context Router (Guia para Agentes)|Context Router]] e `python tools/atualizar_vault.py --resumo-agente` ([[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)|ADR-004]]); antes de tarefa em um domínio rode `python tools/atualizar_vault.py --licoes <dominio>`.
> - **Segredos:** nunca commitar `.env`, chaves, tokens, `.bak`, `workspace*.json`, logs ou binários; commits com stage escopado (sessões concorrentes).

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
