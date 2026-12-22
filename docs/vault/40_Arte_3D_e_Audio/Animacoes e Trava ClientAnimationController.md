---
id: animacoes-trava-controller
tipo: referencia
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/client/ClientAnimationController.client.luau, src/server/GameServer.luau, docs/tooling/pipeline-blender.md, AGENTS.md]
tags: [arte3d, decisao]
---

# Animacoes e Trava ClientAnimationController

Arquivo: `src/client/ClientAnimationController.client.luau` (**190 linhas, pertencente a v263 publicada**). Decisao: [[ADR-003 - Trava em ClientAnimationController]].

## 1. O que o arquivo faz hoje

- Escuta `CollectionService` por tags: `PetTerrestre`, `PetVoador`, `MoedaGigante`, `Cristal3D`, `Meteorito3D`, `Ovo3D`, `Bau3D` (registra Model, CFrame base, fase e Bones).
- Loop em `RunService.RenderStepped` aplica animacoes **procedurais** via `Bone.Transform`/`PivotTo`/`ScaleTo`:
  - terrestre: seno `t*8`; voador: bater de asas `sin(t*6)`; moeda: rotacao `t*1.8`; cristal: idle + tremor `0.22 s` quando `Nucleo.HP` cai;
  - meteorito: tremor `sin(t*50)*0.08`; ovo: "eclodindo" por 0.9 s com +-8 graus e pulso de escala +14%; bau: tampa abre -65 graus em 2.5 s.
- **Nao existe** `Animator`, `Animation` ou `AnimationId` em `src/`; os takes `idle` e `minerar` gerados no Blender (30 frames @ 30 fps) **nao estao integrados**.

## 2. Trava (regra permanente)

- **NAO TOCAR** no arquivo nesta rodada de vault/tooling; ele pertence a v263.
- So alterar quando existirem animacoes reais importadas e aprovadas no Studio, com **IDs reais** (nunca placeholder), tratando como feature separada:
  1. importar/testar em sandbox; 2. flag de ativacao + fallback procedural; 3. `tools/ci/verify.ps1`; 4. Play via MCP com `MessageError = 0`; 5. prints 16:9; 6. aprovacao explicita antes de publicar.
- O pipeline de geracao dos takes esta em [[Pipeline Blender e Skills]] e `docs/tooling/pipeline-blender.md` (secao 6).

## Ligacoes

- [[MOC - Arte 3D e Audio]] · [[Catalogo de Assets 3D]] · [[ADR-003 - Trava em ClientAnimationController]] · [[Checklist Pre-Publish e Smoke Test]]
