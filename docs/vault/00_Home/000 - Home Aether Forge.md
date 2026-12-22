---
id: home-aether-forge
tipo: painel
dominio: home
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [PROJECT_STATE.md, DEVLOG.md, src/shared/GameConfig.luau, assets/sfx/manifesto_sfx.json]
tags: [home, indice, aether-forge]
cssclasses: [lf-home, vault-hub, aether-dashboard]
---

# 000 - Home Aether Forge

Painel principal do cofre Obsidian do **Aether Forge Simulator**. A versao publicada de referencia e a **v263** (`3cce5c0`); esta rodada e apenas documentacao/tooling e **nao publicou nada**.

## Estado automatico

<!-- AUTO:START -->
**Dashboard automatico** (fonte: `src/`, `assets/sfx/manifesto_sfx.json`, `docs/vault/`)

| Indicador | Valor |
|---|---:|
| Versao publicada de referencia | v263 (`3cce5c0`) |
| Notas na vault | 65 |
| Canvas | 3 |
| Templates | 6 |
| ADRs | 6 |
| Modulos Luau (`server`/`client`/`shared`) | 10/22/16 |
| SFX SFXMint prontos | 3/15 |
| SFX faltando (reset 00:00 UTC / 21:00 BRT) | 12/15 |
| Audio policy (ADR-006) | pitch 0.92-1.08 em hit/footstep/pickup |
<!-- AUTO:END -->

## Comece aqui

- [[001 - Context Router (Guia para Agentes)]] — roteamento por tarefa: leia 1–2 notas + fontes reais, nunca a vault inteira.
- [[002 - Glossario e Convencoes]] — vocabulario do jogo, Luau `--!strict`, gates e politica de audio.
- [[docs/vault/00 - Painel Aether Forge|00 - Painel Aether Forge (nota legada preservada)]] — painel anterior mantido por compatibilidade.

## MOCs (mapas de conteudo)

- [[MOC - Arquitetura]] — servidor, cliente, shared, remotes, DataStore e seguranca.
- [[MOC - Sistemas de Gameplay]] — mineracao, mochila, pets, ovos, fusao, diario, roleta, pocoes, runas, codigos, presentes, rebirth, Eter/Meteoro, loja e ADM.
- [[MOC - UI e UX]] — design system, telas, safe zones e Figma.
- [[MOC - Arte 3D e Audio]] — pipeline Blender + skills core, catalogo 3D, SFXMint e animacoes.
- [[MOC - Memoria e ADRs]] — ADR-001 a ADR-006, licoes e historico de releases.
- [[MOC - QA e Auditorias]] — auditoria HUD, checklist pre-publish e smoke test.
- [[MOC - Roadmap]] — proximos ciclos pos-v263 e backlog.

## Canvas e templates

- [[docs/vault/99_Canvas/Arquitetura Aether Forge.canvas|Canvas — Arquitetura Aether Forge]]
- [[docs/vault/99_Canvas/Loop de Gameplay.canvas|Canvas — Loop de Gameplay]]
- [[docs/vault/99_Canvas/Ecossistema de Agentes e Ferramentas.canvas|Canvas — Ecossistema de Agentes e Ferramentas]]
- Templates: [[Template - Sistema]], [[Template - ADR]], [[Template - Asset 3D]], [[Template - Bug Post-Mortem]], [[Template - Lote QA]], [[Template - Novo Pet]].

## Notas legadas preservadas (raiz de docs/vault)

- [[docs/vault/00 - Painel Aether Forge|00 - Painel Aether Forge]]
- [[docs/vault/01 - Arquitetura e Sistemas|01 - Arquitetura e Sistemas]]
- [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]]
- [[docs/vault/03 - Design System UI|03 - Design System UI]]
- [[docs/vault/04 - Roadmap e Modelos 3D|04 - Roadmap e Modelos 3D]]
- [[docs/vault/05 - Pets e Mundo|05 - Pets e Mundo]]

## Biblioteca externa (fora do repositorio)

- [[Indice LihFolk Vault V2 (59 Secoes)]] — clone em `C:\Projetos\_referencias\lihfolk-v2-vault` (CC BY 4.0); nenhuma nota copiada.
- [[Indice Blender Skills (Core + Catalogo)]] — clone em `C:\Projetos\_referencias\blender-skills` (MIT); 15 skills core espelhadas localmente em `.opencode/skills/` (ignorado).

## Regras inviolaveis

1. **v263 congelada:** nao tocar `src/client/ClientAnimationController.client.luau` sem animacoes reais aprovadas; nao publicar sem aprovacao explicita.
2. **Audio (ADR-006):** zero sons irritantes; `PlaybackSpeed` aleatorio entre **0.92 e 1.08** em todo `hit`, `footstep` e `pickup`; respeitar cooldown/limite de vozes. Ver [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]].
3. **SFXMint:** 3 downloads/dia (reset 00:00 UTC / 21:00 BRT); automacao Windows `AetherForge-SFXMint-Daily` as 21:05; nunca inventar `rbxassetid://`.
4. **Contexto sob demanda:** use [[001 - Context Router (Guia para Agentes)]] e `python tools/atualizar_vault.py --resumo-agente`; nunca leia a vault inteira ([[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)]]).
5. **Segredos:** nunca commitar `.env`, chaves, tokens, `.bak`, `workspace*.json`, logs ou binarios.
