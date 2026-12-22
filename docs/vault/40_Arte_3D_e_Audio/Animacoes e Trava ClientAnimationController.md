---
id: animacoes-trava-controller
tipo: referencia
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/client/ClientAnimationController.client.luau, src/server/GameServer.luau, docs/tooling/pipeline-blender.md, AGENTS.md]
tags: [arte3d, decisao]
aliases: ["Animações e Trava ClientAnimationController"]
---

# Animações e Trava ClientAnimationController

Arquivo: `src/client/ClientAnimationController.client.luau` (**190 linhas, pertencente a v263 publicada**). Decisão: [[ADR-003 - Trava em ClientAnimationController]].

## 1. O que o arquivo faz hoje

- Escuta `CollectionService` por tags: `PetTerrestre`, `PetVoador`, `MoedaGigante`, `Cristal3D`, `Meteorito3D`, `Ovo3D`, `Bau3D` (registra Model, CFrame base, fase e Bones).
- Loop em `RunService.RenderStepped` aplica animações **procedurais** via `Bone.Transform`/`PivotTo`/`ScaleTo`:
  - terrestre: seno `t*8`; voador: bater de asas `sin(t*6)`; moeda: rotação `t*1.8`; cristal: idle + tremor `0.22 s` quando `Nucleo.HP` cai;
  - meteorito: tremor `sin(t*50)*0.08`; ovo: "eclodindo" por 0.9 s com +-8 graus e pulso de escala +14%; bau: tampa abre -65 graus em 2.5 s.
- **Não existe** `Animator`, `Animation` ou `AnimationId` em `src/`; os takes `idle` e `minerar` gerados no Blender (30 frames @ 30 fps) **não estão integrados**.

## 2. Trava (regra permanente)

- **NÃO TOCAR** no arquivo nesta rodada de vault/tooling; ele pertence a v263.
- Só alterar quando existirem animações reais importadas e aprovadas no Studio, com **IDs reais** (nunca placeholder), tratando como feature separada:
  1. importar/testar em sandbox; 2. flag de ativação + fallback procedural; 3. `tools/ci/verify.ps1`; 4. Play via MCP com `MessageError = 0`; 5. prints 16:9; 6. aprovação explícita antes de publicar.
- O pipeline de geração dos takes esta em [[Pipeline Blender e Skills]] e `docs/tooling/pipeline-blender.md` (seção 6).

## Ligações

- [[MOC - Arte 3D e Audio]] · [[Catalogo de Assets 3D]] · [[ADR-003 - Trava em ClientAnimationController]] · [[Checklist Pre-Publish e Smoke Test]]
