---
id: WIN-012
tipo: acerto
dominio: blender
data: 2026-12-23
commit: 0502eb6
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/blender_pipeline/gerar_cristal_eter_instavel.py, debug_screenshots/tooling/blender_cristal_instavel_resumo.json, docs/tooling/pipeline-blender.md, docs/vault/40_Arte_3D_e_Audio/Catalogo de Assets 3D.md]
tags: [arte3d, decisao]
---

# WIN-012 - Folga geométrica verificada no anel do CristalEterInstavel

- **Domínio:** blender · **Data:** 2026-12-23 · **Commit de referência:** `0502eb6` (base; correção local v3.1, sem publish)
- **Versão de referência:** v263

## O que funcionou

O script `gerar_cristal_eter_instavel.py` ganhou `_analisar_folga_anel`: recorta os triângulos de todos os obstáculos (cristais, veios, fragmentos e pedestal) na faixa inclinada do anel (`|z_local| <= meia_faixa`) e exige **folga positiva antes de juntar, exportar ou renderizar**. Com o anel em `z=3,55` studs, rotação `16°/-10°`, raio maior `6,35` studs e seção `0,14` studs, a v3.1 mediu `raio_interno_anel=2,0128 m`, `raio_interno_runas=1,9520 m`, maior obstáculo `1,8185 m`, **folga mínima `0,1335 m`** (crítico `EspigaoEter4`). Renders frontal, traseiro, lateral, superior e comparativo (`blender_cristal_instavel_v3_1*.png`) confirmaram zero clipping em 360°.

## Por que deu certo

A folga foi provada matematicamente no espaço local do anel antes do export (não no olho) e o `RuntimeError` bloqueia o pipeline se a folga ficar ≤ 0; a inspeção multi-ângulo cobriu o que a projeção 2D esconderia. O recentralizado XY manteve o pivô em `(0,0)` e a base em `Z=0`.

## Quando repetir

Em anel/órbita 3D, exija folga geométrica positiva contra os triângulos antes de exportar e confira em múltiplos ângulos.

## Referência

- `tools/blender_pipeline/gerar_cristal_eter_instavel.py`, `debug_screenshots/tooling/blender_cristal_instavel_resumo.json`, [[Catalogo de Assets 3D]], [[Pipeline Blender e Skills]], [[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Catalogo de Assets 3D]] · [[Pipeline Blender e Skills]] · [[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)]]
