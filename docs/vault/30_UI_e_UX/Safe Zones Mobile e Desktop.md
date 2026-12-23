---
id: safe-zones
tipo: referencia
dominio: ui
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [src/client/Hud.luau, tools/qa/auditar_hud.luau, docs/qa/2026-12-21-lote-4-admin-polimento-final.md]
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

## Ligações

- [[MOC - UI e UX]] · [[Mapa de Telas e Modais]] · [[Status Auditoria HUD (8 Criticos e 18 Altos)]]
