# Avaliação de MCPs, plugins e ferramentas — 24/12/2026

**Escopo:** auditoria do ecossistema OpenCode/CLI/Studio/Blender/Python do Aether Forge Simulator, sem colocar segredos no repositório. Config global lida e sanitizada: `C:\Users\w\.config\opencode\opencode.json` (fora do Git).

## 1. Ecossistema instalado e saúde agora

| Item | Tipo | Estado verificado (24/12/2026 ~04:30 BRT) | Decisão |
|---|---|---|---|
| `Roblox_Studio` (MCP local via `%LOCALAPPDATA%\Roblox\mcp.bat`, codemode) | MCP | **Saudável**: `list_roblox_studios` retornou `build.rbxlx` em Edit (`5d7e7e84-b7da-40a3-93d0-88531474d76b`); `get_studio_state` OK; ferramentas `execute_luau`, `screen_capture`, `start_stop_play`, `get_console_output`, `close_place`, `open_place`, `save_place` e skills oficiais `rbx-*` disponíveis. | **MANTER** (não instalar plugin concorrente) |
| `blender` (`uvx mcp-for-blender`, localhost:9876) | MCP | Servidor configurado; `get_addon_status` falhou porque o app Blender não está aberto (Blender 5.3 instalado em `C:\Program Files\Blender Foundation\Blender 5.3`). Subir sob demanda. | **MANTER** |
| `serena` (`serena start-mcp-server`, codemode) | MCP | **Saudável**: `initial_instructions` OK; busca simbólica disponível; útil para navegar `src/` sem ler arquivos inteiros. | **MANTER** |
| `context7` (remoto) | MCP | Configurado; `resolve-library-id` testado. Docs de engine consultados também via `webfetch` de `create.roblox.com/docs`. | **MANTER** |
| `sequential-thinking` (`npx` local) | MCP | Configurado (startup sob demanda); útil só para planejamento pesado. | **MANTER** |
| `memory-graph` (script local) | MCP | Configurado; não duplicar com `opencode-agent-memory`. | **MANTER** |
| `playwright` (`@playwright/mcp@0.0.87`, headless) | MCP | Configurado; usado para web/QA; não necessário para UI Roblox (usar Studio MCP). | **MANTER** |
| `figma` (remoto) | MCP | Configurado no Desktop (`figma connected` no levantamento anterior); sem uso nesta maratona (UI validada no Studio). | **MANTER** |
| `sfxmint` (remoto keyless) | MCP | Conectado sem chave (`get_account` → `api_key_required`); buscas keyless não gastam cota; **nenhum download/cota usado** (9/15 intactos). | **MANTER** |
| `github` (remoto) | MCP | Desligado de propósito; `gh` CLI já autenticado cobre PR/CI. | **DESCARTADO** (duplicado) |
| `opencode-dcp@3.2.2` | Plugin | Ativo (compressão de contexto; já em uso nesta sessão). | **MANTER** |
| `opencode-tokenscope@2.1.0` | Plugin | Ativo (`/tokenscope`). | **MANTER** |
| `superpowers` (git), `oh-my-opencode@5.1.107`, `opencode-notifier@1.3.4` | Plugins | Ativos no config; sem alterações nesta rodada. | **MANTER** |
| `graphify` (plugin local) | Plugin | Mantido; não inflar com grafo paralelo à vault. | **MANTER** |
| `luau-lsp` 1.70.1, `stylua` 2.6.0, `selene` 0.28.0, `rojo` 7.7.1, `lune` 0.8.9, `wally` 0.3.2 | Ferramentas (Rokit) | Fixadas em `rokit.toml`; `verify.ps1` 5/5 OK. | **MANTER** |
| Python 3.12.3 + `pytest`; Node v26.13.0 / npx 12.2.2; ffmpeg/ffprobe 9.0.2 | Ferramentas | `ruff`/`flake8` ausentes (scripts Python usam stdlib + `py_compile`); `pyyaml` disponível. | **MANTER** |

> Observação: o comando `opencode mcp list` via launcher (`opencode.cmd` stub) responde que o CLI não está instalado fora do launcher. A auditoria de MCPs foi feita pela configuração sanitizada + chamadas reais às ferramentas MCP.

## 2. Candidatos avaliados

### 2.1 `repomix` — **AVALIADO, usar via CLI sob demanda (não registrar MCP)**

- **Versão testada:** `npx -y repomix --version` → **1.19.0** (Node 26.13.0; startup do npx ~5–15 s).
- **Teste real:** `npx -y repomix src/shared --style json --output %TEMP%\repomix-aether-test.json --quiet` → exit 0, 230.041 B.
- **Recursos confirmados no README oficial:** XML/Markdown/JSON/plain, `--compress` (Tree-sitter, ~70% menos tokens), `--include/--ignore`, `--token-count-tree`, `--split-output`, `--stdin`, Secretlint na saída, `--mcp` + `--sandbox` (confinado ao workspace), `--token-budget` para CI.
- **Decisão:** **não** registrar como MCP no `opencode.json` global agora — o servidor adiciona ~8 ferramentas e o startup via `npx -y` é lento; o uso pontual via CLI já cobre snapshot/contagem de tokens sob demanda, e o projeto já tem `serena`, `graphify` e a vault. Se for ativar como MCP no futuro, usar `["npx","-y","repomix","--mcp","--sandbox"]` e reiniciar o OpenCode; nunca apontar para repositórios não confiáveis sem `--sandbox`.
- **Comandos recomendados (sem gravar lixo no repo):**
  ```powershell
  npx -y repomix "src/**/*.luau,src/**/*.json" --style json --output "$env:TEMP\aether-repomix.json" --quiet
  npx -y repomix "src" --token-count-tree 800
  npx -y repomix "src" --compress --stdout | Measure-Object -Word -Character
  ```
- **Impacto em contexto:** 0 tokens fixos se via CLI; como MCP, ~8 ferramentas sempre listadas (+~800–1.500 tokens de catálogo) e sob risco de saída gigante (mitigar com `--compress`/`grep`).

### 2.2 MCPs de Roblox Studio concorrentes — **DESCARTADOS para produção (manter o atual)**

| Recurso | Atual (`Roblox_Studio` local) | `@chrrxs/robloxstudio-mcp` (MIT, README 24/12) | `@el4cteo/rbx-studio-mcp` (MIT, README 24/12) |
|---|---|---|---|
| Contexto de execução | `execute_luau` em Edit/Server/Client; `start_stop_play`; `get_console_output`; `screen_capture`/`video_capture`; `open_place`/`close_place`/`save_place`; skills oficiais `rbx-*` (`rbx-debug`, `rbx-perf-profiling`, `rbx-device-simulator-lua`, `rbx-instrument-analytics`, `rbx-process-receipt-misuse`, etc.) | `eval_server_runtime`/`eval_client_runtime` (mesmo require cache, breakpoints); `multiplayer_playtest` multi-cliente; `capture_script_profiler`, `capture_micro_profiler`, `get_memory_breakdown`, `get_scene_analysis`; `get_roblox_docs`; `get_roblox_skills`; `manage_monetization`, `manage_experience` (Open Cloud); `search_assets`/`preview_asset` | Bridge Rust (127.0.0.1:44755, push-based ~13,6 ms/chamada vs 25,8 ms polling); ~35 tools; `sync` pull/push/watch com checagem `luau-lsp`; `playtest`; `screenshot frames=6`; `device` (emulação); `datastore target=live`; `universe` (restart/message/logs/analytics); `assets upload`; `script_read/edit`; painel de console no Studio |
| Entrega do plugin | Já instalado e funcionando neste Studio | Instala plugin próprio (`--auto-install-plugin`) e exige fechar/reabrir Studio | Instala `StudioMCP.rbxmx`; portas próprias |
| Risco de conflito | — | Dois plugins MCP no Studio, portas/bridges independentes, permissões Open Cloud amplas (money/universe) | idem; bridge próprio 44755; permissões de crédito por jogo |
| Impacto em contexto | Catálogo atual já grande (codemode reduz) | +muitas ferramentas; mitigável com `--compact`/`--defer-tools` | +35 ferramentas; idem |
| Veredito | **MANTER** | **DESCARTADO agora** (não instalar concorrente sem necessidade comprovada) | **DESCARTADO agora** |

- **Gaps reais do MCP atual que valem monitorar (FUTURO):** playtest multiplayer simultâneo com coleta por cliente, profiler de memória/MicroProfiler e sync bidirecional de scripts com gate `luau-lsp`. Nada disso bloqueia a maratona: usamos `execute_luau` Client/Server + `screen_capture` + Device Simulator + Lune.
- **Regra:** nunca instalar dois plugins MCP de Studio ao mesmo tempo nesta máquina. Se o atual falhar de forma recorrente, avaliar `@el4cteo/rbx-studio-mcp` (sync/device) ou `@chrrxs/robloxstudio-mcp` (`--compact`) em ambiente separado antes de trocar.

### 2.3 Outros plugins/MCPs — **DESCARTADOS**

| Candidato | Motivo |
|---|---|
| `@tavily/opencode-plugin` | Exige chave paga/credencial nova; `websearch` do host retornou HTTP 402 (sem créditos) e `webfetch` em docs oficiais + Context7 cobriram a pesquisa sem custo. |
| `opencode-smart-title` | Cosmético; não agrega ao produto nem aos gates; mais um plugin para manter. |
| `opencode-agent-memory` | Duplica `memory-graph` + vault Obsidian + `crew.py`; risco de duas memórias divergentes. |
| `github-mcp-server` | `github` remoto já está pré-configurado e desligado; `gh` CLI autenticado resolve PR/CI sem inflar contexto. |
| `ruff`/`flake8` | Não instalados; scripts Python são stdlib e passam por `py_compile` + execução real (`auditar_projeto.py`, `preparar_sfx_upload.py`, `atualizar_vault.py`). Instalar linter só se o volume de Python crescer. |

## 3. Melhorias de análise estática recomendadas (sem quebrar gates)

- `selene.toml` atual (`std = "roblox"`, `multiple_statements = "allow"`): suficiente — `selene src/` = 0/0. Não ligar lints ruidosos (ex.: `shadowing`) sem varredura prévia.
- `verify.ps1`: 5 gates em ~8 s; já cobre sourcemap, selene, stylua, luau-lsp (0/0) e build. **Não alterado** para preservar baseline; o run de testes Lune (`lune run tests/run.luau`) entra nos gates manuais/CI desta maratona.
- `luau-lsp analyze` usa `tools/ci/globalTypes.d.luau` (891 KB) e `sourcemap.json` (ignorado no Git) — manter `rojo sourcemap` antes do analyze (já feito pelo `verify.ps1`).

## 4. Resumo de custo/benefício

- **Instalado nesta rodada:** nada (0 plugins/MCPs novos, 0 segredos adicionados ao repo).
- **Testado e aprovado para uso sob demanda:** `repomix` 1.19.0 via `npx` CLI.
- **Economia de contexto:** manter catálogo atual sem MCPs extras evita ~1.500–3.000 tokens fixos/sessão; `serena` + `wc`/`grep` + repomix CLI cobrem busca estrutural.
- **Próxima revisão:** somente se o Studio MCP atual apresentar falha bloqueante ou se surgir necessidade real de multiplayer/profiler (avaliar `@chrrxs/robloxstudio-mcp --compact` em teste isolado).
