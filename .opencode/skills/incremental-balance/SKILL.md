---
name: Incremental Balance
description: Curvas de economia, rebirth, ovos com pity, BigNum e formatação de números para simulator
---

# Balanceamento de Incremental Simulator

Use este skill ao criar ou ajustar economia, custos, recompensas, ovos, rebirth ou números grandes.

## Princípios

1. **Ganho por segundo** cresce mais devagar que o **custo do próximo passo**, mas sem travar o jogador.
2. Cada upgrade deve ser sentido em até 60 segundos de jogo.
3. Rebirth é reset com bônus permanente; nunca deixe o jogador mais fraco do que antes.
4. Toda chance é decidida no servidor, com `Random.new()` (nunca `math.random` global para economia).
5. Pity garante que o jogador não fique seco para sempre: contador por ovo, salvo no perfil.

## Fórmulas de referência

```text
Custo(n)        = Base * Crescimento^(n-1)          -- 1.12 a 1.35
Ganho(n)        = Poder * (1 + BonusNivel)
XPNecessario(n) = XpBase * n^ExpoenteXp             -- ExpoenteXp ~ 1.5
RebirthBonus(r) = 1 + BonusPorRebirth * r
```

Regra prática: se `Custo(n+1) / Ganho(n)` passa de ~15 minutos de farm, reduza o crescimento.

## Ovos e raridades

- Chances do ovo devem somar **exatamente 1.0**. Valide com teste.
- Ordem de raridade: Comum > Raro > Épico > Lendário > Mítico.
- Pity sugerido: garanta o Épico em 10 rolls e o Lendário em 50, sem alterar a chance base dos demais.
- O sorteio usa tabela ponderada acumulada; nunca `if chance > random` repetido sem acumulador.

```lua
local acumulado = 0
for _, item in ipairs(tabela) do
    acumulado += item.Chance
    if roll <= acumulado then return item end
end
return tabela[#tabela]
```

## Números grandes

- `number` do Luau (double) é seguro até ~9e15 para inteiros exatos e ~1.79e308 no total.
- Use BigNum (`{ m: number, e: number }`) **somente** para moeda/progressão que passa de 1e15.
- Física, câmera, posições, UI e timers usam `number` normal.
- Toda operação de BigNum tem teste: soma, multiplicação, comparação, clamp, formatação.

## Formatação

Sufixos: `K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, Dc, Ud, Dd, Td, Qad, Qid, Sxd, Spd, Ocd, Nod, Vg`.

```text
1 250        → 1.25K
1 500 000    → 1.5M
7.2e12       → 7.2T
```

- Formate no cliente e cacheie a string; não recalcule a cada frame.
- Contadores atualizam a ~10 Hz, não em `RenderStepped`.

## Invariantes que o QA deve checar

1. Soma das chances de cada ovo = 1.0 (±0.0001).
2. Nenhum custo é negativo ou `NaN`/`inf`.
3. Rebirth aumenta o ganho e nunca zera conquistas permanentes.
4. Saldo nunca fica negativo após compra.
5. Duas compras simultâneas não geram item duplicado (validação + debounce no servidor).
