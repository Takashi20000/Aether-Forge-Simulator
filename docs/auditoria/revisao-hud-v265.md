# Revisão Visual Completa do HUD — v265 (`feat/mega-refino-v265`)

- **Data:** 26/12/2026
- **Branch:** `feat/mega-refino-v265` (base `0ebe4bb`; `main` = `d9b8f8db958e0faee8cc40d4c947b546576c1066`, ancestral de HEAD, fast-forward limpo)
- **Escopo:** diagnóstico do HUD, correções visuais/responsivas/de faixas, testes Lune dos helpers puros, Play real em 5 viewports, auditoria numérica via `execute_luau`, capturas `*_hudv2.png`, documentação/vault/Crew e gates finais.
- **Travas respeitadas:** v264 (`5d2da70`) permanece publicada/congelada (universe `10780483876`, place `109182943303424`); `tools/publicar_roblox.py` **não executado**; **sem merge na `main`**; `src/client/ClientAnimationController.client.luau` intocado (ADR-003); nenhuma cota SFXMint gasta (`--baixar`/`sfxmint_daily.ps1` não executados; 10 originais CC0 com SHA-256 intactos); `Config.PacotesMoeda`/`MonetizationConfig` mantêm 6 pacotes `EM BREVE` (`developerProductId = 0`, `ativo = false`, ADR-002); `assets/refs-ui/` intocado e fora do commit; nenhum `.env`, chave, URL `/pay/...`, log SFXMint, `assets/sfx/upload/`, `build.rbxlx` ou `sourcemap.json` no commit.
- **Ciclo de HUD/Código:** **ENCERRADO / CONGELADO em `152a40e`** (27/12/2026) — linha do tempo `a7e8c08` (`_hudv2`) → `54662cd` (Híbrido de Rebirth) → `152a40e` (`_hudv3`); `src/` e `tests/` congelados, v265 não publicada.

## 1. Metodologia

- `tools/analisar_print.py` **não foi usado** (sem chave de API externa no `.env`). A auditoria combinou:
  1. **Leitura direta dos PNGs** (`read` + crops 2×–5× em `.opencode/screenshots/diagnostico/`, removidos ao final);
  2. **Auditoria numérica via `execute_luau`** no Play real: `AbsolutePosition`, `AbsoluteSize`, `TextBounds`, `TextFits`, `TextSize`/`TextScaled`, escala real pós-`UIScale`, projeções `WorldToViewportPoint` e teste AABB dos pares críticos;
  3. **Testes Lune** dos helpers puros (`HudLayout.luau`).
- **Builds testados:** `build.rbxlx` regenerado por `tools/ci/verify.ps1` a cada lote; a rodada teve 6 builds de Play (build #6 = final). As capturas desktop/admin/meteoro/banner-prompt vieram dos builds #3–#4; os ajustes dos builds #5–#6 são no-op nesses estados (prompt desktop não sofre nudge, `guiaEmBaixo=false`, chips vazios). As capturas 844×390 (idle) e 667×375 (banner) e tablet 1024×768 foram refeitas nos builds #5/#6 após as correções de nudge/faixas.
- **Viewports reais medidos** (Device Simulator reduz 1 px em relação à resolução nominal):

| Viewport nominal | ViewportSize real | GuiSize (sem inset) | Inset | `EscalaGlobal` | `touch` | `UIScale` topo |
|---|---|---|---|---|---|---|
| Desktop Studio (janela 1280×720, device `default`) | 1096×452 | 1096×394 | (0, 58) | 0.68 | false | 1.08 |
| 1280×720 (`QA_1280x720`) | 1279×718 | 1279×660 | (0, 58) | 0.859 | false | 1.08 |
| 1024×768 tablet (`QA_1024x768`) | 1024×748 | 1024×690 | (0, 58) | 0.7496 | true | — (medido por `AbsoluteSize`) |
| 844×390 (`QA_844x390`) | 843×370 | 843×312 | (0, 58) | 0.68 | true | 1.08 |
| 667×375 (`QA_667x375`) | 666×355 | 666×297 | (0, 58) | 0.68 | true | 1.08 |

## 2. Diagnóstico inicial (o que estava errado e por quê)

### 2.1 Hierarquia visual e identidade

- **Direção de arte:** simulador estilizado de alta leitura — bordas escuras, `UICorner`, gradientes quentes (dourado/laranja) para ações e superfícies escuras translúcidas para leitura; texto branco em negrito com contorno preto nítido em números, botões e badges.
- **CTAs primários:** `Pets`, `Loja`, `Diário`, `Poções`, `Roleta da Sorte` (botões maiores, 2 linhas de grade; `Roleta da Sorte` ocupa 2 colunas). **Secundários:** `Presentes`, `Códigos`, `Tempo`, `Runas`, `Config`, `Vender Agora` (linha compacta).
- **Problemas encontrados:**
  - Emojis nos rótulos dos CTAs (`Pets`, `Loja`, `Diário`, `Poções`, `Roleta da Sorte`) poluíam a leitura e ocupavam largura em telas pequenas;
  - Mini-botões secundários e o card `PRÓXIMO REBIRTH` tinham contraste baixo e peso visual quase igual ao dos primários;
  - `Vender Agora` não se destacava quando a mochila estava cheia (risco de perda de ritmo);
  - Cluster direito sem grade consistente (larguras/alturas e badges heterogêneos);
  - Centro da tela recebia `COMBO`, popups de dano e textos 3D do Meteoro competindo com a Barra Topo/Guia;
  - `GUIA` e o prompt `[E] Abrir Códigos` ficavam próximos no mesmo corredor visual.

### 2.2 Tamanho físico real pós-`UIScale`

- `EscalaGlobal` é um `UIScale` filho direto do `ScreenGui AetherHud`: **0.68** em desktop `default`, 844×390 e 667×375; **0.7496** no tablet 1024×768; **0.859** em 1280×720. O `BarraTopo` ainda aplica um segundo `UIScale` de **1.08**.
- Logo, um literal de 12 px em `src/client` (piso garantido pelo `auditar_projeto.py`: **0 literais < 12 px**) renderiza **≈ 8,2 px físicos** a 0.68 (12 × 0.68), **≈ 9,0 px** no tablet e **≈ 10,3 px** em 1280×720. O problema não era o literal, e sim textos que **não cabiam** na caixa depois da escala e quebravam/cortavam.
- Casos críticos medidos antes da correção: `Dica` de Pets ~8 px no 844×390; pílulas do topo cortadas em 667×375 (`Ouro:`, `Gemas:`, `Rebirth` sem valor, quebra em 2 linhas); `Guardião de…` truncado no card de pet; `Comum…` perdendo as estrelas; mini-botões com `TextBounds` maior que o retângulo.
- **Achado técnico (ver §3.7):** `TextScaled=true` força `TextWrapped=true` no Roblox atual; auto-fit com wrap quebra textos de várias palavras; `TextWrapped=false` depois de `TextScaled=true` **desliga** o scale. A solução foi um ajuste determinístico de linha única com `TextService:GetTextSize`.

### 2.3 Faixas, `ZIndex`/`DisplayOrder` e colisões

- **Faixa superior (topo → baixo):** `BarraTopo` (5.4..78.8 px físicos); `Anuncio` (banner de evento, logo abaixo do topo e desviado do prompt `[E]`); `ChipsBuffs` (buffs ativos); `GuiaObjetivo` (no topo em telas largas; preso ao rodapé acima da mochila em touch/pequeno); `AlertaPopup` (toast central em faixa própria, abaixo da pilha).
- **Faixa inferior:** `GuiaObjetivo` (modo touch) → `BarraMochilaHUD` → hotbar nativa/controles touch (joystick esquerdo, pulo direito), sem sobreposição.
- **Prompt `[E]`:** `BillboardGui` no mundo com `MaxDistance=40`, reposicionado por nudge contra a `BarraTopo` (desce até folga 4 px) e contra a faixa inferior (`GuiaObjetivo`/`BarraMochilaHUD`, sobe se necessário).
- **Popups de dano/Combo/`QUEBROU!`:** `Effects.popup3d` agora nasce em 7 studs e sobe até 13 studs (acima da `BarraCristal`, que fica em 4.4 studs); `COMBO xN` de tela (`AetherFx`) foi para Y 0.58 (canto/topo-central, acima do GUIA); `BarraTopo.Combo` mostra `COMBO xN` no canto superior direito.
- **`BillboardGui` 3D:** `Etiqueta` do Meteoro (`AlwaysOnTop=true`, `MaxDistance=42`, 236×62) com `StudsOffsetWorldSpace` calculado acima do topo da rocha (+1.6 studd além da altura, ~7.8–9.2 studs) para nunca ser coberta pelo personagem; `BarraCristal` 3D em 4.4 studs; `Patente` (`Nv.X - Aprendiz`) é billboard pré-existente sobre o HRP (`GameServer.luau` ~3696) e pode aparecer atrás de labels 3D conforme a câmera — nota de design, não é bug do HUD.
- **Modais:** `BarraTopo` e a Backpack nativa (`StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)`) ficam ocultas enquanto `algumModalAberto()` e são restauradas ao fechar (X/Escape) ou respawnar.

### 2.4 Problemas dos prints anteriores — antes × depois

| # | Problema (prints anteriores `*_v265mega.png` / rodada) | Causa | Correção | Depois |
|---|---|---|---|---|
| 1 | Contraste fraco nos mini-botões e no card `PRÓXIMO REBIRTH` em 844×390/667×375 | Superfícies e bordas com pouco contraste; pesos visuais iguais | `UiTheme` com bordas escuras/gradientes e hierarquia primário×secundário; card Rebirth compacto e contrastado | Aprovado nos prints 844/667 |
| 2 | Banner `METEORO A CAMINHO!` cruzava `[E] Abrir Códigos` no 667×375 | Banner central rígido em 420 design (~286 px) e sem desvio do prompt | `HudLayout.distribuirTopo` desvia do prompt + `HudLayout.larguraBanner` encurta entre `Lateral` e `Botoes` (667: 194 px físicos, 2 linhas centralizadas); texto `TextXAlignment=Center` | Banner y 124.4..148.5, prompt 82.9..114.9, folga 9.5 px, 10.5 px até `Botoes` |
| 3 | Popup `COMBO`/`QUEBROU!` cruzava a barra de HP no desktop | `popup3d` nascia em 7 studs (abaixo/na altura da `BarraCristal` 4.4) e `COMBO` de tela em Y 0.24 | `popup3d` 7→13 studs (0.9 s), `COMBO` de tela em Y 0.58, `flutuante` 0.42→0.31, `BarraTopo.Combo` no topo direito | Print `desktop_mineracao_combo_hp_hudv2.png` aprovado; `QUEBROU!` sobe acima da barra do cristal |
| 4 | Label 3D `METEORO ETÉREO 3000 / 3000` encoberto pelo personagem | Offset baixo e câmera de frente para a rocha | Offset calculado acima do topo da rocha (+1.6 studs; `AlwaysOnTop=true`) + enquadramento de câmera no QA | Label em relY 119.2..181.2, 40 px abaixo da `BarraTopo` (78.8), sem oclusão |
| 5 | `Dica` de Pets ~8 px no 844×390 e `Guardião de…` truncado no 667×375 | Auto-fit com wrap quebrando/cortando + piso de fonte 8 em cards | `ajustarLinhaUnica` determinístico (cards de pet, topo, botões) + layout de detalhe completo/compacto e cards legíveis (7–13 design) | `Guardião de Magma`, `Comum ★☆☆☆☆`, `Épico ★★★★☆` completos; `Dica` visível em 844 |
| 6 | Última linha de `Admin > Eventos/Meteoro` e `Admin > Teleporte` sob a barra de ação | `ScrollingFrame` sem padding inferior / `AutomaticCanvasSize` incompleto | `Conteudo.Size=(1,-28,1,-222)`, `PaddingBottom=18`, `AutomaticCanvasSize=Y`, botões com `ajustarLinhaUnica` | `Linha_6` y 217.3..250.0 e `Linha_31` y 217.1..249.8; `BarraAcao` top 275.7; page bottom 262.1 |
| 7 | `Runas`/`Config` pós-`0ebe4bb` no mobile | Textos longos e `ChipSaldo` disputando espaço | Copy da Runa de Velocidade vinda de `Config.Runas.Velocidade.Bonus` (25%) + `VersaoExibicao`; `SaldoChip` com 3 colunas | `mobile_844x390_runas_hudv2.png` e `mobile_844x390_config_hudv2.png` aprovados |
| 8 | Centro da tela poluído no HUD ocioso | `COMBO`/labels/popups centralizados e prompt alto | Faixas dedicadas, stack superior, popup de tela em Y 0.58, prompt com nudge | `desktop_hud_idle_hudv2.png` com centro limpo |
| 9 | *(Regressão descoberta na rodada)* pílulas do topo e `Roleta da Sorte` cortadas em 667/844 | `TextWrapped=false` após `TextScaled=true` desligou o scale; auto-fit com wrap quebrava | `ajustarLinhaUnica` + `reajustarTextosTopo` (chamado em `aplicarLayoutResponsivo` e `Hud.atualizar`) | Pílulas `Ouro: 54K`, `Gemas: 80`, `x3`, `Rebirth 0`, `Nv.…`, `XP …` completas; `Roleta da Sorte` em 1 linha |
| 10 | *(Regressão descoberta na rodada)* prompt `[E]` sobrepondo a base da `BarraTopo` em 844/667 | Sinal invertido em `ajustarContraTopo`: `pixelsPorStud = base.Y - umStudAbaixo.Y` era negativo → return precoce | `pixelsPorStud = umStudAbaixo.Y - base.Y` (positivo) + nudge contra a faixa inferior | 844: prompt 82.9..114.9 (folga 4.1 px do topo 78.8); 667: 82.9..114.9 |
| 11 | *(Regressão descoberta na rodada)* banner em 667 parcialmente atrás do cluster direito | Largura fixa 420 design | `HudLayout.larguraBanner` + bloco em `aplicarLayoutResponsivo` (folga 10, clamp 220..420 design) | 667: 193.8 px físicos, x 236.1..429.9, 10.5 px livre de `Botoes` (440.4) |
| 12 | *(Descoberto na rodada)* toast de alerta invadindo guia/mochila em 667 com banner | `distribuirTopo` não conhecia a faixa inferior | Supressão de `ChipsBuffs` vazios/em conflito (`chipsSuprimido`), supressão temporária do guia quando o toast invade (`guiaAcimaDaMochila` + `colide`), `Hud.aviso` e loop 5 Hz re-executam `posicionarPilhaTopo` | 667 com banner+alerta: toast 159.8..191.1, guia oculto, mochila 209.9..226.2 (folga 18.8 px) |

### 2.5 `Config.Versao` × `Config.VersaoExibicao`

- `src/shared/GameConfig.luau:5` mantém `Versao = "2.5.5"` — **não é lido em runtime** em `src/`, `tests/` nem `tools/` (apenas `docs/`/vault citam o valor histórico).
- `src/shared/GameConfig.luau:7` define `VersaoExibicao = "Aether Forge · v265 (pré-publish)"`, que é o **único exibido no HUD** (`JanelaConfig`, `Hud.luau` ~6255), confirmado em Play no modal Config (`Versao` abs 353.6×13.6, `TextFits=true`).
- **Recomendação:** manter `VersaoExibicao` como fonte da UI; em ciclo futuro, alinhar `Versao` ao esquema real ou removê-la para não induzir a leitura de duas verdades.

## 3. Implementação

### 3.1 Tokens/estilo centralizado (`src/client/UiTheme.luau`)

- Cores, fontes, bordas e helpers de botão centralizados; `animacoesAtivas()` = `Preferencias.Particulas ~= false and Preferencias.Feedback ~= false` (não há toggle `EfeitosReduzidos`; efeitos reduzidos = Partículas ou Feedback desligados).
- `garantirPulso`/`pulsoUnico`: o Roblox aplica **só uma `UIScale` por `GuiObject`** — o helper reutiliza `Pulso` **ou** `EscalaToque`; micro-interações de hover/press/tap com `TweenService` cancelam o tween anterior e são ignoradas durante pulso; pulsos só em CTAs acionáveis.
- `microInteracao` com `MouseEnter`/`MouseLeave`/`InputBegan`/`InputEnded` (press/tap) e retorno suave; `TweenService` com cancelamento de tweens concorrentes; com efeitos reduzidos, feedback apenas de estado (sem pulso/scale).

### 3.2 `BarraTopo` e `BarraMochilaHUD` (`src/client/Hud.luau`)

- `BarraTopo` nítida e espaçada: pílulas `Ouro`, `Gemas`, `Multiplicador`, `Rebirth`, `Nível` e barra `XP` com animação suave (tween de `Size` cancelando o anterior) e pulse discreto ao ganhar XP/subir de nível; `Combo` no canto superior direito; `reajustarTextosTopo` recalcula os tamanhos de fonte fixos após qualquer atualização/layout.
- `BarraMochilaHUD` com cor progressiva via `HudLayout.estadoMochila` (normal → atenção ≥75% → alerta ≥90% → cheia 100%); rótulo legível (`Mochila 187/200`) e pulse/destaque sutil em `Vender Agora` quando ≥90% **e** `regraBadge("vender")` é verdadeiro (Mestre da Forja); sem o passe, visual normal.
- `BarraTopo` + Backpack nativa ocultas enquanto `algumModalAberto()` e restauradas ao fechar/respawnar; `Hud.atualizar` reaplica o estado do modal.
- `Combo xN` no topo direito (`topo.Combo`) quando `d.Combo > 1`.

### 3.3 Clusters (`src/client/Hud.luau`, `DiarioPanel.luau`, `SaldoChip.luau`)

- **Direito:** grade de 3 colunas lógicas; primários `Pets`, `Loja`, `Diário`, `Poções` (altura maior), `Roleta da Sorte` (2 colunas, badge `GRÁTIS`); secundários `Presentes`, `Códigos`, `Tempo`, `Config`, `Runas`, `Vender Agora` (linha compacta, contraste reforçado); contadores de resgates em Presentes/Diário quando há prêmios; emojis removidos dos CTAs; `TextWrapped` controlado, tudo em 1 linha.
- **Esquerdo:** `ADM`, linha de buffs ativos (`x3 ouro | x3 XP` com timers quando ativos; container oculto quando vazio), card `PRÓXIMO REBIRTH` compacto/contrastado (`Nv. 3/10 · 54K/10K`), `GUIA` separado do prompt `[E] Abrir Códigos` e respeitando o toggle `Guia` (e oculto quando `promptOvoAtivo`).
- **`SaldoChip`:** 3 colunas (`OURO`, `GEMAS`, `MOCHILA`) atualizadas em tempo real; usa `estadoMochila`; rótulos 9,5 px físicos / valores 12,2 px no desktop.

### 3.4 `src/shared/HudLayout.luau` (novo helper puro) e testes

Funções puras (`--!strict`), sem dependências do Roblox:

- `retangulo`, `colide` (AABB com folga);
- `distribuirTopo` (pilha topo → banner → guia/chips → alerta, desviando do prompt ativo e empurrando por colisão);
- `distribuirRodape` (mochila, guia e aviso acima sem sobrepor);
- `estadoMochila` (razão, nível, cores, pulsar/alerta);
- `regraBadge` (regras de badge/pulso por CTA: `prontos`, `qtd`, `gratis`, `mestreForja`, `ocupacao`);
- `escalaGlobal`, `geometriaTopo`, `textoEfetivo` (tamanho físico pós-`UIScale`);
- `deslocamentoPrompt` (studs para descer o balão `[E]` até abaixo da `BarraTopo`) e `deslocamentoPromptBaixo` (studs para subir até não cobrir guia/mochila);
- `larguraBanner` (encurta o banner entre `Lateral` e `Botoes` sem invadir os clusters);
- `guiaAcimaDaMochila` (posição do guia no modo rodapé).

**Testes:** `tests/hud-layout-v265.spec.luau` com **15 testes** novos (`H.teste`): `colide` (1), `distribuirTopo` (3), `distribuirRodape` (2), `estadoMochila` (1), `regraBadge` (1), `escalaGlobal` (1), `geometriaTopo` (1), `textoEfetivo` (1), `deslocamentoPrompt` (1), `deslocamentoPromptBaixo` (1), `larguraBanner` (1), `guiaAcimaDaMochila` (1). Suíte total: **92/92** (baseline 77 → +15). `tests/harness.luau` e `tests/run.luau` registram a suíte.

### 3.5 Prompts `[E]` e Alertas (`src/client/ui/CustomPromptController.luau`, `AlertPopupController.luau`)

- `CustomPromptController`: ajuste throttle 0.1 s via `RenderStepped` (`ajustarContraTopo`, `pararAjuste`). Primeiro desce se colidir com a `BarraTopo` (folga 4, `minNudge=-14`, máx `alturaOffset+0.3`, até 2 iterações via `deslocamentoPrompt`); depois, se não for ovo, coleta obstáculos visíveis (`GuiaObjetivo`, `BarraMochilaHUD`, checando ancestrais visíveis e `AbsoluteSize.Y > 1`) e sobe via `deslocamentoPromptBaixo(..., 6)`; re-checa o topo. Só grava `StudsOffsetWorldSpace` se a diferença > 0.03. **Fix do sinal** `pixelsPorStud = umStudAbaixo.Y - base.Y`.
- `AlertPopupController`: entrada por baixo (`yAlvo+10` → `yAlvo` em 0.18 s), saída para `yAlvo+8` (0.16 s); se o toast já está no lugar (`jaNoLugar`), só troca o conteúdo com micro tween de `BackgroundTransparency` 0.08→0.04 (0.14 s), sem cruzar a `BarraTopo`. `definirY` mantém clamp 8.
- `Hud.retanguloPromptAtivo` corrigido para o centro real do `BillboardGui` (`w=(larguraPx+12)/escalaGui`, `x=(sp.X-inset.X-guiAbs.X)/escalaGui - w/2`, idem Y).

### 3.6 Faixas móveis (toast × guia × mochila × chips)

- Em `Hud.posicionarPilhaTopo`: `chipsTemConteudo()` verifica `TextLabel` visível com texto; `montarTopo(chipsVisivel)` encapsula `distribuirTopo`; se `guiaEmBaixo` e o alerta (com chips) ultrapassar `mochilaY-4`, `chipsSuprimido=true` e a pilha é recalculada sem chips; `chipsGui.Visible = chipsConteudo and not chipsSuprimido`.
- No rodapé, `guiaRect = guiaAcimaDaMochila(...)`; se o alerta visível colidir (folga 4) com o guia, `guiaSuprimida=true` e `guiaLabel.Visible=false`; quando livre, restaura `atualizarGuiaVisivel()`.
- `Hud.aviso` chama `posicionarPilhaTopo()` antes de mostrar o toast; loop 5 Hz re-executa quando `promptAtivo/bannerAtivo/alertaAtivo` ou transições (`*EraAtivo`).

### 3.7 Achado `TextScaled` × `TextWrapped` e ajuste determinístico

- **Comportamento confirmado em testes no Play:** `TextScaled=true` liga `TextWrapped=true`; o auto-fit então quebra textos multi-palavra em 2 linhas em vez de encolher; setar `TextWrapped=false` **depois** desliga o `TextScaled` (fonte fixa grande vaza a caixa). Foi o que causou o corte de `Guardião de Magma`, `Comum ★☆☆☆☆`, pílulas do topo etc.
- **Solução:** `ajustarLinhaUnica(alvo, texto, fonte, larguraDesign, maximo, minimo)` em `Hud.luau`: `TextScaled=false`, `TextWrapped=false`, remove `UITextSizeConstraint`, mede com `TextService:GetTextSize(texto, maximo, fonte, Vector2.new(10000, 100))` e, se exceder a largura, calcula `math.floor(maximo * largura / medida.X)` com clamp `[minimo, maximo]`.
- Aplicado em: pílulas do topo, `Nivel`, `XpTexto`, `Combo` (via `reajustarTextosTopo` chamado em `aplicarLayoutResponsivo` e `Hud.atualizar`), `cardAcao`, rótulo da Roleta, `botaoLegado`, `btVender`/`piscarVenda`, `btFiltroPets` e cards de pet (nome/selo/multiplicador/quantidade).
- `ajustarTexto` voltou ao original (`TextScaled=true` + `UITextSizeConstraint`); as linhas `TextWrapped=false` adicionadas em `AdminPanel`/`RoletaController` foram removidas; `TextService` adicionado no topo de `Hud.luau`.

### 3.8 Popups e 3D (`src/client/Effects.luau`, `src/server/GameServer.luau`)

- `Effects.popup3d`: `StudsOffset` inicia em 7 e tween até 13 studs (0.9 s) — acima da `BarraCristal` (4.4 studs).
- `Effects.critico`: `COMBO xN` em `UDim2.new(0.5,-150,0.58,0)`, TextSize 26, 0.8 s; `flutuante` Y 0.42→0.31.
- `GameServer.luau`: `Etiqueta` do Meteoro com offset `(0, (chaoY + tamCaixa.Y) - alvoQueda.Position.Y + 1.6, 0)`, `AlwaysOnTop=true`, fundo 0.12; `TextWrapped=true` explícito (2 linhas); `alertarSemExtrator` inalterado funcionalmente (Aviso + `AetherFx Alerta` `Motivo=SemExtrator`).

### 3.9 Demais arquivos

- `DiarioPanel.luau`: textos/linhas com ajuste de linha e contraste;
- `AdminPanel.luau`: padding inferior/CanvasSize, `TextWrapped` removido, `ajustarLinhaUnica` nos botões;
- `RoletaController.luau`: `TextWrapped` removido (scaled pré-existente), pulso `GIRAR GRÁTIS`;
- `SaldoChip.luau`: estado progressivo da mochila;
- `Hud.luau`: `larguraBanner` no layout responsivo, supressão de guia/chips, `Combo` no topo, faixas, textos;
- `tests/harness.luau`, `tests/run.luau`: registro da suíte `hud-layout-v265`.

**Arquivos de código do commit (14):** `src/shared/HudLayout.luau` (novo), `src/client/Hud.luau`, `src/client/UiTheme.luau`, `src/client/Effects.luau`, `src/client/ui/AlertPopupController.luau`, `src/client/ui/CustomPromptController.luau`, `src/client/ui/DiarioPanel.luau`, `src/client/ui/SaldoChip.luau`, `src/client/gameplay/AdminPanel.luau`, `src/client/gameplay/RoletaController.luau`, `src/server/GameServer.luau`, `tests/hud-layout-v265.spec.luau` (novo), `tests/harness.luau`, `tests/run.luau`.

## 4. Auditoria numérica final (build #6)

Unidades em px físicos de tela (AbsolutePosition/AbsoluteSize). Fórmula de tamanho físico: `TextSize × EscalaGlobal × UIScale do ancestral`.

### 4.1 Desktop Studio `default` (vp 1096×452, gui 1096×394, esc 0.68, touch=false)

- `BarraTopo` (367.9, 5.4) 359.0×73.4 → bottom 78.8. Labels todos `TextFits=true`: `OuroTop` "Ouro: 54K" ts14; `GemasTop` "Gemas: 80" ts14; `MultTop` "x3" ts14; `RebirthTop` "Rebirth 0" ts14; `Nivel` "Nv.3 - Minerador" ts14; `XpTexto` "XP 56 / 519" ts12; `Combo` "COMBO x2" ts15.
- Prompt `[E] Abrir Códigos` centro (539.7, 183.9 c/ inset) → relY 125.9; pill 107.9..143.9 (offset base, sem nudge) — livre da `BarraTopo` (78.8).
- `Botoes` (863.7, 275.8) 216.6×111.4: `BtPets/BtLoja/BtMissoes` 69.8×33.0; `BtPocoes` 69.8×33.0; `BtRoleta` (937.2, 308.9) 143.2×33.0 ("Roleta da Sorte" ts16, 1 linha); `BtPresentes/BtCodigos/BtTempo` 69.8×19.6; `BtConfig` 69.8×19.6; `BtRunas` 69.8×19.6; `BtVenderAgora` (936.2, 366.1) 71.8×20.1 (ts16, `TextFits=true`).
- `Lateral` (8.2, 119.7) 162.8×85.3; `BtAdmin` (8.2, 84.3) 49×19; `GuiaObjetivo` (344.0, 289.3) 408×19; `ChipsBuffs` (371.2, 84.3) 353.6×16.3 (vazio); `BarraMochilaHUD` (443.7, 314.7) 208.7×16.7. Guia×mochila: 308.3 → 314.7 (folga 6.4).
- `Anuncio` oculto (405.2, 161.8) 285.6×23.1; `AlertaPopup` oculto.

### 4.2 1280×720 (vp 1279×718, gui 1279×660, esc 0.859, touch=false)

- `BarraTopo` (373.0, 6.9) 532.8×89.4 → bottom 96.3. Labels `TextFits=true`: ts 14/14/14/14/20/15/15 (`OuroTop/GemasTop/MultTop/RebirthTop/Nivel/XpTexto/Combo`).
- `Anuncio` oculto (459.0, 103.1) 360.9×29.2; `ChipsBuffs` vis=false; `AlertaPopup` (476.2, 164.1) 326.6×39.5; `GuiaObjetivo` topo (381.7, 103.1) 515.6×24.1 (guia×alerta: 127.2 → 164.1, sem colisão).
- `BarraMochilaHUD` (510.2, 560.3) 258.6×20.7; `Lateral` (10.3, 147.8) 216.6×113.4; `Botoes` (959.3, 495.0) 304.2×156.4 → dir 1263.5 ≤ 1279, base 651.4 ≤ 660; `BtAdmin` (10.3, 103.1) 61.9×24.1.
- Botões: `Pets/Loja/Diario/Pocoes` 98.0×46.4; `Roleta` 201.1×46.4; `Presentes/Codigos/Tempo` 98.0×27.5; `Config/Runas` 98.0×27.5; `VenderAgora` 98.3×27.6. Todos dentro do viewport.

### 4.3 Tablet 1024×768 (vp 1024×748, gui 1024×690, inset (0,58), touch=true, esc 0.7496)

- `BarraTopo` (278.9, 6.0) 464.8×78.0 → bottom 84.0; labels `TextFits=true`.
- `Anuncio` oculto (354.6, 90.0) 314.8×25.5; `ChipsBuffs` vis=false; `AlertaPopup` (369.6, 143.2) 284.9×34.5; `GuiaObjetivo` rodapé (287.1, 565.6) 449.8×21.0; `BarraMochilaHUD` (395.8, 593.5) 232.3×18.6 (folga 6.9).
- `Lateral` (9.0, 128.9) 188.9×99.0; `Botoes` (773.2, 405.3) 238.8×122.8; `BtAdmin` (9.0, 90.0) 54×21.
- Botões: `Pets/Loja/Diario/Pocoes` 76.9×36.4; `Roleta` 157.9×36.4; `Presentes/Codigos/Tempo` 76.9×21.6; `Config/Runas` 76.9×21.6; `VenderAgora` 80.1×22.5.
- Prompt `[E] Abrir Códigos` pill (450.9, 236.1..556.9, 268.1), off (0.6, 2.65, 0) — livre (topo 84, alerta 143.2..177.7).

### 4.4 Mobile 844×390 (vp 843×370, gui 843×312, inset (0,58), touch=true, esc 0.68)

- `BarraTopo` (281.4, 5.4) 279.1×73.4 → bottom 78.8; labels todos `TextFits=true` (`Ouro: 54K`, `Gemas: 80`, `x3`, `Rebirth 0`, `Nv.3 - Minerador` ts14, `XP …` ts12, `Combo` ts15).
- Prompt `[E] Abrir Códigos` pill (364.4, 82.9..470.4, 114.9), attr 106×32, off final (0.6, 2.013, 0), nudge ≈1.24 studs, **folga 4.1 px** da `BarraTopo`.
- `ChipsBuffs` oculto por estar vazio; `GuiaObjetivo` (217.5, 199.1) 408×19; `BarraMochilaHUD` (336.7, 224.3) 169.5×17.0 → **folga guia×mochila 8.2 px**.
- `AlertaPopup` oculto (292.3, 182.2) 258.4×31.3; `Lateral` (8.2, 118.3) 154.2×80.8; `Botoes` (590.7, 26.4) 240.7×123.8; `BtAdmin` (8.2, 83.0) 49×19.
- Botões: `BtPets` 77.5×36.7; `BtRoleta` 159.1×36.7; `BtVenderAgora` 77.8×21.8 (ts16 fits); secundários ~77.5×21.8; X modal 38.1×38.1 (área de toque confortável).

### 4.5 Mobile 667×375 (vp 666×355, gui 666×297, inset (0,58), touch=true, esc 0.68)

- `BarraTopo` (163.6, 5.4) 264.4×73.4 → bottom 78.8. Labels todos `TextFits=true`: `OuroTop` "Ouro: 54K" ts14; `GemasTop` "Gemas: 80" ts14; `MultTop` "x3" ts14; `RebirthTop` "Rebirth 0" ts14; `Nivel` "Nv.1 - Aprendiz" ts14; `XpTexto` "XP 0 / 100" ts12; `Combo` ts15.
- `Botoes` (440.4, 25.1) 214.0×110.0; `Lateral` (8.2, 106.1) 154.2×80.8; `BtAdmin` (8.2, 81.6) 39.4×15.0.
- **Com banner (sem alerta):** prompt pill (276.1, 82.9..382.1, 114.9), off final (0.6, 1.525, 0) → folga 4.1 do topo; `Anuncio` (236.1, 124.4) 193.8×24.1 → x 236.1..429.9 (10.5 px livre de `Botoes` 440.4; folga 9.5 do prompt); `GuiaObjetivo` (129.0, 184.1) 408×19; `BarraMochilaHUD` (250.8, 209.8) 164.4×16.4 (folga 6.7); `AlertaPopup` oculto.
- **Com banner + toast (`⚠️ Mochila cheia! Venda na Forja.`):** `Anuncio` 124.4..148.5; `AlertaPopup` visível (203.8, 159.8..191.1) 258.4×31.3 (folga 11.3 do banner, 44.9 do prompt); `GuiaObjetivo` oculto por invasão (topo 184.1); `BarraMochilaHUD` (251.3, 209.9) 163.4×16.3 → **folga 18.8 px** do toast; `ChipsBuffs` oculto.
- **Regra de faixas:** sem banner, o toast fica ~154.5..185.8 (chips vazio pula a faixa) sem tocar a mochila (209.8). `guiaAcimaDaMochila` e `chipsSuprimido` cobertos por teste Lune com os números do 667×375.

### 4.6 Pares críticos (AABB) — resultado

| Par | Desktop default | 1280×720 | 1024×768 | 844×390 | 667×375 |
|---|---|---|---|---|---|
| BarraTopo × prompt `[E]` | livre (78.8 < 107.9) | livre | livre (84 < 236.1) | livre (78.8 < 82.9, 4.1 px) | livre (78.8 < 82.9, 4.1 px) |
| BarraTopo × banner | livre | livre | livre | n/a (oculto) | livre (78.8 → banner 124.4) |
| Banner × prompt | n/a | n/a | n/a | n/a | livre (prompt termina em 114.9 → banner 124.4, 9.5 px) |
| Banner × alerta | n/a | n/a | n/a | n/a | livre (148.5 → 159.8, 11.3 px) |
| Alerta × prompt | n/a | n/a | n/a | n/a | livre (114.9 → 159.8) |
| Alerta × mochila | n/a | n/a | n/a | n/a | livre (191.1 → 209.9, 18.8 px) |
| Guia × mochila | livre (6.4 px) | (guia no topo) | livre (6.9 px) | livre (8.2 px) | livre (6.7 px) |
| Cluster direito × topo | livre | livre | livre | livre | livre (banner termina em 429.9 antes de 440.4) |
| Admin última linha × `BarraAcao` | 250.0 → 275.7 (livre) | — | — | — | — |
| Popup 3D × `BarraCristal` | `popup3d` 7→13 studs vs 4.4 | — | — | — | — |

## 5. Relatório visual — prints finais (`_hudv2.png`)

Todos em `.opencode/screenshots/tour/` (pasta gitignored). Capturas em 1280×720 de janela (desktop) ou janela com Device Simulator aplicado ao vivo; leitura visual direta + auditoria `execute_luau`. `Veredito` final: **APROVADO** em todos após as recapturas dos builds #5/#6.

| Arquivo | Viewport | Analisador | Veredito | Antes × depois e achados objetivos |
|---|---|---|---|---|
| `desktop_hud_idle_hudv2.png` | Desktop `default` (vp 1096×452) | `read` + `execute_luau` | **APROVADO** | Antes: centro poluído, contraste fraco nos mini-botões, prompt alto. Depois: `BarraTopo` completa (Ouro 54K/Gemas 80/x3/Rebirth 0, Nv.3 Minerador, XP), cluster direito com `Roleta da Sorte` 1 linha e `Vender Agora` dourado, prompt `[E] Abrir Códigos` abaixo do topo, `GUIA - Mochila cheia: venda na Forja`, `Mochila 187/200` (93,5%) salmão; centro limpo. |
| `desktop_mineracao_combo_hp_hudv2.png` | Desktop `default` | `read` + `execute_luau` | **APROVADO** | Antes: `COMBO`/`QUEBROU!` cruzando a barra de HP. Depois: 3º golpe quebra o cristal Z1_17; `COMBO x2` no topo direito; `QUEBROU! +3 Fragmentos` sobe acima da `BarraCristal`; `XP 18/100`; alerta `Cristal quebrado: +3 fragmentos` na faixa abaixo do topo; `Mochila 190/200` (95%, salmão); `Vender Agora` realçado dourado (MestreForja); popups discretos de dano não cruzam a barra de HP. |
| `desktop_banner_prompt_hudv2.png` *(extra)* | Desktop `default` | `read` + `execute_luau` | **APROVADO** | Banner `METEORO A CAMINHO! Saia da área de impacto.` em relY 82..104, logo abaixo da `BarraTopo` (78.8), e prompt `[E] Abrir Códigos` em 124..156 — zero colisão. |
| `desktop_meteoro_banner_label_hudv2.png` | Desktop `default` | `read` + `execute_luau` | **APROVADO** | Antes: label 3D encoberto pelo personagem. Depois: câmera enquadrada; `METEORO ETÉREO 3000 / 3000` em relY 119.2..181.2 (40 px abaixo da `BarraTopo`), prompt `[E] Minerar Meteoro` 187.6..223.6 (6.4 px do label), personagem visível ao lado; `Patente` 3D é bilhete pré-existente do HRP (nota). Sem extrator: alerta `Equipe seu Extrator na mão para minerar o meteoro!` + `AvisoExtrator` + HP 3000 intacto. |
| `desktop_admin_eventos_bottom_hudv2.png` | Desktop `default` | `read` + `execute_luau` | **APROVADO** | Antes: última linha sob a barra de ação. Depois: `Pagina_eventos` rolada ao fim (`CanvasPosition.y=39.1`), última `Linha_6` y 217.3..250.0, page bottom 262.1, `BarraAcao` top 275.7; `BarraTopo` oculta com modal, X restaura. |
| `desktop_admin_teleporte_bottom_hudv2.png` | Desktop `default` | `read` + `execute_luau` | **APROVADO** | `Pagina_teleporte` rolada ao fim (`CanvasPosition.y=861.9`), 31 linhas, última `Linha_31` y 217.1..249.8, `BarraAcao` 275.7; X restaura `topoVis=true` e Backpack nativa. |
| `mobile_844x390_hud_hudv2.png` | 844×390 (vp 843×370, touch) | `read` + `execute_luau` | **APROVADO** | Antes: prompt sobrepunha a base da `BarraTopo` (~10 px) e pílulas cortadas. Depois (build #5): prompt 82.9..114.9 (folga 4.1), topo completo, cluster direito completo (`Roleta da Sorte` 1 linha + `GRÁTIS`, `Vender Agora` dourado), guia/mochila/joystick/pulo/hotbar sem sobreposição, centro limpo. |
| `mobile_844x390_pets_hudv2.png` | 844×390 | `read` + `execute_luau` | **APROVADO** | Antes: `Guardião de Mag…` cortado, `Comum…` truncado, `Dica` ~8 px. Depois: modal (101.9,12.5) 639.2×287.0; cards completos (`Guardião de Magma`, `Golem de Rocha`, `Cristalito`; raridades com estrelas), `Dica` visível ts14 (9,5 px físicos) em 2 linhas, layout completo; X 38.1×38.1 e `ChipSaldo` OURO 54K/GEMAS 80/MOCHILA 187/200. |
| `mobile_844x390_runas_hudv2.png` | 844×390 | `read` + `execute_luau` | **APROVADO** | Valida `0ebe4bb`: descrição lida de `Config.Runas.Velocidade.Bonus` (25%), `Runa da Sorte` +10%, preços 10/8 gemas, rodapé e X íntegros. |
| `mobile_844x390_config_hudv2.png` | 844×390 | `read` + `execute_luau` | **APROVADO** | 7 toggles (Som da interface, Volume 100%, Números de dano, Tremor de tela, Partículas e efeitos, Auto-feedback, Guia no HUD), `VersaoExibicao = "Aether Forge · v265 (pré-publish)"` `TextFits=true` ts14; X restaura `BarraTopo` e Backpack. |
| `mobile_667x375_hud_banner_hudv2.png` | 667×375 (vp 666×355, touch) | `read` + `execute_luau` | **APROVADO** | Antes: banner cruzando prompt e escondido atrás do cluster; prompt sobre topo; pílulas cortadas. Depois (build #5): topo 163.6..428.0 completo; prompt 82.9..114.9; banner 2 linhas centralizado x 236.1..429.9, y 124.4..148.5; `Botoes` a partir de 440.4; guia 184.1..203.1; mochila 209.8..226.2. Zero colisão. |
| `mobile_667x375_banner_alerta_hudv2.png` *(extra)* | 667×375 | `read` + `execute_luau` | **APROVADO** | Build #6: banner + toast `⚠️ Mochila cheia! Venda na Forja.` (159.8..191.1); guia oculto automaticamente; mochila 209.9..226.2; sem invadir prompt/banner/cluster. |
| `mobile_667x375_pets_hudv2.png` | 667×375 | `read` + `execute_luau` | **APROVADO** | Layout compacto: Janela 73.3,11.9 519.5×273.2; `ChipSaldo` 141.4×23.1; cards com `Guardião de Magma`, `Comum ★☆☆☆☆`, `Épico ★★★★☆` completos; detalhe compacto (Dica oculta, `ABRIR FUSÃO`); rodapé com 3 botões íntegros; X ok. |
| `tablet_1024x768_hud_hudv2.png` | 1024×768 (vp 1024×748, touch) | `read` + `execute_luau` | **APROVADO** | Build #6: `BarraTopo` 464.8×78.0, labels completos; prompt 236.1..268.1; `GuiaObjetivo` no rodapé (565.6) e mochila 593.5 (folga 6.9); cluster direito 238.8×122.8 dentro do viewport; Joystick/pulo/hotbar sem conflito. |

**Cobertura:** 12 prints obrigatórios + 2 extras; todos aprovados após correções e recapturas (nenhum BLOQUEANTE/AJUSTE aberto).

## 6. Regressões funcionais (Play real, build final)

- **Bug 1 (spawn inicial sem reset + respawn):** pós-`pl:LoadCharacter()` o server criou novo personagem em (0,4.6,−0.9), `Backpack` presente; no client `topoVis=true`, `topoY=5.4`, `Nivel="Nv.3 - Minerador"`, Backpack nativa habilitada, `WalkSpeed=20.8`, `PetsTotal=3` sem duplicados; spawn inicial sem reset manteve pets/velocidade/`BarraTopo` (coberto também pelos testes Lune existentes e pelo bugfix `723624e`).
- **Bug 2 (extrator obrigatório no Meteoro):** sem extrator na mão: `Equipe seu Extrator na mão para minerar o meteoro!` + `AvisoExtrator`, HP 3000 intacto, sem recompensa; com `Extrator Enferrujado` equipado e ≤14 studs: dano aplicado, label atualizado, prompt `Minerar Meteoro` visível.
- **Runa de Velocidade:** `estado` antes `WalkSpeed=20.799999`; após `seed {Runas={Velocidade=true}}` → `WalkSpeed=20.8` (inalterado), `PetsTotal=3`, `Nivel=3`; a runa atua só no cooldown de mineração (`Config.Runas.Velocidade.Bonus=0.25`, piso 0.55 s).
- **`Config.VersaoExibicao`:** exibido em `JanelaConfig` (`Aether Forge · v265 (pré-publish)`), com `Versao="2.5.5"` sem uso em runtime.
- **Modais:** abrir Config/Admin/Pets/Runas oculta `BarraTopo` e Backpack (`SetCoreGuiEnabled=false`) e restaura no X e Escape (`topoVis=true`, `coreBackpack=true`). Observação: ao injetar Escape via OS o menu do Roblox pode abrir por cima (artefato da injeção, não do jogo).
- **`SaldoChip` em tempo real:** refletiu seed 77.8K/123/185 imediatamente; `Rotulo` 9,5 px físicos, `Valor` 12,2 px.
- **Mochila progressiva:** 177/200 (88,5%) → atenção (amarelo); 187/200 (93,5%) e 190/200 (95%) → alerta (salmão) + destaque dourado em `Vender Agora`.
- **`ProcessReceipt` inerte:** 6 pacotes `Config.PacotesMoeda`/`MonetizationConfig` com `developerProductId=0`, `ativo=false` (`EM BREVE`, ADR-002); callback devolve `NotProcessedYet` sem persistir (testes Lune da suíte `processreceipt.spec`).
- **Console:** apenas os 2 avisos esperados de DataStore em memória (`[DataManager] ... Progresso mantido em memória`, `[AdminService] ... Whitelist em memória`); sem erros novos de HUD/FX.

## 7. Gates, limpeza e estado final

- **Gates literais (build #6):**
  - `tools/ci/verify.ps1` → `rojo sourcemap OK`, `selene OK` (0 erros/0 warnings), `stylua OK`, `luau-lsp OK (0/0)`, `rojo build OK` → **5/5**, "Todos os gates passaram." (`build.rbxlx` regenerado);
  - `lune run tests/run.luau` → `OK: 92 testes passaram` (15 novos de `HudLayout`);
  - `python tools/auditar_projeto.py` → `RESULTADO: OK (8 verificações)` (`UI tipografia >=12px: 0 literais <12 em src/client`; `Manifesto SFX (10/15)`; `PacotesMoeda 6/0/false`; `0` segredos);
  - `python tools/atualizar_vault.py --check` → `VAULT_OK notas=136 links=1337 tags=50 canvas=4 templates=7 adrs=12 err=31 win=22 orfas=0 json=OK sincronizado=OK`; `--licoes ui` → `6 ERR · 3 WIN` (limite <390 tokens); `--analise-grafo` → `notas=136 links_texto=1337 links_validos=1022 componentes=1`, `Possiveis divergencias de estado: 0`; `--resumo-agente` → 2236 chars/220 palavras (~559 tokens <560); `verificar_handoff.ps1` → `HANDOFF OK`;
  - `git diff` vs `d9b8f8d` de `src/client/ClientAnimationController.client.luau` vazio; `MonetizationConfig.luau` sem diff; `95_Fontes_Brutas`/`.obsidian/graph.json` limpos;
  - SHA-256 dos 10 originais em `assets/sfx/` conferidos (`0` divergências; baseline do log de 26/12).
- **Limpeza:** devices temporários `QA_844x390`, `QA_667x375`, `QA_1024x768`, `QA_1280x720` removidos (`RemoveDeviceAsync` true); Play encerrado via MCP (`Game Stopped`), Studio em **Edit**; 509 `_tmp*` + 34 `_crop*` removidos de `.opencode/screenshots/diagnostico/` e temporários de `C:\Users\w\AppData\Local\Temp\opencode\` limpos.
- **`tools/analisar_print.py`:** não executado (sem API key); inspeção por visão direta + auditoria numérica.
- **Status:** `HUD_V2_NA_BRANCH_NAO_PUBLICADO` — branch `feat/mega-refino-v265` pronta para merge `--ff-only` em `main` após aprovação humana; publish da v265 não executado.

## 8. Rodada `_hudv3` (26–27/12/2026) — Rebirth R0–R30, Resumo 667, Dica de Pets e regressões

Rodada na `main` (base `54662cd`), fechamento pós-Híbrido v265. **Travas mantidas:** v264 (`5d2da70`) permanece publicada e congelada; **v265 não publicada** (`tools/publicar_roblox.py` não executado); `src/client/ClientAnimationController.client.luau` intocado; `Config.VersaoExibicao` mantém `"Aether Forge · v265 (pré-publish)"`; 6 `Config.PacotesMoeda` `EM BREVE` (`developerProductId=0`, `ativo=false`); `AetherForge-SFXMint-Daily` `State=Disabled` (sem cota/upload); 10 originais CC0 em `assets/sfx/` com SHA-256 intactos; `assets/refs-ui/`, `build.rbxlx`, `sourcemap.json`, `.env` e logs fora do commit.

### 8.1 Correções em `src/client/Hud.luau` (build final `03:05:45`)

- **Dica de Pets 844×390 (detalhe):** `ajustarLayoutDetalhePet` (L986) no ramo `h >= 286` passou a encolher o preview de forma proporcional (`alturaVp = clamp(floor(h) − 186, 100, 132)`, `larguraVp = floor(alturaVp × 232/132)`, `xVp` centralizado) e deslocar os rótulos por `yRot = 6 + alturaVp + 2`; `Dica` visível com `TextSize=18` e 60 px de altura (antes 14/32), `Position (0,12,1,−42)`, stroke `(8,10,16)`/transp. `0.25` e atributo `Contorno`. No 844 (escala 0,68) a Dica física ficou em **12,24 px** (antes 9,52 px, +28,6%), `TextFits=true`, 3 linhas, `TextBounds 165×36` em caixa `174,08×40,8`; preview `123,8×70,7`; folgas Status↔Dica 3,5 px e Dica↔`BtFusao` 2,7 px. Layout compacto (`h < 286`, 667×375) inalterado.
- **Rebirth sem hardcode de `0.5`:** `atualizarPlacaRebirth` (L1985) e a comparação do modal Rebirth (L8088–8095) passaram a ler `Config.Rebirth.BonusPorRebirth` (`0.50`) em vez do literal; `1 + r * BonusPorRebirth` (R0 `x1,00 → x1,50`; R10 `x6,00 → x6,50`).
- **Limite de 30 Rebirths no HUD (L8108–8158):** no modal Rebirth, `noLimite = r >= Config.Rebirth.MaxRebirths` → `Falta: Limite de 30 Rebirths atingido`, `BtRebirth` com texto `REBIRTH MÁXIMO` e `Interactable=false` (borda neutra, sem dourado, `estadoBotao` "disabled"); `liberado = okNivel and okOuro and not noLimite`. No card lateral `Retencao` (L7564–7600), `noLimiteRebirth` → título `REBIRTH MÁXIMO`, texto `Limite de 30 atingido`, fill dourado `1,0`. O servidor já rejeitava via `RebirthService.PodeExecutar` (L24–40: `rebirths >= MaxRebirths` → motivo `Nivel`).
- **`ResumoRebirth` sem quebra forçada (L5393–5402):** texto virou `"Zera: nível, ouro e XP. Mantém pets, runas, gemas, rebirths e passes."` (uma linha fonte, `TextWrapped` gera 2 linhas); no 667×375 o `TextBounds` 159×20 cabe na caixa 187,94×27,2 (`TextFits=true`) — antes a quebra manual `\n` gerava 3 linhas e cortava.
- **Divergência do pedido (registrada, não mascarada):** o pedido citava R0 “30K, Nv. 5, +5 Gemas”, mas a config/estado reais mostram `Nível: 5 / 10`, `Ouro: 30K / 10K`, `Atual x1,00 → Após x1,50`, `+10 Gemas · +0,50x permanente` (`Gemas=10` base; `GemasPorRebirth=5` → R1=+15; requisito R1=30.000/15) e `Falta: 5 níveis`. O print `desktop_1280x720_rebirth_r0_hudv3.png` reflete o estado real.

### 8.2 Relatório visual — 6 prints finais (`_hudv3.png`)

Todos em `.opencode/screenshots/tour/` (gitignored), capturados no build final com Play real e leitura visual direta + auditoria numérica via `execute_luau` (`AbsolutePosition`, `AbsoluteSize`, `TextBounds`, `TextFits`, tamanho físico pós-`UIScale` e AABB). `tools/analisar_print.py` não foi executado (sem API key).

| Arquivo | Viewport real | Analisador | Veredito | Achados objetivos |
|---|---|---|---|---|
| `desktop_1280x720_hud_hudv3.png` | Device `hd_720`: 1278×720 (GUI 1278×662) | `read` + `execute_luau` | **APROVADO** | Estado R1, Nv.5, Ouro 30.000; HUD completo legível; card `PRÓXIMO REBIRTH` / `Nv. 5/15 · 30K/30K`; sem cursor/artefato; captura 16:9. |
| `desktop_1280x720_rebirth_r0_hudv3.png` | 1278×720 | `read` + `execute_luau` | **APROVADO** | Modal R0: `ALTAR DE REBIRTH · R0`, `Nível: 5 / 10`, `Ouro: 30K / 10K`, `Atual x1,00 → Após x1,50`, `+10 Gemas · +0,50x permanente`, `Falta: 5 níveis`, `REBIRTH BLOQUEADO`; `ResumoRebirth` `TextFits=true` bounds 310×24 em caixa 318×34 (2 linhas); limpo. |
| `desktop_1280x720_rebirth_r10_hudv3.png` | 1278×720 | `read` + `execute_luau` | **APROVADO** | Modal R10 (Nv.60, Ouro 590.490.000): `ALTAR DE REBIRTH · R10`, `Nível: 60 / 60`, `Ouro: 590M / 590M`, `Atual x6,00 → Após x6,50`, `+60 Gemas · +0,50x permanente`, `REALIZAR REBIRTH`; card lateral `REBIRTH DISPONÍVEL` / `PRONTO! Vá ao Altar`; limpo. |
| `mobile_844x390_hud_hudv3.png` | `QA_844x390`: 843×370 (GUI 843×312, escala 0,68, touch) | `read` + `execute_luau` | **APROVADO** | Estado R1, Nv.5, Ouro 30.000; HUD completo sem sobreposição; card `PRÓXIMO REBIRTH` / `Nv. 5/15 · 30K/30K` com `TextFits=true`; chips de buffs x6 ouro/x4 XP; limpo. |
| `mobile_844x390_pets_dica_hudv3.png` | `QA_844x390`: 843×370 (GUI 843×312, escala 0,68) | `read` + `execute_luau` | **APROVADO** | Pets aberto por clique OS real em `BtPets`; `Detalhe` (542,54; 53,28) 190,4×197,28; Nome y129,4 ts18 `TextFits=true` 50×12; Raridade y145,1 ts13 97×8; Mult y156 ts14 72×9; Status y167,5 ts13 50×8; **Dica y181,2 abs 174,08×40,8 ts18 = 12,24 px físicos**, `TextFits=true` bounds 165×36 (3 linhas), box 174,08×40,8; `BtFusao` y224,70 h20,4 ts8 fits 78×12; Viewport (575,9; 57,4) 123,8×70,7; Fechar (697,6; 16,6) 38,1×38,1; folgas Status↔Dica 3,5 px e Dica↔BtFusão 2,7 px; crop sem cursor; limpo. |
| `mobile_667x375_rebirth_hudv3.png` | `QA_667x375`: 666×355 (GUI 666×297, escala 0,68, touch) | `read` + `execute_luau` | **APROVADO** | R10 pronto; modal (106,56; 42,42) 452,88×212,16; `ALTAR DE REBIRTH · R10` fits 136×13 (box 409,36×19,04, ts20); `Nível: 60 / 60` fits 61×10 (box 182,95×14,96); `Ouro: 590M / 590M` fits 89×10; `Comparacao` fits 186×16 (box 187,94×20,4, ts22); `Bonus` fits 166×11 (box 187,94×16,32, ts17); **`ResumoRebirth` `TextFits=true` bounds 159×20 em caixa 187,94×27,2 (2 linhas completas)**; `Falta` vazio fits; `AvisoRebirth` fits 170×8 (box 425,68×12,24); `BtRebirth` `REALIZAR REBIRTH` `Interactable=true` fits (box 190,4×29,92); sem meteoro ativo (`[MET] 0 0 0`); limpo. |

**Verificação extra R30 (build final, mesmo device 666×375):** seed `{Ouro=75277060034197, Nivel=160, Gemas=80, Fragmentos=45, Rebirths=30}` → `Falta: Limite de 30 Rebirths atingido` (`TextFits=true` 172×10, box 431×15), `BtRebirth = REBIRTH MÁXIMO`, `Interactable=false`, `TextFits=true`; card `REBIRTH MÁXIMO` / `Limite de 30 atingido` fits (119×12). `AetherTeste:InvokeServer("rebirth")` devolveu `30` e o `estado` seguiu `Rebirths=30, Nivel=160, Ouro=75277060034197` (rejeição autoritativa). No 844×390, modal R10: `ResumoRebirth` fits 224×20 (box 239,7×27,2), `BtRebirth` `REALIZAR REBIRTH` legível/`Interactable=true`.

### 8.3 Regressões funcionais (Play real, build final)

- **Bug 1 (spawn inicial sem reset + respawn):** seed `{LimparPets=true, LimparBoosts=true, Passes={PassoVeloz=false}, Pets={p1={Cristalito,Dourado}, p2={Golem de Rocha,Normal}}, PetsEquipados={p1,p2}, Upgrades={Velocidade=5}, Ouro=30000, Nivel=5, Gemas=80, Fragmentos=45, Rebirths=1}` → `estado`: `WalkSpeed=26` (16 + 5×2), `PetsEquipadosIds={p1,p2}` (2), `PetsTotal=2`; `workspace.AetherForge.Pets`: 2 modelos (`Pet_Cristalito_Dourado`, `Pet_Golem de Rocha_Normal`). Após `pl:LoadCharacter()` (Server) e aguardo: `WalkSpeed=26`, equipados 2, pets 2, 2 modelos sem duplicar, `Character=true`, `Humanoid=true`, `Humanoid.WalkSpeed=26`, HUD presente. (Um seed anterior sem `LimparBoosts`/`PassoVeloz=false` mostrou 33,8 = 26×1,3 por boost ativo — não é regressão; limpo no seed seguinte.)
- **Bug 2 (extrator obrigatório no Meteoro):** `Humanoid:UnequipTools()` + Backpack `Extrator Enferrujado` (0 Tools na mão) → `AetherTeste:InvokeServer("meteoro")` retornou HP `3000` (sem dano); `AvisoExtrator` visível com `Equipe o Extrator (slot 1)` (`TextFits=true`, 177×16 em caixa 196×18, seta ⬇, pos 319,5;159,68, 204×17,68) e `AlertaPopup` visível com `⚠️ Equipe seu Extrator na mão para minerar o meteoro!` (`TextFits=true`, 214×20 em caixa 219×27).
- **Console/limpeza:** 137 linhas no console, 0 erros/exceptions (`badCount=0`; só os 2 avisos esperados de DataStore local). `StopSimulationAsync=true`, `RemoveDeviceAsync("QA_844x390")=true`, `RemoveDeviceAsync("QA_667x375")=true`, lista de devices custom restantes 0; Play encerrado (`Game Stopped`), Studio em **Edit**.
- **Gates finais:** `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene OK` 0/0, `stylua OK`, `luau-lsp OK (0/0)`, `rojo build OK`, "Todos os gates passaram."); `lune run tests/run.luau` → `OK: 93 testes passaram`; `python tools/auditar_projeto.py` → `RESULTADO: OK (8 verificações)` (`Manifesto SFX (10/15)`, `PacotesMoeda (EM BREVE): 6 pacotes, IDs 0, ativo=false`, `UI tipografia >=12px: 0 literais <12 em src/client`); `python tools/atualizar_vault.py --check` → `VAULT_OK notas=136 links=1337 tags=50 canvas=4 templates=7 adrs=12 err=31 win=22 orfas=0 json=OK sincronizado=OK`; `--analise-grafo` → `Possiveis divergencias de estado: 0`; `--resumo-agente` <560 tokens; `verificar_handoff.ps1` → `HANDOFF OK`; `git diff --name-only 5d2da70..HEAD -- src/client/ClientAnimationController.client.luau` vazio; SHA-256 dos 10 originais CC0 intactos (0 divergências); `AetherForge-SFXMint-Daily` `State=Disabled`.
- **Commit/push:** commit atômico `feat(hud): validar rebirth hibrido, melhorar dica pets mobile e polimento hudv3` na `main` + `git push origin main`; **v265 não publicada** (`tools/publicar_roblox.py` não executado por trava).

## 9. Encerramento formal — ciclo HUD/Código v265 congelado (`152a40e`, 27/12/2026)

- **Status:** `CICLO_HUD_V265_ENCERRADO_CONGELADO_EM_152A40E` — **docs-only**, zero alteração em `src/` ou `tests/`. **Relatório Visual:** N/A — encerramento documental (zero edição em `src/`, Studio não aberto).
- **Linha do tempo:** `a7e8c08` (`_hudv2`: revisão visual, contraste mobile, faixas sem colisão, `HudLayout` 92/92) → `54662cd` (Híbrido de Rebirth: `C=3,0` até n=10, `C_final=1,8` depois, `b=0,50`, 93/93) → `152a40e` (`_hudv3`: R30 com `REBIRTH MÁXIMO`, `ResumoRebirth` 2 linhas no 667, `Dica` de Pets 12,24 px, `BonusPorRebirth` sem hardcode e regressões Bug1/Bug2). **Code freeze:** `152a40e` = `main` = `origin/main` na abertura desta rodada.
- **Travas mantidas:** v264 (`5d2da70`) publicada/congelada (universe `10780483876`, place `109182943303424`); **v265 não publicada** (`tools/publicar_roblox.py` não executado); `ClientAnimationController.client.luau` sem diff desde `5d2da70` (ADR-003); `Config.VersaoExibicao = "Aether Forge · v265 (pré-publish)"` (`src/shared/GameConfig.luau:7`); 6 `Config.PacotesMoeda` `EM BREVE` (`developerProductId=0`, `ativo=false`, ADR-002); `AetherForge-SFXMint-Daily` `State=Disabled`; 10 originais CC0 SHA-256 intactos; `assets/refs-ui/` fora do commit.
- **Backlog cosmético não-bloqueante (`v266+` / opcional):**
  1. Botão **`ABRIR FUSÃO`** no detalhe de Pets (`mobile_844x390_pets_dica_hudv3.png`): dar preenchimento/destaque de CTA se quiser igualar o peso visual aos 3 botões do rodapé.
  2. Chips de buffs **`x6 ouro` / `x4 XP`** no painel esquerdo desktop (`desktop_1280x720_hud_hudv3.png`): aumentar o contraste do texto sobre o fundo escuro.
  3. **`ResumoRebirth`** no desktop (`desktop_1280x720_rebirth_r0_hudv3.png` e `desktop_1280x720_rebirth_r10_hudv3.png`): ajustar largura/quebra para evitar `"e passes."` isolado na 2ª linha.
  - *Nota:* a sobreposição puramente de perspectiva 3D entre `[E] Abrir Códigos` e o label `Nv.5 - Minerador` quando o personagem cola no baú não requer ação.
- **Roteiro de Retomada para a v265:**
  1. Fechar os **5 SFX faltantes** (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`): reativar `AetherForge-SFXMint-Daily` quando virar a cota mensal (`Enable-ScheduledTask -TaskName "AetherForge-SFXMint-Daily"`) **ou** adicionar 5 arquivos CC0 manuais em `assets/sfx/`.
  2. Rodar `python tools/preparar_sfx_upload.py` (**15/15**).
  3. Ouvir manualmente **`ui_toggle.ogg`** (`59 ms`, `+18,10 dB`) e **`ui_click.ogg`** (`1,115 s`, pico `-1,0 dBFS`) antes do upload.
  4. Subir os 15 via `tools/subir_sfx_roblox.py` (lê de `assets/sfx/upload/`), preencher `roblox_asset_id` no manifesto e rodar `tools/mapear_sfx_ids.py` (dry-run → `--aplicar`).
  5. No dia do publish: trocar `Config.VersaoExibicao` em `src/shared/GameConfig.luau:7` de `"Aether Forge · v265 (pré-publish)"` para `"Aether Forge · v265"`.
  6. Rodar `verify.ps1` + Lune + auditoria + smoke rápido (SFX + modal `Rebirth`) e então autorizar `tools/publicar_roblox.py`. Os 6 `Config.PacotesMoeda` seguem em `EM BREVE` até a criação manual dos Developer Products. Guia operacional: `docs/tooling/checklist-final-15-sfx.md`.
- **Gates da rodada docs-only:** `git diff --name-only 152a40e..HEAD -- src/ tests/` vazio; `git diff --name-only 5d2da70..HEAD -- src/client/ClientAnimationController.client.luau` vazio; `tools/ci/verify.ps1` **5/5**; `lune run tests/run.luau` **93/93**; `python tools/auditar_projeto.py` **8/8** (`Manifesto SFX (10/15)`); `atualizar_vault.py --check` `VAULT_OK ... orfas=0`; `--analise-grafo` `Possiveis divergencias de estado: 0`; `--resumo-agente` <560 tokens; `verificar_handoff.ps1` `HANDOFF OK`; `git status --short` final só `?? assets/refs-ui/`; commit docs-only na `main` + `git push origin main`.
- **Status final:** `CICLO_HUD_V265_ENCERRADO_CONGELADO_EM_152A40E`; retomar apenas nos 5 SFX finais + publish da v265 (v264 `5d2da70` segue no ar; v265 não publicada).
