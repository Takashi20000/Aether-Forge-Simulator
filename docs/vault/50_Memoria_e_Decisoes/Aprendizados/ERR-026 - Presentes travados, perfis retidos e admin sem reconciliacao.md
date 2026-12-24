---
id: ERR-026
tipo: erro
dominio: arquitetura
gravidade: alta
data: 2026-12-24
commit: 6987c84
status: resolvido
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [src/server/GameServer.luau, src/server/DataManager.luau, src/server/core/AdminService.luau, src/server/core/RebirthService.luau, tests/f4-auditoria.spec.luau, docs/auditoria/pente-fino-src-v265.md]
tags: [bug, arquitetura, datastore]
---

# ERR-026 - Presentes travados, perfis retidos e admin sem reconciliacao

- **Domínio:** arquitetura · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-24 · **Commit de referência:** `6987c84` (Fase 4)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## Sintoma

Presentes diários ficavam bloqueados em sessões seguintes porque `GiftsColetados` era persistido no perfil; perfis retidos após falha ao sair não eram salvos pelo autosave/BindToClose; o 30º Rebirth exigia 1,08e16 de Ouro, acima do teto de 9e15 do save; Rebirth aceitava NaN/inf; o pet exclusivo do Meteoro podia estourar o inventário; comandos de admin deixavam Tool/stats/patente dessincronizados; XP/nível não tinham sanitização.

## Causa raiz

Estado transitório de sessão foi colocado no schema persistente; a fila de perfis pendentes não era drenada no autosave; requisitos numéricos não respeitavam o teto do save; handlers de admin/XP confiavam na entrada sem reconciliação nem limite.

## Correção aplicada

- `GiftsColetados` resetado por sessão no join; `DataManager.perfisPendentes()` salvo no autosave e no `BindToClose`; requisito do 30º Rebirth limitado a `9e15`.
- `RebirthService` com `inteiroSeguro` e remoção do campo morto `ZonaDesbloqueada`; pet do Meteoro cheque capacidade e converte excedente em Ouro; admin valida inventário e reconcilia Tool/stats/patente (`reconciliarAdmin`/`ferramentaValida`); `adicionarXP` sanitiza e limita nível a 1000.
- Novo `tests/f4-auditoria.spec.luau` (2 testes); suíte consolidada em 60 testes na F10.

## Regra preventiva

Estado transitório de sessão não entra no save; todo requisito numérico respeita o teto do schema; handler administrativo termina reconciliando Tool, stats e patente com o estado do jogador.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Auditoria Mega Refino v265]] · [[ADR-007 - Autoridade do Servidor e Anti-Exploit]] · [[ADR-008 - DataStore AetherForge_v2 e Schema v2_S1]] · [[DataStore e Persistencia]]
