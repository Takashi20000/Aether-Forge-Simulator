---
id: auditoria-mega-refino-v265
tipo: auditoria
dominio: qa
status: ativo
versao_ref: v264
atualizado_em: 2026-12-26
arquivos_fonte: [docs/auditoria/mega-refino-v265-log.md, docs/auditoria/revisao-hud-v265.md, docs/auditoria/pente-fino-src-v265.md, docs/auditoria/simulacao-economia-v265.md, docs/auditoria/cenarios-pacing-rebirth-v265.md, docs/auditoria/performance-e-seguranca-v265.md, docs/tooling/avaliacao-mcps-2026.md, docs/tooling/revisao-blender-v5.md, docs/tooling/checklist-final-15-sfx.md, docs/vault/70_Roadmap_e_Producao/RFC-Mega-Pesquisa-e-Melhorias-v265+.md, src/shared/HudLayout.luau, src/shared/ValidacaoMineracao.luau, src/shared/config/PlayerStats.luau, tests/hud-layout-v265.spec.luau, tests/bugfix-spawn-meteoro.spec.luau, tools/simular_pacing_rebirth.py, tools/simular_economia.py]
tags: [qa, auditoria, roadmap, bugfix]
---

# Auditoria Mega Refino v265

Maratona autônoma **F1–F12** na branch `feat/mega-refino-v265` (base `d9b8f8d`, 24/12/2026). **v264 (`5d2da70`) segue publicada e congelada**; a v265 foi mergeada por fast-forward na `main` em `a7e8c08` (branch `feat/mega-refino-v265` preservada em `a7e8c08`), **ainda não publicada** (`tools/publicar_roblox.py` não executado). `ClientAnimationController.client.luau` intocado; `Config.PacotesMoeda` com 6 pacotes `EM BREVE`; 10 originais CC0 em `assets/sfx/` intactos (10/10 SHA-256; 10/15 baixados).

- Voltar: [[MOC - QA e Auditorias]] · [[MOC - Roadmap]] · [[000 - Home Aether Forge]]
- Plano: [[RFC-Mega-Pesquisa-e-Melhorias-v265+]] (matriz ICE de 40 iniciativas) · Índice de aprendizados: [[Licoes Aprendidas e Bugs Resolvidos]]

## Linha do tempo

| Fase | Entrega principal | Evidência |
|---|---|---|
| F1 | Baseline, trava SFX e inventário | `docs/auditoria/mega-refino-v265-log.md` (Fase 1) |
| F2 | Auditoria de MCPs, plugins e ferramentas | `docs/tooling/avaliacao-mcps-2026.md` |
| F3 | Pesquisa 2026 e RFC com matriz ICE | [[RFC-Mega-Pesquisa-e-Melhorias-v265+]] |
| F4 | Pente-fino de `src/`: 0 crítico, 3 ALTO e 5 MÉDIO corrigidos | `docs/auditoria/pente-fino-src-v265.md` |
| F5 | Simulador econômico determinístico (3 perfis) e 5 fórmulas corrigidas | `docs/auditoria/simulacao-economia-v265.md` |
| F6 | UI/UX mobile, SaldoChip, Escape, toggles reais e Admin 4 abas | `docs/auditoria/mega-refino-v265-log.md` (Fase 6) |
| F7 | Juice de mineração, streak/FTUE/coleção e filtros de Pets | `docs/auditoria/mega-refino-v265-log.md` (Fase 7) |
| F8 | Analytics com fila/cota, validadores e rate limit granulares | `docs/auditoria/performance-e-seguranca-v265.md` |
| F9 | Pipeline SFX (piso/SNR PCM, mapeamento dry-run) e Blender v5 | `docs/tooling/revisao-blender-v5.md`, `docs/tooling/checklist-final-15-sfx.md` |
| F10 | Tour visual real desktop/mobile/Admin e suíte Lune 60 testes | `docs/auditoria/mega-refino-v265-log.md` (Fase 10) |
| F11 | Vault sincronizada, cards ERR/WIN, Crew e Obsidian | este documento |
| F12 | Gates finais, handoff e push da branch (sem publish/merge) | `PROJECT_STATE.md`, `DEVLOG.md` |

## Bugfix pós-F12 (24/12/2026, branch `feat/mega-refino-v265`)

- **ERR-028 (spawn inicial):** `aoEntrar` aguardava `DataManager.carregar`/`Monetization.carregar` antes de conectar `CharacterAdded`; o fallback só chamava `aposPersonagem`, a velocidade era calculada antes do cache de Game Passes e `reconstruirPets` ficava no listener perdido. `CharacterAdded` também dispara antes de o modelo entrar no Workspace. Correção: `PlayerStats.WalkSpeed` puro (base + upgrades, bônus de poção, `PassoVeloz` ×1,3, cap 44), `Monetization.aoMudar`, `Economy.ReconciliarPetsEquipados` idempotente, `aguardarPersonagemNoMundo` + `prepararPersonagem` (atributo `AetherPreparado`), listener único, fallback para personagem existente e guard `entrando` contra chamada dupla de `aoEntrar`. Pets salvos em `PetsEquipados` são recriados; inventário não é auto-equipado e lista vazia continua vazia (`Desequipar Todos`). Pets dão Ouro/XP, não entram no WalkSpeed; Runa de Velocidade só reduz cooldown de mineração.
- **ERR-029 (Meteoro):** `danificarMeteoro` não validava Tool/extrator, tier, jogador vivo nem cooldown; `extrair` repetia a checagem inline e `agoraCooldown` mutava antes dos gates de raridade. Os cristais comuns e o `CristalEterInstavel` já exigiam Tool no Character, mas com brechas de vivo/expiração/cooldown. Correção: `ValidacaoMineracao.luau` puro (`EhExtrator`, `SelecionarFerramenta` ignorando Backpack, `Validar` com motivos `sem_perfil/jogador_morto/sem_extrator/extrator_invalido/alvo_inativo/fora_alcance/cooldown`), usado por `extrair`, `danificarMeteoro` e pelo roteamento de `AetherEvent "Extrair"` para o meteoro; cooldown só é gravado depois de aprovar; alertas `SemExtrator` no cliente.
- **Testes:** `tests/bugfix-spawn-meteoro.spec.luau` com **17 testes novos** (2 `PlayerStats`, 2 `ReconciliarPetsEquipados`, 13 `ValidacaoMineracao`), suíte Lune em **77/77**.
- **Play real (sem reset):** `WalkSpeed` 20 (Upgrades.Velocidade=2, passes off) → 26 ao ligar `PassoVeloz`; 2 pets no Workspace (`Pet_Golem de Rocha_Normal`, `Pet_Cristalito_Dourado`) e UI `Equipados: 2 / 3` → `2 / 5`; seed repetido manteve 2 modelos; após respawn `WalkSpeed=26`, `AetherPreparado=true`, Patente/Rastro/Aura e tool restaurados, 2 pets sem duplicar. No Meteoro sem extrator (só Backpack): tecla E → toast `⚠️ Equipe seu Extrator na mão para minerar o meteoro!` + banner `⛏️ Equipe o Extrator (slot 1)`, HP 3000 intacto e recompensas 2500/50/0/0; exploit remoto 4× `AetherEvent:FireServer("Extrair", part)` → HP 3000, zero recompensa. Com extrator equipado: E → HP 3000→2900; com HP de teste 100, E → destruído e recompensa +1000 Ouro, +4 Gemas, +50 Fragmentos, +100 XP (nível 1→2). Console final: só 2 avisos esperados de DataStore local. Play encerrado em Edit.
- **Relatório visual (3/3, 1280×720, `.opencode/screenshots/tour/`):** `bugfix_spawn_sem_reset.png` (read: 2 pets visíveis, hotbar Extrator, sem reset); `bugfix_meteoro_sem_extrator.png` (read: toast + banner, hotbar sem equipar, HP 3000/3000); `bugfix_meteoro_com_extrator.png` (read: extrator equipado, label 2000/3000, prompt `[E] Minerar Meteoro`). Tabela completa no log mestre.

## Correções de impacto

- **F4 (ALTO):** `GiftsColetados` resetado por sessão no join; perfis retidos após falha ao sair salvos por `DataManager.perfisPendentes()`; requisito de Ouro do 30º Rebirth limitado a `9e15`. MÉDIO: Rebirth imune a NaN/inf, pet do Meteoro respeita capacidade, admin reconcilia Tool/stats/patente, XP sanitizado e nível limitado a 1000.
- **F5 (economia):** venda passa a aplicar passes (`Economy.OuroVenda`); recompensa do Meteoro deixa de multiplicar pelo Poder cru (`PoderMeteoro`/`RecompensaMeteoro`); marco de combo pago só ao avançar (`AvancarCombo`/`BonusMarcoCombo`); gate do Éter unificado em `RequiredTier = 3`; Ouro dos 12 pets alinhado à faixa e ranking por `MultiplicadorPet`.
- **F7/F10 (UI):** SaldoChip em todos os modais, `Escape` e X ampliado, confirmação dupla em exclusão de pets, filtro e estados vazios de Pets, FTUE 60 s e streak 7 dias. Na F10 foram achados e corrigidos dois bloqueantes reais: botões de Poções truncados no desktop/mobile e detalhe de Pets sobreposto no 667×375 (layout compacto adaptativo `ajustarLayoutDetalhePet`).
- **F8/F9:** analytics no-op em Studio/Lune com cota conservadora; 10 buckets de rate limit cobrindo os 22 literais de `FireServer`; pipeline SFX mede piso/SNR em PCM e só mapeia IDs positivos; Blender v5 preserva v4, adiciona polegar opositor e valida botas no depsgraph (`min_z = +0,000169 m`).

## Números-chave

- **Economia (pós-correção):** Casual R16 (73 h), Engajado R21 (148 h), Power R25 (270 h); Rebirth 10 em Casual dia 22/261 min, Engajado dia 2/52 min, Power dia 1/8 min; venda Power ×220.095.402; roleta EV 396 Ouro/giro Z1; pacotes 6 `EM BREVE` monotônicos (172,41 → 375,19 Ouro/R$).
- **Testes e gates:** suíte Lune **92 testes** (15 novos do HUD v2 + 17 do bugfix); `verify.ps1` 5/5; `auditar_projeto.py` 8/8; `atualizar_vault.py --check` OK (`136 notas`, 31 ERR, 22 WIN, 0 órfãs); `verificar_handoff.ps1` HANDOFF OK.
- **Tour visual:** 16 capturas desktop, 8 mobile (844×390 e 667×375, 4 modais mobile), 5 renders Blender v5, 3 prints do bugfix (`bugfix_*`) e 14 prints HUD v2 (`*_hudv2.png`), todas inspecionadas e com veredito no log.
- **SFX:** 10/15 prontos (24/12 a tarefa das 21:05 baixou `roulette_tick` → 10/15 e recebeu HTTP 429; 25/12 baixou 0 e recebeu HTTP 429; faltam 5/15: `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`). O teto mensal de 10 downloads via API/MCP do SFXMint foi atingido, então a automação não fecha 15/15 neste ciclo (depende de renovação de cota/período ou fonte manual); `tools/preparar_sfx_upload.py` já preparou as 10 cópias em `assets/sfx/upload/` (203.194 B → 147.570 B; 10 SHA-256 originais intactos) e `tools/subir_sfx_roblox.py` passou a ler essa pasta por padrão em dry-run com alerta dos 5 faltantes. Textos de UI corrigidos: Runas (Runa de Velocidade descreve a redução real de 25% no cooldown de mineração, lida de `Config.Runas.Velocidade.Bonus`) e Config (`Aether Forge · v265 (pré-publish)` via `GameConfig.VersaoExibicao`); prints `desktop_runas_copy_fix.png` e `desktop_config_versao_fix.png` aprovados.

## HUD v2 (26/12/2026)

- **Escopo:** revisão visual completa do HUD na branch `feat/mega-refino-v265` (base `0ebe4bb`), detalhada em `docs/auditoria/revisao-hud-v265.md`. `tools/publicar_roblox.py` não executado; sem merge na `main`; v264 (`5d2da70`) publicada/congelada; `ClientAnimationController.client.luau` intocado; 6 pacotes `EM BREVE`; SFXMint 10/15 sem consumo de cota.
- **Diagnóstico:** hierarquia visual/identidade (simulador estilizado de alta leitura; CTAs primários × secundários), tamanho físico pós-`UIScale` (`EscalaGlobal` 0.68/0.7496/0.859; 0 literais <12 px em `src/client`), faixas/`ZIndex`/`DisplayOrder`, problemas dos prints antigos e 4 regressões descobertas na rodada; `Config.Versao="2.5.5"` não lido em runtime × `Config.VersaoExibicao="Aether Forge · v265 (pré-publish)"` único exibido no HUD.
- **Implementação:** novo helper puro `src/shared/HudLayout.luau` (`distribuirTopo`, `distribuirRodape`, `estadoMochila`, `regraBadge`, `escalaGlobal`, `geometriaTopo`, `textoEfetivo`, `deslocamentoPrompt`, `deslocamentoPromptBaixo`, `larguraBanner`, `guiaAcimaDaMochila`) + 15 testes novos (`tests/hud-layout-v265.spec.luau`, suíte **92/92**). `BarraTopo` nítida com XP animada e `Combo` no topo direito; mochila progressiva (≥75% atenção, ≥90% alerta, 100% cheia) com `Vender Agora` realçado/pulsante só com Mestre da Forja; `BarraTopo`+Backpack nativas ocultas em modais e restauradas ao fechar/respawn; clusters harmonizados; nudge do prompt `[E]` contra topo (folga 4) e faixa inferior (folga 6), com fix do sinal `pixelsPorStud = umStudAbaixo.Y - base.Y`; alerta entra por baixo e faz refresh no lugar; `popup3d` 7→13 studs, `COMBO` de tela em Y 0.58; `Etiqueta` do Meteoro acima do topo da rocha; Admin com padding/CanvasSize; supressão de `ChipsBuffs` vazios/em conflito e do guia quando o toast invade em touch (`guiaAcimaDaMochila`). Achado `TextScaled` × `TextWrapped`: `ajustarLinhaUnica` (`TextService:GetTextSize`, fonte fixa) + `reajustarTextosTopo`.
- **Auditoria numérica e prints:** Play real em desktop `default` (vp 1096×452), 1280×720, tablet 1024×768, 844×390 e 667×375; pares AABB críticos sem colisão (topo×prompt 4.1 px em 844/667; banner 124.4..148.5 com 10.5 px livre do cluster; toast 159.8..191.1 com guia suprimido e 18.8 px até a mochila; guia×mochila 6.4–8.2 px; Admin última linha 250.0/249.8 × `BarraAcao` 275.7); `TextFits=true` nos labels do topo/botões. 14 prints `*_hudv2.png` em `.opencode/screenshots/tour/` aprovados (12 obrigatórios + 2 extras) por leitura direta + `execute_luau` (sem `analisar_print.py`). Regressões OK: Bug 1 reset sem duplicados (`WalkSpeed 20.8`, `PetsTotal=3`), Bug 2 extrator obrigatório + `SemExtrator`, Runa de Velocidade sem alterar `WalkSpeed`, `VersaoExibicao` no Config, `ProcessReceipt` inerte, console só com 2 avisos DataStore.
- **Gates/limpeza:** `verify.ps1` 5/5 (`luau-lsp 0/0`), Lune 92/92, `auditar_projeto.py` 8/8 (`Manifesto SFX (10/15)`, `PacotesMoeda 6/0/false`), `atualizar_vault.py --check` `VAULT_OK ... orfas=0`, `--analise-grafo` 0 divergências, `--resumo-agente` <560 tokens, `verificar_handoff.ps1` `HANDOFF OK`, diff de `ClientAnimationController.client.luau` vazio, SHA-256 dos 10 originais intactos. Devices `QA_*` removidos, Play encerrado, Studio em Edit; 509 `_tmp*` + 34 `_crop*` limpos. Commit `feat(hud): revisao visual completa, contraste mobile, faixas sem colisao e polimento final` + push `origin feat/mega-refino-v265`; merge-base `d9b8f8d`.
- **Aprendizados:** [[ERR-030 - TextScaled com TextWrapped forcado quebrava linhas e cortava textos do HUD]], [[ERR-031 - Nudge do prompt com sinal invertido e faixas touch sem supressao]], [[WIN-022 - HUD v2 com auditoria numerica multi-viewport e 92 testes puros]].

## Fechamento na main e pacing de Rebirth (26/12/2026)

- **Merge/push:** `feat/mega-refino-v265` → `main` por fast-forward em `a7e8c08f829065960c58f1416c6c1366d7da42a5` + `git push origin main` (branch preservada). v264 (`5d2da70`) continua publicada/congelada; **v265 não publicada** (`tools/publicar_roblox.py` não executado).
- **Task SFXMint:** `AetherForge-SFXMint-Daily` → `State=Disabled` em 26/12/2026 20:16:10 -03:00 (pausada antes da janela das 21:05 para não gastar cota em HTTP 429). Reativar depois: `Enable-ScheduledTask -TaskName "AetherForge-SFXMint-Daily"`. Nenhuma cota gasta; 10 originais CC0 com SHA-256 intactos.
- **Incidente EOL:** checkout CRLF + `stylua.toml` (`line_endings="Unix"`) fez `stylua` falhar; working tree de `src/` normalizada para LF + `git add --renormalize -- src`, staged diff vazio e blobs inalterados; `verify.ps1` 5/5 e Lune 92/92 na `main`.
- **Estudo de pacing (read-only; `src/` não editado):** novo `docs/auditoria/cenarios-pacing-rebirth-v265.md` + `tools/simular_pacing_rebirth.py`. Baseline R16/R21/R25; Equilibrado (`C=3,2`) piora o late (R14/R17/R20); Sustentado (`C=2,0`, `b=0,65`) destrava R30 mas colapsa o early e aumenta pacotes em 25%; **Híbrido recomendado (`C=3,0` até n=10, `C_final=1,8` depois, `b=0,50`)** → Casual R17, Engajado R25 (R20 d34, R25 d233), Power R30 (R20 d2, R25 d7, R30 d91), R1 idêntico. Diffs propostos em `GameConfig.luau`/`Economy.luau` **não aplicados**.
- **Vereditos F5:** `VenderAgora` = conveniência saudável (perde −9,09% na Z2 e −20,00% na Z3 vs forja; só explicitar na UI); ovos superiores = +32,4% EV Ouro Pedra→Cósmico por 100× de preço, valor real em XP/raridade, sem mudança agora; 6 Pacotes de Moeda monotônicos e sem inversão em todos os cenários, melhor `moedas_6`, seguem `EM BREVE` (`developerProductId=0`, `ativo=false`).
- **SFX/roteiro pré-publish:** `docs/tooling/checklist-final-15-sfx.md` reescrito (estado 10/15; 5 faltantes; 2 caminhos — reativar task após renovação mensal ou 5 CC0 manuais + `preparar_sfx_upload.py`; escuta obrigatória `ui_toggle` +18,10 dB/59 ms e `ui_click` 1,115 s/pico −1,0 dBFS; sequência upload → preencher `roblox_asset_id` → `mapear_sfx_ids.py` dry-run → `--aplicar`; remover ` (pré-publish)` em `GameConfig.luau:7` só no dia do publish; divergência `ui_select` dry-run 1,131 s vs 0,858 s em 2 passadas documentada). 3 dry-runs rodados sem gasto de cota.
- **Gates:** `python -m py_compile tools/simular_pacing_rebirth.py` exit 0; `verify.ps1` 5/5; Lune 92/92; `auditar_projeto.py` 8/8 (`Manifesto SFX (10/15)`); vault `VAULT_OK ... orfas=0`; `--analise-grafo` 0 divergências; `--resumo-agente` <560 tokens; `verificar_handoff.ps1` `HANDOFF OK`; `ClientAnimationController.client.luau` sem diff desde `5d2da70`.
- **Aprendizado (determinismo):** o desempate de pets em `S.equipar` usava hash de string (varia por processo); o runner de pacing usa `(mult_pet × estágio, nome)` e reproduz o baseline sem variação. O simulador original não foi alterado.

## Pendências e Tier B/C

- **Manual/humano:** ouvir e aprovar os SFX após 15/15; upload e mapeamento de IDs; criar os 6 Developer Products no Creator Hub; autorizar publish futuro (nunca automático).
- **Tier B/C (RFC):** Developer Products ativos, roleta em Robux, eventos cross-server, StreamingEnabled, schema v3, lock distribuído, i18n, gamepad/console, acessibilidade ampliada, PolicyService e live-ops.
- **Achados menores da F10:** nome do 3º card de pet truncado no 667×375; última linha de Admin Eventos/Teleporte sob a barra de ação (rolável); rótulo do Admin pode ficar 1 frame defasado; hotbar CoreGui nativa no Play do Studio não é HUD do jogo.
- **Dívida técnica registrada:** consolidar 7 materiais do Minicristal; validar escala v5 no 3D Importer em sandbox; flush final de analytics em `BindToClose`; HUD de MicroProfiler com 100+ pets; rate limit distribuído.

## Ligações

- [[MOC - QA e Auditorias]] · [[MOC - Roadmap]] · [[RFC-Mega-Pesquisa-e-Melhorias-v265+]] · [[Auditoria Tecnica Pos-v263]]
- [[ERR-024 - Pocoes truncadas e detalhe de Pets sobreposto no mobile]] · [[ERR-025 - Cinco formulas economicas erradas inflavam ou bloqueavam progresso]] · [[ERR-026 - Presentes travados, perfis retidos e admin sem reconciliacao]] · [[ERR-027 - Cliques MCP inertes no Device Simulator e encaixe mobile so previsto]]
- [[WIN-017 - Simulador deterministico de 3 perfis le configs reais via Lune]] · [[WIN-018 - Analytics com fila e cota conservadora mais validadores e rate limit puros]] · [[WIN-019 - Auditoria PCM de piso e SNR com mapeamento de IDs SFX em dry-run]] · [[WIN-020 - Variante v5 nao destrutiva com validacao de depsgraph]]
- [[ERR-028 - Spawn inicial sem velocidade e pets ate o primeiro reset]] · [[ERR-029 - Meteoro mineravel sem extrator na mao e brechas no validador]] · [[WIN-021 - Validador puro de mineracao e reconciliacao idempotente com Play real]]
