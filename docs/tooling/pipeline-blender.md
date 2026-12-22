# Pipeline Blender → Roblox (Aether Forge)

Status desta rodada: **Blender 5.3.0 + MCP for Blender v2.7.0 (addon 2.11, protocolo 23) conectados de verdade**, com **15 skills core Blender (MIT)** instaladas localmente de forma controlada (ver secao 1.1 e `docs/tooling/blender-skills-core.md`). Nenhum `rbxassetid://` foi inventado, nenhum arquivo em `src/` foi alterado e a versao publicada **v263** segue intacta.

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
```

Saidas (binarios ignorados pelo Git; `assets/blender_src/README.md` fica versionado):

| Arquivo | Conteudo |
|---|---|
| `assets/blender_src/minicristal_eter.glb` | Minicristal de Eter, 336 triangulos, 5 materiais, base em `Z=0`, 2,50 × 2,50 × 2,095 m |
| `assets/blender_src/minicristal_eter.fbx` | Mesmo asset em FBX 7400 (`-Z Forward`, `Y Up`) |
| `assets/blender_src/minerador_teste.fbx` | Rig `MineradorRig` + malha `MineradorCorpo` (204 tris), 7 ossos, takes `idle` e `minerar` |
| `assets/blender_src/aether_forge_blender_teste.blend` | Cena completa com os dois modelos, luzes, camera e chao |
| `debug_screenshots/tooling/blender_test_render.png` | Render de preview 1280×720 |
| `debug_screenshots/tooling/blender_resumo.json` | Resumo tecnico lido por maquina |

O script usa apenas `bpy`/`mathutils` (sem dependencia externa), cria materiais Principled BSDF com cores em sRGB convertidas para linear, exporta GLB (`export_yup=True`) e FBX (`axis_forward='-Z'`, `axis_up='Y'`) e renderiza com Cycles CPU.

## 4. Convencoes Blender → Roblox

- **Unidades:** 1 unidade Blender = 1 metro real. No Roblox, 1 stud ≈ 0,28 m, entao `studs ≈ metros / 0,28` (1 m ≈ 3,57 studs). O minicristal (2,50 m) equivale a ~8,9 studs de largura.
- **Origem:** sempre no centro da base (`min Z = 0` no Blender) antes de exportar. Aplicar `scale/rotation` nos objetos.
- **Eixos:** no Blender use **Z para cima** e frente do personagem em **-Y**. O export FBX converte para `Y Up` / `-Z Forward`; o GLB ja sai em `+Y Up` (padrao glTF).
- **Escala no importador do Studio:** o importador do Roblox pode converter GLB e FBX em fatores diferentes do esperado (relatos comuns: GLB chegando em 1 m = 1 stud e FBX em 1 cm = 1 stud). **Nao confie na escala visual:** importe, meca `model:GetBoundingBox()` no Studio e aplique o fator de correcao antes de usar. O teste de importacao em sandbox no Studio nao foi executado nesta rodada para nao mexer no Play/`build.rbxlx` existente; o checklist esta na secao 7.
- **Materiais:** nomes `Aether_*` em Principled BSDF. No Studio, o importador FBX/GLB converte para `SurfaceAppearance`/cores aproximadas; revise brilho/metalico e mantenha budgets de triangulos baixos (alvo: centenas de tris para props, milhares para personagens).

### 4.1 Melhorias alvo do render de teste (usando as skills core)

O render atual mostra o minicristal ciano/roxo com base octogonal e aro dourado e o minerador blocky com a picareta erguida. Antes de qualquer importação no jogo, aplicar o bloco de melhorias guiado pelas skills core:

- **Encaixe da ferramenta na mão (`rigging` + `prop-artist`):** prender o cabo da picareta/ferramenta de forma limpa ao osso da mão (`Hand_R`/`Arm_R`) do `MineradorRig`, sem flutuar nem atravessar o braço; usar parent/constraint ao osso correto e testar as poses `idle` e `minerar` (takes de 30 frames a 30 fps).
- **Proporções (`character-artist` + `lowpoly-style`):** definir R6 ou R15 real e ajustar proporções de torso/braços/pernas; adicionar **chanfros leves (bevel)** nas silhuetas principais para melhorar a leitura de luz mantendo o budget baixo (~204 tris na malha atual).
- **Cristal de Éter (`materials` + `lookdev`):** aumentar contraste e brilho com `Emission` controlada no material `Aether_CristalEter` e realce no aro dourado, evitando aparência pálida/plana no pedestal; comparar no Cycles (antes/depois) e revisar no Studio.
- **Fluxo de validação:** render 1280×720 → ler imagem → corrigir → exportar (`qa-review`/`asset-optimization`/`export-pipeline`) → importar só em sandbox no Studio, conferir `GetBoundingBox()` (cristal ~8,9 studs; mineiro ~4,6 × 3,9 × 6,1 studs) e nunca salvar sobre `build.rbxlx`. Sem `rbxassetid://` fictício e sem tocar em `ClientAnimationController.client.luau` sem animações reais aprovadas.

## 5. Rig e animacao para Roblox

- O rig de teste tem ossos `Root`, `Torso`, `Head`, `Arm_L`, `Arm_R`, `Leg_L`, `Leg_R` (estrutura inspirada em R6) e malha rigada por vertex groups + modificador Armature.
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
3. Meca `GetBoundingBox()` dos modelos e compare com ~8,9 studs (cristal) e ~4,6 × 3,9 × 6,1 studs (minerador).
4. Confira base no chao (`Y = 0`), frente do personagem e materiais.
5. Reproduza as animacoes `idle`/`minerar`; remova o sandbox sem publicar.

## 8. Problemas comuns

- `Could not connect to Blender at localhost:9876`: Blender fechado, addon desabilitado ou servidor nao iniciado.
- `MCP for Blender addon on disk is outdated`: rode `uvx mcp-for-blender install-addon`, reinicie o Blender e confirme `get_addon_status`.
- `UnicodeEncodeError` no CLI no Windows: defina `$env:PYTHONIOENCODING="utf-8"; $env:PYTHONUTF8="1"` antes.
- Cliente MCP nao acha `uvx`: use caminho absoluto ou `cmd /c`.
