# Revisao Blender v5 — polegar opositor, animacao `minerar` e auditoria do Minicristal de Eter

- **Data:** 24/12/2026 (BRT), Blender 5.3.0 headless (`--background --factory-startup`).
- **Script:** `tools/blender_pipeline/gerar_artefatos.py` (`--variante v5`, padrao). A variante v4 continua reproduzivel com `-- --variante v4` e **nao foi sobrescrita**.
- **Log da geracao:** `debug_screenshots/tooling/gerar_v5.log` (`EXIT=0`, sem `DeprecationWarning`).
- **Resumo tecnico:** `debug_screenshots/tooling/blender_resumo_v5.json`.
- **Escopo:** correcao do typo de convencao, remocao dos `use_nodes` deprecados no pipeline, polegar opositor da luva (`LuvaPolegar`) com folga validada <= 2 mm, correcao da altura da animacao `minerar` validada por frame, variante v5 separada sem tocar nos arquivos v4 e auditoria do `MinicristalEter`. Binarios e renders sao ignorados pelo Git; este documento e os scripts ficam versionados.

## 1. Mudancas no pipeline

| Item | v4 | v5 |
|---|---|---|
| Saidas | nomes sem sufixo (`minicristal_eter.glb/.fbx`, `minerador_teste.fbx`, `aether_forge_blender_teste.blend`, `blender_resumo.json`) | sufixo `_v5` nos assets e `blender_resumo_v5.json`; v4 preservado com datas de 23/12 |
| Renders | `blender_test_render_v3.png`; `blender_closeup_mao_v4_{frente,lado,traseiro}.png` | `blender_test_render_v5.png`; `blender_closeup_mao_v5_{frente,lado,traseiro}.png`; `blender_anim_minerar_v5_contato.png` |
| Lua / mao | 4 dedos arredondados (`LuvaDedo1..4`, bevel 10 mm, 2 segmentos) | + `LuvaPolegar` (bevel 9 mm, 2 segmentos), folga medida de **1,5 mm** (`0 < folga <= 2 mm`) |
| Animacao `minerar` | Root.local.y fixo; bota afundava ate -0,063 m no frame 12 | Root.local.y positivo por chave (f1 0,015; f8 0,0125; f12 0,024; f18 0,019; f24 0,017; f30 0,015) e validacao por depsgraph |
| Blender 5.3 | `mat.use_nodes = True` e `mundo.use_nodes = True` geravam `DeprecationWarning` | guarda `if node_tree is None: use_nodes = True` em Material e World (`gerar_artefatos.py`, `limpar_meshy.py`, `gerar_cristal_eter_instavel.py`) |
| Convencao | chave com typo `correcao_escala_roblog` | `correcao_escala_roblox` |

### 1.1 Validacoes automaticas (numeros reais do resumo v5)

- `folga_luva_cabo_v4.folga_minima_m = 0.002` (2,0 mm em cada um dos 4 dedos, regra >= 1,5 mm).
- `folga_polegar_cabo_v5.folga_m = 0.0015` (1,5 mm entre a face direita do `CaboPicareta` e o `LuvaPolegar`; regra `0 < folga <= 2 mm`).
- `validacao_altura_minerar`: `min_z_m = 0.000169` no `frame_critico = 10.0`, avaliando todos os frames de 1 a 30 em passos de 0,5; regra `menor vertice do corpo >= -0,002 m`. Antes da correcao o frame 12 chegava a `-0,063 m`.
- Corpo rigado: **1.608 triangulos** (v4: 1.500; +108), 9 ossos (`Root`, `Torso`, `Head`, `Arm_L`, `Hand_L`, `Arm_R`, `Hand_R`, `Leg_L`, `Leg_R`), acoes `idle` e `minerar` (frames 1–30 @ 30 fps), dimensoes medidas no resumo `1,27 × 0,852 × 1,698 m` (~4,54 × 3,04 × 6,06 studs).
- Exportacoes: GLB do asset 57.188 B; FBX do asset 37.228 B (Kaydara 7400); FBX do rig 220.460 B com `contem_idle = true` e `contem_minerar = true`; `.blend` 149.688 B.
- `python -m py_compile` OK em `gerar_artefatos.py`, `limpar_meshy.py`, `gerar_cristal_eter_instavel.py` e nos scripts SFX da mesma rodada.

## 2. Auditoria do `MinicristalEter`

| Criterio | Valor | Veredito |
|---|---|---|
| Geometria | 744 triangulos, malha unica `MinicristalEter`, sem ossos/rig | OK para prop low-poly |
| Dimensoes | 2,533 × 2,533 × 2,539 m = ~9,05 × 9,05 × 9,07 studs (`studs = m / 0,28`) | OK, base em `Z = 0` |
| Materiais | 7: `Aether_PedraEscura`, `Aether_PedraClara`, `Aether_Ouro`, `Aether_CristalEterEscuro`, `Aether_CristalEter`, `Aether_CristalRoxo`, `Aether_CristalNucleo` | Atencao Tier C: 7 draw calls por instancia |
| Emissivos | `Aether_CristalEter`, `Aether_CristalRoxo`, `Aether_CristalNucleo` (aplicar `Neon` no Studio) | OK |
| Exportacao | GLB e FBX presentes; convencao `1 unidade = 1 m` (`ScaleUnit = Meter` no importador) | OK |
| Origem/pivo | `origem_z = 0`, base central; `PivotOffset = CFrame.new()` | OK |

**Ponto de atencao (Tier C, sem bloqueio):** o asset usa 7 materiais distintos, o que gera 7 draw calls por copia; em cena com muitas copias, consolidar por atlas de cor ou reduzir a 3–4 materiais (pedra, ouro, cristal emissivo) diminui o custo. Nao foi alterado nesta rodada para nao mudar a identidade visual aprovada nem a comparacao v3/v4.

## 3. Inspecao visual dos renders v5

Todos os renders sao 1280×720, Cycles CPU, inspecionados por `read` (e zoom 2× temporario das tres vistas da mao em `%TEMP%/v5_polegar_zoom.png`).

| Arquivo | Fase | Resolucao | Analisador | Veredito | Achados objetivos |
|---|---|---|---|---|---|
| `debug_screenshots/tooling/blender_test_render_v5.png` | F9 | 1280×720 | read | APROVADO | Cena completa: MinicristalEter a esquerda (base octogonal escura com aros dourados e espinhos ciano/roxos) e minerador a direita segurando a picareta; enquadramento limpo, sem artefatos ou cortes. |
| `debug_screenshots/tooling/blender_closeup_mao_v5_frente.png` | F9 | 1280×720 | read + zoom 2× | APROVADO | 4 dedos arredondados sobre o cabo; polegar opositor escuro visivel a direita da empunhadura, sem atravessar o cabo nem a palma; folga geometrica de 1,5 mm validada por script. |
| `debug_screenshots/tooling/blender_closeup_mao_v5_lado.png` | F9 | 1280×720 | read + zoom 2× | APROVADO | Perfil lateral mostra o polegar como bloco arredondado separado ao lado do cabo perto do pomo, oposto aos 4 dedos; sem clipping. |
| `debug_screenshots/tooling/blender_closeup_mao_v5_traseiro.png` | F9 | 1280×720 | read + zoom 2× | APROVADO | Vista de tras: 4 dedos alinhados e polegar visivel abaixo/a esquerda da empunhadura; ponta de cristal da picareta integra; sem interpenetracao. |
| `debug_screenshots/tooling/blender_anim_minerar_v5_contato.png` | F9 | 1280×720 | read | APROVADO | Frame 12 (`minerar`): minerador inclinado no golpe, ambas as botas apoiadas no chao com sombra consistente (sem afundar; `min_z = +0,000169 m`); picareta e luvas legiveis. |

## 4. Riscos e backlog

- **Tier C:** consolidar os 7 materiais do `MinicristalEter` se o asset for instanciado em massa; revisar escala real no 3D Importer do Studio em sandbox (`ScaleUnit = Meter`) quando os binarios v5 forem usados em jogo.
- **Tier C:** `validar_altura_minerar` cobre apenas `minerar` (escopo do bug); `idle` continua sem validacao automatica de piso.
- **Tier C:** `limpar_meshy.py` e `gerar_cristal_eter_instavel.py` receberam apenas os guards de `use_nodes`; os renders desses scripts nao foram regerados nesta rodada.
- **Nao alterado por trava:** `ClientAnimationController.client.luau` continua intocado; nenhum `rbxassetid://` foi inventado.
