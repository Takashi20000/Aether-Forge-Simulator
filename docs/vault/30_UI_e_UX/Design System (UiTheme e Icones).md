---
id: design-system-ui-ux
tipo: referencia
dominio: ui
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/client/UiTheme.luau, src/client/UiIcons.luau, src/shared/config/IconsConfig.luau, src/client/ui/IconeTexto.luau]
tags: [ui, design-system]
---

# Design System (UiTheme e Icones)

Fontes: `src/client/UiTheme.luau`, `src/client/UiIcons.luau`, `src/shared/config/IconsConfig.luau`, `src/client/ui/IconeTexto.luau`. Detalhe legado: [[docs/vault/03 - Design System UI|03 - Design System UI]].

## 1. Paleta (`UiTheme.luau`)

| Token | RGB | Uso |
|---|---|---|
| `Fundo` | 18, 22, 32 | fundo de paineis/modais |
| `Cartao` | 28, 34, 48 | cartoes |
| `CartaoClaro` | 36, 44, 62 | destaque de cartao/linha |
| `Borda` | 70, 88, 120 | contorno base |
| `Dourado` | 255, 205, 90 | ouro, premios |
| `Ciano` | 100, 225, 255 | gemas, energia, info |
| `Roxo` | 190, 120, 255 | pets, raro/premium |
| `Verde` | 110, 230, 150 | sucesso, acao positiva |
| `Vermelho` | 255, 100, 100 | perigo/erro |
| `Texto` | 255, 255, 255 | texto principal |
| `TextoSuave` | 210, 218, 230 | texto secundario |
| `TextoEscuro` | 14, 18, 26 | texto sobre fundo claro |

- **Semanticas:** `sucesso` (46,186,108) · `acao` (52,152,235) · `aviso` (255,196,64) · `perigo` (214,72,86) · `info` (120,180,255) · `premium` (156,96,235).
- A paleta do cofre Obsidian (`.obsidian/snippets/zz-aether-forge-palette.css`) reaproveita esses eixos (azul-noite, ciano `#64e1ff`, roxo `#9b7bff`, dourado `#ffcd5a`, verde `#6ee696`).

## 2. Escalas e componentes

- **Raios:** `pequeno 6 · medio 10 · grande 16 · pilula 999`. **Espacos:** `xs 4 · sm 8 · md 12 · lg 16 · xl 24`.
- **Tipografia:** `mini 12 · pequena 14 · corpo 16 · titulo 20 · destaque 28` (piso visual 12 px). Fontes: `Titulo = FredokaOne`, `Corpo = Gotham`, `CorpoBold = GothamBold`, `CorpoBlack = GothamBlack`.
- **Botao (`UiTheme.botao`):** padrao 220x48, raio 10, fundo em `Frame` atras, gradiente vertical (topo clareia 26%, base escurece 20%), `UIStroke` 2 px `(12,15,22)` a 25% de transparencia, contorno de texto `(10,12,18)` a 35%, `UITextSizeConstraint` 12–20. Hover clareia 14%; desabilitado `(52,58,74)` com texto suave; animacao `Back/Out 0.18 s` escala 1,06 e saida `Quart/Out 0.16 s`.
- **Paineis (`UiTheme.glossy`):** gradiente vertical + `UIStroke` 1,5 px a 20% de transparencia.
- **Numeros (`UiTheme.numero`):** sufixos `K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, Dc`; 2 casas abaixo de 10, 1 abaixo de 100; NaN -> `"0"`, infinito -> `"∞"`.
- **Nomes de pets (`UiTheme.nomePet`):** acentos exibidos (Dragao Prismatico -> Dragão Prismático, Fenix de Quartzo -> Fênix de Quartzo, Tita Ancestral -> Titã Ancestral).

## 3. Icones

- `UiIcons.luau` (123 L): `TAMANHO = 28`; procura `IconsConfig.url(chave)`; se houver `rbxassetid://`, cria `ImageLabel` 28x28 `ScaleType = Fit`; se vazio, usa fallback desenhado (Frame + UIGradient) — a HUD nunca fica em branco.
- `IconsConfig.luau`: **72 chaves** geradas por `tools/pipeline_icones_gemini.py` (nao editar a mao). `IconeTexto.luau` converte emoji/chave em icone.
- Novos PNGs: ver [[Pipeline Figma para Luau]] (PNG quadrado 512x512/1024x1024, fundo transparente, sem brilho chumbado).

## Ligacoes

- [[MOC - UI e UX]] · [[Mapa de Telas e Modais]] · [[Safe Zones Mobile e Desktop]]
