---
id: ERR-016
tipo: erro
dominio: ui
gravidade: alta
data: 2026-12-20
commit: fd40c6b
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/client/UiTheme.luau, src/client/Hud.luau, src/client/ui/CustomPromptController.luau, src/client/ui/AlertPopupController.luau, src/client/gameplay/EggHatchController.luau, docs/qa/2026-12-20-auditoria-completa-hud.md, docs/qa/2026-12-20-lote-0-1-design-system-prompts.md, DEVLOG.md]
tags: [bug, ui]
---

# ERR-016 - Botões glossy, Roleta creme e prompts invisíveis na HUD (Lotes 0–1)

- **Domínio:** ui · **Gravidade:** alta · **Status:** resolvido (Lotes 0–1)
- **Data:** 2026-12-20 · **Commit de referência:** `fd40c6b` (base `3ceaee0`)
- **Versão de referência:** v263

## Sintoma

Na auditoria HUD de 20/12 (base `730bdc2`, 45 estados e 39 prints) os críticos de UI incluíam: botões de Ovo Pedra/Cristalino/Cósmico borrados (glossy), Roleta da Sorte com fundo creme/ilegível, Config × Anúncio × Guia sobrepostos (18 px), prompts invisíveis na Forja/Altar por `MaxDistance = 18` (oculto a partir de ~18,5 studs), prompt de Ovo oculto/ilegível e overlay do Meteoro cobrindo a HUD. Evidência em `docs/qa/2026-12-20-auditoria-completa-hud.md` e `DEVLOG.md` (20/12).

## Causa raiz

O efeito `glossy` desenhava um Frame por cima do texto do botão; cores claras (creme) sem contraste; `MaxDistance` curto demais para o ponto de uso; e cada painel definia seu próprio ZIndex sem uma pilha única de topo, permitindo sobreposições e overlay do Meteoro acima da HUD.

## Correção aplicada

- `src/client/UiTheme.luau`: tokens de cor/semântica/raio/espaçamento e tipografia 12/14/16/20/28; `glossy` passou a ficar atrás do texto (`BrilhoFundo` com ZIndex menor; painel com `UIGradient` + borda) e `UiTheme.botao` ganhou estados normal/hover/disabled com texto branco bold + 1 contorno.
- Prompts com `MaxDistance = 40` (antes 18) e offset vertical limitado por `math.min(parte.Size.Y * 0.5, 2.6) + 2.2`; `ModalOvo` passou a ocultar `GuiaObjetivo`.
- Pilha de topo/ZIndex definida: `BarraTopo → Anúncio → GuiaObjetivo → ChipsBuffs → Alerta`; modal de ovo com prioridade própria e overlay do Meteoro contido na tela.
- Fechado no Lote 0–1 (`3ceaee0` → `fd40c6b`), com prints 16:9 e `docs/qa/2026-12-20-lote-0-1-design-system-prompts.md`.

## Regra preventiva

Na próxima vez, deixe brilho/glossy sempre atrás do texto, use `MaxDistance` ≥ 40 em prompts e valide a pilha de topo (ZIndex) em print 16:9 real antes de aprovar.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Status Auditoria HUD (8 Criticos e 18 Altos)]] · [[ADR-001 - Tema Escuro Unificado]] · [[Design System (UiTheme e Icones)]] · [[Mapa de Telas e Modais]]
