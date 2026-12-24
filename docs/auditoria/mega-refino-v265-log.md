# Maratona Mega Refino v265 — Diário de Execução

> Branch: `feat/mega-refino-v265` (a partir de `d9b8f8d`). **v264 (`5d2da70`) segue publicada e congelada**; `tools/publicar_roblox.py` nunca é executado aqui.
> Travas: `ClientAnimationController.client.luau` intocado; `Config.PacotesMoeda` com 6 pacotes `EM BREVE` (`developerProductId = 0`, `ativo = false`); originais CC0 em `assets/sfx/` intocados (SHA-256 baseline abaixo); SFXMint sem downloads.

## Fase 1 — Bootstrap, contexto, baseline e segurança da working tree

- **Início (BRT):** 2026-12-24 04:19:39 -03:00 (`Get-Date`). Longe da janela SFXMint das 21:05 BRT.
- **Task `AetherForge-SFXMint-Daily`:** `LastRunTime=2026-12-23 21:05:01`, `LastTaskResult=0`, `NextRunTime=2026-12-24 21:05:00`, `MissedRuns=0`.
- **`tools/sfxmint_daily.ps1` (read-only):** lê `SFXMINT_API_KEY` do ambiente/User (nunca imprime), consulta `--status --quiet`, se 15/15 grava log e remove a task; senão roda `--baixar --quiet`, registra em `assets/sfx/sfxmint_daily.log` (ignorado) e, se baixou áudio, chama `tools/atualizar_vault.py`. **Não executa git commit/push nem publica.** Pode alterar `docs/vault` (blocos AUTO) durante a janela das 21:05 BRT — se a sessão estiver perto disso, reconciliar antes de commitar.
- **Git de partida:** `main` em `d9b8f8db958e0faee8cc40d4c947b546576c1066`; ancestral `5d2da70` (v264) confirmado; único untracked residual `assets/refs-ui/` (nunca stagear). Branch `feat/mega-refino-v265` criada.
- **Ferramentas:** Rojo 7.7.1 · selene 0.28.0 · stylua 2.6.0 · luau-lsp 1.70.1 · lune 0.8.9 · ffmpeg 9.0.2 · Python 3.12.3 · Node v26.13.0 / npx 12.2.2.
- **Inventário:** `src/` 51 arquivos `.luau` / 29.077 linhas (Hud 7.210, GameServer 3.876, ModelFactory 3.687, WorldBuilder 2.927, DiarioPanel 1.148, EggHatchController 1.028, RoletaController 873, AdminPanel 851, DataManager 747, AdminService 646); `tests/` 4 arquivos / 995 linhas (22 testes); `tools/` 142 arquivos `.py/.ps1` / 47.974 linhas (inclui `_vendor`); remotes criados: `AetherEvent`, `AetherNotify`, `AetherFx`, `AetherTeste` (GameServer), `MonetizationEvent`, `MonetizationCmd` (MonetizationServer). Menções estáticas: 36 `RemoteEvent`, 1 `RemoteFunction`, 0 `BindableEvent`, 7 `while true`, 5 `.Heartbeat`, 6 `.RenderStepped`, 33 `task.wait(`, 8 `UpdateAsync`, 26 `pcall(`.
- **Baseline técnico (24/12/2026 ~04:22 BRT):**
  - `tools/ci/verify.ps1`: **5/5 OK** em 8,13 s (`rojo sourcemap`, `selene`, `stylua`, `luau-lsp 0/0`, `rojo build`); `build.rbxlx` 16.587.887 B (ignorado).
  - `lune run tests/run.luau`: **22/22 OK**.
  - `python tools/auditar_projeto.py`: **8/8 OK** (`Manifesto SFX (9/15)`).
  - `python tools/atualizar_vault.py --check`: `VAULT_OK notas=120 links=1191 tags=26 canvas=4 templates=7 adrs=12 err=23 win=16 orfas=0 json=OK sincronizado=OK`; `--analise-grafo`: 0 divergências; `--resumo-agente`: 2.219 chars.
  - `tools/verificar_handoff.ps1`: `HANDOFF OK`.
- **SHA-256 baseline dos 9 originais CC0 em `assets/sfx/` (NUNCA alterar):**

| Evento | Arquivo | Bytes | SHA-256 |
|---|---|---:|---|
| `ui_click` | `ui_click.ogg` | 29.032 | `bd24e57193e1f20df1b5b13a945d437e9d7372945aac054bde1ab6cd17e5b49d` |
| `ui_toggle` | `ui_toggle.ogg` | 16.009 | `fa4c70a3389dc6d21db5af8c42bdd4a018a38dfe8ff74e56ad65c2e2ac973c6c` |
| `ui_notify` | `ui_notify.ogg` | 34.453 | `0ad0dbf4170c6ef9b87c4b2f1abc25c39e3ca0704c48a440b1bcd3c5f1d5ac02` |
| `ui_success` | `ui_success.ogg` | 18.056 | `ddaaef103da23e8aef9730124ee43424d3e7444070cd3597a075f7d8ce68ae6b` |
| `ui_error` | `ui_error.mp3` | 6.730 | `e0b5bbf2d63fc55f75c1c53c1c8aed35ddbac041882c24c00c6873e32c78b826` |
| `ui_select` | `ui_select.ogg` | 31.452 | `85f0d5df6380333f3976a5380b9dacc7b748ebaac0a0249350f9c4e2c472e0e2` |
| `mine_hit` | `mine_hit.mp3` | 8.820 | `43a0271616157cac8e29983a429117c710ff8c252a5f8f8ce2dd61fe3377f411` |
| `egg_shake` | `egg_shake.mp3` | 25.120 | `258864c8d2d73c26abb025b2d583a25046879568ab450252da74d86e67d1f49d` |
| `egg_hatch` | `egg_hatch.mp3` | 26.374 | `54e320f24749ec0dcec92d0ec05e4e2ff5c881d1b96110347dbaf52ed92e6a0d` |

- **Status:** Fase 1 concluída; próximo: Fase 2 (MCPs/plugins/ferramentas).

## Fase 2 — Auditoria de MCPs, plugins e ferramentas

- **Ecossistema:** config global auditado (sanitizado). Ativos: `Roblox_Studio`, `blender`, `context7`, `serena`, `sequential-thinking`, `memory-graph`, `playwright`, `figma`, `sfxmint`; `github` desligado; plugins `opencode-dcp` 3.2.2, `opencode-tokenscope` 2.1.0, `superpowers`, `oh-my-opencode` 5.1.107, `opencode-notifier` 1.3.4, `graphify`, `dcp`.
- **Saúde real:** `Roblox_Studio` OK (`list_roblox_studios` → `build.rbxlx` Edit `5d7e7e84-...`; `get_studio_state` OK); `serena` OK (`initial_instructions`); `context7` OK (`resolve-library-id` → `/roblox/creator-docs`); `blender` configurado mas app fechado (Blender 5.3 instalado em `C:\Program Files\Blender Foundation\Blender 5.3`); `sfxmint` keyless sem chave (`api_key_required`) — cota intacta.
- **Avaliação `repomix`:** testado via `npx -y repomix --version` → **1.19.0**; snapshot de `src/shared` em JSON (230.041 B) exit 0. Decisão: usar via CLI sob demanda, **não** registrar MCP (evita ~8 ferramentas fixas e startup npx lento).
- **MCPs de Studio concorrentes:** `@chrrxs/robloxstudio-mcp` (MIT; eval runtime, multiplayer, profilers, docs, monetização/experiência) e `@el4cteo/rbx-studio-mcp` (MIT; bridge Rust 44755, ~35 tools, sync luau-lsp, device, screenshot frames=6) avaliados via READMEs oficiais; **nenhum instalado** (risco de plugin/porta conflitante + catálogo maior; MCP atual atende). Gaps monitorados documentados.
- **Outros candidatos:** tavily (sem créditos/chave; `websearch` host HTTP 402, `webfetch` + Context7 usados), smart-title (cosmético), agent-memory (duplica memory-graph/vault), github-mcp (gh CLI cobre) — todos **DESCARTADOS** com motivo.
- **Entregável:** `docs/tooling/avaliacao-mcps-2026.md`.
- **Status:** Fase 2 concluída; próximo: Fase 3 (pesquisa + RFC).


## Fase 3 — Pesquisa 2026, diagnóstico econômico e RFC ICE

- **Horário:** 2026-12-24 04:28:00 -0300. Pesquisa oficial via Context7 (`/roblox/creator-docs`): limites do `AnalyticsService` (10 funis, 100 passos/funil, 10 recursos de economia, 3 custom fields, rate global `120 + 20*CCU` req/min), `PolicyService:GetPolicyInfoForPlayerAsync` (`ArePaidRandomItemsRestricted`), boas práticas de persistência/performance/streaming. `websearch` do host segue indisponível (HTTP 402); `webfetch` em docs oficiais e Context7 usados.
- **Entregável:** `docs/vault/70_Roadmap_e_Producao/RFC-Mega-Pesquisa-e-Melhorias-v265+.md` com frontmatter, diagnóstico, pesquisa Roblox/game design, análise econômica preliminar (tabela de Rebirth 0→10, upgrades, EV dos ovos/roleta/pacotes, tempos-alvo 3 perfis, muros/inflação) e **matriz ICE de 30 iniciativas** (Tier A 25, Tier B 10, Tier C 5 — total 30 itens nomeados A01–A25/B01–B10/C01–C05).
- **Achados preliminares para F4/F5:** `BonusSpins` presente no perfil sem consumo em `girarRoleta`; ganho de Ouro dos pacotes cresce monotonicamente (172→375 Ouro/R$) sem inversão; custo de Rebirth ×2,6 vs bônus linear +0,5 sugere muro em R4–R5; ovo Pedra tem EV de Ouro 1,375 para custo 100 (ouro direto não paga; valor no multiplicador do pet).
- **Vault:** `atualizar_vault.py` OK; `--check` → `VAULT_OK notas=121 links=1204 tags=27 canvas=4 templates=7 adrs=12 err=23 win=16 orfas=0 json=OK sincronizado=OK`; `--resumo-agente` 2.219 chars. Link adicionado em `MOC - Roadmap`.
- **Status:** Fase 3 concluída; próximo: Fase 4 (pente-fino `src/`).

## Fase 4 — Pente-fino de `src/` (segurança, persistência, economia e edge cases)

- **Horário:** 2026-12-24 04:35 BRT.
- **Revisão:** todos os módulos de servidor (`GameServer`, `DataManager`, `MonetizationServer`, `AdminService`, `ProcessReceiptService`, `RebirthService`, `QuestService`, `RoletaService`, `BoostService`) + configs compartilhadas e pontos críticos do cliente (`Hud`, `EggHatchController`, `RoletaController`, `Effects`, `SfxPlayer`, `Sons`, `Preferencias`, `init.client`). Relatório em `docs/auditoria/pente-fino-src-v265.md`.
- **Achados:** 0 CRÍTICO · 3 ALTO (todos corrigidos) · 7 MÉDIO (5 corrigidos, 2 backlog Tier B) · 6 BAIXO/INFO documentados.
- **Correções aplicadas:**
  - **ALTO ×3:** `GiftsColetados` resetado por sessão no join (presentes voltam a funcionar); perfis retidos após falha ao sair agora são salvos pelo autosave/BindToClose via `DataManager.perfisPendentes()`; requisito de Ouro do 30º Rebirth limitado a `9e15` (antes 1,08e16 > teto do save).
  - **MÉDIO ×5:** `RebirthService` imune a NaN/inf (helper `inteiroSeguro`, campo morto `ZonaDesbloqueada` removido); pet exclusivo do Meteoro respeita capacidade e converte em Ouro (helper `contarPetsPerfil` movido antes do uso); admin `pet` bloqueia inventário cheio; admin `recurso`/`dar`/`pocao` reconcilia Tool/stats/patente e reenvia Estado (`reconciliarAdmin`/`ferramentaValida`); `adicionarXP` sanitiza ganho e limita nível a 1000.
- **Testes:** novo `tests/f4-auditoria.spec.luau` (2 testes) integrado ao `tests/run.luau` → **24/24 verdes** (22 anteriores + 2). `verify.ps1` → **5/5 OK** (`selene 0/0`, `stylua`, `luau-lsp 0/0`, `rojo build`).
- **Backlog documentado:** last-writer-wins do DataStore, `BonusSpins` zumbi e `Passes = {}` legado no Estado (inócuo); curva de Rebirth 2,6^n a validar no simulador da Fase 5.
- **Status:** Fase 4 concluída; próximo: Fase 5 (simulador econômico determinístico + 3 perfis).

## Fase 5 — Simulador econômico determinístico e correções de fórmula

- **Horário:** 2026-12-24 05:05 -03:00.
- **Ferramentas:** `tools/ler_configs_v265.luau` (extrai ao vivo as 8 configs de `src/shared` via Lune), núcleo `tools/simulador_economia_v265.py` e CLI `tools/simular_economia.py` (`--legado`, `--relatorio`, `--json-out`, `--configs-json`). Determinístico (semente 265); 3 perfis: Casual 12 min/dia (365 d), Engajado 37 min/dia (240 d), Power 90 min/dia com todos os 11 passes (180 d).
- **5 bugs de fórmula corrigidos (2 ALTO, 2 MÉDIO, 1 BAIXO):**
  - **ALTO — venda ignorava passes:** `vender` pagava só `Economy.Multiplicadores`; Dobro Ouro ×2, Mestre da Forja +15% e Imperador VIP +50% não entravam. Novo `Economy.OuroVenda` aplica `Monetization.multOuro` com sanitização/teto; `GameServer.vender` usa o helper.
  - **ALTO — recompensa do Meteoro pelo Poder cru:** dano limitava `clamp(poder,1,3)`, mas ouro/fragmentos/gemas/XP multiplicavam por 8/18/42/100/240 (até 240.000 Ouro no T5 Z3). Novos `Economy.PoderMeteoro(tier)` e `Economy.RecompensaMeteoro(tier, multZona)` usados em `danificarMeteoro`; T5 agora paga o mesmo que T3 (3× o T1).
  - **MÉDIO — marco de combo 10 pago a cada golpe:** no teto `atual[1]=10` o marco disparava em todo golpe (+3×zona fragmentos por golpe) e 25/50 eram inalcançáveis. Novos `Economy.AvancarCombo` e `Economy.BonusMarcoCombo` (tabela `Config.Combo.Marcos = { {10,3}, {25,8}, {50,20} }`) pagam só ao avançar; `extrair` usa os helpers.
  - **MÉDIO — gate do Éter divergente:** `prepararEter` marca `Lendario`/Zona 2 (tabela exigia Tier 4) enquanto config/rótulo diziam `RequiredTier = 3`. Novo `Economy.PodeQuebrarAlvo(..., ehEter, requiredTier)` respeita `Config.Eter.RequiredTier` para o Éter e mantém a tabela para cristais normais.
  - **BAIXO — `Ouro` de pets fora da faixa:** 12 pets tinham Ouro cru acima/abaixo da faixa de raridade (ex.: Entidade Celestial 25 → aplicado 5,2; Cristalito 1,5 → 1,9) e o ranking `Melhores` usava o cru. Config alinhada ao valor efetivo (multiplicadores aplicados idênticos), `Melhores` passa a usar `Economy.MultiplicadorPet`.
- **Simulador:** corrigido também o modelo de XP de mineração (passe/boost de XP aplicados uma única vez em `ganhar_xp`, espelhando `adicionarXP`). Relatório com `antes (legado)` × `depois (corrigido)` para os 3 perfis, tabelas por Tier×Zona, Rebirth 0→11, pacotes de moeda (6 EM BREVE, monotônico, Fortuna Celestial melhor Ouro/R$ 375,19), ovos (probabilidades 100%, EV Ouro/XP, snapshot dos 12 pets alinhados), roleta (pesos 100, EV 3 gemas/giro pago), presentes (4.850 Ouro + 19 Gemas por sessão de 20 min), códigos (1.500 Ouro + 8 Gemas), poções, missões/diárias (25 Gemas/dia) e meteoros/Éter (12/12 invariantes OK).
- **Resultado (depois):** Rebirth 10 em Casual dia 22/261 min ativos · Engajado dia 2/52 min · Power dia 1/8 min; finais: Casual R16 (73 h ativas), Engajado R21 (148 h), Power R25 (270 h) — muro pós-10 quantificado no relatório. Power ganhou 3,4× mais Ouro na vida com o passe finalmente pago (161,9 T vs 48,0 T no legado); Casual caiu ~30% e Engajado ~6% em Ouro total ganho com o fim do Meteoro/combo inflados.
- **Backlog Tier B documentado:** curva Rebirth ×2,6 vs bônus +50%; retorno de Ouro dos ovos caros (+32,5% de EV de Ouro do Pedra→Cósmico por 100× o preço; XP +117,5%); roleta paga como dreno de gemas; `VenderAgora` sem bônus de forja (aviso na UI); `BonusSpins` zumbi (F4).
- **Testes:** novo `tests/economia-v265.spec.luau` (5 testes) integrado a `tests/run.luau` → **29/29 verdes** (24 + 5). `verify.ps1` → **5/5 OK** (selene 0/0, stylua, luau-lsp 0/0, rojo build).
- **Entregáveis:** `docs/auditoria/simulacao-economia-v265.md`, `tools/simular_economia.py`, `tools/simulador_economia_v265.py`, `tools/ler_configs_v265.luau`.
- **Status:** Fase 5 concluída; próximo: Fase 6 (UI/UX mobile + acessibilidade + chips de saldo + Admin 4 abas + `Escape` + toggles reais).

## Fase 6 — Refino UI/UX mobile, modais, acessibilidade e preferências reais

- **Horário:** 2026-12-24 06:36 -03:00. Branch `feat/mega-refino-v265` (base F5 `f23afc6`).
- **Entregue e validado:**
  - **Mini-botões + Retenção legíveis no mobile:** `botaoLegado` com `TextScaled` + `UITextSizeConstraint` (11–17), texto 16, contorno; `Retencao` com título 16 / texto 15; `escalaLat` 0.9 (muito pequeno) / 0.95 (pequeno); 667×375 recapturado e aprovado.
  - **Chip de saldo em todos os modais:** novo `SaldoChip` (Ouro/Gemas/Mochila, borda e mochila vermelhas em ≥90%, registry e `atualizarTodos`), garantido em `Hud.janela`, Diário, Santuário, Roleta (âncora 0,0 e X/posição calculados pela escala) e todos os frames `Janela*`; atualização em tempo real validada via `AetherTeste` (54.3K / 8 / 195/200 vermelho).
  - **X e Escape:** X padrão 40×40 (56×56 em touch/pequeno via `ajustarFecharModais`), diário com X maior (22, GothamBlack, cantos 10, AnchorPoint 0,0); Escape fecha Loja pela HUD e o modal de ovo (listener ignora `gameProcessed`).
  - **Exclusividade de modais:** atributo `ModalOvo` fecha modais do HUD quando o ovo abre; `FecharOvoModal` fecha o ovo quando um modal do HUD abre (listener com `WaitForChild` em `task.spawn`). Validado com cliques reais no Studio: Loja→ovo fecha Loja (`vis=[] Ovo=true ModalOvo=true Barra=false Esc=false`); clique real `BtLoja` com ovo aberto fecha ovo e abre Loja; clique `BtMissoes` com Loja aberta troca para Diário sem empilhar.
  - **Avisos de mochila e guia:** `GuiaObjetivo` e dica ficam em vermelho em ≥90%; em 100% popup “Mochila cheia! Venda na Forja para continuar.”; `BtVenderAgora` com verde + contorno dourado em ≥90%; confirmado por seed ao vivo e reset.
  - **Toggles reais em Configurações:** `Preferencias` ganhou `Tremor`, `Particulas`, `Feedback`, `Volume` (1 / 0.75 / 0.5 / 0.25 / 0), persistidos retrocompatíveis em `DataManager`/`GameServer`; `Sons`, `SfxPlayer` e `Effects` respeitam. Config 560×420 em grade de 7 botões + volume, testado ao vivo (Tremor, Volume 100→75%, textos atualizados).
  - **Probabilidades exatas dos ovos:** novo `ProbabilidadesOvo` + `ProbabilidadesOvo` em `EggHatchController` (chips 2 colunas com nome e `%` exatas, ex.: Golem de Rocha 65%, Titã Ancestral 2%) e billboards do `WorldBuilder`; 3 testes novos.
  - **Roleta:** textos de compra encurtados (`1x · 25 Gemas`, `Robux: 19/49/149 · em breve`), `minTexto` via `UiTheme.botao`; `TextFits=true` em todos os botões no desktop e mobile 844/667; capturas finais aprovadas.
  - **Estados vazios e confirmações:** `VazioMissoes` no Diário; `TudoResgatado` em Presentes; confirmação dupla em Excluir Pets (4 s, assinatura ordenada); `JanelaFusao` título “FUSÃO”.
- **Testes/gates:** `lune run tests/run.luau` → **32/32 OK**; `tools/ci/verify.ps1` → **5/5 OK** (selene 0/0, stylua, luau-lsp 0/0, rojo build). Console do Studio: apenas warnings esperados de `DataStore` (place local não publicado).
- **Nota de método:** `require` via `execute_luau` cria uma segunda instância do módulo na VM do console; por isso a exclusividade e o Escape foram validados com entradas reais (cliques OS/MCP e teclado), não apenas por chamadas diretas ao módulo.
- **Vereditos visuais (capturas em `.opencode/screenshots/diagnostico/`):**
  | Arquivo | Fase | Resolução | Analisador | Veredito | Achados |
  |---|---|---|---|---|---|
  | `f6_mobile667_hud_final.png` | F6 | 667×375 | read (crop 1.35×) | APROVADO | Fontes de Retenção e mini-botões legíveis; sem colisão com thumbstick/pulo/“Abrir Códigos”; GRÁTIS dentro da tela (right 650 < 666). |
  | `f6_mobile667_diario_final.png` | F6 | 667×375 | read (crop 1.25×) | APROVADO | Título, chip de saldo, X vermelho 38 px e abas legíveis; marcos em scroll horizontal. |
  | `f6_mobile844_roleta_final.png` | F6 | 844×390 | read (crop 1.05×) | APROVADO | Chip dentro do painel, X 40×40, botões “1x/3x/10x · N Gemas” e Robux completos sem vazar. |
  | `f6_desktop_roleta_final.png` | F6 | 1280×720 (vp 1080×436) | read (crop 1.3×) | APROVADO | Todos os botões `TextFits=true`; Robux e Comprar 10x sem corte; X e chip ok. |
  | `f6_mobile844_hud3.png`, `f6_mobile844_config/presentes/codigos/loja/fusao/diario/diario_missoes.png` | F6 | 844×390 | read (montagem 6× + crops) | APROVADO | Layouts, chips, X, abas, estados vazios e toggles ok. |
  | `f6_desktop_diario.png`, `f6_desktop_config*.png`, `f6_desktop_admin_*.png`, `f6_desktop_ovo_pedra.png` | F6 | 1280×720 | read (crops) | APROVADO | Admin 4 abas (Economia ON/OFF + scroll RECURSOS, Pets/Ovos, Eventos/Meteoro, Teleporte), Config 7 toggles + volume, Diário e ovo com % exatas. |
  - Capturas antigas de iterações (`f6_mobile667_hud_fix.png`, `f6_mobile667_diario.png`, `f6_desktop_roleta.png`, `f6_desktop_roleta_fix.png`) mantidas como histórico; as finais são as listadas acima.
- **Higiene do Studio:** device simulator `QA_844x390`/`QA_667x375` removidos, `StopSimulationAsync` executado, Play encerrado (Studio em Edit).
- **Status:** Fase 6 concluída; próximo: Fase 7 (juice de mineração, retenção, FTUE, eventos).
