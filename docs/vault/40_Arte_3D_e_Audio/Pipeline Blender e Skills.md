---
id: pipeline-blender-skills
tipo: guia
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/tooling/pipeline-blender.md, tools/blender_pipeline/gerar_artefatos.py, debug_screenshots/tooling/blender_test_render.png, debug_screenshots/tooling/blender_resumo.json]
tags: [arte3d, referencia]
---

# Pipeline Blender e Skills

Guia completo: `docs/tooling/pipeline-blender.md`. Status (22/12/2026): **Blender 5.3.0 + MCP for Blender v2.7.0 (addon 2.11, protocolo 23) conectados** (`uvx mcp-for-blender`, servidor local `127.0.0.1:9876`). Nenhum `rbxassetid://` inventado.

## 1. Core de skills Blender (MIT)

Origem externa: `C:\Projetos\_referencias\blender-skills` (repositorio `arjun988/blender-skills`, licenca MIT, v1.3.0, 95 skills). O repositorio **nao e commitado**; 15 skills core foram espelhadas localmente para o kit Roblox em `.opencode/skills/` (ignorado pelo `.gitignore`) e ficam acessiveis ao Claude via junction `.claude/skills/` (tambem ignorada). Ver [[ADR-005 - Uso Controlado de Skills Externas]] e [[Indice Blender Skills (Core + Catalogo)]].

<!-- AUTO:START -->
Core de 15 skills Blender (MIT, repositorio externo `arjun988/blender-skills`, fora do Git):

| Skill | Arquivos locais | Disponivel |
|---|---:|---|
| `blender-director` | 2 | sim |
| `lowpoly-style` | 2 | sim |
| `stylized-style` | 3 | sim |
| `prop-artist` | 4 | sim |
| `character-artist` | 3 | sim |
| `creature-artist` | 3 | sim |
| `materials` | 3 | sim |
| `uv-workflow` | 3 | sim |
| `rigging` | 3 | sim |
| `animation` | 3 | sim |
| `lighting` | 3 | sim |
| `asset-optimization` | 2 | sim |
| `qa-review` | 3 | sim |
| `export-pipeline` | 2 | sim |
| `lookdev` | 3 | sim |

**Core local:** 15/15 skills em `.opencode/skills/` (ignorado) + junction `.claude/skills/`.
<!-- AUTO:END -->

- **Skills core:** `blender-director`, `lowpoly-style`, `stylized-style`, `prop-artist`, `character-artist`, `creature-artist`, `materials`, `uv-workflow`, `rigging`, `animation`, `lighting`, `asset-optimization`, `qa-review`, `export-pipeline`, `lookdev`.
- Uso sob demanda: carregue no maximo a skill relevante para a tarefa (ex.: `rigging` + `animation` para o mineiro; `materials` + `lookdev` para o cristal); nao carregar o kit inteiro.

## 2. Pipeline headless

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_artefatos.py
```

- Saidas em `assets/blender_src/` (ignoradas): `minicristal_eter.glb`, `minicristal_eter.fbx`, `minerador_teste.fbx`, `aether_forge_blender_teste.blend`.
- Resumo tecnico em `debug_screenshots/tooling/blender_resumo.json`; render de preview em `debug_screenshots/tooling/blender_test_render.png` (1280x720, Cycles CPU 40 samples).
- Detalhes de cada artefato: [[Catalogo de Assets 3D]].

## 3. Convencoes Blender -> Roblox

- **Unidades:** 1 unidade Blender = 1 metro; Roblox ~3,57 studs por metro (`studs ≈ metros / 0,28`).
- **Origem:** sempre no centro da base (`min Z = 0`), escala/rotacao aplicadas.
- **Eixos:** Blender Z para cima e frente em -Y; FBX exporta `Y Up`/`-Z Forward`; GLB sai `+Y Up`.
- **Escala na importacao:** conferir `model:GetBoundingBox()` no Studio; GLB costuma chegar ~3,57x menor (1 m = 1 stud) e FBX ~28x maior (1 cm = 1 stud) — corrigir o fator antes de usar.
- **Materiais:** `Aether_*` em Principled BSDF; baixos budgets de triangulos (props: centenas; personagens: milhares).

## 4. Melhorias alvo do render de teste

O render `debug_screenshots/tooling/blender_test_render.png` mostra o minicristal ciano/roxo com base octogonal e aro dourado a esquerda e o minerador blocky a direita. Aplicar o core de skills para evoluir o modelo antes de qualquer importacao no jogo:

- **Encaixe de ferramenta (`rigging` + `prop-artist`):** prender o cabo da picareta/ferramenta de forma limpa ao osso da mao do minerador (`Arm_R`/`Hand_R`), sem flutuar nem atravessar o braco; usar constraint/parent no osso correto e testar nas poses `idle` e `minerar`.
- **Proporcoes (`character-artist` + `lowpoly-style`):** decidir R6 ou R15 real e ajustar proporcoes do torso/bracos/pernas; adicionar **chanfros leves** (bevel) nas silhuetas principais para leitura melhor sem estourar o budget de triangulos.
- **Cristal de Eter (`materials` + `lookdev`):** aumentar contraste e brilho com `Emission` controlada no material `Aether_CristalEter` (e realce no aro dourado), evitando aspecto palido/plano no pedestal; revisar no Cycles e depois no Studio.
- **Checklist antes de exportar:** [[Checklist Pre-Publish e Smoke Test]], `verify.ps1`, importacao em sandbox (nunca salvar sobre `build.rbxlx`) e nenhum ID ficticio.

## 5. Riscos e pendencias

- Importacao/animacoes no Studio ainda **nao executadas** (checklist na secao 7 do guia).
- `src/client/ClientAnimationController.client.luau` permanece **intocado** ([[ADR-003 - Trava em ClientAnimationController]]).
- Um cliente MCP por vez falando com o Blender; pare a sessao antes de abrir outra.

## Ligacoes

- [[MOC - Arte 3D e Audio]] · [[Catalogo de Assets 3D]] · [[Animacoes e Trava ClientAnimationController]] · [[docs/tooling/pipeline-blender|docs/tooling/pipeline-blender.md]]
