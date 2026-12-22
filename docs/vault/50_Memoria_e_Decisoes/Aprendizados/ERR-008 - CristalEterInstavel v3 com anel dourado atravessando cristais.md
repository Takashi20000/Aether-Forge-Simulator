---
id: ERR-008
tipo: erro
dominio: blender
gravidade: alta
data: 2026-12-22
commit: b3cb48a
status: pendente
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/blender_pipeline/gerar_cristal_eter_instavel.py, debug_screenshots/tooling/blender_cristal_instavel_v2.png, debug_screenshots/tooling/blender_cristal_instavel_v2_alt.png, PROJECT_STATE.md, docs/tooling/pipeline-blender.md]
tags: [bug]
---

# ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais

- **Domínio:** blender · **Gravidade:** alta · **Status:** pendente (correção prevista para a **v3.1**)
- **Data:** 2026-12-22 (registro; QA visual: fonte memória/contexto, data não confirmada em texto)
- **Commit de referência:** `b3cb48a` (script v2 do cristal)
- **Versão de referência:** v263

## Sintoma

No `CristalEterInstavel` gerado na rodada Blender v3 (script v2: 1.170 triângulos, núcleo + 7 espigões, 5 fragmentos em órbita inclinada, 8 veias emissivas, anel dourado fragmentado e inclinado com runas, pedestal hexagonal), o **anel dourado inclinado atravessa os cristais/espigões** em vez de orbitar sem interseção (fonte: memória/contexto de QA visual; renders `blender_cristal_instavel_v2.png` e `_alt.png`).

## Causa raiz

O raio/inclinação/posição do anel em órbita inclinada foi definido sem teste de interseção contra os espigões e fragmentos; o QA aprovou como `candidato_pronto_para_sandbox` sem checar clipping do anel em 2 ângulos.

## Correção aplicada

- Nenhuma ainda: pendência registrada para a **v3.1** (ajustar raio/inclinação/posição do anel até zero interseção com os cristais e re-renderizar os dois ângulos antes de aprovar).
- Até lá, o GLB v3 permanece apenas como `candidato_pronto_para_sandbox` com ressalva; não importar como asset final no Studio.

## Regra preventiva

Na próxima vez, teste a interseção do anel/órbita contra os cristais em pelo menos 2 ângulos e só aprove o asset sem clipping (pendência v3.1 registrada).

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-006 - QA visual cristal v1 com hexagonos ocos verde-menta]] · [[Catalogo de Assets 3D]] · [[Pipeline Blender e Skills]] · [[Santuario de Eter e Meteoro]]
