---
id: moc-memoria-adrs
tipo: moc
dominio: decisoes
status: ativo
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [docs/tooling/guia-obsidian.md, tools/atualizar_vault.py, tools/crew.py, PROJECT_STATE.md, DEVLOG.md, AGENTS.md, docs/vault/50_Memoria_e_Decisoes/]
tags: [decisao, indice]
aliases: ["MOC - Memória e ADRs"]
---

# MOC - Memória e ADRs

Decisões arquiteturais, história e aprendizados que valem para qualquer sessão futura. ADR = Architecture Decision Record; use [[Template - ADR]] para novos registros (próximo número: **ADR-013**). Erros/acertos: `ERR-XXX`/`WIN-XXX` com [[Template - Aprendizado (ERR e WIN)]].

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]
- Consulta rápida antes de tarefa: `python tools/atualizar_vault.py --licoes <dominio>`

## Camadas de apoio (raw, Crew e veredito second brain)

- [[docs/vault/95_Fontes_Brutas/README|Fontes Brutas (raw)]] — camada imutável para docs Roblox, changelogs, artigos e transcrições; a IA nunca edita nem apaga os brutos, apenas resume em notas linkadas.
- [[docs/vault/50_Memoria_e_Decisoes/Crew/README|Crew — Logbook]] — logbook compartilhado entre agentes via `tools/crew.py` (lock/escrita atômica, sem hooks); dados operacionais ficam fora da validação do `--check`.
- [[docs/vault/80_Biblioteca_Externa/Referencia Second Brain e LLM Wiki|Referência — Second Brain, LLM Wiki e Crew]] — veredito dos 3 repositórios (o que entrou/ficou fora, `UNSUPPORTED_PLATFORM` no Windows nativo e padrão SHA-256/`--dry-run`/rollback).

## ADRs (ADR-001…ADR-012)

- [[ADR-001 - Tema Escuro Unificado]] — paleta única `UiTheme` + tema escuro do cofre Obsidian.
- [[ADR-002 - Placeholders EM BREVE em Moedas]] — sem IDs fictícios; `Loja > Moedas` aguarda Developer Products reais; callback `ProcessReceipt` já preparado e inerte (`EM BREVE`).
- [[ADR-003 - Trava em ClientAnimationController]] — arquivo congelado na v263 sem animações reais aprovadas.
- [[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)]] — router + `--resumo-agente`; nunca ler a vault inteira; clones externos fora do repo.
- [[ADR-005 - Uso Controlado de Skills Externas]] — LihFolk Vault V2 (CC BY 4.0) e 15 skills core Blender (MIT) com uso controlado.
- [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]] — **preferência permanente**: zero sons irritantes, pitch 0.92–1.08 em hit/footstep/pickup, cooldown/limite de vozes.
- [[ADR-007 - Autoridade do Servidor e Anti-Exploit]] — cliente só envia intenção; servidor valida tipo, alcance, cooldown, tier, saldo e permissões.
- [[ADR-008 - DataStore AetherForge_v2 e Schema v2_S1]] — store `AetherForge_v2`, schema `v2_S1`, `normalizar` obrigatório; dívida de `UpdateAsync`/lock/retry.
- [[ADR-009 - Isolamento de Kits (Roblox vs Web)]] — roteamento por marcadores da raiz; carregar só `KIT_ROBLOX` ou `KIT_WEB`.
- [[ADR-010 - Nomes Internos vs Exibicao e Moderacao]] — `Chave` ASCII (`PassoVeloz`) separada de `Nome` pt-BR (`Botas Aladas`).
- [[ADR-011 - Publicacao Manual Controlada]] — publicar é ato separado e explícito; v263 congelada no ciclo pós-v263.
- [[ADR-012 - Moeda Premium Robux e Escala por Rebirth]] — 6 pacotes `moedas_1..6` com `robuxRef` em Robux, `calcularOuroPacote` só com escala de Rebirth.

## História consolidada

- [[Linha do Tempo Completa do Projeto]] — eras 0–6, commits `82e919d`…`395ca28`, decisões, problemas e lacunas; bloco AUTO com os últimos commits (`FRONTEIRA_GITLOG = 395ca28`).
- [[Historico de Releases (Completo)]] — versões do place (v174, v181, v223, v229, v257, v260, v263), conteúdo v2.2.0–v2.5.5, Etapas A/B e ciclo pós-v263.
- [[Registro de Diretrizes e Principios]] — diretrizes vigentes x substituídas (gameplay, UI, 3D/áudio, monetização, engenharia, agentes).
- [[Absorcao do Cofre Legado e Relatorios]] — mapa de absorção dos 16 arquivos de `vault/`, das 6 notas legadas `00`–`05` e dos 48 relatórios + 4 extras de `docs/qa/`.
- [[Historico de Releases (v260-v263)]] — stub de compatibilidade para links antigos.

## Aprendizados (índice vivo)

- [[Licoes Aprendidas e Bugs Resolvidos]] — índice por 10 domínios de **31 ERR** (`ERR-001..ERR-031`) e **22 WIN** (`WIN-001..WIN-022`); consulte com `--licoes <dominio>`.
- [[Template - Aprendizado (ERR e WIN)]] — estrutura de card de erro/acerto; [[Template - Bug Post-Mortem]] para post-mortem curto.
- Destaques: moderação [[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]]; CI [[ERR-002 - Baseline luau-lsp 45 erros e gates falhando]]; Blender [[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]]; Studio [[ERR-009 - Studio com place em memoria desatualizado frente ao src]] e [[ERR-027 - Cliques MCP inertes no Device Simulator e encaixe mobile so previsto]]; monetização [[ERR-015 - R$ ambiguo e teto 39.999 descolado do Rebirth]]; HUD [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]], [[ERR-022 - Textos longos e contraste baixo truncavam HUD, Diario, Admin e Loja]] e [[ERR-024 - Pocoes truncadas e detalhe de Pets sobreposto no mobile]]; economia [[ERR-025 - Cinco formulas economicas erradas inflavam ou bloqueavam progresso]]; arquitetura [[ERR-026 - Presentes travados, perfis retidos e admin sem reconciliacao]], [[ERR-028 - Spawn inicial sem velocidade e pets ate o primeiro reset]] e [[ERR-029 - Meteoro mineravel sem extrator na mao e brechas no validador]]; SFX [[ERR-023 - SfxPlayer.tocar retornava false em cooldown e acionava o som legado]]; acertos [[WIN-001 - Gate 1 e Gate 2 visual com prints 16x9 reais]], [[WIN-009 - Auditoria HUD de 45 estados e 39 prints com visao]], [[WIN-013 - limpar_meshy.py com presets e --preserve-rig validados headless]], [[WIN-015 - Auditoria automatica 8 checks e testes Lune no verify]], [[WIN-016 - Auditoria FFmpeg dos 6 SFX antes do upload Roblox]], [[WIN-017 - Simulador deterministico de 3 perfis le configs reais via Lune]], [[WIN-018 - Analytics com fila e cota conservadora mais validadores e rate limit puros]], [[WIN-019 - Auditoria PCM de piso e SNR com mapeamento de IDs SFX em dry-run]], [[WIN-020 - Variante v5 nao destrutiva com validacao de depsgraph]] e [[WIN-021 - Validador puro de mineracao e reconciliacao idempotente com Play real]], HUD v2 [[ERR-030 - TextScaled com TextWrapped forcado quebrava linhas e cortava textos do HUD]], [[ERR-031 - Nudge do prompt com sinal invertido e faixas touch sem supressao]] e [[WIN-022 - HUD v2 com auditoria numerica multi-viewport e 92 testes puros]].

## Estado atual

- [[000 - Home Aether Forge]] · [[PROJECT_STATE|PROJECT_STATE.md]] · [[DEVLOG|DEVLOG.md]] · [[MOC - QA e Auditorias]] · [[Auditoria Mega Refino v265]]
- Canvas: [[docs/vault/99_Canvas/Linha do Tempo e Licoes.canvas|Linha do Tempo e Lições (canvas)]]
