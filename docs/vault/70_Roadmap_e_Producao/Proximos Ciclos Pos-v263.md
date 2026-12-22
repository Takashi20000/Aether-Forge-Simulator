---
id: proximos-ciclos
tipo: roadmap
dominio: roadmap
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [PROJECT_STATE.md, docs/ROADMAP.md, docs/qa/2026-12-21-lote-4-admin-polimento-final.md, assets/sfx/manifesto_sfx.json]
tags: [roadmap]
---

# Proximos Ciclos Pos-v263

Ponto de partida: **v263 publicada** (21/12/2026); rodada de tooling/vault em 22/12/2026 sem publicacao e sem tocar `src/`. Ordem sugerida por impacto x risco:

## 1. Loja > Moedas com Developer Products reais

- Criar os produtos no Creator Dashboard, configurar IDs reais e implementar `ProcessReceipt` idempotente ([[ADR-002 - Placeholders EM BREVE em Moedas]]).
- Resolver tambem os `ProdutoId = 0` da Roleta em Robux ([[Roleta da Sorte]]).
- Criterio de pronto: compra testada em Studio (API Services), sem IDs ficticios, auditoria visual 16:9.

## 2. SFXMint 15/15 -> ouvir -> subir -> integrar

- **Estado:** 3/15 baixados (`ui_click`, `ui_toggle`, `ui_notify`); faltam 12; Task Scheduler `AetherForge-SFXMint-Daily` roda as 21:05 e coleta ate 3/dia (reset 00:00 UTC / 21:00 BRT).
- Depois de completo: ouvir cada `closest/partial` (atencao ao `egg_shake`), subir com `python tools/subir_sfx_roblox.py --confirmar` (limites 10/100 por mes) e preencher IDs reais.
- Integrar em `Sons.luau` mantendo fallback `rbxasset://`, pitch **0.92–1.08** em hit/footstep/pickup, cooldown/vozes ([[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).

## 3. Modelos 3D e animacoes (Blender)

- Usar as 15 skills core em [[Pipeline Blender e Skills]]: encaixe limpo do cabo da ferramenta no osso da mao do minerador, proporcoes R6/R15 com chanfros leves e `Emission`/contraste no cristal de Eter.
- Importar em sandbox, medir `GetBoundingBox()`, gerar animacoes reais e so entao avaliar integracao em `ClientAnimationController` ([[ADR-003 - Trava em ClientAnimationController]]).

## 4. Figma e Design System

- OpenCode CLI 2.62.7 ja mostra `figma connected`; no Claude Code ainda falta OAuth (`/mcp` -> figma -> Authenticate) ([[Pipeline Figma para Luau]]).
- Usar Figma para telas grandes novas e PNGs de icones; nunca refazer telas aprovadas da v263.

## 5. Persistencia e desempenho

- Evoluir `DataManager` para session locking/`UpdateAsync` com retry ([[DataStore e Persistencia]]).
- Dividir `GameServer.luau` em modulos de gameplay; manter perfis de performance mobile >= 30 FPS e budgets de triangulos ([docs/ROADMAP.md]).
- Smoke test ao vivo da v263, teste touch em aparelho fisico e varredura final de seguranca (rate limit generico, `AetherTeste` em Studio).

## Ligacoes

- [[MOC - Roadmap]] · [[Backlog de Ideias]] · [[Checklist Pre-Publish e Smoke Test]] · `PROJECT_STATE.md`
