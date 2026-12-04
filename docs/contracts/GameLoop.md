# Contrato — GameLoop e Economia

> Fonte: `src/shared/GameConfig.luau` e `src/shared/Economy.luau`. Números vivem lá; aqui ficam as fórmulas e invariantes.

## Fórmulas (v2.1 — soma intra-categoria, produto entre pilares)

```text
XP necessário(n)   = floor(XpBase * n^ExpoenteXp)          -- 100 * n^1.5
Custo upgrade(k,n) = floor(Preco(k) * Crescimento(k)^n)    -- n = nível ATUAL
Custo rebirth(r)   = floor(OuroBase * 2.6^r)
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
| Rebirth | 25.000 ouro | 30 rebirths | `floor(25000 * 2.6^n)` | 30 |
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

## Gear

| Tier | Nome | Custo | Poder | Cooldown |
|---:|---|---:|---:|---:|
| 1 | Extrator Enferrujado | 0 | 1 | 0,6 s |
| 2 | Broca de Quartzo | 150 | 3 | 0,5 s |
| 3 | Lança de Plasma | 800 | 8 | 0,4 s |
| 4 | Manopla Estelar | 3.500 | 20 | 0,3 s |
| 5 | Núcleo Singularidade | 15.000 | 55 | 0,2 s |

- **Extrator Etéreo (Tool):** segurando a ferramenta, o jogador ganha `+50%` fragmentos, `+15%` de crítico e
  alcance `24` studs (`Config.Extrator`), somando ao bônus do tier. Sem a Tool, vale só o gear equipado.

## Zonas

| Zona | Nível | Ouro | Rebirth | Centro | Multiplicador | Cristais | Forja |
|---|---:|---:|---:|---|---:|---:|---|
| Clareira Inicial | 1 | 0 | 0 | `(0,0,0)` | 1 | 12 | x1,0 |
| Vale Esmeralda | 5 | 2.500 | 0 | `(0,0,224)` | 4 | 10 | x1,1 |
| Núcleo Abissal | 15 | 50.000 | 1 | `(0,0,448)` | 15 | 12 | x1,25 |

- Ilhas de **190 studs** (`RaioIlha`), separadas por pontes de **14×34** em `z=112` e `z=336`.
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

## Fusão

`3 iguais → 1 do próximo estágio`. Cadeia: `Normal → Dourado → Etereo`. Multiplicadores 1 / 2 / 4.

## Rebirth

- Requisitos: nível ≥ 8 e `floor(25000 * 2.6^rebirths)` de ouro.
- Ganho: `+0,35×` **aditivo** por rebirth (`1 + rebirths*0,35`), `+10` gemas. Não dobra.
- Teto rígido: 30 rebirths.
- Reset: nível, XP, ouro e gear; mantém pets, gemas, runas, rebirths e códigos.

## Eventos e retenção

| Sistema | Regra |
|---|---|
| Meteoro | a cada 180 s; sorteia uma das **3 zonas** (raio 55 do centro), alerta de 3 s, rocha de 6–8 studs com 3.000 HP; ao quebrar: `5×Poder×5` fragmentos (clamp na mochila), 2 gemas × `MultiplicadorZona` (1 / 1,5 / 2), 15% de pet e buff **x2 por 60 s** |
| Frenesi Etéreo | **sem botão no HUD** (removido na Entrega 10); o bônus x2 de 15 s com recarga de 120 s continua no servidor, empilhando com o buff do meteoro (x4 no pico) |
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
7. `#PetsEquipados ≤ maxSlots(jogador)` e `totalPets ≤ capacidade(jogador)` — o servidor barra antes de cobrar.
8. `Upgrade`: cliente envia só a chave; `nivel >= MaxLevel` ⇒ `NIVEL MAXIMO` e nenhum débito.
9. `WalkSpeed ≤ 44` em spawn e compra, mesmo com Game Pass.
10. `Multiplicadores` não contém `*` dentro do loop de pets; o resultado é finito e ≤ `1e6`.

## Dívida técnica conhecida

- `Economy.RolarPet` cria um `Random.new()` por chamada; o ideal é um RNG por servidor ou por jogador.
- Não existe pity ainda; a Runa da Sorte é o único mitigador.
- Números ainda são `number`; BigNum entra quando a moeda passar de ~1e15.
