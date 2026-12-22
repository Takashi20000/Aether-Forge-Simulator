---
id: WIN-009
tipo: acerto
dominio: ui
data: 2026-12-20
commit: 3ceaee0
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/qa/2026-12-20-auditoria-completa-hud.md, docs/qa/2026-12-21-lote-4-admin-polimento-final.md, tools/qa/auditar_hud.luau, src/client/Hud.luau, src/client/UiTheme.luau]
tags: [qa, ui]
---

# WIN-009 - Auditoria HUD de 45 estados e 39 prints com visao

- **Domínio:** ui · **Data:** 2026-12-20 · **Commit de referência:** `3ceaee0` (relatório e base; correções `fd40c6b`, `d092da9`, `c0f4ade`, `31a1b7b`)
- **Versão de referência:** v263

## O que funcionou

A auditoria completa da HUD mapeou **45 estados**, capturou **39 prints 16:9** (1687×949) em `debug_screenshots/auditoria_hud/` e rodou **39/39** chamadas de visão com `gemini-3.5-flash-lite` (exit 0, após remover o proxy local). Foram identificados **8 críticos**, **18 altos** e **14 padrões sistêmicos**; os Lotes 0–4 fecharam **8/8 críticos** e **17/18 altos**, com `MessageError = 0` no Play (2 avisos esperados de DataStore local) e 1 residual honesto (`Loja > Moedas` em `EM BREVE`). A colisão de HUD foi medida matematicamente por `tools/qa/auditar_hud.luau` em 667×375, 844×390 e 1280×720.

## Por que deu certo

Cobertura exaustiva de estados + evidência visual real + triagem por severidade em lotes pequenos com commit entre eles; a visão assistida pegou contraste/conteúdo e a auditoria matemática cobriu sobreposição/safe zones. Cada lote validou gates e Output limpo antes do próximo.

## Quando repetir

Repita antes de ciclos grandes de UI: enumere os estados, capture prints 16:9, classifique por severidade e corrija em lotes com gate + Output limpo + nova captura entre lotes.

## Referência

- `docs/qa/2026-12-20-auditoria-completa-hud.md`, `docs/qa/2026-12-21-lote-4-admin-polimento-final.md`, `tools/qa/auditar_hud.luau`, [[Status Auditoria HUD (8 Criticos e 18 Altos)]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-016 - Botoes glossy Roleta creme e prompts invisiveis na HUD]] · [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]] · [[Safe Zones Mobile e Desktop]] · [[MOC - QA e Auditorias]]
