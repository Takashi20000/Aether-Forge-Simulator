---
id: licoes-aprendidas
tipo: referencia
dominio: decisoes
status: ativo
versao_ref: v264
atualizado_em: 2026-12-26
arquivos_fonte: [docs/vault/50_Memoria_e_Decisoes/Aprendizados/, tools/atualizar_vault.py, DEVLOG.md, docs/qa/, docs/auditoria/]
tags: [decisao, bug, indice]
aliases: ["Lições Aprendidas e Bugs Resolvidos", "Índice de Aprendizados (ERR e WIN)"]
---

# Lições Aprendidas e Bugs Resolvidos

Índice vivo dos aprendizados do projeto em `docs/vault/50_Memoria_e_Decisoes/Aprendizados/`: **31 erros (`ERR-001..ERR-031`)** e **22 acertos (`WIN-001..WIN-022`)**. Cada card tem sintoma, causa raiz, correção e uma regra preventiva de uma linha (ou o padrão que funcionou e quando repetir). Use [[Template - Aprendizado (ERR e WIN)]] para novos cards.

> **Regra obrigatória:** antes de iniciar tarefa em um domínio, rode `python tools/atualizar_vault.py --licoes <dominio>` para revisar os erros e acertos históricos daquele domínio. Domínios: `ui`, `economia`, `arquitetura`, `blender`, `sfx`, `studio`, `ci`, `git`, `agentes`, `moderacao` (visão geral: `--licoes all-resumo`).

- Voltar: [[000 - Home Aether Forge]] · [[MOC - Memoria e ADRs]] · [[001 - Context Router (Guia para Agentes)]]
- Contexto: [[Linha do Tempo Completa do Projeto]] · [[Registro de Diretrizes e Principios]] · [[Historico de Releases (Completo)]]

## ui

- **Erros:** [[ERR-016 - Botoes glossy Roleta creme e prompts invisiveis na HUD]] · [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]] · [[ERR-022 - Textos longos e contraste baixo truncavam HUD, Diario, Admin e Loja]] · [[ERR-024 - Pocoes truncadas e detalhe de Pets sobreposto no mobile]] · [[ERR-030 - TextScaled com TextWrapped forcado quebrava linhas e cortava textos do HUD]] · [[ERR-031 - Nudge do prompt com sinal invertido e faixas touch sem supressao]]
- **Acertos:** [[WIN-001 - Gate 1 e Gate 2 visual com prints 16x9 reais]] · [[WIN-009 - Auditoria HUD de 45 estados e 39 prints com visao]] · [[WIN-022 - HUD v2 com auditoria numerica multi-viewport e 92 testes puros]]

## economia

- **Erros:** [[ERR-015 - R$ ambiguo e teto 39.999 descolado do Rebirth]] · [[ERR-025 - Cinco formulas economicas erradas inflavam ou bloqueavam progresso]]
- **Acertos:** [[WIN-003 - Helper puro calcularOuroPacote com escala por Rebirth]] · [[WIN-017 - Simulador deterministico de 3 perfis le configs reais via Lune]]

## arquitetura

- **Erros:** [[ERR-004 - Ancoragem fixarBaseCristal pelo centro real da bbox]] · [[ERR-005 - Bbox orientada troca eixos e off-by-one em GetComponents]] · [[ERR-026 - Presentes travados, perfis retidos e admin sem reconciliacao]] · [[ERR-028 - Spawn inicial sem velocidade e pets ate o primeiro reset]] · [[ERR-029 - Meteoro mineravel sem extrator na mao e brechas no validador]]
- **Acertos:** [[WIN-018 - Analytics com fila e cota conservadora mais validadores e rate limit puros]] · [[WIN-021 - Validador puro de mineracao e reconciliacao idempotente com Play real]] (decisões em [[ADR-007 - Autoridade do Servidor e Anti-Exploit]] e [[ADR-008 - DataStore AetherForge_v2 e Schema v2_S1]])

## blender

- **Erros:** [[ERR-006 - QA visual cristal v1 com hexagonos ocos verde-menta]] · [[ERR-007 - Minerador v2 com cabo atravessando a mao no close-up]] · [[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]]
- **Acertos:** [[WIN-012 - Folga geometrica verificada no anel do CristalEterInstavel]] · [[WIN-013 - limpar_meshy.py com presets e --preserve-rig validados headless]] · [[WIN-014 - V4 do minerador com folga dos dedos validada antes de juntar a malha]] · [[WIN-020 - Variante v5 nao destrutiva com validacao de depsgraph]] (ver também [[Pipeline Blender e Skills]], [[Pipeline Hibrido Meshy e Blender]] e [[Catalogo de Assets 3D]])

## sfx

- **Erros:** [[ERR-014 - SFXMint HTTP 429 e URLs pay vazando em logs]] · [[ERR-023 - SfxPlayer.tocar retornava false em cooldown e acionava o som legado]]
- **Acertos:** [[WIN-002 - No-op-first do SfxPlayer com IDs vazios e fallback legado]] · [[WIN-005 - SFXMint idempotente com DryRun e auto-remocao]] · [[WIN-016 - Auditoria FFmpeg dos 6 SFX antes do upload Roblox]] · [[WIN-019 - Auditoria PCM de piso e SNR com mapeamento de IDs SFX em dry-run]]

## studio

- **Erros:** [[ERR-009 - Studio com place em memoria desatualizado frente ao src]] · [[ERR-027 - Cliques MCP inertes no Device Simulator e encaixe mobile so previsto]]
- **Acertos:** — (checklist em [[Checklist Pre-Publish e Smoke Test]])

## ci

- **Erros:** [[ERR-002 - Baseline luau-lsp 45 erros e gates falhando]] · [[ERR-003 - Binarios do rokit fora do PATH de subagentes]]
- **Acertos:** [[WIN-010 - Evidencia antes de pronto e publicacao como ato separado]] · [[WIN-015 - Auditoria automatica 8 checks e testes Lune no verify]]

## git

- **Erros:** [[ERR-018 - Sessoes concorrentes no Git e risco do git add cego]]
- **Acertos:** —

## agentes

- **Erros:** [[ERR-010 - OpenRouter HTTP 402 por max_tokens e saldo]] · [[ERR-011 - Gemini 503 429 timeout e lote 403 billing]] · [[ERR-012 - Stub opencode.cmd confundido com o CLI real]] · [[ERR-013 - Proxy local HTTPS_PROXY causando HTTP 403]] · [[ERR-019 - Spellcheck em ingles e marcadores AUTO visiveis no Obsidian]] · [[ERR-020 - Ruido no grafo do Obsidian e notas legadas misturadas]] · [[ERR-021 - Obsidian 1.16.2 render preto apos reload exige reiniciar]]
- **Acertos:** [[WIN-004 - Blocos AUTO e --check sem sobrescrever texto humano]] · [[WIN-006 - Isolamento de kits Roblox vs Web por marcadores da raiz]] · [[WIN-007 - Fallback em cadeia e cooldown no auto_loop Gemini]] · [[WIN-008 - Skills externas sob demanda com clones fora do repo e atribuicao]] · [[WIN-011 - Ritual de continuidade entre sessoes]]

## moderacao

- **Erros:** [[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]]
- **Acertos:** — (decisão em [[ADR-010 - Nomes Internos vs Exibicao e Moderacao]])

## Ligações

- [[Template - Aprendizado (ERR e WIN)]] · [[Template - Bug Post-Mortem]] · [[MOC - QA e Auditorias]] · [[Registro de Diretrizes e Principios]]
- Canvas: [[docs/vault/99_Canvas/Linha do Tempo e Licoes.canvas|Linha do Tempo e Lições (canvas)]]
