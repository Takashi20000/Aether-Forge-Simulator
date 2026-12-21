# Lote 2 — Menus principais (Roleta, Pets/Fusão, Loja, Diário) + ajustes herdados

- **Data:** 21/12/2026
- **Base:** `fd40c6b` (Lote 0/1)
- **Escopo:** `src/client/Hud.luau`, `src/client/gameplay/RoletaController.luau`, `src/client/gameplay/EggHatchController.luau`, `src/client/ui/DiarioPanel.luau`.
- **Restrições respeitadas:** `src/client/ClientAnimationController.client.luau` intocado; `tools/publicar_roblox.py` **não executado**; aprovados do Lote 0/1 preservados; Runas/Gear/Presentes/Códigos/Config/Admin não redesenhados; `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit; `--!strict` em todos os `.luau`; `luau-lsp 0/0`.
- **Evidência visual:** Play real via MCP no `build.rbxlx` final (Studio `version-f4c79f07a7ec40d0`), 13 prints widescreen 16:9 em `debug_screenshots/lote02/`.

## 1. O que mudou

### 1.1 Ajustes herdados do Lote 1 (`Hud.luau`)
- Texto branco bold + um contorno escuro em `Pets`, `Loja`, `Diário`, `Poções`, `Roleta da Sorte` e grade inferior (`Presentes`, `Códigos`, `Tempo`, `Config`, `Runas`); `Códigos` acentuado.
- Selo `GRÁTIS!` ancorado dentro do botão `Roleta da Sorte`, sem cruzar borda/gap.
- Badge do `Diário` oculto quando `0` e dígito branco nítido em círculo vermelho quando há missões/diárias.
- Chips de chance do modal de ovo ordenados por `ORDEM_RARIDADE` (`Comum → Raro → Épico → Lendário`) com `LayoutOrder` explícito e `UIListLayout.SortOrder = LayoutOrder`; `GuiaObjetivo` oculta enquanto o modal do ovo está aberto (atributo `ModalOvo`).

### 1.2 Roleta (`RoletaController.luau`, reescrita)
- Tema escuro/roxo, moldura grossa dourada, cabeçalho azul com coroa e `ROLETA DA SORTE` em caixa alta, X vermelho glossy via `UiTheme.botao`.
- Roda 400×400 com 8 fatias vibrantes, divisores/bordas douradas, centro fixo `SORTE`, ponteiro losango às 12h e emblemas por `IconsConfig.url` (fallback de sigla curta, sem `??`).
- Legenda lateral `PRÊMIOS DA RODA` com 8 itens; painel direito com `GIRAR GRÁTIS`, 3 compras em Gemas e linha Robux (`em breve`), todos via `UiTheme.botao`.
- `ZIndexBehavior.Global` para texto/ícones ficarem acima do fundo dos botões; escala responsiva com reserva de 56 px para a hotbar nativa (medido: moldura 633×527 em y=12..539, hotbar preservada).

### 1.3 Pets e Fusão (`Hud.luau`)
- Modal `SEUS PETS` com grade 188×108, cards com ícone/inicial colorida, raridade com 5 estrelas reais (`★`/`☆`), quantidade, `Marca` 28×28 de seleção.
- Detalhe com `ViewportFrame` + câmera própria (auto-enquadramento) e fallback de ícone/inicial; estado vazio centralizado com medalhão, texto e CTA `ONDE ABRIR OVOS?`; rodapé com 3 botões dentro do modal (limite de texto 12–20 px para folga lateral).
- Fusão (`MÁQUINA DE FUSÃO`) com `criarLinhaFusao`: receita `3x Normal → 1x Dourado`, multiplicadores (`x120 → x198`), linha disponível `3 disponíveis`, botão `FUNDIR` via `UiTheme.botao`, overlay vazio e atualização sem recriar linhas.

### 1.4 Loja (`Hud.luau`)
- Abas `Gamepasses`/`Poções`/`Moedas` coloridas; modal em 0.88 de altura para caber as 5 linhas de poções.
- **Gamepasses:** cards de 190 px com ícones reais (`PASS_ICONES` → `IconsConfig.url`), bullets por pass, selo `MELHOR VALOR` sem sobrepor o título, estado único (`POSSUI` **ou** `COMPRAR N R$`), botões via `UiTheme.botao`.
- **Poções:** 10 cards em 2 colunas × 5 linhas, frasco real/fallback, badge `xN`, nome acentuado, `Duração: N min`, `No inventário: N` (ou `Ativo: MM:SS`), `COMPRAR NG` e `USAR`/`ESGOTADO` (desabilitado quando 0).
- **Moedas:** grade de 6 pacotes com ícone `Ouro`/`CoroaVIP`, valores (`1.000` a `5M`), preço em R$, botão `EM BREVE` sem prompt e aviso textual de indisponibilidade; sem prompt para ID 0.

### 1.5 Diário (`DiarioPanel.luau`)
- **Coleção:** resumo e barra visível em 0/12 (trilho + borda), 5 marcos 182×84 com respiro, grade 4×3 (`CellSize = 0.25,-12 × 96`) com todos os 12 cards visíveis sem rolagem; descobertos com preview tingido pela raridade, check, raridade e `Descoberto`; bloqueados com `?`, cadeado, `??? Bloqueado` e `Abra ovos para revelar` sem corte; `DiarioConfig.ContarDescobertos` preservado.
- **Missões:** `ScrollingFrame` com `AutomaticCanvasSize.Y`, padding inferior/direito, separador e cabeçalho `DIÁRIAS DE HOJE · recompensas resgatáveis`, última linha visível no fim da rolagem, scrollbar afastada dos cards.

## 2. Prints validados (`debug_screenshots/lote02/`)

| # | Arquivo | Estado | Resultado manual |
|---|---------|--------|------------------|
| 1 | `01_hud_botoes.png` | HUD principal, sem modal | OK — textos brancos nítidos, `GRÁTIS!` dentro do botão, badge do Diário oculto (0), `Códigos` acentuado |
| 2 | `25_ovo_pedra.png` | `EggHatchQA:Invoke("abrir","Pedra")` | OK — chips `Comum 65% → Raro 25% → Épico 8% → Lendário 2%`, botões legíveis, X vermelho, Guia oculta |
| 3 | `02_pets_vazio.png` | Pets sem pets | OK — vazio centralizado na largura toda, CTA `ONDE ABRIR OVOS?`, rodapé com folga |
| 4 | `03_pets_lista.png` | 3 pets seedados | OK — 3 cards com preview, estrelas reais, detalhe 3D preenchido (`Cristalito`), rodapé com folga |
| 5 | `05_fusao.png` | 3× Golem de Rocha | OK — `3x Normal → 1x Dourado`, multiplicadores, `FUNDIR` laranja, dica no rodapé |
| 6 | `06_loja_gamepasses.png` | Todos os passes possuídos | OK — ícones reais, estado único `POSSUI`, sem `ATIVO` duplicado |
| 7 | `07_loja_gamepasses_comprar.png` | `Hud.monetizacao({Passes={}})` | OK — `COMPRAR` colorido com preço, sem estado duplicado |
| 8 | `08_loja_pocoes.png` | Aba Poções | OK — 10 cards completos (frasco, `x0`, duração, `No inventário`, `COMPRAR` + `ESGOTADO`) |
| 9 | `09_loja_moedas.png` | Aba Moedas | OK — 6 pacotes com ícone, valores, preço e `EM BREVE`, aviso superior legível |
| 10 | `10_diario_colecao.png` | 3 pets descobertos (3/12, 25%) | OK — grade 4×3, preview/check, bloqueados com `?`/cadeado, marcos com respiro, barra visível |
| 11 | `11_diario_missoes.png` | Missões — topo | OK — Capítulo 1, linhas sem sobreposição, `DIÁRIAS DE HOJE` visível, scrollbar afastada |
| 12 | `12_diario_missoes_diarias.png` | Missões — fim da rolagem | OK — última diária inteira (`Use 1 poção de boost`), scrollbar separada |
| 13 | `13_roleta.png` | Roleta aberta | OK — modal cabe na tela sem sobrepor a hotbar, 8 fatias, legenda, sem `??`, botões e X legíveis |

## 3. Análise Gemini (`gemini-3.5-flash-lite`)

- Execução: `python tools/analisar_print.py --imagem <png> --foco "..." --provedor gemini --saida json --modelo gemini-3.5-flash-lite`, com `HTTPS_PROXY`/`HTTP_PROXY`/`ALL_PROXY`/`NO_PROXY` limpos e `PYTHONIOENCODING=utf-8`.
- 13/13 chamadas retornaram JSON válido (exit 0), sem erro de cota. JSONs em `C:\Users\w\AppData\Local\Temp\opencode\lote02_vision\`.

| Print | Nota Gemini | Leitura manual |
|-------|-------------|----------------|
| `01_hud_botoes` | alto | Falso positivo: `ADM`/painel ficam abaixo dos botões nativos do Roblox (CoreGui no topo); sem sobreposição real |
| `25_ovo_pedra` | ok | Confirmado — sem problemas |
| `02_pets_vazio` | alto | Falso positivo: rodapé termina em y=793 e a hotbar começa em ~y=805; não há corte nem sobreposição |
| `03_pets_lista` | medio | Falso positivo idêntico ao `02`; o texto `Extrator Enferrujado` é a hotbar abaixo do modal |
| `05_fusao` | ok | Confirmado — só sugestão de hitbox do X (30×30 já dentro do padrão dos modais) |
| `06_loja_gamepasses` | ok | Confirmado — ícones reais e `POSSUI` único |
| `07_loja_gamepasses_comprar` | ok | Confirmado — `COMPRAR` com preços; hotbar abaixo do modal |
| `08_loja_pocoes` | critico | Falso positivo: `COMPRAR NG` e `ESGOTADO` são botões distintos com 6 px de intervalo; o segundo é o estado de `USAR` quando o inventário está em 0 (conforme auditoria: `SEM` → `ESGOTADO`). As 5 linhas cabem sem rolagem |
| `09_loja_moedas` | ok | Confirmado — sem problemas |
| `10_diario_colecao` | alto | Falso positivo: a ordem segue `DiarioConfig` (Ovo Cósmico → Cristalino → Pedra), por isso os 3 descobertos aparecem na última linha; não há inversão de lógica |
| `11_diario_missoes` | ok | Confirmado — só sugestão de afastar a scrollbar (já há 12 px de padding) |
| `12_diario_missoes_diarias` | ok | Confirmado — última linha inteira; scrollbar fora dos cards |
| `13_roleta` | ok | Confirmado — modal cabe acima da hotbar (y=12..539 em 607 px de GUI); legenda com 11 px de folga inferior |

**Conclusão:** os apontamentos críticos/altos do modelo são falsos positivos verificados nos PNGs e nas medições de runtime; nenhum corte ou sobreposição real permaneceu.

## 4. Validação técnica

- `tools/ci/verify.ps1`: **5/5** — `rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`.
- `tools/verificar_handoff.ps1`: `HANDOFF OK`.
- Play MCP (`build.rbxlx` final): console com apenas 2 avisos esperados de DataStore (`You must publish this place to the web to access DataStore.`); **`MessageError = 0`**.
- Medições de runtime: Roleta `moldura = 633×527 @ (427,12)` em GUI `1487×607` (folga de 68 px para a hotbar); Pets `Vazio` 842×434 com conteúdo centralizado; Loja 5 linhas de poções visíveis; Diário 12 cards em 4×3.
- Play encerrado ao final; Studio permanece em **Edit**.

## 5. Limitações

- Mobile/touch não foi emulado nesta rodada (sem emulador físico no MCP); a escala responsiva da Roleta foi ajustada matematicamente e validada em 1485×764.
- Compras de Game Passes/Robux foram simuladas via `Hud.monetizacao({Passes=...})`; nenhuma compra real ocorreu.
- Resultado/erro de giro da Roleta não foi capturado (depende de sorteio/temporização); o layout dos botões e do card de prêmio foi validado em código e na tela inicial.

## 6. Próximos passos

- **Lote 3:** Runas, Gear, Rebirth, Presentes, Códigos, Config e Santuário no mesmo padrão + revisão mobile (844×390 / 667×375 / 1280×720).
- **Lote 4:** Admin (fonte mínima 12 px, seções/acentos) e polimento final.
- Publicação manual (`python tools/publicar_roblox.py`) apenas quando autorizada.
