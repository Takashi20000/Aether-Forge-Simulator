---
id: absorcao-cofre-relatorios
tipo: referencia
dominio: decisoes
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [vault/, docs/vault/00 - Painel Aether Forge.md, docs/qa/, docs/handoffs/]
tags: [historico, referencia]
aliases: ["Absorção do Cofre Legado e Relatórios", "Absorcao do Cofre Legado e Relatorios"]
---

# Absorção do Cofre Legado e Relatórios

Mapa de **onde cada arquivo antigo foi consolidado**. Nada foi apagado: `vault/` (16 arquivos) e as 6 notas legadas da raiz de `docs/vault/` (`00`–`05`) continuam preservados como `historico`; `docs/qa/` mantém os relatórios datados como evidência. Estado: `vigente` (referência ativa), `substituido` (conteúdo superado/consolidado em nota nova) ou `historico` (preservado como registro cronológico).

- Voltar: [[000 - Home Aether Forge]] · [[MOC - Memoria e ADRs]] · [[Linha do Tempo Completa do Projeto]]
- Diretrizes: [[Registro de Diretrizes e Principios]] · Aprendizados: [[Licoes Aprendidas e Bugs Resolvidos]]

## 1. Cofre legado `vault/` (16 arquivos)

`vault/` fica fora do índice do Obsidian (`userIgnoreFilters: vault/`) e não é importado pelos helpers de link (`--check` ignora `vault/`). Conteúdo absorvido:

| Arquivo em `vault/` | Status | Absorvido em | Observação |
|---|---|---|---|
| `00 - Dashboard & MOCs/00 - Home (MOC Principal).md` | substituido | [[000 - Home Aether Forge]], [[001 - Context Router (Guia para Agentes)]], MOCs | Retrato da era v2.5.5 (72 ícones, 33 refs 3D) |
| `00 - Dashboard & MOCs/01 - Roadmap & Kanban.md` | substituido | [[MOC - Roadmap]], [[Proximos Ciclos Pos-v263]], [[Backlog de Ideias]] | Itens de publish/Developer Products viraram próximos passos pós-v263 |
| `01 - Memória & Histórico/Linha do Tempo & Devlog.md` | substituido | [[Linha do Tempo Completa do Projeto]], [[Historico de Releases (Completo)]], `DEVLOG.md` | Cobre até 14/12/2026 (v2.5.5) |
| `01 - Memória & Histórico/Prompts/2026-12-13 Auditoria de Ícones 2D.md` | substituido | [[Historico de Releases (Completo)]], [[Registro de Diretrizes e Principios]], [[Design System (UiTheme e Icones)]] | 0 ImageLabel, 69 emojis em 8 arquivos, catálogo 72 itens |
| `01 - Memória & Histórico/Prompts/2026-12-13 Ciclo Noturno de Auditoria.md` | substituido | [[Historico de Releases (Completo)]], [[MOC - QA e Auditorias]], [[Roleta da Sorte]] | 5 melhorias de retenção viraram parte da v2.4.0 |
| `01 - Memória & Histórico/Prompts/2026-12-13 Fila de Ícones Pendentes.md` | substituido | [[Design System (UiTheme e Icones)]], [[Historico de Releases (Completo)]] | Fila 54→31, arte SVG/PNG embutido |
| `01 - Memória & Histórico/Prompts/2026-12-13 Lote da Triagem.md` | substituido | [[Design System (UiTheme e Icones)]], [[Historico de Releases (Completo)]] | 21 artes publicadas; aliases herdam `assetId` |
| `01 - Memória & Histórico/Prompts/2026-12-13 Pipeline de Ícones 2D.md` | substituido | [[Design System (UiTheme e Icones)]], [[Historico de Releases (Completo)]], `docs/tooling/` | Flood-fill de fundo branco, fallback `Frame`, sem chave = sem rede |
| `01 - Memória & Histórico/Prompts/2026-12-13 Publish Automático.md` | substituido | [[Registro de Diretrizes e Principios]], [[ADR-011 - Publicacao Manual Controlada]], [[Checklist Pre-Publish e Smoke Test]] | Origem do `tools/publicar_roblox.py`; virou publish manual controlado no ciclo pós-v263 |
| `01 - Memória & Histórico/Prompts/2026-12-13 v2.4.0 Roleta e HUD.md` | substituido | [[Roleta da Sorte]], [[Mapa de Telas e Modais]], [[Design System (UiTheme e Icones)]], [[Historico de Releases (Completo)]] | Pesos 30/30/24/12/4, giro 3 h, pacotes 25/70/220 Gemas |
| `01 - Memória & Histórico/Prompts/2026-12-14 72 Ícones e Emojis.md` | substituido | [[Design System (UiTheme e Icones)]], [[Historico de Releases (Completo)]] | `01_Ouro` asset `80976124418206`; `IconeTexto`; `AlertPopupController` |
| `01 - Memória & Histórico/Prompts/2026-12-14 README e Documentação.md` | substituido | [[Registro de Diretrizes e Principios]], [[Historico de Releases (Completo)]], `README.md` | `Config.Versao` 2.4.0→2.5.5; achado `Combo.Maximo=10` |
| `01 - Memória & Histórico/Prompts/2026-12-14 Referências 3D.md` | substituido | [[Catalogo de Assets 3D]], [[Pipeline Blender e Skills]], [[Historico de Releases (Completo)]] | Manifesto 3D, 21 PNGs 1024×1024, fila Gemini 3D |
| `01 - Memória & Histórico/Prompts/Índice de Prompts.md` | substituido | [[Historico de Releases (Completo)]], `PROMPTS.md` | Tabela data/prompt/versão |
| `02 - Game Design & Sistemas/Roleta da Sorte & HUD.md` | substituido | [[Roleta da Sorte]], [[Mapa de Telas e Modais]], [[Design System (UiTheme e Icones)]], [[Seguranca e Anti-Exploit]] | Autoridade do servidor no sorteio; HUD 2×2 posteriormente redesenhada |
| `03 - Level Design & Arte 3D/Ilhas, Estações e Portais.md` | substituido | [[Catalogo de Assets 3D]], [[Pipeline Blender e Skills]], [[Mineracao e Extratores]], [[Mapa de Telas e Modais]] | Zonas/ilhas/portais/atmosfera por bioma |

## 2. Notas legadas da raiz de `docs/vault/` (6 arquivos)

Preservadas com o conteúdo original, `status: historico`, tag `historico` e banner para a Home; agrupadas em cinza no grafo (`tag:#historico`).

| Nota legada | Status | Absorvida em |
|---|---|---|
| `00 - Painel Aether Forge.md` | historico | [[000 - Home Aether Forge]], [[MOC - Arquitetura]], [[MOC - Sistemas de Gameplay]], [[MOC - UI e UX]], [[MOC - Arte 3D e Audio]], [[MOC - QA e Auditorias]], [[MOC - Roadmap]], [[MOC - Memoria e ADRs]] |
| `01 - Arquitetura e Sistemas.md` | historico | [[MOC - Arquitetura]], [[MOC - Sistemas de Gameplay]], [[Mapa Servidor (ServerScriptService)]], [[Mapa Cliente (StarterPlayerScripts)]], [[Mapa Compartilhado (ReplicatedStorage)]], [[Contratos de Rede (Remotes)]], [[DataStore e Persistencia]], [[Seguranca e Anti-Exploit]] |
| `02 - Economia e Balanceamento.md` | historico | [[Mineracao e Extratores]], [[Mochila e Venda (Forja)]], [[Loja e Monetizacao]], [[Rebirth]], [[Pocoes e Buffs]], [[Runas]] |
| `03 - Design System UI.md` | historico | [[Design System (UiTheme e Icones)]], [[Mapa de Telas e Modais]], [[Safe Zones Mobile e Desktop]], [[Pipeline Figma para Luau]] |
| `04 - Roadmap e Modelos 3D.md` | historico | [[Catalogo de Assets 3D]], [[Pipeline Blender e Skills]], [[Pipeline SFXMint e Manifesto]], [[Animacoes e Trava ClientAnimationController]], [[Proximos Ciclos Pos-v263]] |
| `05 - Pets e Mundo.md` | historico | [[Pets e Raridades]], [[Ovos e Probabilidades]], [[Fusao de Pets]], [[Santuario de Eter e Meteoro]], [[Mineracao e Extratores]] |

## 3. Relatórios `docs/qa/` (48 relatórios datados + 4 de apoio)

Os relatórios datados são **evidência cronológica** (prints em `debug_screenshots/`, ignorado). O conhecimento durável foi consolidado nas notas e nos cards `ERR`/`WIN`; o status indica se o relatório ainda é referência ativa (`vigente`), foi superado por consolidação/lote posterior (`substituido`) ou é preservação histórica (`historico`).

### 3.1 Apoio (4 arquivos)

| Arquivo | Status | Absorvido em | Papel |
|---|---|---|---|
| `docs/qa/MATRIZ_TESTES.md` | vigente | [[MOC - QA e Auditorias]], [[Checklist Pre-Publish e Smoke Test]] | Matriz `T1…` com `[TESTE OK]`/`[TESTE FALHOU]` |
| `docs/qa/TIPOS_BASELINE.md` | vigente | [[Checklist Pre-Publish e Smoke Test]], [[ERR-002 - Baseline luau-lsp 45 erros e gates falhando]] | Baseline de tipos: 45 → **0** (`68d71e3`) |
| `docs/qa/ponte_visao.md` | vigente | [[Checklist Pre-Publish e Smoke Test]], [[MOC - QA e Auditorias]] | Ponte de visão 100% textual (PNG → API → JSON/texto) |
| `docs/qa/gates.ps1` | vigente | [[Checklist Pre-Publish e Smoke Test]], [[ERR-003 - Binarios do rokit fora do PATH de subagentes]] | Wrapper local de gates; equivalente versionado em `tools/ci/verify.ps1` |

### 3.2 Relatórios de 03/12/2026 (11)

| Arquivo | Status | Absorvido em |
|---|---|---|
| `2026-12-03-economia-final.md` | substituido | [[Mochila e Venda (Forja)]], [[Mineracao e Extratores]], [[Historico de Releases (Completo)]] |
| `2026-12-03-entrega8-final.md` | substituido | [[Mineracao e Extratores]], [[Santuario de Eter e Meteoro]], [[Historico de Releases (Completo)]] |
| `2026-12-03-entrega9-final.md` | substituido | [[Mineracao e Extratores]], [[Mochila e Venda (Forja)]], [[Historico de Releases (Completo)]] |
| `2026-12-03-fase-f-r3.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[MOC - QA e Auditorias]], [[ERR-002 - Baseline luau-lsp 45 erros e gates falhando]] |
| `2026-12-03-fase-f.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[MOC - QA e Auditorias]] |
| `2026-12-03-fase1-hotfix.md` | substituido | [[MOC - QA e Auditorias]], [[Historico de Releases (Completo)]] |
| `2026-12-03-fase3-rodada2.md` | substituido | [[MOC - QA e Auditorias]], [[Historico de Releases (Completo)]] |
| `2026-12-03-fase3-rodada3.md` | substituido | [[MOC - QA e Auditorias]], [[Historico de Releases (Completo)]] |
| `2026-12-03-reconstrucao-fases3-4.md` | substituido | [[MOC - QA e Auditorias]], [[Historico de Releases (Completo)]] |
| `2026-12-03-rodada4.md` | substituido | [[MOC - QA e Auditorias]], [[Historico de Releases (Completo)]] |
| `2026-12-03-rodada6.md` | substituido | [[MOC - QA e Auditorias]], [[Historico de Releases (Completo)]] |

### 3.3 Relatórios de 04/12/2026 (23)

| Arquivo | Status | Absorvido em |
|---|---|---|
| `2026-12-04-captura-diagnostico.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[WIN-001 - Gate 1 e Gate 2 visual com prints 16x9 reais]], [[Historico de Releases (Completo)]] |
| `2026-12-04-entrega-final.md` | substituido | [[Historico de Releases (Completo)]], [[MOC - QA e Auditorias]] |
| `2026-12-04-entrega10-visual.md` | substituido | [[Mineracao e Extratores]], [[MOC - Arquitetura]], [[Historico de Releases (Completo)]] |
| `2026-12-04-f5-bancada.md` | substituido | [[Mineracao e Extratores]], [[Mochila e Venda (Forja)]], [[Historico de Releases (Completo)]] |
| `2026-12-04-fase1-quests-admin.md` | substituido | [[Diario e Colecao]], [[Painel ADM]], [[Historico de Releases (Completo)]] |
| `2026-12-04-fase10-confirmacao-loja-pet.md` | substituido | [[Loja e Monetizacao]], [[Pets e Raridades]], [[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]] |
| `2026-12-04-fase10-pets3-presentes3-loja3.md` | substituido | [[Loja e Monetizacao]], [[Presentes e Tempo Jogado]], [[Pets e Raridades]], [[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]] |
| `2026-12-04-fase10-pets4.md` | substituido | [[Pets e Raridades]], [[Fusao de Pets]] |
| `2026-12-04-fase11.md` | substituido | [[Painel ADM]], [[Pocoes e Buffs]], [[Runas]], [[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]] |
| `2026-12-04-fase2-estrutura.md` | substituido | [[MOC - Arquitetura]], [[Historico de Releases (Completo)]] |
| `2026-12-04-fase20.md` | substituido | [[Mineracao e Extratores]], [[MOC - QA e Auditorias]] |
| `2026-12-04-fase3-final.md` | substituido | [[Mineracao e Extratores]], [[MOC - QA e Auditorias]] |
| `2026-12-04-fase3-rodada-visual-a.md` | substituido | [[Mineracao e Extratores]], [[MOC - QA e Auditorias]] |
| `2026-12-04-gate1-confirmacao.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[WIN-001 - Gate 1 e Gate 2 visual com prints 16x9 reais]] |
| `2026-12-04-gate1-v3.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[WIN-001 - Gate 1 e Gate 2 visual com prints 16x9 reais]] |
| `2026-12-04-gate1-v4.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[WIN-001 - Gate 1 e Gate 2 visual com prints 16x9 reais]] |
| `2026-12-04-gate2.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[MOC - QA e Auditorias]], [[WIN-001 - Gate 1 e Gate 2 visual com prints 16x9 reais]] |
| `2026-12-04-gate3-final.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[MOC - QA e Auditorias]] |
| `2026-12-04-gate3-rodada2.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[MOC - QA e Auditorias]] |
| `2026-12-04-gate3.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[MOC - QA e Auditorias]] |
| `2026-12-04-hud-final.md` | substituido | [[Design System (UiTheme e Icones)]], [[Mapa de Telas e Modais]], [[MOC - UI e UX]] |
| `2026-12-04-tour-visual-v1-fase2.md` | historico | [[Design System (UiTheme e Icones)]], [[MOC - QA e Auditorias]] |
| `2026-12-04-tour-visual-v2a.md` | historico | [[Design System (UiTheme e Icones)]], [[MOC - QA e Auditorias]] |

### 3.4 Relatórios de 15–19/12/2026 (8)

| Arquivo | Status | Absorvido em |
|---|---|---|
| `2026-12-15-etapa-a.md` | substituido | [[MOC - Arquitetura]], [[Catalogo de Assets 3D]], [[Pipeline Blender e Skills]], [[Historico de Releases (Completo)]] |
| `2026-12-17-etapa-b-fechamento-textual.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[MOC - QA e Auditorias]] |
| `2026-12-18-etapa-b-correcao-visual-v229.md` | substituido | [[MOC - QA e Auditorias]], [[Historico de Releases (Completo)]] (superado pela rodada de 19/12 / v257) |
| `2026-12-19-etapa-b-final.md` | substituido | [[Mineracao e Extratores]], [[Santuario de Eter e Meteoro]], [[Diario e Colecao]], [[Loja e Monetizacao]], [[Historico de Releases (Completo)]] |
| `2026-12-19-polimento-visual-micro.md` | substituido | [[Catalogo de Assets 3D]], [[Design System (UiTheme e Icones)]], [[Mapa de Telas e Modais]] |
| `2026-12-19-rodada-cirurgica-ux.md` | substituido | [[Design System (UiTheme e Icones)]], [[Catalogo de Assets 3D]], [[Loja e Monetizacao]], [[MOC - QA e Auditorias]] |
| `2026-12-19-rodada-final.md` | substituido | [[Checklist Pre-Publish e Smoke Test]], [[MOC - QA e Auditorias]], [[Historico de Releases (Completo)]] |
| `2026-12-19-verificacao-gamepasses-santuario.md` | substituido | [[Loja e Monetizacao]], [[Santuario de Eter e Meteoro]] |

### 3.5 Relatórios de 20–21/12/2026 (6) — auditoria HUD e v260/v263

| Arquivo | Status | Absorvido em |
|---|---|---|
| `2026-12-20-auditoria-completa-hud.md` | vigente | [[Status Auditoria HUD (8 Criticos e 18 Altos)]], [[MOC - QA e Auditorias]], [[ERR-016 - Botoes glossy Roleta creme e prompts invisiveis na HUD]], [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]], [[WIN-009 - Auditoria HUD de 45 estados e 39 prints com visao]] |
| `2026-12-20-fechamento-v260.md` | vigente | [[Historico de Releases (Completo)]], [[Checklist Pre-Publish e Smoke Test]], [[WIN-010 - Evidencia antes de pronto e publicacao como ato separado]] |
| `2026-12-20-lote-0-1-design-system-prompts.md` | substituido | [[Design System (UiTheme e Icones)]], [[Status Auditoria HUD (8 Criticos e 18 Altos)]], [[ERR-016 - Botoes glossy Roleta creme e prompts invisiveis na HUD]] |
| `2026-12-21-lote-2-menus-principais.md` | substituido | [[Status Auditoria HUD (8 Criticos e 18 Altos)]], [[Mapa de Telas e Modais]], [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]], [[ERR-015 - R$ ambiguo e teto 39.999 descolado do Rebirth]] |
| `2026-12-21-lote-3-secundarios-rebirth-santuario-mobile.md` | substituido | [[Status Auditoria HUD (8 Criticos e 18 Altos)]], [[Safe Zones Mobile e Desktop]], [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]] |
| `2026-12-21-lote-4-admin-polimento-final.md` | vigente | [[Status Auditoria HUD (8 Criticos e 18 Altos)]], [[Painel ADM]], [[Safe Zones Mobile e Desktop]], [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]], [[Historico de Releases (Completo)]] |

## 4. O que não foi absorvido (e por quê)

- **Evidências binárias:** `debug_screenshots/` (prints/renders) e áudios baixados ficam fora do Git e não são copiados para a vault; as notas apontam o caminho lógico.
- **Relatórios `docs/handoffs/` (22 arquivos):** são handoffs operacionais datados; o conhecimento durável já está nas notas de sistemas/QA e nos cards. Continuam como fonte primária de transição.
- **Contratos, GDD e balance em `docs/contracts`, `docs/gdd`, `docs/balance`:** permanecem fontes primárias ativas; a vault resume e aponta, não duplica.
- **Lacunas de registro:** `v261`/`v262` sem registros e QA visual de imagens Blender v1/v2/v3 são `fonte: memória/contexto` (detalhadas nos cards e em [[Linha do Tempo Completa do Projeto]]). A censura `####` do `PassoVeloz` foi fechada como `fonte: memória/conversa anterior (03/12/2026)` e o código atual confirma `Chave = "PassoVeloz"` / `Nome = "Botas Aladas"` ([[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]], [[Registro de Diretrizes e Principios]]).
- **Arquivos externos:** clones LihFolk Vault V2 / Blender Skills ficam fora do repo; nenhuma nota externa foi copiada.

## Ligações

- [[Linha do Tempo Completa do Projeto]] · [[Historico de Releases (Completo)]] · [[Registro de Diretrizes e Principios]] · [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[MOC - QA e Auditorias]]
