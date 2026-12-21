# Lote 0 + Lote 1 — Design System, Ovos, pilha de topo, prompts e Meteoro

- **Data:** 2026-12-20/21
- **Base:** `3ceaee0` (relatório `docs/qa/2026-12-20-auditoria-completa-hud.md`)
- **Build validado:** `build.rbxlx` final gerado por `rojo build default.project.json -o build.rbxlx` após a última edição em `src/`
- **Escopo:** Lote 0 (Design System + correções de raiz) e Lote 1 (Ovos, pilha de topo, prompts/meteoro e Rebirth liberado) do roadmap da auditoria
- **Fora do escopo / intocado:** `src/client/ClientAnimationController.client.luau`; Roleta, Pets, Loja, Diário, Códigos, Runas e Admin não foram redesenhados (Lotes 2–4); **nada foi publicado** (`tools/publicar_roblox.py` não foi executado); `assets/refs-ui/`, `debug_screenshots/` e `.opencode/` fora do commit.

---

## 1. Causa raiz dos prompts invisíveis (`Vender Fragmentos` / `Rebirth`)

- `CustomPromptController.construir` criava o `BillboardGui "AetherPrompt"` com **`MaxDistance = 18`**. O balão ainda é deslocado para cima do objeto; com a câmera a ~18,5 studs do billboard (Forja e Altar), o Roblox fazia **culling** do BillboardGui: `Enabled = true` e `ProximityPromptService.PromptShown` disparando, porém `AetherPrompt.AbsoluteSize = (0,0)` e `Pilula.AbsoluteSize = (0,0)`.
- Ovo e Baú funcionavam porque o jogador ficava mais perto nesses pontos.
- **Correção (`src/client/ui/CustomPromptController.luau`):**
  - `balao.MaxDistance = 40` (a ativação continua limitada pelo `MaxActivationDistance` do `ProximityPrompt`).
  - Offset vertical limitado a `math.min(parte.Size.Y * 0.5, 2.6) + 2.2` (touch: `math.min(..., 2.0) + 1.6`) — vale também para prompts pendurados em peças grandes (Model do meteoro).
  - Prompt `Abrir Ovo`: `StudsOffsetWorldSpace` deslocado para a direita e um pouco abaixo (`X = -4.4`, `Y = -1.0` no desktop; `X = -3.6`, `Y = -0.6` no touch), para não cobrir as chances do billboard 3D do ovo.
  - `marcarOvo(ativo)` grava o atributo `PromptOvo` no `AetherHud`; o `Hud` oculta a `GuiaObjetivo` enquanto o prompt do ovo está ativo e restaura ao sair.
- **Observação de teste:** além de distância, `ProximityPromptService.PromptShown` exige que a **câmera** aponte para o objeto. Teleportar com `PivotTo` sem apontar a câmera não exibe prompt; os testes usaram câmera scriptada (`CameraType = Scriptable`).

## 2. Lote 0 — Design System e contornos

### `src/client/UiTheme.luau`

- Tokens de paleta, semântica (`sucesso`, `acao`, `aviso`, `perigo`, `info`, `premium`), raios, espaçamentos e tipografia (`12/14/16/20/28`), além de `Cartao`, `CartaoClaro`, `Borda`, `TextoSuave`, `TextoEscuro`, `CorpoBold`, `CorpoBlack`.
- **`UiTheme.glossy` corrigido:**
  - Em `GuiButton`: nunca cria `Frame` de sombra sobre o texto. O gradiente vive em um filho `Frame "BrilhoFundo"` com `ZIndex` menor (`max(0, ZIndex-1)`), `UICorner` herdado do botão, `UIGradient "Brilho"` e `UIStroke` escuro. O botão é elevado para `ZIndex >= 2` para o fundo não sumir atrás de painéis (`X` vermelho do modal de ovos).
  - Em painéis: `UIGradient` no próprio objeto + `UIStroke` de borda, sem sobrepor texto.
- **`UiTheme.botao(opcoes)`** (novo): `TextButton` com filho `Fundo` (`ZIndex` 1) + gradiente + borda escura, texto branco bold com **um** `TextStroke`, `UITextSizeConstraint` mínimo 12, estados normal/hover (clareia 14%)/disabled (fundo neutro escuro, texto claro `(210,218,230)`), `CorBase` preservado em atributo.
- **`UiTheme.estadoBotao(botao, estado, cor?)`** (novo): aplica `normal`/`hover`/`disabled`; `disabled` nunca usa texto escuro em fundo escuro.

### `src/client/Hud.luau`

- **`estilizar`**: removido o `UIStroke` contextual que duplicava o contorno do texto; `TextStrokeColor3 = (10,12,18)`.
- **`aplicarContornos` reescrita**: nunca altera `TextColor3` e nunca cria `UIStroke` em texto. Aplica `TextStroke` apenas em texto claro (`min(R,G,B) >= 0.78` e spread `<= 0.2`) com `TextSize > 13`, ou com atributo `Contorno`; respeita `SemContorno`; ignora texto pequeno (`<= 13 px`). Mantém o som de clique dos botões.
- **i18n/acentuação:** `Diário`, `Poções`, `No inventário`, `Inventário`, `SEM` → `ESGOTADO`, badge com `TextSize = 12`.
- **Rebirth liberado:** preenchimento das barras via busca recursiva (`BarraNivelFill`/`BarraOuroFill`); nível verde/ciano e ouro/âmbar vibrantes, visíveis também em progresso parcial; `BtRebirth` via `UiTheme.estadoBotao` (verde esmeralda quando liberado) + borda dourada `BordaDourada`; `Interactable` sincronizado.

### `src/client/ui/AlertPopupController.luau`

- `yAlvo` dinâmico via `AlertPopupController.definirY(y)` (mínimo 120), fundo `(14,18,28)`, texto com contorno único (`SemContorno` para não ser reprocessado) e fonte mínima 12.

## 3. Lote 1 — Ovos, pilha de topo, prompts e Meteoro

### `src/client/gameplay/EggHatchController.luau`

- Modal redesenhado: painel escuro compacto **620×340** (entrada 540×300 → 620×340), título em caixa alta (`OVO DE PEDRA`, `OVO CRISTALINO`, `OVO CÓSMICO`) em dourado, `X` vermelho glossy à direita.
- Chances em **chips coloridos por raridade** (`Comum`, `Raro`, `Épico`, `Lendário`, `Mítico`, `Cósmico`), com acentos.
- Botões `Abrir 1x`, `Abrir 3x` e `Auto: Desligado` criados via `UiTheme.botao`/`estadoBotao`, sem `🔒`; `Auto: Ligado` em ciano; sem passe os textos ficam `Ovo Triplo & Auto` / `Auto (Ovo Triplo & Auto)` em estado `disabled`.
- Cards de resultado usam `nomePetExibicao` (Fênix, Dragão, Prismático, Titã, Núcleo, Poção) e rótulo de raridade acentuado com cor de texto contrastante.
- Billboard 3D do ovo (`Etiqueta`) é **ocultado** ao abrir o modal e restaurado ao fechar (guarda `Enabled` anterior).
- Hooks de QA em Studio (`ReplicatedStorage.EggHatchQA`) mantidos: `abrir`, `animar`, `auto`, `lento`, `fechar`, `estado`.

### Pilha vertical de topo (`Hud.luau`)

- `posicionarPilhaTopo()` calcula a ordem `BarraTopo → Anuncio → GuiaObjetivo → ChipsBuffs → AlertPopupController`.
- `Anuncio`: 420 px de largura, `AutomaticSize.Y`, `TextWrapped`, texto 14, altura dinâmica (34–84 px); `Hud.anunciar` apenas faz fade e reposiciona a pilha.
- `GuiaObjetivo` desce quando o banner está visível e é ocultada perto de ovo (`PromptOvo`); `AlertPopup` acompanha a pilha via `definirY`.
- Badge do `Diário` oculto quando `0` e dígito nítido (`TextSize = 12`) quando `> 0`.

### `src/server/WorldBuilder.luau` / `src/shared/GameConfig.luau`

- Billboard do ovo baixado de 6,4 para **5,4** studs acima do `PontoOvo`; `Ovos.Cosmico.Nome = "Ovo Cósmico"`; rótulos de upgrades acentuados (`Núcleo Singularidade`, `Núcleo Máx`, `Espaço do Inventário`) sem alterar chaves/inventário.

### `src/server/GameServer.luau` (Meteoro × cristais)

- `criarBarraCristal`: placa escura (`Placa`, fundo `(8,12,20)` 0,22 + borda) atrás de `Titulo`/`Tier`/`Hp`, fontes `GothamBold` e contorno escuro único para melhorar contraste de `Tier`/`HP:`.
- Nova `ocultarBarrasCristal(centro, raio, ocultar)`: oculta os `BillboardGui "BarraCristal"` em um raio de 55 studs da cratera enquanto o meteoro está ativo e restaura ao destruir/expirar. Assim o overlay `Cristal Z*` não cobre `METEORO ETÉREO 3000/3000`.
- Prompt `Minerar Meteoro` existente confirmado em runtime (balão 166×36, `[E] Minerar Meteoro`).

---

## 4. Validação

### Gates

- `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1`: **5/5 OK** (rojo sourcemap, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`).
- `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1`: **`HANDOFF OK`**.

### Play MCP (`build.rbxlx`)

- `MessageError = 0` no console; apenas os 2 avisos esperados de DataStore em place local (`[DataManager]` e `[AdminService]`).
- Prompts confirmados em runtime (com câmera apontada e foco do Studio em foreground): Forja (`Vender Fragmentos`, balão 188×36), Altar (`Rebirth`, 104×36), Ovo (`Abrir Ovo`, com `PromptOvo = true` e `GuiaObjetivo.Visible = false`), Baú (`Abrir Códigos`, 146×36), Meteoro (`Minerar Meteoro`).
- Ovo: modal abriu para `Pedra`/`Cristalino`/`Cosmico`; `Etiqueta.Enabled = false` com modal aberto e `true` ao fechar.
- Rebirth: seed `Ouro = 15000`, `Nivel = 10` → `Nível: 10 / 10`, `Ouro: 15K / 10K`, `BtRebirth = REALIZAR REBIRTH` habilitado; barras cheias verde/dourada.
- Meteoro: barras de cristal próximas à cratera ocultas (11 `BarraCristal` com `Enabled = false`); `METEORO ETÉREO` e prompt visíveis.

### Capturas (`debug_screenshots/lote01/`, 1687×949, ignoradas pelo Git)

| Print | Resultado visual | Gemini (`gemini-3.5-flash-lite`) |
|---|---|---|
| `25_ovo_pedra.png` | OK — OVO DE PEDRA, X vermelho, chips 65%/8%/2%/25%, `Abrir 1x`/`Abrir 3x` habilitados, `Auto: Desligado` | `ok` |
| `26_ovo_cristalino.png` | OK — OVO CRISTALINO, 1K, mesmos elementos | `ok` |
| `27_ovo_cosmico.png` | OK — OVO CÓSMICO, 10K, `Abrir 3x` disabled legível (fundo neutro/texto claro) | `ok` |
| `30_ovo_prompt.png` | OK — `[E] Abrir Ovo` à direita/abaixo do billboard, sem cobrir chances; Guia oculta | `critico`* (falso positivo de sobreposição) |
| `31_forja_prompt.png` | OK — `[E] Vender Fragmentos` visível na Forja; Guia em Y=112 | `ok` |
| `32_bau_prompt.png` | OK — banner `METEORO A CAMINHO! Saia da área de impacto.` em 1 linha, Guia abaixo sem sobreposição, `[E] Abrir Códigos` visível, badge `Diário` nítido | `ok`* (nota médio de espaçamento + baixo de safe area `ADM`) |
| `33_altar_prompt.png` | OK — `[E] Rebirth` visível dentro do santuário | `medio`* (safe area mobile / hotbar pré-existentes) |
| `35_meteoro.png` | OK — `METEORO ETÉREO 2700 / 3000` abaixo da BarraTopo, `[E] Minerar Meteoro` visível, sem overlay `Cristal Z*` | `ok` |
| `19b_rebirth_liberado.png` | OK — `ALTAR DE REBIRTH (Atual: R0)`, barras Nível 10/10 e Ouro 15K/10K cheias, `REALIZAR REBIRTH` verde/dourado, fundo no santuário (sem billboard de ovo) | `ok`* (nota baixa de proximidade `ADM`/nativos) |
| `13_roleta.png` | Sem regressão do Lote 0 — Roleta intacta (painel creme legado) | `medio`* (pendências pré-existentes do Lote 2) |

\* **Falsos positivos / pendências registradas:**
- `30_ovo_prompt`: o modelo apontou sobreposição crítica do prompt sobre o billboard, mas o crop ampliado mostra a pílula abaixo e à direita, sem cobrir o cartão nem o texto de chances.
- `13_roleta`: `??` em placeholders/prêmios, hotbar sobreposta e botões apertados são problemas pré-existentes do Lote 2 — **não** foram alterados neste lote.
- `33_altar_prompt`, `19b_rebirth_liberado` e `32_bau_prompt`: críticas de safe area mobile no topo esquerdo (`ADM`/nativos Roblox) e do HUD atrás do dimmer são pré-existentes/fora do escopo; no `32` o banner fica 8 px abaixo da `BarraTopo` (sem sobreposição real na captura), com o modelo pedindo mais respiro.
- `31_forja_prompt`, `33_altar_prompt`, `35_meteoro`, `13_roleta` e `25–27` foram capturados em builds imediatamente anteriores ao build final; as únicas diferenças posteriores foram o offset do prompt de Ovo (`CustomPromptController`) e o `ZIndex >= 2` do `UiTheme.glossy`, sem efeito nessas telas. `30`, `32` e `19b` foram recapturados no build final.

## 5. Pendências (Lotes 2–4)

- **Lote 2:** Roleta (tema escuro, `??` nos prêmios, layout), Pets, Loja, Diário.
- **Lote 3:** Runas, Gear, Presentes, Códigos, Config, Santuário; validação mobile em aparelho/emulador real.
- **Lote 4:** Admin (fonte mínima 12 px, seções/acentos) e polimento final.
- **Publicação:** permanece manual (`python tools/publicar_roblox.py`) quando autorizada; **não executada nesta sessão**.
