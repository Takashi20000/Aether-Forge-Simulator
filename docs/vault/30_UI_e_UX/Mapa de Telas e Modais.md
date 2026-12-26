---
id: mapa-telas-modais
tipo: mapa
dominio: ui
status: ativo
versao_ref: v264
atualizado_em: 2026-12-26
arquivos_fonte: [src/client/Hud.luau, src/client/ui/DiarioPanel.luau, src/client/ui/SantuarioEterPanel.luau, src/client/ui/AlertPopupController.luau, src/client/ui/CustomPromptController.luau, src/client/gameplay/RoletaController.luau, src/client/gameplay/AdminPanel.luau, src/client/gameplay/EggHatchController.luau]
tags: [ui, mapa]
---

# Mapa de Telas e Modais

Fontes: `src/client/Hud.luau` (~7.320 L), `src/client/ui/*`, `src/client/gameplay/*`. Telas aprovadas na v263: manter sem refazer ([[Status Auditoria HUD (8 Criticos e 18 Altos)]]).

## 1. HUD e janelas do `Hud.luau`

- **`AetherHud`:** `IgnoreGuiInset=false`, `ScreenInsets=CoreUISafeInsets`, `EscalaGlobal` (UIScale) com formula de [[Safe Zones Mobile e Desktop]].
- **Pilha de topo:** `BarraTopo` -> `Anuncio` (2639) -> `Guia` -> `ChipsBuffs` (5714) -> `Alerta`. Painéis: `Botoes` (2692), `BarraMochilaHUD` (5742), `Escurecimento` (2406). Em compacto/touch a `GuiaObjetivo` fica acima da `BarraMochilaHUD` (`Position (0.5,0,1,-138)`, `AnchorPoint (0.5,1)`).
- **Backpack nativa:** oculta via `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)` enquanto qualquer modal está aberto e restaurada `true` ao fechar todos (`pcall`).
- **Pílula de recursos:** `BarraTopo` é ocultada junto com a Backpack nativa em `atualizarBackpackModal()` enquanto `algumModalAberto()` for verdadeiro (Loja, Diário, Pets, `ModalOvo`, etc.) e restaurada ao fechar; evita a pílula meio coberta atrás dos modais em 1280×720 sem mudar o layout mobile 844×390.
- **Janelas:** `JanelaCodigosHub` (5027), `DiarioPanel`, `Loja` (abas Ovos/Pocoes/Poderes?), `Roleta`, `SantuarioEterPanel`, `Admin` (somente se `AdminController.estado().Admin`), `Config`, `Gear`, `Runas`, `Presentes`, `Rebirth`, `Missoes`.
- **Exportações:** `criar`, `alternar`, `atualizar`, `mostrarAbaMissoes`, `mostrarAbaAdmin`, `aviso`, `anunciar`, `codigoOk`, `codigoErro`, `atualizarMissoes`.
- **Nota:** existem janelas legadas ocultas/inalcancaveis (`JanelaMissoes`, `JanelaPocoes`, `JanelaCodigosLegacy`) mantidas por compatibilidade; não recriar.

## 2. Painéis e modais dedicados

| Tela | Arquivo | Dimensões / detalhes |
|---|---|---|
| Diário e Coleção | `src/client/ui/DiarioPanel.luau` (~1.128 L) | abas `AbaColecao` (grade 4x3 de 12 cards de 104 px) e `AbaMissoes` |
| Santuário de Éter | `src/client/ui/SantuarioEterPanel.luau` (405 L) | janela `0.62 x 0.52` (min 340x400, max 640x440), atualiza a cada 0,25 s lendo `EterStatus` |
| Roleta da Sorte | `src/client/gameplay/RoletaController.luau` (856 L) | modal 260x240 até 800x700, `UIScale` com reserva inferior 56, roda 400x400, 8 fatias |
| Ovos (chocar) | `src/client/gameplay/EggHatchController.luau` (~1.025 L) | modal 620x340, chips de raridade, botões `UiTheme.botao`, envia `ComprarOvo` |
| Painel ADM | `src/client/gameplay/AdminPanel.luau` (896 L) | shell `PAINEL ADM`, 4 abas (Economia, Pets/Ovos, Eventos, Teleporte), chips 66x28, linhas 48 px (30 px em interruptores/recursos), títulos 18 px, scrollbar visível `(148,168,200)`, 4 recursos visíveis no dock 1280×720 |
| Alerta flutuante | `src/client/ui/AlertPopupController.luau` | Caixa lógica 380x46 em faixa central abaixo da pilha (topo → banner → chips → alerta); se já está no lugar só troca conteúdo (micro tween), senão entra por baixo (`yAlvo+10`→`yAlvo`, 0,18 s) e sai para `yAlvo+8` (0,16 s); `definirY` com clamp 8 |
| Prompt de balao | `src/client/ui/CustomPromptController.luau` | `AlwaysOnTop`, `MaxDistance=40`, nudge throttle 0,1 s contra `BarraTopo` (folga 4) e contra `GuiaObjetivo`/`BarraMochilaHUD` (folga 6, via `HudLayout.deslocamentoPrompt`/`deslocamentoPromptBaixo`); largura clamp 84–250, `GetTextSize` |
| HUD v2 (faixas) | `src/shared/HudLayout.luau`, `src/client/Hud.luau` | `BarraTopo` (pílulas + `Nivel` + `XP` + `Combo`), `Anuncio` com `larguraBanner`, `ChipsBuffs` (suprimido vazio/em conflito), `GuiaObjetivo` (topo ou rodapé acima da `BarraMochilaHUD`), `AlertaPopup`; `BarraTopo`+Backpack nativas ocultas em modais; relatório `docs/auditoria/revisao-hud-v265.md` |

- **Auto hatch / boosters:** `AutoHatchController.luau`, `EterController.luau`, `PortalController.luau` (envia `VIPComprado`), `Effects.luau` (FloatText, Popup3D, shake, swing).
- **Mapa e modo de teste:** [[Safe Zones Mobile e Desktop]] · [[Design System (UiTheme e Icones)]].

## Ligações

- [[MOC - UI e UX]] · [[Pipeline Figma para Luau]] · [[docs/qa/2026-12-20-auditoria-completa-hud|Auditoria completa da HUD]]
