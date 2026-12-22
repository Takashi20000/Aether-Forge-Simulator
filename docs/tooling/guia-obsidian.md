# Guia do Obsidian (cofre do projeto)

Status: Obsidian 1.12.7 instalado em `C:\Users\w\AppData\Local\Programs\Obsidian\Obsidian.exe`. O **cofre e a raiz do repositorio** (`C:\Projetos\NOME-DO-JOGO`), com configuracao `.obsidian/app.json` versionada e filtros de exclusao para nao poluir o grafo.

## 1. Abrir o cofre

1. Abra o Obsidian.
2. Escolha **Open folder as vault** / **Abrir pasta como cofre**.
3. Selecione `C:\Projetos\NOME-DO-JOGO`.
4. O painel inicial e `docs/vault/00 - Painel Aether Forge.md` (MOC com links para estado, devlog, auditorias e pipelines).
5. **Smoke test real (22/12/2026):** o cofre foi aberto no Obsidian 1.12.7 (janela `New tab - NOME-DO-JOGO - Obsidian 1.12.7`), criando `.obsidian/workspace.json` e `.obsidian/core-plugins.json` (ignorados pelo Git). `python tools/validar_vault.py` retornou `VAULT_OK notas=6 links=51 notas_indexaveis=112`.

Se o registro de cofres (`%APPDATA%\obsidian\obsidian.json`) ainda nao existir, abrir a pasta pelo assistente cria o registro. O arquivo de workspace (`workspace*.json`) e gerado localmente e nao vai para o Git.

## 2. Estrutura do cofre

```text
C:\Projetos\NOME-DO-JOGO
├── PROJECT_STATE.md              (estado atual do projeto)
├── DEVLOG.md                     (historico de entregas)
├── docs/
│   ├── vault/                    (6 notas novas: painel, arquitetura, economia, UI, roadmap, pets/mundo)
│   ├── qa/                       (relatorios e matrizes de teste)
│   ├── tooling/                  (guias Blender, Figma, SFXMint, Obsidian)
│   ├── ARCHITECTURE.md, ROADMAP.md, ...
├── src/                          (codigo Luau; fontes da verdade)
├── tools/                        (scripts Python/PowerShell)
└── vault/                        (cofre LEGADO preservado, ignorado no Obsidian)
```

As seis notas em `docs/vault/` sao:

1. `00 - Painel Aether Forge.md` — MOC principal.
2. `01 - Arquitetura e Sistemas.md` — mapa de `src/client`, `src/server`, `src/shared`.
3. `02 - Economia e Balanceamento.md` — valores reais de configs (sem numeros inventados).
4. `03 - Design System UI.md` — tema escuro, `UiTheme`, `UiIcons`, tipografia e safe zones.
5. `04 - Roadmap e Modelos 3D.md` — proximos passos pos-v263.
6. `05 - Pets e Mundo.md` — pets, ovos, raridades, zonas e eventos.

O cofre legado `vault/` **nao foi movido nem apagado**; ele fica fora do indice do Obsidian para evitar notas duplicadas no grafo.

## 3. O que e ignorado (`userIgnoreFilters`)

Configurado em `.obsidian/app.json`:

- Pastas de ferramentas/estado: `.git/`, `.obsidian/`, `.opencode/`, `.serena/`, `node_modules/`, `debug_screenshots/`, `tools/_vendor/`.
- Cofre legado: `vault/`.
- Referencias pesadas e binarios: `assets/refs-ui/`, `assets/refs-3d/`, `assets/refs-3d-nobg/`, `assets/triagem-3d/`, `assets/triagem-gemini/`, `assets/raw_glb/`, `assets/rigged_fbx/`, `assets/archive_test/`, `assets/blender_src/`, `assets/sfx/*.mp3|ogg|wav|flac`.
- Build/artefatos Roblox: `build.rbxl`, `build.rbxlx`, `*.rbxlx`, `*.rbxl`, `sourcemap.json`.

`PROJECT_STATE.md`, `DEVLOG.md`, `docs/qa/`, `docs/tooling/` e `docs/vault/` ficam indexados normalmente.

## 4. O que vai para o Git

O `.gitignore` ignora todo `.obsidian/*`, exceto:
- `.obsidian/app.json` (filtros e preferencias uteis);
- `.obsidian/appearance.json` (tema escuro/acento).

Assim `workspace*.json`, cache, hotkeys e estado local nunca sao commitados, mas o cofre abre igual em outra maquina. Se no futuro houver plugins/comunidade, avalie versionar apenas a lista de plugins sem seus dados/caches.

## 5. Relacao com memory-graph, Graphify e Serena

- **Obsidian (`docs/vault/`)**: conhecimento humano, navegacao por links e contexto de produto. E um MOC curado manualmente.
- **memory-graph** (servidor MCP local `memory-mcp.cjs`): memoria de sessoes/agentes; nao e um espelho da documentacao e nao deve receber copias automaticas das notas.
- **Graphify**: grafo de codigo/arquitetura gerado automaticamente; serve para consultas sobre o repositorio, nao para substituir o cofre.
- **Serena**: busca simbolica no codigo.

Para nao duplicar esforco: as notas do cofre sao **resumos curtos com ponteiros** para os arquivos reais; numeros de economia devem ser conferidos na fonte (`src/shared/GameConfig.luau`, `Economia`/configs) antes de mudancas. Grafos automaticos (Graphify/saidas geradas) devem ficar fora de `docs/vault/` ou em pastas ignoradas, evitando dois grafos concorrentes. Quando uma config mudar, atualize a nota correspondente e o `PROJECT_STATE.md` na mesma entrega.

## 6. Validacao rapida

```powershell
# JSON valido
python -c "import json; json.load(open('.obsidian/app.json', encoding='utf-8')); json.load(open('.obsidian/appearance.json', encoding='utf-8')); print('OBSIDIAN_JSON_OK')"

# Links internos [[...]] e arquivos existentes
python tools/validar_vault.py
```

`tools/validar_vault.py` (somente stdlib) varre `docs/vault/*.md`, confere todos os `[[alvos]]` contra notas `.md` do cofre e falha se algum link estiver quebrado.
