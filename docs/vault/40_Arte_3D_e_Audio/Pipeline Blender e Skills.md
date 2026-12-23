---
id: pipeline-blender-skills
tipo: guia
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [docs/tooling/pipeline-blender.md, docs/tooling/pipeline-hibrido-meshy.md, tools/blender_pipeline/limpar_meshy.py, tools/blender_pipeline/gerar_artefatos.py, tools/blender_pipeline/gerar_cristal_eter_instavel.py, debug_screenshots/tooling/blender_test_render_v3.png, debug_screenshots/tooling/blender_closeup_mao_v4_frente.png, debug_screenshots/tooling/blender_closeup_mao_v4_lado.png, debug_screenshots/tooling/blender_closeup_mao_v4_traseiro.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1_alt.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1_lado.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1_topo.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1_comparativo.png, debug_screenshots/tooling/blender_resumo.json, debug_screenshots/tooling/blender_cristal_instavel_resumo.json]
tags: [arte3d, referencia]
---

# Pipeline Blender e Skills

Guia completo: `docs/tooling/pipeline-blender.md`. Status (23/12/2026): **Blender 5.3.0 + MCP for Blender v2.7.0 (addon 2.11, protocolo 23) conectados** (`uvx mcp-for-blender`, servidor local `127.0.0.1:9876`), `MineradorCorpo` **v4** (1.500 tris, dedos arredondados com folga validada de 2 mm) e `CristalEterInstavel` v3.1. Para malhas orgânicas do Meshy, use o pipeline complementar [[Pipeline Hibrido Meshy e Blender]] (`tools/blender_pipeline/limpar_meshy.py`, 1 unidade = 1 stud). Nenhum `rbxassetid://` inventado.

## 1. Core de skills Blender (MIT)

Origem externa: `C:\Projetos\_referencias\blender-skills` (repositório `arjun988/blender-skills`, licença MIT, v1.3.0, 95 skills). O repositório **não é commitado**; 15 skills core foram espelhadas localmente para o kit Roblox em `.opencode/skills/` (ignorado pelo `.gitignore`) e ficam acessíveis ao Claude via junction `.claude/skills/` (também ignorada). Ver [[ADR-005 - Uso Controlado de Skills Externas]] e [[Indice Blender Skills (Core + Catalogo)]].

%% AUTO:START %%
Core de 15 skills Blender (MIT, repositório externo `arjun988/blender-skills`, fora do Git):

| Skill | Arquivos locais | Disponível |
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
%% AUTO:END %%

- **Skills core:** `blender-director`, `lowpoly-style`, `stylized-style`, `prop-artist`, `character-artist`, `creature-artist`, `materials`, `uv-workflow`, `rigging`, `animation`, `lighting`, `asset-optimization`, `qa-review`, `export-pipeline`, `lookdev`.
- Uso sob demanda: carregue no máximo a skill relevante para a tarefa (ex.: `rigging` + `animation` para o mineiro; `materials` + `lookdev` para o cristal); não carregar o kit inteiro.

## 2. Pipeline headless

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_artefatos.py
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_cristal_eter_instavel.py
```

- Saídas em `assets/blender_src/` (ignoradas): `minicristal_eter.glb`, `minicristal_eter.fbx`, `minerador_teste.fbx`, `aether_forge_blender_teste.blend`, `cristal_eter_instavel.glb`, `cristal_eter_instavel.fbx`, `cristal_eter_instavel.blend`.
- Resumos técnicos em `debug_screenshots/tooling/blender_resumo.json` (v4) e `blender_cristal_instavel_resumo.json` (**v3.1**); renders em `debug_screenshots/tooling/blender_test_render_v3.png` (1280×720, Cycles 48 samples), `blender_closeup_mao_v4_frente.png` / `_lado.png` / `_traseiro.png` (close-ups v4 da mão/picareta em 3 ângulos; v3 como histórico local) e `blender_cristal_instavel_v3_1.png`, `_alt.png` (trás), `_lado.png`, `_topo.png` e `_comparativo.png` (MinicristalEter + MineradorCorpo).
- Pipeline híbrido: `tools/blender_pipeline/limpar_meshy.py` (presets pet/criatura, `--preserve-rig`, teto 20k tris por malha, QA JSON + 5 renders) e guia em [[Pipeline Hibrido Meshy e Blender]] / `docs/tooling/pipeline-hibrido-meshy.md`.
- Detalhes de cada artefato e checklist QA: [[Catalogo de Assets 3D]].

## 3. Convenções Blender -> Roblox

- **Unidades:** 1 unidade Blender = 1 metro; Roblox ~3,57 studs por metro (`studs ≈ metros / 0,28`).
- **Origem:** sempre no centro da base (`min Z = 0`), escala/rotacao aplicadas.
- **Eixos:** Blender Z para cima e frente em -Y; FBX exporta `Y Up`/`-Z Forward`; GLB sai `+Y Up`.
- **Escala na importação:** conferir `model:GetBoundingBox()` no Studio; GLB costuma chegar ~3,57x menor (1 m = 1 stud) e FBX ~28x maior (1 cm = 1 stud) — corrigir o fator antes de usar.
- **Materiais:** `Aether_*` em Principled BSDF; baixos budgets de triângulos (props: centenas; personagens: milhares).

## 4. Melhorias aplicadas na v3 (22/12/2026) e v3.1 (23/12/2026)

O render v2 mostrava o minicristal ciano/roxo e o minerador blocky com a picareta simples. Na v3, o core de 15 skills foi reaplicado em `tools/blender_pipeline/` (Blender 5.3.0) e validado em render Cycles:

- **Picareta e mão (`rigging` + `prop-artist` + `character-artist`):** picareta de *Aether Forge* presa ao osso `Hand_R` — cabeça arqueada facetada dourada (loft hexagonal) com ponta de aço afiada e ponta de cristal de Éter ciano emissiva, soquete e aro dourado no encontro cabo-cabeça; cabo curto com 2 mm de folga da palma (não atravessa a mão), pomo dourado e luva em C (2 laterais + 4 dedos). **v4:** os 4 dedos (`LuvaDedo1..4`) receberam bevel de 10 mm em 2 segmentos; `validar_folga_luva_cabo(partes)` mede os vértices no mundo e exige folga ≥ 1,5 mm entre o verso de cada dedo e a frente do `CaboPicareta` antes de juntar a malha (medido: 0,002 m nos 4 dedos). Zero clipping conferido em `blender_closeup_mao_v4_frente.png` (frente), `_lado.png` (lado) e `_traseiro.png` (trás). Malha do mineiro com **1.500 triângulos**, **9 ossos** e poses `idle`/`minerar` (frames 1–30 @ 30 fps).
- **Cristal de Éter Instável v3.1 (`materials` + `lookdev` + `stylized-style` + `uv-workflow` + `asset-optimization` + `qa-review` + `export-pipeline`):** cluster assimétrico massivo de facetas pontiagudas (núcleo central + 7 espigões), veios/fissuras emissivos ciano `#64E1FF` e violeta `#A855F7`, 5 lascas orbitais, anel dourado inclinado/fragmentado (3 arcos com runas) e pedestal hexagonal em degraus com aro dourado e runas violeta; **1.170 triângulos**, 659 vértices, 6 materiais, 14,64 × 14,32 × 11,53 studs (`4,099×4,009×3,229 m`), base Z=0, pivô (0,0), UV `UVMap` (2.658 loops), sem texturas externas. A v3.1 corrigiu o clipping do anel ([[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]]): `_analisar_folga_anel` recorta os triângulos dos obstáculos na faixa inclinada e exige **folga mínima `0,1335 m`** (anel 0,1943 m / runas 0,1335 m, crítico `EspigaoEter4`) antes de juntar/exportar/renderizar; renders frente/trás/lado/topo/comparativo `blender_cristal_instavel_v3_1*.png`; status `candidato_pronto_para_sandbox` em [[Catalogo de Assets 3D]] e padrão em [[WIN-012 - Folga geometrica verificada no anel do CristalEterInstavel]].
- **Checklist antes de importar:** [[Checklist Pre-Publish e Smoke Test]], `tools/ci/verify.ps1`, importação em sandbox (nunca salvar sobre `build.rbxlx`) e nenhum ID fictício.

## 5. Riscos e pendências

- Importação no Studio e animações ainda **não executadas** em sandbox; o `CristalEterInstavel` v3.1 é candidato (`candidato_pronto_para_sandbox`) e não está plugado no evento.
- `src/client/ClientAnimationController.client.luau` permanece **intocado** ([[ADR-003 - Trava em ClientAnimationController]]).
- Um cliente MCP por vez falando com o Blender; pare a sessão antes de abrir outra.
- Renders e binários são locais (ignorados no Git); nenhum publish foi feito nesta rodada (v263 permanece publicada).

## Ligações

- [[MOC - Arte 3D e Audio]] · [[Catalogo de Assets 3D]] · [[Pipeline Hibrido Meshy e Blender]] · [[Animacoes e Trava ClientAnimationController]] · [[docs/tooling/pipeline-blender|docs/tooling/pipeline-blender.md]]
