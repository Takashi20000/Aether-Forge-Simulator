---
id: ERR-007
tipo: erro
dominio: blender
gravidade: alta
data: 2026-12-22
commit: 7297ab8
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/blender_pipeline/gerar_artefatos.py, debug_screenshots/tooling/blender_closeup_mao_v2.png, debug_screenshots/tooling/blender_closeup_mao_v3.png, debug_screenshots/tooling/blender_closeup_mao_v3_alt.png, docs/tooling/pipeline-blender.md]
tags: [bug]
---

# ERR-007 - Minerador v2 com cabo atravessando a mão no close-up

- **Domínio:** blender · **Gravidade:** alta · **Status:** resolvido (v3, `b3cb48a`)
- **Data:** 2026-12-22 (registro; data do QA visual original: fonte memória/contexto, não confirmada em texto)
- **Commit de referência:** `7297ab8` (v2) → correção em `b3cb48a`
- **Versão de referência:** v263

## Sintoma

No close-up da mão do QA visual da rodada Blender v2 (`blender_closeup_mao_v2.png`), o cabo da picareta **atravessava a mão/luva sólida** do minerador (fonte: memória/contexto de QA visual; sem transcrição no Git).

## Causa raiz

Comprimento/posição do cabo e da mão sem folga geométrica; a ferramenta presa ao osso `Hand_R` foi ajustada sem validar clipping em dois ângulos de close-up.

## Correção aplicada

- `tools/blender_pipeline/gerar_artefatos.py` **v3** (`b3cb48a`) refez a picareta de Aether Forge (cabeça arqueada dourada, ponta de aço + ponta de cristal de Éter ciano emissiva, soquete/aro) com **cabo curto e 2 mm de folga da palma** e luva em C com 4 dedos.
- Zero clipping em dois ângulos: `blender_closeup_mao_v3.png` e `blender_closeup_mao_v3_alt.png`; `MineradorCorpo` 1.244 triângulos, 9 ossos, 4,54×3,29×6,08 studs; `fbx_rig` 213.516 B / blend 144.546 B.

## Regra preventiva

Na próxima vez, valide a empunhadura em 2 ângulos de close-up e deixe folga geométrica (ex.: 2 mm) entre cabo e palma antes de exportar o rig.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-006 - QA visual cristal v1 com hexagonos ocos verde-menta]] · [[Catalogo de Assets 3D]] · [[Pipeline Blender e Skills]] · [[Animacoes e Trava ClientAnimationController]]
