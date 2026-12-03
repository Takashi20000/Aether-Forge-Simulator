# Contrato — GameLoop e Economia

> Fonte: `src/shared/GameConfig.luau` e `src/shared/Economy.luau`. Números vivem lá; aqui ficam as fórmulas e invariantes.

## Fórmulas

```text
XP necessário(n)   = floor(XpBase * n^ExpoenteXp)        -- 100 * n^1.5
Custo upgrade(k,n) = floor(Preco(k) * (n+1)^1.35)
Multiplicador ouro = (1 + (nivel-1)*0.05 + rebirths*0.5) * Π(pet.Ouro * estagio)
Multiplicador XP   = (1 + rebirths*0.5) * Π(pet.XP * estagio)
```

- `estagio`: `Normal = 1`, `Dourado = 2`, `Etereo = 4`.
- Bônus de forja: `+50%` de XP ao vender (`XpBonusForja`).
- `XP por fragmento = 2`.

## Gear

| Tier | Nome | Custo | Poder | Cooldown |
|---:|---|---:|---:|---:|
| 1 | Extrator Enferrujado | 0 | 1 | 0,6 s |
| 2 | Broca de Quartzo | 150 | 3 | 0,5 s |
| 3 | Lança de Plasma | 800 | 8 | 0,4 s |
| 4 | Manopla Estelar | 3.500 | 20 | 0,3 s |
| 5 | Núcleo Singularidade | 15.000 | 55 | 0,2 s |

## Zonas

| Zona | Nível | Centro | Multiplicador | Cristais |
|---|---:|---|---:|---:|
| Clareira Inicial | 1 | `(0,0,0)` | 1 | 6 |
| Vale Esmeralda | 3 | `(0,0,180)` | 4 | 8 |
| Núcleo Abissal | 6 | `(0,0,360)` | 15 | 10 |

## Ovos

| Ovo | Preço | Comum | Raro | Épico | Lendário |
|---|---:|---:|---:|---:|---:|
| Pedra | 100 | 0,65 | 0,25 | 0,08 | 0,02 |
| Cristalino | 1.000 | 0,60 | 0,28 | 0,10 | 0,02 |
| Cósmico | 10.000 | 0,55 | 0,30 | 0,12 | 0,03 |

- Soma = 1,00 em todos.
- Runa da Sorte **dobra o peso** de raridades não-comuns, normalizando pelo total.

## Fusão

`3 iguais → 1 do próximo estágio`. Cadeia: `Normal → Dourado → Etereo`. Multiplicadores 1 / 2 / 4.

## Rebirth

- Requisitos: nível ≥ 8 e 25.000 de ouro.
- Ganho: `+0,5×` ouro e XP por rebirth, `+10` gemas.
- Reset: nível, XP, ouro e gear; mantém pets, gemas, runas, rebirths e códigos.

## Eventos e retenção

| Sistema | Regra |
|---|---|
| Meteoro | a cada 180 s; 500 ouro, 2 gemas, 15% de chance de pet |
| Missões | 3 diárias: extrair 30, vender 1.000, chocar 2 ovos |
| Presentes | 60 s a 1.200 s, ouro + gemas crescentes |
| Códigos | `FORJA2026`, `GEMAS5`, `LANCAMENTO` — resgate único |

## Invariantes (o QA valida)

1. Chances de ovo somam 1,0 (±0,0001).
2. Nenhum custo é negativo, `NaN` ou `inf`.
3. Saldo nunca fica negativo.
4. Rebirth nunca reduz conquista permanente.
5. Compra duplicada não duplica item.
6. Pet equipado sempre pertence ao jogador.

## Dívida técnica conhecida

- `Economy.RolarPet` cria um `Random.new()` por chamada; o ideal é um RNG por servidor ou por jogador.
- Não existe pity ainda; a Runa da Sorte é o único mitigador.
- Números ainda são `number`; BigNum entra quando a moeda passar de ~1e15.
