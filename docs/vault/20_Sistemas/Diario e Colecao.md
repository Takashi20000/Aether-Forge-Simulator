---
id: diario-colecao
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/config/DiarioConfig.luau, src/shared/config/QuestConfig.luau, src/server/core/QuestService.luau, src/client/ui/DiarioPanel.luau]
tags: [sistema, gameplay]
aliases: ["Diário e Coleção"]
---

# Diário e Coleção

Fontes: `src/shared/config/DiarioConfig.luau:23-91`, `src/shared/config/QuestConfig.luau:37-169`, `src/server/core/QuestService.luau`, `src/server/GameServer.luau:194-203,2302-2338`, `src/client/ui/DiarioPanel.luau`.

## 1. Coleção (Diário)

- Catálogo de **12 pets** (3 ovos x 4 raridades), derivado de `GameConfig.Ovos`.
- Marcos e recompensas (idempotentes por `DiarioMarcosResgatados`):
  - 1 pet -> 500 Ouro; 3 pets -> 10 Gemas; 6 pets -> poção `dano_15`; 9 pets -> 25 Gemas; 12 pets -> poção `sorte_15`.
- UI `DiarioPanel.luau` (~1.128 L): abas `AbaColecao` (grade 4x3 de 12 cards) e `AbaMissoes`; ação `ResgatarMarcoDiario`.

## 2. Missões lineares (3 capítulos x 5 = 15, 5 Gemas cada)

| Cap. | Tema | Requisitos | Zona |
|---:|---|---|---|
| 1 | Despertar no Núcleo Abissal | 2.500 Ouro, Nível 5, liberar Zona 2, abrir 1 Ovo de Pedra, 1 fusão | Zona 1 |
| 2 | Segredos do Cristal | 50.000 Ouro, Nível 15, liberar Zona 3, abrir 10 Ovos Cristalinos, 1 Rebirth | Zona 2 |
| 3 | Ascensão ao Ovo Cósmico | 250.000 Ouro, Nível 30, 50 cristais Zona 3, abrir 100 Ovos Cósmico, 3 Rebirths | Zona 3 |

- Capítulos 2 e 3 exigem o anterior concluido + zona liberada (`QuestService.luau:152-166`).

## 3. Missões diárias (pool de 8, 4 sorteadas por dia)

- Sorteadas de forma deterministica por dia + UserId (`QuestService.luau:47-48,67-90`). Exemplos: extrair 25 cristais (3 Gemas + 250 Ouro), vender 1.000 (3 + 400 Ouro), abrir 5 ovos (3), 2 fusões (4), ganhar 5.000 Ouro (3), 3 cristais raros (4), usar 1 poção (2 + `vel_15`), resgatar 1 presente (3 + 200 Ouro).
- Ações de rede: `ResgatarMissao`, `ResgatarMarcoDiario`. O estado (`Missoes`, `PetsDescobertos`, `DiarioMarcosResgatados`) fica no schema `v2_S1` ([[DataStore e Persistencia]]).

## Ligações

- [[Pets e Raridades]] · [[Ovos e Probabilidades]] · [[Fusao de Pets]] · [[MOC - Sistemas de Gameplay]]
