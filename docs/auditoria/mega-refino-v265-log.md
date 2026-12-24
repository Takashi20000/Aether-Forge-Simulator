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


## Fase 7 — Juice de mineração, retenção e filtros de pets

- **Horário:** 2026-12-24 07:16 -03:00. Branch `feat/mega-refino-v265` (base F6 `a3f0a84`).
- **Commits:** `dc3f415` `feat(juice)` · `75a3147` `feat(retencao)` · `567fc00` `feat(ux-pets)`.
- **Juice de mineração (`dc3f415`, 7 arquivos, 492+/74−):**
  - Novo `src/shared/Juice.luau` puro (`Combo` 0..60, `Impacto(combo,critico,quebrou)` → Forca/Duracao/EscalaX/Y/Z/Faiscas/Flash, `AmplitudeTremor`, `TamanhoSquash`) + `tests/juice-v265.spec.luau` (3 testes).
  - `Effects.luau` com pools (`poolTela` textos HUD, `pool3d` popups BillboardGui, `poolFlash`, `poolFaisca`, `poolIma` 8 bolinhas neon): `burst`, `flash`, `flutuante`, `popup3d`, `magnet`, `shake` (única conexão RenderStepped, amplitude decrescente, respeita `Preferencias.Tremor`) e `impacto(carga)` (squash no alvo, faíscas, flash, burst+magnet ao quebrar, shake em crítico/quebra/combo≥5).
  - `init.client.luau` chama `Effects.impacto(carga)` em `FloatText`/`Critico`; `GameServer.luau` envia `Alvo`, `Critico`, `Quebrou` nos payloads `AetherFx` de dano e quebra.
- **Retenção (`75a3147`):**
  - Novo `src/shared/Retencao.luau` puro: `RecompensasStreak` (dia 1 +100 Ouro; 2 +250 Ouro; 3 +3 Gemas; 4 +500 Ouro; 5 +5 Gemas; 6 +1000 Ouro; 7 +12 Gemas), `ProximoEstado(streak, ultimoDia, hoje)` em dias UTC com reinício após buraco e ciclo 1..7, `BonusColecao` (+0,5% fragmentos por pet único até 12 = +6%), `ProximoUpgrade` (upgrade mais barato disponível, trata máximo), `PassoFTUE`/`PrecisaOnboarding`/`ConcluirFTUE` (60 s derivados do estado), `DescricaoPremio`.
  - `DataManager.luau`: campos `StreakDias`, `UltimoStreakDia`, `FTUEInicio`, `FTUEConcluido` (defaults + sanitização 0..7/inteiro/booleano) e **correção de `copiaPersistencia`** que descartava `Tremor/Particulas/Feedback/Volume` das Preferências (bug achado na F7).
  - `GameServer.luau`: `Estado` envia `StreakDias`, `BonusColecao`, `FTUERestante`, `FTUEPasso`, `FTUEConcluido`; no join paga o streak 1×/dia e agenda `Aviso` + `DataManager.salvar` (delay 2 s); veterano com progresso pula o tutorial; `extrair` multiplica a base pelo bônus de coleção; `spawnEter` cria `BeaconEter` neon ciano (0,8×32×0,8) com `PointLight` range 26; `spawnMeteor` cria `BeaconMeteoro` laranja (1,2×36×1,2) com `PointLight` range 30, anuncia “METEORO A CAMINHO! Saia da área de impacto.” e destrói os dois no fim do alerta (3 s).
  - Testes: `tests/retencao-v265.spec.luau` (4 testes) + `tests/persistencia-v265.spec.luau` (2 testes de legado v264/roundtrip/sanitização).
- **UX de pets e guia (`567fc00`, `Hud.luau` + `DiarioPanel.luau`, 183+/35−):**
  - `BtFiltroPets` no cabeçalho de `JanelaPets` cicla `Todos → Comum → Incomum → Raro → Epico → Lendario → Equipados` (92×20, texto `Filtro: X`/`Filtro: Equip.`, fonte 8..13, som `ui_click`); cards filtrados ficam ocultos (sem destruir) com `LayoutOrder` contínuo; aviso `FiltroVazio` (“Nenhum pet neste filtro”) quando o inventário tem pets mas o filtro esconde tudo; detalhe mantém seleção visível ou escolhe o primeiro visível.
  - **Correção visual achada no zoom:** `Status` e `Dica` sobrepunham-se no painel de detalhe (pré-existente). `Viewport` 232×190→232×132, rótulos em 140/163/179/196, `Dica` 28 px; fallback (medalhão 84, ícone 56, letra 20..38, aviso 11) redimensionado. Sem colisões no desktop (Status 213,5–223,7; Dica 258,0–277,1; BtFusão 279,8–300,2) e com folga prevista no 667×375 (Dica sobe ~31 px e mantém ~3 px de Status).
  - `GuiaObjetivo`: `GUIA INICIAL (%ds) - <passo>` em azul-claro durante 60 s (contagem via `os.clock() + FTUERestante`); depois mantém prioridades existentes e usa `Retencao.ProximoUpgrade` (“GUIA - Melhore <upgrade> na Bancada de Gear”).
  - `DiarioPanel`: `Resumo` agora “Coleção: 3/12 (25%) · Sequência: 1/7 · Bônus +1,5%” (bônus em vírgula, porcentagem arredondada).
- **Validação funcional (cliques reais no Studio, build novo):** filtro ciclou 7× com resultado objetivo — Comum→Golem de Rocha (lo 1); Incomum→vazio (`fv=true`, lista/detalhe ocultos); Raro→Cristalito; Épico→Guardião de Magma; Lendário→vazio; Equip.→vazio; Todos→3 cards (lo 1,2,3). Seed de 3 pets mudou o guia de “Abra um ovo e ganhe seu primeiro pet” para “Equipe um pet na janela Pets” dentro dos 60 s. `AetherTeste("meteoro")` retornou HP 3000 e `Workspace.MeteoroColossal` presente; `AetherTeste("eter")` criou `BeaconEter` com `PointLight.Range=26`. Join novo pagou Ouro 100 (streak dia 1).
- **Testes/gates:** `lune run tests/run.luau` → **41/41 OK**; `tools/ci/verify.ps1` → **5/5 OK** (selene 0/0, stylua, luau-lsp 0/0, rojo build). Console: só warnings esperados de DataStore (place local).
- **Vereditos visuais (`.opencode/screenshots/tour/`):**
  | Arquivo | Fase | Resolução | Analisador | Veredito | Achados |
  |---|---|---|---|---|---|
  | `f7_desktop_ftue.png` | F7 | 1280×720 (vp 1085×442) | read | APROVADO | Guia “GUIA INICIAL (39s) - Abra um ovo e ganhe seu primeiro pet” em azul; Ouro 100 do streak dia 1; sem sobreposição. Captura refeita após reiniciar o Studio (primeira sessão saiu com frame obsoleto por perda de foco). |
  | `f7_desktop_pets.png` | F7 | 1280×720 | read + crop 2× | APROVADO (após ajuste) | Filtro “Filtro: Todos” legível entre Inventário e SaldoChip; 3 pets semeados; painel de detalhe sem sobreposição após correção (antes Status×Dica colidiam). |
  | `f7_desktop_diario.png` | F7 | 1280×720 | read | APROVADO | “Coleção: 3/12 (25%) · Sequência: 1/7 · Bônus +1,5%” em uma linha acima da barra; abas e marcos legíveis. |
- **Higiene do Studio:** Play encerrado via MCP (`Game Stopped`), Studio em Edit (build `build.rbxlx` 07:13). Devices QA não recriados.
- **Pendências:** validação visual mobile 844×390/667×375 dos novos elementos (filtro, detalhe, Resumo) fica para o tour final da F10; sem backlog novo Tier B/C.
- **Status:** Fase 7 concluída; próximo: Fase 8 (`AnalyticsService` + hardening rate-limit + testes + relatório de performance/segurança).


## Fase 8 — Analytics, performance e segurança de rede

- **Horário:** 2026-12-24 07:35 -03:00. Branch `feat/mega-refino-v265` (base F7 `2b9d6a1`).
- **Commit:** `d39e2a5` `feat(infra): analytics com fila e rate limit granular por acao (F8)` (12 arquivos, 1623+/49−).
- **Analytics (`src/shared/AnalyticsCore.luau`, `src/server/AnalyticsService.luau`):**
  - Wrapper com fila limitada (200), cota local conservadora (`120 + 20×CCU` oficial ÷ 4, piso 30, teto 600/min), dreno em UM `task.spawn` a cada 5 s (lote 40), `pcall` por evento e contadores (Enviados/Falhas/Descartados); no-op dinâmico em Studio/Lune (`RunService:IsStudio()` + serviço ausente).
  - Onboarding único de 8 passos (`LogOnboardingFunnelStepEvent`, monotônico): entrou, quebrou cristal, vendeu, abriu ovo, equipou pet, evoluiu extrator, abriu loja, concluiu tutorial.
  - Funil da Loja (`LogFunnelStepEvent`) com `funnelSessionId` via `HttpService:GenerateGUID(false)` e 4 passos; sessão nova a cada abertura da loja (`LojaAberta` no cliente); aba escolhida via `LojaAba` com whitelist `Gamepasses/Pocoes/Moedas`; compra/roleta marcam tentativa e compra.
  - `LogEconomyEvent` nas fontes/drenos (venda, ovo, extrator, runa, upgrade, código, presente, IAP de Ouro) e `LogCustomEvent` em 21 nomes fechados (sessão, venda, ovo, pets, fusão, gear, rebirth, roleta, código, presente, missão, marco, loja, poções, upgrade, runa, tutorial).
- **Segurança (`src/shared/Validadores.luau`, `src/shared/RateLimit.luau`, `GameServer`, `MonetizationServer`, `AdminService`):**
  - Validadores puros: `NumeroFinito`/`Numero`/`Inteiro`/`Id`/`Positivo`/`Texto` (trim + sem controle + utf8)/`Tabela`/`ListaDeTextos`/`NaWhitelist`.
  - Rate limit granular por jogador/ação (10 buckets: Mine, Sell, Buy, Hatch, Fuse, Spin, Code, Claim, Admin, Teleport) com janela fixa + pausa; mapa cobre todos os 22 literais de `FireServer` do cliente; limpeza no leave e na varredura de 60 s.
  - `AetherEvent`: validações de tipo/tamanho/faixa antes dos handlers (`ComprarOvo` string/`{Ovo,Count 1..3}`, `Pet` tabela, `Fusao` 48, `Runa/Codigo/Upgrade/poções` 32, `Presente` id 1..20, missões/marco 64, `Preferencias.Volume` 0..1, `AdminComando` 32, `Roleta.Giros` 1..100).
  - `MonetizationCmd`: rate limit por jogador, `Simular` exige `{Chave,Ligado}`, `Comprar` exige chave existente.
  - `AdminService`: `userIdValido` via `Validadores.Id`; `PodeAdmin` via `Validadores.NaWhitelist`.
  - `AetherTeste`: já nasce só em `if RunService:IsStudio()`; guarda interna extra no `OnServerInvoke`.
- **Testes/gates:** `lune run tests/run.luau` → **60/60 OK** (19 novos em `tests/analytics-seguranca-v265.spec.luau`); `tools/ci/verify.ps1` → **5/5 OK** (selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK). Corrigidos no caminho: parâmetro `agora` morto em `AnalyticsCore.Processar` e `local janela` perdido na edição do handler.
- **Relatório:** `docs/auditoria/performance-e-seguranca-v265.md` (pontos quentes, custo do analytics, superfície de remotes, tabela de rate limit, validadores, backlog Tier B/C).
- **Status:** Fase 8 concluída; próximo: Fase 9 (pipeline SFX + Blender v5).


## Fase 9 — Pipeline SFX (auditoria de sinal + mapeamento de IDs) e Blender v5

- **Horário:** 2026-12-24 07:54 -03:00. Branch `feat/mega-refino-v265` (base F8 `be073ee`).
- **SFX (`tools/preparar_sfx_upload.py`):**
  - `Medicao` ganhou `rms_db`, `piso_ruido_db`, `snr_db` e `clipping`. O piso de ruído é calculado por PCM s16le mono decodificado (`medir_sinal`): média de energia dos 10% quadros de 10 ms mais baixos; `astats` foi descartado porque em clipes curtos (ex.: `ui_toggle`, 0,059 s) reportava piso igual ao pico (-1,4 dBFS, falso positivo).
  - Novas opções `--max-tail-click` (padrão 0,08 s), `--piso-ruido-max` (-40 dBFS), `--snr-minimo` (20 dB) e `--config-sfx`. O plano corta cauda residual acima de `max-tail-click`; a auditoria antes/depois reprova clipping, piso alto, SNR baixo, silêncio inicial/cauda residual. Dry-run corrigido para só cortar início quando `>= 0,10 s` e fim quando `>= 0,10 s` ou `> max-tail-click`.
  - Relatório `docs/tooling/sfx-upload-comparativo.md` regenerado (121 linhas) com tabela de qualidade de sinal, seção **Schema do SfxPlayer** (15 eventos, categoria, pitch aleatório, volume/cooldown, ADR-006) e seção **Mapeamento de IDs Roblox**.
  - Execução real 9/15: exit 0, 0 problemas, 143.093 B em 9 arquivos (originais 196.046 B), 4 cópias byte a byte, 5 trimados, 1 normalizado (+18,10 dB em `ui_toggle`); RMS depois entre -27,5 e -18,2 dB, piso entre -82,6 e -50,2 dBFS, SNR entre 48,8 e 77,4 dB, sem clipping, picos <= -1,0 dBFS. **9/9 SHA-256 dos originais intactos.**
- **Mapeamento de IDs (`tools/mapear_sfx_ids.py`, novo):** só aceita `roblox_asset_id` inteiro positivo (`^[0-9]+$` > 0; rejeita `rbxassetid://`, vazio, 0, texto), grava apenas `Id = "rbxassetid://<id>"` do evento correspondente em `src/shared/config/SfxConfig.luau` com `--aplicar` (padrão dry-run), bloqueia conflito sem `--forcar` e não grava quando não há IDs prontos. Testado com manifesto/config temporários (`%TEMP%`): dry-run sem escrita, aplicar 2 IDs, conflito bloqueado, `--forcar` sobrescreve, inválidos ignorados. Dry-run no manifesto real: 15 PENDENTES, 0 alterações (config intocada). `py_compile` OK.
- **Checklist final:** novo `docs/tooling/checklist-final-15-sfx.md` (9→15/15: aguardar janela 21:05 BRT sem `--baixar`, escuta/aprovação humana, preparo/dry-run, upload com aprovação via `subir_sfx_roblox.py` ou Creator Dashboard, mapear IDs, playtest); aviso no topo de `checklist-upload-sfx.md` apontando para o guia novo; `pipeline-sfxmint.md` atualizado (flags, resultados, ressalva Tier C: `subir_sfx_roblox.py` envia os originais, não a pasta `upload/`).
- **Blender v5 (`tools/blender_pipeline/gerar_artefatos.py`):**
  - Argparse `--variante {v4,v5}` (padrão **v5**) lido após `--`; saídas v5 com sufixo: `minicristal_eter_v5.glb/.fbx`, `minerador_teste_v5.fbx`, `aether_forge_blender_teste_v5.blend`, `blender_test_render_v5.png`, `blender_closeup_mao_v5_{frente,lado,traseiro}.png`, `blender_anim_minerar_v5_contato.png`, `blender_resumo_v5.json`. Arquivos v4 (23/12) preservados sem sobrescrita.
  - **Polegar opositor:** `LuvaPolegar` (0,036×0,075×0,055 m, bevel 9 mm/2 segmentos, `Hand_R`) na face direita do cabo; `validar_folga_luva_cabo` exige a peça e mede `folga_polegar`: **0,0015 m** (regra `0 < folga <= 2 mm`), dedos mantidos em 2,0 mm. Corpo: **1.608 tris** (v4 1.500; +108), 1,27×0,852×1,698 m (~4,54×3,04×6,06 studs), 9 ossos.
  - **Animação `minerar`:** bug real de botas afundando (até -0,063 m no frame 12) corrigido com `Root.local.y` positivo por chave (f1 0,015; f8 0,0125; f12 0,024; f18 0,019; f24 0,017; f30 0,015). Nova `validar_altura_minerar` avalia depsgraph em passos de 0,5 frame (1..30) e reprova `min_z < -0,002 m`; resultado **`min_z_m = 0.000169`** no frame 10.
  - **Blender 5.3 / limpeza:** guards `if node_tree is None: use_nodes = True` em Material e World também em `limpar_meshy.py` (3 pontos) e `gerar_cristal_eter_instavel.py` (1 ponto); typo `correcao_escala_roblog` → `correcao_escala_roblox`; `renderizar_anim_minerar_contato` renderiza frame 12 com câmera 3/4 dedicada. Log `gerar_v5.log` com exit 0 e sem `DeprecationWarning`.
  - Exportações: GLB asset 57.188 B; FBX asset 37.228 B; FBX rig 220.460 B (`contem_idle=true`, `contem_minerar=true`); blend 149.688 B.
- **Docs novas/atualizadas:** `docs/tooling/revisao-blender-v5.md` (auditoria do `MinicristalEter`: 744 tris, 2,533×2,533×2,539 m = ~9,05×9,05×9,07 studs, 7 materiais = 7 draw calls anotado como atenção Tier C, base Z=0, GLB/FBX presentes; comparação v4×v5; riscos) e `docs/tooling/pipeline-blender.md` (status v5, comandos, tabela de saídas, seção 4.2).
- **Testes/gates:** `python -m py_compile` OK nos 5 scripts Python novos/editados; `tools/ci/verify.ps1` → **5/5 OK** (selene 0/0, stylua, luau-lsp 0/0, rojo build); `lune run tests/run.luau` → **OK: 60 testes passaram**.
- **Vereditos visuais (Blender v5, 1280×720, `debug_screenshots/tooling/`):**
  | Arquivo | Fase | Resolução | Analisador | Veredito | Achados objetivos |
  |---|---|---|---|---|---|
  | `blender_test_render_v5.png` | F9 | 1280×720 | read | APROVADO | Minicristal à esquerda (base octogonal, aros dourados, espinhos ciano/roxos) e minerador com picareta à direita; enquadramento limpo, sem cortes/artefatos. |
  | `blender_closeup_mao_v5_frente.png` | F9 | 1280×720 | read + zoom 2× | APROVADO | 4 dedos arredondados sobre o cabo e polegar opositor escuro visível à direita da empunhadura, sem atravessar cabo/palma; folga 1,5 mm medida no script. |
  | `blender_closeup_mao_v5_lado.png` | F9 | 1280×720 | read + zoom 2× | APROVADO | Perfil lateral evidencia o polegar como bloco arredondado separado ao lado do cabo junto ao pomo, oposto aos dedos; sem clipping. |
  | `blender_closeup_mao_v5_traseiro.png` | F9 | 1280×720 | read + zoom 2× | APROVADO | Vista traseira: dedos alinhados e polegar visível abaixo/à esquerda da empunhadura; ponta de cristal da picareta íntegra. |
  | `blender_anim_minerar_v5_contato.png` | F9 | 1280×720 | read | APROVADO | Frame 12 de `minerar`: pose de golpe inclinada, ambas as botas apoiadas no chão com sombra coerente, sem afundamento (`min_z = +0,000169 m`). |
- **Pendências/Tier C:** consolidar materiais do Minicristal (7 draw calls); validar escala no 3D Importer em sandbox quando os binários v5 forem usados em jogo; `idle` ainda sem validação automática de piso; scripts `limpar_meshy`/`gerar_cristal_eter_instavel` só receberam guards (renders não regerados); `subir_sfx_roblox.py` envia originais em vez da pasta `upload/`; 6 SFX restantes dependem da janela SFXMint 21:05 BRT (24/12) e aprovação humana.
- **Status:** Fase 9 concluída; próximo: Fase 10 (tour visual Studio desktop/mobile/Admin com capturas `*_v265mega.png` + consolidação da suíte Lune 60 testes; F11 docs/vault/Obsidian; F12 gates finais e push; sem publish/merge).

## Fase 10 — Tour visual Studio (desktop, mobile, Admin), correções de UI e suíte Lune consolidada

- **Horário:** 2026-12-24 08:44 -03:00. Branch `feat/mega-refino-v265` (base F9 `7594c79`).
- **Suíte Lune consolidada:** `lune run tests/run.luau` → **OK: 60 testes passaram** (22 originais + F4 2 + F5 5 + F6 3 + F7 6 + F8 19 + F9 0 + specs agregadas; supera a meta de 40).
- **Playtest real no Studio (2 builds):**
  - Build 08:16 (após correção de Poções): Play com `build.rbxlx`, conta de teste `Tugossauro`; seed via `AetherTeste:InvokeServer("seed", {...})` (54K Ouro, 80 Gemas, 45/200 Mochila, 3 pets: Golem de Rocha Normal, Cristalito Dourado, Guardião de Magma Normal → coleção 3/12, bônus +1,5%). Tour desktop, Admin (4 abas), mineração real com loop de `AetherTeste("extrair")` e capturas mobile 844×390/667×375 via `StudioDeviceSimulatorService` (`QA_844x390` e `QA_667x375` criados temporariamente, `Enum.DeviceForm.Phone`). Depois de capturar Pets no 667×375, um bloqueante apareceu: sobreposição no painel de detalhe.
  - Build final (após correção de Pets): Studio reiniciado com o build novo, Play, seed idêntico, devices `QA_667x375`/`QA_844x390` reaplicados e **Pets recapturado nos 3 tamanhos** (667×375, 844×390 e desktop) no build final; os demais quadros não são tocados pelo diff de Pets e permanecem válidos do build 08:16. Play encerrado via MCP, Studio em Edit.
- **Bugs visuais encontrados e corrigidos (F10):**
  - **BLOQUEANTE — botões de Poções truncados (`COMPRAR 7G/20G/...` cortados):** em `src/client/Hud.luau`, `atualizarPocoesLoja` e a criação dos cards sobrescreviam `TextScaled=false`/`TextSize=13`/`TextWrapped=false`/`TextTruncate=AtEnd`, vencendo o `TextScaled`+`UITextSizeConstraint` do `UiTheme.botao`. Correção: removidas as sobrescritas e `minTexto` de `btComprar`/`btAtivar` reduzido de 13 para 11. Verificado no desktop e no mobile 844×390: todos os 10 preços completos (`7G/20G/5G/14G/8G/22G/6G/16G/4G/10G`) + `ESGOTADO` legíveis.
  - **BLOQUEANTE — detalhe de Pets sobreposto no mobile 667×375:** o layout de detalhe fora calibrado só para desktop na F7; no 667×375 (altura de design ~270) `Nome/Raridade/Multiplicador/Status/Dica` e `ABRIR FUSÃO` colidiam e a `Dica` subia por cima de `Status`. Correção: novo `ajustarLayoutDetalhePet(detalhe)` responsivo em `Hud.luau` (limiar `h >= 286` mantém o layout desktop completo; abaixo disso usa modo compacto com Viewport proporcional `alturaVp = clamp(alturaConteudo - alturaRotulos - 4, 0, 132)`, largura `alturaVp*232/132`, rótulos empilhados com `UITextSizeConstraint`, `Dica` oculta e `BtFusão` ancorado embaixo; 3 faixas de densidade ≥205/≥155/<155), chamado em `montarDetalhePet` (3 caminhos), no `AbsoluteSize` do detalhe, em `aplicarLayoutResponsivo` (JanelaPets 0,78×0,92 em `pequeno`, 0,76×0,80 no desktop), segunda passada em `Hud.criar` e em `Hud.alternar`. Verificado no build final: 667 (layout compacto, Viewport 232×132 proporcional, 4 rótulos + botão sem colisão, 3 cards visíveis em grade 2×2), 844 (layout completo, Dica em 2 linhas, sem overposição) e desktop (layout completo, 3 cards em linha).
  - **Nota honesta:** o log da F7 dizia que o encaixe 667×375 estava \"previsto\"; o teste real da F10 mostrou a sobreposição e ela foi corrigida aqui.
- **Método de captura:** `tools/capturar_studio.ps1` via wrapper temporário `foco_captura.ps1` (foco forçado + janela 1280×720 16:9; `var` e `widescreen-16x9` reportados); screenshots em `.opencode/screenshots/tour/*_v265mega.png` (gitignored). Mouse MCP `user_mouse_input` não responde sob `StudioDeviceSimulatorService` (cursor travado em 859,178); cliques reais no mobile foram feitos por helper OS temporário (`clique_os.ps1`: `SetCursorPos` + `mouse_event` LEFTDOWN/UP) com mapeamento empírico da tela do device dentro da janela: `QA_844x390` x0=83, escala 921/844; `QA_667x375` x0=164, escala 755/667; y0=211, escala 425/390 (844) e 425/375 (667), offset +78 px de inset. No desktop, cliques MCP por `instance_path`, teclado real para `One` (equipar extrator) e `E` no Altar de Rebirth (após teleporte real do servidor para perto do altar).
- **Validação funcional real no Studio:** Loja com abas Gamepasses/Poções/Moedas; Diário alternando Coleção/Missões (Resumo `Coleção: 3/12 (25%) · Sequência: 1/7 · Bônus +1,5%`; carrossel horizontal de marcos); Pets abrindo com 3 cards, filtro `Todos`, detalhe sincronizado, `ABRIR FUSÃO`; Fusão com estado vazio e receitas; Runas com 2 runas e preços; Config com 7 toggles reais e versão `Aether Forge · v2.5.5`; Rebirth aberto por tecla E no altar (bloqueado por falta de nível, requisitos exibidos); Admin nas 4 abas com linha selecionável + `BarraAcao.BtPrincipal` (Voo admin ativado com toast e dica, depois desativado); mineração real com texto flutuante `COMBO x10` + `QUEBROU! +7 Fragmentos`, partículas de burst, banner de combo, toast de quebra, avisos de mochila 185/200 e `GUIA · Mochila cheia: venda na Forja`.
- **Higiene do Studio/limpeza:** `StudioDeviceSimulatorService:StopSimulationAsync()` executado; `RemoveDeviceAsync("QA_844x390")` e `RemoveDeviceAsync("QA_667x375")` OK; `GetDeviceAsync()="default"`, nenhum device `QA_*` restante. Console: apenas os 2 warnings esperados de `DataStore` (place local não publicado): `[DataManager] GetDataStore falhou ...` e `[AdminService] GetDataStore falhou ... Whitelist em memória.`. Play encerrado (`Game Stopped`), Studio em Edit.
- **Testes/gates:** `tools/ci/verify.ps1` → **5/5 OK** (rojo sourcemap, selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK) após a correção de Pets; `lune run tests/run.luau` → **OK: 60 testes passaram**.
- **Vereditos visuais — Desktop (1280×720 janela Studio, viewport 1096×452; `.opencode/screenshots/tour/`):**
  | Arquivo | Fase | Resolução | Analisador | Veredito | Achados objetivos |
  |---|---|---|---|---|---|
  | `desktop_hud_idle_v265mega.png` | F10 | 1280×720 | read | APROVADO | Estado inicial: Ouro 100, Gemas 0, Mochila 0/200, Nv.1 Aprendiz, Retenção (x3 ouro/x3 XP, próximo rebirth Nv.1/10 100/10K), GUIA INICIAL (25s) “Abra um ovo e ganhe seu primeiro pet”, 9 botões + ADM, prompt `[E] Abrir Códigos`; sem sobreposição. Hotbar nativa CoreGui “1 Extrator Enferrujado” no rodapé é do Studio, não do HUD. |
  | `desktop_loja_gamepasses_v265mega.png` | F10 | 1280×720 | read | APROVADO (nota) | 6 cards (Botas Aladas, Mochila Dupla, Ímã Etéreo, Mestre da Forja, Dobro XP, Dobro Ouro) com selos POPULAR/MELHOR VALOR, abas, SaldoChip 54K/80/45/200, X, “Ver todos os passes”, sem cortes. Nota: conta de teste Studio aparece com `POSSUI` em todos (fallback de posse do Studio, comportamento pré-existente). |
  | `desktop_loja_pocoes_v265mega.png` | F10 | 1280×720 | read | **APROVADO (correção confirmada)** | 10 cards em 2 colunas; todos os botões completos: `COMPRAR 7G/20G/5G/14G/8G/22G/6G/16G/4G/10G` e `ESGOTADO` legíveis, sem truncamento nem sobreposição; SaldoChip e scrollbar OK. |
  | `desktop_loja_moedas_v265mega.png` | F10 | 1280×720 | read | APROVADO | 6 pacotes `EM BREVE` (Punhado 5K, Bolsa 15K, Baú 45K POPULAR, Cofre 120K, Tesouro 280K, Fortuna 750K MELHOR VALOR) com Ref. Robux; aviso “Pacotes de moedas com Robux chegam em breve — compras ainda indisponíveis.”; sem sobreposição. |
  | `desktop_pets_v265mega.png` | F10 (build final) | 1280×720 | read + zoom | APROVADO | Modal 639×362 com 3 cards em linha, detalhe completo (Viewport com modelo, Cristalito, Raro ★★★☆☆ / Dourado, Multiplicador x3, No inventário, Dica em 2 linhas, ABRIR FUSÃO), filtro `Filtro: Todos`, sem sobreposição; HUD de fundo em modo compacto por viewport 452 de altura (esperado). |
  | `desktop_fusao_v265mega.png` | F10 | 1280×720 | read | APROVADO | Título FUSÃO, SaldoChip, X; receitas “3x Normal → 1x Dourado” e “3x Dourado → 1x Etéreo”; estado vazio “Nenhum trio pronto ainda” + dica; rodapé explicativo. |
  | `desktop_diario_colecao_v265mega.png` | F10 | 1280×720 | read | APROVADO | Abas Coleção/Missões; Resumo “Coleção: 3/12 (25%) · Sequência: 1/7 · Bônus +1,5%”, barra de progresso, marcos 1/1 (+500 Ouro) e 3/3 (+10 Gemas) `RESGATAR`, 3/6 (Poção), 3/9 (+25 Gemas) e 3/12 (Poção) `BLOQUEADO`, cards trancados `???`, scrollbar. |
  | `desktop_diario_missoes_v265mega.png` | F10 | 1280×720 | read | APROVADO | CAPÍTULO 1 · Despertar no Núcleo Abissal; 4 missões com barras (100/2500 Ouro, nível 5 1/5, Zona 2 0/1, abrir ovo de Pedra 0/1), `+5 Gemas`, `EM PROGRESSO`, scrollbar. |
  | `desktop_rebirth_v265mega.png` | F10 | 1280×720 | read | APROVADO | Aberto por tecla E real no Altar: `ALTAR DE REBIRTH · R0`, Nível 1/10, Ouro 54K/10K, Atual x1,00 → Após x1,50, `+10 Gemas · +0,50x permanente`, lista zera/mantém, `Falta: 9 níveis`, `REBIRTH BLOQUEADO`; prompt `[E] Rebirth` visível ao fundo. |
  | `desktop_runas_v265mega.png` | F10 | 1280×720 | read | APROVADO | Runa da Sorte (+10% raros/lendários, 10 gemas) e Runa de Velocidade (+5% movimento, 8 gemas), botões `Comprar`, rodapé “Compra única: a runa fica ativa no perfil para sempre.”; sem cortes. |
  | `desktop_config_v265mega.png` | F10 | 1280×720 | read | APROVADO | 7 toggles verdes (Som, Volume 100%, Números de dano, Tremor, Partículas, Auto-feedback, Guia), versão `Aether Forge · v2.5.5`, nota de preferências salvas no perfil; sem sobreposição. |
  | `desktop_admin_economia_on_v265mega.png` | F10 | 1280×720 | read | APROVADO | PAINEL ADM com abas Economia/Pets-Ovos/Eventos-Meteoro/Teleporte; `Voo admin · Ativado` destacado e `Atravessar paredes · Desativado`; RECURSOS com Ouro/Gemas/Fragmentos/XP; barra de ação “Voo admin / Estado atual: Ativado · WASD para voar... / Desativar”; toast “Voo admin ativado (velocidade 100)”. |
  | `desktop_admin_pets_v265mega.png` | F10 | 1280×720 | read | APROVADO | Aba Pets/Ovos com linhas Golem de Rocha, Cristalito, Guardião de Magma, Titã Ancestral...; barra de ação “Selecione um item da lista... Aguardando”; scrollbar. |
  | `desktop_admin_eventos_v265mega.png` | F10 | 1280×720 | read | APROVADO (nota) | Aba Eventos/Meteoro com Disparar meteoro (zona), Ativar frenesi global (5 min), Quebrar cristais da zona, Respawnar cristais da zona, Recarregar eventos; última linha parcialmente sob a barra de ação (rolável); scrollbar. |
  | `desktop_admin_teleporte_v265mega.png` | F10 | 1280×720 | read | APROVADO (nota) | Aba Teleporte com Zona 1/2/3, Praça Central, Forja - Zona 1...; última linha parcialmente sob a barra de ação (rolável); scrollbar. |
  | `desktop_mineracao_juice_v265mega.png` | F10 | 1280×720 | read | APROVADO | Mineração real: `COMBO x10` grande dourado + `QUEBROU! +7 Fragmentos` flutuantes, partículas de burst, banner “COMBO x10 · +3 fragmentos”, toast “Cristal quebrado: +7 fragmentos”, `Mochila 185/200` e aviso vermelho “Mochila cheia: venda na Forja” / `GUIA · Mochila cheia: venda na Forja`, prompt `[E] Extrair Fragmentos`, `FORJA / Vender Fragmentos` no mundo; popup transitório cruza a caixa de HP do cristal (aceitável, ~1 s). |
- **Vereditos visuais — Mobile (tela simulada 844×390 / 667×375 dentro da janela 1280×720; `.opencode/screenshots/tour/`):**
  | Arquivo | Fase | Resolução | Analisador | Veredito | Achados objetivos |
  |---|---|---|---|---|---|
  | `mobile_844x390_hud_v265mega.png` | F10 | 844×390 (vp 843×370) | read | APROVADO | Device `QA_844x390` (touch=true, teclado=false): ADM + Retenção, SaldoChip 54K/80/x3/Rebirth 0/Nv.1/XP 0/100/COMBO x10, grade de 12 botões em 3 colunas legível, GUIA “Venda os fragmentos na Forja”, Mochila 45/200; sem colisão com hotbar nativa. |
  | `mobile_844x390_loja_v265mega.png` | F10 | 844×390 | read | APROVADO | Loja aberta por clique real OS; abas, SaldoChip 54K/80/45/200, X vermelho; 6 cards de Moedas `EM BREVE`, selos POPULAR/MELHOR VALOR, aviso; modais 639×275 cabem na tela; scrollbar. |
  | `mobile_844x390_loja_pocoes_v265mega.png` | F10 | 844×390 | read | **APROVADO (correção confirmada)** | Aba Poções por clique real; cards Dano/Ouro/Sorte +50%/+100% com `COMPRAR 7G/20G/5G/14G/8G/22G` e `ESGOTADO` completos; sem truncamento; scrollbar. |
  | `mobile_844x390_pets_v265mega.png` | F10 (build final) | 844×390 | read + zoom | APROVADO (nota) | 3 cards em linha, detalhe completo sem sobreposição (Cristalito, Raro ★★★☆☆ / Dourado, Multiplicador x3, No inventário, Dica em 2 linhas, ABRIR FUSÃO); nota: fonte da Dica pequena (~8 px físicos), legível. |
  | `mobile_667x375_hud_v265mega.png` | F10 | 667×375 (vp 666×355) | read + crops | APROVADO | Device `QA_667x375` (touch=true): ADM + Retenção, SaldoChip 54K/80/x3/Rebirth 0/Nv.1/COMBO x10/XP 0/100, grade de 12 botões legível (Roleta larga com selo GRÁTIS), GUIA + Mochila 45/200; crops 2×/3× sem corte ou sobreposição no HUD. |
  | `mobile_667x375_diario_v265mega.png` | F10 | 667×375 | read | APROVADO | Diário por clique real OS; modal 479×225, título, SaldoChip, X; aba Missões ativa, Capítulo 1 com 2 linhas visíveis e terceira sob o fold (rolável); legível. |
  | `mobile_667x375_diario_colecao_v265mega.png` | F10 | 667×375 | read | APROVADO (nota) | Resumo “Coleção: 3/12 (25%) · Sequência: 1/7 · Bônus +1,5%” em uma linha, barra, marcos (1/1 e 3/3 RESGATAR, 3/6 BLOQUEADO); 4º card parcial à direita é carrossel horizontal com scrollbar (esperado, não é corte). |
  | `mobile_667x375_pets_v265mega.png` | F10 (build final) | 667×375 | read + zoom | **APROVADO (correção confirmada)** | Após correção: Viewport compacto 232×132 proporcional com modelo, 4 rótulos empilhados sem sobreposição (Nome, Raridade, Multiplicador, Status), botão ABRIR FUSÃO livre, 3 cards visíveis em 2×2, rodapé com 3 botões, SaldoChip; nome “Guardião de...” truncado no 3º card (nota menor aceitável). |
- **Vereditos visuais — Blender v5 (F9, `debug_screenshots/tooling/`, 1280×720):**
  | Arquivo | Fase | Resolução | Analisador | Veredito | Achados objetivos |
  |---|---|---|---|---|---|
  | `blender_test_render_v5.png` | F9 | 1280×720 | read | APROVADO | Minicristal à esquerda e minerador com picareta à direita; enquadramento limpo, sem artefatos. (Detalhes na Fase 9.) |
  | `blender_closeup_mao_v5_frente.png` | F9 | 1280×720 | read | APROVADO | Polegar opositor visível à direita da empunhadura, dedos sem atravessar cabo/palma; folga 1,5 mm no script. |
  | `blender_closeup_mao_v5_lado.png` | F9 | 1280×720 | read | APROVADO | Perfil lateral mostra o polegar separado do cabo, oposto aos dedos; sem clipping. |
  | `blender_closeup_mao_v5_traseiro.png` | F9 | 1280×720 | read | APROVADO | Dedos alinhados e polegar visível na vista traseira; ponta da picareta íntegra. |
  | `blender_anim_minerar_v5_contato.png` | F9 | 1280×720 | read | APROVADO | Frame 12 de `minerar` com botas apoiadas no chão, sem afundamento (`min_z = +0,000169 m`). |
- **Itens menores documentados (não bloqueantes):** hotbar nativa CoreGui no rodapé central durante Play no Studio (não é HUD do jogo); conta Studio com `POSSUI` nos 6 passes; nome do 3º card de pet truncado no 667; última linha das abas Eventos/Teleporte do Admin parcialmente sob a barra de ação (rolável); rótulo da lista do Admin pode ficar 1 frame defasado após alternar Voo; Dica do detalhe de Pets pequena no 844; carrossel horizontal de marcos no Diário mobile.
- **Status:** Fase 10 concluída; próximo: Fase 11 (docs/vault/Obsidian/crew) e Fase 12 (gates finais e push; sem publish/merge).
