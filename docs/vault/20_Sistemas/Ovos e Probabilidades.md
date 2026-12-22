---
id: ovos-probabilidades
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau:180-213, src/shared/Economy.luau:169-193, src/server/GameServer.luau:1494-1543]
tags: [sistema, gameplay]
---

# Ovos e Probabilidades

Fontes: `src/shared/GameConfig.luau:180-213`, `Economy.RolarPet :169-193`, `GameServer.luau:1494-1543`.

| Ovo | Preco | Pet (raridade) | Chance | Ouro | XP |
|---|---:|---|---:|---:|---:|
| Ovo de Pedra | 100 | Golem de Rocha (Comum) | 0,65 | 1,2 | 1 |
| Ovo de Pedra | | Cristalito (Raro) | 0,25 | 1,5 | 1 |
| Ovo de Pedra | | Guardiao de Magma (Epico) | 0,08 | 2,0 | 1 |
| Ovo de Pedra | | Tita Ancestral (Lendario) | 0,02 | 3,0 | 1 |
| Ovo Cristalino | 1.000 | Sprite Azul (Comum) | 0,60 | 2,2 | 1,2 |
| Ovo Cristalino | | Prisma Vivo (Raro) | 0,28 | 3,0 | 1,4 |
| Ovo Cristalino | | Fenix de Quartzo (Epico) | 0,10 | 4,5 | 1,7 |
| Ovo Cristalino | | Dragao Prismatico (Lendario) | 0,02 | 7,0 | 2,2 |
| Ovo Cosmico | 10.000 | Orbe Astral (Comum) | 0,55 | 6,0 | 1,8 |
| Ovo Cosmico | | Cometa (Raro) | 0,30 | 9,0 | 2,3 |
| Ovo Cosmico | | Nebulosa (Epico) | 0,12 | 14,0 | 3,0 |
| Ovo Cosmico | | Entidade Celestial (Lendario) | 0,03 | 25,0 | 4,5 |

## Regras de abertura

- **1x:** cooldown 2,4 s. **3x:** cooldown 3,0 s, exige Game Pass `Ovo Triplo e Auto` (`TriploOvoAuto`), custa `Preco * Count` e exige `Count` vagas no inventario.
- O sorteio usa pesos das chances; **Runa da Sorte**, **Sorte Divina** e boost de **Sorte** dobram o peso de raridades diferentes de Comum.
- Nomes exibidos são acentuados via `UiTheme.nomePet` (ex.: `Dragao Prismatico` -> Dragão Prismático).
- Cliente: `EggHatchController.luau` (modal 620x340) envia `ComprarOvo` com `{Ovo, Count}`; `AutoHatchController.luau` cuida do auto-hatch.
- Catalogo/colecao: [[Diario e Colecao]]. Pets: [[Pets e Raridades]]. Fusao: [[Fusao de Pets]].

## Ligacoes

- [[MOC - Sistemas de Gameplay]] · [[Mochila e Venda (Forja)]] · [[Mineracao e Extratores]]
