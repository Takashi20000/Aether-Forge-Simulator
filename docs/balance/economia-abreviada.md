# Economia Abreviada — Formatação de Números (K → Dc)

> Especificação de **exibição**, não de economia. Nenhum valor é arredondado para cima nem alterado
> no dado: o número real continua inteiro no servidor; aqui só se decide **como ele aparece**.
> Implementação única e compartilhada (`FormatarNumero`), usada por cliente **e** servidor.
> Referências: `docs/contracts/GameLoop.md` (`LimiteGlobal = 1e6`, dívida de BigNum) e
> `docs/gdd/missoes.md` (recompensas em gemas).

## 1. Tabela de sufixos

| Sufixo | Valor | Escala |
|---|---:|---:|
| `K` | 10^3 | mil |
| `M` | 10^6 | milhão |
| `B` | 10^9 | bilhão |
| `T` | 10^12 | trilhão |
| `Qu` | 10^15 | quatrilhão |
| `Qn` | 10^18 | quintilhão |
| `Sx` | 10^21 | sextilhão |
| `Sp` | 10^24 | septilhão |
| `Oc` | 10^27 | octilhão |
| `N` | 10^30 | nonilhão |
| `Dc` | 10^33 | decilhão |

- **11 sufixos, nenhum atalho:** `Qu`/`Qn` e `Sx`/`Sp` são os pares que mais se confundem; manter a
  grafia exata evita que "1,2Qn" seja lido como "1,2 quadrilhão".
- **Teto `Dc`:** o maior valor representável é `999Dc` (≈ 1e36). Qualquer coisa `>= 1e36` é exibida
  como `999Dc` e gera um aviso no Output — sinal de que a economia passou do ponto de migrar para
  BigNum (`GameLoop.md` §Dívida técnica).

## 2. Regras de formatação

1. **Abaixo de 1.000:** inteiro puro, sem sufixo e **sem separador de milhar** (`999`, `0`, `42`).
   Por quê: separador em número pequeno polui a HUD e não acrescenta informação.
2. **Casas decimais pela mantissa** (o número antes do sufixo):
   - mantissa **< 10** → até **2** casas (`1,25M`);
   - mantissa **10 a 99** → até **1** casa (`12,5K`);
   - mantissa **≥ 100** → **0** casas (`999K`).
3. **Zeros à direita são removidos** (e a vírgula junto): `1,00K → 1K` · `3,40Dc → 3,4Dc`.
   Por quê: `1K` é mais legível que `1,00K` e os exemplos oficiais (`1K`, `3,4Dc`) exigem isso.
4. **Truncar, nunca arredondar para cima:** `1,999M` vira `1,99M`, e `999.999` vira `999K`.
   Por quê: a HUD nunca pode mostrar mais do que o jogador tem — senão o botão de compra parece
   liberado e a compra falha.
5. **Vírgula decimal pt-BR**, ponto apenas como separador de milhar em texto corrido — na HUD, nunca
   há separador de milhar (o sufixo já resolve).
6. **`NaN`, `±inf`, `nil` e negativo inválido → `0`.** Negativo legítimo (não deveria existir) sai com
   o sinal na frente: `-1,5K`. Jamais a string `NaN`/`inf` chega à tela.
7. **Sem espaço entre número e sufixo:** `12,5K`, não `12,5 K`.
8. **Determinístico:** mesma entrada → mesma string, no cliente e no servidor. Placas 3D são
   formatadas no **servidor** e replicadas como texto (evita divergência de locale do cliente).

## 3. Algoritmo (pseudo-especificação)

```text
FormatarNumero(v):
  v = SanitizeNumber(v, 1e36)              -- NaN/inf/nil -> 0
  if |v| < 1000:  return inteiro(v)        -- sem sufixo, sem separador
  sinal = v < 0 ? "-" : ""
  a = |v|
  t = maior índice em [K..Dc] com 1000^(t+1) <= a   -- t = 0 -> K, t = 10 -> Dc
  if a >= 1e36: t = 10; a = 1e36           -- teto Dc
  m = a / 1000^(t+1)
  casas = m < 10 ? 2 : (m < 100 ? 1 : 0)
  texto = truncar(m, casas)                -- trunca, não arredonda
  texto = remover zeros à direita + vírgula solta
  return sinal .. texto .. SUFIXO[t]
```

## 4. Exemplos (tabela de referência)

| Valor real | Saída | Regra aplicada |
|---:|---|---|
| `0` | `0` | < 1.000 |
| `7` | `7` | < 1.000 |
| `999` | `999` | < 1.000 |
| `1.000` | `1K` | mantissa 1,00 → 2 casas → zeros removidos |
| `1.500` | `1,5K` | 2 casas → `1,50` → zero removido |
| `12.500` | `12,5K` | mantissa 12,5 → 1 casa |
| `999.999` | `999K` | mantissa ≥ 100 → 0 casas (trunca) |
| `1.000.000` | `1M` | troca de sufixo no limite exato |
| `1.250.000` | `1,25M` | mantissa 1,25 → 2 casas |
| `2,5e9` | `2,5B` | 2 casas → zero removido |
| `4,2e12` | `4,2T` | idem |
| `8,75e15` | `8,75Qu` | 2 casas |
| `3,4e33` | `3,4Dc` | 2 casas → `3,40` → zero removido |
| `1e36` | `999Dc` | teto Dc |
| `0/0` (NaN) | `0` | sanitize |
| `-1500` | `-1,5K` | sinal na frente |

- **Por que 12,5K tem 1 casa e 1,25M tem 2:** a mantissa de `12,5K` é 12,5 (≥ 10) e a de `1,25M` é
  1,25 (< 10). A precisão acompanha a mantissa, não o valor absoluto — assim todo número fica com
   **3 a 4 dígitos significativos**, que é o que cabe na HUD sem encostar na borda.

## 5. Onde aplicar (obrigatório)

| Superfície | Campos | Observação |
|---|---|---|
| **HUD** | Ouro, Gemas, Fragmentos, XP (`atual/necessário`), custo de upgrade, contador de cristais | `XP` usa o mesmo formatador nos dois lados da barra |
| **Lojas** (Forja, Gear, Ovos, Runas, Boosts) | preço e saldo | preço e saldo **sempre** com a mesma função, para o jogador comparar de olho |
| **Recompensas flutuantes** | fragmentos, ouro, gemas ao quebrar cristal | mesmo texto do pop-up e do log |
| **Meteoros** | fragmentos e gemas do loot | 5×Poder×5 e 2×MultiplicadorZona |
| **Admin** | `dar`, `inspecionar`, resposta de erro com faixa (`Nivel 1–1000`) | `inspecionar` mostra valor **cru** entre parênteses: `1,25M (1.250.000)` |
| **Placas 3D** | nome da zona + requisito (`Nível 15 · 50K ouro`) | formatado no servidor e replicado |

**Proibido:** `string.format("%.1f", v) .. "K"` espalhado pelo código, `tostring(v)` cru na HUD,
`math.floor(v * 10) / 10` sem sanitize e qualquer formatação feita **só** no cliente para um valor
que o servidor cobra. Uma função, um resultado.

## 6. Critérios de aceite (verificáveis)

- [ ] A tabela do §4 passa **100%** em teste unitário (14 casos, incluindo `NaN` e teto `Dc`).
- [ ] `FormatarNumero` existe em **um** módulo compartilhado e é chamada por HUD, lojas, recompensas,
      admin e placas (nenhuma cópia local).
- [ ] Nenhuma saída contém `NaN`, `inf`, `nil`, espaço antes do sufixo ou ponto decimal.
- [ ] Todo valor exibido é `<=` ao valor real (truncamento), verificado em `999.999 → 999K`.
- [ ] Valores `>= 1e36` saem como `999Dc` **e** geram exatamente 1 aviso no Output por sessão.

## 7. Como testar (QA — 3 verificações)

1. **Tabela fechada:** rodar o formatador contra os 14 valores do §4 e comparar string por string.
   Qualquer divergência = `[TESTE FALHOU]` com o par esperado/obtido.
2. **Saldo real:** `dar Ouro 1250000` → HUD mostra `1,25M`; quebrar 1 cristal e voltar para
   `1.249.999` → HUD mostra `1,24M` (truncou, não arredondou para cima).
3. **Hostil:** `dar Ouro 1e40` e `dar Ouro 0/0` → HUD mostra `999Dc` e `0`; Output registra o aviso
   de teto; nenhum texto `NaN`/`inf` aparece em tela ou placa.
