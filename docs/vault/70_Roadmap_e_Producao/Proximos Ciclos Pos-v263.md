---
id: proximos-ciclos
tipo: roadmap
dominio: roadmap
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [PROJECT_STATE.md, docs/ROADMAP.md, docs/qa/2026-12-21-lote-4-admin-polimento-final.md, assets/sfx/manifesto_sfx.json]
tags: [roadmap]
aliases: ["Próximos Ciclos Pos-v263"]
---

# Próximos Ciclos Pos-v263

Ponto de partida: **v263 publicada** (21/12/2026); rodada de tooling/vault em 22/12/2026 sem publicação e sem tocar `src/`. Ordem sugerida por impacto x risco:

## 1. Loja > Moedas com Developer Products reais

- Criar os produtos no Creator Dashboard, configurar IDs reais e ativar o `ProcessReceipt` idempotente já preparado (hoje inerte com `EM BREVE`; [[ADR-002 - Placeholders EM BREVE em Moedas]]).
- Resolver também os `ProdutoId = 0` da Roleta em Robux ([[Roleta da Sorte]]).
- Critério de pronto: compra testada em Studio (API Services), sem IDs fictícios, auditoria visual 16:9.

## 2. SFXMint 15/15 -> ouvir -> subir -> integrar

- **Estado (23/12/2026, pós-21:05 BRT):** **9/15 baixados** (`ui_click`, `ui_toggle`, `ui_notify` + `ui_success`, `ui_error`, `ui_select` + `mine_hit`, `egg_shake`, `egg_hatch`); **faltam 6/15** (`roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`); Task Scheduler `AetherForge-SFXMint-Daily` roda às 21:05 e coleta até 3/dia (reset 00:00 UTC / 21:00 BRT); execução agendada de 23/12 21:05 baixou 3 (`LastTaskResult=0`, `NextRunTime=24/12/2026 21:05:00`), com previsão de 15/15 em 25/12/2026 (auto-remove ao completar). A execução extra de 23/12 00:53 baixou 0 e recebeu HTTP 429; a tarefa tem uma única trigger diária (auditoria em `docs/tooling/pipeline-sfxmint.md`).
- Depois de completo: ouvir cada `closest/partial` (atenção ao `egg_shake`), subir com `python tools/subir_sfx_roblox.py --confirmar` (limites 10/100 por mês) e preencher IDs reais.
- Integrar em `Sons.luau` mantendo fallback `rbxasset://`, pitch **0.92–1.08** em hit/footstep/pickup, cooldown/vozes ([[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).

## 3. Modelos 3D e animações (Blender)

- Usar as 15 skills core em [[Pipeline Blender e Skills]]: encaixe limpo do cabo da ferramenta no osso da mao do minerador, proporções R6/R15 com chanfros leves e `Emission`/contraste no cristal de Éter.
- Importar em sandbox, medir `GetBoundingBox()`, gerar animações reais e só entao avaliar integração em `ClientAnimationController` ([[ADR-003 - Trava em ClientAnimationController]]).

## 4. Figma e Design System

- OpenCode CLI 2.62.7 já mostra `figma connected`; no Claude Code ainda falta OAuth (`/mcp` -> figma -> Authenticate) ([[Pipeline Figma para Luau]]).
- Usar Figma para telas grandes novas e PNGs de ícones; nunca refazer telas aprovadas da v263.

## 5. Persistência e desempenho

- Evoluir `DataManager` para session locking/`UpdateAsync` com retry ([[DataStore e Persistencia]]).
- Dividir `GameServer.luau` em módulos de gameplay; manter perfis de performance mobile >= 30 FPS e budgets de triângulos ([docs/ROADMAP.md]).
- Smoke test ao vivo da v263, teste touch em aparelho físico e varredura final de segurança (rate limit genérico, `AetherTeste` em Studio).

## Ligações

- [[MOC - Roadmap]] · [[Backlog de Ideias]] · [[Checklist Pre-Publish e Smoke Test]] · `PROJECT_STATE.md`
