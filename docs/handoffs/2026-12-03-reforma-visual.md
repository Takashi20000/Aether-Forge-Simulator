# Reforma visual em 4 fases — registro de execução

> Sessão de 2026-12-03. Base: `docs/handoffs/2026-12-03-melhorias-visuais.md` (plano de arte) e
> `docs/handoffs/2026-12-03-tour.md` (15 tomadas do tour). Cada fase tem um loop obrigatório
> **editar → reiniciar Play → capturar com `shot.ps1` → ler o PNG → corrigir**.

## Fase 1 — mundo, ilhas, iluminação e natureza `[CONCLUÍDA]`

### 1.1 Iluminação e céu
- `Lighting`: `ClockTime = 15`, `Brightness = 1.45`, `Ambient (105,115,140)`,
  `OutdoorAmbient (130,145,170)`, `EnvironmentDiffuseScale 0.6`, `EnvironmentSpecularScale 0.8`,
  `GlobalShadows = true`, `ShadowSoftness = 0.5`.
- `Atmosphere`: `Density 0.18`, `Offset 0.15`, `Glare 0.05`, `Haze 0.55`, `Color (199,212,232)`,
  `Decay (106,118,134)`.
- `SunRays` `0.08/0.6`; `ColorCorrection` `Saturation 0.12`, `Contrast 0.08`, `TintColor (255,250,242)`;
  `Bloom` `Intensity 0.25`, `Threshold 1.35`, `Size 24`.
- `PointLight` dos dois helpers `luz` (ModelFactory e WorldBuilder) passaram a ser limitados a
  `Range <= 14` e `Brightness <= 1.2`. Isso eliminou as manchas neon na grama sem apagar os cristais.
- **Nuvens**: as 16 esferas `Tufo` (as "bolas cinzentas") foram removidas. Ficou um mar único em
  `y = -140` (`20000×4×20000`, `(198,212,236)`, transparência 0.72) mais 24 tufos achatados em anel
  (`Ball` com Y baixo) entre `y = -150` e `-206`.
- **Horizonte**: 8 `IlhaDistante_*` em anel (raio 900–1340), silhuetas escuras sem colisão.

### 1.2 Geologia das ilhas
- `Chao_Z` passou de 2 para **6 studs** de espessura, com o topo mantido em `y = 1`.
- `ModelFactory.raizRochosa` reescrita em 6 camadas (Ø `raio*2.30 → 0.35`, y −4 → −66), com
  6 estalactites e 3 veios de cristal neon.
- **Bug corrigido:** a `Camada1` tinha topo em `y = +1`, o mesmo plano do gramado — a rocha de Ø 172
  cobria a grama de 150×150 e o topo da ilha aparecia **lilás**. Agora `altura = 9`, `y = -5.5`
  (topo em `-1`), e 6 blocos `RochaBeiral` quebram o anel perfeito.
- Os 4 `Coluna_Z*` viraram `ModelFactory.obelisco` (base, fuste, faixa neon, capitel e cristal
  giratório), com pedra mais clara `(132,128,148)`.

### 1.3 Vegetação e props
- `ModelFactory.arvore(pos, escala, corCopa)` reescrita: tronco em 3 segmentos, 4 raízes, copa de
  5 esferas, ~16 studs de altura. `arbusto` e `pedra` novos.
- Por zona: 14 árvores, 10 arbustos, 8 pedras e 2 lanternas. Paleta de copa por zona
  (Z1 `58,138,76` · Z2 `48,150,152` · Z3 `126,74,176`).

### 1.4 Correção sistêmica de posicionamento
- **Causa raiz de metade dos modelos enterrados:** `WorldBuilder.decorar` usava `model:PivotTo(alvo)`
  e o `PrimaryPart` quase nunca está na base (arco do portal em `y = 12,2`, ovo em `y = 2,1`,
  altar em `y = 5`). Resultado: cada decoração afundava metade da própria altura.
- Novo `ModelFactory.assentar(modelo, pos, rotY)` assenta o **fundo do bounding box** em `pos`
  (`GetBoundingBox` → desloca o pivô → gira em torno do centro XZ). Aplicado em `decorar`,
  `cristal`, `ovo`, `arvore` e `arcoPortal`.
- `BarreiraVIP` reposicionada para `vip + (-16.5, 5.5, 0)` (centro em `y = 6.5`, dentro do piso).

### 1.5 Billboards
- Os 3 `BillboardGui` do `GameServer` (pet, meteoro, patente) saíram de `Offset` em pixels para
  **Studs** (`UDim2.fromScale`), com `StudsOffsetWorldSpace`, `AlwaysOnTop = false`,
  `LightInfluence = 0.2` e `MaxDistance` 38 (estação) / 45 (jogador). O rótulo "Nv.1 - Aprendiz"
  deixou de flutuar sobre a ilha inteira nas tomadas aéreas.

### Ferramenta de captura
- `docs/handoffs/shot.ps1` agora escolhe a **maior** janela do Studio, usa
  `PrintWindow(PW_RENDERFULLCONTENT)` e **repete a captura até a imagem ter variação de cor**
  (o viewport fica branco por alguns segundos depois do Play iniciar e o print saía vazio).
- Chamada: `powershell -ExecutionPolicy Bypass -File tools/ci/../../docs/handoffs/shot.ps1 -Nome <nome>`
  (a allowlist de `shell` dos agentes só aceita caminhos que começam com `tools/ci/`).

## Fase 2 — ModelFactory hero `[EM ANDAMENTO]`

| Item | Estado |
|---|---|
| Forja monumental (fornalha 15 studs, chaminé, boca de magma, bigorna, martelo etéreo, carrinho) | `[OK]` 24 parts |
| Portal em arco monumental (pilares Ø3, lintel, capitéis, cristais, runas) + 2 aros cruzados + sapata de 23 studs | `[OK]` |
| Altar com escadaria de 3 degraus, obelisco, feixe vertical, 4 tochas e runas | `[OK]` 20 parts |
| Cristais sem estourar (núcleo na cor da zona, transp 0.5; bloom 0.15/1.6) | `[OK]` |
| Sala VIP: piso de mármore com filetes, portal de entrada com cortina de energia, tapete, trono | `[OK]` 32 parts |
| Bancada de armeiro: tampo, painel, 3 picaretas, lâmpada de oficina, caixote | `[OK]` 15 parts |
| Ovos: manchas na cor do ovo (não brancas), etiqueta a 9 studs | `[OK]` |
| Assentamento: `casa`, `ruina`, `lanterna`, `obelisco` passaram a usar `assentar` | `[OK]` |
| Máquina de fusão (reconstruída na Entrega 5) — falta silhueta a 40 studs | pendente |

### Câmeras do tour
- `aerea`: `(150, 200, 560) → (0, 0, 180)`.
- `zona1..3`: `centro + (70, 32, -22) → centro + (0, 7, 10)`.
- `forja`: `+ (22, 16, 20) → + (0, 9, 0)` (pelo lado da boca de magma; a câmera antiga ficava atrás
  da chaminé e tapava a etiqueta); `bancada`: `+ (17, 13, 16) → + (0, 6, 0)` (pela frente — o painel
  das picaretas fica em −Z);
  `altar`: `+ (16, 14, 22) → + (0, 9, 0)`; `vip_fora`: `+ (-40, 14, -10)`;
  `vip_dentro`: a partir de `BauVIP`.
- O `LocalScript` do tour desliga `Backpack` e `PlayerList` do CoreGui (era a mochila "1 · Extrator Etéreo"
  que aparecia em toda tomada).

### Lição operacional
- `shell` dos agentes só aceita comandos que **começam** com `powershell -ExecutionPolicy Bypass -File tools/ci/`.
  Tentar `Start-Sleep`, `Test-Path` ou `Get-*` gasta a tentativa e o agente desiste sem rodar o `shot.ps1`.
  Briefing de captura deve listar **apenas** as duas linhas do `shot.ps1`.

## Fase 3 — HUD/UX `[OK]`

1. **`estilizar`**: o `TextButton` fica transparente (`BackgroundTransparency = 1`, `ZIndex = 2`,
   texto branco puro, `TextSize = 15`) e recebe um filho `Fundo` (`Frame` 1,0×1,0 com `UICorner` 8 e
   `UIGradient` vertical de +22% branco a −18% preto, `ZIndex = 1`).
   **Armadilha descoberta na captura:** `UIGradient` parenteado ao `TextButton` tinge **o próprio texto**
   — as letras ficavam cinza-apagadas. O gradiente tem que morar num `Frame` separado.
   **Segunda armadilha:** com `ZIndexBehavior` padrão (`Sibling`), um filho desenha **acima** do texto do
   pai e o `Fundo` esconderia as letras. Por isso `gui.ZIndexBehavior = Global` no `Hud.criar`.
   `UIStroke` escuro `(15,18,28)` com `ApplyStrokeMode = Contextual`, 1,5 px e transparência 0,15.
2. Pílulas de recurso: `linhaRecurso` cria `Pilha< recurso >` (canto 13, fundo `(20,26,38)` a 0,25,
   stroke na cor do recurso a 0,55); `Hud.atualizar` lê o texto por `textoRecurso()` (dois níveis).
3. Modais: `X` vermelho `(196,62,74)` no canto superior direito de cada janela e `ESC` fecha todas.
4. `BarraTopo` de 560 px fixos para 520 px com `UISizeConstraint` (400–560), `Combo` ancorado à direita.
5. `Hud.monetizacao` pinta "ADQUIRIDO" no filho `Fundo` (o `BackgroundColor3` do botão virou no-op).

Pendente (P2): ícones compostos nos 6 botões e `ViewportFrame` 3D na janela de pets.

## Fase 4 — limpeza, game feel e auditoria `[PENDENTE]`
