---
id: design-system-ui-ux
tipo: referencia
dominio: ui
status: ativo
versao_ref: v264
atualizado_em: 2026-12-26
arquivos_fonte: [src/client/UiTheme.luau, src/client/Hud.luau, src/shared/HudLayout.luau, src/client/UiIcons.luau, src/shared/config/IconsConfig.luau, src/client/ui/IconeTexto.luau]
tags: [ui, design-system]
aliases: ["Design System (UiTheme e Ícones)"]
---

# Design System (UiTheme e Ícones)

Fontes: `src/client/UiTheme.luau`, `src/client/UiIcons.luau`, `src/shared/config/IconsConfig.luau`, `src/client/ui/IconeTexto.luau`. Detalhe legado: [[docs/vault/03 - Design System UI|03 - Design System UI]].

## 1. Paleta (`UiTheme.luau`)

| Token | RGB | Uso |
|---|---|---|
| `Fundo` | 18, 22, 32 | fundo de paineis/modais |
| `Cartao` | 28, 34, 48 | cartões |
| `CartaoClaro` | 36, 44, 62 | destaque de cartao/linha |
| `Borda` | 70, 88, 120 | contorno base |
| `Dourado` | 255, 205, 90 | ouro, prêmios |
| `Ciano` | 100, 225, 255 | gemas, energia, info |
| `Roxo` | 190, 120, 255 | pets, raro/premium |
| `Verde` | 110, 230, 150 | sucesso, ação positiva |
| `Vermelho` | 255, 100, 100 | perigo/erro |
| `Texto` | 255, 255, 255 | texto principal |
| `TextoSuave` | 210, 218, 230 | texto secundário |
| `TextoEscuro` | 14, 18, 26 | texto sobre fundo claro |

- **Semânticas:** `sucesso` (46,186,108) · `acao` (52,152,235) · `aviso` (255,196,64) · `perigo` (214,72,86) · `info` (120,180,255) · `premium` (156,96,235).
- A paleta do cofre Obsidian (`.obsidian/snippets/zz-aether-forge-palette.css`) reaproveita esses eixos (azul-noite, ciano `#64e1ff`, roxo `#9b7bff`, dourado `#ffcd5a`, verde `#6ee696`).

## 2. Escalas e componentes

- **Raios:** `pequeno 6 · medio 10 · grande 16 · pilula 999`. **Espaços:** `xs 4 · sm 8 · md 12 · lg 16 · xl 24`.
- **Tipografia:** `mini 12 · pequena 14 · corpo 16 · titulo 20 · destaque 28` (piso visual 12 px). Fontes: `Titulo = FredokaOne`, `Corpo = Gotham`, `CorpoBold = GothamBold`, `CorpoBlack = GothamBlack`.
- **Botão (`UiTheme.botao`):** padrão 220x48, raio 10, fundo em `Frame` atrás, gradiente vertical (topo clareia 26%, base escurece 20%), `UIStroke` 2 px `(12,15,22)` a 25% de transparência, contorno de texto `(10,12,18)` a 35%, `UITextSizeConstraint` 12–20. Hover clareia 14%; desabilitado `(52,58,74)` com texto suave; animação `Back/Out 0.18 s` escala 1,06 e saída `Quart/Out 0.16 s`.
- **Painéis (`UiTheme.glossy`):** gradiente vertical + `UIStroke` 1,5 px a 20% de transparência.
- **Números (`UiTheme.numero`):** sufixos `K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, Dc`; 2 casas abaixo de 10, 1 abaixo de 100; NaN -> `"0"`, infinito -> `"∞"`.
- **Nomes de pets (`UiTheme.nomePet`):** acentos exibidos (Dragão Prismatico -> Dragão Prismático, Fênix de Quartzo -> Fênix de Quartzo, Tita Ancestral -> Titã Ancestral).

## 3. Ícones

- `UiIcons.luau` (123 L): `TAMANHO = 28`; procura `IconsConfig.url(chave)`; se houver `rbxassetid://`, cria `ImageLabel` 28x28 `ScaleType = Fit`; se vazio, usa fallback desenhado (Frame + UIGradient) — a HUD nunca fica em branco.
- `IconsConfig.luau`: **72 chaves** geradas por `tools/pipeline_icones_gemini.py` (não editar a mao). `IconeTexto.luau` converte emoji/chave em ícone.
- Novos PNGs: ver [[Pipeline Figma para Luau]] (PNG quadrado 512x512/1024x1024, fundo transparente, sem brilho chumbado).

## 4. HUD v2 (26/12/2026)

- **Line single-fit determinístico:** `ajustarLinhaUnica(alvo, texto, fonte, larguraDesign, maximo, minimo)` em `Hud.luau` usa `TextService:GetTextSize`, `TextScaled=false`, `TextWrapped=false` e `TextSize` fixo com clamp; `reajustarTextosTopo(topo)` recalcula pílulas, `Nivel`, `XpTexto` e `Combo` em `aplicarLayoutResponsivo` e `Hud.atualizar`. Aplicado em pílulas do topo, `cardAcao`, rótulo da Roleta, `botaoLegado`, `btVender`/`piscarVenda`, `btFiltroPets` e cards de pet.
- **Por que não usar `TextScaled` em linha única:** no Roblox atual `TextScaled=true` liga `TextWrapped=true` (auto-fit quebra textos multi-palavra e corta); `TextWrapped=false` depois de `TextScaled=true` desliga o scale. `ajustarTexto` (blocos multi-linha) segue com `TextScaled=true` + `UITextSizeConstraint`.
- **CTAs e identidade:** primários `Pets`, `Loja`, `Diário`, `Poções`, `Roleta da Sorte`; secundários `Presentes`, `Códigos`, `Tempo`, `Runas`, `Config`, `Vender Agora`; emojis removidos dos CTAs; texto branco bold com contorno preto; bordas escuras + `UICorner` + gradientes.
- **Animações/UI:** `UiTheme.animacoesAtivas()` = `Preferencias.Partículas ~= false and Preferencias.Feedback ~= false` (não existe toggle `EfeitosReduzidos`); micro-interações hover/press/tap com `TweenService` cancelando o tween anterior; `garantirPulso`/`pulsoUnico` mantêm **uma única `UIScale` por `GuiObject`** (reutiliza `Pulso` ou `EscalaToque`); pulsos só em CTAs acionáveis via `HudLayout.regraBadge` (`GRÁTIS` na Roleta, resgates em Diário/Presentes, `Vender Agora` ≥90% + Mestre da Forja).
- **Mochila progressiva:** `HudLayout.estadoMochila` → normal (<75%), atenção (≥75%, `{255,205,90}`), alerta (≥90%, `{255,120,110}`), cheia (100%, `{255,96,96}`); `SaldoChip` usa a mesma regra.

## Ligações

- [[MOC - UI e UX]] · [[Mapa de Telas e Modais]] · [[Safe Zones Mobile e Desktop]] · [[Auditoria Mega Refino v265]]
