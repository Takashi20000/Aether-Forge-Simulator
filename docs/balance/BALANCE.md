# Balance — Aether Forge Simulator

> Números canônicos: `src/shared/GameConfig.luau`. Fórmulas: `docs/contracts/GameLoop.md`.
> Este documento registra **metas** e **como validar**, não duplica a config.

## Metas de ritmo

| Marco | Alvo |
|---|---|
| Primeiro upgrade | ≤ 60 s |
| Primeiro ovo | ≤ 3 min |
| Zona 2 (nível 3) | 10–15 min |
| Zona 3 (nível 6) | 30–40 min |
| Primeiro rebirth | 40–60 min |
| Rebirth 5 | ~4 h |

## Curvas atuais

```text
XP(n)        = floor(100 * n^1.5)
Upgrade(k,n) = floor(Preco(k) * (n+1)^1.35)
Ouro         = (1 + (n-1)*0.05 + r*0.5) * Π(pet.Ouro * estagio)
```

Amostra de XP: n=1 → 100 · n=3 → 519 · n=6 → 1.470 · n=8 → 2.262 · n=10 → 3.162.

Amostra de upgrade de mochila (base 200): n=0 → 200 · n=1 → 509 · n=2 → 882 · n=3 → 1.302 · n=4 → 1.760.

## Diagnóstico rápido

| Sintoma | Ajuste |
|---|---|
| Jogador trava no nível 2–3 | reduzir `ExpoenteXp` para 1,4 ou aumentar `XpPorFragmento` |
| Ouro sobra e nada é caro | aumentar `Custo` do gear ou adicionar tier |
| Rebirth irrelevante | aumentar `BonusPorRebirth` ou reduzir requisito |
| Rebirth obrigatório cedo demais | subir `Rebirth.Nivel` |

## Como testar (QA)

1. **Chances:** somar as 4 chances de cada ovo e conferir 1,0 (±0,0001).
2. **Monotonicidade:** `CustoUpgrade(k, n+1) > CustoUpgrade(k, n)` para n = 0..19.
3. **Ritmo:** em Play, cronometrar até o primeiro upgrade e até o nível 3; comparar com a tabela de metas.

## Riscos

- `Economy.RolarPet` usa `Random.new()` por chamada; trocar por RNG único ao migrar.
- Sem pity: sequências ruins podem frustrar. Implementar pity por ovo na próxima sprint.
- BigNum ainda não é necessário, mas a moeda pode passar de 1e15 com rebirth alto.
