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
- **Contexto:** `src/client/ClientAnimationController.client.luau` (190 L) pertence a versão publicada v263; as animações atuais são procedurais por `CollectionService` e os takes `idle`/`minerar` do Blender ainda não foram importados/aprovados no Studio.

## Decisão

- **Não alterar** o arquivo nesta rodada de vault/tooling (ou em qualquer mudança sem animações reais aprovadas).
- A futura substituição por animações reais sera tratada como **feature separada**: IDs reais de asset, flag de ativação com fallback procedural, testes em sandbox, `tools/ci/verify.ps1`, Play MCP com `MessageError = 0`, prints 16:9 e aprovação explícita antes de publicar.
- Nunca commitar IDs fictícios nem remover o fallback atual.

## Consequências

- O pipeline Blender pode evoluir modelos/rig/takes sem tocar no cliente.
- Qualquer tentativa de editar o arquivo fora desse fluxo deve ser bloqueada na revisão; ver [[Animacoes e Trava ClientAnimationController]] e [[Pipeline Blender e Skills]].

## Fontes

- `src/client/ClientAnimationController.client.luau`, `docs/tooling/pipeline-blender.md` (seção 6), [[Catalogo de Assets 3D]].
