---
id: adr-010-nomes-internos-moderacao
tipo: adr
dominio: moderacao
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/MonetizationConfig.luau, src/client/Hud.luau, src/server/GameServer.luau, docs/qa/2026-12-04-fase10-pets3-presentes3-loja3.md, docs/qa/2026-12-04-fase10-confirmacao-loja-pet.md]
tags: [decisao, moderacao]
aliases: ["ADR-010 - Nomes Internos vs Exibicao e Moderacao"]
---

# ADR-010 - Nomes Internos vs Exibição e Moderação

- **Status:** Aceito (prática adotada na entrega 10+ / micro-ajustes; formalizada em 22/12/2026)
- **Contexto:** as chaves internas (ASCII, sem espaços) identificam Game Passes, buffs, configs e stack desde o início — ex.: `Chave = "PassoVeloz"`. Quando o mesmo texto era usado como **nome visível**, a moderação/filtro de texto podia censurá-lo (relato de QA em 04/12/2026: `PassoVeloz` exibido como `####`; fonte: memória/contexto, sem transcrição no Git) e o nome também não seguia o padrão pt-BR com acentuação. Separar identificador de exibição evita quebrar lógica/save ao mudar texto e evita exibir termos filtrados.

## Decisão

1. **Dois campos explícitos:** `Chave` = identificador interno estável (ASCII, sem espaços, usado em `Config.Stack`, lógica do servidor e referências); `Nome` = texto visível em pt-BR (com acentuação), lido pela UI.
   - Exemplo real em `src/shared/MonetizationConfig.luau:23`: `Chave = "PassoVeloz"`, `Nome = "Botas Aladas"`, `Preco = 2`, `GamePassId = 2109209383`, `Descricao = "+30% WalkSpeed e rastro nos pés"`.
2. **UI lê `Nome`; lógica lê `Chave`:** `Hud.luau` (mapa de cores/ícone/descrição em `:43,57,70`) e cards usam `Nome`; `GameServer.luau` (`:224,227,230,3292`) e `MonetizationConfig.Stack.PassoVeloz = 1.3` usam `Chave`.
3. **Nunca renomear `Chave` sem migração:** renomear chave quebra `Stack`, referências no servidor e dados correlatos; mudança de nome visível é sempre no `Nome` (e em aliases de i18n, mantendo chaves internas ASCII).
4. **QA de moderação:** todo nome visível novo deve ser conferido em print real (16:9) para garantir que não aparece censurado (`####`) nem truncado; se um nome for filtrado, trocar apenas o `Nome` mantendo `Chave`.
5. **Evidências atuais:** QA `2026-12-04-fase10-pets3-presentes3-loja3.md` (`Pass_PassoVeloz` → "Botas Aladas"), `fase10-confirmacao-loja-pet.md` (print da Loja "Botas Aladas") e `fase11.md` (T1 WalkSpeed 33,80 no teste).

## Consequências

- Moderação/filtro não derruba lógica, save ou stack; textos visíveis podem ganhar acentuação e tradução sem tocar no código de regra.
- Regra se aplica a outros sistemas: `RoletaConfig`, `QuestConfig`, `AdminConfig` e `BoostConfig` mantêm chaves ASCII e nomes/recompensas no campo visível (ex.: `Poção Sorte +50% (15min)` no Diário).
- Verificação: `tools/ci/verify.ps1` 5/5 + conferência visual dos nomes exibidos.

## Fontes

- `src/shared/MonetizationConfig.luau`, `src/client/Hud.luau`, `src/server/GameServer.luau`, `docs/qa/2026-12-04-fase10-pets3-presentes3-loja3.md`, `docs/qa/2026-12-04-fase10-confirmacao-loja-pet.md`, `docs/qa/2026-12-04-fase11.md`.

## Ligações

- [[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]] · [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[Loja e Monetizacao]] · [[000 - Home Aether Forge]]
