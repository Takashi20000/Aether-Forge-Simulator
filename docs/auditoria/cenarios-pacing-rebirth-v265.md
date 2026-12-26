# Cenários de Pacing de Rebirth — v265 (estudo read-only)

> **Data:** 26/12/2026 · **Branch:** `main` (`a7e8c08`) · **Rodada:** fechamento pré-publish v265.
> **Nenhum arquivo de `src/` foi alterado.** Este é um estudo de decisão (Tier B): os diffs propostos só devem ser aplicados em janela futura, com aprovação humana.
> **v264 (`5d2da70`) permanece publicada e congelada** (`universe 10780483876`, `place 109182943303424`); `tools/publicar_roblox.py` não foi executado.
> **Ferramenta reproduzível:** `tools/simular_pacing_rebirth.py` (reusa `tools/simulador_economia_v265.py` + `tools/ler_configs_v265.luau`; sobrescreve fórmulas apenas em memória).

## 1. Resumo executivo

| Cenário | Parâmetros (n = Rebirths atuais; custo de n → n+1) | Casual (12 min/dia, 365 d) | Engajado (37 min/dia, 240 d) | Power (90 min/dia, 180 d) |
|---|---|---|---|---|
| **Baseline** (controle) | `C=2,6`; `b=0,50` (config atual) | **R16** · R10 d22 · R15 d130 | **R21** · R10 d2 · R15 d5 · R20 d78 | **R25** · R10 d1 · R15 d1 · R20 d3 · R25 d159 |
| **Equilibrado** | `C=3,2`; `b=0,50` | **R14** · R10 d33 · R15 nunca | **R17** · R10 d2 · R15 d25 · R20 nunca | **R20** · R10 d1 · R15 d1 · R20 d81 · R25 nunca |
| **Sustentado** | `C=2,0`; `b=0,65` | **R23** · R10 d21 · R15 d40 · R20 d112 | **R29** · R10 d2 · R15 d2 · R20 d5 · R25 d25 | **R30** · R10 d1 · R15 d1 · R20 d1 · R25 d1 · R30 d10 |
| **Híbrido recomendado** | `C=3,0` até n≤10; `C_final=1,8` depois; `b=0,50` | **R17** · R10 d29 · R15 d169 | **R25** · R10 d2 · R15 d7 · R20 d34 · R25 d233 | **R30** · R10 d1 · R15 d1 · R20 d2 · R25 d7 · R30 d91 |

- **Muro do baseline:** com `2,6^n` o requisito cresce muito mais rápido que o bônus linear `1 + n·0,50`. Casual para em R16/R15 d130; Engajado em R21 (R20 só no dia 78); Power em R25 (R25 só no dia 159, R30 nunca). Ao mesmo tempo, o início é rápido (Power faz R10 em 8,4 min ativos e R15 em 18,7 min, ambos no dia 1; Engajado faz R15 no dia 5, Casual no dia 130).
- **Equilibrado (endurecer só `C`):** desacelera R10–R15, mas **piora o muro tardio** (Casual R14, Engajado R17, Power R20; R25/R30 inalcançáveis). Não resolve o problema principal e não deve ser adotado sozinho.
- **Sustentado (baixar `C` e subir `b`):** destrava R20–R30, porém **condensa o início** (Engajado R15 no dia 2; Power R20/R25 no dia 1, R30 no dia 9; Casual R20 no dia 112) e aumenta em +25% o ouro pago pelos 6 Pacotes de Moeda no R10/R30 (`b=0,65`). Risco de consumir conteúdo cedo e de dar mais peso a pacotes.
- **Híbrido recomendado (`C1=3,0` até n=10, `C2=1,8` depois, `b=0,50`):** preserva R1/R3/R5 e o FTUE (R1 idêntico nos três perfis; 18,9 / 10,9 / 2,9 min), desacelera R10–R15 de forma moderada (Casual R10 d29 vs d22, R15 d169 vs d130; Engajado R15 d7 vs d5; Power R15 22,0 vs 18,7 min), destrava o late (Engajado R20 d34 vs d78 e R25 d233; Power R20 d2, R25 d7, R30 d91; Casual R17) e **não altera `b` nem os Pacotes de Moeda**.
- **Recomendação:** registrar o Híbrido como aprovado para a próxima janela de mudança de economia (diffs exatos na Seção 7), **sem aplicar nesta rodada** (código congelado). Não publicar só por causa deste estudo.
- **Vereditos F5:** (a) `VenderAgora` é **conveniência saudável, não bug de paridade**; falta deixar explícito o custo de oportunidade (9,09% na Z2 e 20,00% na Z3 vs vender na forja). (b) Ovos superiores entregam **+32,4% de EV de Ouro** (Pedra→Cósmico) por **100× o preço**; o valor real deles é XP/raridade/coleção (EV de XP +117,5%), não Ouro. (c) Os 6 Pacotes de Moeda são **estritamente monotônicos** em todos os cenários (melhor sempre `moedas_6`), **sem inversões**; o Híbrido mantém os valores atuais, não deixa o progresso grátis obsoleto e evita o aumento de 25% que o Sustentado daria.

## 2. Metodologia, premissas e reprodutibilidade

- **Base:** `tools/simulador_economia_v265.py` (mesmas fórmulas e perfis do relatório F5), com os números reais de `src/shared/` lidos por `tools/ler_configs_v265.luau`. Ticks de 1 s, mineração analítica por EV, eventos (Meteoro a cada 180 s; Éter a partir de 45 s e depois a cada 150 s), semente 265, 1 ovo por vez, pausas de venda/eventos.
- **Perfis (inalterados):**

| Perfil | Sessão | Horizonte | Comportamento modelado |
|---|---|---|---|
| Casual | 12 min/dia | 365 dias (73 h) | Sem passes/códigos/eventos/poções/fusão/runas/missões; só vende com mochila cheia; só compra Ovo de Pedra (política do simulador); 1 giro grátis/dia. |
| Engajado | 37 min/dia | 240 dias (148 h) | Conta gratuita; códigos/presentes; eventos Meteoro+Éter; poções de Ouro/Dano/XP; fusão; runas; missões; 1 giro pago/dia (25 gemas, limiar 100, reserva 12). |
| Power | 90 min/dia | 180 dias (270 h) | Todos os 11 passes; mesmos sistemas do Engajado; poções de XP; 10 giros pagos (220 gemas, limiar 500, reserva 18). |

- **Limitações:** não modela compras de Pacotes de Moeda dentro dos perfis (a análise de pacotes é separada, na Seção 5.3), latência/click manual, morte, colisão, fila de servidor, DataStore real nem negociação; não prevê retenção real. `VenderAgora` não é modelado: o simulador sempre vende com o bônus da forja da zona (`FORJA_MULT`). O objetivo é comparar fórmulas e expor muros.
- **Correção de determinismo (achado):** `S.equipar` desempatava pets de mesmo multiplicador por `pet["nome"].__hash__()` com `sorted(..., reverse=True)`. O hash de string muda por processo (`PYTHONHASHSEED`), então execuções repetidas divergiam (ex.: R10 do Engajado 49,8–52,4 min). A nova ferramenta usa desempate determinístico `(mult_pet × mult_estágio, nome)`. O simulador original não foi editado (comportamento padrão preservado).
- **Efeito no baseline:** Casual ficou idêntico ao relatório salvo (`simulacao-economia-v265.md`). Engajado/Power mudam só por causa do desempate fixo, não por balanceamento:

| Marco | Relatório F5 salvo (run original) | Baseline determinístico deste estudo |
|---|---|---|
| Engajado R10 | d2 · 52,4 min | d2 · 50,7 min |
| Engajado R15 | d6 · 195,9 min | d5 · 178,5 min |
| Engajado R20 | d87 · 3.184,5 min | d78 · 2.882,6 min |
| Power R10 | d1 · 8,1 min | d1 · 8,4 min |
| Power R15 | d1 · 18,9 min | d1 · 18,7 min |
| Power R25 | d166 · 14.893,2 min | d159 · 14.237,8 min |
| Finais (Casual/Engajado/Power) | R16 / R21 / R25 | R16 / R21 / R25 |

- **Reprodução:**
  ```powershell
  $env:PATH = "$env:USERPROFILE\.rokit\bin;$env:PATH"
  python tools/simular_pacing_rebirth.py --listar
  python tools/simular_pacing_rebirth.py --cenarios baseline eq32 sus20_b65 h30_18_m10 --json-out "$env:TEMP\opencode\pacing_tool_v265.json"
  python -m py_compile tools/simular_pacing_rebirth.py
  ```
- **Cenários extras de sensibilidade** (Anexo A) ficam disponíveis em `--cenarios` e não alteram o padrão (que roda os 4 principais).

## 3. Cenários e fórmulas propostas

Custo do próximo Rebirth (`n` = Rebirths atuais; `n=0` é o 1º Rebirth), em Ouro:

```text
custo(n) = min(9e15, floor(OuroBase * C^n))                                  se n <= marco
custo(n) = min(9e15, floor(OuroBase * C^marco * C_final^(n - marco)))        se n >  marco
```

`OuroBase = 10.000`, `Nivel(n) = 10 + 5n` (inalterado), `mult(n) = 1 + n * BonusPorRebirth` (Ouro e XP; inalterado nos 4 cenários exceto `b` no Sustentado). No Híbrido, `n<=10` significa que o custo R10→R11 ainda usa `C=3,0`; a partir de `n=11` (R11→R12) usa `C_final=1,8`. O Híbrido fica **mais caro que o baseline até n=13** e **mais barato de n=14 em diante** (cruzamento em R14→R15).

| Cenário | `C` | `Marco` | `C_final` | `b` | O que muda na config (proposto, NÃO aplicado) |
|---|---|---|---|---|---|
| Baseline | 2,6 | — | — | 0,50 | Nada (controle) |
| Equilibrado | 3,2 | — | — | 0,50 | `CrescimentoCusto = 3.2` |
| Sustentado | 2,0 | — | — | 0,65 | `CrescimentoCusto = 2.0`; `BonusPorRebirth = 0.65` |
| **Híbrido recomendado** | 3,0 | 10 | 1,8 | 0,50 | `CrescimentoCusto = 3.0`; novos `CrescimentoCustoFinal = 1.8` e `MarcoCrescimento = 10`; `b` mantido |

Exemplos de custo por passo (Ouro; `n` = Rebirths atuais):

| Passo (n) | Baseline | Equilibrado | Sustentado | Híbrido |
|---|---|---|---|---|
| 0 (R0→R1) | 10.000 | 10.000 | 10.000 | 10.000 |
| 9 (R9→R10) | 54.295.036 | 351.843.720 | 5.120.000 | 196.830.000 |
| 10 (R10→R11) | 141.167.095 | 1.125.899.906 | 10.240.000 | 590.490.000 |
| 15 (R15→R16) | 16.772.593.422 | 377.789.318.629 | 327.680.000 | 11.157.710.083 |
| 19 (R19→R20) | 766.467.265.200 | 39.614.081.257.132 | 5.242.880.000 | 117.129.177.369 |
| 24 (R24→R25) | 91.066.857.695.372 | teto 9e15 | 167.772.160.000 | 2.213.235.454.235 |
| 29 (R29→R30) | teto 9e15 | teto 9e15 | 5.368.709.120.000 | 41.820.588.907.887 |

> Observação de fonte única: hoje `Economy.CustoRebirth` já lê `Config.Rebirth.CrescimentoCusto`, mas `Economy.RequisitosRebirth` **hardcoda** `10 + n*5` e `10000 * 2.6^n`, e `Economy.RecompensasRebirth` hardcoda `1 + (n+1)*0.50`, `10 + n*5` e `0.50`. Mudar só `GameConfig` faria `CustoRebirth` divergir de `RequisitosRebirth` (usado por `RebirthService`, `GameServer` e `Hud`). Os diffs da Seção 7 corrigem isso junto.

## 4. Resultados

Células: **`dDia · M min`** = dia e minutos ativos acumulados em que o Rebirth R foi concluído; `—` = não alcançado no horizonte do perfil. Dados completos (incluindo R2/R4 etc.) no JSON gerado por `--json-out`.

### 4.1 Baseline — config atual (`C=2,6`; `b=0,50`)

| Perfil | R1 | R3 | R5 | R10 | R15 | R20 | R25 | R30 | Final | Horas ativas |
|---|---|---|---|---|---|---|---|---|---|---|
| Casual | d2 · 18,9 min | d5 · 54,2 min | d8 · 93,3 min | d22 · 260,9 min | d130 · 1.554,1 min | — | — | — | R16 | 73,0 h |
| Engajado | d1 · 10,9 min | d1 · 21,0 min | d1 · 26,0 min | d2 · 50,7 min | d5 · 178,5 min | d78 · 2.882,6 min | — | — | R21 | 148,0 h |
| Power | d1 · 2,9 min | d1 · 4,6 min | d1 · 5,6 min | d1 · 8,4 min | d1 · 18,7 min | d3 · 215,0 min | d159 · 14.237,8 min | — | R25 | 270,0 h |

**Leitura:** o early é rápido (Power R15 em 18,7 min; Engajado R10 em 50,7 min), mas o custo `2,6^n` cria muralha após R10. Casual joga 73 h e não passa de R16; Engajado 148 h e R21; Power 270 h e R25. O R30 não é alcançado por nenhum perfil.

### 4.2 Equilibrado — `C=3,2`; `b=0,50`

| Perfil | R1 | R3 | R5 | R10 | R15 | R20 | R25 | R30 | Final | Horas ativas |
|---|---|---|---|---|---|---|---|---|---|---|
| Casual | d2 · 18,9 min | d5 · 54,4 min | d8 · 93,3 min | d33 · 391,2 min | — | — | — | — | R14 | 73,0 h |
| Engajado | d1 · 10,9 min | d1 · 21,0 min | d1 · 26,5 min | d2 · 62,3 min | d25 · 892,6 min | — | — | — | R17 | 148,0 h |
| Power | d1 · 2,9 min | d1 · 4,6 min | d1 · 5,7 min | d1 · 9,9 min | d1 · 72,0 min | d81 · 7.212,4 min | — | — | R20 | 270,0 h |

**Leitura:** R1/R3/R5 quase não mudam (custos iniciais pequenos), mas R10–R15 atrasam (Power R15 de 18,7 para 72 min; Engajado R15 do dia 5 para o dia 25) e o late fica pior: Casual cai para R14, Engajado para R17, Power para R20. Endurecer a curva inteira não resolve o muro pós-R10.

### 4.3 Sustentado — `C=2,0`; `b=0,65`

| Perfil | R1 | R3 | R5 | R10 | R15 | R20 | R25 | R30 | Final | Horas ativas |
|---|---|---|---|---|---|---|---|---|---|---|
| Casual | d2 · 18,9 min | d5 · 53,6 min | d8 · 92,5 min | d21 · 249,4 min | d40 · 471,6 min | d112 · 1.340,4 min | — | — | R23 | 73,0 h |
| Engajado | d1 · 10,9 min | d1 · 19,6 min | d1 · 25,7 min | d2 · 41,6 min | d2 · 65,2 min | d5 · 155,9 min | d25 · 916,6 min | — | R29 | 148,0 h |
| Power | d1 · 2,9 min | d1 · 4,5 min | d1 · 5,4 min | d1 · 7,2 min | d1 · 9,9 min | d1 · 17,2 min | d1 · 67,2 min | d9 · 755,2 min | R30 | 270,0 h |

**Leitura:** o late é destravado com folga (Casual R23, Engajado R29, Power R30 no dia 9), mas o início colapsa: Engajado R10 em 41,6 min e R15 no dia 2; Power R20/R25 no dia 1 e R30 em 9 dias; Casual R20 no dia 112. O bônus maior também aumenta em 25% o ouro dos Pacotes de Moeda (Seção 5.3).

### 4.4 Híbrido recomendado — `C=3,0` até n=10; `C_final=1,8` depois; `b=0,50`

| Perfil | R1 | R3 | R5 | R10 | R15 | R20 | R25 | R30 | Final | Horas ativas |
|---|---|---|---|---|---|---|---|---|---|---|
| Casual | d2 · 18,9 min | d5 · 54,4 min | d8 · 93,3 min | d29 · 341,9 min | d169 · 2.017,3 min | — | — | — | R17 | 73,0 h |
| Engajado | d1 · 10,9 min | d1 · 21,0 min | d1 · 26,0 min | d2 · 57,2 min | d7 · 233,0 min | d34 · 1.248,6 min | d233 · 8.602,6 min | — | R25 | 148,0 h |
| Power | d1 · 2,9 min | d1 · 4,6 min | d1 · 5,6 min | d1 · 9,5 min | d1 · 22,0 min | d2 · 92,0 min | d7 · 622,7 min | d91 · 8.179,9 min | R30 | 270,0 h |

**Leitura:** R1 é idêntico ao baseline nos três perfis; R3/R5 praticamente idênticos; R10/R15 ficam um pouco mais lentos (Casual R10 d29 vs d22 e R15 d169 vs d130; Engajado R15 d7 vs d5; Power R15 22,0 vs 18,7 min; todos ainda dentro do mesmo dia ou de poucos dias). O late abre: Casual R17 (vs R16), Engajado R20 d34 (vs d78) e R25 d233, Power R20 d2 (vs d3), R25 d7 (vs d159) e R30 d91 (novo). É o único cenário que combina early próximo do baseline com R20–R30 alcançáveis em horizontes reais.

### 4.5 Indicadores finais (perfis gratuitos, sem compra de Pacotes)

| Cenário | Perfil | R final | Ouro em caixa | Ovos (Pedra/Crist./Cósm.) | Fusões | Poções | Roleta (giros / gemas) | Mult. Ouro (economia × passe = venda) |
|---|---|---|---|---|---|---|---|---|
| baseline | Casual | R16 | 31.107.727.281 | 100/0/0 (100) | 0 | 0 | 365 / 0 | x2.234,7 × x1,00 = x2.234,7 |
| baseline | Engajado | R21 | 2.021.117.924.560 | 29/136/523 (688) | 295 | 1.331 | 512 / 6.800 | x35.302,0 × x1,00 = x35.302,0 |
| baseline | Power | R25 | 21.820.020.620.775 | 18/84/1.502 (1.604) | 702 | 3.094 | 420 / 5.280 | x66.719,0 × x3,45 = x230.180,6 |
| eq32 | Casual | R14 | 71.954.996 | 100/0/0 (100) | 0 | 0 | 365 / 0 | x410,8 × x1,00 = x410,8 |
| eq32 | Engajado | R17 | 2.706.073.057.961 | 29/136/535 (700) | 301 | 1.336 | 496 / 6.400 | x29.162,5 × x1,00 = x29.162,5 |
| eq32 | Power | R20 | 78.133.070.230.639 | 18/84/1.498 (1.600) | 700 | 3.115 | 370 / 4.180 | x51.981,7 × x3,45 = x179.337,0 |
| sus20_b65 | Casual | R23 | 8.147.601.526 | 100/0/0 (100) | 0 | 0 | 365 / 0 | x2.633,3 × x1,00 = x2.633,3 |
| sus20_b65 | Engajado | R29 | 3.229.803.360.435 | 29/130/513 (672) | 287 | 1.323 | 574 / 8.350 | x56.636,0 × x1,00 = x56.636,0 |
| sus20_b65 | Power | R30 | 261.929.876.435.255 | 18/76/1.508 (1.602) | 701 | 3.095 | 450 / 5.940 | x101.314,1 × x3,45 = x349.533,6 |
| h30_18_m10 | Casual | R17 | 2.814.360.408 | 100/0/0 (100) | 0 | 0 | 365 / 0 | x1.216,5 × x1,00 = x1.216,5 |
| h30_18_m10 | Engajado | R25 | 109.195.874.418 | 29/136/505 (670) | 286 | 1.326 | 538 / 7.450 | x32.319,0 × x1,00 = x32.319,0 |
| h30_18_m10 | Power | R30 | 101.444.371.128.937 | 18/84/1.486 (1.588) | 694 | 3.097 | 450 / 5.940 | x75.609,8 × x3,45 = x260.853,8 |

> Ouro em caixa não é medida de progresso isolada (cada Rebirth zera o saldo); use R final e marcos. Casual acumula 0 fusões/poções porque o perfil não usa esses sistemas; os ovos de Pedra são a política do simulador para Casual.

## 5. Análise dos três itens do backlog F5

### 5.1 `VenderAgora` sem bônus de forja — conveniência saudável ou bug de paridade?

**Código:** `src/server/GameServer.luau:3475-3481` registra `VenderAgora`; se o jogador tem `MestreForja`, chama `vender(jogador)` sem forja (`forja = nil`). Em `vender` (`GameServer.luau:1604-1640`), `multZona = forja:GetAttribute("MultiplicadorVenda") or 1`; sem forja, `multZona = 1`. As forjas têm `MultiplicadorVenda` 1,00 (Z1), 1,10 (Z2) e 1,25 (Z3) (`WorldBuilder.luau:1962-1979`). O passe empilha ×1,15 (`MestreForja`, `MonetizationConfig.Stack`) e é vendido como `"• Vender Agora no HUD\n• +15% Ouro"` (`Hud.luau:78`).

| Zona | Bônus da forja | Venda na forja com Mestre da Forja | `VenderAgora` com Mestre da Forja | Perda do `VenderAgora` vs forja |
|---|---|---|---|---|
| Z1 | ×1,00 | ×1,15 | ×1,15 | 0,00% |
| Z2 | ×1,10 | ×1,265 | ×1,15 | **−9,09%** |
| Z3 | ×1,25 | ×1,4375 | ×1,15 | **−20,00%** |

**Veredito:** é **conveniência saudável, não bug de paridade**. O bônus da forja é posicional (recompensa por vender no local da zona); o passe já entrega +15% de Ouro e a venda remota. Exigir que `VenderAgora` receba também o bônus da forja da zona eliminaria o motivo de visitar a forja e tornaria o passe estritamente dominante na venda. **Problema real:** a penalidade é silenciosa — a notificação (`GameServer.luau:1638`) só diz `"Vendido: +X ouro"` e a descrição do passe não menciona a perda do bônus de forja. **Recomendação (UI/docs, não aplicada):** manter a fórmula e explicitar o trade-off: (1) `Hud.luau:78` → `"• Vender Agora no HUD (sem bônus da forja)\n• +15% Ouro"`; (2) ao vender sem forja, mensagem/toast com `"sem bônus da forja da zona"` (ex.: `Vendido: +X ouro (sem bônus da forja)`); (3) registrar no GDD/Contrato. Alternativa de paridade (passar a forja da zona no handler ou aplicar `multZona` da zona atual) **não é recomendada** por descaracterizar a forja; se for adotada no futuro, precisa de teste Lune de `OuroVenda` e revisão do passe. O simulador continua modelando venda na forja; este item não muda os cenários de pacing.

### 5.2 Ovos superiores vs anteriores — Ouro/EV

EV calculado com as probabilidades e `Economy.MultiplicadorPet` da config atual (`src/shared/GameConfig.luau`, `Pets` já alinhados à faixa de raridade). "Sorte" = Runa da Sorte (dobra os pesos de raridade não-Comum e renormaliza).

| Ovo | Preço | EV Ouro | EV Ouro com Sorte | EV XP | EV Ouro por 1.000 Ouro gasto | Δ EV Ouro vs anterior | Δ preço vs anterior |
|---|---|---|---|---|---|---|---|
| Pedra | 100 | x1,539 | x1,702 | x1,000 | 15,3900 | — | — |
| Cristalino | 1.000 | x1,936 | x2,187 | x1,326 | 1,9360 | +25,8% | ×10 |
| Cósmico | 10.000 | x2,038 | x2,300 | x2,175 | 0,2039 | +5,3% (vs Cristalino) | ×10 |

- **Pedra → Cósmico:** +32,4% de EV de Ouro (com Sorte: +35,1%) por **100× o preço**; EV de XP +117,5%; EV/1.000 Ouro cai de 15,39 para 0,204 (≈75× pior). O ganho de raridade/XP e o acesso a pets para fusão/coleção são o valor real dos ovos caros; para Ouro puro eles são ineficientes.
- **Compras observadas por cenário** (ovos abertos no total, `Pedra/Cristalino/Cósmico`):

| Cenário | Casual | Engajado | Power |
|---|---|---|---|
| Baseline | 100/0/0 (100) | 29/136/523 (688) | 18/84/1.502 (1.604) |
| Equilibrado | 100/0/0 (100) | 29/136/535 (700) | 18/84/1.498 (1.600) |
| Sustentado | 100/0/0 (100) | 29/130/513 (672) | 18/76/1.508 (1.602) |
| Híbrido | 100/0/0 (100) | 29/136/505 (670) | 18/84/1.486 (1.588) |

- **Leitura por cenário:** as compras de ovos variam pouco entre cenários (diferenças de ~1–2%; Casual compra só Pedra por política do simulador). O preço máximo (10.000) é irrisório frente ao Ouro do jogo tardio (bilhões), então a curva de Rebirth não muda o EV dos ovos. O problema é de **valor relativo por preço** e é ortogonal ao pacing: não há ganho em mexer nos ovos junto com o Híbrido. **Veredito:** manter preços/probabilidades nesta janela; se o objetivo de produto for tornar ovos caros atrativos para Ouro, revisar `Ouro`/faixas de raridade ou preços em rodada própria (Tier B), e comunicar que o valor de Cristalino/Cósmico é XP/raridade/coleção. Nenhuma alteração em `src/`.

### 5.3 Pacotes de Moeda (`Config.PacotesMoeda`) — escala por Rebirth em cada cenário

**Fórmula (`MonetizationConfig.luau:181-197`):** `calcularOuroPacote(pacote, n) = floor(baseOuro * (1 + n * GameConfig.Rebirth.BonusPorRebirth))`, com `n` limitado a `0..MaxRebirths`. Os 6 pacotes seguem `EM BREVE` (`developerProductId = 0`, `ativo = false`) e não foram publicados nem alterados.

**Valores atuais (`b=0,50`) — válidos para Baseline, Equilibrado e Híbrido** (mudar `C` não muda os pacotes):

| Pacote | Base Ouro | Robux (ref.) | Ouro/R$ (R0) | R10 (×6) | R30 (×16) | Ouro/R$ no R30 |
|---|---|---|---|---|---|---|
| moedas_1 — Punhado de Ouro | 5.000 | 29 | 172,41 | 30.000 | 80.000 | 2.758,62 |
| moedas_2 — Bolsa de Ouro | 15.000 | 79 | 189,87 | 90.000 | 240.000 | 3.037,97 |
| moedas_3 — Baú de Ouro | 45.000 | 199 | 226,13 | 270.000 | 720.000 | 3.618,09 |
| moedas_4 — Cofre da Forja | 120.000 | 449 | 267,26 | 720.000 | 1.920.000 | 4.276,17 |
| moedas_5 — Tesouro de Éter | 280.000 | 899 | 311,46 | 1.680.000 | 4.480.000 | 4.983,31 |
| moedas_6 — Fortuna Celestial | 750.000 | 1.999 | 375,19 | 4.500.000 | 12.000.000 | 6.003,00 |

**Sustentado (`b=0,65`) — fatores ×1 (R0), ×7,5 (R10), ×20,5 (R30):**

| Pacote | R0 | R10 | R30 | Ouro/R$ no R10 | Ouro/R$ no R30 |
|---|---|---|---|---|---|
| moedas_1 | 5.000 | 37.500 | 102.500 | 1.293,10 | 3.534,48 |
| moedas_2 | 15.000 | 112.500 | 307.500 | 1.424,05 | 3.892,41 |
| moedas_3 | 45.000 | 337.500 | 922.500 | 1.695,98 | 4.635,68 |
| moedas_4 | 120.000 | 900.000 | 2.460.000 | 2.004,45 | 5.478,84 |
| moedas_5 | 280.000 | 2.100.000 | 5.740.000 | 2.335,93 | 6.384,87 |
| moedas_6 | 750.000 | 5.625.000 | 15.375.000 | 2.813,91 | 7.691,35 |

- **Monotonicidade / inversão:** em todos os cenários, R0/R10/R30, os 6 valores de Ouro/R$ são estritamente crescentes (`172,41 < 189,87 < 226,13 < 267,26 < 311,46 < 375,19`); como o fator `(1 + n·b)` é o mesmo para todos os pacotes em um dado `n`, a ordem nunca se inverte e o melhor valor é sempre `moedas_6` (Fortuna Celestial). Sustentado multiplica todos por 1,25 em R10 e R30 (7,5/6 e 20,5/16), mantendo a ordem.
- **Impacto vs custo do próximo Rebirth** (`moedas_6` no mesmo `n`; `n=29` é o último passo até R30):

| Cenário (`b`) | R0: pacote vs custo R0→R1 | R10: pacote vs custo R10→R11 | R29: pacote vs custo R29→R30 |
|---|---|---|---|
| Baseline (0,50) | 750.000 vs 10.000 (7.500%) | 4.500.000 vs 141.167.095 (3,19%) | 11.625.000 vs 9e15 (≈0%) |
| Equilibrado (0,50) | 750.000 vs 10.000 (7.500%) | 4.500.000 vs 1.125.899.906 (0,40%) | 11.625.000 vs 9e15 (≈0%) |
| Sustentado (0,65) | 750.000 vs 10.000 (7.500%) | 5.625.000 vs 10.240.000 (**54,93%**) | 14.887.500 vs 5.368.709.120.000 (0,00028%) |
| Híbrido (0,50) | 750.000 vs 10.000 (7.500%) | 4.500.000 vs 590.490.000 (0,76%) | 11.625.000 vs 41.820.588.907.887 (0,000028%) |

- **Leitura:** no R0 o `moedas_6` (750 mil) já cobre com folga os custos de Ouro dos 5 primeiros Rebirths (`10.000+26.000+67.600+175.760+456.976 = 736.336`), mas os requisitos de nível (10, 15, 20, 25, 30) continuam limitando — característica **pré-existente e idêntica em todos os cenários**, que merece monitoramento se os pacotes forem ativados. No R10, o Sustentado torna o pacote mais relevante (54,93% do próximo custo), enquanto o Híbrido reduz para 0,76% (mais seguro que o baseline, 3,19%); em R29 todos são irrelevantes diante do custo. **Progresso grátis/Casual não fica obsoleto:** os perfis simulados são 100% gratuitos e, sem comprar pacotes, chegam a R17 (Casual), R25 (Engajado) e R30 (Power) no Híbrido; o bônus de Rebirth `b=0,50` é o mesmo para todos e os pacotes só antecipam Ouro, sem multiplicador exclusivo. No Sustentado o grátis também progride (R23/R29/R30), mas o topo de pacote no R10 fica pesado e o early colapsa; no Equilibrado o grátis para em R14/R17/R20. **Veredito:** manter `b=0,50` (Híbrido) e os 6 pacotes como estão; não é necessário alterar `calcularOuroPacote`. Se um cenário com `b` diferente for aprovado, o helper já lê `Config.Rebirth.BonusPorRebirth` (sem código novo), mas os valores esperados nos testes/relatórios devem mudar. Se um bônus por marco (milestone) for adotado, `calcularOuroPacote` precisaria espelhar o mesmo fator para evitar divergência entre pacotes e `Economy.Multiplicadores`.

## 6. Recomendação, riscos e o que NÃO fazer

**Recomendação:** adotar o **Híbrido** (`C=3,0` até n=10; `C_final=1,8` depois; `b=0,50`) como proposta Tier B para a próxima janela de alteração de economia, **sem aplicar em 26/12/2026**. Ele é o único que mantém R1–R5 e o FTUE, modera R10–R15 e abre R20–R30 sem mexer nos Pacotes de Moeda nem no bônus linear.

**Riscos e mitigação:**
1. **Fonte única de verdade:** `Economy.RequisitosRebirth`/`RecompensasRebirth` têm constantes hardcoded (`10+5n`, `10000*2.6^n`, `0.50`, `10+5n`). Aplicar apenas `GameConfig` quebra a paridade entre `CustoRebirth` (que leria `C=3,0`) e o `RequisitosRebirth` usado pelo servidor/HUD. Os diffs da Seção 7 mudam os quatro pilares juntos; sem eles, não aplicar.
2. **Early mais caro:** o Híbrido é mais caro que o baseline de n=1 a n=13 (ex.: R10→R11 590,5M vs 141,2M; R13→R14 3,44B vs 2,48B) e só fica mais barato a partir de n=14. Monitorar D1/D7/D14 e conclusão de R10/R15; se o early piorar, testar `C=2,9` ou marco 9 (Anexo A) antes de voltar ao baseline.
3. **Saves existentes:** o custo é calculado dinamicamente por `Rebirths` (não há custo persistido); jogadores com n≥11 passam a ver custos futuros menores, jogadores em n≤13 veem custos maiores. Comunicar em patch notes; não há migração de save.
4. **Simulador antigo:** `tools/simulador_economia_v265.py` ainda hardcoda `req_rebirth` (`10000*2.6^n`) e as gemas (`10+5n`). Se a config mudar, o default do simulador ficará desatualizado; atualizar o simulador (ou usar `--cenarios h30_18_m10`) e regenerar `simulacao-economia-v265.md` §4.2. Nesta rodada o simulador original ficou intocado.
5. **UI/HUD:** `Hud.luau` lê `Economy.RequisitosRebirth`/`RecompensasRebirth`; com a fonte única corrigida, os números exibidos acompanham sem mudança de layout. Validar no Play que o card `PRÓXIMO REBIRTH` e o Altar mostram o custo novo e que o jogador entende a curva (sem texto novo obrigatório).
6. **Contratos e docs desatualizados:** `docs/contracts/GameLoop.md` (L10 `Custo rebirth(r) = floor(OuroBase * 2.6^r)`, L33 `floor(25000 * 2.6^n)`, L144–145 requisitos/gemas antigos) e `docs/contracts/RemoteEvents.md` (L18 `Nivel >= 10 + rebirths*5` e `Ouro >= floor(10000*2.6^rebirths)`) ainda descrevem a fórmula antiga; se o Híbrido for aplicado, atualizar os dois contratos e o GDD na mesma janela (não editados nesta rodada).
7. **Não fazer nesta janela:** não mexer em `VenderAgora` (só comunicar o trade-off); não mexer em preços/EV de ovos; não usar milestone sem atualizar `calcularOuroPacote`; não ativar os 6 Pacotes de Moeda (`developerProductId=0`, `ativo=false`) por causa deste estudo; não publicar.

## 7. Diffs propostos (NÃO APLICADOS) — Híbrido v265

> Ilustrativos para revisão humana; **nenhum arquivo de `src/` foi editado**. Aplicar somente após aprovação, em commit próprio com testes.

### 7.1 `src/shared/GameConfig.luau` (bloco `Rebirth`, linhas 269–276)

```diff
 	Rebirth = {
 		Nivel = 10,
+		NivelPorRebirth = 5,
 		OuroBase = 10000,
-		CrescimentoCusto = 2.6,
+		-- Hibrido: ate MarcoCrescimento usa CrescimentoCusto; depois, CrescimentoCustoFinal.
+		CrescimentoCusto = 3.0,
+		CrescimentoCustoFinal = 1.8,
+		MarcoCrescimento = 10,
 		BonusPorRebirth = 0.50,
 		Gemas = 10,
+		GemasPorRebirth = 5,
 		MaxRebirths = 30,
 	},
```

### 7.2 `src/shared/Economy.luau` (linhas 270–308)

```diff
 function Economy.CustoRebirth(rebirths: number): number
 	local n = math.clamp(
 		math.floor(Economy.SanitizeNumber(rebirths, Config.Rebirth.MaxRebirths)),
 		0,
 		Config.Rebirth.MaxRebirths
 	)
-	-- Teto de Ouro do perfil: acima disso o requisito ficaria inalcançável (30º rebirth).
-	return Economy.SanitizeNumber(math.floor(Config.Rebirth.OuroBase * Config.Rebirth.CrescimentoCusto ^ n), 9e15)
+	local marco = math.clamp(
+		math.floor(Economy.SanitizeNumber(Config.Rebirth.MarcoCrescimento, n)),
+		0,
+		Config.Rebirth.MaxRebirths
+	)
+	local c1 = Config.Rebirth.CrescimentoCusto
+	local c2 = Config.Rebirth.CrescimentoCustoFinal
+	local bruto = if n <= marco
+		then Config.Rebirth.OuroBase * c1 ^ n
+		else Config.Rebirth.OuroBase * c1 ^ marco * c2 ^ (n - marco)
+	-- Teto de Ouro do perfil: acima disso o requisito ficaria inalcançável.
+	return Economy.SanitizeNumber(math.floor(bruto), 9e15)
 end

 -- Requisitos do próximo rebirth: nível e ouro crescem com o histórico.
 function Economy.RequisitosRebirth(rebirths: number): { Nivel: number, Ouro: number }
 	-- Sanitiza NaN/infinito/nil e trava no teto antes da exponencial.
 	local n = math.clamp(
 		math.floor(Economy.SanitizeNumber(rebirths, Config.Rebirth.MaxRebirths)),
 		0,
 		Config.Rebirth.MaxRebirths
 	)
 	return {
-		Nivel = 10 + n * 5,
-		-- Clamp no teto persistível: o 30º rebirth exige 1,08e16 bruto, acima do limite do save.
-		Ouro = math.floor(math.min(9e15, 10000 * (2.6 ^ n))),
+		Nivel = Config.Rebirth.Nivel + n * Config.Rebirth.NivelPorRebirth,
+		-- Mesmo custo cobrado/exibido: fonte unica com CustoRebirth.
+		Ouro = Economy.CustoRebirth(n),
 	}
 end

 -- Recompensa após o rebirth: multiplicador resultante, gemas e ganho base.
 function Economy.RecompensasRebirth(rebirths: number): { Mult: number, Gemas: number, Ganho: number }
 	local n = math.clamp(
 		math.floor(Economy.SanitizeNumber(rebirths, Config.Rebirth.MaxRebirths)),
 		0,
 		Config.Rebirth.MaxRebirths
 	)
 	return {
-		Mult = 1 + (n + 1) * 0.50,
-		Gemas = 10 + n * 5,
-		Ganho = 0.50,
+		Mult = 1 + (n + 1) * Config.Rebirth.BonusPorRebirth,
+		Gemas = Config.Rebirth.Gemas + n * Config.Rebirth.GemasPorRebirth,
+		Ganho = Config.Rebirth.BonusPorRebirth,
 	}
 end
```

- `src/shared/MonetizationConfig.luau`: **sem diff** para o Híbrido (o helper já lê `BonusPorRebirth`; `b` permanece 0,50).
- `src/server/core/RebirthService.luau`, `src/server/GameServer.luau` e `src/client/Hud.luau`: **sem diff** — já consomem `Economy.RequisitosRebirth`/`RecompensasRebirth`.

### 7.3 Checklist de testes Lune (executar após aprovação, não agora)

- [ ] `tests/economia.spec.luau`: atualizar `CustoRebirth(1)` de `26000` para `30000` (L124) e manter `CustoRebirth(0) == 10000`. Adicionar casos: `CustoRebirth(10) == 590490000`, `CustoRebirth(11) == 1062882000`, `CustoRebirth(14) == 6198727824`, `CustoRebirth(29) == 41820588907887`, `CustoRebirth(30) == 75277060034197` (todos abaixo do teto), além de NaN/infinito/31 continuarem saneados/clampados. Cobrir `MarcoCrescimento` inválido/nil se o campo for opcional em testes de config.
- [ ] `tests/economia.spec.luau`: invariantes de fonte única `RequisitosRebirth(n).Ouro == CustoRebirth(n)` para `n = 0, 1, 10, 11, 15, 29, 30`, e `RequisitosRebirth(n).Nivel == Config.Rebirth.Nivel + n * Config.Rebirth.NivelPorRebirth`; `RecompensasRebirth(0).Gemas == 10`, `.Mult == 1.5`, `.Ganho == 0.5` continuam iguais.
- [ ] `tests/economia.spec.luau` (pacotes): testes de `calcularOuroPacote` continuam lendo `Config.Rebirth.BonusPorRebirth` dinamicamente; adicionar checagem de `pacote, 10`/`30` para garantir a fórmula atual (sem mudança esperada).
- [ ] `tests/f4-auditoria.spec.luau` e `tests/processreceipt.spec.luau`: rodar; ajustar apenas asserções de custo/valor se aparecerem (não mudam com `b=0,50`; `f4` usa `Rebirth.Executar` e `Config.Rebirth.Gemas`).
- [ ] `lune run tests/run.luau` → todos verdes (baseline atual 92/92; a contagem sobe com os novos testes).
- [ ] `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` → 5/5 (`rojo sourcemap`, `selene`, `stylua`, `luau-lsp`, `rojo build`), sem literal de tipo errado no `--!strict`.
- [ ] Atualizar `tools/simulador_economia_v265.py`/`simulacao-economia-v265.md` §4.2 se a config for realmente alterada (hoje o simulador hardcoda 2.6/0.5); regenerar com o Híbrido.
- [ ] Play manual: card `PRÓXIMO REBIRTH`/Altar exibem o custo novo, `RebirthService` cobra o mesmo valor de `Economy.RequisitosRebirth`, save com R11+ continua carregando e o HUD não quebra.

## Anexo A — Sensibilidade (cenários explorados além dos 4 principais)

Valores em **dia** (minutos ativos no JSON; `—` = não alcançado). Todos usam `Nivel=10+5n` e `b` indicado; `C1→C2/marco` = dois slopes; `ms` = fator de bônus por marco (a cada 5 Rebirths). Estes cenários estão disponíveis em `tools/simular_pacing_rebirth.py --cenarios <nome>`.

| Cenário (nome no tool) | Parâmetros | Casual final (R15) | Engajado final (R15 / R25) | Power final (R15 / R25 / R30) |
|---|---|---|---|---|
| `eq34` | C=3,4; b=0,50 | R13 (—) | R16 (d44 / —) | R19 (d2 / — / —) |
| `sus20b60` | C=2,0; b=0,60 | R22 (d39) | R29 (d2 / d25) | R30 (d1 / d1 / d10) |
| `sus22b65` | C=2,2; b=0,65 | R20 (d45) | R26 (d3 / d114) | R30 (d1 / d4 / d110) |
| `h30_18_m9` | C=3,0; C2=1,8; marco 9; b=0,50 | R18 (d127) | R26 (d5 / d153) | R30 (d1 / d5 / d56) |
| `h32_18_m9` | C=3,2; C2=1,8; marco 9; b=0,50 | R17 (d180) | R25 (d7 / d230) | R30 (d1 / d8 / d98) |
| `h34_18_m9` | C=3,4; C2=1,8; marco 9; b=0,50 | R16 (d254) | R23 (d10 / —) | R30 (d1 / d12 / d167) |
| `h32_18_m10` | C=3,2; C2=1,8; marco 10; b=0,50 | R16 (d252) | R24 (d9 / —) | R30 (d1 / d13 / d172) |
| `h30_17_m10` | C=3,0; C2=1,7; marco 10; b=0,50 | R17 (d155) | R26 (d6 / d134) | R30 (d1 / d4 / d35) |
| `h31_19_m10_ms` | C=2,9; C2=1,9; marco 8; b=0,50; ms(5)×1,25 | R20 (d70) | R27 (d4 / d67) | R30 (d1 / d2 / d24) |
| `m30_ms15e5` | C=3,0; b=0,50; ms(5)×1,5 | R16 (d221) | R20 (d8 / —) | R23 (d1 / — / —) |
| `m28_ms15e5` | C=2,8; b=0,50; ms(5)×1,5 | R17 (d120) | R21 (d5 / —) | R25 (d1 / d177 / —) |
| `h30_18_m14` | C=3,0; C2=1,8; marco 14; b=0,50 | R14 (—) | R21 (d15 / —) | R27 (d1 / d46 / —) |

**Lições da sensibilidade:** (1) endurecer `C1` além de 3,0 (3,2–3,4) reduz o final do Casual (R16–R17) e atrasa Power (R30 d98–d172), sem ganho proporcional no early; (2) baixar `C2` para 1,7 ou usar `marco 8–9` destrava mais o late, mas antecipa R20/R25 do Power para o dia 1–2 e aumenta a complexidade; (3) `b=0,65` com `C=2,2` ainda coloca Power R30 no dia 110, mas mantém Engajado R15 no dia 3 e Casual R20 no dia 277 (inferior ao Híbrido); (4) **bônus por marco (milestone) só com ×1,4–1,6 a cada 5 Rebirths não compensa** o crescimento exponencial — `m30_ms15e5` (C=3,0) e `m28_ms15e5` (C=2,8) ficam perto do baseline/eq28, porque o custo cresce ~2,8^5 ≈ 172× por 5 Rebirths contra ×1,5 de bônus; (5) a variação de nível (`nivel_slope` 10/15) só atrasa o Casual/Engajado e quase não muda Power — descartada.

## Anexo B — Arquivos e rastreabilidade

- Ferramenta nova: `tools/simular_pacing_rebirth.py` (não altera `tools/simular_economia.py` nem `src/`; `python -m py_compile` OK; saída JSON inclui cenários, parâmetros e resultados completos).
- Simulador base: `tools/simulador_economia_v265.py`; configs reais: `tools/ler_configs_v265.luau`; relatório baseline anterior: `docs/auditoria/simulacao-economia-v265.md`.
- Código lido (não editado): `src/shared/GameConfig.luau` (L269–276), `src/shared/Economy.luau` (L176–209, L270–308), `src/shared/MonetizationConfig.luau` (L104–197), `src/server/GameServer.luau` (L1604–1640, L3475–3481), `src/server/WorldBuilder.luau` (L1962–1979), `src/client/Hud.luau` (L74–84, L1984–1985, L7560, L8039–8040).
- Status de publicação: **nada publicado**; v264 `5d2da70` congelada. Este documento não altera o código do jogo.
