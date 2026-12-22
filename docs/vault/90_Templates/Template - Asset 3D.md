---
id: template-asset-3d
tipo: template
dominio: arte3d
status: template
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: []
tags: [template, arte3d]
---

# Template - Asset 3D

> Use para cada modelo gerado/importado. Veja exemplo preenchido em [[Catalogo de Assets 3D]].

## Identificação

- **Nome:** (prefixo `Aether_` para materiais)
- **Origem:** `blender_pipeline/gerar_artefatos.py` ou modelagem manual
- **Arquivos:** `.glb`, `.fbx`, `.blend` (locais em `assets/blender_src/`; ignorados no Git)

## Especificações

| Metrica | Valor |
|---|---:|
| Triângulos | |
| Material(is) | |
| Dimensões (m) | |
| Dimensões esperadas (studs) | |
| Origem (min Z) | 0 |
| Eixos | Blender Z-up / frente -Y; FBX `-Z Forward`, `Y Up` |
| Animacoes/takes | |
| FPS | |

## Checklist de importação (sandbox)

- [ ] `GetBoundingBox()` conferido (~3,57 studs por metro)
- [ ] Base no chão e frente corretas
- [ ] Materiais/contraste revisados (`Emission` quando aplicável)
- [ ] Budget de triângulos aprovado
- [ ] Sem salvar sobre `build.rbxlx`; sem IDs fictícios

## Ligações

- [[Pipeline Blender e Skills]] · [[MOC - Arte 3D e Audio]] · [[Checklist Pre-Publish e Smoke Test]]
