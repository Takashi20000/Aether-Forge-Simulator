---
id: WIN-021
tipo: acerto
dominio: arquitetura
data: 2026-12-24
commit: 723624e
status: ativo
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [src/shared/ValidacaoMineracao.luau, src/shared/config/PlayerStats.luau, src/shared/Economy.luau, src/server/GameServer.luau, src/server/MonetizationServer.luau, tests/bugfix-spawn-meteoro.spec.luau]
tags: [acerto, arquitetura, qa, anti-exploit]
---

# WIN-021 - Validador puro de mineracao e reconciliacao idempotente com Play real

- **Domínio:** arquitetura · **Data:** 2026-12-24 · **Commit de referência:** `723624e` (base do bugfix pós-F12)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## O que funcionou

Dois bugs de produção viraram módulos puros pequenos e reutilizáveis: `ValidacaoMineracao` (mesma regra para cristais, Éter e Meteoro; Tool precisa estar no Character, jogador vivo, alcance, alvo ativo/expirando e cooldown; nada muta antes de aprovar) e `PlayerStats.WalkSpeed` (fórmula determinística com `PassoVeloz` e clamp 44), mais `Economy.ReconciliarPetsEquipados` idempotente e ouvintes em `MonetizationServer.aoMudar`. O `GameServer` ficou só com adaptadores finos (`ferramentaNaMao`, `jogadorVivo`, `tempoDesdeUltimo`, `prepararPersonagem` com atributo `AetherPreparado` e `aguardarPersonagemNoMundo`). O guard `entrando` eliminou a chamada dupla de `aoEntrar` e o segundo aviso de DataStore. Foram 17 testes Lune novos (total **77/77**) e Play real sem reset + reset + próxima do Meteoro com/sem extrator + exploit remoto, com 3 prints 1280×720.

## Por que deu certo

A lógica pura roda no Lune sem Roblox e testa os casos de borda que o Play demoraria a cobrir (mochila ignorada, tier errado, expirado, cooldown, cap, pets órfãos); os adaptadores finos garantem que servidor e prompt usem a mesma regra; a idempotência (reconciliação, atributo `AetherPreparado`, guard de join) resiste a eventos fora de ordem como `CharacterAdded` antes do Workspace e `Monetization.carregar` tardio; o Play real provou o caminho legítimo (E) e o de exploit no mesmo alvo.

## Quando repetir

Repita ao corrigir ciclo de vida ou validação de alvo: extraia regra pura, adaptadores finos e idempotência, cubra no Lune e prove em Play real com print 16:9 e exploit.

## Referência

- `src/shared/ValidacaoMineracao.luau`, `tests/bugfix-spawn-meteoro.spec.luau`, `docs/auditoria/mega-refino-v265-log.md`; prints `bugfix_spawn_sem_reset.png`, `bugfix_meteoro_sem_extrator.png` e `bugfix_meteoro_com_extrator.png`; [[ADR-007 - Autoridade do Servidor e Anti-Exploit]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[ERR-028 - Spawn inicial sem velocidade e pets ate o primeiro reset]] · [[ERR-029 - Meteoro mineravel sem extrator na mao e brechas no validador]]
