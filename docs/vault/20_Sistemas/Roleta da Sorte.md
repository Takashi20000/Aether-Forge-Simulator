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
| Ouro médio | 24 | 750 Ouro base, escala `base * 2^(zona-1)` |
| +15 Gemas | 20 | crédito imediato |
| Ouro grande | 12 | 1.800 Ouro base, escala por zona |
| Poção de Ouro (`ouro_15`) | 12 | boost temporário |
| Poção de Dano (`dano_15`) | 10 | boost temporário |
| Poção de XP (`xp_15`) | 10 | boost temporário |
| Poção de Sorte (`sorte_15`) | 8 | boost temporário |
| Pet lendário (`pet_lendario`) | 4 | Dragão Prismatico (se houver vaga) |

Pesos somam 100. A recusa ocorre se o inventário de pets estiver cheio e o prêmio for pet.

## 2. Preços e giros

| Pacote | Gemas | Robux (preço) | ProdutoId |
|---|---:|---:|---:|
| 1 giro | 25 | R$ 19 | 0 (pendente) |
| 3 giros | 70 | R$ 49 | 0 (pendente) |
| 10 giros | 220 | R$ 149 | 0 (pendente) |

- **Giro grátis** a cada 10.800 s (3 h); `LastFreeSpinTime` no save. `BonusSpins`/`BonusMaximo = 30` existem no schema mas ainda não são consumidos.
- Validação no servidor: modo, intervalo, preço e inventário; **modo Robux e sempre recusado** enquanto `ProdutoId == 0` (`:2363-2367`). Não inventar IDs.
- UI (`RoletaController.luau`, 856 L): modal 260x240 até 800x700 com roda 400x400, 8 fatias e 8 ícones; envia `{acao="Roleta", carga={...}}`. Ver [[Mapa de Telas e Modais]].

## Ligações

- [[Pocoes e Buffs]] · [[Loja e Monetizacao]] · [[ADR-002 - Placeholders EM BREVE em Moedas]] · [[MOC - Sistemas de Gameplay]]
