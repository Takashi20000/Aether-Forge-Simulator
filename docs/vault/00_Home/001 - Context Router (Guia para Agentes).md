---
id: context-router
tipo: guia
dominio: home
status: ativo
versao_ref: v264
atualizado_em: 2026-12-23
arquivos_fonte: [tools/atualizar_vault.py, tools/crew.py, AGENTS.md, CLAUDE.md, docs/tooling/guia-obsidian.md, docs/tooling/pipeline-hibrido-meshy.md, docs/tooling/auditoria_sfx_6_15.md, tools/blender_pipeline/limpar_meshy.py, docs/vault/50_Memoria_e_Decisoes/Crew/README.md, docs/vault/95_Fontes_Brutas/README.md]
tags: [home, guia, indice]
---

# 001 - Context Router (Guia para Agentes)

Regra de ouro: **nunca leia a vault inteira**. Rode `python tools/atualizar_vault.py --resumo-agente` (mapa compacto, < 560 tokens) e, **antes de iniciar qualquer tarefa em um domínio, rode `python tools/atualizar_vault.py --licoes <dominio>`** para revisar erros e acertos históricos daquele domínio (`ui, economia, arquitetura, blender, sfx, studio, ci, git, agentes, moderacao`; `--licoes all-resumo` para visão geral; < 390 tokens/domínio). Depois use a tabela abaixo e abra apenas 1–2 notas + os arquivos-fonte indicados. [[000 - Home Aether Forge]] · [[002 - Glossario e Convencoes]].

## Tabela de rotas por tarefa

| Qual é a tarefa? | Leia 1–2 notas | Fontes reais no repositório |
|---|---|---|
| Arquitetura, módulos, remotes | [[MOC - Arquitetura]], [[Contratos de Rede (Remotes)]] | `src/server/GameServer.luau`, `src/server/MonetizationServer.luau`, `docs/contracts/RemoteEvents.md` |
| Persistência / DataStore / save | [[DataStore e Persistencia]] | `src/server/DataManager.luau`, `src/server/core/AdminService.luau`, `docs/contracts/DataSchema.md` |
| Anti-exploit / validação | [[Seguranca e Anti-Exploit]] | `src/server/GameServer.luau`, `src/server/core/AdminService.luau` |
| Mineração, cristais, extratores | [[Mineracao e Extratores]] | `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/server/GameServer.luau` |
| Economia, mochila, forja, upgrades | [[Mochila e Venda (Forja)]] | `src/shared/GameConfig.luau`, `src/server/GameServer.luau` |
| Pets, ovos, raridades, fusão | [[Pets e Raridades]], [[Ovos e Probabilidades]], [[Fusao de Pets]] | `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/client/gameplay/EggHatchController.luau` |
| Diário, coleção, missões | [[Diario e Colecao]] | `src/shared/config/DiarioConfig.luau`, `src/shared/config/QuestConfig.luau`, `src/server/core/QuestService.luau` |
| Roleta, poções, runas, códigos, presentes | [[Roleta da Sorte]], [[Pocoes e Buffs]], [[Runas]], [[Codigos Promocionais]], [[Presentes e Tempo Jogado]] | `src/shared/config/RoletaConfig.luau`, `BoostConfig.luau`, `src/server/core/RoletaService.luau`, `BoostService.luau` |
| Rebirth | [[Rebirth]] | `src/server/core/RebirthService.luau`, `src/shared/Economy.luau` |
| Éter, Meteoro, zonas | [[Santuario de Eter e Meteoro]] | `src/shared/GameConfig.luau`, `src/server/GameServer.luau`, `src/client/ui/SantuarioEterPanel.luau` |
| Loja, Game Passes, Moedas | [[Loja e Monetizacao]] | `src/shared/MonetizationConfig.luau`, `src/server/MonetizationServer.luau`, `src/client/Hud.luau` |
| Painel ADM | [[Painel ADM]] | `src/shared/config/AdminConfig.luau`, `src/server/core/AdminService.luau`, `src/client/gameplay/AdminPanel.luau` |
| UI/UX, safe zones, telas | [[MOC - UI e UX]], [[Safe Zones Mobile e Desktop]] | `src/client/UiTheme.luau`, `src/client/Hud.luau`, `tools/qa/auditar_hud.luau` |
| Figma -> Luau | [[Pipeline Figma para Luau]] | `docs/tooling/pipeline-figma.md`, `src/client/UiTheme.luau`, `src/shared/config/IconsConfig.luau` |
| Blender, models 3D, skills | [[Pipeline Blender e Skills]], [[Catalogo de Assets 3D]] | `tools/blender_pipeline/gerar_artefatos.py`, `docs/tooling/pipeline-blender.md`, `debug_screenshots/tooling/blender_test_render_v3.png` |
| Meshy, orgânicos e pipeline híbrido | [[Pipeline Hibrido Meshy e Blender]], [[Catalogo de Assets 3D]] | `tools/blender_pipeline/limpar_meshy.py`, `docs/tooling/pipeline-hibrido-meshy.md` |
| SFX, SFXMint, áudio | [[Pipeline SFXMint e Manifesto]], [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]] | `assets/sfx/manifesto_sfx.json`, `tools/sfxmint_fetch.py`, `tools/sfxmint_daily.ps1`, `docs/tooling/auditoria_sfx_6_15.md`, `docs/tooling/checklist-upload-sfx.md`, `src/client/SfxPlayer.luau` |
| Animações / trava do controller | [[Animacoes e Trava ClientAnimationController]], [[ADR-003 - Trava em ClientAnimationController]] | `src/client/ClientAnimationController.client.luau` (NÃO TOCAR), `src/shared/world/Assets3D.luau` |
| Decisões, diretrizes e ADRs | [[MOC - Memoria e ADRs]], [[Registro de Diretrizes e Principios]] | `AGENTS.md`, `docs/vault/50_Memoria_e_Decisoes/` |
| História, releases e absorção | [[Linha do Tempo Completa do Projeto]], [[Historico de Releases (Completo)]], [[Absorcao do Cofre Legado e Relatorios]] | `PROJECT_STATE.md`, `DEVLOG.md`, `docs/qa/`, `vault/` (legado) |
| Erros e acertos (ERR/WIN) | [[Licoes Aprendidas e Bugs Resolvidos]] + `--licoes <dominio>` | `docs/vault/50_Memoria_e_Decisoes/Aprendizados/` |
| QA, auditoria, pre-publish | [[Auditoria Tecnica Pos-v263]], [[Status Auditoria HUD (8 Criticos e 18 Altos)]], [[Checklist Pre-Publish e Smoke Test]] | `docs/qa/auditoria_tecnica_pos_v263.md`, `tools/auditar_projeto.py`, `tests/run.luau`, `tools/ci/verify.ps1`, `tools/verificar_handoff.ps1` |
| Roadmap / próximos passos | [[Proximos Ciclos Pos-v263]], [[Backlog de Ideias]] | `docs/ROADMAP.md`, `PROJECT_STATE.md` |
| Referências externas | [[Indice LihFolk Vault V2 (59 Secoes)]], [[Indice Blender Skills (Core + Catalogo)]] | `C:\Projetos\_referencias\...` (fora do repo, nunca copiar) |
| Fontes brutas (raw imutável) | [[docs/vault/95_Fontes_Brutas/README|Fontes Brutas (raw)]] | `docs/vault/95_Fontes_Brutas/`, `docs/tooling/guia-obsidian.md` |
| Crew, segundo cérebro e escrita segura | [[docs/vault/80_Biblioteca_Externa/Referencia Second Brain e LLM Wiki|Referencia Second Brain e LLM Wiki]], [[docs/vault/50_Memoria_e_Decisoes/Crew/README|Crew — Logbook]] | `tools/crew.py`, `tools/atualizar_vault.py`, `docs/tooling/guia-obsidian.md`, `C:\Projetos\_refs_obsidian\` (clones externos) |

## Regras invioláveis (checar antes de qualquer ação)

1. **v264 publicada** (`5d2da70`, 23/12/2026; anterior: v263 `3cce5c0`); `src/client/ClientAnimationController.client.luau` é intocável sem animações reais aprovadas. Não publicar sem aprovação (nunca rodar `tools/publicar_roblox.py` por conta própria; ver [[ADR-011 - Publicacao Manual Controlada]]).
2. **Áudio ADR-006:** preferência permanente do usuário — zero sons irritantes/repetitivos/estridentes; randomizar `PlaybackSpeed` em **0.92–1.08** para todo `hit`, `footstep` e `pickup`; cooldown e limite de vozes. Obrigatório ao plugar qualquer SFX (ver [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).
3. **SFXMint:** 3 downloads/dia (reset 00:00 UTC / 21:00 BRT); Task Scheduler `AetherForge-SFXMint-Daily` 21:05; `--status` não gasta cota; nunca inventar asset ID.
4. **Contexto sob demanda e lições:** roteie pela tabela; rode `python tools/atualizar_vault.py --licoes <dominio>` antes da tarefa; atualize blocos automáticos com `python tools/atualizar_vault.py` (`--dry-run` revisa o plano SHA-256; `--aprovar-sha256 <hash>` só aplica esse plano); valide com `python tools/atualizar_vault.py --check`; `--analise-grafo` é diagnóstico read-only.
5. **Segurança e Git:** segredos/tokens/`.env`/`.bak`/`workspace*.json`/logs/binários nunca entram no Git; clones externos ficam em `C:\Projetos\_referencias` e `C:\Projetos\_refs_obsidian`; stage escopado (sessões concorrentes, nunca `git add .` cego). `docs/vault/95_Fontes_Brutas/` é raw imutável (a IA só lê e resume fora dela); dados operacionais do Crew (`.crew.lock`, `.crew-readers/`, `lessons.md`, diários) ficam fora da validação e do Git.

## Fluxo padrão

1. Identifique o domínio e rode `python tools/atualizar_vault.py --licoes <dominio>` + `python tools/atualizar_vault.py --resumo-agente` (ou consulte a tabela).
2. Abra a(s) 1–2 nota(s) indicadas e apenas os arquivos-fonte necessários; números finais sempre em `src/`.
3. Altere código/docs, rode `tools/ci/verify.ps1` e `tools/verificar_handoff.ps1`.
4. Atualize `PROJECT_STATE.md`/`DEVLOG.md` e a nota afetada; rode `python tools/atualizar_vault.py` e `--check`; commit semântico (sem publish sem aprovação).

## Crew e /obsidian-challenge (protocolo leve)

- **Crew:** ao encerrar uma rodada relevante em **OpenCode / Claude Code / Codex**, registre 1 linha curta em `tools/crew.py` (área, resultado, commit/evidência): `python tools/crew.py --dir docs/vault/50_Memoria_e_Decisoes/Crew add --agent <agente> --area <area> --did "<resultado>" --where "<commit/evidencia>"`. Ao abrir sessão nova, leia registros recentes de outros agentes com `python tools/crew.py --dir docs/vault/50_Memoria_e_Decisoes/Crew show --agent <agente> --new` para evitar colisão de arquivos. Lições criadas com `lesson` ficam `open` até decisão humana (`keep`/`drop`).
- **Challenge pré-mudança:** antes de mudanças grandes ou arriscadas (publish, economia, DataStore, rig 3D), rode `python tools/atualizar_vault.py --licoes <dominio>` e confronte o plano contra ADRs e `ERR-XXX` existentes (contra-evidência, premissas e riscos) antes de executar; registre no plano o que foi confrontado e evite reincidir em erros já documentados.
