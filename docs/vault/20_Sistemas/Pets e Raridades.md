---
id: pets-raridades
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/server/GameServer.luau:1560-1692]
tags: [sistema, gameplay]
---

# Pets e Raridades

Fontes: `src/shared/GameConfig.luau:180-238`, `src/shared/Economy.luau:147-193`, `src/server/GameServer.luau:1560-1692`. Catálogo de ovos/chances em [[Ovos e Probabilidades]]; fusão em [[Fusao de Pets]].

## 1. Raridades e multiplicadores

| Raridade | Faixa de multiplicador base |
|---|---|
| Comum | 1,15–1,35 |
| Incomum | 1,45–1,75 |
| Raro | 1,9–2,4 |
| Épico | 2,6–3,5 |
| Lendário | 3,8–5,2 |
| Mítico | 6–8,5 |

- Multiplicador final por pet: `multRaridade * multEstagio` (estágios Normal x1,0 / Dourado x1,65 / Etéreo x2,5).
- Ouro e XP do pet escalam por `OuroPet`/`XPPet` e estágio; fórmulas gerais: `ouro = baseNivel * (1 + rb*0,5) * (1 + Σ(OuroPet*estagio - 1))` e `xp = (1 + rb*0,5) * (1 + Σ(XPPet*estagio - 1))`.
- Exclusivo: `Fragmento Estelar` (Lendário, 30 Ouro, 5 XP) fora dos ovos.

## 2. Slots e ações

- Slots equipados: 3 base + até 3 upgrades de `SlotPet` + 2 do Game Pass `Mais Slots de Pet` + 1 do VIP (teto 8).
- Chave de inventário: `Nome|Estagio`; pets equipados ficam em `PetsEquipados`; limite de inventário em [[Mochila e Venda (Forja)]].
- Ações em `GameServer.luau:1560-1692`: `Equipar`, `Desequipar`, `DesequiparTodos`, `ExcluirSelecionados` (só livres), `Melhores`, `Limpar`, `LimparComuns`.
- UI de pets/fusao aprovada na v263 (não refazer sem pedido): [[Mapa de Telas e Modais]].

## 3. Ligações

- [[Ovos e Probabilidades]] · [[Fusao de Pets]] · [[Diario e Colecao]] · [[MOC - Sistemas de Gameplay]]
