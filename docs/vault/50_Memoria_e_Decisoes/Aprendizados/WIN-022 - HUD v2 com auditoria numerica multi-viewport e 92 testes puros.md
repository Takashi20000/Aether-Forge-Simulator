---
id: WIN-022
tipo: acerto
dominio: ui
data: 2026-12-26
commit: não confirmado em Git
status: ativo
versao_ref: v265
atualizado_em: 2026-12-26
arquivos_fonte: [src/shared/HudLayout.luau, src/client/Hud.luau, src/client/UiTheme.luau, src/client/ui/CustomPromptController.luau, src/client/ui/AlertPopupController.luau, tests/hud-layout-v265.spec.luau, docs/auditoria/revisao-hud-v265.md]
tags: [acerto, ui, hud, mobile, layout, testes, qa]
---

# WIN-022 - HUD v2 com auditoria numerica multi-viewport e 92 testes puros

- **Domínio:** ui · **Data:** 2026-12-26 · **Commit de referência:** não confirmado em Git (branch `feat/mega-refino-v265`, base `0ebe4bb`)
- **Versão de referência:** v265 (pré-publish)

## O que funcionou

A revisão do HUD extraiu as regras de layout para um módulo puro (`src/shared/HudLayout.luau`: `retangulo`, `colide`, `distribuirTopo`, `distribuirRodape`, `estadoMochila`, `regraBadge`, `escalaGlobal`, `geometriaTopo`, `textoEfetivo`, `deslocamentoPrompt`, `deslocamentoPromptBaixo`, `larguraBanner`, `guiaAcimaDaMochila`), coberto por 15 testes Lune novos (`tests/hud-layout-v265.spec.luau`; suíte 92/92). Os clientes ficaram finos: `CustomPromptController` aplica nudge contra topo/rodapé, `AlertPopupController` entra por baixo e evita cruzar a `BarraTopo`, `Hud.posicionarPilhaTopo` usa `distribuirTopo`/`distribuirRodape` com supressão de chips/guia, e `Hud` centralizou `ajustarLinhaUnica`/`reajustarTextosTopo` para textos de linha única. O `UiTheme` unificou animações (`animacoesAtivas`, micro-interações com `TweenService`, UIScale única via `garantirPulso`) e pulsos apenas em CTAs acionáveis (`regraBadge`). A auditoria de Play real mediu `AbsolutePosition/AbsoluteSize`, `TextFits`, projeção `WorldToViewportPoint` e AABB em 5 viewports (desktop, 1280×720, tablet 1024×768, 844×390, 667×375), com 14 prints `*_hudv2.png` aprovados por leitura direta + números.

## Por que deu certo

- Regras puras testáveis no Lune cobrem os números exatos do 667×375 (banner, prompt, chips, guia, mochila, toast) sem depender do Studio.
- A auditoria numérica no Play pegou regressões que a leitura visual isolada deixou passar: sinal invertido do nudge (prompt sobre a `BarraTopo`), pílulas cortadas após a tentativa de `TextWrapped = false`, banner atrás do cluster direito e conflito toast × guia no 667.
- O piso de literais ≥12 px (`auditar_projeto.py`) foi mantido, e a escala física real (`EscalaGlobal` 0,68/0,7496/0,859) foi tratada com ajuste determinístico em vez de auto-fit com wrap.
- Os testes de regressão existentes (77) mais os 15 novos fecham 92/92; `verify.ps1` 5/5, `auditar_projeto.py` 8/8 e o Play final mantiveram Bug 1/Bug 2/Runa de Velocidade/`VersaoExibicao`/`ProcessReceipt` inerte.

## Quando repetir

Helper puro no Lune, auditoria AABB via `execute_luau` nos 5 viewports e leitura de todos os PNGs finais.

## Referência

- `docs/auditoria/revisao-hud-v265.md`, `docs/auditoria/mega-refino-v265-log.md`; `src/shared/HudLayout.luau`; `tests/hud-layout-v265.spec.luau`; prints `*_hudv2.png` em `.opencode/screenshots/tour/`.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[Auditoria Mega Refino v265]]
- [[ERR-030 - TextScaled com TextWrapped forcado quebrava linhas e cortava textos do HUD]] · [[ERR-031 - Nudge do prompt com sinal invertido e faixas touch sem supressao]]
- [[WIN-009 - Auditoria HUD de 45 estados e 39 prints com visao]] · [[WIN-021 - Validador puro de mineracao e reconciliacao idempotente com Play real]]
