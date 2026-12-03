# Reconstrução em 5 fases — mapa, física, sistemas e dopamina

> Início: **2026-12-03** · Base: commit `7912a43` · Executor: `01-orquestrador` + fábrica.
> Este arquivo é o registro vivo: cada fase anota o que foi feito, o gate e o que a imagem mostrou.

## Fase 1 — Planta baixa visual `[OK]`

**Desvio consciente:** o pedido original era `tools/gerar_mapa_blueprint.py`, mas **nenhum agente tem
`python` na allowlist de `shell`** (só `powershell ... tools/ci/*` e `git`). Em vez de desenhar à mão,
a planta é gerada **dentro do Studio**, lendo as coordenadas reais de `Workspace.AetherForge` e
desenhando um diagrama top-down num `ScreenGui` com `UIScale`. Isso audita o mapa que existe de fato.

- Script: `docs/handoffs/mapa-blueprint.luau` (LocalScript em `PlayerGui` durante o Play).
- Captura: `shot.ps1 -Nome master_map_blueprint` → `.opencode/screenshots/tour/master_map_blueprint.png`.
- Canvas fixo `1400×800` com `UIScale = min(vp.X/1400, vp.Y/800)`: o `ViewportSize` do Play solo reporta a
  janela inteira, não a área do viewport — sem o canvas a Z3 saía do quadro.

### Resultado da auditoria (160 objetos desenhados)

```text
[PLANTA ERRO] 4 conflito(s) nos corredores
[PLANTA CONFLITO] Casa (0.0, 66.0) r=6.7
[PLANTA CONFLITO] Arvore_1_3 (-1.9, 72.0) r=7.2
[PLANTA CONFLITO] Arvore_2_2 (-18.1, 243.5) r=8.8
[PLANTA CONFLITO] Arvore_3_7 (5.8, 288.2) r=8.0
```

Correções de falso positivo aplicadas no script: `Ponte`, `ArcoPortal`, `Portal*` e `Sapata*` são o
próprio corredor, não conflito; `Obelisco` deixou de ser rotulado como estação.

**Portão 1:** aprovado como instrumento de medição; layout **reprovado** nos 4 pontos acima.
**Ação:** Fase 2A1 move a `Casa` para `lobby + (-54, 0, 44)` e impede vegetação nos corredores.

### Bugs confirmados no código (além dos 4 conflitos)

| Bug | Evidência |
|---|---|
| Tapete de respawn | `SpawnLocation` com `Transparency 0.25` + `Neon` e 8 `AnelSpawn_*` neon em `lobby + (0, 2, -52)` |
| Ovos agrupados | `(-34, 1, -12)`, `(0, 1, -12)`, `(34, 1, -12)` — os 3 na Zona 1 |
| Casa na ponte | `pos = lobby + Vector3.new(0, 0, 66)` com ponte em `z 90` |

## Fase 2 — Reconstrução espacial `[EM ANDAMENTO]`

Fatiada para não comprimir geometria:

| Rodada | Escopo | Estado |
|---|---|---|
| 2A1 | spawn invisível sem anel, casa fora da ponte, vegetação fora dos corredores | `[OK]` |
| 2A2 | Sala VIP fechada (4 paredes + teto), barreiras de divisa, guarda-corpo e piso de resgate em `y = -55` | `[OK]` + fix do vão das pontes |
| 2A3 | Forja nas Z2/Z3 (+10%/+25%), 1 ovo por zona, requisitos reais no portal (nível+ouro+rebirth) | `[OK]` |
| 2B | pets sem colisão (`CanCollide/CanTouch/CanQuery = false`, `Massless`) | `[OK]` código+gates; visual na Fase 5 |
| 2C | billboards a 1,6 stud do topo + multiplicador efetivo (pet × estágio) | `[OK]` código+gates; visual na Fase 5 |

2B/2C aplicados em `criarPetModelo`: corpo e olhos com `CanCollide/CanTouch/CanQuery = false` + `Massless = true`;
billboard em `corpo.Size.Y/2 + 1.6` e texto `nome [estágio] x<mult>` com `MultiplicadorPet * MultiplicadorEstagio`.
A captura visual do pet (equipar via seed + remote e fotografar) fica na bateria de 4 screenshots da Fase 5,
para não gastar rodadas agora.

**Portão 2 aprovado (`08`):** `[PORTAO2 OK]` corredores `x=0` livres em `z=76/104/256/284`; forjas
`Forja mult=1 (-30,1,14)`, `ForjaZ2 mult=1.1 (0,1,180)`, `ForjaZ3 mult=1.25 (0,1,360)`; ovos
`Pedra (16,2,20)`, `Cristalino (0,2,164)`, `Cosmico (0,2,344)`; `[PLANTA OK]`, 157 objetos.
A imagem confirmou Z1/Z2 e a ponte livre; a Z3 saiu cortada por defeito de escala do próprio
blueprint (`ViewportSize` reporta a janela), já coberto pela auditoria textual. Manter aberto o
aviso não-bloqueante: `rbxassetid://203785492` (asset do place, não vem de `src/`).

### 2A2 — achado crítico (bloqueio da progressão)

O perímetro invisível foi criado como **4 paredes sólidas por ilha**, mas as pontes passam
exatamente pelos lados que dão para a ilha vizinha:

| Parede | z | Ponte que ela corta |
|---|---|---|
| `Perim1_N` | 76 | ponte 1 (73–107) |
| `Perim2_S` | 104 | ponte 1 (73–107) |
| `Perim2_N` | 256 | ponte 2 (253–287) |
| `Perim3_S` | 284 | ponte 2 (253–287) |

Como os portais ficam em `z = 90 / 270` — **depois** dessas paredes — nenhum jogador saía da Zona 1.
**Fix:** os 4 lados com ponte viram dois segmentos de 68 studs com vão central de 14 (`|x| < 7`),
do tamanho da ponte e igual ao vão já existente nas divisas. Os lados sem ponte continuam fechados.
Superfície total da ponte é 12 de largura, então o vão de 14 deixa 1 stud de folga por lado — suficiente
para o humanóide (raio ~2), sem expor o vazio.

### 2A3 — escopo medido no código (antes de executar)

| Item | Estado atual | Precisa virar |
|---|---|---|
| `GameConfig.Zonas` | `Nivel = 1 / 3 / 6` | Z2 `Nivel 5 + Ouro 2500`; Z3 `Nivel 15 + Ouro 50000 + Rebirth 1` |
| `GameConfig.Portais` | `Nivel = 3 / 6` | espelhar 5 / 15 (+ ouro/rebirth) |
| Gating de portal (`GameServer:994`) | só `d.Nivel < req` | checar também `d.Ouro` e `d.Rebirths` |
| Forja | 1 só, em `lobby + (-30,1,14)` | 1 por zona; Z2 +10%, Z3 +25% de venda |
| `vender` (`GameServer:442`) | usa `Estacoes.Forja` fixa e `multOuro` sem bônus de zona | ler atributo `MultiplicadorVenda` da forja acionada |
| Ovos | 3 juntos em `lobby + (±34/0, 1, -12)` | Pedra→Z1, Cristalino→Z2, Cosmico→Z3 (1 por zona) |

**Sequenciamento por dono de arquivo** (nunca dois no mesmo path):

1. `06` — `WorldBuilder.luau`: forja em Z2/Z3 com atributo `MultiplicadorVenda` (1.1/1.25); ovos remapeados por zona.
2. `03` — `GameConfig.luau`: campos `Ouro` e `Rebirth` em `Zonas` + `Portais` (mudança aditiva).
3. `04` — `GameServer.luau`: gating de portal checa nível+ouro+rebirth; `vender` aplica o multiplicador da forja acionada.

2A3 só começa depois de a 2A2 fechar (ambas tocam `WorldBuilder.luau`).

**Posições decididas (2A3a):**
- Forja Z2/Z3 no **centro exato** da zona: o anel de cristais começa em raio 18 e a forja (14×14) alcança os cantos a 9,9 studs — é o único vazio que cabe sem sobrepor cristal. O `06` nomeia `Forja`, `ForjaZ2`, `ForjaZ3` e grava `MultiplicadorVenda = 1.0 / 1.1 / 1.25`.
- **Dependência com o `04`:** como a forja fica no centro, o teleporte do portal (hoje `z.Centro + (0,4,0)`) deve passar a `z.Centro + (16,4,0)` para o jogador não cair sobre a forja.
- Ovos: `Pedra` em `lobby + (16,1,20)`; `Cristalino`/`Cosmico` em `Centro + (0,1,-16)` — pequenos, ficam claros do anel (cristais em raio 18+).
- Portais recebem `OuroRequerido` e `RebirthRequerido` a partir de `Config.Portais[i].Ouro/Rebirth`, e o rótulo passa a listar nível + ouro + rebirth.

## Fases 3–5

### Fase 3 `[OK]` (código + gates; visual no Portão 3)

- **Extrator Etéreo:** segurar a Tool dá **alcance 24**, **+50%** fragmentos (`Config.Extrator.BonusFragmentos`) e
  **+15%** de crítico (`BonusCritico`). Os cristais — inclusive `CristalReal` (VIP) — agora têm ClickDetector e prompt
  em `Config.Extrator.Raio = 24`. Cooldown é o base do gear (0,6 s no tier 1) reduzido pelo combo: desvio consciente
  do "0,6 s fixo".
- **Meteoro:** `AlertaMeteoro` (cilindro vermelho no chão) por 3 s → tween de queda → rocha de **6–8 studs** com
  `ClickDetector` + `ProximityPrompt`. Ao quebrar: fragmentos `BonusFragmentos*Poder*5` (clamp na mochila), gemas,
  chance de pet e **buff x2 por 60 s** (`buffMeteoro`, aplicado em `extrair`). Timeout de 60 s pós-queda.
- **Prompt custom (`07`):** `src/client/ui/CustomPromptController.luau` aplica `Style=Custom` e `RequiresLineOfSight=false`;
  balão `[E]` a `StudsOffsetWorldSpace=(0,3,0)`; reduz a distância a 12 **só** fora de cristais (cristais mantêm 24).
  Desvio: **não** alteramos `CanCollide` de peças — o prompt é GUI sem colisão e mexer nisso quebraria as estações ao andar.
- Gates: selene 0/0, stylua ok, luau-lsp 0/0, rojo build ok.

### Fase 3 — recon medido

- **Extrator:** a Tool é criada em `GameServer:darFerramenta` (~76–114) e o handler é `executarExtracao` (~395–436),
  que hoje usa `Config.Critico.Chance` e `Economy.Multiplicadores`. Falta: raio 24, cooldown 0,6 s explícito,
  +50% fragmentos na Tool e +15% de crítico embutido (não no `Config.Critico` global).
- **Meteoro:** `Config.Meteoro` (~175) tem `Posicao = (0,45,30)` fixa e `Vida = 3000`; `spawnMeteor` (~762) e
  `danificarMeteoro` (~721) já existem. Falta: círculo de alerta de 3 s, queda ao solo, rocha minerável
  de 6–8 studs, 5× fragmentos + gemas e buff 2× por 60 s (hoje dá `Ouro=500, Gemas=2` direto, sem buff).
- **Prompts:** não existe `CustomPromptController`; os prompts são `ProximityPrompt` cru em `WorldBuilder:prompt`.
  Criar `src/client/CustomPromptController.luau` com `ProximityPromptStyle.Custom`, `Attachment` em `Y=3`,
  `CanCollide=false`, `RequiresLineOfSight=false`, `MaxActivationDistance=12`.
### Fase 4 `[OK]` (código + gates; visual no Portão 4)

- **4A identidade (`07`):** hover-in `0.18 / Back / Out`, hover-out `0.16 / Quart / Out`; `aplicarContornos(gui)`
  garante `UIStroke` escuro 2 px `Contextual` em 100% dos textos — inclusive os criados depois (`DescendantAdded`);
  `FileteDourado` de 2 px no topo de painéis/janelas; card de pet mostra `x<MultiplicadorPet × MultiplicadorEstagio>`.
  `estilizar` passou a **reusar** o stroke do contorno para não duplicar o traço.
- **4B juice (`04`):** `Effects.burst(pos, cor)` (40 partículas) na venda com ouro; a eclosão do ovo ganha flash
  Quart 0,5 s antes do pop `Back/Out` 0,45 s.
- **4C HUD (`07`):** botão `FRENESI`; `Beam` dourado `HRP → AetherForge.Estacoes.Forja` por 4 s quando o aviso traz
  "mochila ... cheia"; `Hud.anunciar` virou banner central com entrada Back/Out e auto-ocultar em 3 s (sem duplicar).
- **4D servidor (`04`):** `FRENESI = { Duracao = 15, Multiplicador = 2, Cooldown = 120 }`; `ativarFrenesi` alimenta
  `frenesiAtivo`/`frenesiCooldown`; `extrair` aplica x2 (**x4** somado ao buff do meteoro); handler `"Frenesi"`.
- Gates: selene 0/0, stylua ok, luau-lsp 0/0, rojo build ok.
- Desvios: números do Frenesi ficaram em constantes do `GameServer` (não no `GameConfig`) e estão registrados em
  `docs/contracts/GameLoop.md`; `CanCollide` do mundo intacto (prompt é GUI, sem colisão).

### Fase 5 `[OK]` — aprovada pelo `08`

- Bateria do `08` (Portão 3+4) com place fresco, 6 rodadas; veredito **APROVADO** em
  `docs/qa/2026-12-03-entrega8-final.md`.
- `[TESTE OK]`: `frenesi` (x2/15 s + "Frenesi em recarga"), `extrator-raio` (24 studs), `prompt-e`
  (`AetherPrompt` 190×54 visível), `meteoro-dano` (3000→2700→2400), `meteoro-morte` (HP 0 → destruído →
  "+1375 fragmentos e x2 por 60s"). `[HUD OK]` com janelas fechadas e com `JanelaGear` (`Fechar` em `Y=182`).
- Gates no estado final (`verify.ps1` pelo `04`): rojo sourcemap OK, selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK.
- 4 capturas lidas: `fase5_hud`, `fase5_cristal` (pill `[E]`), `fase5_meteoro` (basalto + lascas + placa 3000/3000),
  `fase5_forja` (placa 240×70 px). Nenhum defeito bloqueante; sobras estéticas no backlog P2 do `PROJECT_STATE`.

#### QA — rodada 1 `[BLOQUEADA]`

Place de Play obsoleto (meteoro ainda em `y=45` fixo, sem `AlertaMeteoro`, `Backpack` vazio): nada foi
validado. Laudo `docs/qa/2026-12-03-reconstrucao-fases3-4.md`.

#### QA — rodada 2 `[REPROVADA]`

Place fresco confirmado (`GameServer` com `FRENESI` e `AlertaMeteoro`). Passaram: `frenesi` (aviso + recarga),
`prompt-custom` (`Style=Custom`, `RequiresLineOfSight=false`), `[HUD OK]` (só o `BtVenderAgora`, isento).
Falharam: **Tool não entregue** (`Backpack` vazio — `darFerramenta` só rodava no `CharacterAdded`, que pode
não disparar quando o personagem já existe no Play solo) e **dano do meteoro** (`3.000 ÷ 25` = 120 golpes).
Correções no `04`: `Backpack` via `FindFirstChildOfClass` + entrega em `task.spawn(WaitForChild("Backpack"))`,
dano `×100`, prompt com `HoldDuration=0` e gancho `AetherTeste("meteoro")`.

#### QA — rodada 3 `[REPROVADA]`

`tool` OK (`<0,2 s`), `recompensa-buff` OK (`+1375 fragmentos e x2 por 60s`), `[HUD OK]` em 1600×793, 4 capturas
`SHOT_OK` em `.opencode/screenshots/tour/fase5_{hud,cristal,meteoro,forja}.png`. Falhou: `meteoro-dano` —
com `Poder 55` (conta semeada) **1 golpe mata** a rocha. As imagens revelaram ainda: pill `[E]` **ausente**,
meteoro como esfera neon amarela, placa `FORJA` cortada, toast de rebirth sobre o painel de nível e valor de
ouro estourando o pill. Laudo `docs/qa/2026-12-03-fase3-rodada3.md`.

#### QA — rodada 4 `[REPROVADA]`

`prompt-e` **OK** (pill 190×54 na tela) e `meteoro-dano` OK. Falharam: `stylua` em `Hud.luau:717`, 2 falsos
positivos de PlayerList (`JanelaPets` invisível) e `meteoro-morte` sem o Aviso de "x2" (leitura tardia do toast).
Laudo `docs/qa/2026-12-03-rodada4.md`.

#### QA — rodada 5 `[REPROVADA]`

`meteoro-morte` leu "+0 fragmentos e x2 por 60s" — a mochila da conta semeada estava cheia (clamp correto, UX ruim).
Gates não auditáveis no agente (binários fora do PATH). Laudo da rodada 5 no handoff de QA.

#### QA — rodada 6 `[APROVADA na mecânica]`

`meteoro-morte` OK com `Fragmentos = 0` semeado (`+1375 fragmentos e x2 por 60s`), `[HUD OK]` fechado e com a
`JanelaGear` aberta (`Fechar` em `Y=182`). Restou só arte. `04` adicionou o Aviso "Mochila cheia! Venda na Forja."
Laudo `docs/qa/2026-12-03-rodada6.md`.

#### QA — veredito final `[APROVADO]`

Arte do meteoro refeita (7–9 studs, lascas de basalto, brasa menor, `Highlight` removido), placa da forja em
240×70 px e 4 capturas recapturadas. Laudo `docs/qa/2026-12-03-entrega8-final.md`.

## Pendências conhecidas

- `stylua --check` está limpo em todo o `src/` no commit da Entrega 8 (a pendência antiga de
  `MonetizationConfig.luau:114` foi resolvida).
- Gates completos só rodam pelo helper: `verify.ps1` injeta `%USERPROFILE%\.rokit\bin` no PATH; chamar os
  binários direto falha nos subagentes. Rode pelo `04`.
- `shot.ps1` funciona em 06/07, mas foi negado ao 08; com a aba **Server** ativa do Studio a captura sai sem HUD.
- Sobras estéticas (P2): placa FORJA vs prompt em câmera baixa, veios de lava no meteoro e banner de zona do mundo
  encostando no painel de nível em câmeras altas.

