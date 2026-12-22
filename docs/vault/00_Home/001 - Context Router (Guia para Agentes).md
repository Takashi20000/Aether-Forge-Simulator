---
id: context-router
tipo: guia
dominio: home
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/atualizar_vault.py, AGENTS.md, CLAUDE.md, docs/tooling/guia-obsidian.md]
tags: [home, guia, indice]
---

# 001 - Context Router (Guia para Agentes)

Regra de ouro: **nunca leia a vault inteira**. Rode `python tools/atualizar_vault.py --resumo-agente` (mapa compacto, < 600 tokens) ou use a tabela abaixo e abra apenas 1–2 notas + os arquivos-fonte indicados. [[000 - Home Aether Forge]] · [[002 - Glossario e Convencoes]].

## Tabela de rotas por tarefa

| Qual e a tarefa? | Leia 1–2 notas | Fontes reais no repositorio |
|---|---|---|
| Arquitetura, modulos, remotes | [[MOC - Arquitetura]], [[Contratos de Rede (Remotes)]] | `src/server/GameServer.luau`, `src/server/MonetizationServer.luau`, `docs/contracts/RemoteEvents.md` |
| Persistencia / DataStore / save | [[DataStore e Persistencia]] | `src/server/DataManager.luau`, `src/server/core/AdminService.luau`, `docs/contracts/DataSchema.md` |
| Anti-exploit / validacao | [[Seguranca e Anti-Exploit]] | `src/server/GameServer.luau`, `src/server/core/AdminService.luau` |
| Mineracao, cristais, extratores | [[Mineracao e Extratores]] | `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/server/GameServer.luau` |
| Economia, mochila, forja, upgrades | [[Mochila e Venda (Forja)]] | `src/shared/GameConfig.luau`, `src/server/GameServer.luau` |
| Pets, ovos, raridades, fusao | [[Pets e Raridades]], [[Ovos e Probabilidades]], [[Fusao de Pets]] | `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/client/gameplay/EggHatchController.luau` |
| Diario, colecao, missoes | [[Diario e Colecao]] | `src/shared/config/DiarioConfig.luau`, `src/shared/config/QuestConfig.luau`, `src/server/core/QuestService.luau` |
| Roleta, pocoes, runas, codigos, presentes | [[Roleta da Sorte]], [[Pocoes e Buffs]], [[Runas]], [[Codigos Promocionais]], [[Presentes e Tempo Jogado]] | `src/shared/config/RoletaConfig.luau`, `BoostConfig.luau`, `src/server/core/RoletaService.luau`, `BoostService.luau` |
| Rebirth | [[Rebirth]] | `src/server/core/RebirthService.luau`, `src/shared/Economy.luau` |
| Eter, Meteoro, zonas | [[Santuario de Eter e Meteoro]] | `src/shared/GameConfig.luau`, `src/server/GameServer.luau`, `src/client/ui/SantuarioEterPanel.luau` |
| Loja, Game Passes, Moedas | [[Loja e Monetizacao]] | `src/shared/MonetizationConfig.luau`, `src/server/MonetizationServer.luau`, `src/client/Hud.luau` |
| Painel ADM | [[Painel ADM]] | `src/shared/config/AdminConfig.luau`, `src/server/core/AdminService.luau`, `src/client/gameplay/AdminPanel.luau` |
| UI/UX, safe zones, telas | [[MOC - UI e UX]], [[Safe Zones Mobile e Desktop]] | `src/client/UiTheme.luau`, `src/client/Hud.luau`, `tools/qa/auditar_hud.luau` |
| Figma -> Luau | [[Pipeline Figma para Luau]] | `docs/tooling/pipeline-figma.md`, `src/client/UiTheme.luau`, `src/shared/config/IconsConfig.luau` |
| Blender, models 3D, skills | [[Pipeline Blender e Skills]], [[Catalogo de Assets 3D]] | `tools/blender_pipeline/gerar_artefatos.py`, `docs/tooling/pipeline-blender.md`, `debug_screenshots/tooling/blender_test_render.png` |
| SFX, SFXMint, audio | [[Pipeline SFXMint e Manifesto]], [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]] | `assets/sfx/manifesto_sfx.json`, `tools/sfxmint_fetch.py`, `tools/sfxmint_daily.ps1`, `src/client/Sons.luau` |
| Animacoes / trava do controller | [[Animacoes e Trava ClientAnimationController]], [[ADR-003 - Trava em ClientAnimationController]] | `src/client/ClientAnimationController.client.luau` (NAO TOCAR), `src/shared/world/Assets3D.luau` |
| Decisoes e historico | [[MOC - Memoria e ADRs]], [[Licoes Aprendidas e Bugs Resolvidos]], [[Historico de Releases (v260-v263)]] | `PROJECT_STATE.md`, `DEVLOG.md`, `docs/qa/` |
| QA, auditoria, pre-publish | [[Status Auditoria HUD (8 Criticos e 18 Altos)]], [[Checklist Pre-Publish e Smoke Test]] | `tools/ci/verify.ps1`, `tools/verificar_handoff.ps1`, `docs/qa/2026-12-20-auditoria-completa-hud.md` |
| Roadmap / proximos passos | [[Proximos Ciclos Pos-v263]], [[Backlog de Ideias]] | `docs/ROADMAP.md`, `PROJECT_STATE.md` |
| Referencias externas | [[Indice LihFolk Vault V2 (59 Secoes)]], [[Indice Blender Skills (Core + Catalogo)]] | `C:\Projetos\_referencias\...` (fora do repo, nunca copiar) |

## Regras inviolaveis (checar antes de qualquer acao)

1. **v263 publicada/congelada** (`3cce5c0`); `src/client/ClientAnimationController.client.luau` e intocavel sem animacoes reais aprovadas. Nao publicar sem aprovacao (nunca rodar `tools/publicar_roblox.py` por conta propria).
2. **Audio ADR-006:** preferencia permanente do usuario — zero sons irritantes/repetitivos/estridentes; randomizar `PlaybackSpeed` em **0.92–1.08** para todo `hit`, `footstep` e `pickup`; cooldown e limite de vozes. Obrigatorio ao plugar qualquer SFX (ver [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).
3. **SFXMint:** 3 downloads/dia (reset 00:00 UTC / 21:00 BRT); Task Scheduler `AetherForge-SFXMint-Daily` 21:05; `--status` nao gasta cota; nunca inventar asset ID.
4. **Contexto sob demanda:** roteie pela tabela; atualize blocos automaticos com `python tools/atualizar_vault.py`; valide com `python tools/atualizar_vault.py --check`.
5. **Seguranca:** segredos/tokens/`.env`/`.bak`/`workspace*.json`/logs/binarios nunca entram no Git; clones externos ficam em `C:\Projetos\_referencias`.

## Fluxo padrao

1. Rode `python tools/atualizar_vault.py --resumo-agente` ou consulte a tabela.
2. Abra a(s) 1–2 nota(s) indicadas e apenas os arquivos-fonte necessarios.
3. Altere codigo/docs, rode `tools/ci/verify.ps1` e `tools/verificar_handoff.ps1`.
4. Atualize `PROJECT_STATE.md`/`DEVLOG.md` e a nota afetada; rode `python tools/atualizar_vault.py` e `--check`.
