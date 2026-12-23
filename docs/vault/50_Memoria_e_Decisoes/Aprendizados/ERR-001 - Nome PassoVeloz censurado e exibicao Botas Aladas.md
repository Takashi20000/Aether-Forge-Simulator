---
id: ERR-001
tipo: erro
dominio: moderacao
gravidade: alta
data: 2026-12-04
commit: 7912a43
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [src/shared/MonetizationConfig.luau, src/client/Hud.luau, src/server/GameServer.luau, docs/qa/2026-12-04-fase10-pets3-presentes3-loja3.md, docs/qa/2026-12-04-fase10-confirmacao-loja-pet.md, docs/qa/2026-12-04-fase11.md]
tags: [bug, decisao]
---

# ERR-001 - Nome PassoVeloz censurado e exibição "Botas Aladas"

- **Domínio:** moderacao · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-04 (data da censura: `fonte: memória/conversa anterior (03/12/2026)`, sem transcrição no Git) · **Commit de referência:** `7912a43` (código)
- **Versão de referência:** v263

## Sintoma

Na UI/QA de 03–04/12/2026 o nome do Game Pass de 2 Robux aparecia censurado como `####` (`fonte: memória/conversa anterior (03/12/2026)`, sem transcrição no Git) e o texto visível era a chave técnica `PassoVeloz`. Em QA posterior (04/12), `Pass_PassoVeloz` já aparece como **"Botas Aladas"** na Loja (`docs/qa/2026-12-04-fase10-pets3-presentes3-loja3.md`, `fase10-confirmacao-loja-pet.md`); `fase11.md` registra o T1 WalkSpeed 33,80 com o passe.

## Causa raiz

O identificador interno (`Chave = "PassoVeloz"`) era usado também como texto exibido; o filtro de texto da Roblox podia censurar o termo e não havia separação entre chave estável e nome de exibição em pt-BR.

## Correção aplicada

- `src/shared/MonetizationConfig.luau:23` passou a separar `Chave = "PassoVeloz"` (ASCII, estável) de `Nome = "Botas Aladas"` (exibição; literal com espaço, referido como `BotasAladas` em anotações), com `Preco = 2`, `GamePassId = 2109209383` e `Descricao = "+30% WalkSpeed e rastro nos pés"`.
- `src/client/Hud.luau` (`:43,57,70`) exibe `Nome`; `src/server/GameServer.luau` (`:224,227,230,3292`) e `MonetizationConfig.Stack.PassoVeloz = 1.3` continuam usando `Chave`.
- Formalizado em [[ADR-010 - Nomes Internos vs Exibicao e Moderacao]].

## Regra preventiva

Na próxima vez, separe `Chave` ASCII (lógica/save) de `Nome` pt-BR (UI) em todo Game Pass/produto e confira em print real que o texto visível não sai censurado (`####`).

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ADR-010 - Nomes Internos vs Exibicao e Moderacao]] · [[Loja e Monetizacao]] · [[Registro de Diretrizes e Principios]]
