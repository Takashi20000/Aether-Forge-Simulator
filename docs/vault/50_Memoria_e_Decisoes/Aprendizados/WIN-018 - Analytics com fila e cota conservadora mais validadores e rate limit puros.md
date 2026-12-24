---
id: WIN-018
tipo: acerto
dominio: arquitetura
data: 2026-12-24
commit: d39e2a5
status: ativo
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [src/shared/AnalyticsCore.luau, src/server/AnalyticsService.luau, src/shared/Validadores.luau, src/shared/RateLimit.luau, tests/analytics-seguranca-v265.spec.luau, docs/auditoria/performance-e-seguranca-v265.md]
tags: [arquitetura, seguranca, analytics]
---

# WIN-018 - Analytics com fila e cota conservadora mais validadores e rate limit puros

- **Domínio:** arquitetura · **Data:** 2026-12-24 · **Commit de referência:** `d39e2a5` (Fase 8)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## O que funcionou

Wrapper de `AnalyticsService` com fila limitada (200), cota local conservadora (`120 + 20×CCU` oficial ÷ 4, piso 30, teto 600/min), dreno único em `task.spawn` a cada 5 s (lote 40), `pcall` por evento e no-op dinâmico em Studio/Lune. Cobre onboarding de 8 passos, funil da Loja, eventos de economia e 21 custom events fechados. Em paralelo, `Validadores` e `RateLimit` puros (10 buckets cobrindo os 22 literais de `FireServer`, limpeza no leave e a cada 60 s) validam tipo/tamanho/faixa/whitelist antes dos handlers; `tests/analytics-seguranca-v265.spec.luau` somou 19 testes (suíte chegou a 60).

## Por que deu certo

As cotas oficiais viraram orçamento local com folga, sem bloquear gameplay nem chamar rede em Studio; validação e rate limit centralizados reduzem a superfície de remotes e são testáveis sem servidor. Documentado em `docs/auditoria/performance-e-seguranca-v265.md`.

## Quando repetir

Qualquer remote, evento de analytics ou comando novo deve passar por validador, bucket de rate limit e nome fechado, com testes Lune no mesmo commit; mantenha o no-op em Studio/Lune.

## Referência

- `src/shared/AnalyticsCore.luau`, `src/server/AnalyticsService.luau`, `src/shared/Validadores.luau`, `src/shared/RateLimit.luau`, `tests/analytics-seguranca-v265.spec.luau`, `docs/auditoria/performance-e-seguranca-v265.md`.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Auditoria Mega Refino v265]] · [[ADR-007 - Autoridade do Servidor e Anti-Exploit]] · [[Seguranca e Anti-Exploit]]
