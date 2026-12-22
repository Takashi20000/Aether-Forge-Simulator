---
id: moc-ui-ux
tipo: moc
dominio: ui
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/client/UiTheme.luau, src/client/Hud.luau, src/client/UiIcons.luau, docs/qa/2026-12-20-auditoria-completa-hud.md]
tags: [ui, indice]
---

# MOC - UI e UX

Interface "glossy RPG" escura consolidada nos Lotes 0–4 e publicada na **v263**. Não refazer telas aprovadas sem pedido explícito. Fontes: `UiTheme.luau`, `UiIcons.luau`, `IconsConfig.luau`, `Hud.luau` e controllers em `src/client/ui` e `src/client/gameplay`.

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]
- Nota legada: [[docs/vault/03 - Design System UI|03 - Design System UI]]

## Filhos

- [[Design System (UiTheme e Icones)]] — paleta, escalas, fontes, botão gloss, número, nomePet e ícones 28 px.
- [[Mapa de Telas e Modais]] — HUD, painéis, modais e dimensões reais.
- [[Safe Zones Mobile e Desktop]] — fórmulas, breakpoints e medições (667x375, 844x390, 1280x720).
- [[Pipeline Figma para Luau]] — status real do MCP, tokens e PNGs de ícones.

## Contexto de QA

- [[Status Auditoria HUD (8 Criticos e 18 Altos)]] e [[MOC - QA e Auditorias]].
- Relatório base: `docs/qa/2026-12-20-auditoria-completa-hud.md` (8 críticos, 18 altos, 14 padrões sistêmicos).
- Regra visual: capturas em **16:9** (sem F11); HUD auditada matematicamente com `tools/qa/auditar_hud.luau`.
