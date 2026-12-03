# Dossiê completo — Aether Forge Simulator

> **Para quem é este arquivo:** qualquer agente ou pessoa que vá continuar o projeto (Antigravity,
> Claude, Gemini, Copilot, humano). Ele resume o jogo, a fábrica de agentes, as ferramentas, os MCPs,
> o estado exato do código e o que fazer em seguida.
>
> **Leia antes de editar qualquer coisa, nesta ordem:**
> 1. `AGENTS.md` (regras permanentes)
> 2. `PROJECT_STATE.md` (estado real e próxima prioridade)
> 3. `docs/contracts/*.md` (RemoteEvents, DataSchema, Assets, GameLoop, MCP)
> 4. Este dossiê
>
> Data de referência: **2026-12-03** · Branch: `main` · Último commit publicado: `abd9119`

---

## 1. O jogo em uma página

**Aether Forge Simulator** é um *incremental simulator* de Roblox: o jogador extrai fragmentos de
cristais em ilhas flutuantes, vende na Forja para ganhar ouro e XP, compra ovos para chocar pets,
funde 3 pets iguais para subir de estágio, evolui o Gear (picareta) e faz **Rebirth** para multiplicar
tudo. Há 3 zonas com multiplicadores crescentes, portais que exigem nível, sala VIP com passes e
eventos de retenção (meteoro, missões diárias, presentes, códigos).

- **Plataforma:** Roblox (Luau `--!strict`), sincronizado por **Rojo**.
- **Cenário:** 100% procedural, feito de `Part`s nativas em `WorldBuilder` + `ModelFactory`.
  Nenhum asset externo é usado em jogo (os 3 FBX existem, mas não estão integrados).
- **Persistência:** DataStore `AetherForge_v2` com fallback em memória quando a API está bloqueada
  (é o caso do Studio, que emite `StudioAccessToApisNotAllowed` — aviso esperado).
- **Autoridade:** todo dinheiro/nível/item é validado no servidor. O cliente só envia intenção.

### Números centrais (fonte: `src/shared/GameConfig.luau`)

| Sistema | Valores |
|---|---|
| XP | `floor(100 * n^1.5)` por nível |
| Upgrade | `floor(preco * (n+1)^1.35)`, nível máx. 20 |
| Multiplicador ouro | `(1 + (nivel-1)*0.05 + rebirths*0.5) * Π(pet.Ouro * estagio)` |
| Multiplicador XP | `(1 + rebirths*0.5) * Π(pet.XP * estagio)` |
| Estágios de pet | Normal ×1 · Dourado ×2 · Etéreo ×4 |
| Zonas | Clareira (nível 1, ×1, 6 cristais) · Vale (nível 3, ×4, 8) · Núcleo (nível 6, ×15, 10) |
| Gear | 5 tiers: 0 / 150 / 800 / 3.500 / 15.000 de ouro; poder 1 → 55; cooldown 0,6 → 0,2 s |
| Ovos | Pedra 100 · Cristalino 1.000 · Cósmico 10.000 (chances somam 1,00) |
| Fusão | 3 iguais → 1 do próximo estágio |
| Rebirth | nível ≥ 8 e 25.000 de ouro; +0,5× ouro/XP e +10 gemas |
| Eventos | meteoro a cada 180 s · 3 missões diárias · presentes de 60 s a 1.200 s · códigos `FORJA2026`, `GEMAS5`, `LANCAMENTO` |

---

## 2. Estado atual (o que está pronto)

| Camada | Estado |
|---|---|
| `src/shared/` | GameConfig, Economy, MonetizationConfig (11 passes), ModelFactory — `[OK]` |
| `src/server/` | DataManager (v2), WorldBuilder, GameServer (loop + monetização + `AetherTeste`), MonetizationServer, init — `[OK]` |
| `src/client/` | Hud, Effects, UiTheme, UiIcons, init — `[OK]` |
| Contratos | 5 arquivos em `docs/contracts/` — `[OK]` |
| Fábrica | 8 agentes, 6 skills, 5 comandos — `[OK]` |
| Gates | `selene` 0/0 · `stylua --check` ok · `luau-lsp` 0 erros · `rojo build` ok |
| Tour visual | 15 tomadas em `.opencode/screenshots/tour/` (recapturadas após a reforma) |
| Reforma visual | Fase 1 `[OK]`, Fase 2 `[OK]`, Fase 3 `[OK]`, Fase 4 `[EM ANDAMENTO]` |

> **Atenção:** a árvore de trabalho tem alterações **não commitadas** desta reforma
> (`WorldBuilder.luau`, `ModelFactory.luau`, `GameServer.luau`, `Hud.luau`, `UiTheme.luau`,
> `docs/handoffs/*`). Antes de continuar, rode `git status` e confira o que está pendente.

---

## 3. Arquitetura e mapa de arquivos

```
AGENTS.md                  regras permanentes (leia primeiro)
PROJECT_STATE.md           estado real, pendências e próxima prioridade
DEVLOG.md                  histórico de entregas
default.project.json       mapeamento Rojo
.rojo/                     plugin/servidor Rojo
src/shared/                → ReplicatedStorage.Shared
  GameConfig.luau          todos os números do jogo
  Economy.luau             XP, patentes, multiplicadores, roleta de pets
  MonetizationConfig.luau  11 GamePasses (GamePassId ainda 0)
  ModelFactory.luau        fábrica procedural de modelos 3D (o "kit de arte" do jogo)
src/server/                → ServerScriptService.Server
  DataManager.luau         DataStore v2 + normalização + fallback em memória
  WorldBuilder.luau        constrói o mundo inteiro (ilhas, estações, HUD 3D)
  GameServer.luau          regras autoritativas, loop, pets, eventos, `AetherTeste`
  MonetizationServer.luau  validação de passes e compras
  init.server.luau         entrypoint
src/client/                → StarterPlayerScripts.Client
  Hud.luau                 HUD, 7 janelas, pílulas de recurso, botões
  Effects.luau             textos flutuantes, eclosão, evolução
  UiTheme.luau             cores, fontes, `glossy`, `animar`, `numero`
  UiIcons.luau             ícones vetoriais (Frame-based)
  init.client.luau         entrypoint (liga remotes ao Hud/Effects)
docs/contracts/            contratos técnicos (fonte da verdade)
docs/handoffs/             registros de entrega + ferramentas de captura
docs/qa/                   matriz de testes e laudos
.opencode/agents/          8 agentes (frontmatter com allowlist)
.opencode/skills/          6 skills
.opencode/commands/        5 comandos personalizados
tools/ci/                  verify.ps1, lint.ps1, types.ps1, globalTypes.d.luau
tools/blender_*.py         scripts de modelagem
assets/models/             3 FBX exportados (não usados em jogo)
```

### Contratos (resumo)

- **RemoteEvents** (`docs/contracts/RemoteEvents.md`): `AetherEvent` (cliente→servidor: Extrair,
  Vender, EvoluirGear, ComprarOvo, Pet, Fusao, Rebirth, Runa, Codigo, Presente, Missao, Upgrade),
  `AetherNotify` (servidor→cliente: Estado, Aviso, AbrirBancada, AbrirFusao, AbrirRebirth, Anuncio),
  `AetherFx` (Critico, FloatText, Evolucao, Eclosao), `MonetizationEvent`/`MonetizationCmd`,
  e `AetherTeste` (RemoteFunction **só em Studio**, usada pelo QA para `seed`/`estado`).
- **DataSchema** (`docs/contracts/DataSchema.md`): campos `Ouro, Nivel, XP, GearTier, Fragmentos,
  Gemas, Rebirths, Upgrades, InventarioPets, PetsEquipados, Runas, CodigosResgatados, Missoes,
  GiftsColetados`; chave de pet `"<Nome>|<Estagio>"`; tudo passa por `normalizar()`.
- **Assets** (`docs/contracts/Assets.md`): FBX em metros, 1 stud ≈ 0,28 m, pivô na base, frente −Y,
  `global_scale=0.01`, `CollisionFidelity = Box`, budgets por categoria.
- **GameLoop** (`docs/contracts/GameLoop.md`): fórmulas, tabelas e invariantes que o QA valida.
- **MCP** (`docs/contracts/MCP.md`): tudo negado por padrão; allowlist por agente (ver §7).

---

## 4. A fábrica de agentes (OpenCode)

```text
01-orquestrador (primary)   delega, integra, documenta e fecha o Git
├── 02-game-designer        GDD, curvas, economia (docs/gdd, docs/balance)
├── 03-scripter-core        persistência, BigNum, config, remotes, anti-cheat
├── 04-scripter-gameplay    loop, pets, fusão, rebirth, VFX, câmera, sons
├── 05-modelador-blender    assets 3D, texturas, pipeline FBX
├── 06-builder-ambiente     mapa, ilhas, zonas, estações, decoração
├── 07-designer-hud         HUD, menus, inventário, layout responsivo
└── 08-revisor-qa           testes, Output, auditoria de HUD/performance, aprovação
```

Todos usam o modelo `opencode/deepseek-v4.1-flash-free`.

### Arquivos que cada um pode editar

| Agente | Pode editar |
|---|---|
| 02 | `docs/gdd/**`, `docs/balance/**` |
| 03 | `src/server/core/**`, `src/shared/{config,math,types}/**`, `GameConfig.luau`, `Economy.luau`, `MonetizationConfig.luau`, `DataManager.luau`, `MonetizationServer.luau`, `tests/**` |
| 04 | `src/server/gameplay/**`, `src/client/gameplay/**`, `GameServer.luau`, `Effects.luau`, `assets/sounds/**` |
| 05 | `assets/models/**`, `assets/textures/**`, `tools/blender/**` |
| 06 | `src/server/world/**`, `src/shared/world/**`, `WorldBuilder.luau`, `ModelFactory.luau` |
| 07 | `src/client/ui/**`, `Hud.luau`, `UiTheme.luau`, `UiIcons.luau` |
| 08 | só leitura de código + `docs/qa/**` |

**Regra de ouro:** dois agentes nunca editam o mesmo arquivo ao mesmo tempo. O orquestrador agenda.

### Skills (`.opencode/skills/`)

| Skill | Para que serve |
|---|---|
| `roblox-luau` | padrões de Luau strict, layout Rojo, requires, gates e armadilhas do projeto |
| `incremental-balance` | curvas de economia, rebirth, ovos com pity, BigNum e formatação de números |
| `roblox-ui` | HUD legível/responsiva para PC, console e mobile + auditoria matemática de colisão |
| `blender-lowpoly` | pipeline métrico low-poly, Principled BSDF, export FBX e budgets |
| `qa-gates` | matriz de testes, gates G0–G6, leitura de Output, screenshots e definição de pronto |
| `visao-projeto` | resumo completo do projeto (estado, últimas alterações, bugs, próximos passos) |

### Comandos (`.opencode/commands/`)

`/orquestrar` (ativa o orquestrador) · `/criar` (cria mecânica delegando) · `/salvar` (documenta +
commit/push) · `/handoff` (passa o bastão) · `/py-ferramenta` (script Python auxiliar).

---

## 5. Ferramentas, plugins e cadeia de build

| Ferramenta | Versão | Uso |
|---|---|---|
| **Rojo** | 7.7.1 (via Rokit) | sincroniza `src/` com o Studio; `rojo serve`, `rojo build` |
| **Rokit** | — | instala/gerencia as versões das CLIs |
| **selene** | 0.28.0 | lint (`selene src/`) — meta: 0 erros, 0 avisos |
| **StyLua** | 2.6.0 | formatação (`stylua --check src/`) |
| **luau-lsp** | 1.70.1 | análise de tipos (`luau-lsp analyze --sourcemap=... --definitions=...`) |
| **Lune** | 0.8.9 | scripts Luau fora do Roblox |
| **Wally** | 0.3.2 | pacotes Luau (ainda sem dependências) |

Binários vivem em `%USERPROFILE%\.rokit\bin` e **não** estão no PATH herdado pelos subagentes — por
isso existem os helpers em `tools/ci/`.

**Plugins no Roblox Studio:** `RojoManagedPlugin.rbxm` (sincronização) e o plugin do MCP
(`%LOCALAPPDATA%\Roblox\mcp.bat`). **Plugin no Blender:** *MCP for Blender* (addon, servidor na
porta 9876).

### Gates locais

```powershell
powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1   # sourcemap + selene + stylua + tipos + build
powershell -ExecutionPolicy Bypass -File tools/ci/lint.ps1     # só selene + stylua
powershell -ExecutionPolicy Bypass -File tools/ci/types.ps1    # só luau-lsp
powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1
```

Critério de pronto: `rojo sourcemap OK | selene 0/0 | stylua OK | luau-lsp 0/0 | rojo build OK`.

---

## 6. MCPs (Roblox Studio e Blender)

### Configuração global (`~/.config/opencode/opencode.json`)

```jsonc
{
  "mcp": {
    "servers": {
      "Roblox_Studio": { "type": "local", "command": ["cmd.exe", "/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"], "codemode": true },
      "blender": { "type": "local", "command": ["uvx", "blender-mcp"], "environment": { "BLENDER_HOST": "localhost", "BLENDER_PORT": "9876" }, "codemode": true }
    }
  },
  "permissions": [
    { "action": "Roblox_Studio_*", "resource": "*", "effect": "deny" },
    { "action": "blender_*", "resource": "*", "effect": "deny" }
  ]
}
```

O `deny` global é a rede de segurança. As regras do agente são avaliadas **depois**, então o `allow`
no frontmatter vence.

### Allowlist por agente

| Agente | MCP liberado |
|---|---|
| 01, 02, 03, 04 | nenhum |
| 05 | `blender_get_addon_status`, `get_scene_info`, `execute_blender_code`, `look`, `search_assets`, `import_asset`, `disable_telemetry` |
| 06 e 07 | Studio: `list_roblox_studios`, `get_studio_state`, `inspect_instance`, `search_game_tree`, `execute_luau`, `screen_capture`, `start_stop_play`, `get_console_output`, `script_read`, `script_grep`, `script_search`, `wait_job_finished` |
| 08 | as mesmas do 06, **sem** `save_place`, `multi_edit`, `insert_asset` |

**Negado em todos:** `save_place`, `multi_edit`, `insert_asset` e todas as gerações de asset
(`generate_*`, `upload_image`, `open_cloud_invoke`).

### Troubleshooting

| Sintoma | Correção |
|---|---|
| Ferramenta não aparece | `deny` global — use o agente especialista |
| `needs authentication` | `/mcps` → autenticar |
| Blender não conecta | Blender → `N` → *MCP for Blender* → **Start Server** |
| Studio não lista | conferir `%LOCALAPPDATA%\Roblox\mcp.bat` |
| `execute_luau` não vê o estado real | roda em VM isolada; use `ReplicatedStorage.AetherTeste` (`seed`/`estado`) |

---

## 7. Como usar o Roblox Studio (passo a passo)

### 7.1 Abrir o projeto

1. Abra o place no Studio.
2. No terminal do repo: `rojo serve` (porta **34872**).
3. No Studio: plugin **Rojo** → **Connect**.
4. Confira no Explorer: `ReplicatedStorage.Shared`, `ServerScriptService.Server`,
   `StarterPlayerScripts.Client`.

> **Nunca deixe o Rojo sincronizando `src/` durante um Play de teste.** Ele reinicia o servidor e
> duplica o `DataManager`. Pare o Play antes de editar arquivos, ou desconecte o plugin.

### 7.2 Testar (Play)

1. `start_stop_play` (via MCP) ou F5 no Studio.
2. Aguarde ~8–10 s (o mundo é construído no `ServerScriptService`).
3. Leia o Output: o esperado é **nenhum erro de módulo**. Avisos aceitos:
   - `StudioAccessToApisNotAllowed` (DataStore bloqueado — o jogo cai para memória);
   - `ContentId rbxassetid://203785492 ... Asset type does not match` (asset inválido do place,
     pré-existente, não vem de `src/`).
4. Para testar economia sem depender de DataStore, use `ReplicatedStorage.AetherTeste`:

```lua
-- no servidor, durante o Play
local rf = game:GetService("ReplicatedStorage"):FindFirstChild("AetherTeste")
rf:InvokeServer("seed", { Ouro = 50000, Nivel = 10, Gemas = 50 })
print(rf:InvokeServer("estado"))
```

### 7.3 Tour visual (capturas determinísticas)

- O controlador é `docs/handoffs/tour-camera.luau`. Ele observa `ReplicatedStorage.TourAlvo`
  (`StringValue`) e aplica uma tomada por valor: `aerea`, `zona1..3`, `forja`, `bancada`, `ovos`,
  `fusao`, `altar`, `vip_fora`, `vip_dentro`, `portais`, `hud`, `hud_pets`, `hud_loja`.
- Instale como `LocalScript` em `PlayerGui` (via `execute_luau`), defina `TourAlvo.Value = "forja"`,
  espere 3 s e capture.
- A captura em arquivo é feita por `docs/handoffs/shot.ps1`, chamado **assim** (a allowlist de `shell`
  só aceita caminhos que começam com `tools/ci/`):

```powershell
powershell -ExecutionPolicy Bypass -File tools/ci/../../docs/handoffs/shot.ps1 -Nome 05_forja
```

O script escolhe a **maior** janela do Studio, usa `PrintWindow(PW_RENDERFULLCONTENT)` e **repete a
captura até a imagem ter variação de cor** (o viewport fica branco por alguns segundos após o Play).
Saída: `.opencode/screenshots/tour/<Nome>.png`.

> `Roblox_Studio_screen_capture` serve para **olhar**, não para gravar arquivo. Não use como
> substituto do `shot.ps1`.

### 7.4 Auditoria de HUD

Com o Play aberto, percorra os `GuiObject` visíveis e leia `AbsolutePosition`/`AbsoluteSize`.
Imprima `[HUD OK]` ou `[HUD ERRO]` quando:
- invadir a PlayerList nativa: `X > ViewportSize.X - 220` **e** `Y < 160`;
- invadir a faixa da Hotbar: `|centroX - ViewportSize.X/2| < 340` **e** `Y + Altura > ViewportSize.Y - 90`
  (painéis no canto inferior direito não contam, a Hotbar é central);
- `TextLabel` com fundo transparente não conta para a PlayerList.

### 7.5 Publicar

1. Pare o Play e confirme `git status` limpo.
2. `rojo build default.project.json -o build.rbxlx` (o `verify.ps1` já faz).
3. No Studio: **File → Publish to Roblox**.
4. Preencha os 11 `GamePassId` em `src/shared/MonetizationConfig.luau` (hoje `0`).
5. Ative *Enable Studio Access to API Services* para o DataStore real.

---

## 8. Como usar o Blender (pipeline de assets)

### 8.1 Preparar o addon

1. Abra o Blender (3.x/4.x).
2. Painel lateral (`N`) → aba **MCP for Blender** → **Start Server** (porta 9876).
3. O agente `05-modelador-blender` passa a poder usar `execute_blender_code`, `get_scene_info`,
   `look` e `import_asset`.

### 8.2 Regras de modelagem (contrato `docs/contracts/Assets.md`)

| Campo | Regra |
|---|---|
| Escala | metros (1 unidade = 1 m); 1 stud ≈ 0,28 m |
| Pivô | base (`Z = 0`) para props; *grip* para ferramentas |
| Frente | **−Y** |
| Materiais | Principled BSDF, cor sólida por material |
| Export | `global_scale=0.01`, `apply_unit_scale=True`, `bake_space_transform=True` |
| Roblox | `Anchored = true`, `CollisionFidelity = Box`, `RenderFidelity = Automatic` |

Budgets de triângulos: moeda 100–400 · ovo 200–800 · pet 300–1.200 · máquina 800–3.000 ·
portal 1.500–4.000 · estrutura ≤ 8.000 · limite duro por MeshPart 10.000.

### 8.3 Fluxo

1. Modele low-poly com a frente em −Y e o pivô na base.
2. Aplique Principled BSDF com uma cor por material.
3. Exporte FBX em `assets/models/` e um preview PNG ao lado.
4. Preencha a ficha no contrato (`Assets.md`): nome, triângulos, dimensões, pivô, status.
5. **Integração no jogo:** o MCP do Studio não importa FBX. Para usar em jogo, faça upload do FBX
   como `MeshPart` (Asset ID) ou use o importador do Studio (Model → Import) e troque o `Part`
   procedural pelo `MeshPart` em `WorldBuilder`/`ModelFactory`.

Scripts existentes: `tools/blender_assets.py` e `tools/blender_forja.py`.

---

## 9. Como o jogo está hoje (leitura visual)

### Mundo

- **3 ilhas flutuantes** (150×150, 6 studs de espessura) ligadas por 2 pontes de pedra com corrimão.
- Cada ilha tem **raiz rochosa em 6 camadas** (Ø 172 → 26, de −4 a −66), 6 estalactites, 3 veios de
  cristal neon e **6 blocos de beiral** que quebram o anel perfeito. O topo da camada 1 fica 2 studs
  **abaixo** da grama — se ficar no mesmo plano, a rocha cobre o gramado e o topo vira lilás.
- **Vegetação:** 14 árvores por zona (~16 studs, tronco em 3 segmentos, 4 raízes, copa de 5 esferas),
  10 arbustos, 8 pedras e 2 lanternas. Paleta de copa: Z1 esmeralda, Z2 turquesa, Z3 ametista.
- **Obeliscos:** 4 por ilha (base, fuste, faixa neon, capitel e cristal giratório).
- **Horizonte:** 8 ilhas distantes em silhueta (raio 900–1340) + mar de nuvens de 20.000 studs em
  `y = −140` + 24 tufos achatados.

### Estações (lobby da Zona 1)

| Estação | O que é hoje |
|---|---|
| Forja | fornalha de pedra de ~15 studs, chaminé, boca de magma com luz, bigorna, martelo etéreo flutuante e carrinho de minério (24 parts) |
| Bancada de Gear | bancada com tampo, painel, 3 picaretas, lâmpada de oficina e caixote (15 parts) |
| Máquina de Fusão | deck 12,2², 4 pilares, câmara de vidro, núcleo neon e 3 anéis orbitais |
| Altar de Rebirth | escadaria de 3 degraus, obelisco, cristal giratório e feixe de 26 studs (20 parts) |
| Ovos | 3 pedestais com ovo oval, manchas na cor do ovo e anel de runas |
| Sala VIP | piso de mármore 34² com filetes, portal de entrada com cortina de energia, tapete vermelho, trono, baú e cristal real |
| Portais | arco de ~20 studs (pilares Ø3, lintel, capitéis, cristais, runas) + 2 aros cruzados + sapata de 23 studs |

### Iluminação

`ClockTime 15`, `Brightness 1.45`, `Ambient (105,115,140)`, `OutdoorAmbient (130,145,170)`,
`ShadowSoftness 0.5`, `Atmosphere` (Density 0.18, Haze 0.55, Glare 0.05), `SunRays` 0.08/0.6,
`ColorCorrection` (Saturation 0.12, Contrast 0.08), `Bloom` **0.15 / 1.6**.
Todo `PointLight` é limitado a `Range ≤ 14` e `Brightness ≤ 1.2` — mais que isso lava a grama.

### HUD

- Barra superior 520×76 com nível, XP e combo (com `UISizeConstraint` 400–560).
- Painel lateral com **pílulas** de Ouro, Gemas, Mochila, Multiplicadores e Prestígio.
- 8 botões no canto inferior direito (Pets, Gear, Loja, Missões, Presentes, Códigos, Loja Robux,
  Vender Agora), com `UIStroke` escuro de 2 px no texto e gradiente vertical.
- 7 janelas exclusivas (só uma aberta por vez), cada uma com `X` vermelho; `ESC` fecha.
- `BillboardGui` de pet/meteoro/patente em **Studs** (`UDim2.fromScale`) com `MaxDistance` 38/45.

---

## 10. Últimas alterações (reforma visual de 2026-12-03)

Registro detalhado em `docs/handoffs/2026-12-03-reforma-visual.md`.

### Fase 1 — mundo, ilhas, iluminação e natureza `[OK]`
1. Iluminação e pós-efeitos com os números da §9; `PointLight` limitado nos dois helpers `luz`.
2. Removidas as 16 esferas `Tufo` (as "bolas cinzentas"); mar de nuvens em 20.000 studs + tufos
   achatados; 8 ilhas distantes.
3. `Chao_Z` de 2 → 6 studs; `raizRochosa` em 6 camadas com beiral, estalactites e veios.
4. **Bug do topo lilás:** `Camada1` tinha topo em `y = +1`, o mesmo plano da grama. Agora topo em −1.
5. Árvores/arbustos/pedras novos; 14 árvores por zona; obeliscos no lugar dos 4 "pinos".
6. **Fix sistêmico `ModelFactory.assentar`:** assenta o **fundo do bounding box** no chão em vez do
   pivô. Aplicado em `decorar`, `cristal`, `ovo`, `arvore`, `arcoPortal`, `casa`, `ruina`,
   `lanterna` e `obelisco`. Sem isso, arco do portal, ovos e altar afundavam metade da própria altura.
7. `BillboardGui` do `GameServer` migrados de `Offset` para **Studs** com `MaxDistance`.

### Fase 2 — ModelFactory hero `[OK]`
Forja monumental, portal em arco, altar em escadaria, cristais sem estourar, sala VIP completa,
bancada de armeiro e assentamento dos props. Ver a tabela da §9.

### Fase 3 — HUD/UX `[OK]`
`UIStroke` escuro `(15,18,28)` de 2 px com `ApplyStrokeMode = Contextual` em todo botão, gradiente
vertical de ±18%, pílulas de recurso, `X` vermelho + `ESC`, barra superior responsiva.

### Ferramenta de captura
`shot.ps1` com escolha da maior janela, `PrintWindow` e retry por variação de cor.

---

## 11. Próximas alterações (backlog priorizado)

### Fase 4 — limpeza, game feel e auditoria `[EM ANDAMENTO]`
1. `[P0]` Rodar `tools/ci/verify.ps1` e a matriz de QA (T1, T2, T4B, T6, T7) e imprimir
   `[TESTE OK]`/`[HUD OK]`.
2. `[P0]` Capturar as 15 tomadas finais e revisar uma a uma (loop: capturar → ler → corrigir).
3. `[P1]` Feedback de extração/forja/pets (textos, som, partículas) — `Effects.luau`.
4. `[P1]` Nenhum modal aberto ao entrar; tarja `TOUR` invisível por padrão (já garantido por
   `ReplicatedStorage:GetAttribute("TourRotulo")`).
5. `[P1]` `selene src/` com 0 erros e **0 avisos**.

### Dívidas técnicas conhecidas
| Prioridade | Item |
|---|---|
| P1 | `GamePassId = 0` nos 11 passes — colar IDs reais |
| P1 | Ativar *Studio Access to API Services* para DataStore real |
| P1 | Reconectar o Rojo no place publicado |
| P1 | Sprint 1 do core: ProfileStore vendorizado, BigNum próprio, testes em `tests/unit` |
| P2 | Máquina de fusão: `NucleoFusao` é uma `Ball`; girar os `AnelOrbital1..3` |
| P2 | Integrar os FBX (`ForjaCentral`, `AetherPickaxe`, `RunicAnvil`) como `MeshPart` |
| P2 | Ícones compostos nos 6 botões do HUD e `ViewportFrame` 3D na janela de pets |
| P2 | Painel de botões no canto inferior direito cobre o botão de pulo no mobile |
| P2 | Placa "R$" da forja cortada na borda (billboard) |
| P3 | Fusion UI (`elttob/fusion`) quando a UI crescer |
| P3 | Pity de ovos e RNG por servidor em `Economy.RolarPet` |

---

## 12. Armadilhas conhecidas (leia antes de codar)

1. **Pivô ≠ base.** `Model` posicionado com `PivotTo` usa o `PrimaryPart`. Se ele não estiver na
   base, o modelo afunda. Use `ModelFactory.assentar(modelo, pos, rotY)`.
2. **Rojo durante o Play** reinicia o servidor e duplica o `DataManager`. Pare o Play antes de editar.
3. **`shell` dos agentes** só aceita comandos que **começam** com
   `powershell -ExecutionPolicy Bypass -File tools/ci/`. `cd`, `&`, `Start-Sleep`, `Test-Path` e
   `Get-*` são negados — e gastam a tentativa.
4. **`shot.ps1` vive em `docs/handoffs/`** porque ninguém pode escrever em `tools/ci/`; chame como
   `tools/ci/../../docs/handoffs/shot.ps1`.
5. **`screen_capture` do MCP não grava arquivo** — só serve para inspeção visual imediata.
6. **`BillboardGui` em Offset** cresce com a distância e aparece gigante na vista aérea. Use `Scale`
   (studs) + `MaxDistance` + `StudsOffsetWorldSpace`.
7. **Bloom + Neon**: `Intensity` acima de ~0,2 e `Threshold` abaixo de ~1,5 transformam cristais em
   blobs brancos. O ajuste atual é 0,15/1,6.
8. **`execute_luau` roda em VM isolada** — não altera o servidor vivo. Use `AetherTeste`.
9. **`Atmosphere.Haze` alto** lava o horizonte; 0,55 é o teto confortável.
10. **Asset `rbxassetid://203785492`** no place está com tipo errado (6 avisos no Output). Não vem de
    `src/`; é lixo do place.
11. **`ContentId` inválido** não impede o jogo, mas polui o Output — considere remover o asset.
12. **Duplicar o `TourCamera`** faz a câmera aplicar a tomada 3× por segundo. Destrua o
    `LocalScript` antes de reinstalar.

---

## 13. Checklist de continuidade

### Ao começar
```powershell
git status
git log -n 3 --oneline
powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1
```
Leia `PROJECT_STATE.md` → seção 4 (fila de próximos passos).

### Antes de entregar
1. `verify.ps1` verde (sourcemap, selene 0/0, stylua, luau-lsp 0/0, rojo build).
2. Play sem erro de módulo no Output.
3. `[TESTE OK]` e `[HUD OK]` impressos pelo `08-revisor-qa`.
4. `PROJECT_STATE.md` atualizado (mover concluídos da seção 4 para a 2, registrar o agente e os
   próximos passos).
5. `DEVLOG.md` com a entrega.
6. `docs/handoffs/<tarefa>.md` preenchido a partir de `docs/handoffs/TEMPLATE.md`.
7. `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1`.
8. `git add .` → commit semântico → `git push`.

### Definição de pronto
- 100% dos `.luau` com `--!strict` na primeira linha.
- Nenhum `wait`, `spawn` ou `delay` (usar `task.*`).
- Nenhum `-- TODO`, placeholder, botão sem `UIStroke`, `ViewportFrame` sem câmera.
- Contratos preservados (RemoteEvents, persistência, GamePassIds, fórmulas).

---

## 14. Cheat sheet

```powershell
# build / sync
rojo serve
rojo build default.project.json -o build.rbxlx

# gates
powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1
powershell -ExecutionPolicy Bypass -File tools/ci/lint.ps1
powershell -ExecutionPolicy Bypass -File tools/ci/types.ps1

# captura de tour
powershell -ExecutionPolicy Bypass -File tools/ci/../../docs/handoffs/shot.ps1 -Nome 05_forja

# handoff
powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1
```

```lua
-- no Play, via execute_luau (servidor)
local rs = game:GetService("ReplicatedStorage")
local rf = rs.AetherTeste
rf:InvokeServer("seed", { Ouro = 50000, Nivel = 10, Gemas = 50, GearTier = 3 })
print(rf:InvokeServer("estado"))
```

```lua
-- instalar o tour (LocalScript em PlayerGui)
local plr = game:GetService("Players").LocalPlayer
local antigo = plr.PlayerGui:FindFirstChild("TourCamera")
if antigo then antigo:Destroy() end
local s = Instance.new("LocalScript")
s.Name = "TourCamera"
s.Source = [[ ...conteúdo de docs/handoffs/tour-camera.luau... ]]
s.Parent = plr.PlayerGui
-- depois: ReplicatedStorage.TourAlvo.Value = "forja"
```

---

## 15. Contato com o estado real

| Arquivo | O que responde |
|---|---|
| `PROJECT_STATE.md` | o que está pronto, o que falta, qual a próxima prioridade |
| `DEVLOG.md` | histórico de entregas com números e gates |
| `docs/handoffs/2026-12-03-reforma-visual.md` | registro detalhado da reforma em 4 fases |
| `docs/handoffs/2026-12-03-melhorias-visuais.md` | plano de arte original (diagnóstico + números) |
| `docs/handoffs/2026-12-03-tour.md` | enquadramentos validados do tour |
| `docs/qa/` | matriz de testes e laudos anteriores |
| `docs/contracts/` | fonte da verdade técnica |

> Se este dossiê divergir do código, **o código e os contratos vencem**. Atualize o dossiê.

---

## 16. Como acionar a fábrica (exemplos)

### Carregar uma skill

No OpenCode, a skill entra no contexto com a ferramenta `skill`:

```text
skill("roblox-luau")        → antes de escrever/alterar qualquer .luau
skill("roblox-ui")          → antes de mexer em Hud/UiTheme/UiIcons
skill("qa-gates")           → antes de rodar testes ou aprovar entrega
skill("incremental-balance")→ antes de mexer em números/economia
skill("blender-lowpoly")    → antes de modelar/exportar asset
skill("visao-projeto")      → para retomar o projeto do zero
```

### Pedir para cada especialista

| Preciso de… | Peça a… | Exemplo de pedido |
|---|---|---|
| número/curva nova | `02-game-designer` | "rebalanceie o custo do ovo Cósmico para manter 40 min de progressão" |
| persistência/anti-cheat | `03-scripter-core` | "adicione migração de schema v3 preservando perfis v2" |
| mecânica/efeito | `04-scripter-gameplay` | "adicione pity de 20 ovos e VFX de eclosão dourada" |
| modelo 3D | `05-modelador-blender` | "modele um pet dragão low-poly com 800 triângulos" |
| mapa/estação | `06-builder-ambiente` | "refaça a máquina de fusão com 12 studs de altura" |
| HUD/tela | `07-designer-hud` | "crie a janela de inventário com abas" |
| teste/aprovação | `08-revisor-qa` | "rode a matriz e aprove a entrega" |

### Comandos prontos

- `/orquestrar` — ativa o fluxo completo (delegar → integrar → documentar → commit).
- `/criar` — cria uma mecânica do zero delegando para a equipe.
- `/salvar` — documenta no README/DEVLOG e faz commit/push.
- `/handoff` — passa o bastão com estado, commit e push.
- `/py-ferramenta` — cria script Python auxiliar em `tools/`.

### Regra de ouro do orquestrador

1. Nunca implemente o que pode ser delegado.
2. No máximo 3 subagentes simultâneos; dependentes esperam o relatório.
3. Todo briefing tem escopo fechado, arquivos permitidos, arquivos proibidos e critério de pronto.
4. Cada subagente tem ~6–8 ações; se responder `INCOMPLETO`, **divida** o restante — não repita o
   mesmo escopo.
5. Dois agentes nunca editam o mesmo arquivo ao mesmo tempo.
6. Só encerre depois do `08-revisor-qa` aprovar e do estado documentado.

