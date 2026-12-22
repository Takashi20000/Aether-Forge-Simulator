---
id: roleta-da-sorte
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/config/RoletaConfig.luau, src/server/core/RoletaService.luau, src/server/GameServer.luau:2342-2445, src/client/gameplay/RoletaController.luau]
tags: [sistema, gameplay]
---

# Roleta da Sorte

Fontes: `src/shared/config/RoletaConfig.luau:27-119`, `src/server/core/RoletaService.luau:23-49`, `src/server/GameServer.luau:2342-2445`, `src/client/gameplay/RoletaController.luau`.

## 1. Fatias e pesos

| Fatia | Peso | Efeito |
|---|---:|---|
| Ouro medio | 24 | 750 Ouro base, escala `base * 2^(zona-1)` |
| +15 Gemas | 20 | credito imediato |
| Ouro grande | 12 | 1.800 Ouro base, escala por zona |
| Pocao de Ouro (`ouro_15`) | 12 | boost temporario |
| Pocao de Dano (`dano_15`) | 10 | boost temporario |
| Pocao de XP (`xp_15`) | 10 | boost temporario |
| Pocao de Sorte (`sorte_15`) | 8 | boost temporario |
| Pet lendario (`pet_lendario`) | 4 | Dragao Prismatico (se houver vaga) |

Pesos somam 100. A recusa ocorre se o inventario de pets estiver cheio e o premio for pet.

## 2. Precos e giros

| Pacote | Gemas | Robux (preco) | ProdutoId |
|---|---:|---:|---:|
| 1 giro | 25 | R$ 19 | 0 (pendente) |
| 3 giros | 70 | R$ 49 | 0 (pendente) |
| 10 giros | 220 | R$ 149 | 0 (pendente) |

- **Giro gratis** a cada 10.800 s (3 h); `LastFreeSpinTime` no save. `BonusSpins`/`BonusMaximo = 30` existem no schema mas ainda nao sao consumidos.
- Validacao no servidor: modo, intervalo, preco e inventario; **modo Robux e sempre recusado** enquanto `ProdutoId == 0` (`:2363-2367`). Nao inventar IDs.
- UI (`RoletaController.luau`, 856 L): modal 260x240 ate 800x700 com roda 400x400, 8 fatias e 8 icones; envia `{acao="Roleta", carga={...}}`. Ver [[Mapa de Telas e Modais]].

## Ligacoes

- [[Pocoes e Buffs]] · [[Loja e Monetizacao]] · [[ADR-002 - Placeholders EM BREVE em Moedas]] · [[MOC - Sistemas de Gameplay]]
