---
id: ERR-030
tipo: erro
dominio: ui
gravidade: alta
data: 2026-12-26
commit: não confirmado em Git
status: resolvido
versao_ref: v265
atualizado_em: 2026-12-26
arquivos_fonte: [src/client/Hud.luau, src/client/gameplay/RoletaController.luau, src/client/gameplay/AdminPanel.luau, tests/hud-layout-v265.spec.luau]
tags: [bug, ui, hud, tipografia, mobile, qa]
---

# ERR-030 - TextScaled com TextWrapped forcado quebrava linhas e cortava textos do HUD

- **Domínio:** ui · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-26 · **Commit de referência:** não confirmado em Git (branch `feat/mega-refino-v265`, base `0ebe4bb`)
- **Versão de referência:** v265 (pré-publish)

## Sintoma

Em 844×390 e 667×375, textos de linha única do HUD quebravam ou cortavam: pílulas do topo (`Ouro:`, `Gemas:`, `Rebirth` sem valor), `Roleta da Sorte` em duas linhas, cards de pet com `Guardião de Mag…` e `Comum…` (perdendo estrelas), `Vender Agora` vazando a caixa e botões de modal truncados. Em desktop o defeito aparecia como fonte grande demais para o retângulo.

## Causa raiz

No Roblox atual, `TextScaled = true` liga automaticamente `TextWrapped = true`. O auto-fit com wrap prefere quebrar textos de várias palavras em duas linhas a reduzir a fonte, cortando o conteúdo. A primeira tentativa de correção (setar `TextWrapped = false` depois de `TextScaled = true`) **desliga o TextScaled**: a fonte fica fixa no `TextSize` configurado, sem encolher, e vaza a caixa. O problema foi agravado porque `EscalaGlobal` (0,68 em desktop/844/667; 0,7496 no tablet; 0,859 em 1280×720) reduz o tamanho físico dos literais de design (12 px → ~8,2 px), então os textos precisam caber de forma determinística na largura de design.

## Correção aplicada

- `ajustarLinhaUnica(alvo, texto, fonte, larguraDesign, maximo, minimo)` em `src/client/Hud.luau`: fixa `TextScaled = false`, `TextWrapped = false`, remove `UITextSizeConstraint`, mede com `TextService:GetTextSize(texto, maximo, fonte, Vector2.new(10000, 100))` e reduz o `TextSize` proporcionalmente (`math.floor(maximo * largura / medida.X)`) com clamp `[minimo, maximo]`.
- `reajustarTextosTopo(topo)` recalcula as pílulas, `Nivel`, `XpTexto` e `Combo` a cada `aplicarLayoutResponsivo` e `Hud.atualizar`.
- Aplicado em pílulas do topo, `Nivel`, `XpTexto`, `Combo`, `cardAcao`, rótulo da Roleta, `botaoLegado`, `btVender`/`piscarVenda`, `btFiltroPets` e cards de pet (nome/selo/multiplicador/quantidade).
- `ajustarTexto` voltou ao original (`TextScaled = true` + constraint); as linhas `TextWrapped = false` adicionadas em `AdminPanel` e `RoletaController` foram removidas; `TextService` adicionado ao topo do `Hud.luau`.

## Regra preventiva

Prefira fonte fixa medida com `TextService:GetTextSize` (`ajustarLinhaUnica`); nunca use `TextWrapped=false` depois de `TextScaled=true`.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[WIN-022 - HUD v2 com auditoria numerica multi-viewport e 92 testes puros]]
- [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]] · [[ERR-024 - Pocoes truncadas e detalhe de Pets sobreposto no mobile]]
- Relatório: `docs/auditoria/revisao-hud-v265.md`
