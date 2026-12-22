---
id: runas
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau:268-271, src/server/GameServer.luau:1790-1804, src/server/DataManager.luau]
tags: [sistema, gameplay]
---

# Runas

Fontes: `src/shared/GameConfig.luau:268-271`, `src/server/GameServer.luau:1790-1804`, campo `Runas` no schema `v2_S1`.

| Runa | Custo | Nível max | Efeito real |
|---|---:|---:|---|
| Runa da Sorte (`Sorte`) | 10 Gemas | 1 | Dobra o peso de raridades não-Comum no sorteio de pets |
| Runa de Velocidade (`Velocidade`) | 8 Gemas | 1 | -25% de cooldown de mineração |
| Runa Magnética | — | — | **Removida** do jogo; não recriar |

- Compra única (MaxLevel 1) via `AetherEvent {acao="Runa", carga="Sorte"|"Velocidade"}`; persiste em `Runas` no DataStore.
- A Runa da Sorte acumula com boost de Sorte e com o Game Pass Sorte Divina (ver [[Ovos e Probabilidades]]).
- A Runa de Velocidade soma com reducoes de cooldown (piso 0,55 s) e boosts de velocidade ([[Mineracao e Extratores]]).

## Ligações

- [[Pocoes e Buffs]] · [[Ovos e Probabilidades]] · [[Loja e Monetizacao]] · [[MOC - Sistemas de Gameplay]]
