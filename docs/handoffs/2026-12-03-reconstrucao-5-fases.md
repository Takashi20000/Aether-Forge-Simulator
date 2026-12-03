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
4. HUD com identidade arcana + Juice Engine (frenesi, mochila cheia, forja explosiva, hatch, marcos).
5. Auditoria final, 4 capturas e `git push`.

## Pendências conhecidas

- `stylua --check` reprovou `src/shared/MonetizationConfig.luau:114` (fim de arquivo) após o commit
  `7912a43`; a correção foi delegada e precisa ser revalidada com `tools/ci/lint.ps1`.
- O `verify.ps1` completo não roda dentro dos subagentes (allowlist só cobre `tools/ci/*`); `lint.ps1`
  e `types.ps1` cobrem os gates que usamos.
