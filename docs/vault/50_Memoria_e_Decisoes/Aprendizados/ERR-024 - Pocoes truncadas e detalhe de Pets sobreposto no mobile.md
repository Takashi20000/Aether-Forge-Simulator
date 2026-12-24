---
id: ERR-024
tipo: erro
dominio: ui
gravidade: alta
data: 2026-12-24
commit: 1707908
status: resolvido
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [src/client/Hud.luau, src/client/UiTheme.luau, docs/auditoria/mega-refino-v265-log.md]
tags: [bug, ui, mobile]
---

# ERR-024 - Pocoes truncadas e detalhe de Pets sobreposto no mobile

- **Domínio:** ui · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-24 · **Commit de referência:** `1707908` (Fase 10)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## Sintoma

No tour real da F10, os botões de compra da Loja > Poções apareciam cortados (`COMPRAR 20G` virava `COMPRAR...`) no desktop e no mobile 844×390; no mobile 667×375 o painel de detalhe de Pets empilhava `Nome`, `Raridade`, `Multiplicador`, `Status`, `Dica` e `ABRIR FUSÃO` uns sobre os outros, e a lista cortava o 3º card.

## Causa raiz

`atualizarPocoesLoja` e a criação dos cards sobrescreviam `TextScaled=false`, `TextSize=13`, `TextWrapped=false` e `TextTruncate=AtEnd` depois de `UiTheme.botao`, anulando o `UITextSizeConstraint`; o detalhe de Pets tinha posições fixas de desktop (Viewport 232×132 e rótulos em y fixos) sem adaptação à altura real do modal — a F7 só tinha previsto o encaixe no 667×375, sem captura real.

## Correção aplicada

- Removidas as sobrescritas de texto nos botões de Poções e `minTexto` reduzido de 13 para 11 em `btComprar`/`btAtivar`; preços completos validados no desktop e no mobile 844×390.
- Novo `ajustarLayoutDetalhePet(detalhe)` em `Hud.luau`: com altura de design ≥286 mantém o layout desktop; abaixo usa modo compacto com Viewport proporcional (`alturaVp = clamp(alturaConteudo - alturaRotulos - 4, 0, 132)`), 3 faixas de densidade, rótulos empilhados com `UITextSizeConstraint`, `Dica` oculta e `BtFusão` ancorado embaixo. Chamado em `montarDetalhePet`, no `AbsoluteSize`, em `aplicarLayoutResponsivo` (JanelaPets 0,78×0,92 em tela pequena), na 2ª passada de `Hud.criar` e em `Hud.alternar`.
- Recapturas no build final: 667×375 (compacto sem colisão, 3 cards em 2×2), 844×390 e desktop (layout completo) aprovadas.

## Regra preventiva

Nunca sobrescreva `TextScaled`/`TextSize`/`TextTruncate` depois de `UiTheme.botao`; todo detalhe de modal com altura fixa precisa de captura real em 667×375 e 844×390, não apenas cálculo "previsto".

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Auditoria Mega Refino v265]] · [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]] · [[ERR-027 - Cliques MCP inertes no Device Simulator e encaixe mobile so previsto]]
