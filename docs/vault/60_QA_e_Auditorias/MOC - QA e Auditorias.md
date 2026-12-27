---
id: moc-qa
tipo: moc
dominio: qa
status: ativo
versao_ref: v264
atualizado_em: 2026-12-27
arquivos_fonte: [tools/ci/verify.ps1, tools/verificar_handoff.ps1, tools/qa/auditar_hud.luau, docs/qa/2026-12-20-auditoria-completa-hud.md, docs/qa/auditoria_tecnica_pos_v263.md, docs/auditoria/mega-refino-v265-log.md, docs/auditoria/pente-fino-src-v265.md, docs/auditoria/simulacao-economia-v265.md, docs/auditoria/cenarios-pacing-rebirth-v265.md, docs/auditoria/performance-e-seguranca-v265.md, tools/auditar_projeto.py, tools/simular_pacing_rebirth.py, tests/run.luau]
tags: [qa, indice]
---

# MOC - QA e Auditorias

Controle de qualidade da **v264 publicada** e da **v265** (branch `feat/mega-refino-v265` já mergeada na `main` em `a7e8c08`, ainda não publicada): gates automáticos, auditoria visual/matemática da HUD, smoke test e critérios de pre-publish. Ciclo HUD/Código da v265 **ENCERRADO / CONGELADO** em `152a40e` (27/12/2026, docs-only) — backlog cosmético `v266+` e roteiro de retomada dos 5 SFX + publish em [[Auditoria Mega Refino v265]].

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]

## Filhos

- [[Status Auditoria HUD (8 Criticos e 18 Altos)]] — o que foi encontrado, o que fechou (8/8 e 17/18) e o residual.
- [[Auditoria Mega Refino v265]] — maratona F1–F12 na branch `feat/mega-refino-v265`: pente-fino, simulador econômico, UI/UX mobile, juice/retenção, analytics/rate limit, pipeline SFX/Blender v5 e tour visual (16 desktop + 8 mobile + 5 Blender).
- [[Auditoria Tecnica Pos-v263]] — consolidação da maratona pós-v263: hardening/economia/DataStore, testes Lune (10), `auditar_projeto.py` (8 checks), UI, Blender v4/híbrido Meshy e SFX 6/15.
- [[Checklist Pre-Publish e Smoke Test]] — lista executável antes de qualquer publicação.

## Relatórios e ferramentas

- **Mega Refino v265:** `docs/auditoria/mega-refino-v265-log.md`, `docs/auditoria/revisao-hud-v265.md` (HUD v2: contraste mobile, faixas sem colisão, `HudLayout` 15 testes, 92/92), `pente-fino-src-v265.md`, `simulacao-economia-v265.md`, `cenarios-pacing-rebirth-v265.md` (**Híbrido aplicado na `main` em 26/12**: `C=3,0` até n=10, `C_final=1,8` depois, `b=0,50` → Casual R17, Engajado R25, Power R30 d91; `tools/simular_pacing_rebirth.py` + `tools/simular_economia.py` config-driven/determinístico), `performance-e-seguranca-v265.md`; tooling: `docs/tooling/avaliacao-mcps-2026.md`, `revisao-blender-v5.md`, `checklist-final-15-sfx.md` (10/15 e roteiro pré-publish; dry-run de `preparar_sfx_upload.py` fiel ao preparo real).
- **Auditoria técnica pós-v263:** `docs/qa/auditoria_tecnica_pos_v263.md`; SFX: `docs/tooling/auditoria_sfx_6_15.md` e `docs/tooling/checklist-upload-sfx.md`.
- **Testes e auditoria automática:** `lune run tests/run.luau` (**93 testes puros**), `docs/auditoria/revisao-hud-v265.md` (revisão HUD v2, 14 prints `*_hudv2.png`; §8 HUD v3 `_hudv3`: 6 prints, Rebirth R0–R30, Resumo 667, Dica de Pets 12,24 px e regressões Bug1/Bug2; §9 encerramento formal docs-only e code freeze em `152a40e`, com backlog cosmético `v266+` e roteiro de retomada dos 5 SFX), `python tools/auditar_projeto.py` (8 verificações determinísticas).
- **Auditoria completa:** `docs/qa/2026-12-20-auditoria-completa-hud.md` (base `730bdc2`, 45 estados, 39 prints).
- **Lotes:** `docs/qa/2026-12-20-lote-0-1-design-system-prompts.md`, `docs/qa/2026-12-21-lote-2-menus-principais.md`, `docs/qa/2026-12-21-lote-3-secundarios-rebirth-santuario-mobile.md`, `docs/qa/2026-12-21-lote-4-admin-polimento-final.md` (PUBLICADO_V263).
- **Gates:** `tools/ci/verify.ps1` (`selene`, `stylua --check`, `luau-lsp analyze`, `rojo sourcemap`, `rojo build`), `tools/verificar_handoff.ps1`.
- **HUD:** `tools/qa/auditar_hud.luau` (colisão matemática com PlayerList/hotbar), `tools/capturar_studio.ps1` (prints 16:9; wrapper `docs/handoffs/shot.ps1`).
- **Outros:** `tools/validar_vault.py` delega para `tools/atualizar_vault.py --check`; `docs/qa/MATRIZ_TESTES.md`, `docs/qa/TIPOS_BASELINE.md`.

## Regras de evidência

- Sem print/log/teste não há conclusão: registrar caminho da evidência.
- Prints de cena/HUD sempre em **16:9**; câmera fixa via `CameraType = Scriptable` quando aplicável; encerrar Play deixando Studio em Edit.
- Playtest via MCP deve terminar com `MessageError = 0` (avisos esperados de DataStore local permitidos).
- Publicar e ato separado, somente com aprovação explícita; tooling nunca pública junto.
