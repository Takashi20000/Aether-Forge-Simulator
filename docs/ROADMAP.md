# Roadmap — Aether Forge Simulator

## Sprints

| Sprint | Entrega | Gate |
|---|---|---|
| **0 — Bootstrap** | Toolchain, agentes, skills, contratos, CI, teste de fumaça | G0/G1 |
| **1 — Core loop** | Mineração → venda → upgrade, ProfileStore, BigNum, anti-cheat | G1/G2/G4 |
| **2 — Progressão** | Rebirth, zonas, pets/ovos, inventário, pity | G1/G2 |
| **3 — UI/Game feel** | HUD responsiva, VFX, câmera, sons, mobile | G2/G3/G6 |
| **4 — Conteúdo 3D** | Pipeline Blender, ilhas, portais, máquinas, otimização | G3/G5/G6 |

## Gates

| Gate | Critério |
|---|---|
| **G0** | `selene` 0/0, `stylua --check` ok, `rojo build` ok |
| **G1** | `luau-lsp` ≤ baseline (0 após a Sprint 1); testes unitários verdes |
| **G2** | Play sem erro de módulo; RemoteEvents sem erro; save/load ok |
| **G3** | FPS mobile ≥ 30; heartbeat estável; sem vazamento de conexões |
| **G4** | Session lock, migração, fallback de API Services, sem dupe |
| **G5** | Assets: tri budget, escala, colisão, moderação |
| **G6** | Auditoria visual: screenshot antes/depois, HUD sem sobreposição |

## Orçamento de tokens (DeepSeek V4.1 Flash)

| Regra | Efeito |
|---|---|
| Orquestrador lê só `PROJECT_STATE.md`, contratos e handoffs | evita despejar `GameServer.luau` (36 KB) no contexto |
| Task card com arquivos e critério de pronto | menos exploração, mais execução |
| `steps` por agente (12–40) | impede loops longos |
| `read` com offset/limite; `grep` antes de abrir | contexto cirúrgico |
| QA devolve laudo de até 30 linhas | não polui o orquestrador |
| Imagens só no QA/Blender, com `max_size` pequeno | screenshots não ficam caros |
| `codemode: true` nos MCPs | agrupa tools e reduz schemas |
| MCP negado por padrão | instruções do servidor são omitidas quando todas as tools estão negadas |

## Riscos

| Risco | Mitigação |
|---|---|
| MCP do Studio/Blender muda schema | pinar versões; testar `get_studio_state`/`get_addon_status` antes de cada sprint |
| Fork de Wally desatualizado | pinar versão; preferir repo oficial + commit |
| ProfileStore sem pacote Wally | vendorizar o ModuleScript oficial em `src/shared/vendor/` |
| API Services desligado no Studio | fallback em memória explícito + teste com API ligada antes de publicar |
| Memória mobile com muitos pets | budgets, materiais compartilhados, limite de visíveis, `StreamingEnabled` |
| Contexto estourado | isolamento de MCP, task cards, `steps`, laudos compactos |
| Baseline de tipos (45) | **zerado na Sprint 1**; gate agora exige 0 |
