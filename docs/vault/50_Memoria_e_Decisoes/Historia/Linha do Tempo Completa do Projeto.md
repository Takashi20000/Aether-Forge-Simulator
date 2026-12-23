---
id: linha-do-tempo-completa
tipo: referencia
dominio: decisoes
status: ativo
versao_ref: v264
atualizado_em: 2026-12-23
arquivos_fonte: [DEVLOG.md, PROJECT_STATE.md, PROMPTS.md, README.md, docs/qa/, docs/tooling/]
tags: [historico, referencia]
aliases: ["Linha do Tempo Completa do Projeto", "História do Aether Forge"]
---

# Linha do Tempo Completa do Projeto

Cobertura histórica: do 1º commit **`82e919d`** (02/12/2026, estrutura inicial) até **`b3cb48a`** (22/12/2026, Blender v3 + fiação SfxPlayer + vault v2.2), mais as rodadas de vault, a maratona pós-v263 (fases 1–4 até `395ca28`), a correção cirúrgica pré-v264 e o publish da **v264** (`5d2da70`, 23/12/2026). O bloco AUTO abaixo usa a fronteira fixa `FRONTEIRA_GITLOG = "5d2da70"` (83 commits no `main` até o publish v264, sem tags); datas e números vêm de `DEVLOG.md`, `PROJECT_STATE.md`, `docs/qa/`, `PROMPTS.md` e `README.md`.

- Voltar: [[000 - Home Aether Forge]] · [[MOC - Memoria e ADRs]] · [[001 - Context Router (Guia para Agentes)]]
- Visão por versão: [[Historico de Releases (Completo)]] · Diretrizes: [[Registro de Diretrizes e Principios]] · Absorção: [[Absorcao do Cofre Legado e Relatorios]]

## Últimos commits (AUTO)

%% AUTO:START %%
Ultimos commits ate a fronteira fixa `5d2da70` (bumpar `FRONTEIRA_GITLOG` em `tools/atualizar_vault.py` ao fechar nova rodada):

| Commit | Data | Assunto |
|---|---|---|
| `5d2da70` | 2026-12-23 | fix(ui): ocultar Backpack em modais, compactar Admin Recursos e Loja Moedas, reposicionar GUIA mobile e vault v4.3 |
| `eca3722` | 2026-12-23 | chore(vault): aplicar veredito llm-wiki, crew e escrita sha256 |
| `f75a8f3` | 2026-12-23 | docs(estado): fechar maratona pos-v263 |
| `1a5a362` | 2026-12-23 | fix(ui): HUD mobile 667x375 sem sobreposicao da BarraTopo |
| `3f00a86` | 2026-12-23 | docs(vault): trava ativa 3+2, pipeline hibrido, auditoria e err/win |
| `395ca28` | 2026-12-23 | docs(sfx): auditoria tecnica 6/15 e checklist de upload roblox |
| `601692a` | 2026-12-23 | feat(blender): limpar_meshy.py, testes headless e guia pipeline hibrido |
| `f0ccae1` | 2026-12-23 | fix(core): hardening servidor/economia/datastore e auditar_projeto.py |
| `f2d33e9` | 2026-12-23 | fix(ui): contraste, tipografia >=12px, MELHOR VALOR, Diario, ADM e polimento HUD |
| `d40a152` | 2026-12-23 | chore(pos-v263): sfxmint 6/15, obsidian v4.1, cristal v3.1 e smoke studio |
| `0502eb6` | 2026-12-22 | docs(vault): memoria historica completa, diretrizes, err/win e --licoes |
| `b3cb48a` | 2026-12-22 | feat(polish): blender v3, call sites sfx adr-006 e vault v2.2 |
| `bd70b37` | 2026-12-22 | feat(economia): recalibrar Config.PacotesMoeda com escala por Rebirth |
| `7297ab8` | 2026-12-22 | feat(polish): vault v2.1, blender v2, infra sfx adr-006 e micro-ajustes pos-v263 |
| `c68cc48` | 2026-12-22 | chore(vault): obsidian celestial, context router, blender-skills, lihfolk v2, sfx auto e adr-006 |
%% AUTO:END %%

## Era 0 — Fundação e protótipo jogável (02/12/2026)

- **Objetivo:** sair do zero para um simulador incremental de extração de cristais jogável na Roblox com Rojo, Luau `--!strict` e persistência.
- **Entregas/commits:** `82e919d` (estrutura inicial), `bf8bc97` (economia, gear, pets e persistência), `ea967d5` (game feel, fusão, rebirth, runas, meteoro e retenção).
- **Decisões:** repositório Rojo com `src/server`, `src/client` e `src/shared`; DataStore `AetherForge_v2` com schema `v2_S1`; autoridade no servidor.
- **Problemas:** primeiro `GameServer.luau` concentrou quase toda a lógica; a dívida foi mapeada em `docs/ARCHITECTURE.md` e `docs/ROADMAP.md`.
- **O que mudou depois:** a arquitetura passou a ser fatiada em `src/server/core` (serviços), `src/shared/config` e `src/client/{gameplay,ui}`.

## Era 1 — Monetização, toolchain Luau e fábrica multi-agente (03/12/2026)

- **Objetivo:** consolidar monetização, tipos, gates e um processo multi-agente com contratos e orçamento de tokens.
- **Entregas/commits:** `fed3395` (monetização unificada de 2–500 R$, reforma 3D/HUD, toolchain Luau e arquitetura multi-agente), `7df1340` (8 subagentes, skills, contratos e gates), `5bb15d9` (roadmap, sprints, gates G0–G6 e orçamento de tokens), `68d71e3` (**zera 45 erros do luau-lsp** e adiciona helpers de gate), `e2a7b85` (tira Lateral/Combo da PlayerList + API de teste Studio-only), `3a74028` (aprovação da Fase F), `db9916d` (tour visual de 15 tomadas).
- **Decisões:** MCP negado por padrão ao chat principal; especialistas com allowlist; `verify.ps1` 5/5 (sourcemap, selene 0/0, stylua, luau-lsp 0/0, `rojo build`); commits pequenos + `PROJECT_STATE.md`/`DEVLOG.md`.
- **Problemas:** 45 erros de tipo (Hud 21, GameServer 16, Economy 8), `stylua --check` sujo (13 arquivos reformatados), HUD invadindo a PlayerList, modelos de fusão e preço na loja errados.
- **O que mudou depois:** `stylua src/` foi normalizado; gates passaram a ser pré-requisito de toda entrega; contratos em `docs/contracts/`.

## Era 2 — Entregas 6–13, reconstrução em 5 fases e economia v2.1 (03–04/12/2026)

- **Objetivo:** reformar visual e economicamente o jogo e reconstruir o mundo em 5 fases com progressão real.
- **Entregas/commits:** `abd9119` (fusão/HUD/estado vazio de pets), `7912a43` (reforma visual das 4 fases, `ModelFactory` hero, economia v2.1 com tetos rígidos e `PassoVeloz`/Botas Aladas), `e17ba40` (mundo fase 2A, *gating* de portal), `36db956` (pets sem colisão, billboard), `62ae09e` (Extrator Etéreo, meteoro e prompt `[E]`), `ae8481f` (entrega 8), `f367c9b` (entrega 9), `ce665a8` (entrega 10), `e7090ac` (entrega 11 — V2 em 5 fases, HP de cristais, extratores, raridade, Rebirth progressivo, fusão 3:1, Santuário), `3d539a0` (entrega 12 — pets por UUID, poções com Gemas, ovos com cooldown, `TriploOvoAuto`, ilhas +40%, Sala VIP), `fb1eb32` (entrega 13 — missões por capítulo/diárias, admin com whitelist OP, BigNum K–Dc, remodelagem 3D), `1dcb058` (captura 16:9 sem F11, Admin `1855967753`, 7 prints de diagnóstico).
- **Decisões:** chaves internas ASCII separadas de nomes exibidos em pt-BR ([[ADR-010 - Nomes Internos vs Exibicao e Moderacao]]); escala de Rebirth `1 + 0,50 × Rebirths`; tetos rígidos de economia; extras do jogador (extratores, portal, Santuário, meteoro) validados no servidor.
- **Problemas:** nome `PassoVeloz` censurado (`####`) na UI (`fonte: memória/conversa anterior (03/12/2026)`; ver [[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]]); `GetBoundingBox()` orientado e off-by-one em `CFrame:GetComponents()` na ancoragem 3D ([[ERR-005 - Bbox orientada troca eixos e off-by-one em GetComponents]]); ajustes de eixo de cilindros/árvores/lanternas; capturas fora de 16:9.
- **O que mudou depois:** protocolo de captura 16:9 em `AGENTS.md` §6; `fixarBaseCristal` pelo centro real da bbox ([[ERR-004 - Ancoragem fixarBaseCristal pelo centro real da bbox]]).

## Era 3 — Conteúdo v2.2.0–v2.5.5, 72 ícones, refs 3D e 36 modelos (12–14/12/2026)

- **Objetivo:** adicionar conteúdo (Cristal de Éter Instável, códigos, roleta), fechar a identidade visual com 72 ícones 2D e preparar assets 3D/referências.
- **Entregas/commits:**
  - `f87ad68` **v2.2.0** — Cristal de Éter Instável na Zona 2 (buff x1,5), Santuário, asset Blender e marketing; `abfa8b8` registra bloqueio do publish (MCP sem tool).
  - `cad8f09` **v2.3.0** — hub de códigos, baú 3D no Hub Central e juice de extração.
  - `68a0773` **v2.3.1** — texto branco com outline preto, presentes, `Sons.luau` local e guia.
  - `bbd48de` **v2.4.0** — roleta da sorte (pesos 30/30/24/12/4), HUD de referência e 5 melhorias de retenção.
  - `f194f9d`, `e5355d0`, `9b578ca`, `dfc356e`, `2488c89`, `efcf50d`, `a8273d4`, `6945442`, `54f718f`, `060d5be`, `0b55c2d` — pipeline de ícones 2D (fila Gemini + tratamento + Open Cloud), `publicar_roblox.py` (publish automático), AdminPanel com listas e 72/72 ícones; primeiro publish via Open Cloud = **versão 174**.
  - `07b3c50`, `341bd26` (**publish versão 181** e trava com place aberto), `3bcde40` (refs 3D v2), `940afc7`, `5308797` (README fiel ao código, `Config.Versao` 2.5.5), `f348e6d` (ilhas distantes, anéis de éter, nuvens), `2072d8f` (36 GLB), `ca27e5f` (rigging e animação dos 36 modelos em FBX).
  - Conteúdo v2.5.0 (Admin reformulado), v2.5.1 (70/72 ícones), v2.5.2 (72/72 e emojis zerados), v2.5.3 (28 refs 3D), v2.5.4 (refs 3D v2), v2.5.5 (README + `Config.Versao`).
- **Decisões:** nenhum asset ID inventado; ícones/refs passam por pipeline com `manifesto`/`IconsConfig`; publish via Open Cloud exige fechar o place aberto no Studio (senão `HTTP 400 Server is busy`).
- **Problemas:** fila Gemini travando em seletor de arquivos (corrigida por envio via botão azul/geometria); fundo branco dos PNGs; `assets/models/` do Blender ainda não usados in-game; `Combo.Maximo = 10` deixa marcos 25x/50x inalcançáveis (documentado no README).
- **O que mudou depois:** pipeline de assets migrou para Blender MCP + skills (Era 6); `publicar_roblox.py` passou a ser ato separado ([[ADR-011 - Publicacao Manual Controlada]]).

## Era 4 — Etapa A/B, normalização 3D e versões 223, 229, 257 e 260 (15–20/12/2026)

- **Objetivo:** levar os 36 modelos para o runtime híbrido, fechar pontos cegos mobile/HUD e normalizar a escala 3D.
- **Entregas/commits:** `645f818` (Etapa A1–A6 no runtime híbrido; 114 arquivos; **publish versão 223**; QA `docs/qa/2026-12-15-etapa-a.md`), `b0284f0` (Etapa B — pontos cegos mobile/HUD e ponte QA textual), `abf958a` (correção visual v229), `d617435` (normalização 3D `NormV3` + HUD sem travamento + evidência Play MCP; **publish versão 257** em `e0f36c8`), `799c294` (auto_loop com supervisor Gemini e fallback), `ea0da5a` (retry com espera curta em erro de limite), `4d6f405`, `8bfc8c0`, `2d56a1b`, `2d31a80`, `60150fd` (meteoro no chão, Diário, Game Passes, Santuário, Altar 3D, grip, prompts, lanternas, contraste), `730bdc2` (registra **publish versão 260** e smoke check: build 1001,2 KB, `HTTP 200`).
- **Decisões:** `NormV3` em árvores/ilhas/altar/estações; `AltarNormV=5`; capturas 16:9 + auditoria geométrica; `auto_loop.py` com fallback em cadeia e cooldown por classe de erro ([[WIN-007 - Fallback em cadeia e cooldown no auto_loop Gemini]]).
- **Problemas:** `apoiarTemplo` com `GetBoundingBox()` do Model trocando Y/Z (corrigido com `MeshPart.Size.Y`); opencode/OpenRouter 402, Gemini 503/429/timeout, proxy local 403 ([[ERR-010 - OpenRouter HTTP 402 por max_tokens e saldo]], [[ERR-011 - Gemini 503 429 timeout e lote 403 billing]], [[ERR-013 - Proxy local HTTPS_PROXY causando HTTP 403]]); lanternas/grip/prompts mobile.
- **O que mudou depois:** auditoria HUD completa e lotes 0–4; `ViewportFrame` com câmera própria e auto-enquadramento.

## Era 5 — Auditoria HUD, lotes 0–4 e versão 263 (20–21/12/2026)

- **Objetivo:** auditar todos os estados de HUD/menus/prompts e corrigir os problemas visuais com evidência.
- **Entregas/commits:** `3ceaee0` (relatório de auditoria completa: 45 estados, 39 prints 16:9, 8 críticos/18 altos/14 padrões sistêmicos), `fd40c6b` (Lote 0–1 — design system, ovos, pilha de topo, prompts, Meteoro), `d092da9` (Lote 2 — Roleta, Pets/Fusão, Loja, Diário), `c0f4ade` (Lote 3 — menus secundários, Rebirth, Santuário, safe zones mobile), `31a1b7b` (Lote 4 — `PAINEL ADM`, i18n, polimento final), `3cce5c0` (registra **publish versão 263**: build 1035,5 KB, `HTTP 200`, universe `10780483876`, place `109182943303424`).
- **Decisões:** fechar 8/8 críticos e 17/18 altos; manter `Loja > Moedas` em `EM BREVE` ([[ADR-002 - Placeholders EM BREVE em Moedas]]); piso de fonte 12 px; ZIndex/pilha de topo; safe zones matemáticas 667×375 / 844×390 / 1280×720.
- **Problemas:** prompts invisíveis por `MaxDistance = 18` (→ 40), botões glossy, Roleta creme, Config×Anúncio×Guia, overlay do Meteoro, Admin apertado, mobile sem safe area; lote 3/4 de visão bloqueado por `403` billing; 1 residual `Loja > Moedas`.
- **O que mudou depois:** ciclo pós-v263 de tooling, Blender MCP, vault e polimento, sem novo publish.

## Era 6 — Tooling, Obsidian, Blender, SFX e polimento pós-v263 (22/12/2026)

- **Objetivo:** estruturar tooling de assets/áudio/visão e memória de contexto (vault) sem tocar na v263 publicada.
- **Entregas/commits:**
  - `1933088` — Blender MCP real (`mcp-for-blender` 2.7.0), Obsidian, Figma MCP e SFXMint inicial.
  - `c68cc48` — vault v2 (65 notas, 6 ADRs, Context Router, Obsidian Celestial, LihFolk V2, Blender Skills core, SFXMint diário, ADR-006).
  - `7297ab8` — vault v2.1 (acentos, `%% AUTO %%`, `spellcheck=false`, grafo filtrado), Blender v2 (`CristalEterInstavel` 1.520 tris + rig v2), micro-ajustes (`Ativado/Desativado`, `Poção Sorte +50% (15min)`), `SfxConfig`/`SfxPlayer` no-op, PacotesMoeda iniciais.
  - `bd70b37` — recalibração de `Config.PacotesMoeda` com escala por Rebirth e helper puro `Config.calcularOuroPacote`.
  - `b3cb48a` — Blender v3 (`CristalEterInstavel` 1.170 tris + picareta v3 sem clipping), fiação dos 15 eventos `SfxPlayer.tocar` com fallback legado, vault v2.2 (Home/Acesso Rápido/grafo).
  - **Esta rodada (vault v2.3):** História completa, Registro de Diretrizes, Absorção do cofre legado/relatórios, Aprendizados (`ERR-001..020`, `WIN-001..011`), ADRs 007–012, canvas `Linha do Tempo e Licoes`, `--licoes <dominio>` e `--check` ampliado.
- **Decisões:** v263 congelada, sem publish; nenhum `rbxassetid://`/Developer Product ID inventado; fontes externas (LihFolk/LihFolk Blender Skills) só por demanda ([[ADR-005 - Uso Controlado de Skills Externas]], [[ADR-009 - Isolamento de Kits (Roblox vs Web)]]); áudio ADR-006 permanente.
- **Problemas:** QA visual Blender (cristal v1, cabo do minerador v2, anel dourado do v3 — [[ERR-006 - QA visual cristal v1 com hexagonos ocos verde-menta]], [[ERR-007 - Minerador v2 com cabo atravessando a mao no close-up]], [[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]]), Studio com place em memória desatualizado ([[ERR-009 - Studio com place em memoria desatualizado frente ao src]]), `R$` ambíguo/`39.999` ([[ERR-015 - R$ ambiguo e teto 39.999 descolado do Rebirth]]), SFXMint 429 ([[ERR-014 - SFXMint HTTP 429 e URLs pay vazando em logs]]).
- **O que mudou depois:** Aguardando a próxima rodada: baixar os 9 sons restantes (6/15 prontos em 23/12; execução extra de 00:53 parou no 429 com 0 baixados), criar os 6 Developer Products reais + `ProcessReceipt`, importar os modelos v3/v3.1 em sandbox e publicar v264+ somente com aprovação explícita.

## Lacunas e fontes não confirmadas

- **v261/v262:** não existem registros no repositório (`DEVLOG.md`, `PROJECT_STATE.md`, `docs/qa/`); os publishes confirmados após v260 foram v263.
- **Censura `####` do `PassoVeloz`:** fato de sessão/QA de 03–04/12/2026 registrado como `fonte: memória/conversa anterior (03/12/2026)`; sem transcrição no Git. O código atual comprova `Chave = "PassoVeloz"` / `Nome = "Botas Aladas"` (literal com espaço) e a QA de 04/12 confirma a exibição ([[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]], [[Registro de Diretrizes e Principios]]).
- **QA visual Blender v1/v2/v3:** hexágonos ocos verde-menta, cabo atravessando a mão e anel dourado inclinado atravessando cristais vêm de observação de QA/contexto (sem transcrição no Git); os números de triângulos/renders dos scripts e do `DEVLOG.md` são confirmados.
- **v229:** o número aparece como referência de correção visual da Etapa B (18/12); não há confirmação textual de `HTTP 200`/versionNumber para ele nesta varredura (diferente de 174/181/223/257/260/263).

## Ligações

- [[Historico de Releases (Completo)]] · [[Registro de Diretrizes e Principios]] · [[Absorcao do Cofre Legado e Relatorios]]
- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[MOC - QA e Auditorias]]
- Canvas: [[docs/vault/99_Canvas/Linha do Tempo e Licoes.canvas|Linha do Tempo e Lições (canvas)]]
