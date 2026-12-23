---
id: design-system-ui
tipo: referencia
dominio: ui
status: historico
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [src/client/UiTheme.luau, src/client/UiIcons.luau, src/shared/config/IconsConfig.luau, src/client/Hud.luau]
tags: [aether-forge, ui, design-system, historico]
---

# 03 - Design System UI

> [!aether-rule] Nota legada preservada (status: histórico)
> Este arquivo foi substituído pela [[000 - Home Aether Forge|Home Aether Forge v2.1]] e pelos MOCs. Mantido como histórico; não é rota principal.

Tema visual "glossy RPG" escuro consolidado nos Lotes 0–4 e publicado na **v263**. Fontes: `src/client/UiTheme.luau`, `src/client/UiIcons.luau`, `src/shared/config/IconsConfig.luau` e `aplicarLayoutResponsivo()` em `src/client/Hud.luau`.

## 1. Paleta base (`UiTheme.luau`)

| Token | RGB | Uso |
|---|---|---|
| `Fundo` | 18, 22, 32 | fundo de paineis/modais |
| `Cartao` | 28, 34, 48 | cartões |
| `CartaoClaro` | 36, 44, 62 | destaque de cartao/linha |
| `Borda` | 70, 88, 120 | contorno base |
| `Dourado` | 255, 205, 90 | ouro, prêmios, destacados |
| `Ciano` | 100, 225, 255 | gemas, energia, informação |
| `Roxo` | 190, 120, 255 | pets, raro/premium |
| `Verde` | 110, 230, 150 | sucesso, ação positiva |
| `Vermelho` | 255, 100, 100 | perigo/erro |
| `Texto` | 255, 255, 255 | texto principal |
| `TextoSuave` | 210, 218, 230 | texto secundário |
| `TextoEscuro` | 14, 18, 26 | texto sobre fundo claro |

**Cores semânticas:** `sucesso` (46,186,108), `acao` (52,152,235), `aviso` (255,196,64), `perigo` (214,72,86), `info` (120,180,255), `premium` (156,96,235).

## 2. Escalas

- **Raios (`UiTheme.raio`):** pequeno 6 · médio 10 · grande 16 · pilula 999.
- **Espacamentos (`UiTheme.espaco`):** xs 4 · sm 8 · md 12 · lg 16 · xl 24.
- **Tipografia (`UiTheme.fonte`):** mini 12 · pequena 14 · corpo 16 · título 20 · destaque 28. Piso visual de 12 px (exceções intencionais de badges 11 px registradas no Lote 4).
- **Fontes:** `Titulo = FredokaOne`, `Corpo = Gotham`, `CorpoBold = GothamBold`, `CorpoBlack = GothamBlack`.

## 3. Componentes e acabamento

- **Botão (`UiTheme.botao`):** padrão 220×48, raio 10, `BackgroundTransparency = 1` com um `Frame` `Fundo` atrás (ZIndex menor), gradiente vertical (topo clareia 26%, base escurece 20%), `UIStroke` 2 px `(12,15,22)` a 25% de transparência, texto com contorno `(10,12,18)` a 35%, `UITextSizeConstraint` mínimo 12 / máximo 20. Hover clareia 14% na cor base; desabilitado usa fundo `(52,58,74)` e texto suave.
- **Animação (`UiTheme.animar`):** hover escala 1,06 com `Back/Out 0.18 s`; saída `Quart/Out 0.16 s`.
- **Painéis (`UiTheme.glossy`):** gradiente vertical + `UIStroke` 1,5 px a 20% de transparência (botões usam 2 px a 15%).
- **Números (`UiTheme.numero`):** sufixos `K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, Dc`; 2 casas abaixo de 10, 1 abaixo de 100, 0 acima; remove zeros a direita; NaN → `"0"`, infinito → `"∞"` (mesma família de `BigNum`).
- **Nomes de pets (`UiTheme.nomePet`):** chaves ASCII do código viram nomes acentuados: `Dragao Prismatico` → Dragão Prismático; `Fenix de Quartzo` → Fênix de Quartzo; `Tita Ancestral` → Titã Ancestral.

## 4. Ícones

- `UiIcons.luau` procura `IconsConfig.url(chave)`; quando existe `rbxassetid://`, cria `ImageLabel` 28×28, `ScaleType = Fit`, sem fundo/borda. Quando a chave está vazia, cai no desenho em camadas antigo — a HUD nunca fica em branco.
- `IconsConfig.luau` e **gerado** por `tools/pipeline_icones_gemini.py` e tem 72 chaves preenchidas (Ouro, Gemas, Fragmentos, Mochila, XP, Nível, Multiplicador, Rebirth, Loja, Presentes, PasseVIP, PasseOuro, Ovos, Gear, raridades, CristalEter, Meteoro etc.). Não edite a mao: siga o pipeline e o guia [[docs/tooling/pipeline-figma|Pipeline Figma]] para novos PNGs (ex.: pacotes de `Loja > Moedas`, fitas de evento).

## 5. Safe zones e responsividade (fechado na v263)

`aplicarLayoutResponsivo()` em `Hud.luau` recalcula a HUD por `ViewportSize`, `TouchEnabled` e `escalaGlobal`:

- **Faixas:** `pequeno` se `vp.X < 900` ou `vp.Y < 540`; `muitoPequeno` se `vp.X <= 700` ou `vp.Y <= 420`.
- **BarraTopo:** largura desejada 620 (normal), 540 (pequeno), 420 (muito pequeno), 400 se `vp.X <= 700`, limitada a `min(700, vp.X - 24)` e mínimo 300; altura 112 (104 em muito pequeno); `UIScale` 1 / 0,9 / 0,82; âncora no topo central em Y=8.
- **PlayerList nativa:** reserva ~220 px a direita (`vp.X - 220`); se houver colisão real, desloca a BarraTopo com folga extra de 18 px em telas `<=700` (ou 8 px). Medido no Lote 4: 18,0 px em 667×375, 84,9 px em 844×390 e 152,8 px em 1280×720.
- **Botões de ação:** base 354×176, âncora inferior direita; margem direita 12 px (touch) / 16 px (desktop); margem inferior **162 px no touch** (zona de pulo nativa 150×150 + 12 de respiro) e 10 px no desktop; escala touch 1 (pequeno/muito pequeno) ou 0,9, desktop 0,78/0,9/1, sempre limitada pela largura/altura útil e clamp final 0,5–1.
- **Lateral:** `UIScale` 0,82 / 0,9 / 1 e deslocada para abaixo do `BtAdmin` quando o admin está visível.
- **BtAdmin:** canto superior esquerdo abaixo da BarraTopo; 58×22 em `<=700×400`, senão 72×28.
- **BarraMochilaHUD:** acima da hotbar nativa, centralizada, Y `-104` (touch) / `-92` (desktop), largura 240/300.
- **GuiaObjetivo:** visível quando `Preferencias.Guia`, texto não vazio e sem prompt de ovo ativo; em compacto/touch usa `AnchorPoint (0.5,1)` em `Position (0.5,0,1,-138)` (acima da `BarraMochilaHUD`, longe do prompt do baú) e `ChipsBuffs` sobe para `topo+6`; no desktop fica no topo (`topo+6`) com `ChipsBuffs` em `topo+34`.
- **Backpack nativa:** `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)` enquanto qualquer modal está aberto (`Hud.alternar`, Diário, Roleta, Santuário ou `ModalOvo`) e restaurada `true` quando todos fecham (via `pcall`).
- **Auditoria matemática de colisão:** `tools/qa/auditar_hud.luau` e a regra de não invadir PlayerList (`X > Viewport.X - 220` e `Y < 160`) nem a faixa central da hotbar.

## 6. Escopo e regras de evolução

- As telas aprovadas na v263 (HUD, Ovos, Roleta, Pets/Fusao, Loja, Diário, Códigos, Runas, Gear, Presentes, Rebirth, Santuário de Éter, Config e Painel ADM) **não devem ser refeitas** sem pedido explícito.
- Figma entra para telas novas e grandes (ex.: `Loja > Moedas` com Developer Products reais, passe de temporada) e para sprites/icones; o mapeamento de tokens e o fluxo de exportação estão em [[docs/tooling/pipeline-figma|Pipeline Figma]].
- Relatórios de base: [[docs/qa/2026-12-20-lote-0-1-design-system-prompts|Lotes 0–1]], [[docs/qa/2026-12-21-lote-2-menus-principais|Lote 2]], [[docs/qa/2026-12-21-lote-3-secundarios-rebirth-santuario-mobile|Lote 3]] e [[docs/qa/2026-12-21-lote-4-admin-polimento-final|Lote 4]].
