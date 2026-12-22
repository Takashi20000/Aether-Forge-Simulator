---
id: ERR-004
tipo: erro
dominio: arquitetura
gravidade: alta
data: 2026-12-12
commit: f87ad68
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/server/WorldBuilder.luau, src/server/GameServer.luau, DEVLOG.md, PROJECT_STATE.md, src/shared/world/MapaFixo.luau]
tags: [bug, decisao]
---

# ERR-004 - Ancoragem fixarBaseCristal pelo centro real da bbox

- **Domínio:** arquitetura · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-12 (v2.2.0) · **Commit de referência:** `f87ad68`
- **Versão de referência:** v263

## Sintoma

O cristal de Éter afundava no dais (ex.: **0,975 studs** abaixo; `PROJECT_STATE.md:692`) ou flutuava quando o Model tinha o pivô fora do centro da malha; a base não ficava no chão ao reposicionar/escalar. Registro em `PROJECT_STATE.md:692,709,741` e `DEVLOG.md:632,1460`.

## Causa raiz

A ancoragem usava o pivô/`Position` do Model em vez do centro real da bounding box; além disso, `Model:GetBoundingBox()` devolve caixa **orientada** pelo pivô (troca eixos Y/Z), então offsets tirados dela erram a base.

## Correção aplicada

- `fixarBaseCristal` passou a transladar pelo **centro real da bounding box** (`DEVLOG.md:632`).
- `GroundY` gravado no spawn + `PivotTo(CFrame.new(x, groundY + ext.Y/2, z) * rot)` (`DEVLOG.md:1460`), com delta medido 0,000 ao escalar (`PROJECT_STATE.md:709`).
- Em templos/altares, `apoiarTemplo` usa `MeshPart.Size.Y = 34,125` (não o bbox do Model) e `AltarNormV = 5` força a renormalização.

## Regra preventiva

Na próxima vez, ancore modelos pela base real da AABB (centro real / `GroundY + ext.Y/2`) e não pelo pivô do Model; se o Model só gira em Y, use `Part.Position.Y ± Size.Y/2`.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-005 - Bbox orientada troca eixos e off-by-one em GetComponents]] · [[Catalogo de Assets 3D]] · [[Pipeline Blender e Skills]] · [[Santuario de Eter e Meteoro]]
