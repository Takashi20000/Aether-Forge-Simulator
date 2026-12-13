# Ilhas, Estações e Portais

Mapa construído 100% em Luau por `src/server/WorldBuilder.luau` (nada de Toolbox).

## Zonas

| Zona | Nome | Nível | Ponto de interesse |
|---|---|---|---|
| Z1 | Clareira da Forja | 1 | Forja, Hub Central, baú de códigos, bancada de Gear |
| Z2 | Vale Cristalino | 5 | Santuário de Éter, ovos Cristalinos, fusão |
| Z3 | Núcleo Abissal | 10 | Cristais de alto tier, ovos Cósmicos |

## Estações e placas (`BillboardGui`)

Todas as placas usam texto branco com `TextStroke` preto, `TextScaled` e `UITextSizeConstraint`,
centralizadas sobre a peça: `ALTAR DE REBIRTH`, `FORJA`, `BANCADA DE GEAR`, `MÁQUINA DE FUSÃO`,
`SANTUÁRIO DE ÉTER`, `CÓDIGOS & PRÊMIOS`, `BAÚ VIP`, `PORTAL` e os pedestais de ovos.

## Pontos fixos

- **Baú de códigos:** `(6, 1, 10)` no Hub Central, com anel neon pulsante e `ProximityPrompt` de alcance 12.
- **Baú VIP:** na sala octogonal da Área VIP, com barreira amarela translúcida e `15 Gemas / 3 h`.
- **Cristal de Éter:** Santuário na Zona 2, concede buff `x1,5` temporário.
- **Portais:** preenchem toda a abertura até a viga superior; requisitos somem após o desbloqueio permanente.

## Atmosfera (v2.4.0)

`Lighting`, `Atmosphere`, `SunRaysEffect`, `ColorCorrectionEffect` e `Bloom` já existiam; a v2.4.0
adiciona `LuzBioma_Z1` (âmbar), `LuzBioma_Z2` (azul) e `LuzBioma_Z3` (violeta) — `PointLight`
invisível, sem sombras, `Range 85`, `Brightness 0.55`.
