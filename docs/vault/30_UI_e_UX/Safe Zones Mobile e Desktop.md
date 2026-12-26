---
id: safe-zones
tipo: referencia
dominio: ui
status: ativo
versao_ref: v264
atualizado_em: 2026-12-26
arquivos_fonte: [src/client/Hud.luau, src/shared/HudLayout.luau, src/client/ui/CustomPromptController.luau, src/client/ui/AlertPopupController.luau, tools/qa/auditar_hud.luau, docs/auditoria/revisao-hud-v265.md]
tags: [ui, qa]
---

# Safe Zones Mobile e Desktop

Fonte: `aplicarLayoutResponsivo()` em `src/client/Hud.luau` (por volta de `:2198-2300`), auditoria matemática em `tools/qa/auditar_hud.luau`, medições do Lote 4 em `docs/qa/2026-12-21-lote-4-admin-polimento-final.md:68-72`.

## 1. Escala global

```text
EscalaGlobal = clamp(min(vp.X / 1366, (vp.Y - inset.Y) / 768), 0.68, 1)
touch: EscalaGlobal limitada a 0.9
```

- `AetherHud` usa `IgnoreGuiInset=false` e `ScreenInsets = CoreUISafeInsets`.
- **Faixas:** `pequeno` se `vp.X < 900` ou `vp.Y < 540`; `muitoPequeno` se `vp.X <= 700` ou `vp.Y <= 420`.

## 2. Reservas e medidas

- **PlayerList nativa:** faixa `X > ViewportSize.X - 220` e `Y < 160` e proibida para a HUD. `BarraTopo` e deslocada com folga extra de 18 px em `vp.X <= 700` (senão 8 px).
- **BarraTopo:** largura desejada 620 (normal) / 540 (pequeno) / 420 (muito pequeno) / 400 se `vp.X <= 700`; clamp em `min(700, vp.X - 24)` e mínimo 300; altura 112 (104 em muito pequeno); `UIScale` 1 / 0,9 / 0,82.
- **Botões de ação (base 354x176):** margem direita `12 / escalaGui` (touch) ou `16 / escalaGui` (desktop); margem inferior **`162 / escalaGui` no touch** (zona de pulo nativa 150 + 12 de respiro) e **10 px no desktop**.
- **`BtAdmin`:** 58x22 em `<=700x400`, senão 72x28.
- **BarraMochilaHUD:** acima da hotbar nativa, centralizada; Y `-104` (touch) / `-92` (desktop); largura 240/300.
- **GuiaObjetivo em compacto/touch:** `AnchorPoint (0.5,1)`, `Position (0.5,0,1,-138)`, acima da `BarraMochilaHUD` e longe do prompt do baú; em 844×390 mediu centro 265,199 (313×19) com mochila em 340,226 (163×15), e em 667×375 guia 181,184 (303×19) com mochila 251,211 (163×15) — folga de 8 px e sem cruzar `Abrir Códigos`.
- **Backpack nativa:** oculta com `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)` enquanto qualquer modal está aberto e restaurada `true` ao fechar todos (Play: `true` → `false` com modal → `true` ao fechar; `pcall` evita travar a mochila em erro).
- **Faixa da hotbar (auditoria):** proibido invadir `|centroX - vp.X/2| < 340` e `Y + altura > vp.Y - 90` (painéis no canto inferior direito não contam).

## 3. Medições reais (Lote 4)

| Viewport | Folga da PlayerList |
|---|---:|
| 667x375 (mobile pequeno) | 18,0 px |
| 844x390 (mobile paisagem) | 84,9 px |
| 1280x720 (desktop) | 152,8 px |

- **Regra de evidência:** prints sempre em **16:9** (sem F11), com HUD auditada; capturas com docks espremendo a viewport não valem. Ver [[Checklist Pre-Publish e Smoke Test]] e `docs/tooling/guia-obsidian.md`.
- Posição de HUD em 667x375/844x390/1280x720 deve continuar sem sobreposição após qualquer mudança (regate: `tools/qa/auditar_hud.luau`).

## 4. Faixas e nudge — HUD v2 (26/12/2026)

- **Escala real medida:** `EscalaGlobal` (UIScale filho direto do `AetherHud`) = **0.68** no desktop `default` (vp 1096×452), 844×390 (vp 843×370) e 667×375 (vp 666×355); **0.7496** no tablet 1024×768 (vp 1024×748, gui 1024×690); **0.859** em 1280×720 (vp 1279×718, gui 1279×660). `BarraTopo` tem `UIScale` 1.08. Literal de 12 px ≈ 8,2 px físicos a 0.68 (piso de literais ≥12 px mantido em `auditar_projeto.py`).
- **Regra pura (`src/shared/HudLayout.luau`):** `distribuirTopo` (pilha topo → banner → chips → alerta, desviando do prompt `[E]` ativo), `distribuirRodape` (mochila, guia e aviso), `larguraBanner` (encurta entre `Lateral` e `Botoes` com folga 10; 667: 193,8 px físicos, 2 linhas centradas), `guiaAcimaDaMochila`, `deslocamentoPrompt`/`deslocamentoPromptBaixo`, `estadoMochila`, `regraBadge`, `escalaGlobal`, `geometriaTopo`, `textoEfetivo`, `colide`.
- **Prompt `[E]`:** `CustomPromptController` aplica nudge via `RenderStepped` throttle 0,1 s: desce até folga 4 px da `BarraTopo` (`minNudge=-14`; máx `alturaOffset+0.3`) e sobe se colidir com `GuiaObjetivo`/`BarraMochilaHUD` (folga 6). Sinal correto: `pixelsPorStud = umStudAbaixo.Y - base.Y`. Medido em 844 e 667: pill 82,9..114,9 (folga 4,1 px do topo 78,8); desktop: 107,9..143,9.
- **Faixas medidas (px físicos):** 844 — `BarraTopo` 281,4,5,4 279,1×73,4; `GuiaObjetivo` 217,5,199,1 408×19; `BarraMochilaHUD` 336,7,224,3 169,5×17,0 (folga 8,2); `Botoes` 590,7,26,4 240,7×123,8; `Lateral` 8,2,118,3 154,2×80,8. 667 — `BarraTopo` 163,6,5,4 264,4×73,4; `Botoes` 440,4,25,1 214×110; com banner `Anuncio` 236,1,124,4 193,8×24,1 (10,5 px livre de `Botoes`; 9,5 do prompt); `GuiaObjetivo` 129,184,1 408×19; `BarraMochilaHUD` 250,8,209,8 164,4×16,4; com banner+toast `AlertaPopup` 203,8,159,8..191,1 (guia suprimido; folga 18,8 até a mochila). 1024×768 — `BarraTopo` 278,9,6,0 464,8×78,0; guia 565,6 × mochila 593,5 (folga 6,9); prompt 236,1..268,1. 1280×720 — `BarraTopo` 373,6,9 532,8×89,4; guia topo 103,1 × alerta 164,1.
- **Supressão em touch:** `chipsSuprimido` oculta `ChipsBuffs` sem conteúdo ou quando a pilha com chips ultrapassa `mochilaY-4`; `guiaSuprimida` oculta o guia quando o toast o invade (folga 4) e restaura ao liberar; `Hud.aviso` e loop 5 Hz re-executam `posicionarPilhaTopo`.
- **Toast (`AlertPopupController`):** caixa lógica 380×46 em faixa central; se já está no lugar, só troca conteúdo (micro tween de transparência), sem cruzar a `BarraTopo`; entrada por baixo (`yAlvo+10`→`yAlvo`, 0,18 s) e saída `yAlvo+8` (0,16 s).
- **Popups 3D/tela:** `Effects.popup3d` 7→13 studs (acima da `BarraCristal` 4.4); `COMBO` de tela em Y 0.58; `BarraTopo.Combo` no topo direito; `Etiqueta` do Meteoro acima do topo da rocha (+1.6 studs; `AlwaysOnTop`, `MaxDistance=42`; relY 119,2..181,2 medido no desktop).

## Ligações

- [[MOC - UI e UX]] · [[Mapa de Telas e Modais]] · [[Status Auditoria HUD (8 Criticos e 18 Altos)]] · [[Auditoria Mega Refino v265]] · [[ERR-030 - TextScaled com TextWrapped forcado quebrava linhas e cortava textos do HUD]] · [[ERR-031 - Nudge do prompt com sinal invertido e faixas touch sem supressao]]
