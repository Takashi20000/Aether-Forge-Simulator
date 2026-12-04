# Missões — Principais e Diárias (Fase 1)

> Documento de **números e regras**, não de código. Toda missão é validada e paga **no servidor**;
> o cliente só recebe `{ id, progresso, alvo, resgatada }` para desenhar a barra.
> Fonte de verdade da economia: `docs/contracts/GameLoop.md` · persistência: `docs/contracts/DataSchema.md`.
> Recompensa de boost usa os ids de `docs/balance/boosts.md` (`vel_15` = 4 gemas, `dano_15` = 7 gemas).

## 0. Por que missões existem (metas de sessão)

| Janela | O que o jogador deve conseguir | Sistema que serve |
|---|---|---|
| 10–15 min | resgatar 1 diária | Missões Diárias |
| 25–40 min | fechar o Cap. 1 (25 gemas) e entrar na Zona 2 | Missões Principais |
| 3–5 h | fechar o Cap. 2 (25 gemas) e fazer o 1º Rebirth | Missões Principais |
| 12–18 h | fechar o Cap. 3 (25 gemas) e estar no 3º Rebirth | Missões Principais |
| 24 h | voltar no dia seguinte | reset diário UTC + 4 novas diárias |

**Regra de ouro:** missão **nunca** paga ouro. Ela paga **Gemas** (ou poção), porque o ouro já é
produzido pela Forja. Gemas são o recurso que compra poções (`boosts.md`) e runas — é o que
transforma "jogar mais" em "jogar melhor".

## 1. Missões Principais — 3 capítulos × 5 missões

Cada missão paga **5 Gemas**, resgatada **individualmente**. Total: **15 missões = 75 Gemas**.

| Cap. | Nome | Pré-requisito | Gemas do capítulo | Tempo-alvo | Gemas/h no capítulo |
|---:|---|---|---:|---:|---:|
| 1 | Despertar na Clareira | nenhum (sempre liberado) | 25 | 25–40 min | ~40 (fundo de partida) |
| 2 | Vale Esmeralda | Cap. 1 com **5/5** resgatadas **e** Zona 2 liberada | 25 | 3–5 h | ~6 |
| 3 | Núcleo Abissal | Cap. 2 com **5/5** resgatadas **e** Zona 3 liberada | 25 | 12–18 h | ~1,7 |

**Por que o Cap. 1 paga muito por hora:** é capital semente. 25 gemas compram `dano_15` (7) +
`ouro_15` (5) + `vel_15` (4) e ainda sobram 9 — o jogador aprende a loja de poções **antes** de
o jogo ficar lento. Os capítulos 2 e 3 caem para ~6 e ~1,7 gemas/h para não inflacionar a renda
de referência de 8–12 gemas/h (`boosts.md` §1) e esvaziar a loja.

### 1.1 Capítulo 1 — "Despertar na Clareira" (sempre liberado)

| id | Texto na UI | Tipo técnico | Alvo / parâmetro | Qtd |
|---|---|---|---:|---:|
| `m1_01` | Obter 2.500 de ouro (acumulado) | `OuroGanho` | — | 2.500 |
| `m1_02` | Alcançar o nível 5 | `Nivel` | — | 5 |
| `m1_03` | Liberar o Vale Esmeralda | `ZonaLiberada` | zona 2 | 2 |
| `m1_04` | Girar 1x no Ovo de Pedra | `AbrirOvo` | `Pedra` | 1 |
| `m1_05` | Fundir 1 Pet | `Fusao` | — | 1 |

- `m1_01` é **ouro ganho na vida**, não saldo: gastar na loja não pode regredir a barra.
- `m1_03` só conta quando a barreira do portal **deixa de colidir** (o jogador realmente entrou);
  teleporte de admin não conta, teleporte de chegada da zona conta.
- `m1_04` custa 100 de ouro — a missão **exige** gastar, e isso é proposital: ensina o Ovo.
- `m1_05` exige 3 pets iguais de estágio `Normal`; o jogador sai do Cap. 1 com um `Dourado`.

### 1.2 Capítulo 2 — "Vale Esmeralda" (Cap. 1 5/5 + Zona 2 liberada)

| id | Texto na UI | Tipo técnico | Alvo / parâmetro | Qtd |
|---|---|---|---:|---:|
| `m2_01` | Obter 50.000 de ouro (acumulado) | `OuroGanho` | — | 50.000 |
| `m2_02` | Alcançar o nível 15 | `Nivel` | — | 15 |
| `m2_03` | Liberar o Núcleo Abissal | `ZonaLiberada` | zona 3 | 3 |
| `m2_04` | Girar 10x no Ovo Cristalino | `AbrirOvo` | `Cristalino` | 10 |
| `m2_05` | Fazer 1 Rebirth | `Rebirths` | — | 1 |

- 50.000 acumulado = exatamente o requisito de **entrada** da Zona 3 (`GameLoop.md` §Zonas), então
  `m2_01` e `m2_03` fecham juntos — o jogador não fica preso entre duas barras.
- 10 giros no Cristalino = 10.000 de ouro investidos. É o primeiro gasto "grande" do jogador e o
  motivo de o Cap. 2 ter 3–5 h: o ouro precisa ser **reinvestido**, não só acumulado.
- Rebirth: requisito `Nivel >= 10` e `floor(10.000 * 2,6^0) = 10.000` de ouro. Como `m2_02` já pede
  nível 15, o único gargalo real é o ouro — coerente com a meta de 1º Rebirth em ~4 h.

### 1.3 Capítulo 3 — "Núcleo Abissal" (Cap. 2 5/5 + Zona 3 liberada)

| id | Texto na UI | Tipo técnico | Alvo / parâmetro | Qtd |
|---|---|---|---:|---:|
| `m3_01` | Obter 250.000 de ouro (acumulado) | `OuroGanho` | — | 250.000 |
| `m3_02` | Alcançar o nível 30 | `Nivel` | — | 30 |
| `m3_03` | Quebrar 50 cristais na Zona 3 | `Extrair` | zona 3 | 50 |
| `m3_04` | Girar 100x no Ovo Cósmico | `AbrirOvo` | `Cósmico` | 100 |
| `m3_05` | Fazer 3 Rebirths | `Rebirths` | — | 3 |

- `m3_04` é o maior sorvedouro do jogo: 100 × 10.000 = **1.000.000 de ouro**. Com `MultZona = 15` e
  `Forja x1,25` na Zona 3 isso é ~500 cristais quebrados — é o que sustenta as 12–18 h do capítulo
  sem depender de sorte de pet.
- `m3_03` conta **quebra** (`HP <= 0`), nunca dano por golpe (`GameLoop.md` §Cristais).
- `m3_05`: custos 10.000 + 26.000 + 67.600 ≈ 103.600 de ouro e níveis 10/15/20. Fica **abaixo** de
  `m3_01` (250.000), então não há parede dupla.

### 1.4 Regras de bloqueio e resgate (invariantes)

1. O Cap. 1 está liberado para **todo** jogador, inclusive no primeiro login.
2. O Cap. `N` (N ≥ 2) só aparece na UI quando **todas as 5 missões do Cap. `N−1` foram resgatadas**
   **e** a condição de zona é verdadeira (`ZonaLiberada` 2 para o Cap. 2, 3 para o Cap. 3).
   As duas condições são **AND**; faltando uma, o capítulo fica `BLOQUEADO` com o motivo escrito.
3. Capítulo concluído = **5/5 resgatadas**. Progresso 5/5 sem resgate não conta como concluído.
4. Recompensa é **por missão** (5 gemas), paga no resgate daquela missão. Não existe bônus de
   capítulo: 5 × 5 = 25 é o teto.
5. Resgate é **idempotente**: `ResgatarMissao(id)` valida `progresso >= alvo` e `resgatada == false`
   e grava `resgatada = true` **antes** de creditar; chamada repetida devolve `JA_RESGATADA` e não paga.
6. Progresso é **monotônico** e derivado de contadores de vida (`Missoes.Progresso` + `OuroGanho`), não de saldo — gastar,
   morrer ou fazer Rebirth não regride nenhuma barra.
7. **Rebirth não apaga missões** (contrato: `GameLoop.md` §Rebirth preserva missões e códigos).

## 2. Missões Diárias — pool de 8, 4 por dia

### 2.1 Pool completo

| id | Texto na UI | Tipo técnico | Alvo / parâmetro | Qtd | Recompensa | Esforço-alvo |
|---|---|---|---:|---:|---|---:|
| `d_ext_25` | Extrair 25 cristais | `Extrair` | qualquer zona | 25 | 3 Gemas | ~6 min |
| `d_vend_1000` | Vender 1.000 fragmentos | `Vender` | — | 1.000 | 3 Gemas | ~8 min |
| `d_ovo_5` | Abrir 5 ovos | `AbrirOvoTotal` | qualquer ovo | 5 | 3 Gemas | ~2 min |
| `d_fus_2` | Fundir 2 Pets | `Fusao` | — | 2 | 1× `vel_15` (4 g) | ~3 min |
| `d_ouro_5000` | Ganhar 5.000 de ouro | `OuroGanho` | — | 5.000 | 3 Gemas | ~5 min |
| `d_raro_3` | Quebrar 3 cristais raros+ | `CristalRaro` | raridade ≥ Raro | 3 | 1× `dano_15` (7 g) | ~10 min |
| `d_pocao_1` | Ativar 1 poção | `Pocao` | qualquer tipo | 1 | 1× `vel_15` (4 g) | ~1 min |
| `d_presente_1` | Resgatar 1 presente | `Presente` | — | 1 | 3 Gemas | ~5 min |

- **Soma de recompensas do pool:** 3+3+3+4+3+7+4+3 = **30 gemas equivalentes**.
  Média por diária sorteada = 3,75 → **4 diárias ≈ 15 gemas/dia**.
- **Por que 15 e não 30:** 15 gemas ≈ 1,5 h da renda de referência (8–12 gemas/h) e é obtido em
  ~20 min de jogo. Acima disso a diária vira salário e o jogador só loga para coletar.
- **`d_raro_3` paga `dano_15` (7 g)** porque é a mais cara: só ~35% dos cristais são Raro+ e o
  jogador precisa de extrator compatível. É também a diária que empurra o upgrade de Gear.
- **`d_pocao_1` devolve `vel_15` (4 g)** mesmo sendo a mais fácil: exige que o jogador **tenha**
  uma poção, então o net é zero para quem compra e "aprendizado grátis" para quem nunca usou boost.
- **`d_vend_1000` é o gargalo na Zona 1** (5 fragmentos/cristal → 200 cristais). Aceito de propósito:
  é 1 entre 8, aparece em ~50% dos dias e o jogador pode simplesmente não resgatar; nas Zonas 2 e 3
  (45 e 380 de base) a missão vira rotina. Não reduzir o alvo — o contrato já publica 1.000.

### 2.2 Sorteio, reset e ciclo de vida

```text
dia      = os.time() // 86400                 -- dia UTC inteiro
rng      = Random.new(dia)                     -- semente = dia: TODOS os servidores sorteiam igual
sorteio  = embaralhar(copia do pool de 8, rng)[1..4]
```

1. **Determinístico por dia:** a semente é o número do dia, então dois servidores (ou um servidor
   reiniciado) sorteiam a **mesma** lista. Nada de "re-sortear até gostar".
2. **Reset diário:** ao carregar o perfil ou no primeiro evento do dia, se `Missoes.Diarias.Dia ~= dia`,
   zera `Missoes.Diarias.Progresso` e `Missoes.Diarias.Resgatadas`, grava `Dia = dia` e sorteia as 4 novas em `Missoes.Diarias.Ids`. Não existe job de meia-noite.
3. **Contadores diários** (`Missoes.Diarias.Progresso`) são zerados no mesmo momento. Progresso da diária =
   `Missoes.Diarias.Progresso[campo]`; progresso da principal = `Missoes.Progresso[campo]` de vida (ouro acumulado em `OuroGanho`). Nunca misturar as duas fontes.
4. **Virada de dia com missão pendente:** missão do dia anterior não pode ser resgatada depois do
   reset — `ResgatarDiaria` valida `Dia == dia` e devolve `EXPIRADA` sem pagar.
5. **Recompensa de poção** entra em `BoostInventory[id]` com `qtd <= 99` (`DataSchema.md`). Inventário
   cheio (99) → resgate bloqueado com aviso, **não** converte para gemas (evita farm de gemas).
6. **Recompensa de gema** passa por `SanitizeNumber` e é creditada uma única vez (idempotência).

## 3. Tipos técnicos — o que cada enum significa

| Tipo | Evento que incrementa | Parâmetro | Onde conta |
|---|---|---|---|
| `OuroGanho` | ouro creditado (venda, meteoro, presente, admin **não**) | — | `OuroGanho` |
| `Nivel` | mudança de `Dados.Nivel` | — | `Dados.Nivel` |
| `ZonaLiberada` | barreira do portal vencida | `zona` (2 ou 3) | `Missoes.Progresso.ZonaLiberada[zona]` |
| `AbrirOvo` | abertura de ovo **daquele tipo** | `ovo` (`Pedra`/`Cristalino`/`Cósmico`) | `Missoes.Progresso.OvosAbertos[ovo]` |
| `AbrirOvoTotal` | abertura de **qualquer** ovo | — | soma de `Missoes.Progresso.OvosAbertos` |
| `Fusao` | fusão concluída (3 → 1) | — | `Missoes.Progresso.Fusoes` |
| `Rebirths` | rebirth concluído | — | `Dados.Rebirths` |
| `Extrair` | cristal quebrado | `zona` opcional | `Missoes.Progresso.CristaisQuebrados[zona]` |
| `Vender` | fragmentos vendidos (soma, não contagem de vendas) | — | `Missoes.Progresso.FragmentosVendidos` |
| `CristalRaro` | quebra com raridade ≥ Raro | — | `Missoes.Progresso.CristaisRaros` |
| `Pocao` | boost ativado e aceito | — | `Missoes.Progresso.PocoesAtivadas` |
| `Presente` | presente coletado | — | `Missoes.Progresso.PresentesColetados` |

**Principal vs diária:** os contadores de vida ficam em `Missoes.Progresso[campo]`; as diárias leem a
cópia zerada no reset em `Missoes.Diarias.Progresso[campo]` (mesma chave, estrutura separada).

**`AbrirOvo` vs `AbrirOvoTotal`:** o primeiro é filtrado por tipo (Cap. 1 e Cap. 3), o segundo soma
todos (diária `d_ovo_5`). Sem essa distinção, a diária "abrir 5 ovos" seria impossível na Zona 1
antes de o jogador ter 5 × 100 de ouro.

## 4. Pendências de código (para `03-scripter-core` / `04-scripter-gameplay`)

1. **`DataSchema` v3** — novos campos: `Missoes = { Capitulo, Resgatadas, Progresso, Diarias = { Dia, Ids, Progresso, Resgatadas } }`
   e `OuroGanho` (ouro acumulado de vida, tabelas do §3).
   `normalizar()` cria os defaults e descarta chaves fora da whitelist de ids.
2. **`GameLoop.md` §Eventos** hoje diz "3 diárias: extrair 30, vender 1.000, chocar 2 ovos". Este doc
   substitui por **pool de 8 / 4 por dia** com reset UTC. Requer aprovação do orquestrador para
   editar o contrato.
3. **Remotes** — `Remotes.Missao.Resgatar` com `(id)`, resposta `OK | SEM_PROGRESSO | JA_RESGATADA |
   EXPIRADA | INVENTARIO_CHEIO`. Cliente nunca envia quantidade nem recompensa.
4. **HUD** (`07-designer-hud`) — barra `progresso/alvo` + selo `5 Gemas`; aba de capítulo com
   `0/5 … 5/5` e motivo do bloqueio (`Faltam 2 missões do Cap. 1` / `Libere o Núcleo Abissal`).

## 5. Critérios de aceite (verificáveis)

- [ ] Existem exatamente **15** missões principais (5 por capítulo) e **8** no pool diário.
- [ ] Toda missão principal paga **5 Gemas**; nenhuma paga ouro.
- [ ] Cap. 1 abre no primeiro login; Cap. 2 exige `5/5 do Cap. 1` **e** Zona 2; Cap. 3 exige `5/5 do
      Cap. 2` **e** Zona 3 — as duas condições em AND, com motivo exibido na UI.
- [ ] `ResgatarMissao` duas vezes seguidas paga **uma** vez e devolve `JA_RESGATADA`.
- [ ] Gastar ouro **não** reduz `OuroGanho`; Rebirth **não** reduz `OuroGanho` nem apaga resgates.
- [ ] As 4 diárias do dia são idênticas em dois servidores abertos no mesmo dia UTC.
- [ ] Missão diária de ontem não pode ser resgatada hoje (`EXPIRADA`).
- [ ] Nenhum remoto aceita valor de recompensa vindo do cliente.

## 6. Como testar (QA — 3 verificações)

1. **Bloqueio em cadeia:** conta nova → abrir aba Missões: Cap. 1 `0/5`, Caps. 2 e 3 `BLOQUEADO`.
   Resgatar as 5 do Cap. 1 sem liberar a Zona 2 → Cap. 2 continua bloqueado com o motivo "Libere o
   Vale Esmeralda". Entrar na Zona 2 → Cap. 2 passa a `0/5`. (Esperado: `[TESTE OK]`)
2. **Idempotência e saldo:** com progresso válido, disparar o resgate 3× em 1 s → `Gemas` sobe
   exatamente **5** e o log mostra 1 `OK` + 2 `JA_RESGATADA`.
3. **Virada de dia:** forçar `Dia = dia - 1` no perfil e tentar resgatar → `EXPIRADA`, `Gemas`
   inalterado; no próximo load o perfil já vem com 4 diárias novas e progresso zerado.
