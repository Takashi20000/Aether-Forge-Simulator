---
id: ERR-006
tipo: erro
dominio: blender
gravidade: alta
data: 2026-12-22
commit: 7297ab8
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/blender_pipeline/gerar_cristal_eter_instavel.py, debug_screenshots/tooling/blender_cristal_instavel_v1.png, debug_screenshots/tooling/blender_cristal_instavel_v2.png, PROJECT_STATE.md, docs/tooling/pipeline-blender.md]
tags: [bug]
---

# ERR-006 - QA visual cristal v1 com hexágonos ocos verde-menta

- **Domínio:** blender · **Gravidade:** alta · **Status:** resolvido (refeito na v2 do cristal, `b3cb48a`)
- **Data:** 2026-12-22 (registro; data do QA visual original: fonte memória/contexto, não confirmada em texto)
- **Commit de referência:** `7297ab8` (v1) → correção em `b3cb48a`
- **Versão de referência:** v263

## Sintoma

No QA visual da primeira versão do cristal da rodada Blender (`CristalEterInstavel` v1: 1.520 triângulos, 828 vértices, 11,0×11,0×7,95 studs, render `blender_cristal_instavel_v1.png`), a leitura foi de **hexágonos ocos em verde-menta** em vez de um cristal de Éter denso e facetado (fonte: memória/contexto de QA visual; sem transcrição no Git).

## Causa raiz

Malha simples/oca com poucos elementos e material claro/único demais, sem contraste nem emissão; o QA visual por close-up antes da exportação não barrou a leitura fraca.

## Correção aplicada

- `tools/blender_pipeline/gerar_cristal_eter_instavel.py` **v2** (`b3cb48a`) refez o asset como aglomerado assimétrico de facetas: núcleo central + 7 espigões, 5 fragmentos angulares em órbita, 8 veias emissivas ciano/violeta, anel dourado e pedestal hexagonal com runas.
- Métricas novas: **1.170 triângulos**, 659 vértices, 6 materiais, 11,15×12,76×11,53 studs, base Z=0, pivô (0,0), UVMap 2.658 loops; renders `blender_cristal_instavel_v2.png` (1280×720) e `_alt.png`; status `candidato_pronto_para_sandbox` (com a ressalva do anel em [[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]]).

## Regra preventiva

Na próxima vez, valide o modelo em render 1280×720 e close-up antes de exportar: cristal pede facetas densas, contraste e emissão — geometria oca ou material lavado reprova.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-007 - Minerador v2 com cabo atravessando a mao no close-up]] · [[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]] · [[Catalogo de Assets 3D]] · [[Pipeline Blender e Skills]] · [[Santuario de Eter e Meteoro]]
