---
id: ERR-022
tipo: erro
dominio: ui
gravidade: media
data: 2026-12-23
commit: f2d33e9
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [src/client/Hud.luau, src/client/gameplay/AdminPanel.luau, src/client/ui/DiarioPanel.luau, src/client/UiTheme.luau, src/server/core/AdminService.luau]
tags: [bug, ui]
---

# ERR-022 - Textos longos e contraste baixo truncavam HUD, Diario, Admin e Loja

- **Domínio:** ui · **Gravidade:** media · **Status:** resolvido
- **Data:** 2026-12-23 · **Commit de referência:** `f2d33e9` (Fase 1 UI pós-v263)
- **Versão de referência:** v263

## Sintoma

Textos longos e selos estouravam o espaço em telas da HUD: o 5º marco do Diário (`Descubra 12 pets (todos)`) e o selo `MELHOR VALOR` da Loja > Moedas ficavam apertados/cortados; abas do Diário e linhas do Painel ADM tinham contraste baixo; o rótulo de estado do Admin (`Ativado`/`Desativado`) não acompanhava o novo botão `Ativar`/`Desativar`; faltava retorno tátil no toque.

## Causa raiz

Larguras e escalas antigas assumiam textos mais curtos e rótulos legados; o contraste de abas/linhas do Admin e do Diário era herdado de estilos claros; `AdminService` devolvia mensagens antigas e o toque não tinha feedback de escala.

## Correção aplicada

- Fase 1 UI (`f2d33e9`): piso tipográfico **≥12 px** em `Hud`, `DiarioPanel` e `AdminPanel`; `MELHOR VALOR` com 136 px; 5º marco do Diário sem truncar e abas contrastadas; `AdminPanel` com Ativar/Desativar + contraste; `AdminService` com mensagens ativado/desativado; `UiTheme.EscalaToque` para press tátil.
- `tools/auditar_projeto.py` passou a verificar `0 literais <12 px` em `src/client` (gate permanente).

## Regra preventiva

Antes de fechar UI, meça o texto mais longo e o selo no layout real, garanta contraste e piso de 12 px em desktop/mobile e faça a mensagem de estado espelhar exatamente o rótulo do botão.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]] · [[Auditoria Tecnica Pos-v263]] · [[MOC - UI e UX]]
