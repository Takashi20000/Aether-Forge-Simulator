---
id: moc-qa
tipo: moc
dominio: qa
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/ci/verify.ps1, tools/verificar_handoff.ps1, tools/qa/auditar_hud.luau, docs/qa/2026-12-20-auditoria-completa-hud.md, docs/qa/auditoria_tecnica_pos_v263.md, docs/tooling/auditoria_sfx_6_15.md, tools/auditar_projeto.py, tests/run.luau]
tags: [qa, indice]
---

# MOC - QA e Auditorias

Controle de qualidade da **v263**: gates automáticos, auditoria visual/matematica da HUD, smoke test e critérios de pre-publish.

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]

## Filhos

- [[Status Auditoria HUD (8 Criticos e 18 Altos)]] — o que foi encontrado, o que fechou (8/8 e 17/18) e o residual.
- [[Auditoria Tecnica Pos-v263]] — consolidação da maratona pós-v263: hardening/economia/DataStore, testes Lune (10), `auditar_projeto.py` (8 checks), UI, Blender v4/híbrido Meshy e SFX 6/15.
- [[Checklist Pre-Publish e Smoke Test]] — lista executável antes de qualquer publicação.

## Relatórios e ferramentas

- **Auditoria técnica pós-v263:** `docs/qa/auditoria_tecnica_pos_v263.md`; SFX: `docs/tooling/auditoria_sfx_6_15.md` e `docs/tooling/checklist-upload-sfx.md`.
- **Testes e auditoria automática:** `lune run tests/run.luau` (10 testes puros), `python tools/auditar_projeto.py` (8 verificações determinísticas).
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
