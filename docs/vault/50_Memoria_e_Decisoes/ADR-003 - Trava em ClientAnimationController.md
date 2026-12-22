---
id: adr-003-trava-animacoes
tipo: adr
dominio: arte3d
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/client/ClientAnimationController.client.luau, docs/tooling/pipeline-blender.md]
tags: [decisao, arte3d]
---

# ADR-003 - Trava em ClientAnimationController

- **Status:** Aceito (v263)
- **Contexto:** `src/client/ClientAnimationController.client.luau` (190 L) pertence a versao publicada v263; as animacoes atuais sao procedurais por `CollectionService` e os takes `idle`/`minerar` do Blender ainda nao foram importados/aprovados no Studio.

## Decisao

- **Nao alterar** o arquivo nesta rodada de vault/tooling (ou em qualquer mudanca sem animacoes reais aprovadas).
- A futura substituicao por animacoes reais sera tratada como **feature separada**: IDs reais de asset, flag de ativacao com fallback procedural, testes em sandbox, `tools/ci/verify.ps1`, Play MCP com `MessageError = 0`, prints 16:9 e aprovacao explicita antes de publicar.
- Nunca commitar IDs ficticios nem remover o fallback atual.

## Consequencias

- O pipeline Blender pode evoluir modelos/rig/takes sem tocar no cliente.
- Qualquer tentativa de editar o arquivo fora desse fluxo deve ser bloqueada na revisao; ver [[Animacoes e Trava ClientAnimationController]] e [[Pipeline Blender e Skills]].

## Fontes

- `src/client/ClientAnimationController.client.luau`, `docs/tooling/pipeline-blender.md` (secao 6), [[Catalogo de Assets 3D]].
