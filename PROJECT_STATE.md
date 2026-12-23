
### 23/12/2026 - Veredito Second Brain 3/3: llm-wiki, Crew e escrita SHA-256 (base `f75a8f3`)

- **Agente:** OpenCode (principal, execução autônoma). **Status:** `VEREDITO_SECOND_BRAIN_3_REPOS_APLICADO_NAO_PUBLICADO`; **v263 (`3cce5c0`) permanece publicada e intocada**; `src/`/Luau de produção intocados (`ClientAnimationController` intacto); `tools/publicar_roblox.py` **não executado**; SFXMint sem consumo de cota (6/15; tarefa 21:05 BRT intacta); clones externos em `C:\Projetos\_refs_obsidian\` (fora do repo); `.env`, chaves, tokens, `data.json`, `.obsidian/plugins/`, `.crew.lock`, `.crew-readers/`, `.crew-writers/`, `debug_screenshots/` e `assets/refs-ui/` fora do commit.
- **Fase 1 (clones + plugins):** `alirezarezvani/claude-skills`, `eugeniughelbur/obsidian-second-brain`, `AgriciDaniel/claude-obsidian` clonados em modo leitura fora do repo. Auditoria do Obsidian 1.16.2: só `lihfolk-graph` ativo em `community-plugins.json`; 9 plugins instalados e desabilitados (`advanced-canvas`, `copilot`, `dataview`, `homepage`, `obsidian-local-rest-api`, `omnisearch`, `realclaudian`, `second-brain`, `terminal`) — sem Copilot+Claudian juntos, sem plugin Git auto-commit, sem Linter ativo; `.gitignore` reforçado para `.obsidian/data.json`, `.obsidian/plugins/*/data.json`, `data.json` e estado Crew (`.crew.lock`, `.crew-readers/`, `.crew-writers/`).
- **Fase 2 (`llm-wiki`):** skill de apoio instalada fora do repo em `~/.config/opencode/skills/llm-wiki/` e `~/.claude/skills/llm-wiki/` (só `SKILL.md`, references, templates, licença/atribuição MIT; sem scripts). Camada raw imutável `docs/vault/95_Fontes_Brutas/README.md`; `--analise-grafo` read-only em `tools/atualizar_vault.py` (120 notas, 1190 links, 881 válidos, 1 componente, 0 folhas/sinks, 0 stale, 105 termos recorrentes sem nota, 1 divergência real: log `3/15` em `Pipeline SFXMint e Manifesto.md:65`). Checklist semântico `wiki-linter` na seção 9 do guia.
- **Fase 3 (`obsidian-second-brain`):** apenas `scripts/crew.py` portado para `tools/crew.py` (stdlib, UTF-8, `.crew.lock`, escrita atômica; `setup`/hooks/`--hook`/`osb_env` removidos). Teste nativo em `docs/vault/50_Memoria_e_Decisoes/Crew/`: registro de 23/12 gravado, `show --new` como `codex` leu o registro, lição `L1` criada como `open` (decisão humana `keep`/`drop` pendente; nenhum `keep` executado). Fora: plugin/48 comandos, `OBSIDIAN_VAULT_PATH`, `validate-ai-first.sh`, `obsidian-bg-agent.sh`, `obsidian-idle-save.sh`, `vault-first-nudge.sh`. Protocolo `/obsidian-challenge` leve documentado no Context Router, `AGENTS.md` §8 e `CLAUDE.md` (Crew + challenge pré-mudança).
- **Fase 4 (`claude-obsidian`):** não instalado; restrição registrada (`UNSUPPORTED_PLATFORM` no Windows nativo, escrita exige WSL). Padrão absorvido no `atualizar_vault.py`: `--dry-run` + `PLANO_SHA256`, `--aprovar-sha256`, revalidação SHA-256 por arquivo, staging atômico `os.replace` + `fsync` e rollback. Testes reais: dry-run sem alterar bytes; `--aprovar-sha256` errado rejeitado (exit 1) e correto aplicou (`c47df66c…` antes do apply); idempotência OK; sandbox temporário validou conflito externo (aborta sem sobrescrever) e rollback no meio do lote.
- **Fase 5 (vault e docs):** nova nota `docs/vault/80_Biblioteca_Externa/Referencia Second Brain e LLM Wiki.md` e READMEs `95_Fontes_Brutas/README.md`/`Crew/README.md`, todos linkados em Context Router/MOC/Home (0 órfãs); `PROJECT_STATE.md`/`DEVLOG.md` atualizados; `FRONTEIRA_GITLOG` mantido em `395ca28`.
- **Validação:** `py_compile tools/atualizar_vault.py tools/crew.py` OK; `--check` → `VAULT_OK notas=120 links=1190 tags=26 canvas=4 templates=7 adrs=12 err=23 win=16 orfas=0 json=OK sincronizado=OK`; `--resumo-agente` 2.511 chars / 628 tokens (<650); `--licoes` 10 domínios OK (maior `agentes` ~445 tokens <450); `tools/ci/verify.ps1` 5/5; `tools/verificar_handoff.ps1` HANDOFF OK; `src/` sem diff.
- **Próximos passos:** revisar a lição `L1` do Crew (`keep`/`drop` é decisão humana); aguardar SFXMint 21:05 BRT (6/15 → até 9/15); publish continua manual e só com aprovação explícita.

### 23/12/2026 - Maratona pós-v263 (Fases 1–7): UI, hardening, pipeline híbrido, áudio, vault v4.2, smoke desktop/mobile e capturas v6 (base `0502eb6`)

- **Agente:** OpenCode (principal, execução autônoma). **Status:** `MARATONA_POS_V263_FASES_1_7_CONCLUIDAS_NAO_PUBLICADO`; **v263 (`3cce5c0`) permanece publicada e intocada**; `src/client/ClientAnimationController.client.luau` intocado (ADR-003); `tools/publicar_roblox.py` **não executado**; `Config.PacotesMoeda` segue com 6 pacotes `EM BREVE` (`developerProductId = 0`, `ativo = false`); SFXMint sem consumo de cota (6/15; tarefa 21:05 BRT mantida); nenhum ID/hash/métrica inventado; `.env`, chaves, logs, binários, `debug_screenshots/`, `.obsidian/workspace*.json` e `assets/refs-ui/` fora do commit.
- **Fase 1 (`f2d33e9` fix(ui)):** contraste e tipografia mínima 12 px no HUD (`Hud.luau`, `UiTheme.EscalaToque`), selo `MELHOR VALOR` 136 px em Loja > Moedas, `DiarioPanel` com 5º marco completo e abas contrastadas, `AdminPanel` com Ativar/Desativar e contraste, mensagens de estado no `AdminService`.
- **Fase 2 (`f0ccae1` fix(core)):** hardening de `GameServer`, `DataManager`, `AdminService.persistir`, `BoostService`, `RoletaService.OuroDaZona`, `Economy`/`MonetizationConfig` e `PortalController`; suíte Lune `tests/run.luau` (10/10) com `tests/economia.spec.luau`/`tests/harness.luau`; `tools/auditar_projeto.py` (8 verificações, `RESULTADO: OK`); relatório `docs/qa/auditoria_tecnica_pos_v263.md`.
- **Fase 3 (`601692a` feat(blender)):** `tools/blender_pipeline/limpar_meshy.py` (presets + `--preserve-rig`; headless pet 31.600→1.940 tris, criatura 31.600→7.760 tris), `MineradorCorpo` v4 (1.500 tris, folga 2 mm nos dedos), `docs/tooling/pipeline-hibrido-meshy.md`, seção 7 em `pipeline-blender.md` e `gerar_artefatos.py`.
- **Fase 4 (`395ca28` docs(sfx)):** `docs/tooling/auditoria_sfx_6_15.md`, `docs/tooling/checklist-upload-sfx.md` e seção 7 em `pipeline-sfxmint.md`; `SfxPlayer.tocar` devolve `true` em cooldown (não aciona mais o som legado); cota SFXMint 6/15 intacta.
- **Fase 5 (`3f00a86` docs(vault)):** Vault/Obsidian v4.2 (`VAULT_OK notas=117 links=1170 tags=25 canvas=4 templates=7 adrs=12 err=23 win=16 orfas=0`): Home com callout `[!aether-trava]` e 5 cards 3+2, CSS escopado v4.2 em `.obsidian/snippets/zz-aether-forge-palette.css`, novas notas `Pipeline Hibrido Meshy e Blender` e `Auditoria Tecnica Pos-v263`, cards `ERR-022`, `ERR-023`, `WIN-013`..`WIN-016`, MOCs/Context Router/Catálogo/Lições/guia Obsidian atualizados; `memory-graph` sincronizado.
- **Fase 6 (`1a5a362` fix(ui)):** smoke no build final `build.rbxlx` (16.573.022 B) com `SfxPlayer` confirmado em Edit e Play real; 12 capturas desktop 1280×720 (HUD, Loja Gamepasses/Poções/Moedas, Diário Coleção/Missões, Admin Desativado/Ativado, Pets, Roleta, Rebirth, Config) em `debug_screenshots/maratona_pos_v263/` (ignoradas); correção real do layout mobile em `Hud.luau` (`alturaGuiUtil = (vp.Y - GuiService:GetGuiInset().Y) / escalaGui` + `topoDireitaFisico`; 667×375 com gap 6,7 px e 844×390 com gap 52,7 px entre `BarraTopo` e `Botoes`), capturas `mobile_667x375_hud.png`/`mobile_844x390_hud.png` revisadas; Console final apenas 2 avisos esperados de DataStore do place local (repetidos em 2 Plays), sem erros; Device Simulator limpo (`StopSimulationAsync`, default, `RemoveDeviceAsync`); Play encerrado em Edit sem salvar/publicar.
- **Fase 7 (capturas Obsidian v6):** `debug_screenshots/tooling/obsidian_vault_home_v6.png` (Home v4.2 com Trava Ativa 3+2), extra `obsidian_vault_home_v6_topo.png` (contadores 117 notas/23 ERR/16 WIN) e `obsidian_vault_graph_v6.png` (grafo; após reiniciar Obsidian 1.16.2 e capturar via CDP — ERR-021); `.obsidian/graph.json` sem alteração.
- **Validação final:** `py_compile` OK (9 scripts: `atualizar_vault.py`, `auditar_projeto.py`, `auto_loop.py`, `limpar_meshy.py`, `gerar_artefatos.py`, `gerar_cristal_eter_instavel.py`, `validar_vault.py`, `sfxmint_fetch.py`, `subir_sfx_roblox.py`); `atualizar_vault.py --check` `VAULT_OK notas=117 links=1170 tags=25 canvas=4 templates=7 adrs=12 err=23 win=16 orfas=0 json=OK sincronizado=OK`; `--licoes` nos 10 domínios < 450 tokens (maior `agentes` ~445); `--resumo-agente` 2.424 chars/~606 tokens (<650); `auditar_projeto.py` `OK (8 verificações)`; `tools/ci/verify.ps1` 5/5; `verificar_handoff.ps1` `HANDOFF OK`; `lune run tests/run.luau` 10/10.
- **Arquivos do repo (commits `f2d33e9` → `f0ccae1` → `601692a` → `395ca28` → `3f00a86` → `1a5a362`):** `src/client/{Hud.luau,UiTheme.luau,SfxPlayer.luau,gameplay/AdminPanel.luau,gameplay/PortalController.luau,ui/DiarioPanel.luau}`, `src/server/{GameServer.luau,DataManager.luau,core/AdminService.luau,core/BoostService.luau,core/RoletaService.luau}`, `src/shared/{Economy.luau,MonetizationConfig.luau}`, `tests/{run.luau,harness.luau,economia.spec.luau}`, `tools/{atualizar_vault.py,auditar_projeto.py,blender_pipeline/limpar_meshy.py,blender_pipeline/gerar_artefatos.py}`, `docs/qa/auditoria_tecnica_pos_v263.md`, `docs/tooling/{pipeline-hibrido-meshy.md,pipeline-blender.md,pipeline-sfxmint.md,auditoria_sfx_6_15.md,checklist-upload-sfx.md,guia-obsidian.md}`, `docs/vault/**` (117 notas), `.obsidian/snippets/zz-aether-forge-palette.css`, `assets/blender_src/README.md`, `PROJECT_STATE.md`, `DEVLOG.md`. Fora do commit: `assets/refs-ui/`, `debug_screenshots/`, `build.rbxlx`/`sourcemap.json`, logs, `.env`, `.obsidian/workspace*.json`, `.obsidian/plugins/`.
- **Próximos passos:** aguardar a tarefa SFXMint 21:05 BRT baixar os 9 sons restantes (15/15), ouvir/aprovar e só então subir IDs reais; criar os 6 Developer Products no Creator Hub (`developerProductId`/`ativo = true` apenas no publish aprovado) e implementar `ProcessReceipt` idempotente com `Config.calcularOuroPacote`; importar `cristal_eter_instavel.glb` v3.1/`MineradorCorpo` v4 em sandbox; publicar a próxima versão somente com aprovação explícita (v263 segue no ar).

### 23/12/2026 - Rodada consolidada pós-v263: SFXMint 6/15, Obsidian v4.1, Cristal v3.1 e smoke Studio (base `0502eb6`)

- **Agente:** OpenCode (principal, execução autônoma). **Status:** `POS_V263_SFX_6_15_OBSIDIAN_V41_CRISTAL_V31_SMOKE_OK_NAO_PUBLICADO`; **v263 (`3cce5c0`) permanece publicada e intocada**; `src/` e todos os `.luau` de produção (incluindo `src/client/ClientAnimationController.client.luau`) intocados; `tools/publicar_roblox.py` **não executado**; SFXMint sem consumo de cota (6/15 prontos; reset 21:05 BRT); `.env`, chaves, logs, binários, prints e `assets/refs-ui/` fora do commit.
- **SFXMint (auditoria + docs):** `python tools/sfxmint_fetch.py --status` confirmou **6/15 prontos** (`ui_click.ogg` 29.032 B, `ui_toggle.ogg` 16.009 B, `ui_notify.ogg` 34.453 B, `ui_success.ogg` 18.056 B, `ui_error.mp3` 6.730 B, `ui_select.ogg` 31.452 B) e **9/15 faltando** (`mine_hit, egg_shake, egg_hatch, roulette_tick, roulette_win, fusion_complete, rebirth_fanfare, sell_coins, potion_use`). `assets/sfx/manifesto_sfx.json` atualizado pela automação (`gerado_em: 2026-12-23T03:53:15Z`, `arquivo_baixado:true`/`bytes` nos 6). Log: 22/12 21:05 baixou 3 (HTTP 429), 23/12 **00:53:15** execução extra baixou 0 (HTTP 429). Auditoria da tarefa `AetherForge-SFXMint-Daily`: **sem trigger duplicado** — uma única `CalendarTrigger` diária `2026-12-22T21:05:00-03:00`, `DaysInterval=1`, `StartWhenAvailable=true`, `MultipleInstancesPolicy=IgnoreNew`, `ExecutionTimeLimit=PT15M`; `LastRunTime=22/12/2026 21:05:00`, `LastTaskResult=0`, `NextRunTime=23/12/2026 21:05:00`, `NumberOfMissedRuns=0`; log `Microsoft-Windows-TaskScheduler/Operational` desabilitado (`IsEnabled=False`), então o caller de 00:53 não é rastreável — conclusão provável: execução manual/externa de `tools/sfxmint_daily.ps1`, não catch-up; tarefa mantida sem alteração. Docs alinhados em `docs/tooling/pipeline-sfxmint.md`, `assets/sfx/README.md`, `docs/vault/40_Arte_3D_e_Audio/{Pipeline SFXMint e Manifesto,Proximos Ciclos Pos-v263}.md`, `ERR-014`, `WIN-005`, `WIN-002`, `ADR-006` e Linha do Tempo.
- **Obsidian/Home v4.1:** `000 - Home Aether Forge.md` com callout superior em linha única (`Painel de comando · v263 (3cce5c0) publicada e congelada · vault v2.3 / Obsidian v4.1 local (sem publish)`), **`Acesso Rápido` 3×3 (9 rotas)** e novo `## História e Aprendizados` em callout `[!aether-historia]` **2×2** com os 4 cards históricos (Linha do Tempo, Lições, Registro, Absorção); marcadores `%% AUTO %%` ocultos em Live Preview (`.cm-comment`), sem duplicar `Status Atual`. `zz-aether-forge-palette.css` com cor/ícone/grade 2×2 escopada e atenuação do grafo/lua/nebulosa/estrelas. `.obsidian/graph.json`: `textFadeMultiplier=-0.2`, `repelStrength=20`, `linkStrength=0.7`, `linkDistance=190`, `centerStrength=0.35`, `scale=0.7076001764364019` (zoom salvo pelo Obsidian), `search: path:docs/vault/`. `docs/tooling/guia-obsidian.md` atualizado (109 notas/1.085 wikilinks/25 tags/4 canvas/7 templates/12 ADRs/21 ERR/12 WIN/33 cards, caminho `C:\\Apps\\Obsidian\\Obsidian.exe`, filtro opcional de leitura `path:docs/vault/ -file:\"ERR-\" -file:\"WIN-\"`, `.obsidian/plugins/` e `data.json` ignorados via `git check-ignore -v`). Capturas reais no Obsidian 1.16.2 (reiniciado após quirk de reload preto): `debug_screenshots/tooling/obsidian_vault_home_v5.png`, `obsidian_vault_home_v5_historia.png` e `obsidian_vault_graph_v5.png` (ignoradas).
- **Blender `CristalEterInstavel` v3.1 (sem clipping):** `tools/blender_pipeline/gerar_cristal_eter_instavel.py` com anel `centro=(0,0,3,55 studs)`, rotação `(16°,-10°,0°)`, `raio_maior=6,35 studs`, `secao=0,14 studs`, runas no novo raio e validação obrigatória `_analisar_folga_anel` (recorta triângulos dos obstáculos na faixa inclinada e lança `RuntimeError` se folga ≤ 0 antes de juntar/exportar/renderizar). Métricas pós-escala 1.15: **1.170 tris, 659 vértices, 6 materiais, 4,099×4,009×3,229 m = 14,64×14,32×11,53 studs**, base `Z=0`, **pivô XY `[0,0]`** (recentralizado), UV `UVMap` 2.658 loops; folga: raio interno anel 2,0128 m, runas 1,9520 m, meia faixa 0,078 m, maior obstáculo na faixa 1,8185 m, `folga_anel_m=0,1943`, `folga_orbitas_m=0,1335`, **`folga_minima_m=0,1335`** (crítico `EspigaoEter4`), `aprovado=true`; QA `candidato_pronto_para_sandbox`. Cena comparativa importa `MinicristalEter`/`MineradorCorpo` com `delta_location` e luz AREA `Comparativo_LuzMinerador` (700 W). Saídas ignoradas: GLB 95.440 B, FBX 59.100 B, blend 127.909 B; renders 1280×720 `blender_cristal_instavel_v3_1.png` (1.036.390 B), `_alt.png` (1.017.426 B), `_lado.png` (1.049.805 B), `_topo.png` (1.124.655 B), `_comparativo.png` (1.012.886 B) e resumo `blender_cristal_instavel_resumo.json`, todos inspecionados visualmente. `gerar_artefatos.py`, `MineradorCorpo` e picareta intocados; Catálogo de Assets 3D, Pipeline Blender e Skills, `docs/tooling/pipeline-blender.md` e `assets/blender_src/README.md` atualizados.
- **Vault (lacunas ERR/WIN):** `ERR-001` fechado com fonte explícita `fonte: memória/conversa anterior (03/12/2026)`, `Chave=\"PassoVeloz\"`, `Nome=\"Botas Aladas\"` (notação `BotasAladas`; `src/shared/MonetizationConfig.luau:23-24`), `GamePassId=2109209383` e ADR-010; `ERR-008` atualizado para `resolvido` v3.1 (folga 0,1335 m, renders multiângulo); novo `ERR-021` (`agentes`, quirk Obsidian 1.16.2: reload pode deixar janela preta e exigir reiniciar) e novo `WIN-012` (`blender`, folga geométrica + multiângulo); `Licoes Aprendidas e Bugs Resolvidos.md` com **21 ERR / 12 WIN** e links; `Registro de Diretrizes e Principios`, `Absorcao do Cofre Legado e Relatorios`, `Linha do Tempo Completa do Projeto` e `MOC - Memoria e ADRs` alinhados.
- **Smoke test Studio (build novo):** `tools/ci/verify.ps1` gerou `build.rbxlx` novo (16.557.963 B, 23/12 01:48:19; ignorado); place antigo em memória (PID 29020) foi encerrado sem salvar; após relogin manual do usuário no Studio, `open_place(build.rbxlx)` abriu o build novo. Em **Edit**, `StarterPlayer.StarterPlayerScripts.Client.SfxPlayer` confirmado (ModuleScript), além de `AdminPanel`/`DiarioPanel`. Em Play via MCP: `AdminPanel > Voo admin` alternou **Ativado** (`Voo admin · Ativado`, dica `Estado atual: Ativado`, botão `Desligar`) e **Desativado** (`Voo admin · Desativado`, botão `Ligar`), final Desativado; `DiarioPanel` mostrou o 5º marco `Descubra 12 pets (todos)` com recompensa **`Poção Sorte +50% (15min)`** (0/12 bloqueado); `Loja > Moedas` mostrou **6 cards**: Punhado de Ouro 5K / `Ref. 29 Robux` / `EM BREVE`; Bolsa de Ouro 15K / `Ref. 79 Robux` / `EM BREVE`; Baú de Ouro 45K / `Ref. 199 Robux` / `EM BREVE` / `POPULAR`; Cofre da Forja 120K / `Ref. 449 Robux` / `EM BREVE`; Tesouro de Éter 280K / `Ref. 899 Robux` / `EM BREVE`; Fortuna Celestial 750K / `Ref. 1.999 Robux` / `EM BREVE` / `MELHOR VALOR`; config real `ativo=false`, `developerProductId=0`, refs 29/79/199/449/899/1999 e `Config.calcularOuroPacote` R0/R1 = 5.000/7.500, 15.000/22.500, 45.000/67.500, 120.000/180.000, 280.000/420.000, 750.000/1.125.000 (escala Rebirth 1,5×). `SfxPlayer.tocar(evento)` para os 15 eventos retornou `false` nos 15 sem erro, sem sons `Sfx_*` criados (`SoundService` só `Clique1`, `Clique2`). Play final limpo no Output: apenas 2 avisos esperados de DataStore do place local não publicado (`[DataManager]` e `[AdminService]`), nenhum erro/aviso de SfxPlayer/Admin/Diário/Loja. Play encerrado (`start_stop_play(false)`), Studio em **Edit**, sem salvar e sem publicar; capturas 1687×949 (16:9) em `debug_screenshots/smoke_v263/`: `smoke_admin_ativado.png` (746.215 B), `smoke_admin_desativado.png` (776.859 B), `smoke_diario_colecao.png` (752.798 B), `smoke_loja_moedas.png` (794.580 B), inspecionadas e fora do commit.
- **Validação:** `python -m py_compile tools/blender_pipeline/gerar_cristal_eter_instavel.py tools/atualizar_vault.py` OK; `python tools/atualizar_vault.py` idempotente (`notas_com_auto=9 blocos=9`); `--check` → `VAULT_OK notas=109 links=1085 tags=25 canvas=4 templates=7 adrs=12 err=21 win=12 orfas=0 json=OK sincronizado=OK`; `--licoes` nos 10 domínios OK (maior `agentes` ~446 < 450; `blender` 187; `sfx` 158); `--resumo-agente` 2.171 chars / 245 palavras / ~543 tokens (< 650); `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `tools/verificar_handoff.ps1` `HANDOFF OK`. Capturas, áudios, binários, `assets/refs-ui/` e `build.rbxlx`/`sourcemap.json` fora do commit; `memory-graph` não alterado nesta rodada.
- **Próximos passos:** aguardar a tarefa das 21:05 BRT baixar os 9 sons restantes (até 15/15), ouvir/aprovar e só então subir IDs reais; criar os 6 Developer Products no Creator Hub (`developerProductId`/`ativo=true` apenas no publish aprovado) e implementar `ProcessReceipt` idempotente com `Config.calcularOuroPacote`; importar `cristal_eter_instavel.glb` v3.1 em sandbox para validar escala/materiais; publicar próxima versão somente com aprovação explícita (v263 segue no ar) e então avançar `FRONTEIRA_GITLOG`/novos ERR-WIN.

### 22/12/2026 - Vault v2.3: memória histórica completa, diretrizes, ADRs 007–012, cards ERR/WIN e `--licoes` (base `b3cb48a`)

- **Agente:** OpenCode (principal, execução autônoma). **Status:** `VAULT_V23_HISTORIA_DIRETRIZES_ERR_WIN_LICOES_ENTREGUE_NAO_PUBLICADO`; **v263 (`3cce5c0`) permanece publicada e intocada**; `src/client/ClientAnimationController.client.luau` e todos os `.luau` de produção intocados; `tools/publicar_roblox.py` **não executado**; SFXMint sem consumo (cota 3/3; tarefa 21:05 mantida); `assets/refs-ui/` fora do commit.
- **História (`docs/vault/50_Memoria_e_Decisoes/Historia/`, 4 notas):** `Linha do Tempo Completa do Projeto` cobre 72 commits (`82e919d` 02/12/2026 → `b3cb48a` 22/12/2026) em eras 0–6, decisões, problemas e lacunas (v261/v262 sem registro no repo, censura `####`, QA visual de imagens), com bloco `%% AUTO:START/END %%` gerado por `_bloco_gitlog` (últimos 15 commits até `FRONTEIRA_GITLOG = "b3cb48a"`); `Historico de Releases (Completo)` (place v174…v263, conteúdo v2.2.0–v2.5.5, Etapas A/B e ciclo pós-v263); `Registro de Diretrizes e Principios` (vigentes x substituídas); `Absorcao do Cofre Legado e Relatorios` (mapa dos 16 arquivos de `vault/`, 6 notas legadas `00`–`05` e 48 relatórios + 4 extras de `docs/qa/`). `Historico de Releases (v260-v263).md` virou stub de compatibilidade apontando o completo.
- **Aprendizados (`docs/vault/50_Memoria_e_Decisoes/Aprendizados/`):** 20 cards `ERR-001..ERR-020` (sintoma, causa raiz, correção, regra preventiva) e 11 `WIN-001..WIN-011` (o que funcionou, por que deu certo, quando repetir, referência), com fonte explícita memória/contexto onde não há registro textual; índice `Licoes Aprendidas e Bugs Resolvidos.md` por 10 domínios (`ui, economia, arquitetura, blender, sfx, studio, ci, git, agentes, moderacao`) linkando todos os cards; novo `90_Templates/Template - Aprendizado (ERR e WIN).md`; templates ADR/Bug Post-Mortem atualizados.
- **ADRs 007–012:** `ADR-007 - Autoridade do Servidor e Anti-Exploit`, `ADR-008 - DataStore AetherForge_v2 e Schema v2_S1`, `ADR-009 - Isolamento de Kits (Roblox vs Web)`, `ADR-010 - Nomes Internos vs Exibicao e Moderacao`, `ADR-011 - Publicacao Manual Controlada`, `ADR-012 - Moeda Premium Robux e Escala por Rebirth`; MOC atualizado (próximo ADR-013).
- **Canvas e navegação:** novo `99_Canvas/Linha do Tempo e Licoes.canvas` (JSON válido, 35 nodes — 28 arquivos + 7 textos de eras — e 34 edges) linkado na Home/MOC/índice; Home reescrita (status 107 notas/4 canvas/7 templates/12 ADRs/20 ERR/11 WIN, rotas, 7 templates, trava com `--licoes`, notas legadas, biblioteca); `001 - Context Router` e `002 - Glossario e Convencoes` atualizados (tabela de rotas, `--licoes`, `%% AUTO:START/END %%`, 13 tags, 31 cards).
- **Ferramenta `tools/atualizar_vault.py`:** novo `--licoes <dominio>` / `--licoes all-resumo` (lê cards e imprime apenas Regras Preventivas + Quando repetir; medido 61–421 tokens estimados/domínio, < 450), `_bloco_gitlog` + `FRONTEIRA_GITLOG = "b3cb48a"`, `_bloco_home` com contagem `ERR · WIN`, `--resumo-agente` < 650 tokens (2.187 chars, ~547 est.); `--check` valida cards ERR/WIN (id/sequência/domínio/gravidade/seções/regra/links no índice), ADRs sequenciais (12), 4 canvas obrigatórios, marcadores AUTO ancorados em linha e limites de tokens. `AGENTS.md` §8, `CLAUDE.md`, `001 - Context Router` e `docs/tooling/guia-obsidian.md` registram a regra obrigatória de rodar `--licoes <dominio>` antes de iniciar tarefa no domínio. `memory-graph` sincronizado (15 entidades / 21 relações; novas `Vault Obsidian e Licoes (v2.3)` e `Regras Operacionais Aether Forge (22/12/2026)`; regras PassoVeloz/Botas Aladas, reabrir `build.rbxlx` antes de QA Studio, clipping do anel dourado do `CristalEterInstavel` v3.1, stage escopado em sessões concorrentes, `--licoes`).
- **Validação:** `python tools/atualizar_vault.py` idempotente (`notas_com_auto=9 blocos=9`); `--check` → `VAULT_OK notas=107 links=1062 tags=25 canvas=4 templates=7 adrs=12 err=20 win=11 orfas=0 json=OK sincronizado=OK`; `--licoes` nos 10 domínios e `--licoes all-resumo` OK (domínio inválido retorna exit 2); `--resumo-agente` 2.187 chars/~547 tokens; `python -m py_compile tools/atualizar_vault.py` OK; `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `tools/verificar_handoff.ps1` `HANDOFF OK`. Capturas reais no Obsidian 1.16.2 (após reiniciar o app; 1.15.1 renderizou Home/Graph v3 na rodada anterior): `debug_screenshots/tooling/obsidian_vault_home_v4.png` e `obsidian_vault_graph_v4.png` (1936×1048; Home com 107 notas/4 canvas/7 templates/12 ADRs/20 ERR/11 WIN e grafo com ERR/WIN/ADRs/História).
- **Arquivos do repo (commit):** `tools/atualizar_vault.py`, `AGENTS.md`, `CLAUDE.md`, `docs/tooling/guia-obsidian.md`, `docs/vault/00_Home/{000 - Home Aether Forge,001 - Context Router (Guia para Agentes),002 - Glossario e Convencoes}.md`, `docs/vault/50_Memoria_e_Decisoes/{MOC - Memoria e ADRs,Licoes Aprendidas e Bugs Resolvidos,Historico de Releases (v260-v263),ADR-007…ADR-012}.md`, `docs/vault/50_Memoria_e_Decisoes/Historia/` (4), `docs/vault/50_Memoria_e_Decisoes/Aprendizados/` (31), `docs/vault/90_Templates/{Template - ADR,Template - Bug Post-Mortem,Template - Aprendizado (ERR e WIN)}.md`, `docs/vault/99_Canvas/Linha do Tempo e Licoes.canvas`, `PROJECT_STATE.md`, `DEVLOG.md`. Fora do commit: `assets/refs-ui/`, `debug_screenshots/`, `.obsidian/workspace*.json`, `build.rbxlx`/`sourcemap.json` (ignorados).
- **Status da Sessão:** `VAULT_V23_HISTORIA_DIRETRIZES_ERR_WIN_LICOES_ENTREGUE_NAO_PUBLICADO`
- **Próximos passos:** antes de cada tarefa em um domínio rodar `python tools/atualizar_vault.py --licoes <dominio>`; aguardar a tarefa 21:05 baixar os 12 sons restantes (15/15), ouvir/aprovar e subir com `python tools/subir_sfx_roblox.py --confirmar`; preencher IDs reais em `SfxConfig.luau`; criar os 6 Developer Products no Creator Hub, preencher IDs/`ativo = true` e implementar `ProcessReceipt` idempotente com `Config.calcularOuroPacote`; importar os modelos v3 e validar no Studio reabrindo o `build.rbxlx` novo; publicar a próxima versão somente com aprovação explícita (v263 segue no ar); ao fechar nova rodada, registrar novos ERR/WIN no índice e bumpar `FRONTEIRA_GITLOG`.

### 22/12/2026 - Rodada de polimento: Blender v3, fiação SfxPlayer ADR-006 e Vault/Obsidian v2.2 (base `bd70b37`)

- **Agente:** OpenCode (principal, execução autônoma). **Status:** `POLIMENTO_BLENDER_V3_SFX_E_VAULT_V22_ENTREGUE_NAO_PUBLICADO`; **v263 (`3cce5c0`) permanece publicada e intocada**; `src/client/ClientAnimationController.client.luau` intocado; `tools/publicar_roblox.py` **não executado**; nenhum `rbxassetid://` ou Developer Product ID inventado; SFXMint sem consumo (cota 3/3; sem downloads; tarefa 21:05 mantida).
- **Blender v3 (`tools/blender_pipeline/`):** `gerar_cristal_eter_instavel.py` v2 gera o `CristalEterInstavel` como aglomerado assimétrico de facetas pontiagudas: núcleo central + 7 espigões, 5 fragmentos angulares em órbita inclinada, 8 veias emissivas ciano/violeta, anel dourado metálico fragmentado e inclinado com runas, pedestal hexagonal escalonado escuro com aro dourado e 6 runas violeta. Métricas: **1.170 triângulos**, 659 vértices, 6 materiais, 3,123×3,572×3,229 m (**11,15×12,76×11,53 studs**), base Z=0,0, pivô (0,0), UVMap (2.658 loops), GLB 95.440 B / FBX 59.116 B / blend 127.540 B, renders `debug_screenshots/tooling/blender_cristal_instavel_v2.png` (1280×720) e `blender_cristal_instavel_v2_alt.png`; QA `candidato_pronto_para_sandbox`. `gerar_artefatos.py` v3 refaz a picareta de *Aether Forge* (cabeça arqueada dourada em loft hexagonal com ponta de aço afiada e ponta de cristal de Éter ciano emissiva, soquete/aro dourado), cabo curto com 2 mm de folga da palma (sem atravessar a mão) e luva em C com 4 dedos; zero clipping em dois ângulos. `MineradorCorpo` 1.244 triângulos (9 ossos, `idle`/`minerar` 1–30 @30 fps, 1,27×0,922×1,702 m = 4,54×3,29×6,08 studs); `MinicristalEter` 744 triângulos inalterado; renders `blender_test_render_v3.png`, `blender_closeup_mao_v3.png`, `blender_closeup_mao_v3_alt.png`, `fbx_rig` 213.516 B, blend 144.546 B. Catálogo de Assets 3D, Pipeline Blender e Skills e `docs/tooling/pipeline-blender.md` atualizados com números/paths reais.
- **Fiação SfxPlayer (ADR-006):** os 15 eventos de `SfxConfig.luau` (`ui_click, ui_toggle, ui_notify, ui_success, ui_error, ui_select, mine_hit, egg_shake, egg_hatch, roulette_tick, roulette_win, fusion_complete, rebirth_fanfare, sell_coins, potion_use`) foram ligados a fluxos reais do cliente em `init.client.luau`, `Hud.luau`, `gameplay/{RoletaController,EggHatchController,AdminPanel}.luau` e `ui/DiarioPanel.luau`. Onde havia som legado: `if not SfxPlayer.tocar("evento") then Sons.tocar("Legado") end`; com todos os `Id == ""`, `tocar()` retorna `false` sem erro/aviso e o legado permanece (zero `rbxassetid://` inventado). Sem sobreposição: avisos de venda/fusão/rebirth/gear não tocam `ui_notify` (`Hud.aviso(texto, semSfx?)`), FloatText de venda não toca `mine_hit`/Impacto; roleta usa ticks leves com `task.wait` (0,16→0,06 s, sem `RenderStepped`). `Pipeline SFXMint e Manifesto.md` com tabela exata arquivo/evento dos 15 sons; `Sons.luau` (9 sons locais) segue como fallback, `ClientAnimationController` intocado.
- **Vault/Obsidian v2.2:** Home com callout superior em linha única (CSS neutraliza a regra de card em parágrafos de callout do dashboard), `_bloco_home()` agora emite `> [!aether-status] Resumo da rodada` (elimina o título duplicado "Status Atual" mantendo H2 + subtítulo do callout) e `Acesso Rápido` em grade de 3 colunas (9 rotas = 3×3; override em `zz-aether-forge-palette.css` sem editar snippets originais); `.obsidian/graph.json` com `repelStrength` 12→16, `textFadeMultiplier` -0,6→-0,7 e `scale` 0,42 (pares `ADR-003`/`Checklist Pre-Publish` e `ADR-004`/`04 - Roadmap` separados). Capturas reais no Obsidian 1.15.1: `debug_screenshots/tooling/obsidian_vault_home_v3.png` (589.229 B, Reading view) e `obsidian_vault_graph_v3.png` (930.048 B).
- **Economia:** a recalibração de `Config.PacotesMoeda` com escala por Rebirth já foi entregue no commit `bd70b37` (`feat(economia): recalibrar Config.PacotesMoeda com escala por Rebirth`: 6 pacotes, helper `Config.calcularOuroPacote`, cards em Loja > Moedas, `Loja e Monetizacao.md` e ADR-002), sem publish e mantendo `developerProductId = 0`/`ativo = false`.
- **Validação:** `py_compile` OK em `tools/atualizar_vault.py`, `tools/sfxmint_fetch.py`, `tools/blender_pipeline/gerar_artefatos.py` e `tools/blender_pipeline/gerar_cristal_eter_instavel.py`; `python tools/atualizar_vault.py --check` → `VAULT_OK notas=65 links=446 tags=24 canvas=3 templates=6 adrs=6 orfas=0 json=OK sincronizado=OK`; `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `tools/verificar_handoff.ps1` `HANDOFF OK`.
- **Studio (tentativa de smoke):** QA via MCP no Studio aberto (pid 29020, `build.rbxlx`) encontrou o place em memória **desatualizado** frente ao `src` (AdminPanel em runtime ainda com `LIGADO/DESLIGADO`; `SfxPlayer` ausente no Client do place); no painel Diário os dados do 5º marco já mostravam `Poção Sorte +50% (15min)` (bloqueado). Nenhum erro/aviso de `SfxPlayer.tocar` no Output (apenas avisos esperados de DataStore e de rig de avatar). Play encerrado via `start_stop_play(false)`, Studio deixado em **Edit**, sem salvar, sem publicar e sem alterar o repo. Validação visual do build novo (Ativado/Desativado, contraste das linhas, no-op do SfxPlayer) fica para a próxima sessão reabrir `build.rbxlx` recém-gerado; `build.rbxlx`/produção intocados.
- **Arquivos do repo (commit):** `.obsidian/graph.json`, `.obsidian/snippets/zz-aether-forge-palette.css`, `docs/tooling/pipeline-blender.md`, `docs/vault/00_Home/000 - Home Aether Forge.md`, `docs/vault/10_Arquitetura/Mapa Cliente (StarterPlayerScripts).md`, `docs/vault/40_Arte_3D_e_Audio/{Catalogo de Assets 3D,Pipeline Blender e Skills,Pipeline SFXMint e Manifesto}.md`, `src/client/{init.client.luau,Hud.luau}`, `src/client/gameplay/{AdminPanel,EggHatchController,RoletaController}.luau`, `src/client/ui/DiarioPanel.luau`, `tools/atualizar_vault.py`, `tools/blender_pipeline/{gerar_artefatos,gerar_cristal_eter_instavel}.py`, `PROJECT_STATE.md`, `DEVLOG.md`. Fora do commit: `assets/refs-ui/`, `assets/blender_src/` (binários), `debug_screenshots/`, logs, `.opencode/`, `.obsidian/workspace*.json`.
- **Status da Sessão:** `POLIMENTO_BLENDER_V3_SFX_E_VAULT_V22_ENTREGUE_NAO_PUBLICADO`
- **Próximos passos:** aguardar a tarefa 21:05 baixar os 12 sons restantes (15/15), ouvir/aprovar, subir com `python tools/subir_sfx_roblox.py --confirmar` e preencher os IDs reais em `SfxConfig.luau` (o fallback legado sai sozinho); criar os 6 Developer Products no Creator Hub, preencher IDs reais/`ativo = true` e implementar `ProcessReceipt` idempotente com `Config.calcularOuroPacote`; importar `cristal_eter_instavel.glb`/`minicristal_eter.glb`/`minerador_teste.fbx` v3 em sandbox e validar no Studio; publicar a próxima versão somente com aprovação explícita (v263 segue no ar).

### 22/12/2026 - Recalibração de Config.PacotesMoeda com escala por Rebirth (base `7297ab8`)

- **Agente:** OpenCode (principal, execução autônoma). **Status:** `PACOTES_MOEDA_RECALIBRADOS_NAO_PUBLICADO`; **v263 (`3cce5c0`) permanece publicada e intocada**; `src/client/ClientAnimationController.client.luau` intocado; `tools/publicar_roblox.py` **não executado**; SFXMint sem consumo; nenhum Developer Product ID inventado.
- **`src/shared/MonetizationConfig.luau`:** `Config.PacotesMoeda` agora tem os 6 pacotes aprovados (`moedas_1` Punhado de Ouro 5.000/29 Robux; `moedas_2` Bolsa de Ouro 15.000/79; `moedas_3` Baú de Ouro 45.000/199 com `destaque = "POPULAR"`; `moedas_4` Cofre da Forja 120.000/449; `moedas_5` Tesouro de Éter 280.000/899; `moedas_6` Fortuna Celestial 750.000/1999 com `destaque = "MELHOR VALOR"`), todos com `developerProductId = 0` e `ativo = false`; tipo público `PacoteMoeda` (`--!strict`), comentário explícito de que `robuxRef` é preço base em Robux (não BRL) e que compras ativas devem consultar `MarketplaceService:GetProductInfoAsync`/`GetDeveloperProductsAsync` (Managed Pricing / Regional Pricing).
- **Helper puro `Config.calcularOuroPacote(pacote, rebirths)`:** sanitiza `rebirths` (`math.max(0, math.floor(rebirths))` + guarda NaN/inf), multiplica apenas `pacote.baseOuro` pela fórmula real de Rebirth `1 + rebirths * GameConfig.Rebirth.BonusPorRebirth` (0,50; mesma de `Economy.Multiplicadores`, sem Game Passes/poções) e retorna `math.floor(...)`. Exemplos (R0 / R2 / R5): `moedas_1` 5.000 / 10.000 / 17.500; `moedas_2` 15.000 / 30.000 / 52.500; `moedas_3` 45.000 / 90.000 / 157.500; `moedas_4` 120.000 / 240.000 / 420.000; `moedas_5` 280.000 / 560.000 / 980.000; `moedas_6` 750.000 / 1.500.000 / 2.625.000.
- **`src/client/Hud.luau` (Loja > Moedas):** cards redesenhados com nome adaptativo (16 px→mín. 12 px), selo `POPULAR`/`MELHOR VALOR` (12 px, texto escuro sobre ciano/dourado), ouro calculado por `Config.calcularOuroPacote(pacote, rebirthsAtuais)` (17 px→mín. 12 px; `Hud.atualizar` recalcula quando `d.Rebirths` muda), descrição 12 px, referência `Ref. N Robux` via `BigNum.FormatarInteiro` (12 px) e botão full-width 30 px `EM BREVE` (13 px, mínimo 12 px, `Interactable = false`); branch ativo consulta `MarketplaceService:GetProductInfoAsync(..., Enum.InfoType.Product)` para `PriceInRobux` em vez de fixar `robuxRef`. Layout conferido para card mínimo ~239 px lógicos (667×375 com `EscalaGlobal` 0,68) sem colisão e com contraste alto; `ProcessReceipt`/stub de servidor não existe e não foi habilitado.
- **Vault/documentação:** `docs/vault/20_Sistemas/Loja e Monetizacao.md` com tabela nova (R0/R2/R5, `robuxRef`, Ouro/Robux, destaque, IDs 0, `ativo = false`), fórmula real e checklist do Creator Hub (6 Developer Products, ícone até 512×512 px, Managed Pricing ativo, IDs reais + `ativo = true` só no publish aprovado, `ProcessReceipt` idempotente); `ADR-002` atualizado para apontar à tabela recalibrada; `atualizar_vault.py` sincronizou blocos AUTO de Mapa Cliente/Mapa Compartilhado (novas contagens de `Hud.luau`/`MonetizationConfig.luau`) e Catálogo 3D (estado local dos artefatos Blender).
- **Validação:** `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `python tools/atualizar_vault.py --check` `VAULT_OK notas=65 links=446 tags=24 canvas=3 templates=6 adrs=6 orfas=0 json=OK sincronizado=OK`; `tools/verificar_handoff.ps1` `HANDOFF OK`.
- **Arquivos do repo (commit):** `src/shared/MonetizationConfig.luau`, `src/client/Hud.luau`, `docs/vault/20_Sistemas/Loja e Monetizacao.md`, `docs/vault/50_Memoria_e_Decisoes/ADR-002 - Placeholders EM BREVE em Moedas.md`, `docs/vault/10_Arquitetura/Mapa Cliente (StarterPlayerScripts).md`, `docs/vault/10_Arquitetura/Mapa Compartilhado (ReplicatedStorage).md`, `docs/vault/40_Arte_3D_e_Audio/Catalogo de Assets 3D.md`, `PROJECT_STATE.md`, `DEVLOG.md`. Fora do commit: `assets/refs-ui/` e alterações concorrentes de outra sessão (`tools/blender_pipeline/gerar_cristal_eter_instavel.py`, `.obsidian/graph.json`).
- **Status da Sessão:** `PACOTES_MOEDA_RECALIBRADOS_NAO_PUBLICADO`
- **Próximos passos:** criar os 6 Developer Products no Creator Hub (ícone ≤ 512×512, Managed Pricing ativo), preencher `developerProductId` reais, implementar `ProcessReceipt` idempotente usando `Config.calcularOuroPacote(pacote, data.Rebirths)`, testar com API Services e só então `ativo = true` + publish controlado; publicar a v264 somente com aprovação explícita (v263 segue no ar).

### 22/12/2026 - Polimento pós-v263: Vault v2.1, Blender v2, Cristal de Éter Instável, áudio ADR-006 e micro-ajustes (base `c68cc48`)

- **Agente:** OpenCode (principal, execução autônoma). **Status:** `POLIMENTO_POS_V263_ENTREGUE_NAO_PUBLICADO`; **v263 (`3cce5c0`) permanece publicada e intocada**; `src/client/ClientAnimationController.client.luau` intocado; `tools/publicar_roblox.py` **não executado**; nenhum `rbxassetid://` ou Developer Product ID inventado.
- **Vault Obsidian v2.1 (`docs/vault/` + `.obsidian/`):** `spellcheck=false` em `.obsidian/app.json`; acentos PT-BR aplicados em todas as 65 notas (corpo, templates e geradores; nomes de arquivo e alvos de wikilinks preservados, `aliases` YAML adicionados para busca); 8 blocos AUTO migrados para `%% AUTO:START/END %%`; 6 notas legadas `00`–`05` marcadas `status: historico`, tag `historico` e banner apontando para a Home; `000 - Home Aether Forge` reescrita como dashboard de callouts (Status Atual, Acesso Rápido, Canvas Visuais, Trava Ativa, Notas Legadas, Biblioteca/GUIA_AUTOMATION); `.obsidian/graph.json` com `search: "path:docs/vault/"`, `showTags=false`, `showAttachments=false`, `hideUnresolved=true`, `showOrphans=false`, 13 `colorGroups` (incluindo `tag:#historico` cinza) e forças ajustadas (`repelStrength=12`, `linkDistance=160`, `linkStrength=0.75`, `centerStrength=0.42`); `zz-aether-forge-palette.css` ganhou camada v2.1 (status bar `AETHER FORGE • v263`, links internos ciano com hover luminoso, grafo escurecido com rótulos brancos, pastas de ruído ocultas só na sidebar via CSS, notas legadas em itálico discreto) sem editar os snippets Celestial originais (CC BY 4.0 preservado em `ATTRIBUTION.md`). `tools/atualizar_vault.py` valida `spellcheck=false`, filtro do grafo, `showTags=false`, camada v2.1 e marcadores AUTO legados; `--check`: `VAULT_OK notas=65 links=445 tags=24 canvas=3 templates=6 adrs=6 orfas=0 json=OK sincronizado=OK`; `--resumo-agente` com ~211 palavras/1.957 chars. Capturas reais no Obsidian 1.15.1: `debug_screenshots/tooling/obsidian_vault_home_v2.png` e `obsidian_vault_graph_v2.png` (1936×1048; sem sublinhados vermelhos, sem `LIHFOLK`, rótulos legíveis no grafo, nós históricos em cinza).
- **Blender v2 (`tools/blender_pipeline/`):** `gerar_artefatos.py` v2 aplica as 15 skills core (`skills_core` no JSON com 15 itens): bevel suave em peças R6/R15, novos materiais (`Aether_PedraEscura/Clara`, `Aether_Ouro` metálico, `Aether_CristalEter/Escuro`, `Aether_CristalRoxo`, `Aether_CristalNucleo` com emissão), rig com 9 ossos (`Root, Torso, Head, Arm_L, Hand_L, Arm_R, Hand_R, Leg_L, Leg_R`), picareta presa ao osso `Hand_R` sem cruzar o bracelete dourado, ações `idle`/`minerar` 1–30 @30 fps, câmera/rim light e render 1280×720 + close-up da mão. Resultados: `MinicristalEter` 744 tris, 7 materiais, 9,05×9,05×9,07 studs, base Z=0; `MineradorRig`/`MineradorCorpo` 836 tris, 9 ossos, 4,59×3,93×6,08 studs; renders `debug_screenshots/tooling/blender_test_render_v2.png` e `blender_closeup_mao_v2.png`. Novo `gerar_cristal_eter_instavel.py` gera o candidato `CristalEterInstavel` (evento Santuário de Éter): **1.520 triângulos**, 828 vértices, 6 materiais (`Aether_PedraEscura, Aether_PedraClara, Aether_RunaVioleta, Aether_CristalEterInstavel, Aether_CristalEterInstavelEscuro, Aether_CristalNucleo`), 11,0×11,0×7,95 studs, base Z=0, pivô (0,0), UVMap (3.252 loops), sem texturas externas, QA checklist completo, status `candidato_pronto_para_sandbox`, GLB 119.744 B / FBX 56.812 B / blend 130.156 B, render `debug_screenshots/tooling/blender_cristal_instavel_v1.png`; nenhum asset importado no Studio. Catálogo 3D, Pipeline Blender e Skills atualizados com metadados/QA.
- **Micro-ajustes pós-v263 (código local, sem publish):** `DiarioPanel.luau` padroniza o 5º marco para `Poção Sorte +50% (15min)` (capitaliza `item.Tipo`); `AdminPanel.luau` troca `LIGADO/DESLIGADO` por `Ativado/Desativado` e dá borda/fundo discretamente mais legíveis às linhas não selecionadas (`COR_LINHA` 38,46,64; `COR_BORDA_LINHA` 64,80,110; stroke 1,1/transparência 0,25; selecionada mantém azul 120,190,255).
- **Áudio ADR-006 e Loja > Moedas:** criados `src/shared/config/SfxConfig.luau` (`--!strict`, 15 eventos do manifesto, todos `Id = ""`, categoria/volume/cooldown, `CategoriasPitch = {hit, footstep, pickup}`, pitch 0,92–1,08, `MaxVozes = 2`) e `src/client/SfxPlayer.luau` (`--!strict`, no-op silencioso quando `Id` vazio ou áudio desligado, cooldown por evento, 2 canais reutilizáveis por evento, teto de 2 vozes, `PlaybackSpeed` aleatório nas categorias de pitch, `pararTudo()`); `Sons.estaLigado()` respeitado. `MonetizationConfig.Config.PacotesMoeda` centraliza 6 pacotes (`Ouro_1k` 1.000/R$ 25, `Ouro_5k` 5.000/R$ 99, `Ouro_25k` 25.000/R$ 399, `Ouro_150k` 150.000/R$ 1.999, `Ouro_1m` 1M/R$ 9.999, `Ouro_5m` 5M/R$ 39.999), todos `developerProductId = 0` e `ativo = false`; `Hud.luau` (Página Moedas) usa a tabela e mantém `EM BREVE` enquanto `developerProductId == 0` (ADR-002). `tools/subir_sfx_roblox.py` documenta o destino `SfxConfig.luau`; atualizados `Loja e Monetizacao.md` (lista exata para criar no Creator Hub), `ADR-006`, `Pipeline SFXMint e Manifesto.md`, `assets/sfx/README.md` e `docs/tooling/pipeline-sfxmint.md`.
- **Pré-flight SFXMint 21:05 (sem gastar cota):** `tools/sfxmint_daily.ps1` resolve `python.exe` absoluto (`...\Python312\python.exe`, fallbacks `LOCALAPPDATA`/`Get-Command`, erro 2 se ausente), faz fallback da chave do escopo User para `$env:SFXMINT_API_KEY` e registra status; ação da tarefa `AetherForge-SFXMint-Daily` atualizada para `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "C:\Projetos\NOME-DO-JOGO\tools\sfxmint_daily.ps1"`; `SFXMINT_API_KEY` presente no escopo User (booleano verificado, valor nunca impresso); teste mínimo `Start-Process -UseNewEnvironment -DryRun` exit 0 e log `[2026-12-22 18:08:49] DRYRUN - sem download | SFXMint: 3/15 prontos | faltam 12/15 | reset 00:00 UTC / 21:00 BRT`; `Get-ScheduledTaskInfo`: `State: Ready`, `NextRunTime: 22/12/2026 21:05`, `LastTaskResult: 267011`, `NumberOfMissedRuns: 0`, `StartWhenAvailable: True`. Cota diária (3/3) não consumida.
- **Documentação/higiene:** `docs/GUIA_AUTOMATION.md` v1.1 versionado e linkado na Home (`[[docs/GUIA_AUTOMATION|Guia de Automação (OpenCode)]]`); `assets/refs-ui/` mantido fora do Git; `.env`/`.bak`/logs/áudio/binários 3D não versionados.
- **Validação:** `python -m py_compile` OK em `tools/atualizar_vault.py`, `tools/sfxmint_fetch.py`, `tools/blender_pipeline/gerar_artefatos.py` e `tools/blender_pipeline/gerar_cristal_eter_instavel.py`; `atualizar_vault.py --check` OK; `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `tools/verificar_handoff.ps1` `HANDOFF OK`.
- **Arquivos do repo:** `.obsidian/{app,graph}.json`, `.obsidian/snippets/zz-aether-forge-palette.css`, `docs/GUIA_AUTOMATION.md`, `docs/vault/**` (65 notas), `docs/tooling/pipeline-sfxmint.md`, `assets/sfx/README.md`, `src/client/{Hud.luau,SfxPlayer.luau}`, `src/client/gameplay/AdminPanel.luau`, `src/client/ui/DiarioPanel.luau`, `src/shared/MonetizationConfig.luau`, `src/shared/config/SfxConfig.luau`, `tools/atualizar_vault.py`, `tools/sfxmint_daily.ps1`, `tools/subir_sfx_roblox.py`, `tools/blender_pipeline/{gerar_artefatos.py,gerar_cristal_eter_instavel.py}`, `PROJECT_STATE.md`, `DEVLOG.md`. Fora do commit: `assets/refs-ui/`, `debug_screenshots/`, `assets/blender_src/` (binários), `assets/sfx/*.ogg|mp3|wav|flac`, logs, `.opencode/`, `.obsidian/workspace*.json`.
- **Status da Sessão:** `POLIMENTO_POS_V263_ENTREGUE_NAO_PUBLICADO`
- **Próximos passos:** aguardar a tarefa 21:05 baixar os 12 sons restantes (15/15), ouvir/aprovar e subir com `python tools/subir_sfx_roblox.py --confirmar`; preencher IDs reais em `SfxConfig.luau` e ligar `SfxPlayer.tocar(...)` nos eventos de UI/gameplay; criar os 6 Developer Products no Creator Hub, preencher `developerProductId`/`ativo` e implementar `ProcessReceipt`; importar `minicristal_eter.glb`/`minerador_teste.fbx`/`cristal_eter_instavel.glb` em sandbox e validar no Studio; publicar somente com aprovação explícita (o próximo publish controlado leva micro-ajustes, SfxPlayer e PacotesMoeda).

### 22/12/2026 - Tooling/Vault v2: Obsidian Celestial, Context Router, LihFolk V2, Blender Skills, SFXMint diario e ADR-006 (base `1933088`)

- **Agente:** OpenCode (principal, execucao autonoma). **Status:** `VAULT_V2_ENTREGUE_NAO_PUBLICADO`; **v263 permanece publicada e intocada**; `src/client/ClientAnimationController.client.luau` intocado; `tools/publicar_roblox.py` **nao executado**; nenhum `.luau` alterado.
- **Vault Obsidian v2 (`docs/vault/`):** 65 notas (6 legadas preservadas + 59 novas em 11 pastas: `00_Home` 3, `10_Arquitetura` 7, `20_Sistemas` 16, `30_UI_e_UX` 5, `40_Arte_3D_e_Audio` 5, `50_Memoria_e_Decisoes` 9, `60_QA_e_Auditorias` 3, `70_Roadmap_e_Producao` 3, `80_Biblioteca_Externa` 2, `90_Templates` 6 e `99_Canvas` 3 `.canvas` validos), 6 ADRs, 436 wikilinks, 23 tags, 0 orfas. Frontmatter obrigatorio de 8 chaves (`id, tipo, dominio, status, versao_ref, atualizado_em, arquivos_fonte, tags`) em todas as notas; 8 blocos `AUTO:START/END` sincronizados (Home, mapas server/client/shared, remotes, catalogo 3D, pipeline Blender e SFXMint).
- **Motor da vault:** `tools/atualizar_vault.py` (stdlib, read-only sobre `src/`) atualiza blocos AUTO, valida `--check` (`VAULT_OK notas=65 links=436 tags=23 canvas=3 templates=6 adrs=6 orfas=0 json=OK sincronizado=OK`) e imprime `--resumo-agente` com 1.892 chars/209 palavras (< 600 tokens). `tools/validar_vault.py` delega para `atualizar_vault.py --check`.
- **Context Router e memoria:** `docs/vault/00_Home/{000 - Home Aether Forge, 001 - Context Router (Guia para Agentes), 002 - Glossario e Convencoes}.md`; secao permanente 8 em `AGENTS.md` e regras equivalentes em `CLAUDE.md` ("nunca ler a vault inteira", rotear 1–2 notas, arquivos de `src/` sao a fonte). Preferencia permanente de audio persistida no `memory-graph`: entidade `Politica de Audio (ADR-006)` + 3 observacoes em `Aether Forge Simulator`, 1 em `DataManager` e 3 relacoes.
- **ADR-006 - Audio sem sons irritantes:** `PlaybackSpeed` aleatorio **0.92–1.08** obrigatorio em todo `hit`, `footstep` e `pickup`; cooldown por evento e limite de 1–2 vozes; zero sons repetitivos/estridentes. Registrado em `assets/sfx/manifesto_sfx.json` (`audio_policy: no_annoying_sounds=true`, `randomize_pitch_categories=[hit,footstep,pickup]`, `pitch_range=[0.92,1.08]`; `pitch_range` em `mine_hit` e `sell_coins`), `AGENTS.md`, `CLAUDE.md`, ADR-006, `docs/tooling/pipeline-sfxmint.md` e `assets/sfx/README.md`.
- **Obsidian Celestial:** `.obsidian/appearance.json` tema `obsidian`/acento `#64e1ff` com 12 snippets Celestial (CC BY 4.0, LihFolk) sem edicao + camada local `zz-aether-forge-palette.css`; `.obsidian/snippets/ATTRIBUTION.md`; `.obsidian/graph.json` com 12 `colorGroups` por tag (`#home #sistema #arquitetura #ui #arte3d #audio #decisao #bug #qa #roadmap #referencia #template`), `showOrphans=false`, `hideUnresolved=true`, `showTags=true` e filtros; `.obsidian/app.json` com `userIgnoreFilters`; plugin local `lihfolk-graph` (2,1 KB, sem deps) apenas em `.obsidian/plugins/` (ignorado). Estado volatil (workspace/cache/community/core plugins) fora do Git. Validado no Obsidian 1.15.1 real: home e grafo renderizados; prints `debug_screenshots/tooling/obsidian_vault_home.png` (1936x1048) e `obsidian_vault_graph.png` (1936x1048) (evidencia fora do Git).
- **LihFolk Vault V2 (CC BY 4.0):** clone externo em `C:\Projetos\_referencias\lihfolk-v2-vault` (59 secoes, 22 skills); plugin oficial `lihfolk@lihfolk` v2.5.0 instalado no escopo usuario do Claude Code (28 skills/3 agentes/1 hook; ~1.311 tokens/sessao always-on; skills ~880–6.100 tokens ao invocar; busca na vault ~575 tokens); OpenCode usa a ponte externa `AGENTS.md` + `_tools/vault.py` sob demanda (~575 tokens/busca); nenhuma nota copiada para `docs/vault/`.
- **Blender Skills (MIT, v1.3.0, commit `7b6c2b12b00c9774d4e504f785db32ce9761f250`, 95 skills):** clone externo em `C:\Projetos\_referencias\blender-skills`; 15 skills core espelhadas em `.opencode/skills/` (ignorado) e expostas ao Claude via junction `.claude/skills` (ignorada): `blender-director, lowpoly-style, stylized-style, prop-artist, character-artist, creature-artist, materials, uv-workflow, rigging, animation, lighting, asset-optimization, qa-review, export-pipeline, lookdev`. Documento proprio `docs/tooling/blender-skills-core.md` (licenca MIT completa) e blocos em `docs/tooling/pipeline-blender.md` ligando o core ao render de teste: encaixe limpo do cabo da ferramenta no osso da mao (`Arm_R`/`Hand_R`), proporcoes R6/R15 com chanfros leves e `Emission`/contraste em `Aether_CristalEter` + realce no aro dourado.
- **SFXMint automatico:** `tools/sfxmint_fetch.py` ganhou `--status` (local, sem rede), `--quiet` (1 linha), idempotencia (pula arquivo existente > 0 bytes), parada imediata em HTTP 429 com resumo baixados/prontos X/15/faltam Y/15/reset `00:00 UTC / 21:00 BRT` e sanitizacao de URLs `/pay/...` e Bearer. Manifesto: **3/15 prontos** (`ui_click.ogg` 29.032 B, `ui_toggle.ogg` 16.009 B, `ui_notify.ogg` 34.453 B), **12/15 faltando**; nenhum download adicional hoje (cota diaria de 3/dia). `tools/sfxmint_daily.ps1` criado e tarefa Windows **`AetherForge-SFXMint-Daily`** registrada para diariamente as **21:05** (-03:00) com `-StartWhenAvailable` (proximo 22/12 21:05 local = 00:05 UTC 23/12), log em `assets/sfx/sfxmint_daily.log` (ignorado), auto-remove ao atingir 15/15; testado apenas `-DryRun` (sem rede/consumo): `DRYRUN - sem download | SFXMint: 3/15 prontos | faltam 12/15 | reset 00:00 UTC / 21:00 BRT`. Automacao OpenCode existente `Verificação diária de gates (verify.ps1)` (09:00 America/Sao_Paulo) **nao** duplicada.
- **Figma MCP:** CLI real do OpenCode Desktop em `C:\Users\w\AppData\Local\Programs\ai.opencode.desktop\resources\opencode-cli.exe` (opencode **v2.62.7**); `mcp list` -> **`figma connected`** (o `opencode.cmd` em `opencode-infinite\bin` e apenas stub do launcher `opencodeinf`). No Claude Code `figma` segue `Needs authentication` (OAuth em `/mcp` -> figma -> Authenticate). Guia `docs/tooling/pipeline-figma.md` atualizado (sem tokens/PAT no repo).
- **Documentacao:** `AGENTS.md`, `CLAUDE.md`, `docs/tooling/{guia-obsidian,pipeline-blender,pipeline-figma,pipeline-sfxmint}.md`, `docs/tooling/blender-skills-core.md` (novo), `assets/sfx/README.md`, `docs/vault/` (65 notas + 3 canvas); kits externos `C:\Users\w\.config\opencode\{KITS-INSTALLED.md,KIT_ROBLOX.md}` atualizados (custo de tokens, LihFolk, Blender skills, SFXMint diario, ADR-006).
- **Arquivos do repo:** `M .gitignore`, `.obsidian/{app,appearance,graph}.json`, `.obsidian/snippets/` (12 CSS + `zz-aether-forge-palette.css` + `ATTRIBUTION.md`), `AGENTS.md`, `CLAUDE.md`, `assets/sfx/{README.md,manifesto_sfx.json}`, `docs/tooling/{guia-obsidian,pipeline-blender,pipeline-figma,pipeline-sfxmint}.md`, `docs/tooling/blender-skills-core.md`, `docs/vault/` (6 notas legadas atualizadas + 59 novas + 3 canvas), `tools/atualizar_vault.py` (novo), `tools/validar_vault.py`, `tools/sfxmint_fetch.py`, `tools/sfxmint_daily.ps1` (novo). Fora do commit: `assets/refs-ui/`, `docs/GUIA_AUTOMATION.md`, `.opencode/`, `.claude/skills`, `.obsidian/plugins/`, clones externos, audios baixados, logs, `debug_screenshots/`.
- **Validacao desta rodada:** `tools/atualizar_vault.py --check` `VAULT_OK ... orfas=0 json=OK sincronizado=OK`; `py_compile` em `tools/atualizar_vault.py`, `tools/validar_vault.py` e `tools/sfxmint_fetch.py`; parser PowerShell + `-DryRun` do `sfxmint_daily.ps1`; `Get-ScheduledTask AetherForge-SFXMint-Daily`; `tools/ci/verify.ps1` 5/5; `tools/verificar_handoff.ps1` `HANDOFF OK`.
- **Status da Sessao:** `VAULT_V2_ENTREGUE_NAO_PUBLICADO`
- **Proximos passos:** aguardar a tarefa diaria 21:05 concluir os 12 sons restantes (15/15) e auto-remover-se; ouvir/aprovar os 15 sons e depois subir com `python tools/subir_sfx_roblox.py --confirmar`; autenticar Figma no Claude Code se necessario (`/mcp`); usar as 15 skills core para evoluir os modelos 3D antes de importar em sandbox; Loja > Moedas continua pendente de Developer Products reais; publicar somente com aprovacao explicita.

### 22/12/2026 - Tooling: Blender MCP real, Obsidian, Figma MCP e SFXMint (base `3cce5c0`)

- **Agente:** OpenCode (principal, execucao autonoma). **Status:** `TOOLING_ENTREGUE_NAO_PUBLICADO`; **v263 permanece publicada e intocada**; `src/client/ClientAnimationController.client.luau` intocado; `tools/publicar_roblox.py` **nao executado**; nenhum `.luau` alterado.
- **Blender 5.3.0 + MCP real:** addon atualizado para `mcp-for-blender` 2.7.0 (addon 2.11, protocolo 23) e habilitado via `--background --python` + `save_userpref`; servidor ativo em `127.0.0.1:9876`. Smoke real no OpenCode (`tools.blender.get_addon_status`, `get_scene_info`, `execute_blender_code` criou `AetherMCP_Teste`) e no Claude Code (`claude mcp list`: `blender ... Connected`). `tools/blender_pipeline/gerar_artefatos.py` gerou `assets/blender_src/minicristal_eter.glb` (336 tris, base Z=0), `minicristal_eter.fbx`, `minerador_teste.fbx` (7 ossos, acoes `idle`/`minerar` 1-30 @30 fps), `.blend` e render 1280x720 `debug_screenshots/tooling/blender_test_render.png` (lido e aprovado); binarios em `assets/blender_src/` fora do Git.
- **Obsidian 1.12.7:** cofre na raiz `C:\Projetos\NOME-DO-JOGO`; `.obsidian/app.json` versionado com `userIgnoreFilters` (sem `.git`, `debug_screenshots`, `build.rbxl*`, `assets/refs-ui`, `assets/blender_src`, audios em `assets/sfx/` e cofre legado `vault/`) e `.gitignore` protege `workspace*.json`, `cache` e `core-plugins.json`. Criadas 6 notas em `docs/vault/` (Painel, Arquitetura, Economia, Design System UI, Roadmap, Pets/Mundo) com numeros reais dos configs; `tools/validar_vault.py` -> `VAULT_OK notas=6 links=51 notas_indexaveis=112`. Smoke real: Obsidian aberto na janela `New tab - NOME-DO-JOGO - Obsidian 1.12.7`.
- **Figma MCP:** `figma` remoto `https://mcp.figma.com/mcp` adicionado ao OpenCode (`~/.config/opencode/opencode.json`, `mcp.servers.figma`) e ao Claude Code (`~/.claude.json`). Estado real: `initialize` retorna HTTP 401 OAuth e `claude mcp list` mostra `Needs authentication`; aguarda login do usuario (`/mcp` no Claude Code). Sem token literal no repo. Guia `docs/tooling/pipeline-figma.md` (tokens -> `UiTheme.luau`, PNGs -> `UiIcons`/`IconsConfig`, telas novas sem refazer v263).
- **SFXMint MCP/API:** `sfxmint` remoto `https://sfxmint.com/mcp` conectado keyless no OpenCode e Claude Code (`tools.sfxmint.get_account` -> `api_key_required`; `claude mcp list`: `sfxmint ... Connected`). 15 eventos reais curados via `batch_search_sounds` (6 UI + 9 gameplay) em `assets/sfx/manifesto_sfx.json`: licenca CC0 1.0, slug/URL SFXMint, duracao, volume sugerido, `roblox_asset_id: ""`; **0 arquivos baixados** porque download exige chave gratis (`SFXMINT_API_KEY`). Scripts `tools/sfxmint_fetch.py` (busca/MCP/`--baixar`) e `tools/subir_sfx_roblox.py` (dry-run por padrao; `--confirmar` envia `Audio` via Open Cloud) compilam; dry-run confirmou 0 uploads. Guia `docs/tooling/pipeline-sfxmint.md`.
- **Configs externas:** backups timestamped fora do Git em `~/.config/opencode/opencode.json.bak.tooling-20261222-162917`, `~/.claude.json.bak.tooling-20261222-162917`/`...-165010`, `~/.claude/settings.json.bak.tooling-20261222-162917`, `KITS-INSTALLED.md`/`KIT_ROBLOX.md` `.bak.tooling-20261222-165836`. `opencode.json` atualizado: `blender` -> `["uvx","mcp-for-blender"]` + `DISABLE_TELEMETRY=true`, novas entradas `figma`/`sfxmint`; providers/secrets preservados (hash conferido). `KITS-INSTALLED.md` e `KIT_ROBLOX.md` atualizados com status reais e secao Figma/SFXMint.
- **Arquivos do repo:** `M .gitignore`; novos `.obsidian/app.json`, `.obsidian/appearance.json`, `assets/blender_src/README.md`, `assets/sfx/README.md`, `assets/sfx/manifesto_sfx.json`, `docs/tooling/{pipeline-blender,pipeline-figma,pipeline-sfxmint,guia-obsidian}.md`, `docs/vault/00..05`, `tools/blender_pipeline/gerar_artefatos.py`, `tools/sfxmint_fetch.py`, `tools/subir_sfx_roblox.py`, `tools/validar_vault.py`. Nenhum `.luau` alterado.
- **Validacao:** `tools/ci/verify.ps1` 5/5 (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `python -m py_compile` OK nos 4 scripts; `tools/validar_vault.py` OK; JSONs validos (OpenCode, Claude, Obsidian, manifesto); `tools/verificar_handoff.ps1` `HANDOFF OK`. `assets/refs-ui/`, `debug_screenshots/`, binarios de `assets/blender_src/` e audios futuros ficam fora do commit.
- **Pendencias manuais (nao bloqueiam a entrega):** (1) Figma: autenticar OAuth no cliente (`/mcp` -> figma); (2) SFXMint: criar chave em `https://sfxmint.com/dashboard/keys`, definir `SFXMINT_API_KEY` em variavel de usuario e rodar `python tools/sfxmint_fetch.py --baixar`; (3) apos ouvir/aprovar, subir com `python tools/subir_sfx_roblox.py --confirmar` ou Asset Manager e so entao trocar `rbxasset://` em `Sons.luau`; (4) Loja > Moedas continua pendente de Developer Products reais.


### 21/12/2026 - Lote 4: Painel Admin, complemento do Lote 3, i18n e polimento final (base `c0f4ade`)

- **Agente:** OpenCode (principal, fechamento autônomo); `src/client/ClientAnimationController.client.luau` intocado. **Publicação executada nesta sessão: versão 263.**
- **Arquivos:** `src/client/Hud.luau`, `src/client/gameplay/AdminPanel.luau`, `src/client/gameplay/RoletaController.luau`, `src/client/ui/AlertPopupController.luau`, `src/client/ui/CustomPromptController.luau`, `src/client/ui/DiarioPanel.luau`, `src/shared/GameConfig.luau`, `src/shared/config/AdminConfig.luau`, `src/shared/config/RoletaConfig.luau`.
- **Parte A (complemento Lote 3):** Poções com `COMPRAR`/`USAR` 128×30 e texto fixo 13 px (roxo nítido, verde preservado), `Duração`/`No inventário` 13 px e label `Ativo` separado; Diário Coleção com marcos esmeralda escuro `(16,78,52)`/borda `(64,224,130)`, textos limpos e cards 104 px (nome 14, raridade/status 12); Gear com `MELHORIAS` ciano escuro `(24,128,198)`, borda fina, `ouro` e `Inventário`/`Lança de Plasma` acentuados; Códigos/Runas com rodapé/subtítulo/descrições 12–13 px claros e sem stroke; 5 botões menores com contorno mais fino.
- **Parte B (Admin):** shell com `PAINEL ADM` 24 px, `AbasAdmin` em lista horizontal, aba ativa azul `(52,152,235)`/inativas `(38,45,62)` texto `(215,224,240)`; `AdminPanel` reescrito com linhas 48 px/14 px, títulos 13 px, chips 12 px, barra de ação 112 px, scrollbar escura 8 px, seções separadas e sem rodapé informal; acentos completos (`Épico`, `Lendário`, `Mítico`, `Cósmico`, `Etéreo`, `Nível`, `Núcleo`, `Praça`, `Máquina de Fusão`), mantendo chaves ASCII no servidor (`Etereo`, `Nucleo Abissal`, `PracaCentral`). `BtAdmin` compacto 58×22 em `<=667×375` e `Lateral` 18 UI mais alto (≈12 px físicos de folga extra).
- **Parte C (varredura):** i18n visível em `AdminConfig`/`RoletaConfig`/`GameConfig`; piso de 12 px em prompts/emblema/XP/status (restam só 2 badges de 11 px intencionais); scrollbars douradas/ escuras em todas as listas; `AlertPopup` 360×42–420×60 com ícone 24, texto 14 px quebrado em 2 linhas e pilha abaixo da Guia; legados `JanelaMissoes`/`JanelaPocoes`/`JanelaCodigosLegacy` continuam ocultos e inalcançáveis; `BarraTopo` reserva 18 px da PlayerList em 667×375 (18,0 px medidos) sem alterar 844×390 (84,9 px) e 1280×720 (152,8 px).
- **Validação:** `tools/ci/verify.ps1` 5/5 (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); Play MCP no `build.rbxlx` final com **`MessageError = 0`** (só 2 avisos esperados de DataStore); 11 prints widescreen 16:9 em `debug_screenshots/lote04/` (`01_hud_spawn`, `08_loja_pocoes`, `10_diario_colecao`, `15_codigos`, `17_runas`, `18_gear`, `21_admin_economia`, `22_admin_pets_ovos`, `23_admin_eventos`, `24_admin_teleporte`, `34_aviso_popup`).
- **Auditoria:** 8/8 críticos fechados; 17/18 altos fechados; 1 residual assumido — **Loja > Moedas** permanece pendente de Developer Products reais, exibindo placeholders `EM BREVE`. Relatório `docs/qa/2026-12-21-lote-4-admin-polimento-final.md`.
- **Publicação (21/12/2026):** `python tools/publicar_roblox.py` com Open Cloud; `HTTP 200`, **versão 263** no universe `10780483876` / place `109182943303424`; `build.rbxl` 1035,5 KB; sem erro de publish.
- **Gemini:** HTTP 403 PERMISSION_DENIED (billing/verificação) mantido; auditoria manual dos PNGs + medições de layout.
- **Documentação:** `docs/qa/2026-12-21-lote-4-admin-polimento-final.md`; `DEVLOG.md` atualizado. `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit.
- **Status da Sessão:** `PUBLICADO_V263`
- **Próximos passos:** smoke test ao vivo da versão 263 (HUD, Poções, Diário, Gear, Códigos, Roleta, Rebirth, Santuário e Painel ADM); criar Developer Products reais para Loja > Moedas; validar em aparelho touch físico; reexecutar análise Gemini quando o billing for regularizado.

### 21/12/2026 - Lote 3: menus secundários, Rebirth/Santuário escuros e safe zones mobile (base `d092da9`)

- **Agente:** OpenCode (principal, fechamento autônomo); `src/client/ClientAnimationController.client.luau` intocado. **`tools/publicar_roblox.py` NÃO executado.**
- **Arquivos:** `src/client/Hud.luau`, `src/client/UiTheme.luau`, `src/client/ui/DiarioPanel.luau`, `src/client/ui/SantuarioEterPanel.luau`, `src/client/ui/IconeTexto.luau`, `src/client/gameplay/RoletaController.luau`.
- **Parte A (polimentos do Lote 2):** 5 botões principais + 5 menores em 13 px branco puro com contorno escuro; `Roleta da Sorte` com título à esquerda (`1,-80`) e selo `GRÁTIS!` no canto superior direito; abas inativas com texto `(215,224,240)` sem stroke pesado; Poções com `COMPRAR`/`USAR-ESGOTADO` empilhados 108×28; Gamepasses com título largo, selo/descrição/status 13–14 px e `COMPRAR` 140×34; Roleta com ícones reais (`XP`, `FichaGiro`) e Dragão Prismático destacado em roxo/dourado; Pets com miniaturas `ViewportFrame` reais, estrelas sem ícone `Confete` (`SemIconeTexto`), nomes acentuados (`UiTheme.nomePet`) e detalhe com `ABRIR FUSÃO`; Fusão com previews reais nas linhas de 70 px; Diário com marcos verdes limpos, `??? Bloqueado` legível e miniaturas reais.
- **Parte B (secundários + Santuário + Rebirth):** Códigos em tema escuro com campo de alto contraste, CTA verde, faixa fixa de status (sem pop-up), recompensa escrita e contador/barra; Presentes com cards 112 px, barra de progresso por card e estados PRONTO/RESGATADO/AGUARDANDO; Runas escuras com cards 124 px, ícones reais, preço e labels em `ZIndex=4` (corrigia texto invisível); Gear `BANCADA DE GEAR` com tiers 44 px/ícones reais, `MELHORIAS` e `EVOLUIR` compacto; Config em PT-BR com 3 toggles `UiTheme.botao`; Santuário reescrito em tema escuro preservando API/`EterStatus`/timer vivo `MM:SS`; Rebirth com trilhos visíveis em 0%, barras cheias e botão verde/dourado; `BarraMochilaHUD` com fill/texto acima do fundo; X dos modais em `ZIndex=40`/`Fundo=39`.
- **Mobile/safe zones:** `aplicarLayoutResponsivo` calcula margens de `Botoes` em px físicos (`162/escalaGui` no touch = zona de pulo 150 + 12) e `BarraTopo` posicionada/escalada para não invadir a PlayerList; `Lateral` desloca abaixo de `BtAdmin` com altura convertida por `escalaGui`; `Mult` em 2 linhas no touch; prompt touch sem `[E]` preservado. Revisão matemática para 844×390, 667×375 e 1280×720 (detalhes no relatório).
- **Validação:** `tools/ci/verify.ps1` 5/5 (`selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `tools/verificar_handoff.ps1` `HANDOFF OK`; Play MCP no `build.rbxlx` final com **`MessageError = 0`** (só avisos esperados de DataStore). 18 prints widescreen 16:9 em `debug_screenshots/lote03/` (`01_hud_spawn`, `03_pets_lista`, `05_fusao`, `07_loja_gamepasses_comprar`, `08_loja_pocoes`, `10_diario_colecao`, `13_roleta`, `14_presentes`, `14b_presentes_resgatado`, `15_codigos`, `36_codigo_ok`, `36b_codigo_erro`, `16_config`, `17_runas`, `18_gear`, `19_rebirth_bloqueado`, `19b_rebirth_liberado`, `20_santuario_aguardando`, `20_santuario_ativo`).
- **Gemini:** tentativa com `gemini-3.5-flash-lite` retornou **HTTP 403 PERMISSION_DENIED** (billing/verificação da conta Google); sem JSONs de visão nesta rodada — auditoria visual manual + matemática registrada no relatório.
- **Documentação:** `docs/qa/2026-12-21-lote-3-secundarios-rebirth-santuario-mobile.md`; `DEVLOG.md` atualizado. `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit.
- **Status da Sessão:** `AUDITADO_E_PUSHED`
- **Próximos passos:** Lote 4 (Admin/polimento final); publicar manualmente (`python tools/publicar_roblox.py`) quando autorizado; reexecutar análise Gemini quando o billing do provedor for regularizado; validação em aparelho touch físico opcional.

### 21/12/2026 - Lote 2: Roleta, Pets/Fusão, Loja, Diário e ajustes herdados (base `fd40c6b`)

- **Agente:** OpenCode (principal, fechamento autônomo); `src/client/ClientAnimationController.client.luau` intocado. **`tools/publicar_roblox.py` NÃO executado.** Runas/Gear/Presentes/Códigos/Config/Admin não redesenhados (Lotes 3–4).
- **Arquivos:** `src/client/Hud.luau`, `src/client/gameplay/RoletaController.luau`, `src/client/gameplay/EggHatchController.luau`, `src/client/ui/DiarioPanel.luau`.
- **Herdados:** texto branco bold + 1 contorno em `Pets`/`Loja`/`Diário`/`Poções`/`Roleta da Sorte`/grade inferior; `Códigos` acentuado; selo `GRÁTIS!` dentro do botão; badge do Diário oculto em 0 e branco nítido em círculo vermelho; chips de chance ordenados `Comum → Raro → Épico → Lendário` (`LayoutOrder` + `SortOrder`); `GuiaObjetivo` oculta no modal de ovo (`ModalOvo`).
- **Roleta (`RoletaController.luau`):** reescrita com tema escuro/roxo, moldura dourada grossa, cabeçalho azul com coroa e `ROLETA DA SORTE`, X vermelho glossy, roda 400×400 com 8 fatias/divisores/emblemas (`IconsConfig.url`, fallback de sigla, sem `??`), centro `SORTE`, ponteiro 12h, legenda `PRÊMIOS DA RODA`, botões `GIRAR GRÁTIS`/3 compras/Robux `em breve` via `UiTheme.botao`, `ZIndexBehavior.Global` e escala com reserva de 56 px para a hotbar (moldura 633×527 em y=12..539).
- **Pets/Fusão (`Hud.luau`):** grade 188×108 com ícone/inicial, estrelas `★`/`☆`, `Marca` 28×28, detalhe com `ViewportFrame` + fallback, vazio centralizado com CTA `ONDE ABRIR OVOS?`; rodapé de 3 botões dentro do modal (limite de texto 12–20 px); Fusão com receita `3x Normal → 1x Dourado`, multiplicadores, `3 disponíveis`, `FUNDIR` via `UiTheme.botao` e overlay vazio.
- **Loja (`Hud.luau`):** modal 0.88 de altura; Gamepasses com ícones reais (`PASS_ICONES`), estado único `POSSUI`/`COMPRAR N R$` via `UiTheme.botao`; Poções com 10 cards (frasco, `xN`, duração, `No inventário`, `COMPRAR NG` + `USAR`/`ESGOTADO`); Moedas com 6 pacotes, ícone `Ouro`/`CoroaVIP`, `EM BREVE` sem prompt e aviso textual.
- **Diário (`DiarioPanel.luau`):** Coleção com barra visível em 0/12, 5 marcos 182×84, grade 4×3 (12 cards visíveis), preview tingido/check/`Descoberto` e bloqueados com `?`/cadeado/`Abra ovos para revelar` sem corte; Missões com `AutomaticCanvasSize`, padding, `DIÁRIAS DE HOJE · recompensas resgatáveis`, última linha inteira e scrollbar afastada; `ContarDescobertos` preservado.
- **Validação:** `tools/ci/verify.ps1` 5/5 (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); Play MCP no `build.rbxlx` final com `MessageError = 0` (só 2 avisos esperados de DataStore); 13 prints em `debug_screenshots/lote02/` (`01`, `02`, `03`, `05`, `06`, `07`, `08`, `09`, `10`, `11`, `12`, `13`, `25`); Gemini `gemini-3.5-flash-lite` 13/13 JSONs (falsos positivos de hotbar/ordem da grade/ADM registrados no relatório).
- **Documentação:** `docs/qa/2026-12-21-lote-2-menus-principais.md`; `DEVLOG.md` e `PROJECT_STATE.md` atualizados. `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit.
- **Status da Sessão:** `AUDITADO_E_PUSHED`
- **Próximos passos:** Lote 3 (Runas, Gear, Rebirth, Presentes, Códigos, Config, Santuário + revisão mobile), Lote 4 (Admin/polimento final); publicar manualmente (`python tools/publicar_roblox.py`) quando autorizado.

### 20/12/2026 - Lote 0 e 1: Design System, Ovos, pilha de topo, prompts e Meteoro (base `3ceaee0`)

- **Agente:** OpenCode (principal, fechamento autônomo); `src/client/ClientAnimationController.client.luau` intocado. **`tools/publicar_roblox.py` NÃO executado.** Roleta, Pets, Loja, Diário, Códigos, Runas e Admin **não** redesenhados (Lotes 2–4).
- **Lote 0 (Design System):**
  - `UiTheme.luau`: tokens de paleta/semântica/raio/espaçamento/tipografia (`12/14/16/20/28`); `glossy` sem Frame sobre texto (em botão: `BrilhoFundo` com `ZIndex` menor, botão elevado a `ZIndex>=2`; em painel: `UIGradient`+borda); novo `UiTheme.botao` (normal/hover/disabled, texto branco bold + contorno único, disabled neutro com texto `(210,218,230)`) e `UiTheme.estadoBotao`.
  - `Hud.luau`: `aplicarContornos` reescrita (nunca altera `TextColor3`, sem `UIStroke` em texto, contorno só em texto claro `>=14 px` ou atributo `Contorno`, respeita `SemContorno`, ignora `<=13 px`); `estilizar` sem UIStroke contextual; i18n (`Diário`, `Poções`, `No inventário`, `Inventário`, `SEM`→`ESGOTADO`); badge `Diário` 12 px e oculto em `0`.
- **Lote 1:**
  - **Causa raiz dos prompts invisíveis:** `CustomPromptController` usava `MaxDistance = 18`; com o offset vertical a câmera ficava a ~18,5 studs do billboard e o Roblox fazia culling (`AbsoluteSize=0,0`) mesmo com `PromptShown`. Corrigido `MaxDistance = 40` e offset vertical limitado (`min(Size.Y*0.5, 2.6)+2.2`); prompt `Abrir Ovo` deslocado à direita/abaixo (`X=-4.4`, `Y=-1.0`) e `PromptOvo` oculta a `GuiaObjetivo`.
  - **Ovos (`EggHatchController.luau`):** modal 620×340, título caixa alta (`OVO DE PEDRA`/`CRISTALINO`/`CÓSMICO`), X vermelho glossy, chips de chances por raridade, botões `Abrir 1x`/`Abrir 3x`/`Auto: Desligado` via `UiTheme.botao` (sem `🔒`), cards com acentos (Fênix/Dragão/Prismático/Titã/Núcleo/Poção), `Etiqueta` 3D do ovo ocultada ao abrir e restaurada ao fechar. `GameConfig`: `Ovo Cósmico`, `Núcleo Singularidade`, `Núcleo Máx`, `Espaço do Inventário`.
  - **Pilha de topo (`Hud.luau`):** `BarraTopo → Anuncio → GuiaObjetivo → ChipsBuffs → AlertPopup`; anúncio 420 px com quebra/altura dinâmica (34–84); `AlertPopupController.definirY`.
  - **`WorldBuilder.luau`:** billboard do ovo de 6,4 → 5,4 studs.
  - **Meteoro (`GameServer.luau`):** `Placa` escura + `Tier`/`HP` GothamBold com contorno para contraste; `ocultarBarrasCristal` (raio 55) esconde `BarraCristal` da cratera enquanto o meteoro está ativo (11 barras ocultas) e restaura ao destruir/expirar.
  - **Rebirth (`Hud.luau`):** fills via busca recursiva, barras verde/dourada vibrantes, `REALIZAR REBIRTH` verde esmeralda + borda dourada quando liberado.
- **Play MCP (`build.rbxlx` final):** `MessageError = 0` (só 2 avisos esperados de DataStore). Prompts visíveis: Forja (`Vender Fragmentos`, 188×36), Altar (`Rebirth`, 104×36), Ovo (`Abrir Ovo`, Guia oculta), Baú (`Abrir Códigos`, 146×36), Meteoro (`Minerar Meteoro`). Rebirth com `Nível 10/10`/`Ouro 15K/10K` e `REALIZAR REBIRTH` ativo.
- **Prints/Gemini:** `debug_screenshots/lote01/` com `25/26/27_ovo_*.png`, `30_ovo_prompt.png`, `31_forja_prompt.png`, `32_bau_prompt.png`, `33_altar_prompt.png`, `35_meteoro.png`, `19b_rebirth_liberado.png`, `13_roleta.png` + 10 JSONs em `relatorios_json/` (`gemini-3.5-flash-lite`). Falso positivo em `30` (crop comprova ausência de sobreposição); pendências pré-existentes da Roleta/`ADM` registradas para Lotes 2–4.
- **Gates:** `tools/ci/verify.ps1` 5/5 (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `tools/verificar_handoff.ps1` `HANDOFF OK`.
- **Documentação:** `docs/qa/2026-12-20-lote-0-1-design-system-prompts.md`; `DEVLOG.md` e `PROJECT_STATE.md` atualizados. `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit.
- **Status da Sessão:** `AUDITADO_E_PUSHED`
- **Próximos passos:** Lote 2 (Pets, Loja, Diário, Roleta), Lote 3 (secundários + mobile), Lote 4 (Admin/polimento); publicar manualmente (`python tools/publicar_roblox.py`) quando autorizado.

### 20/12/2026 - Publicação da versão 260 e fechamento pós-publish

- **Agente:** OpenCode (principal, fechamento autônomo).
- **Publicação registrada (já no ar):** **versão 260**, `HTTP 200`, universe `10780483876`, place `109182943303424`, `https://www.roblox.com/games/109182943303424`, `build.rbxl` (`1001.2 KB` / `1.025.181` bytes), base `60150fd`. **`tools/publicar_roblox.py` NÃO executado nesta sessão.**
- **Ajustes que subiram na v260:** Altar 3D, Coleção, Rebirth, `BtVenderAgora`, Santuário, Extratores, Prompts `[E]`, Ovo, Meteoro, Lanternas.
- **Smoke check no `build.rbxlx` (`60150fd`, Play MCP):**
  - **Lanternas (`LanternasNormV=1`):** 5 lanternas com poste `3,4×0,32×0,32`, lâmpada `0,9`, luz `Range 11`/`Brightness 0,9`; base `Y=1,0` vs chão `Y≈1,0` (raycast). Print limpo de perto: `debug_screenshots/etapa_b/lanternas_v260.png`.
  - **Monetização:** `MonetizationEvent` com `{}` → 6 cards visíveis `COMPRAR` + botão `Vender 10 R$`; com `{"MestreForja"}` → 1 card `POSSUI`/`ATIVO` + 5 `COMPRAR` + botão `Vender Agora` branco puro `(1,1,1)` com contorno escuro, `TextSize=15` (`v260_mestre_forja.png`).
  - **Mobile/touch (revisão matemática; emulador não acessível via MCP):** `Botoes` no touch termina em `vp.Y-156`, 6 px acima da zona de pulo `150×150` em `844×390`, `667×375` e `1280×720`; `Config/Vender Agora/Runas` ficam na linha inferior do container, todos fora da zona. Prompt touch esconde `[E]`, `altura=30`, larguras `84/116/131` para `Abrir Ovo`/`Minerar Meteoro`/`Extrair Fragmentos`. `x366 ouro  x59 XP` mede 93 px em label lógico de 192 px (`TextWrapped=true`, sem truncate). `FORJA` `TextFits=true` (26 px em caixa de 40 px). `OVO DE PEDRA` completo em `v260_ovo.png` (Titulo `264×30`, `TextFits=true`).
  - **Santuário:** fluxo `AbrirSantuarioEter` → modal com `ATIVO AGORA em Vale Cristalino`, `HP 1800/1800`, timer `MM:SS` ao vivo (`00:01` → `Próximo evento em 01:05` → `00:50` → `00:37` → `00:07`; `v260_santuario.png`).
  - **Coleção:** `0/12 (0%)` antes; após seed de 3 pets, `3/12 (25%)`, 3 cards `Descoberto`, marcos coerentes; `ContarDescobertos` ignora chave inexistente e retorna 0 para `nil`.
  - **Console:** `MessageError = 0`; só avisos esperados de DataStore em place local e a stack do próprio harness (`AssistantCommand`/`VirtualInputManager`).
- **Limpeza:** `.opencode/objetivo_rodada*.md` removidos; `build.rbxl*`, `sourcemap.json`, `debug_screenshots/` e `.opencode/auto_loop_logs/` confirmados no `.gitignore`; `assets/refs-ui/` intocado e fora do commit.
- **Documentação:** `docs/qa/2026-12-20-fechamento-v260.md`; `DEVLOG.md` e `PROJECT_STATE.md` atualizados.
- **Gates:** `tools/ci/verify.ps1` 5/5 (`luau-lsp 0/0`, `selene 0/0`, `stylua OK`, `rojo build OK`); `tools/verificar_handoff.ps1` `HANDOFF OK`.
- **Status da Sessão:** `AUDITADO_E_PUSHED`

### 19/12/2026 - Micro-rodada de polimento visual (Grip, Prompt, Ovos/Meteoro, Lanterna, Vender)

- **Agente:** OpenCode (principal, sem subagentes); zero mudança de gameplay e `ClientAnimationController.client.luau` intocado. **`tools/publicar_roblox.py` NÃO executado.**
- **Grip (`GameConfig.luau`):** os 5 `Grip` viraram `CFrame.new(pos) * CFrame.Angles(0, rad(97), 0) * CFrame.Angles(rad(pitch), 0, 0)` (broca = -X local; yaw 97° põe a ponta para frente e pitch negativo sobe). T1 `(0,-0.25,-0.3)`/P −12°, T2 `(0,-0.3,-0.32)`/P −10°, T3 `(0,-0.4,-0.3)`/P −16°, T4 `(0,-0.1,-0.24)`/P −8°, T5 `(0,-0.45,-0.36)`/P −20°. Medido T1 no Play: `dotFrente=0,9715`, `dotCima=0,2279`.
- **Prompts (`CustomPromptController.luau`):** `TextService:GetTextSize` (GothamBold, ação 15 desktop/12 touch) → pílula justa (medida 117×36 para `[E] Abrir Ovo`, cobre `Minerar Meteoro`/`Extrair Fragmentos`); `AlwaysOnTop=true`, `MaxDistance=18`; touch esconde `[E]`, centraliza ação, altura 30.
- **Ovo (`WorldBuilder.luau`):** billboard 280×86 (~35% menor que 430×132), offset 6,4, acentos `Épico`/`Lendário` em `rotulosRar`/`rotuloR`; `TextWrapped=true` junto de `TextScaled` e subtítulo em 2 linhas curtas; `Titulo` 30px e `Subtitulo` 49px medidos (264×30 / 266×49), tudo legível abaixo da barra `GUIA`; `OvosNormV=8`.
- **Meteoro (`GameServer.luau`):** billboard 236×62, offset `(chaoY+tamCaixa.Y)-alvoQueda.Y-1,6` (medido 4,56), `Fundo` escuro `(10,14,22)` 0,22 + `UICorner` 8, stroke 0,1, `LightInfluence=0,1`, `TextWrapped=true` para `TextScaled` em `METEORO ETÉREO\n2700 / 3000`; capture mostra rótulo legível sobre a rocha.
- **Lanterna (`ModelFactory.luau` + `WorldBuilder.luau`):** poste 3,4×0,32, lâmpada 0,9 em Y=3,7, luz 11/0,9; novo `normalizarLanternas` ajusta in-place as 5 lanternas do `MapaFixo` (detecta `Poste.Size.X > 4`, mantém o chão) com gate `LanternasNormV=1`.
- **Vender Agora (`Hud.luau`):** `TextSize=15`, texto branco puro `(1,1,1)`, contorno escuro `(8,26,14)` transparência 0,3, fundo `(24,138,76)`; medido no Play (stroke 0,35, fundo `0.094,0.541,0.298`), mesmo peso de `Pets`/`Loja`/`Diário`.
- **Evidências:** `debug_screenshots/etapa_b/{extrator_novo,ovo_prompt_novo,meteoro_novo2}.png` (cópias em `.opencode/screenshots/etapa_b/`); Play final sem `MessageError` (só avisos esperados de DataStore e o aviso pré-existente de juntas do pet). Relatório: `docs/qa/2026-12-19-polimento-visual-micro.md`.
- **Gates:** `tools/ci/verify.ps1` 5/5 (`luau-lsp 0/0`), `tools/verificar_handoff.ps1` `HANDOFF OK`.
- **Status da Sessão:** `AUDITADO_E_PUSHED`

### 19/12/2026 - Verificação pós-2d56a1b: rótulo do Vender e timer do Santuário de Éter

- **Agente:** OpenCode (principal, verificação + correção mínima em `Hud.luau`).
- **Gamepasses no Studio:** no Play local (`IsStudio=true`, `GameId=0`), `MarketplaceService:UserOwnsGamePassAsync(Tugossauro/186553542, id)` retornou `true` para todos os 11 passes; `MonetizationServer.carregar` → `Monetization.sincronizar` → `Hud.monetizacao` pintou os 6 cards como `POSSUI`/`ATIVO`. Não há checagem de ADM nesse fluxo; é o comportamento do Marketplace no Play local de Studio, e o `Nv.1/R0` é o save em memória (DataStore indisponível em place local).
- **Bug real do botão Vender:** `BtVenderAgora` mora em `Botoes.Legado`, mas `piscarVenda` e `Hud.monetizacao` usavam `FindFirstChild("BtVenderAgora")` não recursivo e nunca achavam o botão. Corrigido para busca recursiva + `IconeTexto.aplicarEm` (remove o cadeado textual sem duplicar ícone). Resultado validado pelo caminho real do evento `MonetizationEvent`: todos os passes (Studio) → botão `Vender Agora` ↔ cards `POSSUI/ATIVO`; parcial com `MestreForja`+`DobroXP` → botão `Vender Agora` ↔ esses 2 cards `ATIVO`/demais `COMPRAR`; sem passes → botão `Vender 10 R$` ↔ todos `COMPRAR`. Evidência: `debug_screenshots/etapa_b/{gamepasses_novo,santuario_novo}.png`.
- **Santuário de Éter:** o `--:--` de `santuario_novo.png` era artefato da captura: o `Hud.alternar("SantuarioEter")` chamado direto pelo `execute_luau` do MCP usa uma cópia de módulo sem `montar` (sem refs), então só tornava o frame visível e não chamava `atualizar()`. No fluxo real (`AbrirSantuarioEter` do servidor → `init.client` → `SantuarioEterPanel.abrir()`), `atualizar()` roda na abertura + loop 0,25 s e mostra `MM:SS`: medido `00:12`, `00:16 → 00:14` e `00:03` na captura nova `santuario_novo.png`.
- **`EterStatus` sem nil:** servidor cria a pasta com `Ativo=false`, `Restante=Config.Eter.PrimeiroAtraso (45)`, `Vida/MaxVida=1800`, `Zona=2` antes de qualquer jogador; `publicarEter` atualiza a cada 0,5 s; cliente lê com `tonumber(...) or 0`/`or MaxHP`. Medido client `Restante 26→15→14` com atributos completos; nenhum `nil`.
- **Gates:** `tools/ci/verify.ps1` 5/5 (selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK); `tools/verificar_handoff.ps1` HANDOFF OK; Play novo sem `MessageError` de script (só avisos esperados de DataStore). **Publicação não executada** (instrução explícita).

### 19/12/2026 - Rodada cirúrgica: Coleção 8/12, Altar 3D assentado, Rebirth compacto e polimentos

- **Agente:** OpenCode (principal, rodada autônoma/textual).
- **Altar de Rebirth 3D:** o `GetBoundingBox()` do Model gira os eixos (Y=24,79 / Z=34,13), então o offset de 30% precisa usar `MeshPart.Size.Y` (34,125), não o bbox do Model. `apoiarTemplo` agora assenta a base larga visível da malha `3d_08_SantuarioEter` no piso da plataforma; `AltarNormV=5` força a renormalização. Medição no Play: MeshPart bottom=-6,898 (base visível no piso 3,34) e pedestal do cristal top=6,06, sem vão e sem cobrir o cristal. Evidência: `debug_screenshots/etapa_b/altar_3d_novo.png`.
- **Diário > Coleção:** `DiarioPanel` usa `DiarioConfig.ContarDescobertos` (mesma regra dos cards `Descoberto`) para cabeçalho, percentual e 5 marcos. No Play novo, 0/12 descobertos mostrou 0 cards e marcos 0/1..0/12 coerentes; o print anterior `diario_8de12.png` mostra 8/12 com 8 cards e marcos `(8/9)`/`(8/12)`. Abas inativas com contraste maior; marcos em `ScrollingFrame` 78 px, botões 170x68 e TextSize 12.
- **Modal Rebirth:** removido o círculo escuro/rodapé vazio; janela `.68x.42` (max 880x320, min 320x312), cartões em y=40 h=132, rodapé em y=180, `Falta` y=186, botão y=212 h=44 e aviso y=-26. Benefícios/resumo com fontes 17/15 e contraste maior. Evidência: `debug_screenshots/etapa_b/rebirth_novo.png`.
- **Mobile (código):** `PilhaMult` em 2 linhas no touch (altura 40, TextWrapped, deslocamento +12), selo `GRÁTIS!` no canto superior direito (74x15, TextSize 8) e `Roleta da Sorte` em largura total; prompt `[E]` em 128x30. Não houve emulação de iPhone nesta rodada.
- **Polimentos:** badges `0`/vazios ocultos; billboard do meteoro em 2 linhas `METEORO ETÉREO\n<vida> / <vida>`; `Tool.Grip` dos 5 extratores inclinado `Angles(0,-12°,-8°)`; disco do baú virou anel de 24 segmentos ciano com pulso (0,55→0,74); botão `Vender` verde 14 GothamBlack com stroke; `Íman` → `Ímã Etéreo`; selo `MELHOR VALOR` 74x15 no canto (título com respiro); rodapé do Santuário 13 px cor (214,226,242).
- **Gates:** `tools/ci/verify.ps1` 5/5 (selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK) e `tools/verificar_handoff.ps1` HANDOFF OK. Play no build novo sem `MessageError` de script; apenas aviso esperado de DataStore em Studio.
- **Prints:** `debug_screenshots/etapa_b/{altar_3d_novo,diario_novo,rebirth_novo,bau_novo,gamepasses_novo,santuario_novo,meteoro_novo}.png`.

### 19/12/2026 - Rodada cirúrgica final: polimento de modais/HUD + auditoria e entrega textual

- **Agente:** OpenCode (principal, rodada autônoma/textual; sem subagentes).
- **Continuação de `4d6f405`:** polimento final em 4 arquivos de `src/` + documentação.
  - `src/client/Hud.luau`: Gamepasses com fundo escuro translúcido (sem cinza padrão no `ScrollingFrame`), padding 8px, selos curtos `MAIS POPULAR`/`MELHOR VALOR`, ícones com respiro, `gradePasses` com 54px reservados e `Ver todos` em `(0.5,0,1,-8)`; Rebirth `.72×.78` com rodapé próprio, aviso/falta de alto contraste, botão em `(1,-62)`; `GRÁTIS!` sem cortar `Roleta da Sorte` e `PilhaMult` com ícone XP sem sobrepor texto; `subirConteudo`/`deslocarConteudo` normalizam fundo de `ScrollingFrame`.
  - `src/client/ui/DiarioPanel.luau`: `ClipsDescendants=true`, conteúdo com margem inferior, listas/paddings à direita para barra de rolagem, separador ` · ` entre recompensas, acentos visuais (`DIÁRIO`, `CAPÍTULO`, `DIÁRIAS`).
  - `src/client/ui/SantuarioEterPanel.luau`: modal compacto `.60×.53` (max 640×470), rodapé `Evento global...`, textos secundários 11/12, ZIndex de cartões 11/labels 12/botões 13, recuperação de referências em frame já montado, timer ao vivo via `EterStatus`.
  - `src/server/WorldBuilder.luau`: placa 3D `BauCodigos.Etiqueta` removida em `normalizarMapaFixo` e no caminho clássico (evitava conflito visual com `GUIA`; prompt do baú permanece); ovos com billboard RichText 430×132 e prompt no centro; altar/santuário/torres e portais normalizados; 0 `AnelEter*`.
  - `src/client/ui/CustomPromptController.luau`: prompt compacto `186×50` (touch `168×42`), `AlwaysOnTop=false`, `MaxDistance=24`.
- **Gates:** `tools/ci/verify.ps1` 5/5 (sourcemap OK, selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK). `tools/verificar_handoff.ps1` OK.
- **Play MCP real (`build.rbxlx`, viewport 1485×764):** console sem `MessageError`/erro de script (só avisos esperados DataStore/`rbxassetid://203785492`). Server: meteoros pousados (13 pedras, cratera, marca, 4 brasas, 3 luzes, 0 colisão); `EterStatus` ao vivo; altar `3.3400173` vs pedestal `3.3400191`; 0 `AnelEter*`; pets Tita/Fênix/Dragão com meshes reais; `IrSantuarioEter` teleporta para `(10;4,88;310)`.
- **Client:** Santuário ativo `ATIVO AGORA em Vale Cristalino`, `HP 1800 / 1800`; Diário/Missões com 5 principais + 4 diárias e recompensas explícitas; Gamepasses 3×2 com preços/`COMPRAR`; Rebirth em 2 colunas com folga de 20px no rodapé.
- **Auditoria HUD (`tools/qa/auditar_hud.luau`):** `OverlapsInterativos=[]`, `TextosTruncados=[]`, 56 visíveis; apontamentos restantes são falsos positivos 2D (`BarraTopo` no topo-centro aprovado acima do `GuiInset`, filhos de `BillboardGui` em `(0,0)`, `Botoes` em desktop sem toque — no touch o layout sobe 156px). `[HUD OK]`.
- **Visão:** `analisar_print.py --modelo gemini-helium` — Gamepasses e Santuário `ok`; Diário apenas corte de rolagem; Rebirth/HUD apenas proximidades visuais sem sobreposição medida. Capturas em `.opencode/screenshots/etapa_b/` + cópia em `debug_screenshots/etapa_b/`.
- **Documentação:** `DEVLOG.md` e `docs/qa/2026-12-19-rodada-cirurgica-ux.md` atualizados.
- **Git/Publish:** commit desta rodada e push `main`; `tools/publicar_roblox.py` **NÃO executado**. Temporários `.opencode/objetivo_rodada.md`, `assets/refs-ui/`, logs/prints fora do commit.
- **Status da Sessão:** `AUDITADO_E_PUSHED`
- **Próximos passos:** publicar manualmente (`python tools/publicar_roblox.py`) quando autorizado; opcional validar layout touch em dispositivo/emulação real.

### 19/12/2026 - Rodada cirúrgica de gameplay/UX/3D + auditoria de portabilidade (Play MCP limpo)

- **Concorrência:** `tools/auto_loop.py` em background (PID 22336, rodada 3/4 aguardando limite) foi encerrado via `STOP_LOOP` em `.opencode/auto_loop_logs/` (`fase=parado_por_stop_loop`); nenhum outro processo escrevendo em `src/`.
- **Alterações aprovadas (10 arquivos + 1 novo):**
  - `GameServer.luau`: meteoro reescrito (queda VFX sem colisão, pouso garantido no chão via raycast, cratera + 8–14 `PedraImpacto` ancoradas sem colisão, limpeza em `Alerta+60,7s`); `EterStatus` sincronizado no `ReplicatedStorage` e remote `IrSantuarioEter`; diárias creditam Ouro real.
  - `WorldBuilder.luau`: `limparArtefatosLegados` (remove `AnelEter*`/`CristalAnel*`/`MeteoroAro*`/`MeteoroMarca*`/`MarcasMeteoro`/`OrbeCoroa*`), `NormV=4` + gates independentes `AltarNormV=3`/`OvosNormV=3`/`HorizonteNormV=3`; `apoiarTemplo` assenta o templo dos santuários no piso; anéis gigantes suspensos removidos do horizonte (mantidas as 2 colunas de luz); ovos com prompt no centro real (`PromptAnchorOvo`, billboard 430×132, RichText por raridade) e alcance de extração limitado a 12.
  - `Hud.luau` + `ui/SantuarioEterPanel.luau` (novo) + `init.client.luau`: cards de Gamepasses com tema/ícone/bullets/selo e proteção de ID 0; modal do Altar de Rebirth em 2 colunas (barras Nível/Ouro + comparação Atual×Após); `BarraTopo` centralizada, `GUIA` em pílula de alto contraste, 5 botões principais sem rótulo duplicado e `Botoes` compacto no mobile; painel do Santuário de Éter com status ao vivo/HP/recompensa/buff/ações `IR ATÉ O CRISTAL` e `FECHAR`.
  - `ui/DiarioPanel.luau` + `core/QuestService.luau` + `QuestConfig.luau`: missões/diárias com recompensa explícita (Ouro/Gemas/Poção), `RESGATAR` funcional validado no servidor (Ouro creditado via `Registrar("OuroGanho")`), barra/progresso vivos; Coleção com `X/Y (%)`, silhueta bloqueada e marcos resgatáveis com recompensa visível.
  - `ui/CustomPromptController.luau`: billboard menor (`186×50`, `MaxDistance=24`, `AlwaysOnTop=false`) e alvo touch `168×42`; fonte 11–20.
  - `GameConfig.luau` + `ModelFactory.luau`: `Grip`/escala dos 5 tiers de ferramenta (palma da mão, ponta para frente/cima) e `Grip` no terço inferior do cabo; aliases sem acento de `petVisual` (`Tita Ancestral`, `Fenix de Quartzo`, `Dragao Prismatico`).
- **Gates:** `tools/ci/verify.ps1` PASSOU 5/5 (rojo sourcemap OK, selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK). `tools/verificar_handoff.ps1` PASSOU (`HANDOFF OK`). `build.rbxlx` regerado pelo Rojo em 19/12/2026 03:25:48.
- **Play MCP real (`build.rbxlx`):** Studio reaberto no build novo; Play iniciado/encerrado. Console: **0 `MessageError`/erros de script**; apenas 2 avisos esperados de DataStore em place local não publicado e 3 avisos pré-existentes `rbxassetid://203785492` (tipo de asset). Runtime Server: `NormV=4`, `AltarNormV=3`, `OvosNormV=3`, `HorizonteNormV=3`, 62 estações, 52 cristais, 0 artefatos legados (`AnelEter`/`OrbeCoroa`/`MeteoroAro`), `altarMinY=3.360` vs `pedestalTopY=3.340` (Δ 0,02). Client: `AetherHud`, `JanelaLoja`, `JanelaDiario`, `JanelaSantuarioEter` presentes; viewport MCP `1485×764`.
- **Git/Publish:** arquivos temporários mantidos fora do commit (`.opencode/objetivo_rodada.md`, `assets/refs-ui/`, `.opencode/auto_loop_logs/`). Commit/push na `main`; **`tools/publicar_roblox.py` NÃO executado** (instrução explícita).
- **Status da Sessão:** `AUDITADO_E_PUSHED`
- **Último Agente:** `01-orquestrador` (auditoria de portabilidade/compilação + Play MCP)
- **Data/Hora (BRT):** `2026-12-19`
- **Branch / Último Commit:** `main` (base `ea0da5a`; commit desta sessão no fechamento)
- **Foco Atual:** Auditoria concluída com gates 5/5, HANDOFF OK e Play MCP sem `MessageError`. Pendências: publish manual via `python tools/publicar_roblox.py` quando autorizado; validação visual 16:9/mobile por API de visão (sem env vars).

### 18/12/2026 - Correção visual v229 (Etapa B, autônomo/textual)

- **4 bugs visuais (Hud.luau):**
  - `BtAdmin` × `Lateral`: `BtAdmin` reposicionado abaixo de `BarraTopo` (`yAdmin=topoBottom+6/8`), oculto por padrão (`Visible=false`, sem flash) e só ocupa espaço com `Admin==true` (atualizarAdmin dispara relayout). `Lateral` desce para `yAdmin+hAdmin+8` apenas quando admin visível; caso contrário fica em `topoBottom+10`. Em mobile pequeno+touch sem admin, `Lateral` é ocultado (topo/mochila já mostram essencial) para não invadir thumbstick.
  - `Botoes`/legados cortados: container `354x176` (largura real 3*114+2*6). Linha1 `Pets/Loja/Diário` 114px; linha2 `Poções` 114 + `Roleta da Sorte` 234 (mesma largura total 354). Legados em `UIGridLayout` 3 colunas x 2 linhas (`CellSize 114x30`, padding 6x6), fonte 12, padding interno. Layout responsivo com `AnchorPoint 1,1`, margem direita 16 desktop / 156-160 touch (zona pulo 150x150), escala clamp para caber 100% no viewport e proteção contra hotbar central.
  - `Badge`: sem texto/nome de botão por padrão (`Visible=false`, `Text=""`, `AutomaticSize=X`+padding). Badges reais só para alertas: Diário (marcos/missões resgatáveis calculados de `PetsDescobertos`/`DiarioMarcosResgatados`/`Missoes`), Poções (qtd em `BoostInventory`), Roleta via selo `GRÁTIS!` separado (somente giro grátis). Pets/Loja sem alerta.
  - `BarraTopo`/`Lateral`/`GuiaObjetivo`: top bar centralizada no centro da faixa segura (`AnchorPoint 0.5,0`, reserva PlayerList/ícones nativos), XP/Nível compactados. `Lateral` simplificado para `Mult + PRÓXIMO REBIRTH` (Ouro/Gemas/Mochila/Prestigio ocultos; refs `Hud.atualizar` preservadas). `GuiaObjetivo` em pílula escura semitransparente (0.35) com corner/padding/stroke, centralizada abaixo da topbar.
- **Portal (1 linha):** aro visível vem do asset 3D intencional `Visual_3d_23_Portal`/`Portal3D_*` normalizado em `WorldBuilder.normalizarPortais`; `ArcoPortal/PortalAro/Sapata/Lintel` antigos são removidos por limpeza (lógica de barreira `BarreiraPortal_*/VeioPortal*` preservada).
- **Pontos cegos Etapa B (rechecados):** HP cristal Billboard (`GameServer.luau:714-740`) sem `AlwaysOnTop`/com offset; hotbar `NomeHotbar` tier 5 (`GameConfig.luau:166`) + atributo `NomeCompleto` (`GameServer.luau:261`) + lookup por atributo (`init.client.luau:30`); Roleta safe area/`UISizeConstraint 260x240`+`UIScale` (`RoletaController.luau:299-352,520-546`); `JanelaPocoes/JanelaMissoes/JanelaCodigosLegacy` sem fluxo principal (Poções abre Loja aba Poções).
- **Gates:** `verify.ps1` PASSOU (selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK). `verificar_handoff.ps1` PASSOU. `python -m py_compile tools/analisar_print.py` e `tools/preparar_lote2.py` => 0.
- **MCP Play real:** Studio local abriu `build.rbxlx`, Play start/stop OK. Console sem `MessageError`/erros de script; avisos esperados DataStore em memória (place local). Captura 16:9: `debug_screenshots/etapa_b/etapa_b_fix_1280x720.png`. `auditar_hud.luau` executado no Client mas `ViewportSize` reportado `1x1` pelo MCP nesta sessão (ambiente) => JSON geométrico não confiável como prova visual. `VISION_*` ausentes => `analisar_print.py` não executado.
- **Publish:** NÃO EXECUTADO (sem evidência visual mobile confiável 844x390/667x375 por API de visão). Comando pendente: `python tools/publicar_roblox.py`.
### 17/12/2026 - Etapa B fechamento textual (autônomo)

- **Pontos cegos fechados (código):**
  - Barra HP do cristal (`GameServer.criarBarraCristal`): Billboard menor `5.2x1.7`, `StudsOffset 0,6.6,0`, `MaxDistance=55`, `AlwaysOnTop=false`.
  - Hotbar/mobile (nome quebrado): `GameConfig.Gear[5].NomeHotbar = "Nucleo Max"`; tool usa `NomeHotbar` e mantém nome completo em `NomeCompleto`; cliente detecta tool por atributo `AetherTool`.
  - `RoletaController`: safe area corrigida (`IgnoreGuiInset=false` + `ScreenInsets=CoreUISafeInsets`), `UISizeConstraint Min 260x240 Max 760x700`, `UIScale` responsivo.
  - `Hud.luau` (sem restore): B2 topo com pílulas centralizadas Ouro/Gemas/Multiplicador/Rebirth (`UiTheme.numero`) + XP com `ClipsDescendants`; `BarraMochilaHUD` acima hotbar; 5 botões principais com badges (Pets/Loja/Diário/Poções/Roleta da Sorte); fluxo único Poções abre Loja aba Poções; `BtAdmin` oculto por padrão/posição segura; Loja Poções dinâmica por `BoostConfig.Ordem`+fallback (inclui `sorte_15/30`,`xp_15/30`) com estoque/cronômetro real/USAR/COMPRAR; Gamepasses 3 colunas (3x2 visível) + `Ver todos` para 11; Runas com `JanelaRunas` + compra remota; layout responsivo por viewport/touch.
  - `CustomPromptController`: touch sem teclado oculta `[E]`, ação centralizada/fallback "Interagir", billboard maior/alvo mais amigável.
- **Regressão (busca):** sem recriação de remanescentes proibidos; referências em `WorldBuilder` são limpeza/compat. Venda `ForjaArcana/Vender/VenderAgora`, cristais/Blueprint e barreiras de portais intactos. Admin valida `AdminService.PodeAdmin` no servidor.
- **Ponte visão (stdlib):** `tools/analisar_print.py`, `tools/qa/auditar_hud.luau`, `docs/qa/ponte_visao.md` criados. `py_compile` OK.
- **Lote 2:** `modelos_lote2_prontos.zip` ausente; criado `tools/preparar_lote2.py` e `docs/auditoria/lote2_checklist.md`.
- **Gates:** `verify.ps1` PASSOU (selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK). `verificar_handoff.ps1` PASSOU.
- **Play MCP real:** build.rbxlx aberto, Play real iniciado/parado. Console sem `MessageError`/erros de script; avisos esperados de DataStore em Studio local. Screenshots textuais em `debug_screenshots/etapa_b/etapa_b_1280x720.png` e `debug_screenshots/etapa_b/etapa_b_mobile_like.png`. `auditar_hud.luau` em Play: sem overlaps visíveis; invasões remanescentes de prompt/AetherHud em zonas mitigadas por reposicionamento (validação API de visão não executada: env vars ausentes).
- **Publish:** **NÃO EXECUTADO** (faltou evidência visual mobile por API de visão). Comando pendente: `python tools/publicar_roblox.py`.
- **Status da Sessão:** `ETAPA_B_CORRIGIDA_VISUALMENTE_CODIGO` (4 bugs visuais v229 corrigidos em código + gates verdes + Play MCP real sem `MessageError`; auditoria geométrica MCP limitada por Viewport 1x1 no Client nesta sessão; publish NÃO executado sem evidência visual mobile confiável)
- **Último Agente:** `OpenCode` (correção visual Etapa B v229, autônomo/textual)
- **Data/Hora (BRT):** `2026-12-18`
- **Branch / Último Commit:** `main` (`b0284f0` = Etapa B fechamento textual; commit desta sessão será criado antes do push)
- **Foco Atual:** Correção visual HUD v229: BtAdmin fora do Lateral (admin-only, sem flash), Botoes/legados alinhados sem corte (354px, 3x2 legados, safe areas mobile), badges reais sem repetir nome, BarraTopo centralizada + Lateral simplificado + GuiaObjetivo em pílula. MCP Play sem MessageError; viewport MCP reportou 1x1 (auditoria geométrica não confiável). Pendente: validação visual 1280x720/844x390/667x375 por API de visão (env ausente) antes de publish.

### 15/12/2026 — Etapa A (A1–A6)

- **A1 (estações/altar):** `normalizarEstacoes`/`normalizarAltar` em `src/server/WorldBuilder.luau`. MesaGear 9,5×5,8×5,6 · MaquinaFusao 14,0×10,9×6,0 · ForjaArcana 10,5×11,2×11,2, todas com delta 0 de base no chão. Altar `Visual_3d_03_AltarRebirth` é irmão de `SantuarioRebirth`: assentado sobre a `Plataforma` (topo 3,34 → base 3,36), degraus Slate colidíveis, prompt invisível em topo+1,20 (raio 16, sem LOS). **Novo:** a ilha `Visual_3d_08_SantuarioEter` é erguida para a base ficar 10 studs acima da plataforma — antes ela cobria o altar.
- **Bug de base corrigido:** off-by-one em `CFrame:GetComponents()` em `minYDe`/`minYDaPeca`/`maxYDaPeca` (liam R11/R12/R20 em vez de R10/R11/R12); `Model:GetBoundingBox()` devolve caixa orientada e não serve de base no mundo — use `Part.Position.Y ± Size.Y/2` quando só há rotação em Y.
- **A2 (portais):** `aprumar` + `normalizarPortais`: portal em pé (Y=(0,1,0)) e perpendicular à ponte, centrado em `Config.Portais[i].Posicao` → (0, 10,72, 150) e (0, 10,72, 450); geometria antiga removida/oculta; véu 8,4×9,6×0,4 no centro da abertura, ciano (60,230,220) no Mundo 1 e magenta (200,80,255) no Mundo 2.
- **A3 (ovos):** `VisualOvo` centralizado em XZ sobre `PontoOvo` e assentado (base = PontoOvo.Y + 0,05; medido 2,40 vs 2,35). `BillboardGui` com `Adornee = PontoOvo`, 220×64, offset 3,8, MaxDistance 40. Eclosão: ±8° em X/Z + tremor + pulso de escala 14% (`ClientAnimationController`), agora comparando `workspace:GetServerTimeNow()` (o `os.clock()` de VMs diferentes não é comparável).
- **A4 (cristais/árvores):** `povoarCristais` com 2 passadas (32 tentativas) → **52/52**; `Extrator.Raio = 15`. Árvores: todas excluídas do raycast, jitter ±1,2 studs, Y aleatório e escala 0,85–1,20 · 39/39 assentadas.
- **A5 (ferramentas):** `GameConfig.Gear[].Grip`/`Escala` por tier — T1 1,2 (grip (0,−0,6,0), picareta em pé), T2 1,2 (broca apontada à frente), T3 1,2 (lança em pé), T4 0,95 (`Angles(−90°,0,0)`, manopla envolvendo a mão), T5 1,6 (inalterado). `ModelFactory.ferramenta` usa `Gear[indice].Escala`.
- **A6 (meteoro):** após o pouso, `PivotTo` no modelo inteiro, `CanQuery`/`CanCollide`/`CanTouch` em todas as peças, `MarcaMeteoro` discreta (10×0,05×10, Slate, 0,55), 5 `CrostaMeteoro`, ClickDetector 40 + ProximityPrompt 14, limpeza em `Alerta + 60,7 s` (observado: meteoro da zona 1 sumiu; o da zona 2 era o novo do ciclo de 180 s).
- **Evidências:** `debug_screenshots/etapa_a/` com 10 PNGs 16:9 — *antes* (`estacoes_mesa_antes`, `forja_antes`, `fusao_antes`, `portal_antes`, `altar_antes`, `ovo_antes`, de `auditoria_v2/`) e *depois* (`mesa_depois`, `ovo_depois`, `portal_depois`, `altar_depois`). Laudo do QA em `docs/qa/2026-12-15-etapa-a.md` (`[TESTE OK]` em altar, santuário, ovos, portais, atributos e log; 0 `MessageError`). Gates `verify.ps1` 5/5.
- **Entrega:** commit `645f818` (114 arquivos) → `Publish` **versão 223** (place `109182943303424`, universe `10780483876`, HTTP 200) → `git push` OK. **Resíduo local:** `assets/refs-3d/refs.zip` e `assets/refs-3d-nobg/ref_lote2.zip` ficaram **staged** no índice (o orquestrador não tem `git restore` na allowlist); rodar `git restore --staged` neles antes do próximo commit.
- **Pendente/avisos:** Forja e Fusão ficam a ~100 studs da MesaGear e não têm print "depois" próprio (só os números de base/escala). Studio da nuvem (`2f5b5008…`) segue sem sync do Rojo — a validação roda em `build.rbxlx`. `assets/MapaFixo.rbxm`/`assets/Assets3D.rbxm` **não precisam** ser re-salvos para o jogo (normalização é em runtime); para o visual em Edit bater com o runtime seria preciso reaplicar e re-salvar. Lote 2 (15 modelos) segue externo (Kaggle).

### 14/12/2026 — Pacote ref_lote2 + Plano Técnico v2

- **Pacote:** `assets/ref_lote2.zip` (15 PNGs, 10,78 MB) + `assets/refs-3d-nobg/`; conferência em `docs/auditoria/recortes_lote2.md` (15/15 alpha limpo, sem fundo preso, sem halo real). `assets/refs-ui/` com 6 PNGs 1344×756.
- **Ferramentas:** `tools/limpar_refs_2d.py` agora remove fundo preso e corrige halo; `tools/verificar_recortes.py` novo.
- **Plano:** `docs/auditoria/plano_execucao_v2.md` cobrindo portais/pontes, estações/marcadores, colisões/escalas/VIP, cristais/árvores/meteoro, ovos/pets/ferramentas, HUDs/Admin, slots do lote 2 e Etapas A/B/C.
- **Achados novos:** portal antigo = `Pilar1/2`/`Viga` invisíveis + `Montante1/2` visíveis; quadrados brancos = plinth dos meshes v1; círculos verdes/vermelhos vêm do caminho clássico; `PontoOvo` dentro do `Pedestal`; `3d_26` sem `CanQuery`.
- **Nada foi alterado/commitado/publicado.** Studio em Edit; `MapaFixo` 404 filhos/68 estações.

### 14/12/2026 — Auditoria v2 somente leitura (HUD, cena e UX)

- **Relatório:** `docs/auditoria/auditoria_v2.md` (mapa de causas, Plano A/B/C, dúvidas e riscos).
- **Prints:** `debug_screenshots/auditoria_v2/` (12 capturas 16:9 da janela do Studio) + capturas limpas de viewport via MCP anexadas no chat.
- **Achados P0:** path `AetherForge.Estacoes` vs `MapaFixo.Estacoes` em 6 call sites; ovo sem âncora cai; cristal visual 16,8 studs do nó invisível; `Tool.Grip` identidade; meteoro `CanQuery=false`; portal 3D diagonal + peças antigas; spawn sem praça/anel.
- **Achados P1:** estações flutuando/escala; árvores invisíveis; VIP barreira sólida; HUD `Retencao.Fill` 312 vs 218; `BtAdmin` sempre visível; alerta cobre a barra; Loja/Missões/Pets/Poções/Presentes/Roleta com problemas visuais.
- **Decisões pendentes:** layout do HUD (refs arcade vs atual), Diário (coleção vs missões), Loja (11 vs 6 passes), spawn com ilha `3d_33`, VIP gate `3d_29`, orçamento do lote 2.
- **Nada foi alterado/commitado/publicado nesta auditoria.** Studio em Edit; `MapaFixo` com 404 filhos e 68 estações.

## 1. Última Sessão & Handoff

### 14/12/2026 — Arquitetura híbrida: `MapaFixo` + `Assets3D` com os 36 modelos rigados

- **Importação dos 36 FBX (Open Cloud):** `POST /assets/v1/assets` com `assetType=Model` e `creationContext.creator.userId=186553542`, 36 operações aguardadas até `done`. Modelos inseridos em `ReplicatedStorage.__rigged_import` e promovidos a `ReplicatedStorage.Assets3D` (pasta antiga virou `Assets3D_glb_backup` e foi descartada). **O 3D Importer nativo não foi usado** — nenhuma janela do Windows precisou de clique.
- **Estrutura importada:** cada Model tem 1 `MeshPart` primário + `Bone`s (2 a 6) + `AnimationController`. O importador **descarta as Actions do FBX**: sobram apenas `InitialPoses` (24 `CFrameValue`), removidas na clonagem. Por isso a animação é **procedural nos ossos** no cliente.
- **Padronização:** `PrimaryPart` em todos os 36; Pets (7 voadores/5 terrestres), Ferramentas (5), Ovos (3) e Moeda com `Anchored=false`, `CanCollide=false`, `CanTouch=false`, `CanQuery=false`, `Massless=true`; estações/baús/cristais/portal/placas/árvore/meteorito ancorados e colidíveis. Ferramentas têm o `MeshPart` renomeado para `Handle`, `Grip` na origem e `Beam`/`Particulas` nas pontas. `CollectionService`: `PetVoador`, `PetTerrestre`, `Ferramenta3D`, `Ovo3D`, `Cristal3D`, `Bau3D`, `Portal3D`, `PlacaZona3D`, `Arvore3D`, `Estacao3D`, `MoedaGigante`, `Meteorito3D`. Atributo `Categoria3D` em cada um.
- **`ReplicatedStorage.Assets3D` → `assets/Assets3D.rbxm`** e **`Workspace.MapaFixo` → `assets/MapaFixo.rbxm`** exportados via *Save to File* do Explorer (não existe API de script: `StudioService` só tem `PromptImportFile`/`PromptImportFiles`). `default.project.json` agora aponta `Assets3D` e `MapaFixo` por `$path` e `Workspace` recebeu `$ignoreUnknownInstances: true`.
- **`rojo build` validado:** `build.rbxl` passou de 0,30 MB para **0,92 MB**, sem conflito de sync. Auditoria do `.rbxlx` gerado: **4.218 instâncias**, 108 `MeshPart`, **425 `Bone`**, 17 `ProximityPrompt`, 24 `BillboardGui`, 3 `PontoOvo`, 72 `Visual_3d_*`, 139 modelos `3d_*` e os blobs `AttributesSerialize`/`Tags` íntegros (`PetVoador` 7, `PetTerrestre` 5, `Cristal3D` 4, `Arvore3D` 53...).
- **Mapa estático:** `Builder.build()` rodado em Edit, `Cristais` removido, `AetherForge` renomeado para `MapaFixo`, 2.980 `BasePart` ancoradas. Entraram `Visual_3d_03_AltarRebirth` (escala 2,8) e `Visual_3d_24_PlacaZ1/Z2/Z3` (escala 2,2); os outros 8 estáticos já vinham aplicados pelo `ModelFactory`. Estado final: **410 filhos**, `Estacoes` 105, `Jazidas` 9.
- **Árvores de cristal a 55%:** `Assets3D.aplicar` escala o visual até a caixa da árvore procedural, mas o asset é mais volumoso e a copa engolia o hub (a câmera do jogador entrava nela). `ModelFactory.arvore` agora encolhe o `Visual_3d_28_ArvoreCristal` para 0,55 mantendo a base no chão; as 52 árvores já salvas em `MapaFixo` foram corrigidas no Studio.
- **Runtime híbrido (`WorldBuilder`):** `Builder.build()` detecta `Workspace.MapaFixo` e chama `construirRuntime`, que destrói o `Baseplate` do place construído, cria `AetherForge` com `Cristais`/`Pets`/`Meteoros`/`Moedas`, distribui a cota de cristais entre as jazidas (`povoarCristais`, `3d_07/08/09` por zona, `Nucleo` invisível com HP + prompt) e clona os ovos visuais nos `PontoOvo` (atributo de QA `OvosVisuais`). Sem `MapaFixo`, o caminho clássico continua valendo.
- **`GameServer`:** `estacoes` resolve de `MapaFixo.Estacoes` (fallback `AetherForge.Estacoes`), pets e meteorito passam a ser os modelos 3D (`petVisual`, `meteorito`), moeda gigante no hub, e `comprarOvo`/`reclamarBauVIP`/`BauCodigos` marcam `Eclodindo`/`Aberto` para o cliente animar.
- **`ClientAnimationController.client.luau` (novo):** registra por tag e anima a 60 FPS os ossos (passo dos terrestres, asas dos voadores, tampa do baú), o giro da moeda, o tremor por perda de HP em cristais/meteorito e a eclosão dos ovos.
- **Bug corrigido:** `AlertPopupController` tweenava `TextTransparency` em um `ImageLabel` (erro em todo aviso) — agora `ImageTransparency`.
- **Evidência visual:** `.opencode/screenshots/tour/edit_mapa_fixo.png` (MapaFixo selecionado no Explorer em Edit), `play_final_hibrido.png` (hub com baú/forja/santuário/árvores) e `play_final_char.png` (personagem com a ferramenta na mão e 8 pets 3D seguindo). Console do Play sem erro de Luau; só o aviso pré-existente `rbxassetid://203785492`.
- **Pendente:** HUD tem sobreposições **pré-existentes** (coluna Loja/Presentes sobre os botões Pets/Poções/Config e o rótulo do slot de ferramenta cortado). Nada commitado/pushado/publicado nesta entrega.

### 14/12/2026 — Rigging e animação dos 36 modelos (FBX para Skinned Mesh)

- **`tools/riggar_fbx.py` (novo):** importa cada `.glb` de `assets/ready_glb/`, solda a costura de UV (`remove_doubles`), cria o esqueleto do arquétipo, pesa, anima, renderiza a pose de pico e exporta FBX com textura embutida.
- **Arquétipos e esqueletos:** PET_VOADOR (Root, Spine, Head, Tail, Wing_L, Wing_R — Idle 40f + Move 24f), PET_TERRESTRE (Root, Pelvis, Spine, Head, Arm_L/R, Tail, Foot_L/R — Idle 48f + Move 24f), BAU (Root, Base, Lid — Idle 60f + Open 30f/65°), OVO (Root, EggBody, OrbitRing — Idle 60f + Hatch 45f), ESTACAO_CENARIO (Root, Base, Core, Accent_L/R — Idle 60f, moeda 360° linear), CRISTAL_FERRAMENTA (Root, Base, Head, OrbitShard — Idle 48f + Hit 12f/Swing 16f).
- **Pesos:** `ARMATURE_AUTO` nos orgânicos com fallback de envelope por proximidade (o solver de calor desiste na malha com costura dupla), preenchimento de órfãos por KD-tree, `vertex_group_smooth` nas juntas, `limit_total(4)`, `clean(0.01)`, `normalize_all()`. Peças duras recebem 1.0 por ilha.
- **Baús:** o GLB vem como casca única (costura soldada), então peso por altura esticava 27× na abertura. A solução final corta a malha no plano da tampa, separa as duas cascas (`split_edges`), fecha as bordas com `holes_fill` e pinta as tampas com o UV mais escuro da textura — tampa gira rígida, forro escuro, `esticamento_max=1.00`.
- **Cristais de casca única (`3d_07/08`):** sem ilha separada o osso Head ficaria vazio e a Action não animaria. Fallback por altura com faixa de 5%: a ponta inclina e a base fica.
- **Auditoria `relatorio_rig.csv` (36 linhas):** 36 `ok`, 100% de vértices com peso, máximo 4 influências, textura em todos. `esticamento_max` medido em arestas ≥ 1% da maior dimensão: pior caso `3d_22_PetCoruja` 2,23 e p99 1,32 — as arestas menores são slivers de 0,3 mm e não aparecem na tela.
- **Renders:** `debug_screenshots/rig_preview/` (36 PNGs, câmera reenquadrada pela caixa deformada) e `_GRID_36_RIGGED.png`.
- **Limitação conhecida:** 6 peças de cenário são casca única e o Core/Accents não recebem vértices (`3d_01_MesaGear`, `3d_02_ForjaArcana`, `3d_07_MaquinaFusao`, `3d_23_Portal`, `3d_24_PlacaZona`, `3d_28_ArvoreCristal`), então o Idle delas é discreto/estático; o esqueleto completo fica pronto para animação manual. `3d_04_OvoPedra` não tem anel externo (OrbitRing vazio).
- **Pendente/resíduo:** nada commitado, nada importado no Studio. Texturas em `assets/rigged_fbx/textures/`; FBX com `embed_textures=True`.

### 14/12/2026 — Cirurgia nas 6 peças com artefato e meteorito reconstruído

- **Backup antes de mexer:** `assets/archive_test/pre_cleanup/` com os 6 `.glb` originais.
- **Refatoração do `processar_glb.py`:** o Hunyuan entrega a superfície partida em costuras de UV (dezenas de "ilhas" que são o mesmo corpo), então `--listar-ilhas` só faz sentido **depois** da soldagem. A limpeza automática (`remover_sujeira`) continua antes (senão o chão do gerador funde no corpo) e nasceu a segunda etapa **`remover_ilhas(obj, indices, listar)`** pós-`sanear`, com `--tirar-ilhas` índice a índice.
- **Bug corrigido em `ilhas()`:** o exportador glTF duplica vértices na mesma posição; sem unir por posição (KD-tree, ≤ 1e-4) cada triângulo de costura virava ilha isolada e o filtro de micro-ruído abria buracos (7 faces apagadas no meteorito). Agora solda por posição antes de percorrer arestas — `ilhas_removidas=0` no meteorito e 0 bordas abertas.
- **3 modelos limpos por índice:** `3d_03_AltarRebirth` tirou `3,5,6,7,8,9…18` (manteve corpo 2859 tris, orbe 320, aro 114 e a faixa dourada 26); `3d_08_SantuarioEter` tirou `2,3,4,5` (manteve o núcleo do portal); `3d_18_PetCorujaCosmica` tirou `1..11` (estilhaços de 1–3 tris).
- **`tools/limpeza_cirurgica.py` (novo)** para os 2 casos em que o detrito está fundido ao corpo: modos `--tipo corte|brancas|manifold|chao`, `--z`, `--grupos`, `--listar`. `3d_16_PetCristalito` perdeu o disco ciano num corte plano em `z=-0.915` com fechamento (`3489 → 2883` faces, sem buraco); `3d_19_PetDragaoPrismatico` perdeu as chapas brancas presas ao chão (`--tipo chao` removeu 3 grupos/9 faces, depois de `--tipo manifold` tirar 11 tiras/14 faces).
- **`tools/reconstruir_meteorito.py` (novo)** — o `3d_26_Meteorito` do Hunyuan vinha com lascas soltas e furos na origem. Reconstrução: icosphere sub 4 (642 verts) com `noise.turbulence` + `noise.cell` para placas, 7 cristas cônicas na traseira, `remove_doubles`, **1.364 tris / 698 verts, 0 bordas abertas**; UV Smart; projeção da referência limpa por paleta (**só rocha escura `lum < 0.50` ou chama quente `r ≥ g ≥ b` com saturação > 0.45**, resto preenchido pela vizinhança em resolução 8× reduzida); bake 1024 + AO + realce quente nas fendas; depois o `processar_glb.py` aplica Sharp 32°, Weighted Normal, PBR Roblox e min_z.
- **Resultado final (CSV de 23 colunas, 36 linhas):** `3d_03` 3319 tris · 1,90×2,00×0,96 · 16 ilhas; `3d_08` 3396 · 1,50×1,45×2,00 · 4; `3d_16` 2992 · 1,81×0,90×2,00 · 0; `3d_18` 3431 · 1,44×1,86×2,00 · 11; `3d_19` 3032 · 1,52×2,00×1,87 · 2; `3d_26` **1364** · 2,00×1,67×1,85 · 0. Todos `min_z=0.000`, `tem_textura=sim`, `uv=sim`, abaixo do teto.
- **Pendente/resíduo:** 2–3 fios brancos de ~2 px perto da perna traseira do dragão (cosmético, só em zoom 768). **Nada commitado, nada importado no Studio.**

### 14/12/2026 — Lote oficial dos 36 `.glb` Hunyuan3D-2 com PBR Roblox

- **Higienização:** `assets/raw_glb/` ficou só com os 36 oficiais; o resto foi para `assets/archive_test/` (`MesaGear.glb`, `OvoPedra.glb`, `OvoCristal.glb`, `OvoCosmico.glb`, `originais/`, `relatorio_textura.csv`, `modelos_prontos.zip`, `ready_glb_antigo/`, `glb_preview_antigo/`). `assets/ready_glb/` e `debug_screenshots/glb_preview/` zerados antes do lote. O texturizador **não** foi rodado (os 36 já vêm com PBR 360° do Colab).
- **`CATEGORIAS`** (alvo/teto/ângulo/textura): moeda 350/500/32°/512, ferramenta 1200/1800/32°/1024, ovo 1600/2200/38°/1024, **cenario 3200/4800**/38°/1024, **pet 2600/3800**/38°/1024, cristal 1500/2200/32°/1024, estacao 2600/3800/38°/1024. Ordem de precedência: moeda → ferramenta → ovo → cenario → **pet** → cristal → estacao.
- **Bug de categoria corrigido:** `pet` estava depois de `cristal`, então `3d_16_PetCristalito`, `3d_17_PetRaposaCristalina` e `3d_18_PetCristalito` caíam em cristal (teto 2200) e eram decimados para 1500. Movido para antes de cristal com comentário no código — os pets ficam com ~3.490 tris (teto 3800).
- **Decimate:** só acima do **teto** da categoria, reduzindo até o **alvo**, com `delimit={"UV","SEAM"}` e `use_collapse_triangulate=True`. 13 arquivos foram decimados (ovos 3484→1600, cristais ~3480→1500, ferramentas ~3480→1200, moeda 3476→350).
- **Saneamento antes da decimação:** `remove_doubles` 1e-4 (corta vértices de costura quase pela metade: 3445→1705 no MesaGear), `dissolve_degenerate`, remoção de soltos e `recalc_face_normals`. O filtro KD-tree de micro-ruído e o de chapas claras continuam ativos (nenhuma ilha removida nos 36, exceto 1 no AltarRebirth e 2 no DragaoPrismatico).
- **Acabamento:** `shade_smooth` + `edges_select_sharp` (38°, e 32° em moeda/ferramenta/cristal) + `mark_sharp` + Weighted Normal (`keep_sharp=True`, `weight=50`) aplicado — quinas nítidas sem Edge Split.
- **Textura:** 2048×2048 → 1024×1024 com LANCZOS (35 arquivos) e 512×512 só na moeda; polimento PIL Sharpness 1.18 / Contrast 1.06 / Color 1.08; reempacotada e exportada como **PNG embutido** (`export_image_format="AUTO"`, verificado no GLB: `mime=image/png`, ~947 KB no MesaGear).
- **Material:** `Metallic 0`, `Roughness 0.82`, `Specular IOR Level 0.15` — o original vinha com `Metallic 1.0`, que fica preto no Roblox.
- **Pivô:** maior dimensão 2.00, X/Y centrados, base **Z = 0.000** e `transform_apply` antes do export.
- **Grade:** `_GRID_36_MODELOS.png` 6×6 (tile 256, legenda embaixo) — todos os 36 legíveis.
- **Defeito de origem confirmado:** `3d_26_Meteorito` está quebrado **no GLB bruto** (render do bruto sem nenhum tratamento é idêntico: lascas soltas e furos). Precisa ser regerado no Hunyuan/Colab.
- **Pendente:** `git commit` + `python tools/publicar_roblox.py` (o usuário pediu para não commitar nem importar no Studio ainda). `tools/_vendor/` (Pillow 13) não deve ir para o commit sem combinar.

### 14/12/2026 — Texturizador automático de `.glb` (refs 2D → UV + bake)

- **Novo `tools/texturizar_glb_blender.py`:** `blender --background --python … [--pasta] [--refs] [--forcar] [--so a,b]`. Detecta `TEX_IMAGE` no material e pula quem já tem textura (4 pulados: `MesaGear`, `OvoCosmico`, `OvoCristal`, `OvoPedra`); guarda o bruto em `assets/raw_glb/originais/`; escreve `assets/raw_glb/relatorio_textura.csv`.
- **Projeção:** casamento de nome exato (`{stem}.png`); silhueta pelo alfa (refs limpas); caixa da silhueta → letra-box sem esticar (escala única px/unidade, corrigido para refs não quadradas); UV com Smart UV Project (66°, margem 0,005).
- **Material temporário:** TexCoord.Generated → SeparateXYZ → MapRange u/v → CombineXYZ → imagem da ref → SCALE (gradiente 0,82 base / 1,10 topo) → MULTIPLY (AO `only_local`, 16 amostras, força 0,60) → Emission; bake `EMIT` a 1 sample.
- **Bug de orientação corrigido:** o escore antigo (fração de vértices sobre a silhueta) **sempre favorecia o lado estreito** — a `MaquinaFusao` era projetada pela lateral (0,86 de largura) contra uma ref de 1,27, gerando textura em mosaico. Agora: `0,7·correlação(perfil de largura por 24 faixas) + 0,3·cobertura − 0,5·|log(aspecto/aspecto_ref)|`. A `MaquinaFusao` passou de `Y+`/aspecto 0,55 para **`X-`/aspecto 1,28** (ref 1,03).
- **Qualidade do atlas:** o mesh tem milhares de ilhas de UV (um fragmento por faceta); assar direto em 512 deixava cada ilha com poucos pixels. Agora **bake em 1024 e redução para 512** com margem de bake 4.
- **Correções no `limpar_refs_2d.py`:** a decontaminação de halo explodia em RGB aleatório onde `alpha == 0` (`(rgb−(1−α)·bg)/α`); agora `seguro = clip(α, 0,02, 1)` e só pixels parcialmente transparentes passam pela fórmula. Novo `preencher_transparente(64 passos)` alarga a cor do objeto para dentro da área transparente (36/36 refs; pixels saturados no `3d_04_OvoPedra` caíram de 124.021 para 30.367). Fora de ~64 px da silhueta ainda sobra listra de baixa alfa.
- **Correção no `processar_glb.py`:** micro-ruído agora exige **isolamento espacial** (KD-tree de todos os vértices; nenhum vértice de fora dentro de `raio = max(eixos[2]·0,75, extensão·0,015)`). Sem isso, o mesh texturizado (UV seams fatiam em ~1 ilha por face) era quase apagado — 2.884 ilhas / 2.884 faces removidas, sobrando 612 tris.
- **Resultado visual:** `3d_04_OvoPedra`, `3d_02_ForjaArcana`, `3d_07_CristalPedraAmbar`, `3d_08_CristalEsmeraldaTurquesa`, `3d_06_OvoCosmico`, `3d_05_OvoCristalino`, `3d_08_SantuarioEter` e `3d_07_MaquinaFusao` ficaram coerentes. `3d_03_AltarRebirth` sai pálido porque a própria ref é branca com ouro.
- **Previews:** 13 PNGs em `debug_screenshots/glb_preview/`.
- **Pendente:** `git commit` + `python tools/publicar_roblox.py` (o usuário pediu para não commitar nem importar no Studio ainda).

### 14/12/2026 — Limpeza de chapas claras de fundo no `processar_glb.py`

- **Problema:** o `MesaGear.glb` trazia uma **chapa retangular branca** atrás do cristal direito que o filtro puramente geométrico não pegava. Diagnóstico: o modelo tem **870 ilhas desconectadas** (mesh fatiado de IA) e a chapa mede ~1,07 × 0,88 com 3% de espessura — indistinguível dos painéis legítimos só pela forma.
- **Dois bugs de base descobertos:**
  1. A soldagem (`remove_doubles`) rodava **antes** da limpeza e fundia as 870 cascas num bloco único, destruindo a informação de "o que é peça solta". **Ordem corrigida:** `unir` → `remover_sujeira` → `soldar_e_recalcular`.
  2. A amostragem de textura sempre caía no `diffuse_color` 0,80: **`imagem.has_data` responde `False` no primeiro acesso em `--background`** (o buffer empacotado só carrega quando algo como `imagem.size` é tocado). Correção: ler `imagem.size` antes de checar `has_data`.
- **Regra final de placa** (substituiu a puramente geométrica): chapa = `achatamento < 0.06`; se `eixos[2] >= extensao * LIMIAR_PLACA (0.3)` **e** a cor média da ilha for branca/cinza-clara neutra (`saturação ≤ 0.1`, `luminância ≥ 0.55`), remove como `placa-clara`. A geometria sozinha apagaria tampo de madeira e painéis legítimos.
- **Guarda de micro-ruído:** como a limpeza roda antes da soldagem, peça real ainda não soldada também aparece como ilha de poucas faces. O critério ganhou tamanho: `faces_ilha < 15` **e** `eixos[2] < extensao * LIMIAR_MICRO (0.08)`. Sem isso o teste sintético apagava o corpo do cubo (6 ilhas de 8 faces).
- **Regra `fio-claro`:** resíduo da chapa em cascas (hastes brancas curtas) cai com `faces_ilha <= 60`, `eixos[2] >= extensao * LIMIAR_FIO (0.12)` e cor clara neutra.
- **Modos novos:** `--listar-ilhas` imprime índice (ordem decrescente de triângulos), tris, dimensões, centro XYZ, achatamento e cor das 15 maiores ilhas; `--tirar-ilhas 3,9` remove ilhas por esse índice. Precedência de motivos: `manual` → `micro-ruido` → `placa-clara` → `fio-claro`.
- **Coluna nova no CSV:** `ilhas_claras` (17 colunas).
- **Resultado do lote** (`assets/ready_glb/relatorio_glb.csv`): `MesaGear` estacao 36.020 → **3.799** tris, 397 ilhas / 3.980 faces de sujeira, **3 ilhas claras** (as 2 cascas da chapa + 1 fio), decimado; `OvoCosmico` 21 ilhas / 83 faces; `OvoCristal` 25 / 248; `OvoPedra` 9 / 105 — os três abaixo do teto de 2200, sem Decimate.
- **Conferência visual:** `debug_screenshots/glb_preview/MesaGear.png` sem a chapa branca, banco/tampo/encosto/braço/engrenagem/pernas intactos. Resta um **quadro translúcido fino** (várias hastes finas, não uma placa) que só sai com `--tirar-ilhas` iterativo — foi testado (11, depois 340,144) e o modo funciona, mas exige ajuste olho-no-preview.
- **Teste sintético:** `tools/teste_processar_glb.py` continua passando (7 ilhas / 194 faces removidas, bbox final 2×2×2, corpo preservado).
- **Pendente:** `git commit` + `python tools/publicar_roblox.py` (o usuário pediu para não commitar nem importar no Studio ainda).

### 14/12/2026 — Automação de assets: refs 2D sem fundo e lote de `.glb`

- **`tools/limpar_refs_2d.py` (novo):** flood-fill **conectado às bordas** por runs/scanline (`numpy`), não por cor global. O fundo das refs tem **duas camadas** — moldura `#C8C8C8` (200) e uma placa de estúdio mais clara (226,230,233) —, então o critério é duplo: `(saturação ≤ 10 e média ≥ média_moldura − 12) | (distância ≤ tol)`. Aplica anti-alias de borda pela **cor local do fundo** (janela 6 px) e descontaminação de halo. `--tol` ajustável; nomes opcionais como argumento.
- **Resultado das refs:** 36/36 gravadas em `assets/refs-3d-nobg/`, **originais intocados**. Remoção por imagem entre **58,9%** (`3d_27_BauCodigos`) e **94,7%** (`3d_13_LancaPlasma`), média **78,7%**. Cinzas internos (pedra, ferro, madeira) preservados; sobra uma leve sombra de contato sob o ovo de pedra e o PetCristalito (cosmético).
- **`tools/processar_glb.py` (novo):** roda em `blender --background --python … -- <brutos> <saida> [--preview]`. Remove câmeras/luzes/empties, assa transformes, une malhas, solda vértices (`remove_doubles` 1e-4) e recalcula normais para fora; remove micro-ruído (**< 15 faces**) e **placas de fundo** (chapa com achatamento < 6% **e** maior eixo ≥ 60% da extensão do modelo); normaliza maior dimensão para **2.0**, centra X/Y e põe a base em **Z=0**; Decimate COLLAPSE só acima do teto da categoria (moeda 500, ferramenta 1800, ovo/cristal 2200, estação/pet 3800, cenário 4800); exporta GLB + `relatorio_glb.csv` (16 colunas).
- **Bug corrigido na regra de placa:** a versão inicial poupava a ilha com mais faces ("a maior é o asset") e ainda exigia < 50% dos triângulos — um backdrop subdividido tem mais faces que o modelo e passava intacto. Agora o critério é geométrico (fino + do tamanho do modelo) e vale até para a maior ilha, com trava que impede apagar o modelo inteiro.
- **Prova da regra de placa:** `tools/teste_processar_glb.py` monta um GLB sintético (corpo + placa 20×20×0,02 com mais tris que o corpo + lasca de 2 tris + câmera/luz/empty). Antes: 1 ilha / 2 faces removidas e bbox 20×20×2,4 (placa ficava). Depois: **2 ilhas / 194 faces removidas** e bbox **2×2×2** — placa e lasca fora, corpo preservado.
- **Resultado dos .glb:** 3/3 `ok` — `OvoCosmico` (10 ilhas/83 faces de ruído removidas, tris 1672→1672), `OvoCristal` (1194, sem ruído) e `OvoPedra` (2078, sem ruído); nenhum passou do teto de 2200, então **nenhum decimado**; todos normalizados para 2,0 de altura. Hash MD5 confirma re-export real.
- **Conferência visual:** renders Cycles 512×512 (48 samples, denoise, 3/4, luz neutra) em `debug_screenshots/glb_preview/`; câmera final `(2,47, -3,0, 2,31)` → alvo `(0, 0, 0,95)` com lente **48 mm** para o asset inteiro caber no quadro.
- **Pendente:** `git commit` + `python tools/publicar_roblox.py` (o usuário pediu para não commitar nem importar no Studio ainda).

### 14/12/2026 — Cenário de fundo v3: silhueta e altitude das ilhas distantes

- **Diagnóstico:** no `debug_screenshots/sky_background_v2/` as ilhas distantes liam como discos de topo plano (topo Y 55–85 contra olho em Y 8 → quase de perfil) e as 6 `ColunaLuz_*` apareciam como riscos brancos soltos no vazio.
- **Perfis misturados no anel** (`dadosIlhas` ganhou o campo `perfil`): **6 emergentes** com topo Y -2..24 e `baseY = -175` (abaixo do `MarDeNuvens` em -165, sem fundo de ar), raios 95–235; **4 com relevo** com topo Y 30..52 e `baseY` -68..-95, raios 185–260.
- **`ModelFactory.ilhaDistante(...)` ganhou `perfil: string?`:** corpo montado com **3 lóbulos deslocados** (offsets 0,62 / -0,58 do raio, `queda` de 12% e 7% no topo) em **4 anéis decrescentes** (1,0 → 0,2 do raio, 36/28/22/14% da profundidade) — o último anel é um bico fino porque o `MarDeNuvens` é translúcido e o corte plano da base aparecia de perfil.
- **Perfil `relevo`:** 3 picos em **mesa de dois blocos** (base larga girada + agulha girada ao contrário, alturas 52/38/24 × fator de raio) com cristal/árvore em escala **1,7x–2,4x** no alto, alternando o tipo por pico.
- **Perfil `emergente`:** um detalhe único (cristal/árvore) em escala 1,8 no terraço, sem picos.
- **`ModelFactory.colunaLuz(pos, cor, altura?)`:** altura configurável (`largura = clamp(h*0,045, 2,6, 9)`), `Feixe` com transparência 0,965 e `Nucleo` 0,86. As 6 colunas soltas foram removidas; sobraram **2**, nascendo em Y=-165 e atravessando os `AnelEter_1/2` com 215 studs.
- **Correções de artefato:** topos de corpo e de grama coplanares geravam z-fighting em fatias radiais (resolvido começando o corpo em `topo - 8`); a textura `Grass` na tampa do cilindro é mapeada em coordenadas polares e desenhava raias (trocado por `SmoothPlastic`).
- **Capturas de conferência:** `debug_screenshots/sky_background_v3/01_panoramica_geral.png` (câmera recuada para 1750,1100,1950 para caber o anel de 1650), `04_spawn_leste.png` e `08_perfil_altitude.png`, todas 1920×1080. Playtest encerrado e Studio em Edit.
- **Pendente:** `git commit` + `python tools/publicar_roblox.py` (o usuário pediu para não commitar ainda).

### 14/12/2026 — Cenário de fundo v2: ilhas distantes, satélites e nuvens

- **Diagnóstico de origem:** as capturas em `debug_screenshots/sky_background/` mostraram os 14 cones (`Horizonte.Montanha_1..14`) como cilindros empilhados flutuando 40–65 studs acima do chão, com topos até Y≈229, e a borda quadrada do `MarDeNuvens` aparecendo nas vistas aéreas.
- **Remoção:** `ModelFactory.montanhaDistante()` apagada por inteiro e as 14 chamadas em `WorldBuilder.build()` substituídas. Nenhuma referência órfã (grep de `montanhaDistante` = 0).
- **Novo `ModelFactory.ilhaDistante(centro, raio, corTopo, corPedra, corDetalhe, detalhe, baseY)`:** grama principal de 8 studs + terraço deslocado de 5 studs, funil rochoso de 5 camadas decrescentes (0,92 → 0,16 do raio) até `baseY`, e **um** detalhe no topo (cristal neon ou árvore low-poly). Todas as peças com `Anchored=true`, `CanCollide/CanTouch/CanQuery=false` e `CastShadow=false`.
- **10 ilhas distantes:** anel irregular de raio 1180–1650 em volta de `(0, 0, 300)`, topos Y 55–85 e bases Y -30..-55, raios 128–210. Cor por setor (`zonaMaisProxima`): verde/pedra na Ilha 1, ciano/cristal na Ilha 2 e roxo/éter na Ilha 3, com 50–55% de lerp para o tom do céu (perspectiva aérea).
- **2 `ModelFactory.anelEter(...)`:** `Horizonte.AnelEter_1/2` em ang 221°/24° (nos vãos do anel de ilhas), raio 96/118, inclinados 34°/-28°, com cristais neon no aro e bancos de nuvem próprios por baixo.
- **Satélites:** `blueprint.Satelite` ganhou `RotY?` e `Detalhe?`; as 8 entradas foram reescritas com raio 19–31 (0,75x–1,35x do anterior), altitude Y -9..39, giros de 0–300° e alternância cristal/árvore. `ilhaSatelite()` perdeu as 2 estalactites, ganhou ponta cônica em duas camadas e só cria **um** detalhe.
- **Nuvens:** `MarDeNuvens` não é mais uma Part única (o limite do Roblox é 2048 studs por eixo, o `10000` do código era silenciosamente cortado) — virou uma `Folder` com grade 5×5 de blocos de 2048 encostados, cor (180,204,232) e transparência 0.78. 26 `NuvemBanco` em Y -35..-103 + 4 `NuvemAnel` sob os anéis = **30 bancos**.
- **Atmosfera:** `Density 0.18 → 0.30`, `Offset 0.15`, `Color (176,216,238)`, `Decay (92,118,136)`, `Glare 0.03`, `Haze 0.28`.
- **Capturas de comparação:** 6 PNGs 1920×1080 em `debug_screenshots/sky_background_v2/` (01 panorâmica, 02 top-down, 03/04/05 spawn N/L/O, 08 perfil de altitude), mesmo enquadramento da v1. Playtest encerrado e Studio em Edit.
- **Pendente:** `git commit` + `python tools/publicar_roblox.py` (o usuário pediu para não commitar ainda).

### 14/12/2026 — README fiel ao código (v2.5.5)

- **README:** 8 seções — Visão geral, Sistemas & gameplay, Estrutura do repositório, Setup local, Qualidade e gates, Automação de assets (2D e 3D), Publish automático e Documentação multi-agente. Substituiu a versão antiga que citava zonas Nv.1/3/6, 8 passes e uma estrutura de pastas inexistente.
- **Zonas corrigidas no texto:** Clareira Inicial (Nv.1), Vale Esmeralda (Nv.5 + 2.500 de Ouro) e Núcleo Abissal (Nv.15 + 50.000 + 1 Rebirth) — antes o README dizia 1/3/6.
- **Passes:** tabela com os 11 passes reais (Botas Aladas 2 R$ … Imperador VIP 500 R$), incluindo o empilhamento `3,45x` de Ouro e `3,0x` de XP.
- **`Config.Versao`:** `2.4.0` → `2.5.5`. Era o único ponto do código que ainda anunciava a versão antiga (exibido em `Hud.luau:3012`).
- **Observação registrada (não corrigida):** `Config.Combo.Maximo = 10` torna inalcançáveis os marcos 25x e 50x de `MARCOS_COMBO` em `GameServer.luau:1100`. O README documenta apenas o marco 10x, que é o que funciona hoje.

- **Status da Sessão:** `ENTREGUE_E_PUBLICADO`
- **Último Agente:** `01-orquestrador` (v2.5.4 - referências 3D v2 com 21 itens novos)
- **Data/Hora (BRT):** `2026-12-14`
- **Branch / Último Commit:** `main` (v2.5.4 - refs 3D 3d_01..3d_21)
- **Foco Atual:** **v2.5.4** entregue: `tools/manifesto_3d.json` reordenado com **21 referências novas** (`3d_01_MesaGear` … `3d_21_PetEtereo`) + **12 preservadas** de lotes anteriores (33 no total). Os 21 PNGs foram organizados em `assets/refs-3d/` (1024×1024), os 15 arquivos substituídos foram removidos e a fila/extrator 3D foram regenerados. Pipeline 2D intacto em 72/72.

## 1. Última Sessão & Handoff

### 14/12/2026 - Referências 3D v2 (v2.5.4)

- **21 novos:** MesaGear, ForjaArcana, AltarRebirth, OvoPedra, OvoCristalino, OvoCosmico, CristalPedraAmbar, CristalEsmeraldaTurquesa, CristalCosmicoObsidiana, CristalEterInstavel, ExtratorEnferrujado, BrocaQuartzo, LancaPlasma, ManoplaEstelar, NucleoSingularidade, PetCristalito, PetRaposaCristalina, PetCorujaCosmica, PetDragaoPrismatico, PetDourado, PetEtereo.
- **Preservados (12):** MaquinaFusao, SantuarioEter, BauVIP, PetGolem, PetGuardiao, PetFenix, Portal, PlacaZona, MoedaGigante, Meteorito, BauCodigos, ArvoreCristal.
- **Removidos:** 15 PNGs substituídos (ovos antigos, Bancada, Forja, Altar, cristais Comum/Raro/Etéreo/Éter, Extrator Dourado/Etéreo, PetCristalito, PetDragao, PetCoruja, Alem de `3d_14_ExtratorNormal` que nunca existiu em disco).
- **Scripts:** `gemini_fila_3d.js` regenerado com 33 posições e `baixar_3d_gemini.js` com 33 entradas; `node --check` OK nos dois.
- **Validação:** `verify.ps1` 5/5 e HANDOFF OK.

- **Status da Sessão:** `ENTREGUE_E_PUBLICADO`
- **Último Agente:** `01-orquestrador` (v2.5.3 - pipeline de referências 3D)
- **Data/Hora (BRT):** `2026-12-14`
- **Branch / Último Commit:** `main` (v2.5.3 - refs 3D no Gemini)
- **Foco Atual:** **v2.5.3** entregue: fluxo paralelo de **referências 3D** (`tools/manifesto_3d.json`, 28 itens), gerador de fila `tools/gemini_fila_3d.js`, extrator `tools/baixar_3d_gemini.js` (canvas + `toBlob`, `PULAR_INDICES`) e organizador `tools/pipeline_refs_3d.py` que normaliza em `assets/refs-3d/` 1024×1024. O pipeline 2D continua intacto (72/72 ícones).

- **Publish:** `python tools/publicar_roblox.py` -> **versao 181**. Descoberta operacional: com o place aberto no Studio o endpoint responde `HTTP 400 Save failed. Server is busy...`; fechar o place (`close_place` via MCP) libera a publicacao na hora. Registrado para as proximas sessoes.

## 1. Última Sessão & Handoff

### 14/12/2026 - Referências 3D para o Blender (v2.5.3)

- **Manifesto:** `tools/manifesto_3d.json` com **28 referências** (3 ovos, 6 estações, 4 cristais, 3 extratores, 6 pets, 6 cenários), prompt único, fundo cinza neutro `#C8C8C8`, sem texto/marca d'água e nome final `3d_NN_Nome.png`.
- **Fila:** `tools/gemini_fila_3d.js` gerado por `python tools/pipeline_refs_3d.py --modo gerar-fila` (aceita `--inicio`, `--fim`, `--apenas`), com bloqueio de `input[type=file]`, injeção por `execCommand` + `InputEvent`, envio só pela seta azul (geometria + filtro de rótulos) e detecção por `src` inédito com `naturalWidth >= 256`.
- **Extrator:** `tools/baixar_3d_gemini.js` rola a conversa, casa por sobreposição de palavras e baixa via `<canvas>.toBlob("image/png")` — nunca `fetch()` em `blob:` — com `PULAR_INDICES`.
- **Organizador:** `python tools/pipeline_refs_3d.py --modo organizar [--pasta|--arquivo ZIP]` recorta o objeto, encaixa em 1024×1024 com fundo cinza e salva em `assets/refs-3d/`.
- **Ponte:** `python tools/pipeline_icones_gemini.py --modo refs-3d ...` delega ao script 3D sem tocar no fluxo 2D.
- **Git:** `assets/triagem-3d/` no `.gitignore`; `assets/refs-3d/` versionada (com `.gitkeep`).

- **Status da Sessão:** `ENTREGUE_E_PUBLICADO`
- **Último Agente:** `01-orquestrador` (v2.5.2 - 72/72 ícones e emojis zerados)
- **Data/Hora (BRT):** `2026-12-14`
- **Branch / Último Commit:** `main` (v2.5.2 - fechamento dos ícones e IconeTexto)
- **Foco Atual:** **v2.5.2** entregue: `IconsConfig.luau` chegou a **72/72** (`01_Ouro.png` processado e publicado como `80976124418206`), fila do Gemini zerada e todos os emojis visíveis substituídos por `ImageLabel` via novo `src/client/ui/IconeTexto.luau` (HUD, roleta, ovos, Éter, alertas e placa da Área VIP). Gates 5/5, console limpo e evidência em `assets/screenshots/v251_hud_icones.png`.

## 1. Última Sessão & Handoff

### 14/12/2026 - 72/72 ícones e fim dos emojis (v2.5.2)

- **Último ícone:** `assets/icons/01_Ouro.png` chegaria como PNG 2048x2048 com fundo branco; passou pelo pipeline (flood-fill, trim 6%, LANCZOS 512) e foi enviado à Open Cloud (`80976124418206`). `Ouro` e o alias `FatiaOuro` preenchidos: **72/72** chaves.
- **Fila:** `--modo gerar-js` respondeu "nenhuma arte pendente" - 54/54 artes concluídas.
- **Novo módulo `src/client/ui/IconeTexto.luau`:** mapeia emoji para chave do `IconsConfig`, remove o caractere e injeta `ImageLabel` (ícone à esquerda com `UIPadding`, ou preenchendo o rótulo quando o texto era só o emoji). Rótulos centrados apenas perdem o emoji, para o ícone não cobrir a primeira letra.
- **Aplicado em:** `Hud.luau` (passada final + `DescendantAdded` + 1 passada por `Hud.atualizar`), `RoletaController`, `EggHatchController`, `EterController` e `AlertPopupController` (ícone virou `ImageLabel` e troca de asset por tipo).
- **Servidor:** `GameServer` não envia mais emoji nas mensagens (Aviso, Anúncio, Éter, meteoro, frenesi) - texto puro, já que o servidor não desenha ícone.
- **Placa 3D:** `WorldBuilder` desenha a coroa da ÁREA VIP como `ImageLabel` (`CoroaVIP`).
- **Validação:** `verify.ps1` 5/5, `verificar_handoff.ps1` HANDOFF OK, playtest sem erro no console, evidência `assets/screenshots/v251_hud_icones.png` (1920x1080).

- **Status da Sessão:** `ENTREGUE_E_PUBLICADO`
- **Último Agente:** `01-orquestrador` (v2.5.1 - lote final de ícones: 70/72 publicados)
- **Data/Hora (BRT):** `2026-12-13`
- **Branch / Último Commit:** `main` (v2.5.1 - ícones da roleta, poções, ovos, gears, passes, raridades, alertas e placas)
- **Foco Atual:** **v2.5.1** entregue: o `.zip` do Gemini com 32 ícones restantes passou pelo pipeline (flood-fill, auto-trim 6%, LANCZOS, upload Open Cloud) e o `IconsConfig` saltou de 29/72 para **70/72**. Só faltam `Ouro` e o alias `FatiaOuro` (a moeda não veio no lote). A fila do Gemini já está em **1 pendente** (`01_Ouro.png`). Gates 5/5 + HANDOFF OK + Publish Open Cloud.

## 1. Última Sessão & Handoff

### 13/12/2026 - Ícones da triagem: 21 artes processadas, publicadas e fila em 33

- **Origem:** `assets/triagem-gemini/` (`01_Ouro.png` + `gemini_gerado_01..24.png`), inspecionada por folhas de contato com rótulo numérico.
- **Mapeamento visual** (triagem → `assets/icons/`): `01`→`02_Gemas`, `02`→`03_Fragmentos`, `03`→`04_Mochila`, `04`→`05_XP`, `05`→`06_Nivel`, `06`→`07_Multiplicador`, `07`→`08_Rebirth`, `08`→`09_AlertaMochila`, `09`→`10_GuiaObjetivo`, `10`→`11_Loja`, `11`→`13_Presentes`, `12`→`15_Missoes`, `13`→`18_BtnRoleta`, `14`→`19_BtnTempo`, `15`→`20_BtnPets`, `16`→`21_BtnPocoes`, `17`→`22_BtnConfig`, `18`→`23_BtnVender`, `19`→`24_BtnAdmin`, `20`→`25_FecharModal`, `22`→`32_FatiaPet`.
- **Divergências encontradas:** `21` é uma segunda mochila (duplicata de `04_Mochila`); `23` é um marcador azul chapado (glifo de UI); `24` e `01_Ouro.png` são o **mesmo glifo de upload** em SVG com raster 2048×2048 embutido — a moeda não chegou a ser gerada. Os três cartões foram descartados e `assets/icons/01_Ouro.png` (SVG inválido) foi removido.
- **Correção de marcações:** `Nivel`, `Multiplicador` e `GuiaObjetivo` estavam pendentes mas vieram na triagem; `Ouro`, `AlertaOk`, `PonteiroRoleta`, `Confete` e `PlacaCodigos` estavam marcados como prontos **sem imagem válida** e voltaram para a fila. Aliases não carregam mais `pendente`.
- **Bug de upload corrigido:** o lote registrava o `assetId` na chave do alias (`BtnLoja`, `PlacaAltar`, `PlacaBauVIP`, `BtnDiario`, `FatiaGemas`, `PlacaFusao`). `processar` agora resolve o alias para a arte dona, `gerar_icons_config` herda o `assetId` da arte e `ids_roblox_icones.json` foi reapontado para as 21 chaves de arte.
- **Resultado:** 21 PNGs em `assets/icons/` (512×512 ou 256×256, RGBA com bordas totalmente transparentes), 21 uploads aceitos na Open Cloud e `IconsConfig.luau` em **29/72**.
- **Fila:** `python tools/pipeline_icones_gemini.py --modo gerar-js` regenerou `tools/gemini_auto_fila.js` com **33** prompts (`INICIO = 1`, `FIM = 33`), começando por `01_Ouro.png`.
- **CI:** `verify.ps1` 5/5; `node --check tools/gemini_auto_fila.js` OK; `verificar_handoff.ps1` HANDOFF OK.


### 13/12/2026 - Fila de ícones só com pendentes (24 marcados como prontos)

- **Manifesto:** os 24 ícones do lote manual (`01_Ouro` … `65_SacoMoedas`) receberam
  `"pendente": false`, `"origem": "grade_manual (...)"` e `"geradoEm"`; o mapeamento de **72 chaves**
  (54 artes + 18 aliases) segue intacto. Nomes do catálogo antigo resolvidos por sinônimo:
  `FatiaPetDragao → FatiaPet`, `ConfeteEstrela → Confete` e `SacoMoedas → Loja` (não existe chave
  própria para o saco de moedas no manifesto atual).
- **`tools/.progresso_icones.json`:** novo bloco `excluidos_ou_gerados` com os 24 registros (estado
  local, gitignored; o manifesto é a fonte versionada).
- **Pipeline:** `--modo gerar-js` e `--modo vigiar` filtram por quatro fontes de conclusão —
  `"pendente": false` no manifesto, `excluidos_ou_gerados` no progresso, `assetId` em
  `tools/ids_roblox_icones.json` e PNG **com assinatura válida** em `assets/icons/`. Novo
  `--apenas <id|chave|arquivo>` força uma arte única para refazer. `proxima_arte` foi removida e a
  fila é recalculada a cada download.
- **Fila regenerada:** `tools/gemini_auto_fila.js` com **31** prompts (eram 54), `INICIO = 1`,
  `FIM = 31`, começando por `06_Nivel.png`.
- **Teste E2E:** vigia recebendo `01_Ouro.png` (concluída) desviou para `06_Nivel.png` em
  `512x512` RGBA e registrou `[fila] 01_Ouro.png: Ouro ja concluido, usando a proxima pendente.`;
  artefatos do teste e progresso restaurados em seguida.
- **Achado:** `assets/icons/01_Ouro.png` é um **SVG** (1,6 MB, `<svg width="1000">` com PNG
  embutido em base64) salvo com extensão `.png`; o pipeline agora valida a assinatura e **não** conta
  esse arquivo como ícone pronto. `assets/triagem-gemini/` (23 PNGs 1024×1024 válidos + esse SVG) é
  material de triagem do usuário e **não foi commitado**.
- **Validação:** `node --check` OK, `py_compile` OK, `verify.ps1` 5/5 e `verificar_handoff.ps1`
  HANDOFF OK.

### 13/12/2026 - Extrator da conversa do Gemini e suporte a `.zip` no pipeline

- **`tools/baixar_conversa_gemini.js`** (gerado por `--modo gerar-extrator-js`): rola a conversa
  inteira (400 px a cada 250 ms) para renderizar as imagens preguiçosas, percorre os turnos em ordem
  cronológica, casa cada imagem com o prompt da mensagem do usuário anterior (palavras com mais de 3
  letras do trecho após `front view:`, com a ordem como fallback) e extrai os bytes como PNG por
  `fetch(..., { credentials: "include" })` ou `canvas`. Empacota tudo em **ZIP STORE escrito em JS puro**
  (CRC32 + Central Directory, sem CDN) e baixa **um único** `aether_icones_gemini.zip`, com relatório
  de quantas imagens achou, nomes atribuídos e itens faltando.
- **Pipeline:** novos modos `--modo gerar-extrator-js` e `--modo zip` (zip mais recente de
  `~/Downloads` ou caminho em `--arquivo`), com `extrair_zip` reutilizando `processar` (flood fill,
  auto-trim 6%, LANCZOS e upload Open Cloud). O `--modo vigiar` agora também detecta `.zip` e o
  processa antes de seguir.
- **Teste real:** zip sintético com `01_Ouro.png` → `assets/icons/01_Ouro.png` em `512x512` RGBA,
  canto `(0,0,0,0)` e centro opaco; sem chave o upload foi pulado com aviso de Bulk Import. Artefatos
  de teste apagados em seguida.
- **Validação:** `node --check` OK, `--modo zip` com pasta vazia retorna código 1 com mensagem clara
  e `verify.ps1` 5/5.

### 13/12/2026 - Fila do Gemini: deteccao da imagem por src novo (fim do travamento)

- **Bug:** depois de gerar, o Gemini mantem o botao de parar no HTML com `display: none`; o script
  esperava `acharParar() === null` e ficava preso, mesmo com a imagem pronta.
- **`acharParar()`:** agora exige `getComputedStyle` sem `display: none`/`visibility: hidden`/
  `opacity: 0`, `offsetParent !== null` e caixa com area — botao escondido nao conta.
- **Deteccao:** antes do envio o script guarda em `srcsGrandes()` o `src` de todas as `<img>` com
  `complete && naturalWidth/naturalHeight >= 256` (varrendo shadow roots abertos). A resposta e a
  primeira imagem fora desse conjunto; ao aparecer, aguarda 1200 ms, loga
  `[idx/total] Imagem detetada, a transferir...` e baixa na hora.
- **Download:** `mouseenter`/`mouseover` na imagem e no card (`generated-image`, `single-image`,
  `.image-container`, `figure`) revelam o botao nativo; procura `data-test-id="download-generated-image-button"`,
  `aria-label` `Baixar`/`Download` e `mat-icon[fonticon="download"]`; sem botao em 800 ms, cai para
  `fetch(..., { credentials: "include" })` -> `blob()` -> `<a download>` e, se o CORS bloquear,
  redesenha numa copia `crossOrigin = "anonymous"` em `<canvas>`.
- **Fila gerada:** `--inicio 2 --fim 54` (o `#01` pode ser salvo manualmente); `--inicio 1` segue
  funcionando. `node --check` OK nos dois e `verify.ps1` 5/5.

### 13/12/2026 - Fila do Gemini: input file bloqueado e seta azul escolhida por geometria

- **Bloqueio fisico de anexos:** enquanto `window.__AETHER_FILA_ATIVA = true`, um listener em fase de
  captura intercepta cliques em `input[type="file"]` (`preventDefault` + `stopImmediatePropagation`) e
  `HTMLInputElement.prototype.click` é substituído para ignorar `this.type === "file"`. O bloqueio é
  desfeito ao pausar, ao abortar e ao concluir a fila.
- **Envio só pela seta azul:** `acharEnviar(editor)` mede a caixa do `[contenteditable]` e aceita apenas
  `button` visível, habilitado, **com `left >= editorRect.left + width * 0,45`** (elimina o `+` da
  esquerda) e cujo rótulo não contenha `carregar`, `anexar`, `adicionar`, `add`, `upload`, `arquivo`,
  `ficheiro`, `file`, `microfone`, `mic`, `proporção`, `formato`, `imagens`, `hydrogen`, `mais` ou `more`.
  Entre os que sobram, prefere `Enviar`/`Send`/`.send-button`/`mat-icon[fonticon="send"|"arrow_upward"]`
  e escolhe o de **maior `right`**; sem candidato, cai em `Enter` no campo.
- **Validação:** `--modo gerar-js` (54 prompts), `node --check` OK e `verify.ps1` 5/5.

### 13/12/2026 - Fila do Gemini: bug do seletor de arquivos corrigido

- **Bug:** o script clicava no menu `+` da caixa de texto para tentar "Criar imagem"; aquele botão é
  anexo e abria o seletor de arquivos do Windows (`gemini.google.com wants to open`).
- **Correção:** o menu `+`/anexos foi **removido por completo**. O chip `Imagens` só é clicado se
  existir `a, button` com texto exato `"Imagens"`/`"Images"` na barra lateral; cada prompt continua
  saindo com `Generate a 2D image: `.
- **Envio:** só o botão azul, com filtro `TEXTO_PROIBIDO` que descarta qualquer botão cujo rótulo
  contenha `Adicionar`, `Add`, `Upload`, `Arquivo`, `File`, `Microfone`, `Mic`, `Mais` ou `More`;
  fallback `KeyboardEvent("keydown", … Enter …)` no próprio `[contenteditable]` focado.
- **Download:** apenas `button[data-test-id="download-generated-image-button"]`,
  `aria-label` `Baixar`/`Download` e, na falta deles, `fetch(img.src, { credentials: "include" })` →
  `blob()` → `<a download="01_Ouro.png">`. Sem hover e sem lightbox.
- **Validação:** `node --check` OK, `--modo gerar-js` regenerou 54 prompts e `verify.ps1` 5/5.

### 13/12/2026 - Fila do Gemini na interface atual + Publish automático (ferramentaria)

Handoff: `docs/handoffs/2026-12-13-publish-automatico.md`.

- **Fila do Gemini:** `tools/gemini_auto_fila.js` regenerado por `--modo gerar-js`. Ativa o modo
  **Imagens** (item da barra lateral ou `+` → `Criar imagem`), prefixa cada prompt com
  `Generate a 2D image: `, injeta no `div[contenteditable][role="textbox"]` / `rich-textarea` via
  `execCommand("insertText")` + `InputEvent` (sem isso o Gemini mantém o microfone em vez do botão
  **Enviar**), envia por clique com fallback de `KeyboardEvent Enter`, conta imagens grandes
  (`naturalWidth >= 256 || altura >= 200`) antes do envio, espera o botão de parar sumir e a nova
  imagem surgir, e baixa pelo botão nativo (`aria-label`/`mat-icon fonticon="download"`) com fallback
  `fetch`/`canvas.toBlob` já com o nome oficial do arquivo.
- **Publish:** `tools/publicar_roblox.py` (só biblioteca padrão) carrega `.env`, roda
  `rojo build -o build.rbxl`, descobre o `universeId` pelo `placeId` quando necessário e publica com
  `x-api-key` + `Content-Type: application/octet-stream`. **Versão 174 publicada** nesta sessão.
- **`AGENTS.md`:** a regra de encerramento passa a exigir `git commit` → `python tools/publicar_roblox.py`
  → `git push`.
- **`.env.example`:** ganhou `ROBLOX_UNIVERSE_ID` e `ROBLOX_PLACE_ID`; `.gitignore` ganhou `/build.rbxl`.
- **CI:** `verify.ps1` 5/5, `node --check` no JS e `verificar_handoff.ps1` HANDOFF OK.

### 13/12/2026 - Pipeline de ícones 2D: Gemini → tratamento → Open Cloud (ferramentaria)

Handoff: `docs/handoffs/2026-12-13-pipeline-icones-gemini.md`.

- **Segredos:** `.env.example` novo (chave, criador, privacidade opcional); `.gitignore` ganhou bloco com
  `.env`, `.env.local` e `tools/.progresso_icones.json` (confirmado com `git check-ignore -v`).
- **Manifesto:** `tools/manifesto_icones.json` com **72 chaves** (`01_Ouro.png` … `72_PlacaCodigos.png`),
  sendo **54 artes originais** e **18 aliases** (`FatiaOuro→Ouro`, `BtnLoja→Loja`, `PlacaCodigos` é a arte
  real de `BtnCodigos`, etc.). Cada prompt calibra estilo *Pet Simulator 99*, contorno escuro, fundo branco
  puro e proíbe texto.
- **Fila no navegador:** `tools/gemini_auto_fila.js` (gerado por `--modo gerar-js`) acha o
  `div.ql-editor[contenteditable]`, insere o prompt via `execCommand`/`InputEvent`, clica em enviar,
  espera o botão de parar desaparecer e a nova `<img>` de `model-response`, baixa com o nome oficial
  (`data:`/`fetch`/`canvas`/botão nativo) e avança. Controles `window.PAUSAR_GEMINI` e `window.PARAR_GEMINI`.
- **Vigia:** `tools/pipeline_icones_gemini.py --modo vigiar` monitora `~/Downloads`, espera o arquivo
  estabilizar, casa com o manifesto (ou usa a próxima arte pendente), remove o branco por *flood fill* das
  bordas (branco interno preservado), recorta, aplica 6% de margem, redimensiona `LANCZOS` e salva em
  `assets/icons/`.
- **Open Cloud:** `POST /assets/v1/assets` multipart (`request` JSON + `fileContent`) com `x-api-key`,
  depois `GET /assets/v1/operations/<id>` a cada 2,5 s até `done = true`; `assetId` em `response.assetId`.
  Sem chave, nada é enviado e o PNG fica pronto para Bulk Import.
- **Código do jogo:** `src/shared/config/IconsConfig.luau` gerado com as 72 chaves (`""` enquanto não
  publicado) + `UiIcons.luau` reescrito para usar `ImageLabel` quando há asset e cair no desenho em
  `Frame` quando não há; `Hud.linhaRecurso` passou a aceitar `-> GuiObject`.
- **CI:** `verify.ps1` 5/5 (selene 0/0, stylua, luau-lsp 0/0, sourcemap, rojo build); `node --check` no JS;
  testes funcionais do pipeline (flood fill, resize, vigia E2E e geração do `IconsConfig`) aprovados.

### 13/12/2026 - Lote final de ícones do Gemini (v2.5.1)

- **Entrada:** `C:\Users\w\Downloads\aether_icones_gemini.zip` com **32 PNGs** (26 a 72 do manifesto, menos a moeda).
- **Pipeline:** `python tools/pipeline_icones_gemini.py --modo zip --arquivo ...` processou os 32 (fundo branco removido, trim 6%, LANCZOS na resolução do manifesto), gravou em `assets/icons/` e subiu todos para a Open Cloud.
- **Cobertura:** `src/shared/config/IconsConfig.luau` agora tem **70/72** chaves com `rbxassetid://`; vazios apenas `Ouro` e `FatiaOuro`.
- **Fila:** `tools/gemini_auto_fila.js` regenerado com **1 pendente** (`01_Ouro.png`), 53 artes concluídas.
- **Prova visual:** `assets/screenshots/v250_icones_hud.png` (1920x1080) - o painel de status e os atalhos usam os PNGs reais.
- **CI:** `verify.ps1` 5/5, `node --check` OK, `verificar_handoff.ps1` HANDOFF OK.

### 13/12/2026 - Painel de Admin reformulado (v2.5.0)

Handoff: `docs/handoffs/2026-12-13-painel-admin.md`.

- **Interruptores ON/OFF:** `AdminConfig.Interruptores` (Voo, Noclip) + comando `toggle`; o servidor aceita booleano e normaliza `1`/`0`/`"true"`/`"sim"`/`"não"` via `booleano()`.
- **Listas sem digitar nome:** `AdminConfig.Recursos` (7), `Config.Ovos` (pets por ovo), `BoostConfig.Itens` (6 poções), `Config.Gear` (5 tiers), `AdminConfig.Pontos` (20 pontos do `Blueprint`) e jogadores online.
- **Ação contextual:** `BarraAcao` no rodapé com título do item, chips (quantidade/estágio/tier) e botão primário que muda de texto e cor.
- **Servidor:** novos comandos `recurso` (Somar/Definir/Multiplicar), `pocao`, `teleportar` por `Ponto` e preset registrado no `GameServer` (EncherMochila, EsvaziarMochila, ResetarCooldowns, Curar, LiberarZonas, Inspecionar).
- **Evidências 1920x1080:** `assets/screenshots/v250_admin_alvos.png`, `v250_admin_recursos.png`.
- **CI:** `verify.ps1` 5/5, `verificar_handoff.ps1` HANDOFF OK, Publish Open Cloud.

### 13/12/2026 - Roleta da Sorte, HUD de referencia e 5 melhorias (v2.4.0)

Handoff: `docs/handoffs/2026-12-13-v240-roleta-hud.md`.

- **Roleta (backend):** `src/shared/config/RoletaConfig.luau` (pesos 30/30/24/12/4, precos 25/70/220 Gemas e 19/49/149 R$, `IntervaloGratis = 10800`), `src/server/core/RoletaService.luau` (`Sortear`, `OuroDaZona` = base x 2^(zona-1), `PrecoPorGiros`), `GameServer.girarRoleta` (cobra, sorteia e entrega o premio 100% no servidor; recusa inventario cheio antes de cobrar; modo Robux responde `robux` ate existir produto). `DataManager` ganhou `LastFreeSpinTime` e `BonusSpins` (clamp 0..30).
- **Roleta (cliente):** `src/client/gameplay/RoletaController.luau` - ScreenGui proprio (DisplayOrder 100), card 580x620, disco com 5 fatias de 8 blocos, pinos de luz, legenda estatica com pesos, ponteiro, `SORTE` fora do disco que gira, tween de 4,2 s (Quart/Out, 5 voltas) com ticks, confetes e card de vitoria; botoes `GIRO GRATIS!`/cronometro, 3 pacotes e linha de Robux em pilula escura.
- **HUD:** grade 2x2 (`Loja`, `Presentes`, `Diario`, `Codigos`), banner `ROLETA DA SORTE` arco-iris com selo `GRATIS!` pulsante, `Tempo` com contagem do proximo presente, `Vender Agora` e atalhos `Pets`/`Pocoes`/`Config`.
- **Loja:** vitrine `GIROS DA SORTE` (chips 30/30/24/12/4% + `ABRIR ROLETA`), `- POCOES -` com os tres boosters de 15 min e `- PASSES -` com precos inteiros.
- **Ciclo noturno (5 melhorias):** marcos de combo (10x/25x/50x pagam fragmentos extras), guia em 6 passos derivado do estado real, `ChipsBuffs` com contagem regressiva, `JanelaConfig` com 3 preferencias salvas no perfil (`Som`, `Popups`, `Guia`) e luz colorida por bioma (`LuzBioma_Z1..Z3`).
- **Evidencias 1920x1080:** `assets/screenshots/v240_hud.png`, `v240_roleta.png`, `v240_loja_giros.png`, `v240_config.png`.
- **CI:** `verify.ps1` 5/5 (selene 0/0, stylua, luau-lsp 0, sourcemap, rojo build); `verificar_handoff.ps1` HANDOFF OK.
- **Publish:** pendente; sem tool de publish no MCP nesta sessao.
### 13/12/2026 - Polimento visual global, presentes e guia (v2.3.1)

Handoff: `docs/handoffs/2026-12-13-polimento-visual.md`.

- **Padrão de texto:** `aplicarContornos` em `Hud.luau` agora força `TextColor3 = branco puro`, `TextStroke` preto e `UIStroke` contextual de 1,5–2,5 px em **todo** `TextLabel`/`TextButton`/`TextBox` (inclusive os criados depois, via `DescendantAdded`); reforço a 1 Hz neutraliza cores dinâmicas. Placas 3D (`etiqueta` em `WorldBuilder`) seguem o mesmo padrão.
- **Modais:** `Hud.alternar` esconde o frame `Botoes` enquanto qualquer modal está aberto e toca som de abrir/fechar.
- **Presentes:** 6 cards de 96 px com recompensa, "Libera em 0:0X" e botão em três faixas sem sobreposição; janela 500×400; selo "RESGATAR!" pulsante no botão `BtPresentes` quando há prêmio pronto (1 Hz).
- **Sons:** `src/client/Sons.luau` com 2 canais por efeito e apenas assets locais (`electronicpingshort`, `swoosh`, `impact_water`, `action_falling`, `action_get_up`, `action_jump`): clique, abrir/fechar, impacto, quebra, venda, prêmio, rebirth e erro.
- **Guia:** linha `GuiaObjetivo` abaixo da barra superior (extrair → vender → melhorar extrator → mochila cheia).
- **Pets:** botão "Equipar Melhores" já envia `Pet {Acao="Melhores"}`; servidor ordena por `Ouro * MultiplicadorEstagio`.
- **Evidências:** `assets/screenshots/gate2_outline_codigos.png` e `gate2_presentes_hud.png` (1920×1080, recortados da viewport); diagnósticos em `.opencode/screenshots/diagnostico/v231_*.png`.
- **CI:** `verify.ps1` 5/5; `verificar_handoff.ps1` HANDOFF OK; log do Studio sem erros de Luau (só flags/fontes do engine).
- **Publish:** pendente; sem tool no MCP. `File → Publish to Roblox` no Studio aberto.

### 12/12/2026 - Hub de Códigos, Baú 3D e Juice (v2.3.0)

Handoff: `docs/handoffs/2026-12-12-v230-codigos-juice.md`.

- **Hub de Códigos:** modal `JanelaCodigosHub` em `Hud.luau` com card creme, contorno 4 px, X vermelho, input pílula e CTA ciano com `UIGradient` + profundidade 3D. Sucesso: mola (`UIScale`), 16 partículas, pop-up do prêmio e sombra radial; erro: shake horizontal e flash vermelho. Progresso "X / N códigos" lê `CodigosResgatados` do estado.
- **Servidor:** `resgatarCodigo` agora responde `CodigoOk` (Ouro/Gemas) ou `CodigoErro` (invalido/usado); cliente trata em `init.client.luau`.
- **Baú 3D:** `ModelFactory.bauCodigos()` (600 tris no asset Blender, 2,58 m) no Hub Central `(6, 1, 10)`, com anel neon pulsante, etiqueta "CÓDIGOS & PRÊMIOS" e `ProximityPrompt` que dispara `AbrirCodigos`. Gate 1 em `assets/models/v230_bau_codigos/validacao_gate1.png`; FBX com `global_scale=0.01`.
- **Retenção:** painel `Retencao` (16, 96) com progresso do próximo Rebirth via `Economy.RequisitosRebirth`; alerta "⚠" e borda vermelha na pílula da mochila a partir de 90%.
- **Juice:** `pulsoImpacto` (brilho + `ParticleEmitter:Emit`) nos golpes e na quebra; pop-ups de dano/fragmentos recebem sufixo `· x1,5` quando o buff de Éter está ativo.
- **CI:** `verify.ps1` 5/5 (selene 0/0, stylua ok, luau-lsp 0, sourcemap, build).
- **Bloqueio Gate 2:** `list_roblox_studios` continua `{"studios":[]}`; `http://127.0.0.1:13469/` responde 401. Ação necessária: no Studio, `Assistant > ... > Manage MCP Servers > Enable Studio as MCP server`, reabrir `build.rbxlx` e rodar o Play.
- Prints pendentes: `assets/screenshots/gate2_v230_codigos.png` e `gate2_v230_hud.png`.

### 12/12/2026 — Cristal de Éter Instável (v2.2.0)

Handoff: `docs/handoffs/2026-12-12-eter-instavel.md`. GDD: `docs/gdd/eter-instavel.md`.

- `GameConfig.Eter`: HP 1800, recompensa 300, ouro 400, tier 3, 75/150/45 s, buff x1,5/45 s.
- `ModelFactory.cristalEter()` + Santuário de Éter em `WorldBuilder` (dais, disco, 4 pilares, placa, âncora).
- `GameServer`: `prepararEter`/`spawnEter`/`quebrarEter`, buff no dano, agenda própria de 150 s e hooks `eter`/`eterQuebrar`.
- `EterController.luau` + `AetherFx "EterBuff"` no cliente.
- **Bug corrigido:** `fixarBaseCristal` agora usa o centro real da bounding box; o cristal de Éter não afunda mais 0,975 studs no dais.
- Evidências: `assets/screenshots/gate2_eter_{santuario,buff}.png` (1920×1080), `assets/models/cristal_eter/validacao_gate1.png`, `assets/marketing/eter_{thumbnail_1920x1080,icon_512}.png`.
- Gates: `verify.ps1` 5/5; console sem erros do jogo (só avisos de DataStore por place não publicado).
- **Publish pendente** — bloqueio exato: o MCP `Roblox_Studio` não expõe tool de publish
  (`save_place` explicitamente não publica); o place está aberto como `build.rbxlx`
  (`persistedToCloud: false`). Ação necessária: `File → Publish to Roblox` no Studio aberto.

Entrega 13 — 4 fases sequenciais (máx. 3 subagentes paralelos, arquivos disjuntos).
Handoff: `docs/handoffs/2026-12-04-entrega13-missoes-admin-vip.md`.
Balanços: `docs/gdd/{missoes,admin}.md`, `docs/balance/economia-abreviada.md`.
Laudos: `docs/qa/2026-12-04-{fase1-quests-admin,fase2-estrutura,entrega-final}.md`.

1. **Fase 1:** `UnlockedZones` persistente em `v2_S1` (nunca re-bloqueia), `OuroGanho` acumulado,
   `QuestConfig`/`QuestService` (3 capítulos × 5 missões de 5 Gemas + pool de 8 diárias), `BigNum` com
   sufixos `K…Dc`, `AdminService`/`AdminConfig` (OP `186553542`, Admins `890676801` e `1855967753`, store
   `AdminWhitelist_v1`), `AetherTeste` (`zonas`, `liberarZona`, `missoes`, `questSeed`, `adminCheck`,
   `meteoro`, `cristalBase`), remotes `ResgatarMissao`/`AdminComando`/`VIPComprado`.
2. **Fase 2:** `GroundY` + `fixarBaseCristal` ancoram o cristal ao escalar (delta medido 0,000);
   Sala VIP assentada no octógono, barreira amarela `RGB(255,210,45)`/0,45/`Neon`, anel sólido e
   barreiras perimetrais; bases de pedra removidas da Bancada/Fusão; altar unificado em 0,65 nas 3 zonas;
   véus 13,8×16,6 + `PortalLintel_i`; nova Forja (76 peças), Bancada (43) e 3 Ovos (54/65/89).
3. **Fase 3:** `BillboardGui` 9×2,8 com `TextScaled`/`UIStroke` nas estações, prompts e ovos;
   `👑 ÁREA VIP`, ilhas (`ZONA 1 · Clareira da Forja`, `ZONA 2 · Vale Cristalino`,
   `ZONA 3 · Cidadela Cósmica`), `>>` no altar/Hud, abas de Missões e Admin, tradução/acentos.
4. **Fase 4:** `verify.ps1` **5/5** (selene 0/0, stylua ok, luau-lsp 0/0, sourcemap + build);
   18 pontos auditados, `[HUD OK]` (503 GuiObjects, 0 infratores); 4/6 fotos 16:9 lidas;
   QA **APROVADO com ressalvas**; Publish manual confirmado pelo operador.

### Rodada de diagnóstico 16:9 (04/12/2026)

- Diretriz de captura atualizada para **widescreen 16:9 sem `F11`** em `AGENTS.md` §6 e
  `tools/capturar_studio.ps1`; wrappers aceitam `-Pasta` (padrão `tour`; diagnóstico em `diagnostico`).
- `1855967753` entrou como **Admin** (sem OP); `186553542` segue OP e `890676801` Admin.
- 7 prints em `.opencode/screenshots/diagnostico/` (1687×949): `01_sala_vip`, `02_hud_admin`,
  `03_zona1_panoramica`, `04_cristal_encolhido_e_ovo_hud`, `05_animacao_ovo`,
  `06_estacoes_z1_placas`, `07_portal_z2_horizonte_huds`.
- Laudo: `docs/qa/2026-12-04-captura-diagnostico.md`. `[HUD OK]`; sem Publish nesta etapa.

## 2. Estado Atual dos Sistemas

- `src/server/DataManager.luau` — `UnlockedZones`, `OuroGanho`, `Missoes` (tabela com `Diarias`) — `[OK]`.
- `src/shared/config/QuestConfig.luau` + `src/server/core/QuestService.luau` — 15 missões principais e
  8 diárias, gating 5/5 + zona, resgate idempotente — `[OK]`.
- `src/shared/math/BigNum.luau` + `Economy.Formatar` — `K/M/B/T/Qu/Qn/Sx/Sp/Oc/N/Dc`, delegação pura sem
  clamp de `LimiteGlobal` — `[OK]` (`12500→12,5K`, `1250000→1,25M`, `1e33→1Dc`).
- `src/shared/config/AdminConfig.luau` + `src/server/core/AdminService.luau` — whitelist persistida, OP
  `186553542` sozinho muta a lista, Admins fixos `890676801`/`1855967753` reinseridos no load (sem OP),
  13 comandos validados no servidor — `[OK]`.
- `src/server/GameServer.luau` — boot com varredura `Players:GetPlayers()`, hooks de missões, VIP, zonas,
  meteoro com mensagem exata, `fixarBaseCristal` e `AetherTeste` estendido — `[OK]`.
- `src/client/gameplay/{PortalController,AdminController,AdminBootstrap.client}.luau` — oculta requisitos,
  prompt de Game Pass, fly/noclip por atributo — `[OK]`.
- `src/client/Hud.luau` — Missões (2 abas), Admin (4 abas, whitelist só OP), `Escurecimento` desligado no
  repouso e quando nenhum modal está visível, `ocultarRebirth`, `>>`, acentos — `[OK]`.
- `src/server/WorldBuilder.luau` + `src/shared/ModelFactory.luau` — VIP/altar/portais/estações/ovos
  remodelados, placas 9×2,8, nomes das ilhas — `[OK]`.
- Contratos: `docs/contracts/{DataSchema,GameLoop,RemoteEvents,Admin}.md` — atualizados `[OK]`.
- Gates: `selene 0/0` · `stylua ok` · `luau-lsp 0/0` · `rojo sourcemap/build ok` — `[OK]` (5/5).
- Publish: automatizado por `tools/publicar_roblox.py` via Open Cloud — versão **174** publicada no place `109182943303424` (universe `10780483876`) — `[OK]`.
- `tools/manifesto_icones.json` (72 chaves / 54 artes) + `tools/pipeline_icones_gemini.py` +
  `tools/gemini_auto_fila.js` — pipeline de ícones do Gemini à Open Cloud — `[OK]` (upload real depende da
  chave no `.env`).
- `src/shared/config/IconsConfig.luau` (gerado) + `src/client/UiIcons.luau` — `ImageLabel` com fallback em
  `Frame` — `[OK]` (0/72 publicados até o primeiro upload).

## 3. Ressalvas & Configurações Manuais

- **Publish:** agora é comando único (`python tools/publicar_roblox.py`) usando a chave do `.env`
  (Place Management). O `ROBLOX_PLACE_ID` é o único campo obrigatório; o `universeId` é descoberto pelo
  endpoint público `GET /universes/v1/places/{placeId}/universe`. Sem `.env`, o script para com
  instruções (código 2) e o Publish vira manual no Studio.
- **Tour antigo:** `fase4_ovos` e `fase4_forja_bancada` seguem ausentes do tour; as vistas equivalentes
  estão no diagnóstico (`04_cristal_encolhido_e_ovo_hud`, `06_estacoes_z1_placas`).
- **Scrim:** abrir modais por `Visible=true` direto não liga o `Escurecimento` (o fluxo real passa por
  `Hud.alternar`); validar com clique real.
- **Cosmético:** barra de progresso de missão passa sob o selo `RESGATADO`; placa `👑 ÁREA VIP` com fonte
  pequena; frestas verticais entre segmentos do véu do portal; modal Admin cobre a coluna de Rebirth.
- **Rojo:** WebSocket cai intermitentemente com `400 ... forcibly closed`; o operador reconectou o plugin.
  `tools/ci/rojo_resync.ps1` reinicia o serve; `tools/ci/format.ps1` formata `src/`.
- **`AetherTeste.cristalBase`** devolve `nil` quando não há cristal a ≤30 studs; a base foi medida direto
  (`PivoY − ExtY/2 = GroundY`). `AetherTeste.vip` não existe; a conta do operador é VIP e o prompt foi
  provado com `HasVIP=false` forçado.
- DataStore em memória no Studio (*Studio Access to API Services* desligado). Avisos não reprovantes:
  `rbxassetid://203785492` (6×), versão do plugin Assistant, fila do DataStore.
- Capturas em **widescreen 16:9** (1687×949) **sem exigir F11**; `tools/capturar_studio.ps1` e os wrappers
  aceitam `-Pasta` (padrão `tour`, diagnóstico em `diagnostico`).

## 4. Fila de Próximos Passos (Backlog Priorizado)

1. `[P1]` Diagnóstico 7/7 entregue; opcional refazer o tour `fase4_*` com as mesmas câmeras.
2. `[P1]` Ajustes cosméticos: barra de progresso da missão, fonte da placa VIP, segmentos do véu, coluna de Rebirth.
3. `[P1]` Ativar *Studio Access to API Services* e remover `rbxassetid://203785492`.
4. `[P1]` Manter as capturas em **16:9** (sem F11); usar `-Pasta diagnostico` para evidências de diagnóstico.
5. `[P2]` Testes unitários de `Economy`/`BigNum` (`tests/unit/`).
6. `[P2]` RNG por servidor e pity de ovos; integrar FBX; `ViewportFrame` na Fusão.
7. `[P1]` Rodar a fila do Gemini (54 artes) e `--modo upload-pendentes` para preencher o `IconsConfig`.
   O Publish já está resolvido (`publicar_roblox.py`, versão 174).
8. `[P2]` Trocar os emojis/`Frame`s restantes da auditoria de 72 itens por `ImageLabel` do `IconsConfig`
   (botões do HUD, placas 3D e disco da roleta).

## 5. Ambiente & Ferramentas Conectadas

`rojo serve` (porta 34872), plugin `RojoManagedPlugin.rbxm`, MCP `Roblox_Studio` e `blender` configurados e
**negados por padrão**; agentes com allowlist usam MCP. Rokit: rojo 7.7.1, selene 0.28.0, stylua 2.6.0,
luau-lsp 1.70.1. Binários em `%USERPROFILE%\.rokit\bin`, fora do PATH dos subagentes — use
`tools/ci/{types,lint,verify,format,rojo_resync,shot}.ps1`.

Studio deixado em **Edit**, place **publicado** na versão desta entrega.

### 2026-12-18 16:05 - Hotfix HUD/menu/3D (sessao autonoma, nao publicado)

- **Arquivos tocados (nao commitados):** src/client/Hud.luau, src/client/ClientAnimationController.client.luau, src/client/gameplay/RoletaController.luau, src/client/ui/AlertPopupController.luau, src/client/ui/DiarioPanel.luau, src/server/GameServer.luau, src/server/WorldBuilder.luau, src/shared/GameConfig.luau, DEVLOG.md.
- **Correcoes aplicadas:** cristal sem breathing/bobbing em idle (shake curto apenas no hit/quebra); placa preta fisica do Santuario de Eter removida por heuristica + ancora BillboardGui central (AlwaysOnTop=false); moeda hub limitada para ~2 studs e assentada; aliases Hud.alternar (Codigos/Diario/Pocoes) + fluxo Pocoes->Loja; AlertPopup unico (cancela tween anterior) reposicionado para nao cobrir centro; timer de pocoes Loja sem rebuild completo e loops condicionados a visibilidade; vazamento de conexao de ViewportSize corrigido (1 conexao por camera); BarraTopo centralizada com colisao minima PlayerList; Roleta dedupe RoletaGui; forja sem base de pedra extra; bancada gear maior/reassentada/orientada; ovos maiores com RichText de raridade e prompt ancorado; detritos no meteoro; altar rebirth com limpeza de textura/material/colisao; grips de tools ajustados (sem validacao visual).
- **Gates:** verify.ps1 PASSOU (selene OK, stylua OK, luau-lsp 0/0, rojo build OK). verificar_handoff.ps1 PASSOU.
- **Play MCP real (studio local build.rbxlx):** console sem MessageError de script; apenas warnings esperados de DataStore em place local. Smoke por API Hud.alternar: Loja/Pets/Diario/Pocoes(Loja aba Pocoes)/Roleta/Runas/Presentes/CodigosHub/Config/Upgrade/Codigos/MissoesDiario abriram/fecharam e Escurecimento ficou falso ao fechar; RoletaGui count=1.
- **Limitacoes de evidencia:** ViewportSize reportado 1,1 no contexto MCP Client (Gui abs 800x600) => GetGuiObjectsAtPosition vazio e tools/qa/auditar_hud.luau nao confiavel como prova geometrica; sem clique real de mouse no MCP. Capturas 16:9 existem (debug_screenshots/etapa_b/play_menus_smoke.png, debug_screenshots/etapa_b/menu_loja_aberta.png) mas analisar_print.py nao executado (sem provider de visao: OPENAI/GEMINI/GOOGLE ausentes). Play MCP desta continuacao possivelmente rodou em sessao Studio stale (source em Edit nao refletia patch novo); build.rbxlx foi recompilado em disco.
- **Pendente/bloqueio de publish:** validar visualmente em Studio recarregado (16:9) os itens de HUD/mobile/3D; rodar auditar_hud.luau com viewport valido; rodar analisar_print.py quando houver env; confirmar overlap PRONTO+Gemas x ADM, toast x Abrir Codigos, mobile iPhone 17 Pro, truncamento lateral, arvores/ovos/placa/forja/altares/bancadas/extrator no mundo real. NAO publicar.

### 2026-12-19 01:40 - Rodada final: norm 3D V3 no boot + HUD mobile/topo + evidencia textual (autonomo)

- **WorldBuilder (`src/server/WorldBuilder.luau`):** `normalizarMapaFixo` usa guard versionado `NormV=3` (substitui `EtapaA`), rodando `normalizarEstacoes`, `normalizarAltar`, `normalizarOvos`, `normalizarPortais`, `normalizarSantuarioEter`, `normalizarBancadasGear` e `normalizarSpawn`; arvores em `ArvoresNormV3` alinham o UpVector do mesh ao Y (corrige tombo baked). `normalizarOvos` injeta RichText colorido por raridade no billboard; `normalizarSpawn` nao destroi mais a `Forja` viva (so `ForjaBase`/`ForjaZ2Base`/`ForjaZ3Base`); `construirRuntime` aplica `ScaleTo(1.35)` nos ovos.
- **HUD (`src/client/Hud.luau`):** `aplicarEscalaGlobal` e `aplicarLayoutResponsivo` ignoram viewport invalido com fallback `gui.AbsoluteSize` (MCP/boot 1x1); `renderPasses` reusa cards existentes; `BtAdmin` x `Lateral` com folga de 24px logicos; icones-texto dos 5 botoes com `TextScaled` + `UITextSizeConstraint` (0 truncados); `GuiaObjetivo` mantida em pilula abaixo da BarraTopo; `StatusVIP.AlwaysOnTop=false`.
- **Outros:** `AlertPopupController` toast unico no canto superior direito (1,-16, Y 150, 340x36, limites 220x34..420x40); `RoletaController` 1 conexao de ViewportSize por camera; `AdminPanel.reconstruir(id, forcar?)` com cache por aba; `DiarioPanel` sem rebuild em massa; cristal idle firme em `ClientAnimationController`.
- **Ferramentas QA:** `tools/capturar_studio.ps1` escolhe a janela por titulo (`AETHER_SHOT_TITULO`), falha em captura monocromatica e aceita pasta relativa a raiz (`debug_screenshots/etapa_b`); `tools/qa/auditar_hud.luau` com fallback de viewport.
- **Evidencia final (Play MCP real, boot estatico limpo de `build.rbxlx`, sem Rojo, viewport 1485x764):**
  - Server: `NormV=3`, `ArvoresNormV3=true`, `PlacaSantuarioEter=false`, `AncoraPlacaSantuarioEter=true`, bases de forja `[]`, `Forja` viva=true, `BancadaDecor` scale 1.29 / w 14.2 (3x), proxies `BancadaGear*` w=8 (3x), altar base 3.36 vs piso plataforma 3.34, ovos h 2.2/2.6/2.4 com RichText por raridade, arvores 63/tilt 0, `Baseplate=false`.
  - Client: `[HUD OK]` (0 invasoes PlayerList, 0 Hotbar, 0 textos truncados, 56 visiveis); BarraTopo x397 y7 w569 h91; Guia y115; ADM y117..142; Lateral y162 (gap 20px); Botoes x1144 y535; prompt 3D `[E] Abrir Codigos` projetado em (568,268) sem sobrepor HUD; 11/11 menus abriram/fecharam via `Hud.alternar` com `Escurecimento` ligando/desligando; 0 `MessageError`/Script Error no Server e Client.
  - `tools/qa/auditar_hud.luau`: `OverlapsInterativos=[]`; `TextosTruncados=0`; permanecem apenas itens esperados (BarraTopo acima do GuiInset no topo-centro e filhos de BillboardGui com AbsolutePosition 0,0; zona de pulo desktop sem toque).
  - Visao (`analisar_print.py` com env User): executado em 5 capturas 16:9; respostas contraditorias entre execucoes (mesmo layout acusado e depois aprovado), sem confiabilidade geometrica; o achado reproduzivel (proximidade ADM x Lateral) foi corrigido e medido (gap 20px). Evidencia autoritativa = medicoes + auditoria.
  - Capturas 16:9: `debug_screenshots/etapa_b/play_final_v242.png` (final), `play_normv3.png`, `play_normv3_final.png`, `play_final_guia.png`, `play_final_v241.png`.
- **Status:** `ENTREGUE_E_PUBLICADO` — commit `d617435` + Publish **versao 257** (place `109182943303424`, universe `10780483876`, HTTP 200) + `git push`.

### 2026-12-19 - Infra de loop autonomo + fallback Gemini (sem alterar src/)

- **Entrega:** `tools/auto_loop.py` (novo, apenas stdlib): executa OpenCode via CLI real, grava `prompt_rXX.txt` em `.opencode/auto_loop_logs/`, coleta `exit_code`/stdout/stderr (ultimos 12000 chars) + `git status -s`/`git diff --stat` antes/depois, classifica a faixa sem custo de API (`classificar_faixa`), chama o supervisor Gemini com contrato JSON estrito, fallback/cooldown persistente e retry de JSON invalido. Flags: objetivo (texto ou .md/.txt), `--max-rodadas` (5), `--timeout` (900), `--faixa-inicial` (auto/leve/padrao/pesada), `--dry-run`, `--bg` (bg.log/bg.pid), `--status`.
- **Modelos Gemini validados na `GEMINI_API_KEY` (1 ping real cada):** OK `gemini-3.5-flash-lite` (modelVersion igual), `gemini-flash-lite-latest` (alias de 3.5-flash-lite), `gemini-3.8-flash`, `gemini-helium`, `gemini-4-helium` (mesmo modelVersion de helium, omitido da cadeia), `gemini-4-hydrogen`. `gemini-3.5-flash` deu 503; `gemini-4-carbon`/`gemini-4-neon`/`gemini-pro-latest`/`gemini-3.1-pro-preview` deram 429; `gemini-3.7-flash`/`gemini-3.6-flash` expiraram no timeout. Cadeias finais: leve `[3.5-flash-lite, flash-lite-latest]`; padrao `[3.8-flash, 3.5-flash-lite]`; pesada `[helium, 4-hydrogen, 3.8-flash, 3.5-flash-lite]`. Cooldowns: 403/404 24h, 503 5min, 429 30min; descida pesada>padrao>leve; JSON invalido faz 1 retry subindo 1 faixa.
- **OpenRouter:** autenticacao armazenada no OpenCode (`opencode auth list`: 2 entradas OpenRouter) e prefixos `openrouter/` no catalogo (`opencode models`), porem `OPENROUTER_API_KEY` nao existe no ambiente/User. Testes reais via `opencode run --model openrouter/google/gemini-helium|gemini-4-hydrogen|gemini-3.8-flash|gemini-3.5-flash-lite|~google/gemini-helium-latest` falharam todos com HTTP 402 (pedido de 65536 max_tokens; saldo cobre 5333..16000). Nenhum slug respondeu OK => config global do OpenCode NAO foi alterada e nao foi criado backup porque nao houve edicao.
- **`tools/analisar_print.py`:** leitura de env com fallback para o registro User do Windows; cadeia Gemini com fallback em 403/404/429/503 (`VISION_MODEL`/`--modelo` primeiro, depois `gemini-3.5-flash-lite`, `gemini-flash-lite-latest`, `gemini-3.8-flash`), `maxOutputTokens=4096` e extracao que ignora partes `thought=true`.
- **`.gitignore`:** adicionados `.opencode/auto_loop_logs/` e `STOP_LOOP`; `git check-ignore -v` confirmou status/logs/bg/STOP_LOOP cobertos.
- **Validacao:** `py_compile` OK em `tools/auto_loop.py` e `tools/analisar_print.py`; testes unitarios locais de classificacao (11 casos), extrair JSON com cercas, fallback 429/503/403/404 com cooldown (1800/300/86400s), descida padrao>leve, retry de JSON invalido leve>padrao e falha apos retry; `--dry-run` real leve OK (3.5-flash-lite), pesada OK (helium), padrao OK com fallback real 3.8-flash 503 -> 3.5-flash-lite; `--bg --dry-run` gerou bg.pid/bg.log e terminou; `STOP_LOOP` encerrou sem chamar API; `--status` exibiu status.json e cooldown ativo; `analisar_print.py` respondeu com PNG 1x1 sem env no processo (leu key do User). Logs de teste removidos.
- **Restricoes respeitadas:** nenhum arquivo em `src/` alterado; `tools/publicar_roblox.py` NAO executado; nenhuma chave impressa/gravada; nenhum ID inventado; `assets/refs-ui/` segue untracked e fora do commit.
- **Status:** `INFRA_AUTO_LOOP_VALIDADA` (commit e push desta entrega sem publish).

### 2026-12-19 - auto_loop: retry com espera curta em erro de limite/cota

- `tools/auto_loop.py` (somente stdlib, `src/` intocado, publish NAO executado): quando `exit_code != 0` e stdout/stderr contem `FreeUsageLimitError`/`HTTP 429`/`status 429`/`rate limit`/`quota exceeded`/`too many requests`/`retryAfterMs`, o loop espera e repete a MESMA rodada em vez de chamar o supervisor Gemini.
- Novas funcoes: `detectar_limite` (padroes + parsing `retryAfterMs`), `calcular_espera_limite` (`ceil(retryAfterMs/1000)+10` limitado ao teto; retryAfterMs ausente ou acima do teto usa `--espera-limite`), `esperar_com_stop` (fatias de 2s checando `STOP_LOOP`), `rodar_opencode_com_retry` (tentativas `1 + --retry-limite`). `executar_loop` registra `tentativa_limite`/`retry_after_ms` no log da rodada e, se esgotar, finaliza com `fase=parar_humano` + `ultimo_status=PARAR_HUMANO` e exit 4 sem gastar supervisor; STOP_LOOP durante espera encerra com exit 0.
- Novas flags: `--retry-limite` (padrao 2), `--espera-limite` (padrao 180s), `--max-espera-limite` (padrao 600s). Durante a espera o `status.json` fica com `fase=aguardando_limite`, `tentativa_limite`, `espera_segundos`, `proxima_tentativa_em` e `retry_after_ms_detectado`, voltando a `executando_opencode` na nova tentativa.
- Testes mockados (sem dormir de verdade nem API) OK: deteccao/parsing (`45000` -> 55s; `4173000` -> 180s), retry OK na 2a tentativa da mesma rodada, esgotamento apos 3 tentativas, STOP_LOOP na 1a fatia, loop completo esgotado (exit 4, supervisor nao chamado) e loop completo com retry + supervisor 1x. `py_compile` OK.
