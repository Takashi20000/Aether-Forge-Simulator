---
id: WIN-020
tipo: acerto
dominio: blender
data: 2026-12-24
commit: 924796f
status: ativo
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [tools/blender_pipeline/gerar_artefatos.py, tools/blender_pipeline/limpar_meshy.py, tools/blender_pipeline/gerar_cristal_eter_instavel.py, docs/tooling/revisao-blender-v5.md, docs/tooling/pipeline-blender.md]
tags: [blender, pipeline, qa]
---

# WIN-020 - Variante v5 nao destrutiva com validacao de depsgraph

- **Domínio:** blender · **Data:** 2026-12-24 · **Commit de referência:** `924796f` (Fase 9)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## O que funcionou

`gerar_artefatos.py` ganhou `--variante {v4,v5}` (padrão v5) e todos os artefatos v5 saem com sufixo `_v5` (GLB/FBX do Minicristal, FBX do minerador, `.blend`, resumo e 5 renders 1280×720), preservando os arquivos v4. A v5 adiciona `LuvaPolegar` opositor (0,036×0,075×0,055 m, 1.608 tris no corpo) com validação de folga `0 < folga <= 2 mm` (medido 1,5 mm) e `validar_altura_minerar`, que avalia o depsgraph em passos de 0,5 frame (1..30) e reprova `min_z < -0,002 m` — resultado `+0,000169 m` no frame 10. Guards `use_nodes` eliminam `DeprecationWarning` no Blender 5.3.

## Por que deu certo

Sufixo de variante impede sobrescrever a referência anterior; validação geométrica no depsgraph pega botas afundando ou polegar atravessando o cabo antes de renderizar; os 5 renders v5 foram inspecionados e aprovados.

## Quando repetir

Em qualquer ajuste de rig, close-up ou animação: crie nova variante com sufixo, valide folga e altura no próprio script e gere renders multiângulo para inspeção.

## Referência

- `tools/blender_pipeline/gerar_artefatos.py`, `docs/tooling/revisao-blender-v5.md`, `docs/tooling/pipeline-blender.md`, [[Pipeline Blender e Skills]], [[Catalogo de Assets 3D]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Auditoria Mega Refino v265]] · [[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]] · [[WIN-012 - Folga geometrica verificada no anel do CristalEterInstavel]]
