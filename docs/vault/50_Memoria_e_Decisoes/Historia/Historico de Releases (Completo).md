---
id: historico-releases-completo
tipo: referencia
dominio: decisoes
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [DEVLOG.md, PROJECT_STATE.md, PROMPTS.md, README.md, docs/qa/]
tags: [historico, referencia, roadmap]
aliases: ["Histórico de Releases (Completo)", "Releases do Aether Forge"]
---

# Histórico de Releases (Completo)

Fonte: `DEVLOG.md`, `PROJECT_STATE.md`, `PROMPTS.md`, `README.md` e `docs/qa/`. Cobre os marcos desde o protótipo até a v263 publicada e as rodadas pós-v263 (sem publish). Quando o número da versão do **place** (Open Cloud) difere da versão de **conteúdo** (`Config.Versao`/documentação), as duas são mostradas separadas.

- Voltar: [[000 - Home Aether Forge]] · [[MOC - Memoria e ADRs]] · [[Linha do Tempo Completa do Projeto]]
- Compatibilidade: [[Historico de Releases (v260-v263)]] (stub mantido para links antigos).
- Diretrizes: [[Registro de Diretrizes e Principios]] · Lições: [[Licoes Aprendidas e Bugs Resolvidos]]

## 1. Versões publicadas no place (Open Cloud)

| Versão (place) | Data | Base/Commit | Marcos | Evidência |
|---|---|---|---|---|
| **174** | 13/12/2026 | pipeline de ícones (`f194f9d`…`e5355d0`) | Primeiro publish real via `tools/publicar_roblox.py` (Open Cloud, place `109182943303424`, universe `10780483876`); fila Gemini corrigida | `PROMPTS.md` ("Publish executado de verdade: versão 174"), `PROJECT_STATE.md` |
| **181** | 13/12/2026 | `341bd26` | Publicação pós-pipeline de refs 3D/ícones; lição: place aberto no Studio → `HTTP 400 Save failed. Server is busy`; fechar o place libera o publish | `PROJECT_STATE.md`, `DEVLOG.md` |
| **223** | 15/12/2026 | `645f818` | Etapa A1–A6 no runtime híbrido: estações, altar, portais, ovos, grips e meteoro; 114 arquivos; laudo `docs/qa/2026-12-15-etapa-a.md` | `DEVLOG.md` ("Entrega: commit 645f818 → Publish versão 223 → push"), `PROJECT_STATE.md` |
| **229** | 18/12/2026 | `abf958a` (referência) | Correção visual da Etapa B (Admin fora da lateral, botões/legados, badges, safe areas). **Sem confirmação textual de HTTP 200/versionNumber nesta varredura** | `DEVLOG.md` (título "correção visual v229"), `PROJECT_STATE.md` |
| **257** | 19/12/2026 | `d617435` (+ `e0f36c8`) | Normalização 3D `NormV3`, HUD sem travamento, evidência Play MCP; `auto_loop.py` com supervisor Gemini e fallback | `DEVLOG.md` ("commit d617435 -> Publish versao 257 -> git push"), `PROJECT_STATE.md` |
| **260** | 20/12/2026 | `60150fd` (+ `730bdc2`) | Altar 3D, Coleção, Rebirth, `BtVenderAgora`, Santuário, Extratores, prompts `[E]`, Ovo, Meteoro, lanternas; build **1001,2 KB**; `HTTP 200`; smoke `MessageError=0` | `docs/qa/2026-12-20-fechamento-v260.md`, `DEVLOG.md` |
| **263** | 21/12/2026 | `31a1b7b` (+ `3cce5c0`) | Lotes 0–4 da auditoria HUD: **8/8 críticos** e **17/18 altos** fechados; residual `Loja > Moedas` `EM BREVE`; build **1035,5 KB**; `HTTP 200`; place `109182943303424`, universe `10780483876` | `docs/qa/2026-12-21-lote-4-admin-polimento-final.md`, `PROJECT_STATE.md` |

- **v261/v262:** não existem registros no repositório.
- **Pós-v263:** nenhuma versão nova foi publicada até o fechamento desta nota; a v263 (`3cce5c0`) permanece no ar.

## 2. Versões de conteúdo/marcos (pré-v2.2.0 a v2.5.5 e Etapa A/B)

| Marco | Data | Commit(s) | Resumo |
|---|---|---|---|
| Entrega 1 — protótipo jogável | 02/12/2026 | `82e919d`, `bf8bc97`, `ea967d5` | Economia, gear, pets, persistência, fusão, rebirth, runas, meteoro e retenção |
| Fábrica multi-agente + tipos | 03/12/2026 | `fed3395`, `7df1340`, `5bb15d9`, `68d71e3` | Monetização 2–500 R$, reforma 3D/HUD, 8 subagentes/contratos/gates, luau-lsp 45→0 |
| Entregas 2–5 | 03/12/2026 | `e2a7b85`, `3a74028`, `db9916d`, `abd9119` | API de teste Studio-only, Fase F aprovada, tour visual 15 tomadas, fusão/HUD/pets |
| Entregas 6–7 (economia v2.1) | 03/12/2026 | `7912a43` (+ `e17ba40`, `36db956`) | Reforma visual 4 fases, `ModelFactory` hero, tetos rígidos, fase 2A, pets sem colisão |
| Entregas 8–13 | 03–04/12/2026 | `62ae09e`, `ae8481f`, `f367c9b`, `ce665a8`, `e7090ac`, `3d539a0`, `fb1eb32`, `1dcb058` | 5 fases com HP/raridade/extratores, Rebirth progressivo, fusão 3:1, Santuário, pets UUID, poções com Gemas, ovos/`TriploOvoAuto`, Sala VIP, missões/diárias, admin OP/whitelist, BigNum K–Dc, remodelagem 3D, captura 16:9 |
| **v2.2.0** — Cristal de Éter Instável | 12/12/2026 | `f87ad68` | Evento na Zona 2 com buff x1,5, Santuário, asset Blender e marketing |
| **v2.3.0** — Hub de Códigos | 12/12/2026 | `cad8f09` | Hub de códigos, baú 3D no Hub Central, juice de extração |
| **v2.3.1** — Texto branco/outline | 13/12/2026 | `68a0773` | Texto branco + UIStroke preto, presentes, `Sons.luau` local, Guia |
| **v2.4.0** — Roleta da Sorte & HUD | 13/12/2026 | `bbd48de` | Roleta 30/30/24/12/4%, giro grátis 3 h, HUD 2×2, Loja, 5 melhorias de retenção |
| **v2.5.0** — Painel Admin | 13/12/2026 | `54f718f` | Admin reformulado com listas, interruptores ON/OFF e ações contextuais |
| **v2.5.1** — Lote final de ícones | 13/12/2026 | `060d5be` (ver `PROMPTS.md`) | 32 ícones processados; `IconsConfig` em 70/72 (faltavam Ouro/FatiaOuro) |
| **v2.5.2** — 72/72 ícones, zero emojis | 14/12/2026 | `0b55c2d` | Último PNG (`01_Ouro.png`, asset `80976124418206`), `IconeTexto.luau`, `AlertPopupController` com `ImageLabel` |
| **v2.5.3** — Referências 3D | 14/12/2026 | `07b3c50` | 28 refs 3D no Gemini (ovos, estações, cristais, extratores, pets, cenário) |
| **v2.5.4** — Referências 3D v2 | 14/12/2026 | `3bcde40` | 21 refs novas + 12 preservadas (33 posições) |
| **v2.5.5** — README fiel | 14/12/2026 | `940afc7`, `5308797` | README em 8 seções, `Config.Versao` 2.4.0 → 2.5.5; achado `Combo.Maximo=10` vs marcos 25x/50x |
| 36 GLB + 36 FBX rigados | 14/12/2026 | `2072d8f`, `ca27e5f` | Pipeline 3D completo (Hunyuan3D-2, limpeza, PBR Roblox) e rigging FBX |
| Etapa A (A1–A6) | 15/12/2026 | `645f818` | Runtime híbrido com modelos 3D → **publish 223** |
| Etapa B e NormV3 | 17–19/12/2026 | `b0284f0`, `abf958a`, `d617435`, `4d6f405`, `8bfc8c0`, `2d56a1b`, `2d31a80`, `60150fd` | Pontos cegos mobile/HUD, ponte QA textual, `NormV3`, Altar 3D, grip, lanternas, contraste → **publish 257** e **260** |
| Auditoria HUD + Lotes 0–4 | 20–21/12/2026 | `3ceaee0`, `fd40c6b`, `d092da9`, `c0f4ade`, `31a1b7b`, `3cce5c0` | 45 estados/39 prints; 8/8 críticos e 17/18 altos fechados → **publish 263** |

## 3. Ciclo pós-v263 (22/12/2026 — **sem publish**, v263 congelada)

| Commit | Entrega | Destaques |
|---|---|---|
| `1933088` | Tooling | Blender MCP real (`mcp-for-blender` 2.7.0), Obsidian, Figma MCP, SFXMint inicial |
| `c68cc48` | Vault v2 | 65 notas, 6 ADRs, Context Router, Obsidian Celestial, LihFolk V2, Blender Skills core, SFXMint diário, ADR-006 |
| `7297ab8` | Vault v2.1 + Blender v2 + áudio ADR-006 | Acentos PT-BR, `%% AUTO %%`, `spellcheck=false`, grafo filtrado; `CristalEterInstavel` 1.520 tris; `SfxConfig`/`SfxPlayer` no-op; micro-ajustes (`Ativado/Desativado`, `Poção Sorte +50% (15min)`) |
| `bd70b37` | Economia | Recalibra `Config.PacotesMoeda` (6 pacotes `moedas_1..6`, 5.000–750.000 ouro, `robuxRef` 29–1999 Robux, `developerProductId=0`, `ativo=false`) e helper `calcularOuroPacote` com escala por Rebirth |
| `b3cb48a` | Blender v3 + fiação SFX + vault v2.2 | `CristalEterInstavel` 1.170 tris, picareta v3 sem clipping; 15 eventos `SfxPlayer.tocar` com fallback legado; Home/Acesso Rápido/grafo ajustados |
| (esta rodada) | Vault v2.3 | História, Registro de Diretrizes, Absorção do cofre/relatórios, Aprendizados ERR/WIN, ADRs 007–012, canvas Linha do Tempo e Lições, `--licoes <dominio>` e `--check` ampliado |

- **Sem publish nesta rodada:** `tools/publicar_roblox.py` não foi executado; `src/` e `ClientAnimationController.client.luau` intocados; nenhum ID fictício.

## 4. Regras de release

- Publicar é **ato separado** ([[ADR-011 - Publicacao Manual Controlada]]): somente com aprovação explícita do usuário; ordem quando autorizado: commit → `python tools/publicar_roblox.py` → push.
- Antes de declarar release: `tools/ci/verify.ps1` 5/5, `tools/verificar_handoff.ps1` `HANDOFF OK`, `python tools/atualizar_vault.py --check`, Play com `MessageError = 0` (avisos esperados de DataStore) e prints 16:9.
- Próximos passos: [[Proximos Ciclos Pos-v263]].

## Ligações

- [[Linha do Tempo Completa do Projeto]] · [[Registro de Diretrizes e Principios]] · [[Absorcao do Cofre Legado e Relatorios]] · [[MOC - QA e Auditorias]]
