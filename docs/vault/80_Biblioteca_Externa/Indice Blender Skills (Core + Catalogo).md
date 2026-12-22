---
id: indice-blender-skills
tipo: indice-externo
dominio: referencia
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/tooling/pipeline-blender.md, .gitignore, tools/blender_pipeline/gerar_artefatos.py]
tags: [referencia, arte3d]
aliases: ["Índice Blender Skills (Core + Catálogo)"]
---

# Índice Blender Skills (Core + Catálogo)

Referência externa **não copiada para o Git**. Clone local: `C:\Projetos\_referencias\blender-skills` (fora do repo; 581 arquivos / 1,6 MB). Origem: `https://github.com/arjun988/blender-skills`; licença **MIT** (Copyright 2026 blender-skills contributors), versão v1.3.0; catálogo completo com **95 skills** em `.claude/skills/`.

## Core selecionado (15 skills, MIT)

| Skill | Uso principal no Aether Forge |
|---|---|
| `blender-director` | coordenar pipeline e critérios de entrega 3D |
| `lowpoly-style` | estilo low-poly limpo e legível para Roblox |
| `stylized-style` | direção estilizada, forma e cor |
| `prop-artist` | prop de cena (picareta, base, decoração) |
| `character-artist` | anatomia/proporcoes do minerador (R6/R15) |
| `creature-artist` | criaturas/pets estilizados |
| `materials` | materiais Principled, contraste e `Emission` |
| `uv-workflow` | UVs e texel density quando houver textura |
| `rigging` | armature, ossos, encaixe de ferramenta na mao |
| `animation` | takes `idle`/`minerar` e loops 30 fps |
| `lighting` | luz de cena/render de preview |
| `asset-optimization` | budgets de triângulos e limpeza |
| `qa-review` | revisão visual/tecnica antes de exportar |
| `export-pipeline` | FBX/GLB com eixos, origem e escala corretos |
| `lookdev` | iteração render -> correção -> render |

- Opcional (não copiada): `texture-workflow` entre as 95 disponíveis.

## Como esta instalado (fora do Git)

- Copia local das 15 skills em `.opencode/skills/<nome>/` (ignorada pelo `.gitignore`, seção Blender Skills).
- Junction `.claude/skills` -> `.opencode/skills` (também ignorada) para o Claude Code enxergar as mesmas skills.
- **Nenhum arquivo de terceiro vai para o commit**; o repositório externo permanece a fonte. Detalhes de licenca/origem: `docs/tooling/pipeline-blender.md` e [[ADR-005 - Uso Controlado de Skills Externas]].
- Aplicação prática no render de teste: [[Pipeline Blender e Skills]] (encaixe da ferramenta no osso da mao, proporções R6/R15 com chanfros leves, `Emission`/contraste no cristal de Éter).

## Ligações

- [[000 - Home Aether Forge]] · [[Pipeline Blender e Skills]] · [[Catalogo de Assets 3D]] · [[MOC - Arte 3D e Audio]]
