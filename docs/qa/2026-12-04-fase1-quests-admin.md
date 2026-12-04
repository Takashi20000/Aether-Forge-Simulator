# QA — Fase 1 (quests, admin, zonas, VIP, meteoro) — 2026-12-04

Agente: `08-revisor-qa` · Rodada 2 · Studio em Edit ao fim · Place `109182943303424` (não publicado)

## Rodada 1 (histórico, 2026-12-04)

Gates 2/5: selene 0 errors/2 warnings (`AdminService:56`, `GameServer:1508`), stylua diff (QuestService/QuestConfig/AdminService/Hud), luau-lsp 4 erros (Hud 2742 `Text`; GameServer 2251/2254/2256 `number?`), rojo ok. Play: `AetherTeste` devolvia `nil` em tudo; jogador sem `leaderstats`; `BigNum 1e33→999N`.

## Rodada 2

### 1. Gates (`tools/ci/format.ps1` + `verify.ps1`) — **5/5**

| Gate | Status |
|---|---|
| rojo sourcemap | OK |
| selene | OK (0 errors / 0 warnings / 0 parse) |
| stylua | OK (sem diff) |
| luau-lsp | OK (0/0, baseline 0) |
| rojo build | OK (`build.rbxlx`) |

`format.ps1` sem saída, exit 0.

### 2. Play (4 s)

- **Sem erro de módulo.** Avisos conhecidos: `ContentId 203785492` ×6, plugin Assistant.
- Jogador `Tugossauro`: **`leaderstats` vazio, 0 attributes**; `AetherTeste` responde mas **devolve `nil`** em `seed`, `zonas`, `estado`, `adminCheck`, `vipEstado`, `liberarZona`, `missoes`.

### 3. Causa medida: place do Studio está fora de sincronia com `src/`

- `ServerScriptService.Server.GameServer` em execução: **95.813 bytes, 2.826 linhas**, `markerLoop=false` — **não contém** o boot `for _, j in ipairs(Players:GetPlayers())` que existe em `src/server/GameServer.luau:2421-2424`.
- Em **Edit** o mesmo script também não tem o loop (`GetPlayers()` só em `2311`, o do admin) — logo o DataModel do Studio é anterior às correções (a).
- Porém `ReplicatedStorage.Shared.math.BigNum` em Edit já responde `1e33→1Dc` (correção (c) chegou): **sync parcial**.
- **Duplicatas de módulo** em `ServerScriptService.Server.core`: `QuestService` ×2 e `AdminService` ×2 (mesmo caminho) — artefato de sync do Rojo.
- `workspace.AetherForge` e `Cristais` existem (WorldBuilder rodou); `AetherTeste` existe (GameServer rodou, versão antiga).

### 4. Resultados

| ID | Teste | Status | Medido |
|---|---|---|---|
| T1 | `adminCheck` 186553542/890676801/1 + Lista | BLOQUEADO | `Admin=nil OP=nil ListaN=-1` (hook sem dados) |
| T2 | zonas / liberarZona(2) / respawn / idempotência / (3) | BLOQUEADO | `zonas` nil |
| T3 | Subtítulos portais 1/2 = "ÁREA LIBERADA" | BLOQUEADO | não executado (sem Play válido) |
| T4 | VIP: HasVIP + colisão + prompt sem passe | BLOQUEADO | `vipEstado` nil, 0 attributes |
| T5 | Meteoro "Você recebeu …" sem "distribuídas" | BLOQUEADO | hook exige dados |
| T6 | Missões: reset/seed/resgate/Cap.2/Cap.3/diária/`Dia` | BLOQUEADO | `missoes` nil |
| T7 | BigNum 999/1000/12500/1250000/1e33 | OK (repo/Edit) | `999 / 1K / 12,5K / 1,25M / 1Dc` |
| T8 | Grep de inglês em `src/` | OK | 0 ocorrências (`Missions/Gold/Claim/Locked/Purchase/Reward/Settings/"Level "`) |
| T9 | HUD repouso (PlayerList/Hotbar) | BLOQUEADO | não executado |

### 5. Veredito da rodada 2

**BLOQUEADO (Play).** Código do repositório estava correto (**gates 5/5**, `BigNum` OK), mas o place executava o `GameServer` antigo e nenhum hook de QA respondia.

## Rodada 3 — tentativa de reconciliação (marcador `Sync Rojo`)

Após o 04 inserir `-- Sync Rojo: 2026-12-04 Fase 1 (boot GetPlayers + admin)` na linha 2 e esperar 3 s:

| Medida | Repo (`src/`) | Studio (Edit) |
|---|---|---|
| Marcador na linha 2 | **sim** (`GameServer.luau:2`) | **NÃO** (`string.find` = false) |
| Total de linhas | **2.839** (última: `return true`) | **2.840** (versão diferente) |
| `bootLoop` (`nunca disparam PlayerAdded`) | presente (2421-2424) | ausente na rodada 2; arquivo continua divergente |
| `Server.core` filhos | — | 6: `RebirthService`, `BoostService`, **`QuestService` ×2**, **`AdminService` ×2`** (mesmos caminhos completos `ServerScriptService.Server.core.{QuestService,AdminService}`) |

O número esperado de ">2.900 linhas" não corresponde ao arquivo real (repo tem 2.839). O Studio não reconciliou o `GameServer` (sem marcador) e as **duplicatas continuam**. Play **não iniciado** nesta rodada, conforme a instrução de parada; Studio permanece em **Edit**.

### Veredito final

**BLOQUEADO.** Repo: gates **5/5** (rodada 2), `BigNum` 1e33→`1Dc`, T8 sem strings em inglês. Studio: `GameServer` sem o marcador de sync e módulos duplicados em `Server.core` → T1–T6 e T9 **não validáveis**. O operador precisa **reconectar o plugin Rojo** (ou reabrir o place a partir de `build.rbxlx`), apagar as cópias duplicadas de `QuestService`/`AdminService` e então rodar a rodada 4.

## Rodada 4 — `tools/ci/rojo_resync.ps1`

- Saída: `ROJO_SERVE=ONLINE` / `ROJO_OK: aguarde o plugin do Studio reconectar (Connect) e rode o Gate 1.`
- Após 5 s, em Edit: `GameServer` = **2.840 linhas**, **`marker=false`** (marcador `Sync Rojo: 2026-12-04 Fase 1` ausente); `Server.core` continua com **6** filhos — `QuestService` ×2 e `AdminService` ×2 (caminhos completos repetidos `ServerScriptService.Server.core.{QuestService,AdminService}`).
- `BigNum` em Edit: `1e33→1Dc` (repo/partial sync OK).
- Play **não iniciado** (parada obrigatória). Studio permanece em **Edit**.

### Veredito da rodada 4

**BLOQUEADO — precisa de Connect manual no plugin Rojo.**

## Rodada 5 — plugin reconectado, sync confirmado

**Sync (Edit):** `ServerScriptService.Server.GameServer` = **2.840 linhas**, **linha 2 = `-- Sync Rojo: 2026-12-04 Fase 1 (boot GetPlayers + admin)`**, boot loop presente (`nunca disparam PlayerAdded`). *Observação:* os "marker=false" das rodadas 3/4 foram **falso-negativo** deste revisor (`string.find` interpretou `-` de `2026-12-04` como quantificador de padrão).

**Duplicatas (persistem):** `Server.core` com 6 filhos — `QuestService` ×2 (9.527 b cada) e `AdminService` ×2 (14.527 b cada), mesmos caminhos `Server.core.*`. Não destruídas: a heurística não distinguiu antiga/nova (as duas `QuestService` sem o padrão antigo; as duas `AdminService` **com** `local lista: { number } = {}`, ou seja, AdminService do Studio ainda é pré-fix do selene — funcional).

**Play (5 s):** sem erro de módulo. `leaderstats`: `Ouro=5100, Fragmentos=0, Nivel=1, Gemas=487`; attrs `HasVIP=true`; `seed` → `true`.

| ID | Teste | Status | Medido |
|---|---|---|---|
| T1 | adminCheck 186553542/890676801/1 + Lista | **OK** | `Admin=true OP=true` · `Admin=true OP=false` · `false/false`; `ListaN=2` (chamador é admin; handler devolve `{}` para não-admin) |
| T2 | zonas → liberarZona(2) → respawn → idempotente → (3) | **OK** | inicial `[1]=true,2/3=nil`; pós-respawn `2=true`; idempotente `2=true,3=false`; `3=true` |
| T3 | Placas "ÁREA LIBERADA" portais 1 e 2 | **FALHOU** | 17 `Subtitulo` em `Estacoes`, **só 1** = `"ÁREA LIBERADA"`; caminho `BarreiraPortal_i.VeioPortal_i...` **não existe** (AUSENTE nos dois) |
| T4 | VIP: HasVIP + colisão + prompt forçado | **OK** | `HasVIP=true, Colisao=false, Passe=true`; forçado: print `[QA] PromptGamePassPurchase VIP 2110536284`, `QA_VIPPrompt=true`, `QA_VIPNotify=true` |
| T5 | Meteoro "Você recebeu …" | **FALHOU** | `InvokeServer("meteoro")` → `nil` (2×): `meteorAtual` inexistente, hook não spawna; anúncio vazio |
| T6 | Missões Cap.1→Cap.2, diárias | **OK** | `cap1_ouro`: Gemas `487→492` (+5), repetição `492→492`; demais 4 resgatadas (`Resgatada=true`); **Cap2 `Liberado=true`**, **Cap3 `false`**; diárias `n=4`, `Dia=20791`; resgate `diaria_ouro` aceito (estava 2500/5000; gemas não medidas) |
| T7 | BigNum | **OK** | `999 / 1K / 12,5K / 1,25M / 1Dc` (Edit) |
| T8 | Grep de inglês em `src/` | **OK** | 0 ocorrências |
| T9 | HUD repouso | **FALHOU** | 57 GuiObjects visíveis (visibilidade efetiva), **2 infratores**: `PlayerList:Fundo`, `Hotbar:Fundo` |

Gates: **5/5** (rodada 2: selene 0/0 · stylua ok · luau-lsp 0/0 · rojo sourcemap ok · rojo build ok). Única mudança posterior em `src/` é o comentário da linha 2 do `GameServer`.

### Veredito da rodada 5

**REPROVADO.** Sync e dados OK (T1, T2, T4, T6, T7, T8 passam), mas **T3** (só 1 das 2 placas de portal vira "ÁREA LIBERADA"; o caminho do laudo não existe), **T5** (nenhum meteoro ativo — hook devolve `nil` e não há anúncio) e **T9** (2 fundos invadem PlayerList/Hotbar). Pendências de housekeeping: duplicatas `QuestService`/`AdminService` em `Server.core` e `AdminService` do Studio pré-fix do selene. Studio deixado em **Edit**.

## Limpeza de duplicatas + diagnóstico do T9 (pós-rodada 5)

**Duplicatas (Edit):** antes **6** filhos em `Server.core` — `QuestService` ×2 (9.527 b, ambas com `Diarias`) e `AdminService` ×2 (14.527 b, ambas com `table.clone` **e** `local lista: { number } = {}`). As duas cópias de cada nome eram **idênticas** (`igual=true`): destruída uma de cada → **4** filhos (`RebirthService`, `BoostService`, `QuestService`, `AdminService`, 1 cada). Correção do laudo anterior: o `AdminService` do Studio **tem** `table.clone` (o padrão antigo aparece em outro trecho) — não é pré-fix.

**Boot pós-limpeza (Play):** `zonas[1]=true`, `adminCheck(186553542).Admin=true` → `require` OK, nenhum erro de módulo.

**T9 — os "2 infratores" eram 1 único objeto contado nas duas faixas:**

```
Players.Tugossauro.PlayerGui.OvoModal.Fundo
pos=(0,-58) size=(1351,694)  parent=OvoModal  (PlayerGui, UI nossa)
pl=true hb=true
```

- **Não é** PlayerList/Hotbar nativa do Roblox (nenhum nativo apareceu entre os infratores; o objeto vive em `PlayerGui`).
- É o **modal de revelação de ovo**: `src/client/gameplay/EggHatchController.luau:145` (`gui.Name = "OvoModal"`), que fica **visível no repouso** e com fundo maior que a viewport (1.351 px de largura, topo em y=-58), invadindo matematicamente as duas faixas.
- **Ação para o 07:** fechar/ocultar `OvoModal` quando não há revelação em curso e limitar o fundo ao viewport (usar `UDim2.fromScale(1,1)` em vez de tamanho fixo). A regra da auditoria **não** deve ignorá-lo: é UI nossa.

**Veredito:** T9 permanece **FALHOU** (1 infrator real, nosso, com arquivo/linha acima). T3 e T5 seguem abertos. Studio deixado em **Edit**.

## Fechamento da Fase 1 (T3 / T5 / T9)

**T3 — OK (2/2).** Após `liberarZona(2)` e `liberarZona(3)`:

```
Workspace.AetherForge.Estacoes.BarreiraPortal_1.VeioPortal1.Etiqueta.Frame.Subtitulo = "ÁREA LIBERADA"
Workspace.AetherForge.Estacoes.BarreiraPortal_2.VeioPortal2.Etiqueta.Frame.Subtitulo = "ÁREA LIBERADA"
```

17 `Subtitulo` em `Estacoes`; **2** com "ÁREA LIBERADA" (só os portais) — estações intactas. Caminho real usa `VeioPortal1`/`VeioPortal2` (não `VeioPortal_i`).

**T9 — OK (0 infratores), com correção da regra de auditoria.** `OvoModal` é uma **ScreenGui com `Enabled = false`**; a regra anterior não checava `LayerCollector.Enabled` e contava `OvoModal.Fundo` (1.351×694) como infrator. Com herança de `Visible` **e** `Enabled`: 57 GuiObjects visíveis, **0 infratores** PlayerList/Hotbar. O `Fundo` ainda é `UDim2.fromScale(1,1)` (a correção "1×1 em (0,0)" não está no código do Studio) — irrelevante porque a ScreenGui nasce desabilitada; sugestão de registrar `Enabled` na MATRIZ.

**T5 — FALHOU (sync parcial).** `AetherTeste.meteoro` chamado 6× devolveu `nil` sempre; sem anúncio. O handler **em execução** é o antigo (`danificarMeteoro(jogador,1)` sem `spawnMeteor`), embora `spawnMeteor` exista no módulo e o **repo** tenha o handler novo em `GameServer.luau:2589-2597` (`if not meteorAtual then spawnMeteor(...) end`). Mesmo sintoma de sync parcial das rodadas 3–4: o place não recebeu esse trecho.

### Veredito da Fase 1

**REPROVADO** por **T5** (meteoro não cria/entrega recompensa no place atual). **T1, T2, T3, T4, T6, T7, T8, T9 OK**; gates **5/5**. Falta apenas reconciliar o `GameServer` no Studio (trecho do handler `meteoro`) e repetir **só o T5**; depois a Fase 1 pode ser aprovada. Studio deixado em **Edit**.

## T5 — tentativa de fechamento (2026-12-04, pós-correção)

Em **Edit**, `ServerScriptService.Server.GameServer`: **96.256 b / 2.840 linhas**; `spawnMeteor` **presente**, `danificarMeteoro` **presente**, mas o gancho continua o antigo e **não mudou após esperar 10 s**:

```lua
elseif acao == "meteoro" then
    -- Gancho de teste: aplica um golpe e devolve o HP restante.
    danificarMeteoro(jogador, 1)
    local m = meteorAtual
    return if m then m:GetAttribute("HP") else nil
```

- `string.find(src, "garante um meteoro ativo")` → **false** (repo tem em `GameServer.luau:2590`).
- `danificarMeteoro` começa com `local m = meteorAtual; if not m then return end` → com `meteorAtual = nil` devolve `nil` sem criar nada.
- Play **não repetido**: o comportamento é determinístico (hook sem `spawnMeteor` ⇒ `nil`, sem anúncio). Rodada anterior já mediu `nil` em 6 chamadas.

**Veredito final da Fase 1:** **REPROVADO / BLOQUEADO no T5 — “GameServer sem sync”**. O operador precisa reconectar o Rojo até o trecho `if not meteorAtual then spawnMeteor(...) end` aparecer no Studio; depois basta repetir o T5 (esperado HP 2900 → 0 e anúncio “Você recebeu … Ouro/Gemas/XP/Fragmentos”, sem “distribuídas”). Todos os demais itens (T1–T4, T6–T9) estão **OK** e os gates **5/5**.

### T5 — última tentativa (handler com `task.wait`)

Verificação em **Edit**, imediata e após esperar **10 s**:

| Medida | Valor |
|---|---|
| `GameServer.Source` | **96.256 b / 2.840 linhas** (idêntico à rodada anterior) |
| `Config.Meteoro.Alerta or 3` | **ausente** (false nas duas leituras) |
| `AetherTeste.meteoro` | ainda `danificarMeteoro(jogador, 1)` + `return if m then … else nil` |

O place **não recebeu** nenhuma alteração (`#Source` inalterado), logo o `task.wait` pós-`spawnMeteor` também não chegou. **Play não executado** (parada obrigatória por falta de sync).

**Veredito final:** Fase 1 **REPROVADO/BLOQUEADO apenas no T5** — o repo está correto, mas o `GameServer` do Studio continua a versão antiga. Ação do operador: reconectar o Rojo (o marcador de sync já funcionou para outros arquivos; este módulo não reconcilia) ou reabrir o place de `build.rbxlx`; em seguida rodar só o T5. T1–T4 e T6–T9 **OK**, gates **5/5**. Studio em **Edit**.

### Diagnóstico de sync (gates revalidados) após as edições do 06 em `WorldBuilder.luau`/`ModelFactory.luau`: **5/5** — rojo sourcemap OK · **selene 0 errors / 0 warnings / 0 parse errors** · **stylua OK (sem diff)** · **luau-lsp 0/0 (0 erros de tipo)** · **rojo build OK** (`build.rbxlx` gerado). **Não existe parse error algum**, portanto a hipótese de “erro de sintaxe derrubou o sync” está **descartada**: a árvore `src/` está sintática e tipicamente válida e o Rojo conseguiria aplicá-la. A não-reconciliação do `Server.GameServer` no Studio é, portanto, **falha do plugin/conexão** (o Output já registrou `[Rojo-Warn] Disconnected from an error: WebSocket error: 400 … connection forcibly closed`), não do código — o operador deve reconectar o plugin (ou reabrir o place de `build.rbxlx`) e repetir apenas o T5.

## T5 — APROVADO (pós-reconexão, sync confirmado)

Em Edit: `GameServer` **96.502 b / 2.848 linhas** com `Config.Meteoro.Alerta or 3` = **true**; `ReplicatedStorage.Shared.ModelFactory` **90.879 b** com `corBrilho` = **true** → sync OK.

Play (4 s), cliente:

- 1ª chamada `AetherTeste.meteoro` → **HP 2700** (meteoro criado, `spawnMeteor` + espera `Alerta + 0,35 s`, já com 1 golpe aplicado); **10 golpes** → **HP 0**.
- Eventos `AetherNotify` recebidos (ordem): `Anuncio` "☄️ METEORO A CAMINHO! Saia da área de impacto." → `Missoes`/`Nivel` → **`Aviso` "☄️ Meteoro quebrado! Você recebeu: +8K Ouro, +4 Gemas, +800 XP e +400 Fragmentos"** → `Missoes`/`Estado` → `Anuncio` "☄️ O meteoro foi destruído pelos mineradores!".
- **A recompensa pessoal chega como tipo `Aviso`**, não `Anuncio`; o `Anuncio` final é o broadcast global. Contém "Você recebeu" + Ouro/Gemas/XP/Fragmentos e **não** contém "distribuídas".
- `[TESTE OK] T5 meteoro recompensa`.

### VEREDITO FINAL DA FASE 1 — APROVADO

T1 **OK** · T2 **OK** · T3 **OK (2/2)** · T4 **OK** · T5 **OK** · T6 **OK** · T7 **OK** · T8 **OK** · T9 **OK (0 infratores)** · gates **5/5**. Ressalvas registradas para as fases seguintes: (a) a placa usa `VeioPortal1/2` (não `VeioPortal_i`); (b) a recompensa do meteoro é `Aviso` e o `Anuncio` final é o broadcast; (c) auditoria de HUD deve checar `LayerCollector.Enabled` além de `Visible`; (d) `OvoModal.Fundo` continua `UDim2.fromScale(1,1)` (inofensivo com `Enabled=false`); (e) duplicatas de `QuestService`/`AdminService` já removidas (4 módulos em `Server.core`). Studio deixado em **Edit**.
