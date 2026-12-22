---
id: mochila-venda-forja
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/server/GameServer.luau, src/server/WorldBuilder.luau]
tags: [sistema, gameplay]
---

# Mochila e Venda (Forja)

Fontes: `src/shared/GameConfig.luau:11,20-28,219-224`, `src/server/GameServer.luau:1440-1491`, `src/server/WorldBuilder.luau:1967-1984`.

## 1. Capacidades e upgrades

| Item | Regra base | Custo/upgrade | Maximo |
|---|---|---|---:|
| Mochila (fragmentos) | `100 + 100 * Nivel` | `200 * 1.85^n` | 20 |
| Inventario (pets) | `25 + 5 * Nivel` | `300 * 2.3^n` | 15 (100 base / 200 com Mochila Dupla) |
| Velocidade | `16 + 2 * Nivel` | `150 * 2.45^n` | 10 (teto 44 WalkSpeed; +30% Passo Veloz) |
| Slot de Pet | `3 + Nivel` | `1.500 * 10^n` | 3 (+2 passe Mais Slots, +1 VIP, teto 8) |

- `WorldRefs`/`WorldBuilder` definem as estacoes de Forja por zona; multiplicador de venda: Z1 x1,0 · Z2 x1,1 · Z3 x1,25.
- **Venda:** `floor(fragmentos * multOuro * multZona * multFrenesiAdmin * (1 + BonusOuro))`; XP `floor(fragmentos * multXp * 0,5)` (`GameServer:1450-1460`).
- **Mochila cheia:** extracao trava o HP do cristal em 1 em vez de perder o golpe (`GameServer:1341-1348`).
- **Mestre da Forja:** habilita `Vender Agora` no HUD e +15% ouro (`MonetizationConfig.Stack.MestreForja = 1.15`).

## 2. Ligacoes

- [[Mineracao e Extratores]] · [[Pocoes e Buffs]] · [[MOC - Sistemas de Gameplay]]
- Loja/passes: [[Loja e Monetizacao]]
