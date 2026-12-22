---
id: indice-blender-skills
tipo: indice-externo
dominio: referencia
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/tooling/pipeline-blender.md, .gitignore, tools/blender_pipeline/gerar_artefatos.py]
tags: [referencia, arte3d]
---

# Indice Blender Skills (Core + Catalogo)

Referencia externa **nao copiada para o Git**. Clone local: `C:\Projetos\_referencias\blender-skills` (fora do repo; 581 arquivos / 1,6 MB). Origem: `https://github.com/arjun988/blender-skills`; licenca **MIT** (Copyright 2026 blender-skills contributors), versao v1.3.0; catalogo completo com **95 skills** em `.claude/skills/`.

## Core selecionado (15 skills, MIT)

| Skill | Uso principal no Aether Forge |
|---|---|
| `blender-director` | coordenar pipeline e criterios de entrega 3D |
| `lowpoly-style` | estilo low-poly limpo e legivel para Roblox |
| `stylized-style` | direcao estilizada, forma e cor |
| `prop-artist` | prop de cena (picareta, base, decoracao) |
| `character-artist` | anatomia/proporcoes do minerador (R6/R15) |
| `creature-artist` | criaturas/pets estilizados |
| `materials` | materiais Principled, contraste e `Emission` |
| `uv-workflow` | UVs e texel density quando houver textura |
| `rigging` | armature, ossos, encaixe de ferramenta na mao |
| `animation` | takes `idle`/`minerar` e loops 30 fps |
| `lighting` | luz de cena/render de preview |
| `asset-optimization` | budgets de triangulos e limpeza |
| `qa-review` | revisao visual/tecnica antes de exportar |
| `export-pipeline` | FBX/GLB com eixos, origem e escala corretos |
| `lookdev` | iteracao render -> correcao -> render |

- Opcional (nao copiada): `texture-workflow` entre as 95 disponiveis.

## Como esta instalado (fora do Git)

- Copia local das 15 skills em `.opencode/skills/<nome>/` (ignorada pelo `.gitignore`, secao Blender Skills).
- Junction `.claude/skills` -> `.opencode/skills` (tambem ignorada) para o Claude Code enxergar as mesmas skills.
- **Nenhum arquivo de terceiro vai para o commit**; o repositorio externo permanece a fonte. Detalhes de licenca/origem: `docs/tooling/pipeline-blender.md` e [[ADR-005 - Uso Controlado de Skills Externas]].
- Aplicacao pratica no render de teste: [[Pipeline Blender e Skills]] (encaixe da ferramenta no osso da mao, proporcoes R6/R15 com chanfros leves, `Emission`/contraste no cristal de Eter).

## Ligacoes

- [[000 - Home Aether Forge]] · [[Pipeline Blender e Skills]] · [[Catalogo de Assets 3D]] · [[MOC - Arte 3D e Audio]]
