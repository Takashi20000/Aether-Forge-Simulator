# Contrato — GameLoop e Economia

> Fonte: `src/shared/GameConfig.luau` e `src/shared/Economy.luau`. Números vivem lá; aqui ficam as fórmulas e invariantes.

## Fórmulas (v2.1 — soma intra-categoria, produto entre pilares)

```text
XP necessário(n)   = floor(XpBase * n^ExpoenteXp)          -- 100 * n^1.5
Custo upgrade(k,n) = floor(Preco(k) * Crescimento(k)^n)    -- n = nível ATUAL
Custo rebirth(r)   = floor(OuroBase * C1^r)                                    -- r <= MarcoCrescimento (C1=3,0; marco=10)
                     floor(OuroBase * C1^MarcoCrescimento * C2^(r-MarcoCrescimento))  -- depois (C2=1,8)
Mult pet (raridade) = clamp(pet.Ouro, Raridade.Min, Raridade.Max)
Soma pets          = 1 + Σ(multPet * estagio - 1)          -- ADITIVO, nunca Π
Mult ouro          = (1 + (nivel-1)*0.05) * (1 + rebirths*0.35) * SomaPetsOuro
Mult XP            = (1 + rebirths*0.35) * SomaPetsXP
Ganho final        = ValorBaseCristal * MultGear * MultOuro * BonusZona * MultGamePass
SanitizeNumber(v, cap) = 0 se v ~= v / ±inf / v < 0; else clamp(v, 0, cap ou 1e6)
```

- Toda multiplicação de pilares passa por `SanitizeNumber` com `LimiteGlobal = 1e6`.
- **É proibido** usar `ouro *= pet.Ouro` em loop — pets somam, só os pilares multiplicam.
- `estagio`: `Normal = 1`, `Dourado = 2`, `Etereo = 4`.
- Bônus de forja: `+50%` de XP ao vender (`XpBonusForja`).
- `XP por fragmento = 2`.

### Tetos rígidos (`Hard Caps`)

| Sistema | Base | Teto | Curva de preço | MaxLevel |
|---|---:|---:|---|---:|
| Slots equipados | 3 | 6 (8 com Game Pass) | `floor(1500 * 10^n)` | 3 |
| Inventário de pets | 25 | 100 (200 com Game Pass) | `floor(300 * 2.3^n)` por +5 vagas | 15 |
| Velocidade | 16 studs/s | 44 absoluto | `floor(150 * 2.45^n)` | 10 |
| Mochila | 100 vagas | +100 por nível | `floor(200 * 1.85^n)` | 20 |
| Rebirth | 10.000 ouro | 30 rebirths | híbrida: `10.000 * 3,0^n` até n=10; depois `10.000 * 3,0^10 * 1,8^(n-10)` | 30 |
| Gear | tier 1 | tier 5 | tabela fixa | 5 |
| Runas | — | compra única | tabela fixa em gemas | 1 |

### Multiplicadores individuais por raridade

| Raridade | Faixa |
|---|---:|
| Comum | 1,15 – 1,35 |
| Incomum | 1,45 – 1,75 |
| Raro | 1,90 – 2,40 |
| Épico | 2,60 – 3,50 |
| Lendário | 3,80 – 5,20 |
| Mítico | 6,00 – 8,50 |

`WalkSpeed` é sempre `clamp(16 + nivel*2 (×1,3 com PassoVeloz), 16, 44)`, aplicado no spawn e na compra.

## Extratores (Gear)

| Tier | Nome | Dano | Cooldown | Nível | Custo |
|---:|---|---:|---:|---:|---:|
| 1 | Extrator Enferrujado | 8 | 0,90 s | 1 | 0 |
| 2 | Broca de Quartzo | 18 | 0,80 s | 3 | 400 |
| 3 | Lança de Plasma | 42 | 0,70 s | 5 | 3.000 |
| 4 | Manopla Estelar | 100 | 0,62 s | 10 | 12.000 |
| 5 | Núcleo Singularidade | 240 | 0,55 s | 15 | 50.000 |

- `Cooldown` é **autoritativo no servidor** e nunca desce de **0,55 s**, mesmo com combo/runa.
- A Tool acompanha o tier: nome, `Dano` e `Tier` vêm de `Config.Gear` (atributos `AetherTool/Tier/Dano`).
  Não existe mais o bônus fixo por nome "Extrator Etéreo".
- Evoluir exige **Nível e Ouro** do próximo tier; a UI desabilita o botão quando falta qualquer um.

## Cristais

`MaxHP = floor(BaseHP_zona × RaridadeMult × Escala)` e
`Recompensa = floor(BaseShards_zona × RaridadeMult × Escala^1,25)`.

| Zona | BaseHP | BaseShards |
|---|---:|---:|
| 1 | 90 | 5 |
| 2 | 300 | 45 |
| 3 | 1.400 | 380 |

- `RaridadeMult`: Comum 1,0 · Raro 1,8 · Épico 3,0 · Lendário 4,5.
- `Escala` ∈ `0,75..1,45` (sorteio ponderado; raridade alta concentra valores maiores).
- **Nada por golpe:** fragmentos, XP e missão só na quebra (`HP ≤ 0`).
- **Trava de raridade:** cada cristal exige um tier mínimo de extrator (`RequiredTier[zona][raridade]`);
  extrator menor causa **zero dano** e dispara pop-up (`AetherFx "Alerta"`).
- O cristal **encolhe** de 1,0 até 0,25 conforme o HP cai e desaparece 100% ao quebrar.
- Mochila cheia **não** quebra o cristal: ele fica em `HP = 1` e o jogador é avisado.
- Respawn em **12 s**, com nova `Escala`/HP/recompensa e a mesma raridade.

## Zonas

| Zona | Nível | Ouro | Rebirth | Centro | Multiplicador | Cristais | Forja |
|---|---:|---:|---:|---|---:|---:|---|
| Clareira Inicial | 1 | 0 | 0 | `(0,0,0)` | 1 | 12 | x1,0 |
| Vale Esmeralda | 5 | 2.500 | 0 | `(0,0,224)` | 4 | 12 | x1,1 |
| Núcleo Abissal | 15 | 50.000 | 1 | `(0,0,448)` | 15 | 12 | x1,25 |

- Ilhas de **190 studs** (`RaioIlha`) com silhuetas distintas: Z1 circular (24 lados), Z2 hexagonal,
  Z3 octogonal; pontes de **14×34** em `z=112` e `z=336`.
- **Anexo VIP octogonal** ao sul da Z1 (centro `z=-124`, raio 26), ligado por um colo de 12 studs.
- **Arco cívico** de 5 estações por zona, em raio 66 e separação mínima de **28 studs** entre estações.
- Cada zona tem **1 jazida** (raio 54) e **1 zona de meteoro** (disco raio 20); o mapa tem ainda
  **8 ilhas satélites** decorativas fora do raio 95+18.
- **Requisito de entrada** checado na barreira física do portal (nível **e** ouro **e** rebirth). Sem os três,
  a barreira continua colidindo e o jogador recebe aviso — **não há teleporte**; cumprindo, o véu deixa de
  colidir só para aquele jogador e a ponte fica livre nos dois sentidos (ver `RemoteEvents.md`).
- Cada ilha tem Forja, Bancada de Gear, Máquina de Fusão, Altar de Rebirth e o Ovo da sua raridade.
- **Teleporte de chegada** em `Centro + (16,4,0)`: ao lado da forja central, nunca em cima dela.
- **Forja por zona:** `Forja` (x1,0), `ForjaZ2` (x1,1), `ForjaZ3` (x1,25). O bônus incide só sobre a venda de fragmentos, multiplicando o `MultOuro`.

## Ovos

| Ovo | Preço | Comum | Raro | Épico | Lendário |
|---|---:|---:|---:|---:|---:|
| Pedra | 100 | 0,65 | 0,25 | 0,08 | 0,02 |
| Cristalino | 1.000 | 0,60 | 0,28 | 0,10 | 0,02 |
| Cósmico | 10.000 | 0,55 | 0,30 | 0,12 | 0,03 |

- Soma = 1,00 em todos.
- Runa da Sorte **dobra o peso** de raridades não-comuns, normalizando pelo total.
- **1 ovo por zona:** Pedra (Z1), Cristalino (Z2), Cósmico (Z3). O acesso segue o requisito da zona, então o ovo de Z3 só é alcançável com 1 rebirth.
- **Cooldown autoritativo:** 2,4 s por abertura simples e 3,0 s por abertura tripla (`LastEggHatchTime`), válido no servidor.
- **`TriploOvoAuto`:** abre 3 ovos de uma vez (preço ×3, exige o Game Pass e **3 vagas livres** no inventário) e habilita o Auto-Hatch no cliente.

## Boosts (Poções)

Comprados com **Gemas**, guardados em `BoostInventory` e ativados sob demanda. Números fechados em
`docs/balance/boosts.md`.

| id | Tipo | Bônus | Duração | Gemas |
|---|---|---|---:|---:|
| `dano_15` / `dano_30` | Dano | +50% / +100% | 15 / 30 min | 7 / 20 |
| `ouro_15` / `ouro_30` | Ouro (Forja) | +50% / +100% | 15 / 30 min | 5 / 14 |
| `vel_15` / `vel_30` | Velocidade | +25% / +50% | 15 / 30 min | 4 / 10 |

- **Empilhamento:** mesmo tipo usa o **maior multiplicador**; frasco mais fraco é bloqueado sem consumir gema.
- **Teto:** `ExpiresAt = min(agora + duração, agora + 7.200 s)` por tipo.
- **Fórmulas:** dano `floor(base × (1 + bônus))` · ouro `floor(base × (1 + bônus))` ·
  `WalkSpeed = clamp(base × (1 + bônus), 16, 44)` · cooldown `max(0,55; base / (1 + bônus))`.
- O bônus entra **por último**, sobre a base já multiplicada por pets/rebirth/VIP; expirado = 0.

## Fusão

`3 iguais → 1 do próximo estágio`. Cadeia: `Normal → Dourado → Etereo`.
Multiplicadores **do base da raridade**: `1,0 / 1,65 / 2,50` (não é ×2 do estágio anterior).

## Rebirth

- Requisitos: `Nivel >= Config.Rebirth.Nivel + rebirths * Config.Rebirth.NivelPorRebirth` (`10 + rebirths*5`) e `Ouro >= Economy.CustoRebirth(rebirths)` (Híbrido: `floor(10.000 * 3,0^rebirths)` até `rebirths <= 10`; depois `floor(10.000 * 3,0^10 * 1,8^(rebirths-10))`; teto `9e15`).
- Ganho: `+0,50×` **aditivo** por rebirth (`Mult = 1 + (n + 1) * BonusPorRebirth`, `Ganho = BonusPorRebirth`) e `Config.Rebirth.Gemas + n * GemasPorRebirth` (`10 + rebirths*5`) gemas — tudo lido de `Config.Rebirth` via `Economy.RecompensasRebirth`.
- Teto rígido: 30 rebirths.
- Reset: nível, XP e ouro; **preserva** pets, gemas, runas, velocidade (upgrades), passes, missões e códigos.
- Fonte única das fórmulas: `Economy.RequisitosRebirth` / `Economy.RecompensasRebirth` (servidor e HUD).

## Eventos e retenção

| Sistema | Regra |
|---|---|
| Meteoro | a cada 180 s; sorteia uma das **3 zonas** (raio 55 do centro), alerta de 3 s, rocha de 6–8 studs com 3.000 HP; ao quebrar: `5×Poder×5` fragmentos (clamp na mochila), 2 gemas × `MultiplicadorZona` (1 / 1,5 / 2), 15% de pet e buff **x2 por 60 s** |
| Frenesi Etéreo | **sem botão no HUD** (removido na Entrega 10); o bônus x2 de 15 s com recarga de 120 s continua no servidor, empilhando com o buff do meteoro (x4 no pico) |
| Missões | **Principais** em 3 capítulos de 5 (5 Gemas cada), capítulo N exige 5/5 do N−1 + zona; **Diárias** 4 sorteadas do pool de 8, reset por `os.time()//86400` |
| Presentes | 60 s a 1.200 s, ouro + gemas crescentes |
| Códigos | `FORJA2026`, `GEMAS5`, `LANCAMENTO` — resgate único |

## Formatação numérica (BigNum)

Toda abreviação visível passa por `src/shared/math/BigNum.luau` (via `Economy.Formatar`):

| Sufixo | Valor | Sufixo | Valor |
|---|---:|---|---:|
| `K` | 10³ | `Sx` | 10²¹ |
| `M` | 10⁶ | `Sp` | 10²⁴ |
| `B` | 10⁹ | `Oc` | 10²⁷ |
| `T` | 10¹² | `N` | 10³⁰ |
| `Qu` | 10¹⁵ | `Dc` | 10³³ |
| `Qn` | 10¹⁸ | | |

Regras: `<1.000` inteiro; **2 casas** quando a mantissa é `<10` (`1,25M`); **1 casa** entre `10` e `99`
(`12,5K`); **0 casas** a partir de `100` (`125K`); zeros à direita removidos; truncar (nunca arredondar);
vírgula decimal pt-BR; `NaN`/`inf`/negativo → `0`; teto `Dc`.

## Invariantes (o QA valida)

1. Chances de ovo somam 1,0 (±0,0001).
2. Nenhum custo é negativo, `NaN` ou `inf`.
3. Saldo nunca fica negativo.
4. Rebirth nunca reduz conquista permanente.
5. Compra duplicada não duplica item.
6. Pet equipado sempre pertence ao jogador.
7. `#PetsEquipados ≤ maxSlots(jogador)` e `totalPets ≤ capacidade(jogador)` — o servidor barra antes de cobrar.
8. `Upgrade`: cliente envia só a chave; `nivel >= MaxLevel` ⇒ `NIVEL MAXIMO` e nenhum débito.
9. `WalkSpeed ≤ 44` em spawn e compra, mesmo com Game Pass.
10. `Multiplicadores` não contém `*` dentro do loop de pets; o resultado é finito e ≤ `1e6`.

## Dívida técnica conhecida

- `Economy.RolarPet` cria um `Random.new()` por chamada; o ideal é um RNG por servidor ou por jogador.
- Não existe pity ainda; a Runa da Sorte é o único mitigador.
- Números continuam `number` (double); `BigNum` formata até `Dc`, mas a aritmética acima de `1e15`
  ainda perde precisão — migrar para inteiros de 128 bits só se a economia passar desse patamar.
