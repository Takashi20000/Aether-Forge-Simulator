---
id: fusao-pets
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau:245-250, src/server/GameServer.luau:1696-1750]
tags: [sistema, gameplay]
aliases: ["Fusão de Pets"]
---

# Fusão de Pets

Fontes: `src/shared/GameConfig.luau:245-250`, `src/server/GameServer.luau:1696-1750`, `Economy.MultiplicadorPet`.

## Regras

- **3 pets iguais** (mesmo nome e estágio) viram **1 pet do próximo estágio**: `Normal` -> `Dourado` -> `Etereo`.
- Multiplicadores de estágio: **Normal x1,0 · Dourado x1,65 · Etéreo x2,5** sobre o multiplicador base da raridade.
- Sem custo de moeda; consome primeiro pets **livres** e depois **equipados**.
- Apenas estágios `Normal` e `Dourado` são fundiveis; `Etereo` e o teto.
- Registra progresso na missão diária de fusão (`QuestService.Registrar(..., "Fusao", ...)`) e no fluxo do Diário.
- Ação de rede: `AetherEvent` `{acao="Fusao", carga="<Nome|Estagio>"}`; validação no servidor.

## Ligações

- [[Pets e Raridades]] · [[Ovos e Probabilidades]] · [[Diario e Colecao]] · [[MOC - Sistemas de Gameplay]]
- UI aprovada: [[Mapa de Telas e Modais]]
