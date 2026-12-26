---
id: ERR-031
tipo: erro
dominio: ui
gravidade: alta
data: 2026-12-25
commit: não confirmado em Git
status: resolvido
versao_ref: v265
atualizado_em: 2026-12-26
arquivos_fonte: [src/client/ui/CustomPromptController.luau, src/client/Hud.luau, src/shared/HudLayout.luau, src/client/ui/AlertPopupController.luau, tests/hud-layout-v265.spec.luau]
tags: [bug, ui, hud, mobile, prompts, faixas, qa]
---

# ERR-031 - Nudge do prompt com sinal invertido e faixas touch sem supressao

- **Domínio:** ui · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-25 · **Commit de referência:** não confirmado em Git (branch `feat/mega-refino-v265`, base `0ebe4bb`)
- **Versão de referência:** v265 (pré-publish)

## Sintoma

Em 844×390 o balão `[E] Abrir Códigos` sobrepunha a borda inferior da `BarraTopo` (~10 px) e em 667×375 ~4–9 px; o cálculo de nudge parecia existir, mas nunca deslocava o balão. Em 667×375, o banner `METEORO A CAMINHO!` cruzava o prompt e ficava parcialmente atrás do cluster direito; com banner + toast, o toast invadia a faixa do guia e/ou da mochila.

## Causa raiz

- Em `CustomPromptController.ajustarContraTopo`, `pixelsPorStud = base.Y - umStudAbaixo.Y` era **negativo** (abaixo no mundo = maior Y na tela), e o guard `if pixelsPorStud <= 0.5 then return end` encerrava sempre o cálculo: `nudgeAlvo` ficava 0 e `StudsOffsetWorldSpace` nunca mudava.
- O banner tinha largura fixa (420 design ≈ 286 px) e não desviava do prompt nem encurtava entre `Lateral` e `Botoes` no 667×375.
- `distribuirTopo` só conhecia a pilha superior; em touch o `GuiaObjetivo` fica no rodapé acima da mochila, e `ChipsBuffs` vazio ainda ocupava faixa; o toast podia invadir ambos.

## Correção aplicada

- Sinal corrigido: `pixelsPorStud = umStudAbaixo.Y - base.Y` (positivo). Nudge contra o topo com folga 4, `minNudge = -14`, máximo `alturaOffset + 0.3`, até 2 iterações via `HudLayout.deslocamentoPrompt`; depois, se não for ovo, coleta obstáculos visíveis (`GuiaObjetivo`, `BarraMochilaHUD`) e sobe via `HudLayout.deslocamentoPromptBaixo` (folga 6), re-checando o topo.
- `HudLayout.distribuirTopo` passou a desviar do prompt ativo; nova `HudLayout.larguraBanner` encurta o banner entre os clusters (667: 194 px físicos, 2 linhas centralizadas com `TextXAlignment = Center`; 844/desktop mantêm 420 design).
- `HudLayout.guiaAcimaDaMochila(mochila, larguraTela, larguraGuia, alturaGuia, folga)` e `colide` no cálculo do rodapé; `chipsSuprimido` oculta `ChipsBuffs` sem conteúdo ou quando a pilha com chips ultrapassa `mochilaY - 4`; `guiaSuprimida` oculta o guia quando o toast o invade; `Hud.aviso` e o loop 5 Hz re-executam `posicionarPilhaTopo` também em transições de alerta.
- `AlertPopupController.mostrar`: se o toast já está no lugar (`jaNoLugar`), só troca o conteúdo com micro tween, sem cruzar a `BarraTopo`; entrada por baixo (`yAlvo+10` → `yAlvo`) e saída para `yAlvo+8`.
- `Hud.retanguloPromptAtivo` corrigido para o centro real do `BillboardGui` (padding +12 e centro projetado).
- Cobertura Lune: `deslocamentoPrompt`, `deslocamentoPromptBaixo`, `larguraBanner`, `guiaAcimaDaMochila`, `distribuirTopo` e `distribuirRodape` em `tests/hud-layout-v265.spec.luau` (15 testes novos na suíte, total 92).

## Regra preventiva

Teste o sinal tela↔mundo com dois pontos no Play e audite AABB de topo, banner, toast, guia, mochila e clusters em 667/844/1024/1280.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[WIN-022 - HUD v2 com auditoria numerica multi-viewport e 92 testes puros]]
- [[ERR-030 - TextScaled com TextWrapped forcado quebrava linhas e cortava textos do HUD]] · [[ERR-016 - Botoes glossy Roleta creme e prompts invisiveis na HUD]]
- Relatório: `docs/auditoria/revisao-hud-v265.md`
