---
id: registro-diretrizes-principios
tipo: referencia
dominio: decisoes
status: ativo
versao_ref: v263
atualizado_em: 2026-12-26
arquivos_fonte: [AGENTS.md, CLAUDE.md, README.md, docs/ROADMAP.md, docs/ARCHITECTURE.md, docs/tooling/pipeline-figma.md, docs/tooling/pipeline-blender.md, docs/tooling/pipeline-sfxmint.md, docs/tooling/guia-obsidian.md, docs/GUIA_AUTOMATION.md, src/shared/GameConfig.luau, src/shared/MonetizationConfig.luau]
tags: [referencia, decisao, historico]
aliases: ["Registro de Diretrizes e Princípios", "Diretrizes do Aether Forge"]
---

# Registro de Diretrizes e Princípios

Consolidação das diretrizes **vigentes** e das **substituídas** do Aether Forge Simulator, com ponteiro para a fonte primária. Em caso de dúvida, vale `src/` + `AGENTS.md` + `README.md`; esta nota é o mapa histórico de como as regras evoluíram.

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]] · [[MOC - Memoria e ADRs]]
- História: [[Linha do Tempo Completa do Projeto]] · Erros/acertos: [[Licoes Aprendidas e Bugs Resolvidos]]

## 1. Gameplay, economia e progressão

**Vigente**

- **Zonas:** Clareira Inicial (Nv 1); Vale Esmeralda (Nv 5 + 2.500 Ouro); Núcleo Abissal (Nv 15 + 50.000 Ouro + 1 Rebirth). Fontes: `README.md`, `src/shared/GameConfig.luau`.
- **Extratores (Gear) T1–T5:** dano 8/18/42/100/240; custos 0/400/3.000/12.000/50.000; cada tier tem alcance/cooldown próprios; a raridade mínima do cristal por zona é validada no servidor.
- **Ovos:** 100/1.000/10.000 Ouro, 4 pets por ovo; cooldown 2,4 s (1×) / 3,0 s (3× com `TriploOvoAuto`).
- **Rebirth (Híbrido v265):** requisito Nv 10; custo `10000 * 3,0^n` até `n=10` e `10000 * 3,0^10 * 1,8^(n-10)` depois (`CrescimentoCusto = 3.0`, `CrescimentoCustoFinal = 1.8`, `MarcoCrescimento = 10`, teto `9e15`); bônus de **+50% ouro por Rebirth** (`BonusPorRebirth = 0.50`, teto 30 Rebirths). Multiplicador real: `1 + Rebirths × 0.50`.
- **Fusão:** 3 pets iguais viram 1 do próximo estágio (`Normal → Dourado → Etéreo`); pets têm UUID próprio.
- **BigNum:** sufixos K…Dc para exibição; valores internos não perdem precisão.
- **Economia com tetos rígidos (v2.1):** ganhos limitados por multiplicador/passe; nenhuma compra ou cálculo de pacote deve empilhar Game Passes/poções além da regra definida.
- **Roleta:** pesos 30/30/24/12/4%; giro grátis a cada 3 h (`10800 s`); sorteio e entrega 100% no servidor; modo Robux recusado enquanto `ProdutoId == 0`.
- **Pacotes de moeda:** `Config.calcularOuroPacote(pacote, rebirths)` é a fonte do ouro; escala **somente** por Rebirth ([[ADR-012 - Moeda Premium Robux e Escala por Rebirth]]).

**Substituídas / corrigidas**

- Economia inicial sem tetos (pré-v2.1) → tetos rígidos (`7912a43`).
- Tabela `Ouro_1k..Ouro_5m` com preço visual em `R$` (até `39.999`) → `moedas_1..6` com `robuxRef` em Robux e `N Robux` na UI (`bd70b37`; [[ERR-015 - R$ ambiguo e teto 39.999 descolado do Rebirth]]).
- `Combo.Maximo = 10` com marcos de 25×/50× inalcançáveis: pendência conhecida de balanceamento (documentada no README, sem correção).

## 2. UI, HUD, telas e design system

**Vigente**

- **Tema escuro único** (`UiTheme` / [[ADR-001 - Tema Escuro Unificado]]): fundo `#121620`, cartão `#1C2230`, borda `#465878`, dourado `#FFCD5A`, ciano `#64E1FF`, roxo `#BE78FF`, verde `#6EE696`, vermelho `#FF6464`, texto `#FFFFFF`, texto suave `#D2DAE6`, texto escuro `#0E121A`.
- **Tipografia e espaçamento:** escala 12/14/16/20/28 px com **piso de 12 px**; espaços 4/8/12/16/24; raios 6/10/16/999; fontes FredokaOne/Gotham. Botões 220×48, gradiente e hover 0,18 s (fonte: `docs/tooling/pipeline-figma.md`).
- **Texto visível:** pt-BR com acentuação (`Pets`, `Rebirth`, `XP` podem ficar em inglês); **branco puro + UIStroke preto** em HUD, modais e `BillboardGui`s (`v2.3.1`).
- **Pilha de topo/ZIndex:** `BarraTopo → Anúncio → GuiaObjetivo → ChipsBuffs → Alerta`; modais com ZIndex reservado (ex.: 40) e labels de runas em ZIndex 4; brilho/glossy sempre atrás do texto.
- **Safe zones mobile/desktop:** 667×375, 844×390 e 1280×720; reservar a **PlayerList nativa** (~220 px à direita, `X > ViewportSize.X - 220` e `Y < 160`) e a faixa da **Hotbar** (`|centroX - W/2| < 340` e `Y + Altura > H - 90`; painéis no canto inferior direito não contam). Folgas medidas na BarraTopo: 85 px (667×375), 8 px (844×390), 153 px (1280×720) — conferir na nota [[Safe Zones Mobile e Desktop]].
- **Placeholders honestos:** recursos sem asset/ID real mostram **`EM BREVE`** e não disparam compra ([[ADR-002 - Placeholders EM BREVE em Moedas]]). Nunca inventar `rbxassetid://` ou `developerProductId`.
- **Textos de estado:** `Ativado/Desativado` (AdminPanel), `Poção Sorte +50% (15min)` (DiarioPanel), ícones via `IconsConfig`/`IconeTexto` (72/72 chaves, zero emojis na UI).
- **Legados ocultos:** `JanelaMissoes`, `JanelaPocoes` e `JanelaCodigosLegacy` permanecem ocultos/inalcançáveis; o fluxo único de Poções é `Hud.alternar("Pocoes")` → Loja > Poções.
- **ViewportFrame (Pet/Ovo/Gear):** `CurrentCamera` própria e auto-enquadramento com `CFrame.lookAt(cf.Position + Vector3.new(size.X*0.45, size.Y*0.25, size.Magnitude*1.45), cf.Position)`; nunca deixar quadro vazio.
- **Captura/QA visual:** widescreen **16:9** (tolerância 3,5%, sem F11) via `tools/capturar_studio.ps1` (ou wrapper de subagente `docs/handoffs/shot.ps1`); câmera `Scriptable` retokenizada a cada 0,03 s; auditoria matemática de HUD em `tools/qa/auditar_hud.luau`.

**Substituídas / corrigidas**

- Sem outline/cores livres → branco + outline preto obrigatório (`68a0773`).
- Botões glossy/borrados, Roleta creme/ilegível, Config×Anúncio×Guia em 18 px, overlay do Meteoro cobrindo HUD, Admin apertado → corrigidos nos Lotes 0–4 (`3ceaee0`→`31a1b7b`; [[ERR-016 - Botoes glossy Roleta creme e prompts invisiveis na HUD]], [[ERR-017 - Safe zones mobile piso 12 px e contraste nos lotes 2-4]]).
- Prompts com `MaxDistance = 18` → `40` (offset vertical limitado por `math.min(parte.Size.Y * 0.5, 2.6) + 2.2`).
- `LIGADO/DESLIGADO` → `Ativado/Desativado`; `Poção de Sorte +50%` → `Poção Sorte +50% (15min)` (micro-ajustes `7297ab8`).
- HUD 2×2 da v2.4.0 → layout redesenhado pela auditoria/design system (v263).
- `Loja > Moedas` com preços `R$` → cards `Ref. N Robux` + `EM BREVE` (Lote 4 / `bd70b37`).

## 3. 3D, Blender, assets e áudio

**Vigente**

- **Estilo low-poly estilizado:** legibilidade de silhueta, sem clipping; 1 unidade = 1 m ≈ 3,57 studs; base em **Z = 0**, pivô na base, frente `-Y`; UVMap obrigatório; exportar GLB/FBX/blend em `assets/blender_src/` (fora do Git).
- **Pipeline:** Blender 5.3.0 + `mcp-for-blender` 2.7.0 (addon 2.11/protocolo 23); 15 skills core MIT em `.opencode/skills/` (ignorado) + junction `.claude/skills`; QA por render 1280×720 + close-ups; status `candidato_pronto_para_sandbox` → importar em sandbox antes do Studio.
- **Números atuais (v3.1):** `MineradorCorpo` 1.244 tris, 9 ossos, 4,54×3,29×6,08 studs; `MinicristalEter` 744 tris; `CristalEterInstavel` v3.1 1.170 tris, 659 vértices, 6 materiais, 14,64×14,32×11,53 studs, UVMap 2.658 loops, folga mínima do anel 0,1335 m; GLB 95.440 B / FBX 59.100 B / blend 127.909 B; renders v3.1 frente/trás/lado/topo/comparativo.
- **Ancoragem no mundo:** usar o **centro real da bounding box** (`fixarBaseCristal`/`GroundY`) e projeção no eixo Y do mundo; `Model:GetBoundingBox()` é caixa orientada e troca eixos; em peça só rotacionada em Y, `Part.Position.Y ± Size.Y/2`; `apoiarTemplo` usa `MeshPart.Size.Y = 34,125`; `AltarNormV = 5`.
- **Áudio — ADR-006 (preferência permanente):** zero sons irritantes/repetitivos/estridentes; `PlaybackSpeed` aleatório em **0.92–1.08** para todo `hit`, `footstep` e `pickup`; cooldown por evento; teto de **2 vozes** simultâneas; `SfxConfig` (15 eventos) + `SfxPlayer.tocar` (no-op silencioso com `Id = ""`), `Sons.luau` (9 sons locais) como fallback; nunca commitar áudio baixado.
- **SFXMint:** 3 downloads/dia (reset 00:00 UTC / 21:00 BRT); tarefa Windows `AetherForge-SFXMint-Daily` às 21:05 (-03:00) com `tools/sfxmint_daily.ps1` (`-StartWhenAvailable`, auto-remoção em 15/15); **não duplicar** em OpenCode Automations; parar no 429 e nunca trocar de IP; sanitizar `/pay/...`/Bearer.

**Substituídas / corrigidas**

- Cristal v1 (hexágonos ocos verde-menta), cabo do minerador v2 atravessando a mão, anel dourado inclinado do `CristalEterInstavel` v3 atravessando cristais → ver [[ERR-006 - QA visual cristal v1 com hexagonos ocos verde-menta]], [[ERR-007 - Minerador v2 com cabo atravessando a mao no close-up]], [[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]] (corrigido na v3.1 com folga geométrica de 0,1335 m e renders multiângulo).
- `GetBoundingBox()` do Model como base no mundo e off-by-one de `CFrame:GetComponents()` → helpers `minYDe`/`minYDaPeca`/`maxYDaPeca` corrigidos ([[ERR-004 - Ancoragem fixarBaseCristal pelo centro real da bbox]], [[ERR-005 - Bbox orientada troca eixos e off-by-one em GetComponents]]).
- Pitch fixo/repetição sem cooldown → política ADR-006 ([[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).

## 4. Monetização

**Vigente**

- **11 Game Passes** (2 a 500 R$, Robux inteiro): `PassoVeloz` (`Chave` ASCII; exibição `Botas Aladas`, 2 R$, `GamePassId = 2109209383`; o termo técnico antigo saía censurado como `####` — `fonte: memória/conversa anterior (03/12/2026)`; ver [[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]] e [[ADR-010 - Nomes Internos vs Exibicao e Moderacao]]), `MochilaDupla` (5), `ImaEtereo` (8), `MestreForja` (10), `DobroXP` (25), `DobroOuro` (45), `MaisSlotsPet` (65), `SorteDivina` (95), `TriploOvoAuto` (180), `PoderTitanico` (300), `ImperadorVIP` (500). Posse conferida com `UserOwnsGamePassAsync` em `pcall`.
- **Empilhamento** em `MonetizationConfig.Stack`: ex. `DobroOuro = 2`, `MestreForja = 1.15`, `ImperadorVIP = 1.5`, `PassoVeloz = 1.3`, `RaioIma = 35` (teto agregado 3,45× ouro / 3,0× XP no README).
- **Pacotes de moeda (`Config.PacotesMoeda`):** 6 pacotes `moedas_1..6` (5.000 até 750.000 ouro), `robuxRef` 29/79/199/449/899/1.999 **Robux** (preço base, não BRL), `developerProductId = 0`, `ativo = false`, selos `POPULAR`/`MELHOR VALOR`; UI em `EM BREVE` ([[ADR-002 - Placeholders EM BREVE em Moedas]], [[ADR-012 - Moeda Premium Robux e Escala por Rebirth]]).
- **Preço real:** compras ativas devem usar `MarketplaceService:GetProductInfoAsync`/`GetDeveloperProductsAsync` (Managed/Regional Pricing), nunca `robuxRef` fixo.
- **`ProcessReceipt`:** inexistente; só implementar de forma idempotente com IDs reais + aprovação, concedendo `Config.calcularOuroPacote(pacote, data.Rebirths)`.
- **Roleta em Robux:** `ProdutoId = 0`, servidor recusa o modo. **Nunca inventar IDs.**

**Substituídas / corrigidas**

- Pacotes com preços `R$ 25…39.999` e tabela `Ouro_1k..5m` (`d092da9`, `7297ab8`) → recalibração `bd70b37`.
- Monetização unificada inicial `2–500 R$` sem `robuxRef`/Managed Pricing → tabela central com `robuxRef` em Robux.

## 5. Engenharia, arquitetura, segurança e Git

**Vigente**

- **Luau:** todo `.luau` começa com `--!strict`; `local` explícito, funções pequenas, comentários curtos em pt-BR; nunca script solto na raiz; `src/server` = autoridade, `src/client` = UI/input/efeitos, `src/shared` = configs/tipos.
- **Autoridade do servidor:** o cliente envia apenas intenção; o servidor revalida tipo, carga, cooldown, alcance, tier, inventário, saldo e permissões ([[ADR-007 - Autoridade do Servidor e Anti-Exploit]]).
- **DataStore:** store `AetherForge_v2`, schema `v2_S1`, chave `UserId`; `normalizar` sanitiza todo o save; `AdminWhitelist_v1` separado; fallback `modoMemoria` pegajoso ([[ADR-008 - DataStore AetherForge_v2 e Schema v2_S1]]). Dívidas: sem `UpdateAsync`/session lock/retry e sem rate limit genérico; `AetherTeste` só em Studio e sem checagem de admin no `OnServerInvoke`.
- **Arquivo congelado:** não tocar em `src/client/ClientAnimationController.client.luau` sem animações reais aprovadas ([[ADR-003 - Trava em ClientAnimationController]]).
- **Gates:** `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`) e `tools/verificar_handoff.ps1` `HANDOFF OK`; wrappers de `tools/ci/` porque o Rokit fica fora do PATH de subagentes; `py_compile` nos scripts Python tocados.
- **Publicação:** ato separado e controlado, **somente com aprovação explícita** ([[ADR-011 - Publicacao Manual Controlada]]); ordem quando autorizado: commit → `python tools/publicar_roblox.py` → push; v263 (`3cce5c0`) congelada no ciclo pós-v263; place aberto no Studio faz o publish falhar (`HTTP 400 Server is busy`).
- **Git:** commits pequenos e semânticos; **stage escopado** (revisar `git status`/`git diff --cached --name-only`, nunca `git add .` cego por causa de sessões concorrentes); segredos nunca entram no Git (`.env`, `.bak`, logs, `workspace*.json`, `debug_screenshots/`, `assets/refs-ui/`, áudio baixado, binários 3D, clones externos).
- **Evidência:** sem prova não há pronto — gates, prints 16:9, Output limpo (`MessageError = 0`, avisos esperados de DataStore), `PROJECT_STATE.md` e `DEVLOG.md` atualizados.

**Substituídas / corrigidas**

- Baseline de 45 erros de tipo → **0** (`68d71e3`; [[ERR-002 - Baseline luau-lsp 45 erros e gates falhando]]).
- Publish automático a cada sessão (§5 antigo) → no ciclo pós-v263, publish manual controlado (ADR-011).
- `<!-- AUTO:START -->` visível em notas → `%% AUTO:START/END %%` ([[ERR-019 - Spellcheck em ingles e marcadores AUTO visiveis no Obsidian]]).
- Stub `opencode.cmd` como CLI → `opencode-cli.exe` real ([[ERR-012 - Stub opencode.cmd confundido com o CLI real]]).

## 6. Agentes, contexto, tooling e automação

**Vigente**

- **Roteamento de kits:** inspecionar a raiz; `default.project.json`/`src/ServerScriptService` → **KIT_ROBLOX**; `package.json`/`index.html` → **KIT_WEB**; carregar só o kit correspondente ([[ADR-009 - Isolamento de Kits (Roblox vs Web)]]).
- **Contexto sob demanda:** nunca ler a vault inteira; `python tools/atualizar_vault.py --resumo-agente` (< 560 tokens) ou [[001 - Context Router (Guia para Agentes)]]; abrir 1–2 notas + fontes reais em `src/`; **antes de tarefa em um domínio, rodar `python tools/atualizar_vault.py --licoes <dominio>`**; após editar a vault, `python tools/atualizar_vault.py` e `--check` ([[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)]]).
- **MCPs:** negados por padrão ao chat principal; subagentes com allowlist (05–08); CLI real do OpenCode Desktop é `opencode-cli.exe` (v2.62.7), não o stub `opencode.cmd`; OAuth é por cliente (OpenCode x Claude Code).
- **Supervisor/auto_loop:** `tools/auto_loop.py` com fallback em cadeia por faixa, cooldown (403/404 24 h; 503 5 min; 429 30 min) e `maxOutputTokens` compatível; `tools/analisar_print.py` para visão com fallback; limpar `HTTPS_PROXY` antes de APIs.
- **Automação:** OpenCode Automation diária de gates às 09:00 (America/Sao_Paulo, `verify.ps1`) existente; SFXMint roda no **Task Scheduler** do Windows (21:05), nunca duplicar no `/automation`; `docs/GUIA_AUTOMATION.md` v1.1.
- **Skills externas sob demanda:** LihFolk Vault V2 (CC BY 4.0, plugin Claude v2.5.0/clone externo) e 15 skills core Blender (MIT) fora do repo; 12 snippets CSS com `ATTRIBUTION.md`; nenhuma nota externa copiada; `memory-graph` guarda preferências permanent (não espelha a vault).
- **Memória:** `PROJECT_STATE.md` (estado/status), `DEVLOG.md` (narrativa), vault Obsidian (conhecimento consolidado), `docs/qa/` (evidências datadas), `docs/handoffs/` (handoffs).

**Substituídas / corrigidas**

- `opencode.cmd` como CLI e proxy local causando 403 ([[ERR-013 - Proxy local HTTPS_PROXY causando HTTP 403]]); OpenRouter 402/Gemini 503/429 ([[ERR-010 - OpenRouter HTTP 402 por max_tokens e saldo]], [[ERR-011 - Gemini 503 429 timeout e lote 403 billing]]); SFXMint 429/URLs `/pay` ([[ERR-014 - SFXMint HTTP 429 e URLs pay vazando em logs]]).
- Grafo do Obsidian poluído e `spellcheck` em inglês → `search: path:docs/vault/`, `showTags=false`, 13 grupos, `spellcheck=false` ([[ERR-020 - Ruido no grafo do Obsidian e notas legadas misturadas]]).
- `git add .` cego em sessões concorrentes → stage escopado ([[ERR-018 - Sessoes concorrentes no Git e risco do git add cego]]).

## 7. Tabela-resumo: substituído → vigente

| Tema | Substituído | Vigente |
|---|---|---|
| Regra de texto na UI | Cores livres / sem contorno | Branco `#FFFFFF` + `UIStroke` preto |
| Prompt | `MaxDistance = 18` (oculto a ~18,5 studs) | `MaxDistance = 40` + offset limitado |
| AdminPanel | `LIGADO/DESLIGADO` | `Ativado/Desativado` |
| Diário (5º marco) | Texto sem padrão de tempo | `Poção Sorte +50% (15min)` |
| Pacotes de moeda | `Ouro_1k..5m`, `R$ 25…39.999` | `moedas_1..6`, `robuxRef` em Robux, `N Robux` + `EM BREVE` |
| Preço de produto | `robuxRef` fixo na UI | `GetProductInfoAsync` (Managed Pricing) quando ativo |
| Base 3D | Pivô do Model / `GetBoundingBox()` orientado | Centro real da AABB / eixo Y do mundo |
| Tipos | Baseline 45 erros | 0 erros (`luau-lsp 0/0`) |
| Marcadores AUTO | `<!-- AUTO:START -->` (visível) | `%% AUTO:START/END %%` (oculto) |
| Spellcheck Obsidian | Inglês habilitado | `spellcheck=false` |
| Grafo Obsidian | Tags/pastas poluindo | `path:docs/vault/`, `showTags=false`, 13 grupos |
| Publish | Automático por sessão | Manual controlado só com aprovação explícita |
| CLI OpenCode | Stub `opencode.cmd` | `opencode-cli.exe` (v2.62.7) |
| Git | `git add .` | Stage escopado por arquivo |

## Fontes

- `AGENTS.md`, `CLAUDE.md`, `README.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/GUIA_AUTOMATION.md`
- `docs/tooling/pipeline-figma.md`, `pipeline-blender.md`, `pipeline-sfxmint.md`, `guia-obsidian.md`, `blender-skills-core.md`
- `src/shared/GameConfig.luau`, `src/shared/MonetizationConfig.luau`, `src/server/DataManager.luau`, `src/server/GameServer.luau`
- [[ADR-001 - Tema Escuro Unificado]] … [[ADR-012 - Moeda Premium Robux e Escala por Rebirth]]

## Ligações

- [[Linha do Tempo Completa do Projeto]] · [[Historico de Releases (Completo)]] · [[Absorcao do Cofre Legado e Relatorios]] · [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]]
