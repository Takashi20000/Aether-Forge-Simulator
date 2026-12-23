# Pipeline Blender → Roblox (Aether Forge)

Status desta rodada (23/12/2026): **Blender 5.3.0 + MCP for Blender v2.7.0 (addon 2.11, protocolo 23) conectados**, com **15 skills core Blender (MIT)** instaladas localmente de forma controlada (ver secao 1.1 e `docs/tooling/blender-skills-core.md`). Rodada v3.1: `MineradorCorpo` v3 (1.244 tris, inalterado) e `CristalEterInstavel` **v3.1** (1.170 tris, 14,64×14,32×11,53 studs, anel com folga geométrica mínima de **0,1335 m**) com renders frente/trás/lado/topo/comparativo. Nenhum `rbxassetid://` foi inventado, nenhum arquivo em `src/` foi alterado e a versao publicada **v263** segue intacta.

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
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_artefatos.py
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_cristal_eter_instavel.py
```

Saidas (binarios ignorados pelo Git; `assets/blender_src/README.md` fica versionado):

| Arquivo | Conteudo |
|---|---|
| `assets/blender_src/minicristal_eter.glb` / `.fbx` | Minicristal de Eter, 744 triangulos, 7 materiais, base em `Z=0`, ~2,53 × 2,53 × 2,54 m (~9,05 × 9,05 × 9,07 studs) |
| `assets/blender_src/minerador_teste.fbx` | Rig `MineradorRig` + malha `MineradorCorpo` v3 (1.244 tris), 9 ossos, takes `idle` e `minerar` (1–30 @ 30 fps) |
| `assets/blender_src/cristal_eter_instavel.glb` / `.fbx` / `.blend` | `CristalEterInstavel` v3.1, 1.170 tris, 659 vertices, 6 materiais, 4,099 × 4,009 × 3,229 m (14,64 × 14,32 × 11,53 studs), base `Z=0`, pivo `(0,0)`, UV `UVMap` (2.658 loops); GLB 95.440 B / FBX 59.100 B / BLEND 127.909 B |
| `assets/blender_src/aether_forge_blender_teste.blend` | Cena completa com os modelos, luzes, camera e chao |
| `debug_screenshots/tooling/blender_test_render_v3.png` | Render de preview 1280×720 |
| `debug_screenshots/tooling/blender_closeup_mao_v3.png` / `_alt.png` | Close-up da mao/picareta v3 (frente e lado) |
| `debug_screenshots/tooling/blender_cristal_instavel_v3_1.png` / `_alt.png` / `_lado.png` / `_topo.png` | Renders do `CristalEterInstavel` v3.1 (frente, tras, lado, topo; Cycles 1280×720) |
| `debug_screenshots/tooling/blender_cristal_instavel_v3_1_comparativo.png` | Cena comparativa v3.1 com `MinicristalEter` (GLB) e `MineradorCorpo` (FBX) |
| `debug_screenshots/tooling/blender_resumo.json` / `blender_cristal_instavel_resumo.json` | Resumos tecnicos v3/v3.1 lidos por maquina |

Os scripts usam apenas `bpy`/`mathutils`/`bmesh` (sem dependencia externa), criam materiais Principled BSDF com cores em sRGB convertidas para linear, exportam GLB (`export_yup=True`) e FBX (`axis_forward='-Z'`, `axis_up='Y'`) e renderizam com Cycles CPU.

## 4. Convencoes Blender → Roblox

- **Unidades:** 1 unidade Blender = 1 metro real. No Roblox, 1 stud ≈ 0,28 m, entao `studs ≈ metros / 0,28` (1 m ≈ 3,57 studs). O minicristal (2,50 m) equivale a ~8,9 studs de largura.
- **Origem:** sempre no centro da base (`min Z = 0` no Blender) antes de exportar. Aplicar `scale/rotation` nos objetos.
- **Eixos:** no Blender use **Z para cima** e frente do personagem em **-Y**. O export FBX converte para `Y Up` / `-Z Forward`; o GLB ja sai em `+Y Up` (padrao glTF).
- **Escala no importador do Studio:** o importador do Roblox pode converter GLB e FBX em fatores diferentes do esperado (relatos comuns: GLB chegando em 1 m = 1 stud e FBX em 1 cm = 1 stud). **Nao confie na escala visual:** importe, meca `model:GetBoundingBox()` no Studio e aplique o fator de correcao antes de usar. O teste de importacao em sandbox no Studio nao foi executado nesta rodada para nao mexer no Play/`build.rbxlx` existente; o checklist esta na secao 7.
- **Materiais:** nomes `Aether_*` em Principled BSDF. No Studio, o importador FBX/GLB converte para `SurfaceAppearance`/cores aproximadas; revise brilho/metalico e mantenha budgets de triangulos baixos (alvo: centenas de tris para props, milhares para personagens).

### 4.1 Melhorias aplicadas (v3)

- **Picareta e mao (`rigging` + `prop-artist` + `character-artist`):** picareta presa ao osso `Hand_R` — cabeca arqueada facetada dourada (loft hexagonal) com ponta de aco afiada e ponta de cristal de Eter ciano emissiva, soquete/aro dourado, cabo curto com 2 mm de folga da palma (nao atravessa a mao), pomo dourado e luva em C (2 laterais + 4 dedos); conferido em `blender_closeup_mao_v3.png` e `_alt.png`; `MineradorCorpo` com 1.244 tris, 9 ossos e acoes `idle`/`minerar`.
- **Cristal de Eter (`materials` + `lookdev`):** `CristalEterInstavel` v3.1 com 1.170 tris, 659 vertices e 6 materiais — cluster assimetrico de facetas pontiagudas (nucleo + 7 espigoes), veios emissivos ciano/violeta, 5 lascas orbitais, anel dourado inclinado/fragmentado com runas e pedestal hexagonal em degraus. A v3.1 corrigiu o clipping do anel ([[ERR-008]]): parametros `centro=(0,0,3,55 studs)`, rotacao `(16°,-10°,0°)`, `raio_maior=6,35 studs`, secao `0,14 studs`; `_analisar_folga_anel` recorta os triangulos dos obstaculos na faixa inclinada e exige folga positiva antes de exportar/renderizar (`RuntimeError` se <= 0). Medido: `raio_interno_anel=2,0128 m`, `raio_interno_runas=1,9520 m`, maior obstaculo `1,8185 m`, **folga minima `0,1335 m`** (critico `EspigaoEter4`), pivo XY recentralizado em `(0,0)` e base em `Z=0`. Renders v3.1: `blender_cristal_instavel_v3_1.png`, `_alt.png`, `_lado.png`, `_topo.png` e `_comparativo.png` (com `MinicristalEter` e `MineradorCorpo`, com luz de preenchimento dedicada ao mineiro); todos inspecionados sem clipping.
- **Fluxo de validacao:** render 1280×720 → ler imagem → corrigir → exportar (`qa-review`/`asset-optimization`/`export-pipeline`) → importar so em sandbox no Studio, conferir `GetBoundingBox()` (cristal ~9,05 studs; mineiro ~4,54 × 3,29 × 6,08 studs; CristalEterInstavel v3.1 ~14,64 × 14,32 × 11,53 studs) e nunca salvar sobre `build.rbxlx`. Sem `rbxassetid://` ficticio e sem tocar em `ClientAnimationController.client.luau` sem animacoes reais aprovadas.

## 5. Rig e animacao para Roblox

- O rig de teste tem ossos `Root`, `Torso`, `Head`, `Arm_L`, `Hand_L`, `Arm_R`, `Hand_R`, `Leg_L`, `Leg_R` (estrutura inspirada em R6) e malha rigada por vertex groups + modificador Armature.
- Acoes na Dope Sheet/NLA: `idle` (respiracao/balanco suave) e `minerar` (levanta a picareta e golpeia), ambas com **30 frames a 30 fps** em loop (1 s). Cada acao fica em uma trilha NLA e e exportada como take no FBX (`bake_anim_use_nla_strips=True`).
- Para o Roblox, o caminho seguro e: modelar no Blender → exportar FBX → importar no Studio como rig/`Model` com `Humanoid` → revisar/converter para R15 ou usar a `Animation Editor`/import de animacao → subir a animacao como asset e referenciar por ID real. Mantenha as acoes curtas, em loop e com nomes minusculos e estaveis (`idle`, `minerar`).
- O export usa `add_leaf_bones=False` e `armature_nodetype="NULL"` para evitar ossos folha extras.

## 6. Cuidados com `ClientAnimationController.client.luau`

- O arquivo **nao foi tocado** nesta rodada e pertence a versao publicada v263.
- So altere quando houver animacoes reais importadas e aprovadas no Studio, com IDs reais de asset (nunca placeholder em producao).
- Trate a troca como feature separada: importar/testar em sandbox, adicionar flag de ativacao, rodar `verify.ps1`, Play MCP com `MessageError = 0`, prints 16:9 e so entao publicar (fora do escopo desta entrega de tooling).

## 7. Checklist opcional de importacao em sandbox no Studio

1. Abra um place vazio/sandbox (nao salve sobre `build.rbxlx`).
2. Importe `minicristal_eter.fbx` e `minerador_teste.fbx`.
3. Meca `GetBoundingBox()` dos modelos e compare com ~9,05 studs (cristal), ~4,54 × 3,29 × 6,08 studs (mineiro) e ~14,64 × 14,32 × 11,53 studs (`CristalEterInstavel` v3.1).
4. Confira base no chao (`Y = 0`), frente do personagem e materiais.
5. Reproduza as animacoes `idle`/`minerar`; remova o sandbox sem publicar.

## 8. Problemas comuns

- `Could not connect to Blender at localhost:9876`: Blender fechado, addon desabilitado ou servidor nao iniciado.
- `MCP for Blender addon on disk is outdated`: rode `uvx mcp-for-blender install-addon`, reinicie o Blender e confirme `get_addon_status`.
- `UnicodeEncodeError` no CLI no Windows: defina `$env:PYTHONIOENCODING="utf-8"; $env:PYTHONUTF8="1"` antes.
- Cliente MCP nao acha `uvx`: use caminho absoluto ou `cmd /c`.
