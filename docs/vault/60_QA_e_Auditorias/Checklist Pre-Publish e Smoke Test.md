---
id: checklist-pre-publish
tipo: checklist
dominio: qa
status: ativo
versao_ref: v263
atualizado_em: 2026-12-27
arquivos_fonte: [tools/ci/verify.ps1, tools/verificar_handoff.ps1, tools/atualizar_vault.py, tools/qa/auditar_hud.luau, AGENTS.md]
tags: [qa, referencia]
---

# Checklist Pre-Publish e Smoke Test

Usar antes de qualquer entrega e **obrigatoriamente** antes de publicar (com aprovação explícita). Nesta rodada de vault/tooling **não houve publicação**. **Estado em 27/12/2026:** pré-requisito de código/HUD da v265 **OK — congelado em `152a40e`** (docs-only); v264 (`5d2da70`) publicada/congelada; **v265 não publicada** (roteiro de retomada dos 5 SFX + publish em [[Auditoria Mega Refino v265]] e `docs/tooling/checklist-final-15-sfx.md`).

## 1. Gates automáticos

- [ ] `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` -> 5/5 (`rojo sourcemap`, `selene 0/0`, `stylua --check`, `luau-lsp analyze`, `rojo build`).
- [ ] `python -m py_compile tools/atualizar_vault.py tools/sfxmint_fetch.py` -> OK.
- [ ] `python tools/atualizar_vault.py` (atualiza blocos AUTO) e `python tools/atualizar_vault.py --check` -> `VAULT_OK ... orfas=0 json=OK sincronizado=OK`.
- [ ] `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1` -> `HANDOFF OK`.
- [ ] `git status` revisado: nenhum segredo, `.env`, `.bak`, `workspace*.json`, log, clone externo, binário, `debug_screenshots/`, `assets/refs-ui/`, áudio baixado ou `.opencode/` de terceiros staged.

## 2. Jogo (v263) e Smoke Test no Studio

- [ ] `src/client/ClientAnimationController.client.luau` inalterado sem entrega aprovada ([[ADR-003 - Trava em ClientAnimationController]]).
- [ ] Play via MCP: Output com `MessageError = 0` (2 avisos de DataStore local são esperados); aguardar 2 s.
- [ ] Prints **16:9** das telas alteradas (`tools/capturar_studio.ps1 -Nome <nome>`; wrapper `docs/handoffs/shot.ps1`), sem docks espremendo; conferir visualmente.
- [ ] Auditoria matemática de HUD (`tools/qa/auditar_hud.luau`): sem invadir PlayerList (`X > Viewport.X - 220`, `Y < 160`) nem faixa da hotbar (`|centroX - X/2| < 340`, `Y+altura > Y-90`); testar 667x375, 844x390 e 1280x720 ([[Safe Zones Mobile e Desktop]]).
- [ ] Encerrar Play deixando Studio em **Edit**; câmera de cena restaurada.

## 3. Áudio e assets

- [ ] Regra ADR-006: zero sons irritantes; `PlaybackSpeed` 0.92–1.08 em hit/footstep/pickup; cooldown e limite de vozes ([[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).
- [ ] Nenhum `rbxassetid://` ou ID de Developer Product inventado; `Loja > Moedas` segue honesta (`EM BREVE`) sem produtos reais ([[ADR-002 - Placeholders EM BREVE em Moedas]]).
- [ ] SFXMint: `python tools/sfxmint_fetch.py --status` confere X/15 sem rede; upload só com `--confirmar` e após ouvir/aprovar.
- [ ] Modelos 3D importados apenas em sandbox; `GetBoundingBox()` conferido; nunca salvar sobre `build.rbxlx` ([[Catalogo de Assets 3D]]).

## 4. Documentação e entrega

- [ ] Atualizar `PROJECT_STATE.md` e `DEVLOG.md`; nota da vault afetada + `python tools/atualizar_vault.py` + `--check`.
- [ ] Commit semantico e push (ex.: `chore(vault): ...`).
- [ ] **Publicar** (`python tools/publicar_roblox.py`) somente como ato final, separado, com aprovação explícita — nunca junto de tooling sem pedido.

## Ligações

- [[MOC - QA e Auditorias]] · [[Status Auditoria HUD (8 Criticos e 18 Altos)]] · [[001 - Context Router (Guia para Agentes)]]
