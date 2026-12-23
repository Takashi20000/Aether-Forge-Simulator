---
id: WIN-013
tipo: acerto
dominio: blender
data: 2026-12-23
commit: 601692a
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/blender_pipeline/limpar_meshy.py, docs/tooling/pipeline-hibrido-meshy.md, docs/vault/40_Arte_3D_e_Audio/Pipeline Hibrido Meshy e Blender.md]
tags: [arte3d, decisao]
---

# WIN-013 - limpar_meshy.py com presets e --preserve-rig validados headless

- **Domínio:** blender · **Data:** 2026-12-23 · **Commit de referência:** `601692a` (Fase 3 Blender)
- **Versão de referência:** v263

## O que funcionou

`tools/blender_pipeline/limpar_meshy.py` (Blender 5.3.0 headless, **1 unidade = 1 stud**) normaliza escala/pivô/base Z=0, decima com teto de **20.000 tris por malha**, valida UV/rig e gera QA JSON + 5 renders 1280×720. Testes reais: `--preset pet` levou 31.600 → **1.940 tris** (`pet_limpo.glb` 198.576 B) e `--preserve-rig` levou 31.600 → **7.760 tris** (`criatura_limpa.fbx` 331.532 B) preservando **3 ossos**, pesos, UVs e ações. A matriz de triagem de 3 rotas e o fluxo completo estão em `docs/tooling/pipeline-hibrido-meshy.md` e [[Pipeline Hibrido Meshy e Blender]].

## Por que deu certo

A triagem explícita separou geometria autoral (100% Blender) de orgânicos Meshy (sem rig ou `--preserve-rig`); orçamento, pivô e validações rodam antes do export; reimportação + 5 renders formam o Gate 2 visual; temporários pesados foram removidos após a prova.

## Quando repetir

Para orgânicos/props gerados no Meshy, escolha a rota na matriz, rode o `limpar_meshy.py` com preset e teto, inspecione os 5 renders + QA JSON e só então importe em sandbox com `ScaleUnit = Stud`.

## Referência

- `tools/blender_pipeline/limpar_meshy.py`, `docs/tooling/pipeline-hibrido-meshy.md`, [[Pipeline Hibrido Meshy e Blender]], [[Catalogo de Assets 3D]], [[Pipeline Blender e Skills]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Arte 3D e Audio]] · [[Auditoria Tecnica Pos-v263]] · [[WIN-014 - V4 do minerador com folga dos dedos validada antes de juntar a malha]]
