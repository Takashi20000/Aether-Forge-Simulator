# Pipeline Blender → Roblox (Aether Forge)

Status desta rodada (24/12/2026): **variante v5 do `MineradorCorpo` e do `MinicristalEter`** gerada sem sobrescrever os arquivos v4 (ver `docs/tooling/revisao-blender-v5.md`): polegar opositor `LuvaPolegar` com bevel de 9 mm/2 segmentos e folga validada de **1,5 mm** (`<= 2 mm`), animacao `minerar` sem afundamento das botas (`min_z = +0,000169 m`, validacao por depsgraph em passos de 0,5 frame), `1.608` tris no corpo, guards de `use_nodes` para Blender 5.3 (sem `DeprecationWarning`) e tipografia `correcao_escala_roblox`. Rodada anterior (23/12/2026): **Blender 5.3.0 + MCP for Blender v2.7.0 (addon 2.11, protocolo 23) conectados**, com **15 skills core Blender (MIT)** instaladas localmente de forma controlada (ver secao 1.1 e `docs/tooling/blender-skills-core.md`). Rodada v3.1: `MineradorCorpo` **v4** (1.500 tris, 4 dedos da luva arredondados com bevel de 10 mm em 2 segmentos e folga geométrica validada de **2 mm** até o cabo; close-ups frente/lado/trás) e `CristalEterInstavel` **v3.1** (1.170 tris, 14,64×14,32×11,53 studs, anel com folga geométrica mínima de **0,1335 m**) com renders frente/trás/lado/topo/comparativo. Para malhas orgânicas geradas no Meshy, o guia complementar é `docs/tooling/pipeline-hibrido-meshy.md` (`tools/blender_pipeline/limpar_meshy.py`). Nenhum `rbxassetid://` foi inventado, nenhum arquivo em `src/` foi alterado e a versao publicada **v264** segue intacta.

## 1. O que foi validado

- Blender instalado em `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` (fora do PATH).
- Pacote oficial no PyPI: `mcp-for-blender` 2.7.0 (o antigo `blender-mcp` 2.0.0 e apenas um wrapper que instala o novo). Repositorio oficial: `https://github.com/ahujasid/mcp-for-blender` (o repo `ahujasid/blender-mcp` e redirecionado/legado).
- Addon instalado/atualizado com `uvx mcp-for-blender install-addon` e habilitado via Blender headless (`--background --python` + `bpy.ops.wm.save_userpref()`); o registro antigo `blender_mcp_addon` foi substituido por `blender_mcp`.
- Servidor local ativo em `127.0.0.1:9876`. Chamadas MCP reais pelo OpenCode:
  - `get_addon_status` → `up_to_date: true`, `protocol_version: 23`, `addon_version: [2, 11]`, `blender_version: 5.3.0`.
  - `get_scene_info` → cena com Camera/Light/Cube.
  - `execute_blender_code` → criou o objeto `AetherMCP_Teste` (cubo 0.25 em `Z=0.125`, propriedade `origem="OpenCode MCP smoke test"`) e a cena passou a listar 4 objetos.
- Render de teste inspecionado visualmente em `debug_screenshots/tooling/blender_test_render.png` (1280×720, Cycles CPU 40 samples): minicristal ciano/roxo com base octogonal e aro dourado a esquerda; minerador blocky com picareta erguida a direita.

### 1.1 Skills core Blender (MIT, uso controlado)

- Origem externa: `arjun988/blender-skills` (`https://github.com/arjun988/blender-skills`, licença **MIT**, `v1.3.0` com 95 skills, commit `7b6c2b12b00c9774d4e504f785db32ce9761f250`). Clone fora do repo em `C:\Projetos\_referencias\blender-skills`; **nenhum arquivo de terceiros entra no Git**.
- **15 skills core** copiadas para `.opencode/skills/<nome>/` (local do kit Roblox; ignorado pelo `.gitignore`) e expostas ao Claude Code pela junction `.claude/skills` -> `.opencode/skills` (também ignorada):
  `blender-director`, `lowpoly-style`, `stylized-style`, `prop-artist`, `character-artist`, `creature-artist`, `materials`, `uv-workflow`, `rigging`, `animation`, `lighting`, `asset-optimization`, `qa-review`, `export-pipeline`, `lookdev`.
- Carregue **apenas** a skill relevante para a tarefa (ex.: `rigging` + `animation` para o mineiro; `materials` + `lookdev` para o cristal de Éter). Não carregar o catálogo inteiro; regras em ADR-005 (`docs/vault/50_Memoria_e_Decisoes/ADR-005 - Uso Controlado de Skills Externas.md`).
- Tabela completa, aviso de licença MIT e como atualizar: `docs/tooling/blender-skills-core.md`.

## 2. Configuracao do MCP

### OpenCode (`~/.config/opencode/opencode.json`)

Entrada `mcp.servers.blender` (formato do OpenCode Infinite):

```json
{
  "type": "local",
  "command": ["uvx", "mcp-for-blender"],
  "environment": {
    "BLENDER_HOST": "localhost",
    "BLENDER_PORT": "9876",
    "DISABLE_TELEMETRY": "true"
  },
  "codemode": true
}
```

Se o cliente nao herdar o PATH do `uvx`, use o caminho completo de `uvx.exe` ou `cmd /c`.

### Claude Code

Registrar no escopo usuario (uma vez, depois de fazer backup do `~/.claude.json`):

```powershell
$uvx = (Get-Command uvx.exe).Source
claude mcp add --scope user blender -- "$uvx" mcp-for-blender
```

Depois garanta as variaveis de ambiente em `mcpServers.blender.env` no `~/.claude.json` (ou remova e recrie com `claude mcp add-json`):

```json
"env": { "BLENDER_HOST": "localhost", "BLENDER_PORT": "9876", "DISABLE_TELEMETRY": "true" }
```

Confira com `claude mcp list`: a linha do `blender` deve mostrar `Connected`. Nesta maquina o registro foi feito com `claude mcp add --scope user blender -- "<caminho>\\uvx.exe" mcp-for-blender` + edicao do campo `env` (as flags `-e` do CLI falharam na versao instalada) e `claude mcp get blender` confirmou `Connected`.

> Use **um cliente MCP por vez** falando com o Blender (o servidor tem uma unica sessao). Ao terminar um teste, pare a sessao antes de abrir outra.

### Abrir o Blender com o servidor

1. Atualize o addon: `uvx mcp-for-blender install-addon` (com `PYTHONUTF8=1` no Windows).
2. Abra o Blender GUI. O addon `Interface: MCP for Blender` inicia o servidor sozinho (auto-start). Se necessario: sidebar do 3D Viewport → aba **MCP for Blender** → **Start MCP Server**.
3. Confira a porta: `Get-NetTCPConnection -LocalPort 9876 -State Listen`.
4. No OpenCode, teste `get_addon_status` / `get_scene_info`.

Atualizacoes futuras: `uvx mcp-for-blender update` e reinicie o Blender. Telemetria fica desligada por `DISABLE_TELEMETRY=true`.

## 3. Pipeline headless (reproduzir os artefatos)

```powershell
# Variante v5 (padrao): saídas com sufixo _v5, sem sobrescrever v4
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_artefatos.py -- --variante v5
# Variante v4 (nomes historicos preservados)
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_artefatos.py -- --variante v4
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_cristal_eter_instavel.py

# Pipeline hibrido (malhas Meshy): 1 unidade = 1 stud; veja docs/tooling/pipeline-hibrido-meshy.md
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/limpar_meshy.py -- --input <entrada.glb|fbx> --output <saida.glb|fbx> --preset pet --target-height 6
```

Saidas (binarios ignorados pelo Git; `assets/blender_src/README.md` fica versionado):

| Arquivo | Conteudo |
|---|---|
| `assets/blender_src/minicristal_eter.glb` / `.fbx` | Minicristal de Eter, 744 triangulos, 7 materiais, base em `Z=0`, ~2,53 × 2,53 × 2,54 m (~9,05 × 9,05 × 9,07 studs) |
| `assets/blender_src/minerador_teste.fbx` | Rig `MineradorRig` + malha `MineradorCorpo` v4 (1.500 tris), 9 ossos, takes `idle` e `minerar` (1–30 @ 30 fps); luva com 4 dedos arredondados (bevel 10 mm, 2 segmentos) e folga minima validada de 2 mm ate o cabo |
| `assets/blender_src/cristal_eter_instavel.glb` / `.fbx` / `.blend` | `CristalEterInstavel` v3.1, 1.170 tris, 659 vertices, 6 materiais, 4,099 × 4,009 × 3,229 m (14,64 × 14,32 × 11,53 studs), base `Z=0`, pivo `(0,0)`, UV `UVMap` (2.658 loops); GLB 95.440 B / FBX 59.100 B / BLEND 127.909 B |
| `assets/blender_src/aether_forge_blender_teste.blend` | Cena completa com os modelos, luzes, camera e chao (147.673 B; `minerador_teste.fbx` 218.364 B) |
| `debug_screenshots/tooling/blender_test_render_v3.png` | Render de preview 1280×720 |
| `debug_screenshots/tooling/blender_closeup_mao_v4_frente.png` / `_lado.png` / `_traseiro.png` | Close-ups da mao/picareta v4 (frente, lado e tras); os antigos `blender_closeup_mao_v3.png` / `_alt.png` ficam como historico local |
| `debug_screenshots/tooling/blender_cristal_instavel_v3_1.png` / `_alt.png` / `_lado.png` / `_topo.png` | Renders do `CristalEterInstavel` v3.1 (frente, tras, lado, topo; Cycles 1280×720) |
| `debug_screenshots/tooling/blender_cristal_instavel_v3_1_comparativo.png` | Cena comparativa v3.1 com `MinicristalEter` (GLB) e `MineradorCorpo` (FBX) |
| `debug_screenshots/tooling/blender_resumo.json` / `blender_cristal_instavel_resumo.json` | Resumos tecnicos v3/v3.1 lidos por maquina |
| `assets/blender_src/minicristal_eter_v5.glb` / `.fbx` | Minicristal de Eter v5 (744 tris, 7 materiais, base `Z=0`, 2,533 × 2,533 × 2,539 m; GLB 57.188 B, FBX 37.228 B) |
| `assets/blender_src/minerador_teste_v5.fbx` / `aether_forge_blender_teste_v5.blend` | Rig `MineradorRig` + `MineradorCorpo` v5 (1.608 tris, 9 ossos, takes `idle`/`minerar` 1–30 @ 30 fps, polegar opositor com folga de 1,5 mm; FBX 220.460 B, BLEND 149.688 B) |
| `debug_screenshots/tooling/blender_test_render_v5.png` / `blender_closeup_mao_v5_{frente,lado,traseiro}.png` / `blender_anim_minerar_v5_contato.png` | Renders v5 (1280×720) e resumo `blender_resumo_v5.json`; v4 permanece em `blender_closeup_mao_v4_*` e `blender_resumo.json` |

Os scripts usam apenas `bpy`/`mathutils`/`bmesh` (sem dependencia externa), criam materiais Principled BSDF com cores em sRGB convertidas para linear, exportam GLB (`export_yup=True`) e FBX (`axis_forward='-Z'`, `axis_up='Y'`) e renderizam com Cycles CPU.

## 4. Convencoes Blender → Roblox

- **Unidades:** 1 unidade Blender = 1 metro real. No Roblox, 1 stud ≈ 0,28 m, entao `studs ≈ metros / 0,28` (1 m ≈ 3,57 studs). O minicristal (2,50 m) equivale a ~8,9 studs de largura.
- **Origem:** sempre no centro da base (`min Z = 0` no Blender) antes de exportar. Aplicar `scale/rotation` nos objetos.
- **Eixos:** no Blender use **Z para cima** e frente do personagem em **-Y**. O export FBX converte para `Y Up` / `-Z Forward`; o GLB ja sai em `+Y Up` (padrao glTF).
- **Escala no importador do Studio:** o importador do Roblox pode converter GLB e FBX em fatores diferentes do esperado (relatos comuns: GLB chegando em 1 m = 1 stud e FBX em 1 cm = 1 stud). **Nao confie na escala visual:** importe, meca `model:GetBoundingBox()` no Studio e aplique o fator de correcao antes de usar. O teste de importacao em sandbox no Studio nao foi executado nesta rodada para nao mexer no Play/`build.rbxlx` existente; o checklist esta na secao 7.
- **Materiais:** nomes `Aether_*` em Principled BSDF. No Studio, o importador FBX/GLB converte para `SurfaceAppearance`/cores aproximadas; revise brilho/metalico e mantenha budgets de triangulos baixos (alvo: centenas de tris para props, milhares para personagens).

### 4.1 Melhorias aplicadas (v3 → v4)

- **Picareta e mao (`rigging` + `prop-artist` + `character-artist`):** picareta presa ao osso `Hand_R` — cabeca arqueada facetada dourada (loft hexagonal) com ponta de aco afiada e ponta de cristal de Eter ciano emissiva, soquete/aro dourado, cabo curto com 2 mm de folga da palma (nao atravessa a mao), pomo dourado e luva em C (2 laterais + 4 dedos). **v4:** os 4 dedos (`LuvaDedo1..4`) receberam bevel de 10 mm em 2 segmentos, ficando visivelmente mais arredondados no perfil lateral; `validar_folga_luva_cabo(partes)` mede os vertices no mundo e exige folga >= 1,5 mm entre o verso de cada dedo e a frente do `CaboPicareta` antes de juntar a malha (medido: **0,002 m em todos os 4 dedos**, zero clipping). `MineradorCorpo` passou de 1.244 para **1.500 tris** (+256, ainda low-poly), 9 ossos e acoes `idle`/`minerar` inalterados; conferido nos tres close-ups v4 (`frente`, `lado`, `traseiro`).
- **Cristal de Eter (`materials` + `lookdev`):** `CristalEterInstavel` v3.1 com 1.170 tris, 659 vertices e 6 materiais — cluster assimetrico de facetas pontiagudas (nucleo + 7 espigoes), veios emissivos ciano/violeta, 5 lascas orbitais, anel dourado inclinado/fragmentado com runas e pedestal hexagonal em degraus. A v3.1 corrigiu o clipping do anel ([[ERR-008]]): parametros `centro=(0,0,3,55 studs)`, rotacao `(16°,-10°,0°)`, `raio_maior=6,35 studs`, secao `0,14 studs`; `_analisar_folga_anel` recorta os triangulos dos obstaculos na faixa inclinada e exige folga positiva antes de exportar/renderizar (`RuntimeError` se <= 0). Medido: `raio_interno_anel=2,0128 m`, `raio_interno_runas=1,9520 m`, maior obstaculo `1,8185 m`, **folga minima `0,1335 m`** (critico `EspigaoEter4`), pivo XY recentralizado em `(0,0)` e base em `Z=0`. Renders v3.1: `blender_cristal_instavel_v3_1.png`, `_alt.png`, `_lado.png`, `_topo.png` e `_comparativo.png` (com `MinicristalEter` e `MineradorCorpo`, com luz de preenchimento dedicada ao mineiro); todos inspecionados sem clipping.
- **Fluxo de validacao:** render 1280×720 → ler imagem → corrigir → exportar (`qa-review`/`asset-optimization`/`export-pipeline`) → importar so em sandbox no Studio, conferir `GetBoundingBox()` (cristal ~9,05 studs; mineiro ~4,54 × 3,29 × 6,08 studs; CristalEterInstavel v3.1 ~14,64 × 14,32 × 11,53 studs) e nunca salvar sobre `build.rbxlx`. Sem `rbxassetid://` ficticio e sem tocar em `ClientAnimationController.client.luau` sem animacoes reais aprovadas.

### 4.2 Melhorias aplicadas (v4 → v5, 24/12/2026)

- **Polegar opositor (`rigging` + `character-artist`):** `LuvaPolegar` (dimensoes 0,036 × 0,075 × 0,055 m, bevel 9 mm em 2 segmentos) na face direita do `CaboPicareta`, preso ao osso `Hand_R`. `validar_folga_luva_cabo` passou a exigir a peca e a medir `folga_polegar = min_polegar.x - max_cabo.x` com regra `0 < folga <= 2 mm`; resultado real **0,0015 m** (1,5 mm), mantendo os 4 dedos em 2 mm. Corpo com **1.608 tris**.
- **Animacao `minerar`:** o bug de as botas afundarem no chao (ate `-0,063 m` no frame 12) foi causado pelo `Root.local.y` negativo somado a rotacao das pernas. As chaves de `Root.local.y` foram elevadas (f1 0,015; f8 0,0125; f12 0,024; f18 0,019; f24 0,017; f30 0,015) e `validar_altura_minerar` avalia o depsgraph em passos de 0,5 frame (1..30), falhando se `min_z < -0,002 m`. Medido: `min_z = +0,000169 m` no frame 10.
- **Variante v5 separada:** `--variante v5` (padrao) grava assets/render/closeups/contato/resumo com sufixo `_v5`; `--variante v4` mantem os nomes antigos. `blender_anim_minerar_v5_contato.png` renderiza o frame 12 da acao `minerar` com camera 3/4 dedicada.
- **Blender 5.3:** `use_nodes` so e atribuido quando `node_tree is None` em Material e World; tambem aplicado em `limpar_meshy.py` e `gerar_cristal_eter_instavel.py`. Corrigido o typo `correcao_escala_roblog` → `correcao_escala_roblox`.
- **Auditoria e vereditos:** `docs/tooling/revisao-blender-v5.md` (MinicristalEter, validacoes numericas e tabela visual das 5 imagens v5, todas APROVADAS).

## 5. Rig e animacao para Roblox

- O rig de teste tem ossos `Root`, `Torso`, `Head`, `Arm_L`, `Hand_L`, `Arm_R`, `Hand_R`, `Leg_L`, `Leg_R` (estrutura inspirada em R6) e malha rigada por vertex groups + modificador Armature.
- Acoes na Dope Sheet/NLA: `idle` (respiracao/balanco suave) e `minerar` (levanta a picareta e golpeia), ambas com **30 frames a 30 fps** em loop (1 s). Cada acao fica em uma trilha NLA e e exportada como take no FBX (`bake_anim_use_nla_strips=True`).
- Para o Roblox, o caminho seguro e: modelar no Blender → exportar FBX → importar no Studio como rig/`Model` com `Humanoid` → revisar/converter para R15 ou usar a `Animation Editor`/import de animacao → subir a animacao como asset e referenciar por ID real. Mantenha as acoes curtas, em loop e com nomes minusculos e estaveis (`idle`, `minerar`).
- O export usa `add_leaf_bones=False` e `armature_nodetype="NULL"` para evitar ossos folha extras.

## 6. Cuidados com `ClientAnimationController.client.luau`

- O arquivo **nao foi tocado** nesta rodada e pertence a versao publicada v263.
- So altere quando houver animacoes reais importadas e aprovadas no Studio, com IDs reais de asset (nunca placeholder em producao).
- Trate a troca como feature separada: importar/testar em sandbox, adicionar flag de ativacao, rodar `verify.ps1`, Play MCP com `MessageError = 0`, prints 16:9 e so entao publicar (fora do escopo desta entrega de tooling).

## 7. Checklist de importacao em sandbox no Studio (3 assets atuais)

> **Nunca salve sobre `build.rbxlx` nem rode Publish.** Abra um place vazio/sandbox e descarte ao final. O Studio MCP nao importa FBX/GLB automaticamente: use o 3D Importer ou upload como `MeshPart` com ID real.

### 7.1 Passos gerais

1. Abra um place vazio/sandbox e confira o Output (`MessageError = 0`).
2. No **3D Importer**, revise `ScaleUnit` antes de inserir:
   - Arquivos deste pipeline (`minicristal_eter.*`, `minerador_teste.fbx`, `cristal_eter_instavel.*`) foram gerados em **metros** (`1 unidade = 1 m ≈ 3,57 studs`): use `ScaleUnit = Meter` (e `ScaleFactor = 1`) e confira `UseSceneOriginAsPivot = true` quando disponivel.
   - Arquivos limpos por `limpar_meshy.py` usam **1 unidade = 1 stud**: use `ScaleUnit = Stud`.
   - Nunca aceite a escala no olho: importe, rode `model:GetBoundingBox()` e compare com os alvos abaixo.
3. Depois de importar, para cada `MeshPart`:
   - `Anchored = true` (e `RootImportData.Anchored = true` no importador de modelo); `CanCollide` so onde o jogador pisa/bate (props decorativos: `CanCollide = false`, `CanQuery = false`, `CanTouch = false`).
   - `CollisionFidelity = Box` para props (`MinicristalEter`); para `CristalEterInstavel` (estrutura grande do evento) use `Box`/`Hull` se colidir, ou `CanCollide = false` se for decoracao/cenario; nunca `Default` em malha fechada de exposicao alta sem QA de colisao.
   - `RenderFidelity = Automatic`; `DoubleSided = false` quando a malha for fechada.
   - `PivotOffset = CFrame.new()` (pivo no centro/base que o Blender ja deixou em `Z=0`/XY 0). Se o importador deslocar o pivo, posicione com `Model:PivotTo(CFrame.new(x, y, z))` ou compense em `PivotOffset` e confirme a base em `Y=0`; nao deixe offset residual.
4. Materiais/emissivos: os materiais `Aether_*` chegam como cores solidas/`SurfaceAppearance`; revise os que tem intencao emissiva e aplique `Material = Enum.Material.Neon` (ou `SurfaceAppearance` com `EmissiveMask`/`EmissiveStrength` quando houver textura real) somente neles. **Neon** no pipeline low-poly: `Aether_CristalEter`, `Aether_CristalRoxo`, `Aether_CristalNucleo`, `Aether_CristalEterInstavel`, `Aether_RunaVioleta`; os demais (`Aether_PedraEscura`, `Aether_PedraClara`, `Aether_Ouro`, `Aether_CristalEterEscuro`, `Aether_CristalEterInstavelEscuro`) ficam em material fosco/metalico comum.
5. Nomes: mantenha os nomes exatos de malhas, ossos, takes e materiais para os scripts de jogo/QA encontrarem por nome (tabela 7.2).
6. Reproduza as animacoes (`idle`/`minerar`) no rig; remova o sandbox sem salvar nem publicar.

### 7.2 Alvos por asset

| Asset | Arquivos | Malha / ossos / takes | Tamanho alvo (`GetBoundingBox`) | `ScaleUnit` | `CollisionFidelity` / colisao | Emissivos (`Neon`) | `PivotOffset` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **MinicristalEter** | `minicristal_eter.glb` / `.fbx` | Malha unica `MinicristalEter`, sem ossos/rig; 744 tris; 7 materiais `Aether_*` | ~9,05 × 9,05 × 9,07 studs (2,533 × 2,533 × 2,539 m); base Z=0 | `Meter` | `Box`; prop decorativo: `CanCollide=false`, `CanQuery=false`, `CanTouch=false` ou colisao so se for obstacle | `Aether_CristalEter`, `Aether_CristalRoxo`, `Aether_CristalNucleo` | `CFrame.new()` (base central) |
| **MineradorRig + MineradorCorpo** | `minerador_teste.fbx` | Malha `MineradorCorpo` (1.500 tris, v4); 9 ossos `Root, Torso, Head, Arm_L, Hand_L, Arm_R, Hand_R, Leg_L, Leg_R`; takes `idle` e `minerar` (frames 1–30 @ 30 fps); ferramenta presa a `Hand_R` | ~4,54 × 3,29 × 6,08 studs (1,27 × 0,922 × 1,702 m); base Z=0 | `Meter` | `Box`/`Hull` conforme colisao do NPC; `Anchored=true` se for display, `Humanoid` se for NPC real | Nenhum obrigatorio (ponta de cristal de Eter na picareta pode usar `Neon` se o realce for desejado) | `CFrame.new()` na base; conferir encaixe da picareta em `Hand_R` nas poses |
| **CristalEterInstavel** v3.1 | `cristal_eter_instavel.glb` / `.fbx` / `.blend` | Malha unica `CristalEterInstavel`, sem rig; 1.170 tris / 659 vertices; UV `UVMap` (2.658 loops); 6 materiais `Aether_*`; status `candidato_pronto_para_sandbox` | ~14,64 × 14,32 × 11,53 studs (4,099 × 4,009 × 3,229 m); base Z=0; XY (0,0) | `Meter` | `Box`/`Hull` se colidir; se decoracao do evento, `CanCollide=false` e colisao apenas no pedestal/anel conforme design | `Aether_CristalEterInstavel`, `Aether_CristalNucleo`, `Aether_RunaVioleta` (e veios emissivos) | `CFrame.new()` (base central); nao girar o pivo ao importar |

> Os arquivos binarios ficam em `assets/blender_src/` (ignorados pelo Git). Este checklist e replicado em `docs/vault/40_Arte_3D_e_Audio/Catalogo de Assets 3D.md`. Para assets novos gerados no Meshy, use `docs/tooling/pipeline-hibrido-meshy.md` antes de voltar para esta secao 7.

## 8. Problemas comuns

- `Could not connect to Blender at localhost:9876`: Blender fechado, addon desabilitado ou servidor nao iniciado.
- `MCP for Blender addon on disk is outdated`: rode `uvx mcp-for-blender install-addon`, reinicie o Blender e confirme `get_addon_status`.
- `UnicodeEncodeError` no CLI no Windows: defina `$env:PYTHONIOENCODING="utf-8"; $env:PYTHONUTF8="1"` antes.
- Cliente MCP nao acha `uvx`: use caminho absoluto ou `cmd /c`.
