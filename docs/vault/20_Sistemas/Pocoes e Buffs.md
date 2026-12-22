---
id: pocoes-buffs
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/config/BoostConfig.luau, src/server/core/BoostService.luau, src/server/GameServer.luau, src/shared/config/RoletaConfig.luau]
tags: [sistema, gameplay]
---

# Pocoes e Buffs

Fontes: `src/shared/config/BoostConfig.luau:12-33`, `src/server/core/BoostService.luau:15,88-129`, `src/server/GameServer.luau:352,1319-1320,1457,1543`.

## 1. Pocos (10 frascos)

| Frasco | Efeito | Duracao | Gemas |
|---|---|---:|---:|
| `dano_15` / `dano_30` | +50% / +100% dano | 900 s / 1.800 s | 7 / 20 |
| `ouro_15` / `ouro_30` | +50% / +100% ouro | 900 s / 1.800 s | 5 / 14 |
| `vel_15` / `vel_30` | +25% / +50% velocidade | 900 s / 1.800 s | 4 / 10 |
| `sorte_15` / `sorte_30` | +50% / +100% sorte | 900 s / 1.800 s | 8 / 22 |
| `xp_15` / `xp_30` | +50% / +100% XP | 900 s / 1.800 s | 6 / 16 |

## 2. Regras (`BoostService`)

- Compra com **Gemas**; estoque maximo de **99 frascos** por tipo (`BoostInventory`).
- Teto de duracao ativa: **7.200 s (2 h)**; teto de bonus: **2,50x** (`CapBonus = 2.50`). Ativar estende do fim atual, limitado a 2 h a partir de agora.
- Frasco **mais fraco que um boost ativo do mesmo tipo e bloqueado sem consumir**; mesmo tipo usa o maximo.
- Acoes de rede: `BuyBoostPotion` e `ActivateBoostPotion` (string do id do frasco); servidor valida e sincroniza.
- Onde os buffs entram: dano final (`GameServer:352,1319-1320`), ouro de venda (`:1457`), velocidade/cooldown, sorte de pets (`:1543`) e XP.

## Ligacoes

- [[Roleta da Sorte]] · [[Mochila e Venda (Forja)]] · [[Rebirth]] · [[MOC - Sistemas de Gameplay]]
- Nota legada: [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]]
