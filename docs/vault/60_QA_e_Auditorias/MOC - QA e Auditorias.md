---
id: moc-qa
tipo: moc
dominio: qa
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/ci/verify.ps1, tools/verificar_handoff.ps1, tools/qa/auditar_hud.luau, docs/qa/2026-12-20-auditoria-completa-hud.md]
tags: [qa, indice]
---

# MOC - QA e Auditorias

Controle de qualidade da **v263**: gates automáticos, auditoria visual/matematica da HUD, smoke test e critérios de pre-publish.

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]

## Filhos

- [[Status Auditoria HUD (8 Criticos e 18 Altos)]] — o que foi encontrado, o que fechou (8/8 e 17/18) e o residual.
- [[Checklist Pre-Publish e Smoke Test]] — lista executável antes de qualquer publicação.

## Relatórios e ferramentas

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
