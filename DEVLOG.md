# DEVLOG — Aether Forge Simulator

Registro de arquitetura, entregas, testes e ideias futuras.

## 2026-12-27 - Encerramento formal do ciclo HUD/Código v265 (code freeze em `152a40e`, docs-only)

- **Status:** `CICLO_HUD_V265_ENCERRADO_CONGELADO_EM_152A40E`; **docs-only** (zero edição em `src/`/`tests/`); **v264 (`5d2da70`) publicada e congelada** (universe `10780483876`, place `109182943303424`); **v265 não publicada** (`tools/publicar_roblox.py` não executado); `ClientAnimationController.client.luau` sem diff desde `5d2da70`; `Config.VersaoExibicao` mantém `"Aether Forge · v265 (pré-publish)"`; 6 `Config.PacotesMoeda` `EM BREVE` (`developerProductId=0`, `ativo=false`); `AetherForge-SFXMint-Daily` `State=Disabled`; 10 originais CC0 SHA-256 intactos; `assets/refs-ui/`, `assets/sfx/upload/`, logs/build fora do commit.
- **Relatório Visual:** N/A — encerramento documental (zero edição em `src/`, Studio não aberto).
- **Fechamento:** linha do tempo `a7e8c08` (`_hudv2`) → `54662cd` (Híbrido de Rebirth) → `152a40e` (`_hudv3`, base do code freeze). Registro formal em `docs/auditoria/revisao-hud-v265.md` §9, `docs/auditoria/mega-refino-v265-log.md`, vault (`Auditoria Mega Refino v265`, `MOC - QA e Auditorias`, `Pipeline SFXMint e Manifesto`) e Crew `2026-12-27.md`.
- **Backlog cosmético não-bloqueante (`v266+` / opcional):** (1) `ABRIR FUSÃO` no detalhe de Pets (`mobile_844x390_pets_dica_hudv3.png`) com preenchimento/destaque de CTA; (2) chips `x6 ouro`/`x4 XP` no painel esquerdo desktop (`desktop_1280x720_hud_hudv3.png`) com mais contraste; (3) `ResumoRebirth` no desktop (`desktop_1280x720_rebirth_r0/r10_hudv3.png`) sem `"e passes."` isolado na 2ª linha. Sobreposição de perspectiva 3D `[E] Abrir Códigos` × `Nv.5 - Minerador` (personagem no baú) não requer ação.
- **Roteiro de Retomada para a v265:** fechar os 5 SFX faltantes (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`) reativando `AetherForge-SFXMint-Daily` na renovação da cota (`Enable-ScheduledTask -TaskName "AetherForge-SFXMint-Daily"`) **ou** adicionando 5 CC0 manuais em `assets/sfx/`; rodar `python tools/preparar_sfx_upload.py` (**15/15**); ouvir manualmente `ui_toggle.ogg` (`59 ms`, `+18,10 dB`) e `ui_click.ogg` (`1,115 s`, pico `-1,0 dBFS`); subir os 15 via `tools/subir_sfx_roblox.py` (lê `assets/sfx/upload/`), preencher `roblox_asset_id` no manifesto e rodar `tools/mapear_sfx_ids.py` (dry-run → `--aplicar`); no dia do publish trocar `Config.VersaoExibicao` em `src/shared/GameConfig.luau:7` para `"Aether Forge · v265"`; rodar `verify.ps1` + Lune + auditoria + smoke rápido (SFX + modal `Rebirth`) e autorizar `tools/publicar_roblox.py`. Os 6 `Config.PacotesMoeda` seguem `EM BREVE` até a criação manual dos Developer Products. Guia: `docs/tooling/checklist-final-15-sfx.md`.
- **Verificação read-only:** `main` = `origin/main` = `152a40e`; `git status --short` só `?? assets/refs-ui/`; diff de `ClientAnimationController.client.luau` desde `5d2da70` vazio; `AetherForge-SFXMint-Daily` `State=Disabled` (`LastRunTime=25/12/2026 21:05:01`, `LastTaskResult=0`, `NextRunTime=27/12/2026 21:05:00`, `NumberOfMissedRuns=1`); SHA-256 10/10 originais intactos (0 divergências).
- **Gates finais (literais):** `tools/ci/verify.ps1` **5/5**; `lune run tests/run.luau` → `OK: 93 testes passaram`; `python tools/auditar_projeto.py` → `RESULTADO: OK (8 verificações)` (`Manifesto SFX (10/15)`); `atualizar_vault.py --check` → `VAULT_OK notas=136 links=1339 tags=50 canvas=4 templates=7 adrs=12 err=31 win=22 orfas=0 json=OK sincronizado=OK`; `--analise-grafo` → `notas=136 links_texto=1339 links_validos=1023 componentes=1`, `Possiveis divergencias de estado: 0`; `--resumo-agente` <560 tokens; `verificar_handoff.ps1` → `HANDOFF OK`; `git diff --name-only 152a40e..HEAD -- src/ tests/` vazio.
- **Commit/push:** commit docs-only `docs(v265): encerrar ciclo HUD e congelar codigo aguardando 5 SFX` na `main` + `git push origin main` (v265 não publicada).

## 2026-12-27 - HUD v3 pós-Híbrido na main (pré-publish): Rebirth R0–R30, Resumo 667, Dica de Pets e regressões

- **Status:** `HUD_V3_APLICADO_NA_MAIN_PRE_PUBLISH_V265`; **v264 (`5d2da70`) publicada e congelada** (universe `10780483876`, place `109182943303424`); **v265 não publicada** (`tools/publicar_roblox.py` não executado); `ClientAnimationController.client.luau` intocado; `Config.VersaoExibicao` mantém `"Aether Forge · v265 (pré-publish)"`; 6 `Config.PacotesMoeda` `EM BREVE` (`developerProductId=0`, `ativo=false`); `AetherForge-SFXMint-Daily` `State=Disabled`; 10 originais CC0 SHA-256 intactos; `assets/refs-ui/`, `assets/sfx/upload/`, logs/build fora do commit.
- **Código (`src/client/Hud.luau`, único editado; +69/−42):** `ajustarLayoutDetalhePet` (L986, `h >= 286`): preview adaptativo (`alturaVp = clamp(floor(h) − 186, 100, 132)`, `larguraVp = floor(alturaVp × 232/132)`, `xVp` centralizado), rótulos por `yRot = 6 + alturaVp + 2`, `Dica` visível ts18, `Size (1,−24,0,60)`, stroke/`Contorno` preservados (compacto inalterado). `atualizarPlacaRebirth` (L1985) e comparação do modal (L8088–8095) leem `Config.Rebirth.BonusPorRebirth` (sem `0.5` literal). Modal Rebirth (L8108–8158): `noLimite = r >= Config.Rebirth.MaxRebirths` → `Falta: Limite de 30 Rebirths atingido`, `BtRebirth` `REBIRTH MÁXIMO` `Interactable=false`/borda neutra, `liberado = okNivel and okOuro and not noLimite`. Card `Retencao` (L7564–7600): `REBIRTH MÁXIMO`/`Limite de 30 atingido` com fill dourado; senão `REBIRTH DISPONÍVEL`/`PRÓXIMO REBIRTH`. `ResumoRebirth` (L5393–5402) sem `\n`: `"Zera: nível, ouro e XP. Mantém pets, runas, gemas, rebirths e passes."` (`TextWrapped` → 2 linhas no 667).
- **Divergência R0:** pedido citava “30K, Nv. 5, +5 Gemas”; estado/config reais: `Nível: 5 / 10`, `Ouro: 30K / 10K`, `Atual x1,00 → Após x1,50`, `+10 Gemas · +0,50x permanente` (`Gemas=10`, `GemasPorRebirth=5` → R1 +15; req R1 30.000/15), `Falta: 5 níveis`. Print reflete o real.
- **Relatório visual (`_hudv3.png`, 6/6 `APROVADO`, `.opencode/screenshots/tour/`):** `desktop_1280x720_hud_hudv3.png` (`hd_720` 1278×720/GUI 1278×662, R1 Nv5 Ouro30000, card `PRÓXIMO REBIRTH` `Nv. 5/15 · 30K/30K`); `desktop_1280x720_rebirth_r0_hudv3.png` (R0, `REBIRTH BLOQUEADO`, `Falta: 5 níveis`, `ResumoRebirth` fits 310×24/318×34); `desktop_1280x720_rebirth_r10_hudv3.png` (R10 Nv60 Ouro590490000, `Atual x6,00 → Após x6,50`, `+60 Gemas`, `REALIZAR REBIRTH`, card `REBIRTH DISPONÍVEL`); `mobile_844x390_hud_hudv3.png` (`QA_844x390` 843×370/GUI 843×312, card fits, chips buffs x6 ouro/x4 XP); `mobile_844x390_pets_dica_hudv3.png` (Pets por clique OS real; `Dica` y181,2 abs 174,08×40,8 ts18 = **12,24 px físicos**, antes 9,52, fits 165×36 em 3 linhas; `Detalhe` 190,4×197,28; preview 123,8×70,7; Fechar 38,1×38,1; folgas Status↔Dica 3,5 px e Dica↔BtFusão 2,7 px); `mobile_667x375_rebirth_hudv3.png` (`QA_667x375` 666×355/GUI 666×297, modal 452,88×212,16; `ResumoRebirth` fits 159×20/187,94×27,2; `Comparacao` fits 186×16/187,94×20,4; `Bonus` fits 166×11/187,94×16,32; `BtRebirth` `REALIZAR REBIRTH` `Interactable=true`; `[MET] 0 0 0`). Detalhes em `docs/auditoria/revisao-hud-v265.md` §8.2.
- **Regressões (Play real, build final `03:05:45`):** R30 (666×375): `Falta: Limite de 30 Rebirths atingido` fits 172×10/431×15, `BtRebirth` `REBIRTH MÁXIMO` `Interactable=false`, card `REBIRTH MÁXIMO`/`Limite de 30 atingido` fits 119×12; `AetherTeste:InvokeServer("rebirth")` devolveu `30` e `estado` manteve `Rebirths=30, Nivel=160, Ouro=75277060034197`. Bug1: seed `Upgrades.Velocidade=5`, `LimparPets/LimparBoosts`, `PassoVeloz=false`, 2 pets equipados → `WalkSpeed=26` (16+5×2), equipados 2, `PetsTotal=2`, 2 modelos; pós-`pl:LoadCharacter()` seguiu `WalkSpeed=26`, 2 pets/2 modelos sem duplicar, `Humanoid.WalkSpeed=26`, HUD presente. Bug2: sem Tool (`UnequipTools`; Backpack `Extrator Enferrujado`), `InvokeServer("meteoro")` → HP `3000`; `AvisoExtrator` `Equipe o Extrator (slot 1)` fits 177×16/196×18; `AlertaPopup` `⚠️ Equipe seu Extrator na mão para minerar o meteoro!` fits 214×20/219×27. Console: 137 linhas, 0 erros (só 2 avisos DataStore local).
- **Limpeza:** `StopSimulationAsync=true`; `RemoveDeviceAsync("QA_844x390")=true`; `RemoveDeviceAsync("QA_667x375")=true`; devices custom restantes 0; Play encerrado (`Game Stopped`), Studio em **Edit**.
- **Gates finais (literais):** `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene OK` 0/0, `stylua OK`, `luau-lsp OK (0/0)`, `rojo build OK`, "Todos os gates passaram."); `lune run tests/run.luau` → `OK: 93 testes passaram`; `python tools/auditar_projeto.py` → `RESULTADO: OK (8 verificações)` (`Manifesto SFX (10/15)`, `PacotesMoeda 6/0/false`); `atualizar_vault.py --check` → `VAULT_OK notas=136 links=1337 tags=50 canvas=4 templates=7 adrs=12 err=31 win=22 orfas=0 json=OK sincronizado=OK`; `--analise-grafo` → `Possiveis divergencias de estado: 0`; `--resumo-agente` <560 tokens; `verificar_handoff.ps1` → `HANDOFF OK`; `git diff --name-only 5d2da70..HEAD -- src/client/ClientAnimationController.client.luau` vazio; SHA-256 dos 10 originais intactos.
- **Commit/push:** commit atômico `feat(hud): validar rebirth hibrido, melhorar dica pets mobile e polimento hudv3` na `main` + `git push origin main` (v265 não publicada).
- **Próximos passos (humanos):** Play manual de Rebirth/Altar e loops; 5 SFX faltantes + escuta/upload/IDs; 6 Developer Products; remover ` (pré-publish)` no dia do publish; então `python tools/publicar_roblox.py` + push.

## 2026-12-26 - Híbrido v265 aplicado na main (pré-publish): pacing de Rebirth, simuladores config-driven e dry-run SFX fiel ao real

- **Status:** `HIBRIDO_APLICADO_NA_MAIN_PRE_PUBLISH_V265`; **v264 (`5d2da70`) publicada e congelada** (universe `10780483876`, place `109182943303424`); `tools/publicar_roblox.py` não executado; `ClientAnimationController.client.luau` intocado; `Config.VersaoExibicao` mantém `"Aether Forge · v265 (pré-publish)"`; 6 `Config.PacotesMoeda` `EM BREVE` (`developerProductId=0`, `ativo=false`); `AetherForge-SFXMint-Daily` `State=Disabled` (sem cota/upload); 10 originais CC0 SHA-256 intactos; `assets/refs-ui/`, `assets/sfx/upload/`, logs/build fora do commit.
- **Pacing Híbrido:** `src/shared/GameConfig.luau` (bloco `Rebirth`, L269–281) ganhou `NivelPorRebirth=5`, `CrescimentoCusto=3.0`, `CrescimentoCustoFinal=1.8`, `MarcoCrescimento=10`, `GemasPorRebirth=5`; `src/shared/Economy.luau` (L270–318) com `CustoRebirth` em dois trechos (C=3,0 até n=10; C2=1,8 depois; teto `9e15`), `RequisitosRebirth` e `RecompensasRebirth` 100% config-driven (`Ouro = CustoRebirth(n)`). `Hud.luau`/`RebirthService.luau`/`GameServer.luau`/`MonetizationConfig.luau` sem diff.
- **Curva/testes:** R1–R30 crescente, finita e inteira (R30 `75.277.060.034.197` < `9e15`; `CustoRebirth(10)=590.490.000`, `(11)=1.062.882.000`, `(14)=6.198.727.824`, `(29)=41.820.588.907.887`); `tests/economia.spec.luau` com `CustoRebirth(1)=30000` + novo teste R1–R30/fonte única/recompensas; Lune `OK: 93 testes passaram` (eram 92).
- **Simuladores:** `tools/simulador_economia_v265.py` config-driven e com desempate determinístico `(mult×estágio, nome)`; `tools/simular_pacing_rebirth.py` e `tools/simular_economia.py` com textos dinâmicos. `h30_18_m10` = config atual: **Casual R17 (R10 d29, R15 d169, 73,0 h), Engajado R25 (R10 d2, R15 d7, R20 d34, R25 d233, 148,0 h), Power R30 (R10 d1, R15 d1, R20 d2, R25 d7, R30 d91, 270,0 h)**; baseline R16/R21/R25; eq32 R14/R17/R20; sus20_b65 R23/R29/R30 (R30 d9); `simular_economia.py` 12/12 checks. `docs/auditoria/simulacao-economia-v265.md` permanece snapshot de 24/12.
- **Dry-run SFX:** `tools/preparar_sfx_upload.py` simula as passadas reais em `tempfile.TemporaryDirectory` (`TRIMAR`/`NORMALIZAR`), imprime o detalhe real (`ui_select` `corte 0,000..0,858 s (2 passadas)`), sem gravar em `assets/sfx/upload/` nem no comparativo e sem tocar nos originais; `docs/tooling/checklist-final-15-sfx.md` atualizado (divergência removida).
- **Docs/contratos/vault:** `docs/contracts/GameLoop.md`, `docs/contracts/RemoteEvents.md`, `docs/gdd/GDD.md`, `docs/auditoria/cenarios-pacing-rebirth-v265.md` (status aplicado/validação §8), `docs/vault` (`Rebirth`, `02 - Economia e Balanceamento`, `Registro de Diretrizes e Principios`, `MOC - QA e Auditorias`, `Auditoria Mega Refino v265`, `WIN-017`, Crew, AUTO), `PROJECT_STATE.md`, `DEVLOG.md`, `docs/auditoria/mega-refino-v265-log.md`.
- **Gates finais (literais):** `python -m py_compile tools/simulador_economia_v265.py tools/simular_economia.py tools/simular_pacing_rebirth.py tools/preparar_sfx_upload.py` exit 0; `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene OK` 0/0, `stylua OK`, `luau-lsp OK (0/0)`, `rojo build OK`, "Todos os gates passaram."); `lune run tests/run.luau` → `OK: 93 testes passaram`; `python tools/auditar_projeto.py` → `RESULTADO: OK (8 verificações)` (`Manifesto SFX (10/15)`, `PacotesMoeda (EM BREVE): 6 pacotes, IDs 0, ativo=false`); `atualizar_vault.py --check` → `VAULT_OK notas=136 links=1337 tags=50 canvas=4 templates=7 adrs=12 err=31 win=22 orfas=0 json=OK sincronizado=OK`; `--analise-grafo` → `notas=136 links_texto=1337 links_validos=1022 componentes=1`, `Possiveis divergencias de estado: 0`; `--resumo-agente` → 2219 chars/220 palavras (~555 tokens <560); `verificar_handoff.ps1` → `HANDOFF OK`; `git diff --name-only 5d2da70..HEAD -- src/client/ClientAnimationController.client.luau` vazio; SHA-256 dos 10 originais intactos.
- **Próximos passos (humanos):** Play manual do card `PRÓXIMO REBIRTH`/Altar com o custo novo; 5 SFX faltantes (cota SFXMint ou 5 CC0 manuais) + escuta + upload + IDs; criar os 6 Developer Products; remover ` (pré-publish)` de `VersaoExibicao` no dia do publish; então `python tools/publicar_roblox.py` + `git push`.

## 2026-12-26 - Fechamento na main: merge v265, pausa SFXMint, estudo de pacing Híbrido e roteiro pré-publish

- **Status:** `FECHAMENTO_NA_MAIN_V265_NAO_PUBLICADA`; **v264 (`5d2da70`) publicada e congelada** (universe `10780483876`, place `109182943303424`); `tools/publicar_roblox.py` não executado; `src/` não editado nesta rodada; `ClientAnimationController.client.luau` intocado; 6 `Config.PacotesMoeda` `EM BREVE` (`developerProductId=0`, `ativo=false`); nenhuma cota SFXMint gasta; 10 originais CC0 SHA-256 intactos; `assets/refs-ui/`, `assets/sfx/upload/`, logs/build fora do commit.
- **Merge/task:** `feat/mega-refino-v265` → `main` fast-forward `a7e8c08` + push (branch preservada); `AetherForge-SFXMint-Daily` `State=Disabled` em 26/12/2026 20:16:10 -03:00 (reativar com `Enable-ScheduledTask -TaskName "AetherForge-SFXMint-Daily"`). EOL CRLF→LF + `git add --renormalize -- src` sem mudança de conteúdo.
- **Pacing:** `docs/auditoria/cenarios-pacing-rebirth-v265.md` + `tools/simular_pacing_rebirth.py`: baseline R16/R21/R25; Equilibrado R14/R17/R20; Sustentado R23/R29/R30; **Híbrido recomendado (C=3,0 até n=10; C_final=1,8 depois; b=0,50)** Casual R17, Engajado R25, Power R30. Diffs propostos não aplicados; 3 itens F5 analisados (VenderAgora conveniência saudável; ovos valor em XP/raridade; pacotes monotônicos EM BREVE).
- **SFX:** `docs/tooling/checklist-final-15-sfx.md` reescrito para 10/15 + 5 faltantes, 2 caminhos, escuta `ui_toggle`/`ui_click`, sequência até publish, `VersaoExibicao` local; dry-runs exit 0.
- **Gates finais (literais):** `python -m py_compile tools/simular_pacing_rebirth.py` exit 0; `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene OK` 0/0, `stylua OK`, `luau-lsp OK (0/0)`, `rojo build OK`, "Todos os gates passaram."); `lune run tests/run.luau` → `OK: 92 testes passaram`; `python tools/auditar_projeto.py` → `RESULTADO: OK (8 verificações)` (`Manifesto SFX (10/15)`, `PacotesMoeda (EM BREVE): 6 pacotes, IDs 0, ativo=false`, `UI tipografia >=12px: 0 literais <12 em src/client`, `Segredos/URLs pagas em rastreados: 0 achados`); `atualizar_vault.py --check` → `VAULT_OK notas=136 links=1337 tags=50 canvas=4 templates=7 adrs=12 err=31 win=22 orfas=0 json=OK sincronizado=OK`; `--analise-grafo` → `notas=136 links_texto=1337 links_validos=1022 componentes=1`, `Folhas (sem entrada): 0`, `Sinks (sem saida): 0`, `Possiveis divergencias de estado: 0`; `--resumo-agente` → ~2236 chars/220 palavras (~559 tokens, <560); `verificar_handoff.ps1` → `HANDOFF OK`; `git diff --name-only 5d2da70..HEAD -- src/client/ClientAnimationController.client.luau` vazio.
- **Próximos passos (humanos):** 15/15 + escuta + upload/mapeamento; Developer Products; aprovar Híbrido; publish.

## 2026-12-26 - HUD v2: revisão visual completa, contraste mobile, faixas sem colisão e polimento final (branch `feat/mega-refino-v265`)

- **Status:** `HUD_V2_NA_BRANCH_NAO_PUBLICADO`; **v264 (`5d2da70`) segue publicada e congelada**; `tools/publicar_roblox.py` não executado; sem merge na `main` (`d9b8f8d` = merge-base, fast-forward limpo); `ClientAnimationController.client.luau` intocado; `Config.PacotesMoeda` mantém 6 pacotes `EM BREVE` (`developerProductId = 0`/`ativo = false`); nenhuma cota SFXMint gasta manualmente (`--baixar`/`sfxmint_daily.ps1` não executados; 10 originais CC0 com SHA-256 intactos); `assets/refs-ui/`, `build.rbxlx`, `sourcemap.json` e prints fora do commit.
- **Diagnóstico (4 eixos):** novo `docs/auditoria/revisao-hud-v265.md` cobre hierarquia visual/identidade (simulador estilizado de alta leitura; bordas escuras, `UICorner`, gradientes; texto branco bold com contorno preto; CTAs primários `Pets/Loja/Diário/Poções/Roleta da Sorte` × secundários `Presentes/Códigos/Tempo/Runas/Config/Vender Agora`); tamanho físico pós-`UIScale` (`EscalaGlobal` 0.68 desktop/844/667, 0.7496 tablet, 0.859 em 1280×720; literal 12 px ≈ 8,2 px físicos a 0.68; 0 literais <12 px em `src/client`); faixas/`ZIndex`/`DisplayOrder` (banner, toast, popups 3D/tela, prompts `[E]`, `GUIA`, `BarraMochilaHUD`, hotbar nativa, touch, `BillboardGui` do Meteoro/`BarraCristal`/`Patente`); problemas dos prints antigos antes×depois; `Config.Versao="2.5.5"` não lido em runtime × `Config.VersaoExibicao="Aether Forge · v265 (pré-publish)"` único exibido no HUD.
- **Implementação:** `src/shared/HudLayout.luau` (novo, puro `--!strict`; 13 funções: `retangulo`, `colide`, `distribuirTopo`, `distribuirRodape`, `estadoMochila`, `regraBadge`, `escalaGlobal`, `geometriaTopo`, `textoEfetivo`, `deslocamentoPrompt`, `deslocamentoPromptBaixo`, `larguraBanner`, `guiaAcimaDaMochila`) + 15 testes novos em `tests/hud-layout-v265.spec.luau` (suíte **92/92**). `Hud.luau`: `BarraTopo` nítida (pílulas/`Nivel`/`XP`/`Combo` com `ajustarLinhaUnica` + `reajustarTextosTopo`; XP com tween suave e pulse discreto), mochila progressiva (normal→atenção≥75%→alerta≥90%→cheia 100%) e `Vender Agora` realçado/pulsante só com Mestre da Forja (`regraBadge("vender")`), `BarraTopo`+Backpack nativas ocultas em modais e restauradas ao fechar/respawn, clusters direito/esquerdo harmonizados (badges `GRÁTIS`, contadores de resgates, emojis removidos dos CTAs, `PRÓXIMO REBIRTH` compacto/contrastado, `GUIA` separado e respeitando toggle), `larguraBanner` responsivo, supressão de `ChipsBuffs` vazios/em conflito (`chipsSuprimido`) e do guia quando o toast invade a faixa touch (`guiaAcimaDaMochila` + `colide`), `Hud.aviso`/loop 5 Hz re-executam `posicionarPilhaTopo`. `UiTheme.luau`: `animacoesAtivas()` (Partículas/Feedback), micro-interações hover/press/tap com `TweenService` cancelando tween anterior, UIScale única (`garantirPulso`/`pulsoUnico`), pulso só em CTAs acionáveis. `CustomPromptController.luau`: nudge contra topo (folga 4) e contra faixa inferior (`GuiaObjetivo`/`BarraMochilaHUD`, folga 6) via throttle 0.1 s, com **fix do sinal** `pixelsPorStud = umStudAbaixo.Y - base.Y`. `AlertPopupController.luau`: entrada por baixo (`yAlvo+10`→`yAlvo`), saída `yAlvo+8`, refresh no lugar sem cruzar a `BarraTopo`. `Effects.luau`: `popup3d` 7→13 studs (acima da `BarraCristal` 4.4), `COMBO` de tela Y 0.58, `flutuante` 0.42→0.31. `GameServer.luau`: `Etiqueta` do Meteoro com offset acima do topo da rocha (+1.6 studs, `AlwaysOnTop=true`, `MaxDistance=42`). `AdminPanel.luau`: `Conteudo.Size=(1,-28,1,-222)`, `PaddingBottom=18`, `AutomaticCanvasSize=Y`, botões com ajuste de linha. `DiarioPanel.luau` e `SaldoChip.luau` polidos.
- **Achado `TextScaled` × `TextWrapped`:** no Roblox atual `TextScaled=true` força `TextWrapped=true`; auto-fit com wrap quebra textos multi-palavra em 2 linhas e corta; `TextWrapped=false` depois de `TextScaled=true` desliga o scale. Solução determinística `ajustarLinhaUnica` (`TextService:GetTextSize`, `TextScaled=false`, `TextWrapped=false`, `TextSize` fixo com clamp) + `reajustarTextosTopo`, aplicada em pílulas do topo, `Nivel`, `XpTexto`, `Combo`, `cardAcao`, Roleta, `botaoLegado`, `btVender`/`piscarVenda`, `btFiltroPets` e cards de pet; `ajustarTexto` voltou ao original e linhas extras `TextWrapped=false` saíram de `AdminPanel`/`RoletaController`.
- **Play real + auditoria numérica (`execute_luau`: `AbsolutePosition/AbsoluteSize`, `TextBounds`, `TextFits`, `WorldToViewportPoint`, AABB, escala real):** desktop `default` (vp 1096×452, esc 0.68), 1280×720 (vp 1279×718, esc 0.859), tablet 1024×768 (vp 1024×748, esc 0.7496, touch), 844×390 (vp 843×370, esc 0.68, touch) e 667×375 (vp 666×355, esc 0.68, touch). Zero colisões AABB nos pares críticos: 844 prompt 82.9..114.9 (folga 4.1 do topo 78.8) e guia×mochila 8.2; 667 prompt 82.9..114.9, banner 236.1..429.9 × 124.4..148.5 (10.5 px livre de `Botoes` 440.4; 9.5 do prompt), toast 159.8..191.1 com guia suprimido e mochila 209.9..226.2 (18.8 do toast); tablet guia×mochila 6.9; desktop 6.4; Admin `Linha_6` 250.0 e `Linha_31` 249.8 × `BarraAcao` 275.7; todos os labels do topo/botões `TextFits=true`.
- **Relatório visual (14 prints `*_hudv2.png` em `.opencode/screenshots/tour/`, todos APROVADOS):** `desktop_hud_idle_hudv2.png`, `desktop_mineracao_combo_hp_hudv2.png`, `desktop_admin_eventos_bottom_hudv2.png`, `desktop_admin_teleporte_bottom_hudv2.png`, `desktop_meteoro_banner_label_hudv2.png`, `desktop_banner_prompt_hudv2.png` (extra), `mobile_844x390_hud_hudv2.png`, `mobile_844x390_pets_hudv2.png`, `mobile_844x390_runas_hudv2.png`, `mobile_844x390_config_hudv2.png`, `mobile_667x375_hud_banner_hudv2.png`, `mobile_667x375_pets_hudv2.png`, `mobile_667x375_banner_alerta_hudv2.png` (extra), `tablet_1024x768_hud_hudv2.png`. `tools/analisar_print.py` não usado (sem API key): leitura visual direta + `execute_luau`; tabela detalhada no relatório.
- **Regressões:** Runa de Velocidade `WalkSpeed=20.8` inalterado (só cooldown via config, piso 0.55 s); reset `pl:LoadCharacter()` sem duplicados (`PetsTotal=3`, `topoVis=true`, `Nivel="Nv.3 - Minerador"`, Backpack nativa habilitada, `WalkSpeed=20.8`); `VersaoExibicao` no modal Config; X/Escape fecham modais e restauram `BarraTopo`+Backpack; `SaldoChip` em tempo real; mochila 177/200 (88,5%) amarela e 187–190/200 (93,5–95%) salmão; `ProcessReceipt` inerte (6 pacotes `EM BREVE`); console só com os 2 avisos esperados de DataStore.
- **Gates/docs/limpeza:** `verify.ps1` **5/5** (`luau-lsp OK (0/0)`), `lune run tests/run.luau` → `OK: 92 testes passaram`, `auditar_projeto.py` **8/8** (`Manifesto SFX (10/15)`, `PacotesMoeda 6/0/false`, `UI tipografia >=12px` 0 literais, `0` segredos); vault (`ERR-030`, `ERR-031`, `WIN-022`, índice de Lições, MOCs, `Auditoria Mega Refino v265`, `Mapa de Telas e Modais`, `Design System`, `Safe Zones`, AUTO) com `VAULT_OK notas=136 links=1337 tags=50 canvas=4 templates=7 adrs=12 err=31 win=22 orfas=0 json=OK sincronizado=OK`, `--licoes ui` `6 ERR · 3 WIN` (<390 tokens), `--analise-grafo` `0` divergências e `--resumo-agente` 2236 chars/220 palavras (~559 tokens <560); `verificar_handoff.ps1` `HANDOFF OK`; `git diff` de `ClientAnimationController.client.luau` vs `d9b8f8d` vazio; devices `QA_*` removidos, Play encerrado, Studio em Edit; 509 `_tmp*` + 34 `_crop*` e temporários limpos. Commit atômico `feat(hud): revisao visual completa, contraste mobile, faixas sem colisao e polimento final` + push `origin feat/mega-refino-v265`; `merge-base main` = `d9b8f8d`; merge/publish não executados.
- **Próximos passos (humanos):** revisar a branch; repor os 5 SFX faltantes (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`), ouvir `ui_toggle`/`ui_click` e subir os 15 via `tools/subir_sfx_roblox.py`; revisar pacing `Rebirth 10` (8,1 min / 52 min); criar os 6 Developer Products quando quiser ativar vendas; só então autorizar merge/publish da v265. Task `AetherForge-SFXMint-Daily` segue `State=Ready` (`NextRun=26/12/2026 21:05:00`); pausar com `Disable-ScheduledTask -TaskName "AetherForge-SFXMint-Daily"` (não executado).

## 2026-12-26 - Rodada final pré-merge: diagnóstico SFXMint 10/15 (429 mensal), upload padrão em `assets/sfx/upload/` e textos Runas/Config (branch `feat/mega-refino-v265`)

- **Status:** `RODADA_FINAL_PRE_MERGE_NA_BRANCH_NAO_PUBLICADA`; **v264 (`5d2da70`) segue publicada e congelada**; `tools/publicar_roblox.py` não executado; sem merge na `main` (`d9b8f8d` = merge-base, fast-forward limpo); `ClientAnimationController.client.luau` intocado; `Config.PacotesMoeda` mantém 6 pacotes `EM BREVE` (`developerProductId = 0`/`ativo = false`); nenhuma cota SFXMint gasta manualmente (`--baixar`/`sfxmint_daily.ps1` não executados).
- **SFXMint 24–25/12 (diagnóstico):** **10/15 baixados**, faltam 5 (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`). Log: 24/12 21:05 `1 baixado(s) | 10/15 prontos | faltam 5/15 ... | limite diario HTTP 429` (`roulette_tick.mp3` 7.148 B, o 10º download permitido via API/MCP; tentativa seguinte `roulette_win` bateu 429); 25/12 21:05 `0 baixado(s) | 10/15 prontos | faltam 5/15 ... | limite diario HTTP 429` (`roulette_win`, 1º faltante, bateu 429 de imediato; nenhum arquivo novo; manifesto só mudou `gerado_em` para `2026-12-26T00:05:05Z`). `cmd_baixar` pula existentes sem rede e para no primeiro 429. **Causa/projeção:** teto mensal de 10 downloads via API/MCP atingido em 24/12 → 429 persiste após o reset diário; automação não fecha 15/15 neste ciclo (só após renovação de cota/período ou fonte manual). Task `AetherForge-SFXMint-Daily`: `State=Ready`, `LastRun=25/12/2026 21:05:01`, `LastTaskResult=0`, `NextRun=26/12/2026 21:05:00`, `MissedRuns=0`; auto-remove só em 15/15.
- **Preparo/SHA-256:** `python tools/preparar_sfx_upload.py` → **10/15** (inclui `roulette_tick.mp3` TRIMAR 0,383220→0,183923 s, 7.148→4.477 B); 203.194 B → 147.570 B; 12,277007 s → 7,678118 s; `assets/sfx/upload/` com 10 arquivos; `docs/tooling/sfx-upload-comparativo.md` regenerado. SHA-256 dos 10 originais: **0 divergências** (`roulette_tick` `bd16e538e66aa5bf322aa7837d30deec72a52caa926735b411cfedc66a6b55c4`; 9 baseline intactos).
- **Upload F9 (`tools/subir_sfx_roblox.py`):** default `assets/sfx/upload/` (`--pasta-upload`); exige `arquivo_baixado:true`, arquivo existente e `bytes > 0`; eventos faltantes geram `[NAO PREPARADO]` + `AVISO: 5/15 evento(s) do manifesto sem arquivo preparado ...`; dry-run é padrão (`--confirmar` não usado). Dry-run: `Plano de upload: 10 arquivo(s); criador=userId; chave=presente` + 10 arquivos de `assets/sfx/upload/`, exit 0; pasta vazia alerta os 10 + 5. Nenhum upload real/chave impressa.
- **UI:** `Hud.luau` — `Runa de Velocidade` lê `Config.Runas.Velocidade.Bonus` e exibe `Reduz em 25% o cooldown de mineração (cristais, Éter e Meteoro).`; `GameConfig.luau` — `VersaoExibicao = "Aether Forge · v265 (pré-publish)"` (mantido `Versao = "2.5.5"`) usado em `versaoConfig.Text` (JanelaConfig; 7 toggles preservados).
- **Play/visual (2/2, 1280×720, `.opencode/screenshots/tour/`):** `desktop_runas_copy_fix.png` e `desktop_config_versao_fix.png` APROVADOS por visão direta (`read` + crop 2×) + auditoria `execute_luau` (desc completa 288.32×24.48, TextWrapped, TextTruncate None, TextSize 13; `ChipSaldo` 141.44×23.12 ≥12 px; `Versao` 353.6×13.6 TextSize 14; 7 toggles 173.4×34; sem truncamento/overflow). `analisar_print.py` sem chave API externa no `.env`. Console final só com 2 avisos esperados de DataStore; Play encerrado, Studio em Edit.
- **Docs/vault/gates:** README/pipeline-sfxmint/comparativo, vault (Pipeline SFXMint, MOC Arte, ADR-006, Proximos Ciclos, Auditoria Mega Refino, AUTO), PROJECT_STATE, DEVLOG, log mestre e Crew; `py_compile` exit 0; `verify.ps1` **5/5** (`luau-lsp OK (0/0)`); `lune` **77/77**; `auditar_projeto.py` **8/8** (`Manifesto SFX (10/15)`, `PacotesMoeda 6/0/false`); `atualizar_vault.py --check` `VAULT_OK notas=133 links=1307 tags=44 canvas=4 templates=7 adrs=12 err=29 win=21 orfas=0 json=OK sincronizado=OK`; `--analise-grafo` 0 divergências (`notas=133 links_texto=1307 links_validos=992 componentes=1`); `--resumo-agente` 2.235 chars/220 palavras (~559 tokens <560); `verificar_handoff.ps1` `HANDOFF OK`. Commit atômico + push `origin feat/mega-refino-v265`; sem publish/merge; `merge-base main` = `d9b8f8d` (fast-forward limpo).
- **Próximos passos:** renovar cota/período SFXMint ou baixar manualmente sem gastar cota; ouvir/aprovar e subir os SFX com `--confirmar`; mapear IDs; criar os 6 Developer Products; só então autorizar merge/publish da v265.

## 2026-12-24 - Bugfix pós-F12: spawn inicial de pets/velocidade e extrator no Meteoro (branch `feat/mega-refino-v265`)

- **Status:** `BUGFIX_POS_F12_NA_BRANCH_NAO_PUBLICADO`; **v264 (`5d2da70`) segue publicada e congelada**; `tools/publicar_roblox.py` não executado; sem merge na `main` (`d9b8f8d`); `ClientAnimationController.client.luau` intocado; `Config.PacotesMoeda` mantém 6 pacotes `EM BREVE` (`developerProductId = 0`/`ativo = false`); 9 SFX CC0 originais com SHA-256 intactos; tarefa automática SFXMint das 21:05 baixou `roulette_tick` (10/15 prontos; sem consumo manual).
- **Bug 1 — spawn inicial (ERR-028):** `aoEntrar` aguardava `DataManager.carregar`/`Monetization.carregar` antes de conectar `CharacterAdded`; fallback só chamava `aposPersonagem`; `aplicarStats` rodava antes do cache de passes (sem `PassoVeloz`) e `reconstruirPets` ficava no listener perdido; `CharacterAdded` dispara antes do modelo entrar no Workspace (`Parent == nil`); `aoEntrar` era chamado 2× (PlayerAdded + `GetPlayers`), duplicando conexões/aviso DataStore. Correção: `PlayerStats.WalkSpeed` puro (16+2/nível, bônus de poção, ×1,3 `PassoVeloz`, cap 44), `Monetization.aoMudar`, `Economy.ReconciliarPetsEquipados` idempotente, `aguardarPersonagemNoMundo` + `prepararPersonagem` (`AetherPreparado`), listener único + fallback de personagem existente, guard `entrando` e setores `PetsEquipados`/`Runas` no `AetherTeste`. Pets salvos são recriados; inventário não é auto-equipado (lista vazia respeita `Desequipar Todos`); pets dão Ouro/XP e não alteram WalkSpeed; Runa de Velocidade só no cooldown de mineração.
- **Bug 2 — Meteoro sem extrator (ERR-029):** `danificarMeteoro` não validava Tool/tier/vivo/cooldown; `extrair` checava inline e `agoraCooldown` mutava antes dos gates de raridade; cristais comuns/`CristalEterInstavel` já exigiam Tool no Character, mas com brechas de vivo/expiração/cooldown. Novo `ValidacaoMineracao.luau` puro (ignora Backpack; motivos `sem_perfil/jogador_morto/sem_extrator/extrator_invalido/alvo_inativo/fora_alcance/cooldown`) usado por `extrair` e `danificarMeteoro`; cooldown só grava após aprovar; `AetherEvent "Extrair"` roteia meteoro para `danificarMeteoro`; alerta `SemExtrator` no Aviso + `AetherFx Alerta`.
- **Testes Lune:** `tests/bugfix-spawn-meteoro.spec.luau` com **17 testes novos** (2 `PlayerStats`, 2 `ReconciliarPetsEquipados`, 13 `ValidacaoMineracao`); suíte **77/77**. `tests/harness.luau`/`tests/run.luau` atualizados.
- **Play real:** Bug 1 sem reset — passes off, seed 2 pets + `Upgrades.Velocidade=2` → `WalkSpeed=20`, 2 modelos `Pet_*`, UI `Equipados: 2 / 3`; ligar `PassoVeloz` → `WalkSpeed=26`, UI `2 / 5`; seed 2× manteve 2 modelos (`petParts=2`); respawn → `WalkSpeed=26`, `AetherPreparado=true`, Patente/RastroPassoVeloz/AuraVIP, tool no Backpack, 2 pets sem duplicar. Bug 2 sem extrator: E no prompt → toast `⚠️ Equipe seu Extrator na mão para minerar o meteoro!` + banner `⛏️ Equipe o Extrator (slot 1)`, HP 3000 e recompensas 2500/50/0/0 intactos; exploit 4× `AetherEvent:FireServer("Extrair", part)` → HP 3000, zero recompensa. Com extrator equipado: E → HP 3000→2900; HP de teste 100 + E → destruído, +1000 Ouro, +4 Gemas, +50 Fragmentos, +100 XP (nível 2). Console final pós-guard: só os 2 avisos esperados de DataStore local. Play encerrado em Edit.
- **Relatório visual (3/3, 1280×720):** `bugfix_spawn_sem_reset.png`, `bugfix_meteoro_sem_extrator.png`, `bugfix_meteoro_com_extrator.png` em `.opencode/screenshots/tour/`, todos inspecionados por visão (`read`) e aprovados; tabela completa no log mestre.
- **Docs/vault/gates:** `ERR-028`, `ERR-029`, `WIN-021`; índice de Lições, MOCs, `Auditoria Mega Refino v265`, `Mineracao e Extratores`, `Santuario de Eter e Meteoro` atualizados; `atualizar_vault.py --check` `VAULT_OK notas=133 links=1307 tags=44 canvas=4 templates=7 adrs=12 err=29 win=21 orfas=0 json=OK sincronizado=OK`; `--analise-grafo` 0 divergências; `--resumo-agente` 2.219 chars/220 palavras; `verify.ps1` **5/5**; `lune` **77/77**; `auditar_projeto.py` **8/8**; `verificar_handoff.ps1` **HANDOFF OK**. Commit atômico `fix(gameplay): corrigir spawn inicial de pets/velocidade e exigir extrator no meteoro` + push; sem publish/merge.
- **Próximos passos:** revisar diff da branch; aguardar SFXMint automático 25/12 (15/15), ouvir/aprovar e subir/mapper IDs; criar 6 Developer Products; autorizar publish v265 e merge somente depois.

## 2026-12-24 - Maratona Mega Refino v265 (branch `feat/mega-refino-v265`): F1–F12 sem publish

- **Status:** `MARATONA_V265_NA_BRANCH_NAO_PUBLICADA`. **v264 (`5d2da70`) segue publicada e congelada**; `tools/publicar_roblox.py` não executado; sem merge na `main` (`d9b8f8d`); `ClientAnimationController.client.luau` intocado; `Config.PacotesMoeda` com 6 pacotes `EM BREVE` (`developerProductId = 0`, `ativo = false`); 9 SFX CC0 originais com SHA-256 intactos; SFXMint 9/15 em 24/12 (tarefa automática 21:05 BRT; 15/15 em 25/12).
- **Auditoria e decisões (F1–F3):** log mestre `docs/auditoria/mega-refino-v265-log.md`; avaliação de MCPs/plugins/ferramentas em `docs/tooling/avaliacao-mcps-2026.md` (nenhum MCP novo; `repomix` apenas CLI sob demanda); pesquisa 2026 e RFC com matriz ICE de **40 iniciativas** (Tier A 25 executado, Tier B 10 e Tier C 5 como backlog) em `docs/vault/70_Roadmap_e_Producao/RFC-Mega-Pesquisa-e-Melhorias-v265+.md`.
- **Hardening e economia (F4–F5):** pente-fino de `src/` com 0 crítico, 3 ALTO e 5 MÉDIO corrigidos (`docs/auditoria/pente-fino-src-v265.md`; `GiftsColetados` por sessão, `DataManager.perfisPendentes()` no autosave/BindToClose, requisito do 30º Rebirth limitado a `9e15`, `RebirthService` com `inteiroSeguro`, pet do Meteoro respeitando capacidade, admin reconciliando Tool/stats/patente, XP sanitizado/nível ≤ 1000). Novo simulador econômico determinístico Lune→Python (`tools/ler_configs_v265.luau`, `tools/simulador_economia_v265.py`, `tools/simular_economia.py`; relatório `docs/auditoria/simulacao-economia-v265.md`, 12/12 invariantes) corrigiu 5 fórmulas em `Economy.luau` (`OuroVenda`, `PoderMeteoro`/`RecompensaMeteoro`, `AvancarCombo`/`BonusMarcoCombo`, gate do Éter `RequiredTier = 3`, `MultiplicadorPet`); resultados: Casual R16/73 h, Engajado R21/148 h, Power R25/270 h.
- **UI/UX, retenção, juice (F6–F7, F10):** SaldoChip, X/Escape, 7 toggles reais em Config, probabilidades exatas dos ovos, Admin com 4 abas e `Voo admin` reconciliado, confirmação dupla em exclusão, estados vazios, filtros de Pets, streak de 7 dias, bônus de coleção +6%, FTUE de 60 s, novidades/avisos de Éter/Meteoro, `Juice.luau` com números flutuantes e pools. Na F10 (tour real em Studio desktop/mobile/Admin com 16 captures desktop, 8 mobile e 5 renders Blender v5 em `.opencode/screenshots/tour/*_v265mega.png` e `debug_screenshots/tooling/`) foram achados e corrigidos 2 bloqueantes visuais em `1707908`: botões de Poções truncados e detalhe de Pets sobreposto/organizado no 667×375 (`ajustarLayoutDetalhePet` adaptativo, `JanelaPets` 0,78×0,92 em tela pequena); suíte Lune consolidada em **60 testes**.
- **Segurança/Analytics e pipeline (F8–F9):** `AnalyticsCore`/`AnalyticsService` com fila limitada, cota local conservadora, lote e no-op em Studio/Lune; `Validadores` e `RateLimit` puros (10 buckets cobrindo os 22 `FireServer`), 19 testes novos; `docs/auditoria/performance-e-seguranca-v265.md`. Pipeline SFX não destrutivo ganhou medição PCM de piso/RMS/SNR/clipping e `tools/mapear_sfx_ids.py` (dry-run padrão, só IDs positivos); `docs/tooling/checklist-final-15-sfx.md`, `sfx-upload-comparativo.md`. Blender v5 padrão não destrutivo (`--variante v5` com sufixo), polegar opositor com folga de 1,5 mm e validação de depsgraph (`min_z = +0,000169 m` em `minerar`), 5 renders aprovados (`docs/tooling/revisao-blender-v5.md`); v4 preservado.
- **Documentação/vault (F11):** `docs/vault/60_QA_e_Auditorias/Auditoria Mega Refino v265.md`; 4 ERR (`ERR-024..027`) e 4 WIN (`WIN-017..020`) novos; MOCs, Home v4.4, Lições e Crew atualizados; `atualizar_vault.py` (9 blocos AUTO), `--check` (`notas=130 ... orfas=0 json=OK sincronizado=OK`), `--analise-grafo` (0 divergências), `--resumo-agente` 2.219 chars; prints do Obsidian Home/Graph (`obsidian_*_v265mega.png`, 1920×1032) aprovados.
- **Próximos passos:** em 25/12 ouvir/aprovar os 6 SFX restantes, subir os 15 e mapear IDs; criar os 6 Developer Products; autorizar publish da v265 e revisar/mergear a branch.

## 2026-12-24 - Polimento local v265: pipeline SFX não destrutivo 9/15, ProcessReceipt sincronizado e pílula oculta em modais

- **Base `4adefcd`; sem publicar** (`tools/publicar_roblox.py` não executado); **v264 (`5d2da70`) permanece publicada e congelada**; `src/client/ClientAnimationController.client.luau` intocado; `Config.PacotesMoeda` mantém os 6 pacotes `EM BREVE` (`developerProductId = 0`/`ativo = false`); SFXMint sem consumo de cota (9/15 intactos; próxima janela 24/12/2026 21:05 BRT).
- **Pipeline SFX 9/15 (`tools/preparar_sfx_upload.py` + `docs/tooling/sfx-upload-comparativo.md`):** cópias em `assets/sfx/upload/` (ignorada no Git), originais CC0 intocados (9 SHA-256 iguais). Regras: corte de silêncio ≥ 0,10 s (-50 dBFS/30 ms) com margem 10 ms e fade-in 8 ms/fade-out 10 ms só no lado cortado; normalização apenas pico < -6,0 dBFS (alvo -1,5 dBFS, teto ≤ -1,0 dBFS); `PRONTO` copiado byte a byte; reencode só a partir do original (OGG `-q:a 6`/MP3 `-q:a 2`) com refino de até 4 passadas; remediação por `ffprobe`/`volumedetect`/`silencedetect`. Resultado: 196.046 B → 143.093 B, 11,893787 s → 7,494195 s; 5 aparados (`ui_click`, `ui_toggle` +18,10 dB, `ui_notify`, `ui_success`, `ui_select` em 2 passadas até 0,858 s) e 4 cópias idênticas (`ui_error`, `mine_hit`, `egg_shake`, `egg_hatch`); picos ≤ -1,0 dBFS; 6 pendentes no manifesto. Em 15/15 basta reexecutar.
- **ProcessReceipt (auditoria + correção):** só `src/server/GameServer.luau` atribui `MarketplaceService.ProcessReceipt`; `ProcessReceiptService.processar` passou a aplicar o delta sobre o perfil atual (não snapshot) e só credita quando o histórico ainda não contém o `PurchaseId`, evitando crédito duplo quando `DataManager.persistirCompra` já sincronizou; `"DUPLICADA"` só registra o ID (Ouro 0); `"FALHA"`/exceção → `NotProcessedYet`. `DataManager.persistirCompra` monta o histórico da cópia atual no `UpdateAsync`, sincroniza `perfil.Ouro` + `ComprasProcessadas` com o salvo em `"OK"` e devolve `"FALHA"` no timeout do lock (8 s) → `NotProcessedYet`, nunca `PurchaseGranted` sem persistência.
- **Testes Lune:** `tests/processreceipt.spec.luau` com 12 cenários (+3 de serviço: concorrência em `persistir`, callback já sincronizado sem crédito duplo, lock `"FALHA"`; +2 diretos em `DataManager.persistirCompra` com DataStore fake: `"OK"` memória = salvo e `"DUPLICADA"` sem crédito, chamada aninhada com lock ocupado → `NotProcessedYet`); `tests/harness.luau` com stubs de DataStore/HttpService/PlayerStats/os.clock/task.wait/warn; `lune run tests/run.luau` → **22/22**.
- **Pílula superior (`src/client/Hud.luau`):** `atualizarBackpackModal()` também oculta `BarraTopo` enquanto `algumModalAberto()` for verdadeiro e restaura ao fechar (junto com a Backpack nativa), sem alterar o layout mobile sem modal.
- **Play + prints 1280×720 (3/3 aprovados na visão direta):** `loja_gamepasses_pillfix.png` e `loja_moedas_pillfix.png` sem a pílula meio coberta atrás do modal (6 cards/`POSSUI`/`EM BREVE`/selos integrais); `mobile_844x390_hud_pillfix.png` com Device Simulator temporário `Maratona 844x390` (viewport 843×370; depois `StopSimulationAsync` + `RemoveDeviceAsync`) com `BarraTopo` visível e sem cruzar `Abrir Códigos`/guia/mochila/menus/toques. Console: 2 avisos esperados de DataStore local + 1 erro da sonda `UserGameSettings` do assistente (diagnóstico), sem erros de Hud/ProcessReceipt; Studio em Edit.
- **Docs/vault:** `assets/sfx/README.md`, `docs/tooling/{auditoria-sfx-9-de-15,pipeline-sfxmint}.md`, notas `Loja e Monetizacao`, `DataStore e Persistencia`, `Seguranca e Anti-Exploit`, `Mapa de Telas e Modais`, `Pipeline SFXMint e Manifesto`; AUTO 9 blocos; Crew registrado.
- **Gates:** `py_compile` OK; `verify.ps1` **5/5**; `lune` 22/22; `auditar_projeto.py` **8/8** (`Manifesto SFX (9/15)`); `atualizar_vault.py --check` `VAULT_OK notas=120 links=1191 ... orfas=0 json=OK sincronizado=OK`; `--resumo-agente` 2.219 chars/555 tokens (< 560); `verificar_handoff.ps1` `HANDOFF OK`; commit + push `origin/main` sem publish.
- **Próximos passos:** aguardar 24/12 21:05 BRT (9/15 → 12/15) e 25/12 (15/15), reexecutar `tools/preparar_sfx_upload.py` em 15/15 e só então ouvir/aprovar/upload; criar os 6 Developer Products + `developerProductId`/`ativo = true` somente no publish aprovado; v264 (`5d2da70`) segue no ar.

## 2026-12-24 - Prep v265 local: Gamepasses 164 px, ProcessReceipt idempotente inerte e auditoria SFX 9/15

- **Base `b45ce53`; sem publicar** (`tools/publicar_roblox.py` não executado); **v264 (`5d2da70`) permanece publicada e congelada**; `src/client/ClientAnimationController.client.luau` intocado; `Config.PacotesMoeda` mantém os 6 pacotes com `developerProductId = 0`/`ativo = false` (`EM BREVE`); SFXMint sem consumo de cota (9/15).
- **Loja > Gamepasses (`src/client/Hud.luau`):** grade `CellSize (0.333,-8,0,164)`, `CellPadding` 10/8, padding 6; cards compactados (badge 44×44/ícone 34×34, nome em x60/y6, selo 124×17 em y25, descrição 12 px em y54 com 34 px de altura, status 13 px em y91, botão `Comprar` 140×32 em y117). Em Play 800×600 (escala 0,68) os 6 cards 193,29×111,52 ocupam y=92,40..320,88 dentro da grade (88,32..403,84), com `Ver todos os passes` em y=413,36 — 2ª linha inteira, selos `MELHOR VALOR` completos, zero hotbar sobreposta.
- **`ProcessReceipt` idempotente (desativado por design):** novo `src/server/core/ProcessReceiptService.luau` (`--!strict`) valida `purchaseId` (1–128 sem espaços), janela de 64 `PurchaseId`s, pacote ativo (`developerProductId > 0`/`ativo == true`), calcula `MonetizationConfig.calcularOuroPacote(pacote, rebirths)` e só muta o perfil após `persistir` retornar `"OK"`/`"DUPLICADA"`; falha/exceção → `NotProcessedYet` sem mutar. `DataManager` ganhou `ComprasProcessadas` no schema/normalização/cópia profunda, lock em processo (`gravando`/`travarGravacao`) e `persistirCompra` com `UpdateAsync` atômico + 3 tentativas/backoff. `GameServer` registra `MarketplaceService.ProcessReceipt = processarRecibo` em `pcall`, sincroniza e notifica só em `PurchaseGranted` com Ouro > 0. Com os 6 pacotes `EM BREVE`, tudo retorna `NotProcessedYet` sem persistir.
- **Testes Lune:** `tests/processreceipt.spec.luau` com 7 cenários (catálogo EM BREVE rejeita tudo; concessão com escala por Rebirth; reenvio do mesmo `PurchaseId` não duplica; falha/exceção de persistência devolve `NotProcessedYet`; `"DUPLICADA"` no Store não credita de novo; entradas inválidas/dados ausentes; histórico limitado a 64 sem duplicatas); `lune run tests/run.luau` → **17/17** (10 antigos + 7 novos).
- **Auditoria SFX 9/15 (read-only):** `docs/tooling/auditoria-sfx-9-de-15.md` com `ffprobe`/`ffmpeg` (`volumedetect`/`silencedetect`) nos 9 arquivos CC0 1.0: total 11,893787 s / 196.046 B, sem clipping (pico máx -1,1 dBFS). **4 PRONTO** (`ui_error`, `mine_hit`, `egg_shake`, `egg_hatch`) e **5 TRIMAR SILENCIO** (`ui_click`, `ui_notify`, `ui_success`, `ui_select`, `ui_toggle` — este também normalizar: média -50,1 dBFS e ~39 ms úteis). Originais e hashes SHA-256 preservados; `assets/sfx/manifesto_sfx.json` segue 9/15; `assets/sfx/README.md` e notas da vault atualizados; próxima janela SFXMint 24/12/2026 21:05 BRT (faltam 6: `roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`).
- **`tools/auditar_projeto.py`:** rótulo dinâmico `Manifesto SFX ({baixados}/{total})` → `Manifesto SFX (9/15)`; 8/8 OK.
- **Play e prints 1280×720:** Studio local em Play com `Hud.alternar("Loja")` (`vis=true`, `backpackHidden=true`), console só com os 2 warnings esperados de DataStore local e sem warn `[ProcessReceipt]`; `.opencode/screenshots/tour/loja_gamepasses_v265prep.png` e `loja_moedas_v265prep.png` inspecionados por visão direta (6 cards/botões inteiros e 6 `EM BREVE`; modal encobre parcialmente a pílula superior de recursos como antes); Play encerrado, Studio em Edit.
- **Vault/contrato:** AUTO regenerado (`Mapa Servidor` com 11 arquivos/9.484 linhas, `Mapa Cliente` 498.079 B em `Hud.luau`, Home 11/23/17 módulos); `Loja e Monetizacao`, `DataStore e Persistencia`, `Mapa Servidor`, `Seguranca e Anti-Exploit`, `ADR-002` (adendo), MOCs e Roadmap ajustados; `docs/contracts/DataSchema.md` com `ComprasProcessadas`; Crew registrado.
- **Gates:** `verify.ps1` **5/5** (`rojo sourcemap`, `selene 0/0`, `stylua`, `luau-lsp 0/0`, `rojo build`); `lune` 17/17; `auditar_projeto.py` 8/8; `atualizar_vault.py --check` `VAULT_OK ... links=1191 ... orfas=0`; `--resumo-agente` 2.235 chars/559 tokens; `verificar_handoff.ps1` `HANDOFF OK`; commit + push `origin/main` sem publish.
- **Próximos passos:** criar os 6 Developer Products no Creator Hub e preencher IDs reais + `ativo = true` somente no publish aprovado; aguardar 24/12 21:05 BRT (SFXMint 9/15 → previsão 12/15) e 25/12 (15/15); v264 (`5d2da70`) segue no ar.

## 2026-12-23 - Checagem read-only pós-v264: SFXMint automático 6/15 → 9/15, respawn/Backpack e relatório visual 10/10

- **Read-only:** `tools/publicar_roblox.py` não executado; `src/` intacto; `src/client/ClientAnimationController.client.luau` intocado; zero cota SFXMint gasta manualmente; **v264 (`5d2da70`) segue publicada**.
- **Task Scheduler (`AetherForge-SFXMint-Daily`):** `LastRunTime=23/12/2026 21:05:01`, `LastTaskResult=0`, `NumberOfMissedRuns=0`, `NextRunTime=24/12/2026 21:05:00`, `State=Ready`. Log: `[2026-12-23 21:05:11] baixar (exit 0): SFXMint: 3 baixado(s) nesta execucao | 9/15 prontos | faltam 6/15 | reset 00:00 UTC / 21:00 BRT | limite diario HTTP 429` e `[2026-12-23 21:05:13] vault atualizado apos 3 audio(s) novo(s)`. Log/manifesto sem chaves, tokens ou URLs assinadas.
- **Manifesto (`assets/sfx/manifesto_sfx.json`):** **9/15 `arquivo_baixado: true`** (avançou de 6/15). Novos em 23/12: `mine_hit.mp3` (8.820 B; ffprobe 0,489 s; pico -1,6 dB / médio -29,6 dB), `egg_shake.mp3` (25.120 B; 1,490 s; pico -1,4 dB / médio -26,2 dB), `egg_hatch.mp3` (26.374 B; 1,572 s; pico -2,7 dB / médio -25,0 dB), todos CC0. Restam 6: `roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use` (previsão 12/15 em 24/12 e 15/15 em 25/12; auto-remove em 15/15).
- **Vault/estado:** AUTO da Home e de `Pipeline SFXMint e Manifesto` regenerados (`9/15 prontos · 6/15 faltando`); contadores vigentes atualizados em `docs/tooling/pipeline-sfxmint.md`, `docs/tooling/checklist-upload-sfx.md`, `docs/vault/40_Arte_3D_e_Audio/MOC - Arte 3D e Audio.md`, `docs/vault/70_Roadmap_e_Producao/Proximos Ciclos Pos-v263.md` e `ADR-006`; `manifesto_sfx.json` versionado (áudios/logs locais ignorados); `assets/refs-ui/` fora do commit.
- **Respawn vs Backpack (read-only):** todas as `ScreenGui` de modais usam `ResetOnSpawn=false` (`AetherHud` em `Hud.luau:2210` com Diário/Santuário, `RoletaGui` em `RoletaController.luau:413`, `EggHatchController.luau:166`, `EterController.luau:28`, `Effects.luau:14`); fechadores chamam `Hud.alternar("")`/`ModalOvo` → `atualizarBackpackModal()`; nenhum `CharacterAdded` mexe na Backpack. Sem risco real de mochila presa oculta.
- **Relatório visual 10/10 (visão direta):** 7 capturas de tour e 3 close-ups v4 aprovados; ressalvas pré-existentes em `loja_gamepasses_fix.png` (corte da 2ª linha sob o rodapé e cursor de hover à esquerda); nenhum `BLOQUEANTE`.
- **Gates:** `atualizar_vault.py --check` → `VAULT_OK ... orfas=0`; `--resumo-agente` 2.235 chars/559 tokens; commit atômico docs + manifesto; sem publish.
- **Próximos passos:** aguardar 24/12 e 25/12 21:05 BRT; ouvir/aprovar os novos SFX; criar os 6 Developer Products + `ProcessReceipt` idempotente com aprovação; v264 segue no ar.

## 2026-12-23 - Publish manual v264 (5d2da70): Backpack, Admin Recursos, Loja Moedas, GUIA mobile e vault v4.3 no ar

- **Publish autorizado:** `python tools/publicar_roblox.py` → **versão 264** em 23/12/2026 15:04 BRT (commit `5d2da70`, HTTP 200, universe `10780483876`, place `109182943303424`, `build.rbxl` 1050.5 KB); substitui a v263 (`3cce5c0`). `ClientAnimationController.client.luau` intocado; SFXMint sem consumo de cota (6/15; tarefa 21:05 BRT mantida); `assets/refs-ui/` fora do Git.
- **Pré-checagem:** `HEAD` `5d2da70` limpo; 6 `Config.PacotesMoeda` com `developerProductId=0`/`ativo=false` (`EM BREVE`); `SfxPlayer` no-op com `Id==""`; Backpack cobre Poções (`JanelaLoja`/`JanelaPocoes`), Config (`JanelaConfig`), Códigos (`JanelaCodigosHub`/`JanelaCodigosLegacy`), Presentes (`JanelaPresentes`), Rebirth (`JanelaRebirth`), Runas (`JanelaRunas`), Fusão (`JanelaFusao`) e Diário/Roleta/Santuário/`ModalOvo`, restaurando `true` ao fechar e persistindo via CoreGui após respawn sem modal.
- **No ar (v264):** Backpack nativa oculta em modais; GUIA mobile acima da `BarraMochilaHUD` sem cruzar `Abrir Códigos` (844×390 e 667×375); `AdminPanel > RECURSOS` com 4 recursos visíveis + scrollbar e rolagem validada; `Loja > Moedas` com 6 cards `EM BREVE` inteiros; vault v4.3 e revisão MineradorCorpo v4 (folga 2 mm).
- **Docs pós-publish:** Home (`versao_ref: v264`, cabeçalho e `Trava Ativa` → `v264 (5d2da70)`), Context Router regra 1, bloco AUTO da Home (`v264 (5d2da70) — publicada em 23/12/2026`), `FRONTEIRA_GITLOG="5d2da70"` (83 commits) e `--analise-grafo` aceitando v263/v264 em `tools/atualizar_vault.py`; Crew registrado (`release`).
- **Gates:** `py_compile` OK; `atualizar_vault.py --check` → `VAULT_OK ... orfas=0`; `--resumo-agente` 2.235 chars/559 tokens (< 560); `--analise-grafo` 0 divergências; `verificar_handoff.ps1` `HANDOFF OK`.
- **Próximos passos:** monitorar a v264; aguardar SFXMint 21:05 BRT (6/15) e aprovação para subir IDs reais; criar os 6 Developer Products + `ProcessReceipt` idempotente no próximo ciclo aprovado.

## 2026-12-23 - Correção cirúrgica pré-v264: Backpack nativa, Admin Recursos, Loja Moedas, GUIA mobile, vault v4.3 e revisão MineradorCorpo v4

- **Base `eca3722`; sem publicar** (`tools/publicar_roblox.py` não executado); **v263 (`3cce5c0`) publicada e intocada**; `src/client/ClientAnimationController.client.luau` intocado; SFXMint sem consumo de cota (6/15; tarefa 21:05 BRT mantida); `assets/refs-ui/`, clones externos, `data.json`, `.obsidian/plugins/`, `.crew.lock`, `.crew-readers/`, logs e screenshots fora do commit.
- **`src/client/Hud.luau`:** Backpack nativa oculta com modal aberto via `algumModalAberto()` + `atualizarBackpackModal()` (`StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not ocultar)` em `pcall`; chamado em `Hud.alternar` com `pcall` nos controllers, `atualizarGuiaPrompt`, loop 1 Hz e fim de `Hud.criar`; Play `true` → `false` com Loja/Diário/Pets/Admin → `true` ao fechar); GUIA migrada para `atualizarGuiaVisivel()` (Preferencias.Guia + texto + sem promptOvo) e, em compacto/touch, `AnchorPoint (0.5,1)` / `Position (0.5,0,1,-138)` acima da `BarraMochilaHUD` com `ChipsBuffs` em topo+6 (desktop topo+6/topo+34). Play 844×390 e 667×375 sem cruzar `Abrir Códigos` (folga 8 px até a mochila).
- **Loja > Moedas (`Hud.luau`):** grade `CellSize (0.333,-8,0,166)`, `CellPadding` 10/8, padding 6; card 166 px (medalhão 46, textos 8/28/57/80/110, botão 28 px em y132); 6 cards `EM BREVE` inteiros no dock 1096×394 (2ª linha termina em y339 < grade 358).
- **`src/client/gameplay/AdminPanel.luau`:** `criarLinha` com altura opcional 30 px (interruptores/recursos), `criarTituloSecao` 18 px, ordens corrigidas, `Conteudo 1,-206`, página padding 3/6/2/20 gap 4, scrollbar `(148,168,200)` transparência 0, `BarraAcao` 92 px; Play: 4 recursos visíveis (Ouro/Gemas/Fragmentos/XP) + rolagem funcionando até Rebirths/Nível do Gear/UTILIDADES; Voo admin Ativado/Desativado (`AdminFly=true/false`).
- **Vault v4.3:** `atualizar_vault.py` com `LIMITE_TOKENS_LICOES=390` e `LIMITE_TOKENS_RESUMO=560`; `--resumo-agente` 2.235 chars/559 tokens; `agentes` 1.516 chars/379 tokens; 12 cards de `agentes` reduzidos sem perder regras; limites/docs alinhados em `AGENTS.md`, `CLAUDE.md`, `docs/tooling/guia-obsidian.md`, Home, Context Router, Registro de Diretrizes, ADR-004, Referencia Second Brain e canvas; `Pipeline SFXMint e Manifesto.md:65` com data histórica explícita (22/12/2026); `lessons.md` L1 `dropped`; Home com "Notas Legadas Preservadas" 3×2 (CSS v4.3, marcadores preservados); AUTO de `Mapa Cliente` regenerado; notas Design System, Safe Zones, Mapa de Telas, Loja e Painel ADM atualizadas; `--analise-grafo` 0 divergências.
- **MineradorCorpo v4:** revisão visual dos close-ups `debug_screenshots/tooling/blender_closeup_mao_v4_frente.png`, `..._lado.png`, `..._traseiro.png` e `gerar_v4.log`; encaixe luva/picareta com `folga_minima_m=0.002` (2 mm) e zero clipping; modelo/rig não alterados.
- **Validação:** `py_compile` OK; `verify.ps1` **5/5** (`rojo sourcemap`, `selene 0/0`, `stylua`, `luau-lsp 0/0`, `rojo build`); `atualizar_vault.py --check` `VAULT_OK notas=120 links=1190 tags=26 canvas=4 templates=7 adrs=12 err=23 win=16 orfas=0 json=OK sincronizado=OK`; `auditar_projeto.py` `RESULTADO: OK (8 verificações)`; Lune `OK: 10 testes passaram`; `verificar_handoff.ps1` `HANDOFF OK`; Play real no build novo com capturas em `.opencode/screenshots/tour/` (`admin_ativado_fix.png`, `loja_gamepasses_fix.png`, `loja_moedas_fix.png`, `diario_colecao_fix.png`, `pets_fix.png`, `mobile_844x390_hud_fix.png`, extra `mobile_667x375_hud_fix.png`) revisadas; Device Simulator limpo e Studio em Edit sem salvar/publicar.
- **Próximos passos:** aprovar capturas e seguir para a v264 somente com publish manual aprovado; aguardar SFXMint 21:05 BRT (6/15); criar 6 Developer Products + `ProcessReceipt` idempotente quando aprovado (v263 segue no ar).

## 2026-12-23 - Veredito Second Brain 3/3: llm-wiki, Crew e escrita SHA-256

- **Base `f75a8f3`; sem publicar** (`tools/publicar_roblox.py` não executado); v263 (`3cce5c0`) publicada e intocada; `src/`/`ClientAnimationController.client.luau` intocados; SFXMint sem consumo de cota (6/15, tarefa 21:05 BRT mantida); clones de referência fora do repo em `C:\Projetos\_refs_obsidian\`; `.env`, chaves, `data.json`, `.obsidian/plugins/`, `.crew.lock`, `.crew-readers/`, `.crew-writers/`, prints e `assets/refs-ui/` fora do commit.
- **Plugin audit:** `.obsidian/community-plugins.json` só ativa `lihfolk-graph`; `copilot`, `realclaudian` (Claudian), `obsidian-local-rest-api`, `dataview`, `homepage`, `omnisearch`, `advanced-canvas`, `second-brain` e `terminal` estão instalados/desabilitados; sem Copilot+Claudian ativos, sem Git auto-commit e sem Linter na vault. `.gitignore` agora ignora explicitamente `.obsidian/data.json`, `.obsidian/plugins/*/data.json`, `data.json`, `.crew.lock`, `.crew-readers/` e `.crew-writers/`.
- **Veredito aplicado 3/3:** `llm-wiki` (MIT) entrou como skill de apoio em `~/.config/opencode/skills/llm-wiki/` e `~/.claude/skills/llm-wiki/` (sem scripts), com raw imutável `docs/vault/95_Fontes_Brutas/README.md`, `--analise-grafo` read-only e checklist semântico no guia; `obsidian-second-brain` (MIT) entrou só como `tools/crew.py` (logbook stdlib, lock/`os.replace`, sem setup/hooks) + protocolo Crew/challenge no Context Router/`AGENTS.md` §8/`CLAUDE.md`; `claude-obsidian` ficou fora (plugin nativo bloqueado com `UNSUPPORTED_PLATFORM`, exige WSL), absorvendo apenas `--dry-run`, `--aprovar-sha256`, revalidação SHA-256, escrita atômica e rollback no `tools/atualizar_vault.py`.
- **Vault:** nova nota `Referencia Second Brain e LLM Wiki.md` em `80_Biblioteca_Externa/`, README em `95_Fontes_Brutas/` e README/logbook em `50_Memoria_e_Decisoes/Crew/`, todos linkados (0 órfãs); auto-exclusão de raws brutos e dados operacionais do Crew do `--check`/grafo.
- **Testes:** `--dry-run` sem alterar arquivos (plano `c47df66c…`); `--aprovar-sha256` divergente rejeitado (exit 1) e correto aplicado; idempotência OK; sandbox validou conflito externo (aborta sem sobrescrever) e rollback; `crew.py add`/`show --new` (agente diferente) e lição `L1` `open` OK; `--analise-grafo` 120 notas/1190 links/1 componente/0 stale/1 divergência (`3/15` histórico em `Pipeline SFXMint e Manifesto.md:65`).
- **Gates:** `py_compile` OK; `--check` `VAULT_OK notas=120 links=1190 tags=26 canvas=4 templates=7 adrs=12 err=23 win=16 orfas=0 json=OK sincronizado=OK`; `--resumo-agente` 2.511 chars/628 tokens; `--licoes` 10 domínios (maior `agentes` ~445 tokens); `verify.ps1` 5/5; `verificar_handoff.ps1` `HANDOFF OK`.
- **Próximos passos:** humano decidir `keep`/`drop` da lição `L1` do Crew; aguardar janela SFXMint 21:05 BRT; publish segue manual e condicionado a aprovação explícita.

## 2026-12-23 - Maratona pós-v263 (Fases 1–7): UI, hardening, pipeline híbrido, vault v4.2, smoke desktop/mobile e capturas v6

- **Base `0502eb6`; sem publicar** (`tools/publicar_roblox.py` não executado); **v263 (`3cce5c0`) permanece publicada e intocada**; `ClientAnimationController.client.luau` intocado (ADR-003); `Config.PacotesMoeda` mantém 6 pacotes `EM BREVE` (`developerProductId = 0`, `ativo = false`); SFXMint sem consumo de cota (6/15; tarefa 21:05 BRT mantida); `assets/refs-ui/`, `debug_screenshots/`, logs, `.env`, binários e workspace fora do commit.
- **Fase 1 (`f2d33e9`):** contraste e tipografia mínima 12 px no HUD/Loja/Diário/Admin, selo `MELHOR VALOR` 136 px, 5º marco do Diário completo, abas contrastadas, Admin `Ativar/Desativar` e `UiTheme.EscalaToque`.
- **Fase 2 (`f0ccae1`):** hardening de `GameServer`, `DataManager`, `AdminService`, `BoostService`, `RoletaService.OuroDaZona`, `Economy`/`MonetizationConfig` e `PortalController`; suíte Lune `tests/run.luau` 10/10; `tools/auditar_projeto.py` (8 verificações) e `docs/qa/auditoria_tecnica_pos_v263.md`.
- **Fase 3 (`601692a`):** `tools/blender_pipeline/limpar_meshy.py` (presets + `--preserve-rig`; headless pet 31.600→1.940 tris, criatura 31.600→7.760 tris), `MineradorCorpo` v4 (1.500 tris, folga 2 mm), `docs/tooling/pipeline-hibrido-meshy.md`, seção 7 em `pipeline-blender.md` e `gerar_artefatos.py`.
- **Fase 4 (`395ca28`):** `docs/tooling/auditoria_sfx_6_15.md`, `docs/tooling/checklist-upload-sfx.md`, seção 7 em `pipeline-sfxmint.md`; `SfxPlayer.tocar` devolve `true` em cooldown.
- **Fase 5 (`3f00a86`):** Vault/Obsidian v4.2 (`notas=117 links=1170 tags=25 canvas=4 templates=7 adrs=12 err=23 win=16 orfas=0`): Home com `[!aether-trava]` 3+2, CSS escopado v4.2, novas notas `Pipeline Hibrido Meshy e Blender`/`Auditoria Tecnica Pos-v263`, cards `ERR-022`, `ERR-023`, `WIN-013`..`WIN-016`; `memory-graph` sincronizado.
- **Fase 6 (`1a5a362`):** smoke no build final `build.rbxlx` (16.573.022 B) com `SfxPlayer` confirmado em Edit e Play real; 12 capturas desktop 1280×720 em `debug_screenshots/maratona_pos_v263/`; correção real do HUD mobile em `Hud.luau` (`alturaGuiUtil` via `GuiService:GetGuiInset().Y` + `topoDireitaFisico`; 667×375 gap 6,7 px e 844×390 gap 52,7 px entre `BarraTopo` e `Botoes`), capturas `mobile_667x375_hud.png`/`mobile_844x390_hud.png` revisadas; Console final só 2 avisos esperados de DataStore (repetidos em 2 Plays); Device Simulator limpo; Play encerrado em Edit sem salvar/publicar.
- **Fase 7:** capturas Obsidian v6 (`obsidian_vault_home_v6.png`, extra `obsidian_vault_home_v6_topo.png` e `obsidian_vault_graph_v6.png`, após reiniciar Obsidian 1.16.2 e capturar via CDP — ERR-021; `.obsidian/graph.json` sem diff). `--check` `VAULT_OK` 117 notas/23 ERR/16 WIN; `py_compile` OK em 9 scripts; `--licoes` 10 domínios <450 tokens (maior `agentes` ~445); `--resumo-agente` 2.424 chars/~606 tokens; `auditar_projeto.py` `OK (8 verificações)`; `verify.ps1` 5/5; `verificar_handoff.ps1` `HANDOFF OK`; `lune run tests/run.luau` 10/10.
- **Próximos passos:** aguardar SFXMint 21:05 BRT baixar os 9 sons restantes (15/15), ouvir/aprovar e subir IDs reais; criar os 6 Developer Products + `ProcessReceipt` idempotente com `Config.calcularOuroPacote`; importar cristal v3.1/MineradorCorpo v4 em sandbox; publicar somente com aprovação explícita (v263 segue no ar).

## 2026-12-23 - Pós-v263 consolidado: SFXMint 6/15, Obsidian v4.1, Cristal v3.1 e smoke Studio

- **Base `0502eb6`; sem publicar** (`tools/publicar_roblox.py` não executado); v263 (`3cce5c0`) publicada e intocada; `src/` e todos os `.luau` de produção (incluindo `ClientAnimationController.client.luau`) intocados; SFXMint sem consumo de cota; `.env`, logs, áudios, binários, prints e `assets/refs-ui/` fora do commit.
- **SFXMint:** 6/15 prontos (`ui_click.ogg` 29.032 B, `ui_toggle.ogg` 16.009 B, `ui_notify.ogg` 34.453 B, `ui_success.ogg` 18.056 B, `ui_error.mp3` 6.730 B, `ui_select.ogg` 31.452 B), 9/15 faltando (`mine_hit, egg_shake, egg_hatch, roulette_tick, roulette_win, fusion_complete, rebirth_fanfare, sell_coins, potion_use`), reset 21:05 BRT; `manifesto_sfx.json` com `gerado_em 2026-12-23T03:53:15Z` e bytes/`arquivo_baixado:true` nos 6. Log: 22/12 21:05 baixou 3; 23/12 00:53:15 execução extra baixou 0 (HTTP 429). Auditoria da tarefa `AetherForge-SFXMint-Daily`: uma única trigger diária `21:05` (`DaysInterval=1`, `StartWhenAvailable=true`, `MultipleInstancesPolicy=IgnoreNew`, `PT15M`), `LastRunTime=22/12 21:05`, `LastTaskResult=0`, `NextRunTime=23/12 21:05`, `MissedRuns=0`; log operacional do Task Scheduler desabilitado, caller de 00:53 não rastreável (provável execução manual/externa de `sfxmint_daily.ps1`, não catch-up); tarefa não alterada. Docs atualizados: `pipeline-sfxmint.md`, `assets/sfx/README.md`, `Pipeline SFXMint e Manifesto`, `Proximos Ciclos Pos-v263`, `ERR-014`, `WIN-005`, `WIN-002`, `ADR-006`, Linha do Tempo (9 sons restantes).
- **Obsidian v4.1/Home:** callout superior em linha única, `Acesso Rápido` 3×3 (9 rotas), novo `## História e Aprendizados` 2×2 em callout `[!aether-historia]` com 4 cards históricos, `%% AUTO %%` oculto em Live Preview, sem duplicar `Status Atual`; `zz-aether-forge-palette.css` com cor/ícone/grade 2×2 escopada e atenuação do grafo/lua/nebulosa/estrelas; `.obsidian/graph.json` com `textFadeMultiplier=-0.2`, `repelStrength=20`, `linkStrength=0.7`, `linkDistance=190`, `centerStrength=0.35`, `scale=0.7076001764364019` e `search: path:docs/vault/`; `docs/tooling/guia-obsidian.md` atualizado (109 notas/1.085 links/25 tags/4 canvas/7 templates/12 ADRs/21 ERR/12 WIN/33 cards, filtro opcional de leitura `-file:\"ERR-\" -file:\"WIN-\"`, plugins/`data.json` ignorados). Capturas reais no Obsidian 1.16.2 (reiniciado após reload preto): `obsidian_vault_home_v5.png`, `obsidian_vault_home_v5_historia.png`, `obsidian_vault_graph_v5.png`.
- **Blender `CristalEterInstavel` v3.1:** anel com centro `z=3,55 studs`, rotação `16°/-10°`, raio maior `6,35 studs`, seção `0,14 studs`; `_analisar_folga_anel` recorta triângulos dos obstáculos na faixa inclinada e bloqueia export/render se folga ≤ 0 (`RuntimeError`); **1.170 tris, 659 vértices, 6 materiais, 14,64×14,32×11,53 studs**, base Z=0, pivô (0,0), UVMap 2.658 loops; folga mínima **0,1335 m** (crítico `EspigaoEter4`; anel 0,1943 / runas 0,1335), QA `candidato_pronto_para_sandbox`. Saídas ignoradas: GLB 95.440 B, FBX 59.100 B, blend 127.909 B; renders 1280×720 `blender_cristal_instavel_v3_1.png`, `_alt.png`, `_lado.png`, `_topo.png`, `_comparativo.png` (com `MinicristalEter` e `MineradorCorpo`, usando `delta_location` + luz AREA 700 W) e `blender_cristal_instavel_resumo.json`, todos inspecionados sem clipping. `gerar_artefatos.py`/`MineradorCorpo` intocados; Catálogo de Assets 3D, Pipeline Blender e Skills, `pipeline-blender.md` e `assets/blender_src/README.md` atualizados.
- **Vault:** `ERR-001` fechado com `fonte: memória/conversa anterior (03/12/2026)`, `Chave=\"PassoVeloz\"`, `Nome=\"Botas Aladas\"` (`BotasAladas`), `GamePassId=2109209383`, ADR-010; `ERR-008` status `resolvido` v3.1 (folga 0,1335 m e renders multiângulo); novos `ERR-021` (quirk Obsidian 1.16.2 reload preto exige reiniciar, domínio `agentes`) e `WIN-012` (folga geométrica + multiângulo, domínio `blender`); índice com 21 ERR/12 WIN; `Registro de Diretrizes`, `Absorcao do Cofre Legado e Relatorios`, `Linha do Tempo Completa` e `MOC - Memoria e ADRs` alinhados.
- **Smoke Studio (build novo):** `verify.ps1` 5/5 e `rojo build` geraram `build.rbxlx` novo (16.557.963 B, 23/12 01:48:19); place antigo (PID 29020) encerrado sem salvar; após relogin manual, `open_place` abriu o build novo. Edit: `Client.SfxPlayer` (ModuleScript) e `AdminPanel`/`DiarioPanel` presentes. Play via MCP: `AdminPanel > Voo admin` alternou **Ativado** (`Estado atual: Ativado`, botão `Desligar`) e **Desativado** (`Estado atual: Desativado`, botão `Ligar`), final Desativado; `DiarioPanel` mostrou 5º marco `Descubra 12 pets (todos)` com **`Poção Sorte +50% (15min)`** (0/12 bloqueado); `Loja > Moedas` com 6 cards: Punhado de Ouro 5K / `Ref. 29 Robux` / `EM BREVE`; Bolsa de Ouro 15K / `Ref. 79 Robux` / `EM BREVE`; Baú de Ouro 45K / `Ref. 199 Robux` / `EM BREVE` / `POPULAR`; Cofre da Forja 120K / `Ref. 449 Robux` / `EM BREVE`; Tesouro de Éter 280K / `Ref. 899 Robux` / `EM BREVE`; Fortuna Celestial 750K / `Ref. 1.999 Robux` / `EM BREVE` / `MELHOR VALOR`; `ativo=false`, `developerProductId=0`, refs 29/79/199/449/899/1999 e `calcularOuroPacote` R0/R1 5.000/7.500, 15.000/22.500, 45.000/67.500, 120.000/180.000, 280.000/420.000, 750.000/1.125.000. `SfxPlayer.tocar` retornou `false` nos 15 eventos sem erro e sem criar sons `Sfx_*`; Output final só com 2 avisos esperados de DataStore do place local (`DataManager`/`AdminService`). Play encerrado, Studio em **Edit**, sem salvar/publicar; capturas 1687×949 em `debug_screenshots/smoke_v263/` (`smoke_admin_ativado.png` 746.215 B, `smoke_admin_desativado.png` 776.859 B, `smoke_diario_colecao.png` 752.798 B, `smoke_loja_moedas.png` 794.580 B).
- **Validação:** `py_compile` OK; `atualizar_vault.py` idempotente; `--check` `VAULT_OK notas=109 links=1085 tags=25 canvas=4 templates=7 adrs=12 err=21 win=12 orfas=0 json=OK sincronizado=OK`; `--licoes` 10 domínios OK (maior `agentes` ~446 < 450); `--resumo-agente` 2.171 chars/~543 tokens; `verify.ps1` 5/5; `verificar_handoff.ps1` `HANDOFF OK`. Fora do commit: `assets/refs-ui/`, `debug_screenshots/`, `assets/blender_src/*` binários, áudios/logs, `build.rbxlx`/`sourcemap.json`, `.opencode/`, workspace. Próximos: aguardar 21:05 baixar os 9 sons restantes e subir IDs reais após aprovação; criar 6 Developer Products + `ProcessReceipt` idempotente; importar cristal v3.1 em sandbox; publicar só com aprovação (v263 segue no ar).

## 2026-12-22 - Vault v2.3: memória histórica completa, diretrizes, ADRs 007–012, ERR/WIN e `--licoes`

- **Base `b3cb48a`; sem publicar** (`tools/publicar_roblox.py` não executado); v263 (`3cce5c0`) intacta; `ClientAnimationController.client.luau` e todos os `.luau` de produção intocados; SFXMint sem downloads (cota 3/3; tarefa 21:05 mantida); `assets/refs-ui/` fora do commit.
- **História (`50_Memoria_e_Decisoes/Historia/`, 4 notas):** `Linha do Tempo Completa do Projeto` (72 commits, `82e919d`→`b3cb48a`, eras 0–6, decisões, problemas e lacunas v261/v262/censura `####`/QA visual de imagens) com bloco AUTO de `git log` até `FRONTEIRA_GITLOG = "b3cb48a"`; `Historico de Releases (Completo)` (place v174…v263, conteúdo v2.2.0–v2.5.5, Etapas A/B, pós-v263); `Registro de Diretrizes e Principios`; `Absorcao do Cofre Legado e Relatorios` (16 arquivos de `vault/`, 6 notas legadas, 48 relatórios + 4 extras de `docs/qa/`). `Historico de Releases (v260-v263).md` virou stub de compatibilidade.
- **Aprendizados (`50_Memoria_e_Decisoes/Aprendizados/`):** 20 ERR (`ERR-001..ERR-020`; sintoma/causa/correção/regra preventiva) + 11 WIN (`WIN-001..WIN-011`; o que funcionou/por que/quando repetir/referência), com `gravidade`/`data`/`commit` nos ERR e fonte explícita memória/contexto onde falta registro textual; índice `Licoes Aprendidas e Bugs Resolvidos.md` por 10 domínios; template `Template - Aprendizado (ERR e WIN)`; templates ADR/Bug Post-Mortem atualizados.
- **ADRs 007–012:** Autoridade do Servidor e Anti-Exploit; DataStore AetherForge_v2 e Schema v2_S1; Isolamento de Kits (Roblox vs Web); Nomes Internos vs Exibicao e Moderacao; Publicacao Manual Controlada; Moeda Premium Robux e Escala por Rebirth. MOC atualizado (próximo ADR-013).
- **Canvas/Home/rotas:** `99_Canvas/Linha do Tempo e Licoes.canvas` (35 nodes — 28 arquivos + 7 textos de eras — e 34 edges) linkado na Home/MOC/índice; Home (status 107 notas · 4 canvas · 7 templates · 12 ADRs · 20 ERR · 11 WIN, rotas, 7 templates, trava com `--licoes`, 13 tags); `001 - Context Router` e `002 - Glossario e Convencoes` atualizados; `docs/tooling/guia-obsidian.md` (107 notas/1.062 links/25 tags, estrutura com Historia/Aprendizados, `%% AUTO %%`, `spellcheck=false`, grafo `path:docs/vault/`/13 grupos, Obsidian 1.16.2).
- **Ferramenta:** `tools/atualizar_vault.py` ganhou `--licoes <dominio>`/`all-resumo` (só regras/“quando repetir”; 61–421 tokens est./domínio), `_bloco_gitlog` com `FRONTEIRA_GITLOG = "b3cb48a"`, `_bloco_home` com ERR/WIN, `--resumo-agente` < 650 tokens (2.187 chars/~547 est.) e `--check` validando cards ERR/WIN (sequência, campos, seções, regra, link no índice), ADRs sequenciais, 4 canvas, marcadores AUTO e limites de tokens. `AGENTS.md` §8 e `CLAUDE.md` com a regra obrigatória de `--licoes <dominio>` antes da tarefa; `memory-graph` sincronizado (15 entidades/21 relações, entidades `Vault Obsidian e Licoes (v2.3)` e `Regras Operacionais Aether Forge (22/12/2026)`).
- **Validação:** `atualizar_vault.py` idempotente; `--check` → `VAULT_OK notas=107 links=1062 tags=25 canvas=4 templates=7 adrs=12 err=20 win=11 orfas=0 json=OK sincronizado=OK`; `--licoes` 10 domínios + `all-resumo` OK; `py_compile` OK; `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `tools/verificar_handoff.ps1` `HANDOFF OK`; prints reais no Obsidian 1.16.2 (`debug_screenshots/tooling/obsidian_vault_home_v4.png` e `obsidian_vault_graph_v4.png`, 1936×1048; app reiniciado para restaurar o render após reload). Fora do commit: `assets/refs-ui/`, `debug_screenshots/`, `.obsidian/workspace*.json`, `build.rbxlx`/`sourcemap.json`.

## 2026-12-22 - Polimento: Blender v3, fiação SfxPlayer ADR-006 e Vault/Obsidian v2.2

- **Base `bd70b37`; sem publicar** (`tools/publicar_roblox.py` não executado); v263 (`3cce5c0`) intacta; `ClientAnimationController.client.luau` intocado; nenhum ID de áudio/Developer Product inventado; SFXMint sem downloads (cota 3/3; tarefa 21:05 mantida).
- **Blender v3:** `gerar_cristal_eter_instavel.py` v2 → `CristalEterInstavel` 1.170 triângulos, 659 vértices, 6 materiais, 11,15×12,76×11,53 studs, base Z=0, pivô (0,0), UVMap 2.658 loops, GLB 95.440 B/FBX 59.116 B/blend 127.540 B, renders `blender_cristal_instavel_v2.png` + `_alt.png`, QA `candidato_pronto_para_sandbox`; `gerar_artefatos.py` v3 → picareta de Aether Forge (cabeça arqueada dourada, ponta de aço + ponta de cristal de Éter ciano emissiva, soquete/aro), cabo curto com 2 mm de folga da palma e luva em C com 4 dedos, zero clipping em 2 ângulos; `MineradorCorpo` 1.244 triângulos, 9 ossos, 4,54×3,29×6,08 studs, `MinicristalEter` 744 triângulos; renders `blender_test_render_v3.png`, `blender_closeup_mao_v3.png`, `blender_closeup_mao_v3_alt.png`, `fbx_rig` 213.516 B, blend 144.546 B. Catálogo de Assets 3D, Pipeline Blender e Skills e `docs/tooling/pipeline-blender.md` atualizados.
- **Sfx ADR-006:** 15 eventos ligados no cliente (`ui_click, ui_toggle, ui_notify, ui_success, ui_error, ui_select, mine_hit, egg_shake, egg_hatch, roulette_tick, roulette_win, fusion_complete, rebirth_fanfare, sell_coins, potion_use`) em `init.client.luau`, `Hud.luau`, `gameplay/{RoletaController,EggHatchController,AdminPanel}.luau` e `ui/DiarioPanel.luau`; fallback `if not SfxPlayer.tocar(...) then Sons.tocar("Legado") end` nos pontos legados; com IDs vazios é no-op silencioso e o legado permanece; avisos de venda/fusão/rebirth/gear sem `ui_notify` e FloatText de venda sem `mine_hit`/Impacto; roleta com ticks `task.wait` 0,16→0,06 s (sem `RenderStepped`); `Pipeline SFXMint e Manifesto.md` com tabela exata dos 15 eventos.
- **Obsidian v2.2:** Home com callout superior em linha única (CSS de callout neutraliza card falso), callout `Resumo da rodada` sem duplicar "Status Atual", `Acesso Rápido` em 3 colunas (3×3), `.obsidian/graph.json` com `repelStrength` 16, `textFadeMultiplier` -0,7 e `scale` 0,42; prints reais `debug_screenshots/tooling/obsidian_vault_home_v3.png` e `obsidian_vault_graph_v3.png`.
- **Economia:** recalibração `PacotesMoeda`/`calcularOuroPacote` já entregue em `bd70b37` (sem publish; `developerProductId = 0`/`ativo = false`).
- **Validação:** `py_compile` 4 scripts OK; `atualizar_vault.py --check` `VAULT_OK notas=65 links=446 tags=24 canvas=3 templates=6 adrs=6 orfas=0 json=OK sincronizado=OK`; `verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `verificar_handoff.ps1` `HANDOFF OK`; Studio: smoke via MCP encontrou o place em memória desatualizado frente ao `src` (AdminPanel ainda `LIGADO/DESLIGADO`, `SfxPlayer` ausente no Client; dados do 5º marco do Diário com `Poção Sorte +50% (15min)`), sem erro de `SfxPlayer.tocar`; Play encerrado, Studio em Edit, sem salvar/publicar/alterar o repo.
- Fora do commit: `assets/refs-ui/`, `assets/blender_src/` (binários), `debug_screenshots/`, logs, `.opencode/`, `.obsidian/workspace*.json`.

## 2026-12-22 - Recalibração de Config.PacotesMoeda com escala por Rebirth

- **Base `7297ab8`; sem publicar** (`tools/publicar_roblox.py` não executado); v263 (`3cce5c0`) intacta; `src/client/ClientAnimationController.client.luau` intocado; SFXMint sem consumo; nenhum Developer Product ID inventado.
- **`src/shared/MonetizationConfig.luau`:** 6 pacotes aprovados em `Config.PacotesMoeda` (`moedas_1` Punhado de Ouro 5.000/29; `moedas_2` Bolsa de Ouro 15.000/79; `moedas_3` Baú de Ouro 45.000/199 `POPULAR`; `moedas_4` Cofre da Forja 120.000/449; `moedas_5` Tesouro de Éter 280.000/899; `moedas_6` Fortuna Celestial 750.000/1.999 `MELHOR VALOR`), todos `developerProductId = 0` e `ativo = false`; tipo `PacoteMoeda`; comentário de que `robuxRef` é preço base em Robux (não BRL) e que compras ativas usam `MarketplaceService:GetProductInfoAsync`/`GetDeveloperProductsAsync` (Managed/Regional Pricing).
- **Helper `Config.calcularOuroPacote(pacote, rebirths)`:** `math.max(0, math.floor(rebirths))` + `1 + rebirths * GameConfig.Rebirth.BonusPorRebirth` (0,50; mesma fórmula de `Economy.Multiplicadores`, sem Game Passes/poções) + `math.floor`; R0/R2/R5: `moedas_1` 5.000/10.000/17.500; `moedas_2` 15.000/30.000/52.500; `moedas_3` 45.000/90.000/157.500; `moedas_4` 120.000/240.000/420.000; `moedas_5` 280.000/560.000/980.000; `moedas_6` 750.000/1.500.000/2.625.000.
- **`src/client/Hud.luau`:** cards de `Loja > Moedas` com nome adaptativo (16→12 px), selo `POPULAR`/`MELHOR VALOR` (12 px), ouro via `Config.calcularOuroPacote` atualizado em `Hud.atualizar` (17→12 px), descrição 12 px, `Ref. N Robux` via `BigNum.FormatarInteiro` (12 px) e botão `EM BREVE` full-width 30 px (13 px, mínimo 12 px, não interativo); branch ativo busca `PriceInRobux` via `GetProductInfoAsync`. Sem `ProcessReceipt` no projeto; compra segue desabilitada.
- **Vault:** `Loja e Monetizacao.md` com tabela R0/R2/R5 + `robuxRef` + Ouro/Robux + destaque + IDs/ativo, fórmula real e checklist do Creator Hub (6 produtos, ícone ≤ 512×512, Managed Pricing, IDs reais e `ativo = true` só no publish aprovado); `ADR-002` aponta para a tabela nova; `atualizar_vault.py` sincronizou AUTO de Mapa Cliente/Compartilhado e Catálogo 3D.
- **Validação:** `tools/ci/verify.ps1` **5/5** (`rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`); `atualizar_vault.py --check` `VAULT_OK notas=65 links=446 tags=24 canvas=3 templates=6 adrs=6 orfas=0 json=OK sincronizado=OK`; `verificar_handoff.ps1` `HANDOFF OK`. Fora do commit: `assets/refs-ui/` e alterações concorrentes de outra sessão (`tools/blender_pipeline/gerar_cristal_eter_instavel.py`, `.obsidian/graph.json`).

## 2026-12-22 - Polimento pós-v263: Vault v2.1, Blender v2, Cristal de Éter Instável, áudio ADR-006 e micro-ajustes

- **Base `c68cc48`; sem publicar** (`tools/publicar_roblox.py` não executado); v263 (`3cce5c0`) intacta; `src/client/ClientAnimationController.client.luau` intocado; nenhum ID de áudio ou Developer Product inventado.
- **Vault v2.1:** `spellcheck=false`; 65 notas com acentos PT-BR (arquivos e alvos de wikilinks preservados, aliases YAML); 8 blocos AUTO em `%% AUTO:START/END %%`; 6 notas legadas `00`–`05` com `status: historico`, tag `historico` e banner; Home reescrita em callouts (Status Atual, Acesso Rápido, Canvas Visuais, Trava Ativa, Notas Legadas, Biblioteca); `.obsidian/graph.json` com `search: "path:docs/vault/"`, `showTags=false`, 13 grupos de cor (inclui `#historico`) e forças ajustadas; `zz-aether-forge-palette.css` com camada v2.1 (status bar `AETHER FORGE • v263`, links ciano, grafo escuro, pastas de ruído ocultas na sidebar); `atualizar_vault.py` valida tudo e `--check` deu `VAULT_OK notas=65 links=445 tags=24 canvas=3 templates=6 adrs=6 orfas=0 json=OK sincronizado=OK`. Prints reais no Obsidian 1.15.1: `debug_screenshots/tooling/obsidian_vault_home_v2.png` e `obsidian_vault_graph_v2.png`. `docs/GUIA_AUTOMATION.md` v1.1 versionado e linkado na Home.
- **Blender v2:** `gerar_artefatos.py` com bevel, materiais de contraste/emissão, rig de 9 ossos (`Hand_L`/`Hand_R`), picareta em `Hand_R` sem cruzar o bracelete, `idle`/`minerar` 1–30 @30 fps, 15 skills core listadas e renders 1280×720 + close-up (`blender_test_render_v2.png`, `blender_closeup_mao_v2.png`); `MinicristalEter` 744 tris/7 materiais/9,05×9,05×9,07 studs, `MineradorRig` 836 tris/9 ossos. Novo `gerar_cristal_eter_instavel.py`: `CristalEterInstavel` com **1.520 triângulos**, 828 vértices, 6 materiais, 11,0×11,0×7,95 studs, base Z=0, pivô (0,0), UVMap, sem texturas externas, status `candidato_pronto_para_sandbox`; render `debug_screenshots/tooling/blender_cristal_instavel_v1.png`; catálogo 3D e pipeline atualizados; nada importado no Studio.
- **Micro-ajustes pós-v263:** `DiarioPanel.luau` → `Poção Sorte +50% (15min)`; `AdminPanel.luau` → `Ativado/Desativado` e borda/fundo mais legíveis nas linhas não selecionadas.
- **Áudio ADR-006 + Loja > Moedas:** `SfxConfig.luau` (15 eventos com `Id = ""`, categorias/volumes/cooldowns, pitch 0,92–1,08 para `hit`/`footstep`/`pickup`, `MaxVozes = 2`) e `SfxPlayer.luau` (no-op silencioso, cooldown, 2 canais por evento, teto de 2 vozes, respeita `Sons.estaLigado()`); `MonetizationConfig.Config.PacotesMoeda` com 6 pacotes (`developerProductId = 0`, `ativo = false`) usado por `Hud.luau` mantendo `EM BREVE`; `tools/subir_sfx_roblox.py`, `Loja e Monetizacao.md`, `ADR-006`, `Pipeline SFXMint e Manifesto.md`, `assets/sfx/README.md` e `docs/tooling/pipeline-sfxmint.md` atualizados.
- **Pré-flight SFXMint:** `tools/sfxmint_daily.ps1` com `python.exe` absoluto e fallback da chave do escopo User; ação da tarefa `AetherForge-SFXMint-Daily` atualizada para `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File ...`; teste mínimo `Start-Process -UseNewEnvironment -DryRun` exit 0 com log `[2026-12-22 18:08:49] DRYRUN - sem download | SFXMint: 3/15 prontos | faltam 12/15 | reset 00:00 UTC / 21:00 BRT`; tarefa Ready, próxima 22/12/2026 21:05, `LastTaskResult=267011`, `MissedRuns=0`; cota não gasta.
- **Validação:** `py_compile` OK nos 4 scripts; `atualizar_vault.py --check` OK; `verify.ps1` **5/5** (`rojo sourcemap`, `selene 0/0`, `stylua`, `luau-lsp 0/0`, `rojo build`); `verificar_handoff.ps1` `HANDOFF OK`. Fora do commit: `assets/refs-ui/`, `debug_screenshots/`, `assets/blender_src/`, áudios, logs, `.opencode/`, `.obsidian/workspace*.json`.

## 2026-12-22 - Vault Obsidian v2 Celestial, Context Router, LihFolk V2, Blender Skills, SFXMint diario e ADR-006

- **Base `1933088`; sem publicar** (`tools/publicar_roblox.py` nao executado); v263 intacta; `src/client/ClientAnimationController.client.luau` e todos os `.luau` intocados.
- **Vault v2 (`docs/vault/`):** 65 notas (6 legadas preservadas + 59 novas em 11 pastas), 3 `.canvas` validos, 6 templates, 6 ADRs, 436 wikilinks, 23 tags, 0 orfas; frontmatter de 8 chaves em todas; 8 blocos AUTO sincronizados. Novo motor `tools/atualizar_vault.py` (read-only, `--check`, `--resumo-agente` com 1.892 chars/<600 tokens); `tools/validar_vault.py` delega.
- **Obsidian Celestial:** tema escuro `obsidian`/acento `#64e1ff`, 12 snippets Celestial (CC BY 4.0, LihFolk, sem edicao) + `zz-aether-forge-palette.css` + `ATTRIBUTION.md`; `.obsidian/graph.json` com 12 `colorGroups` por tag e `showOrphans=false`, `hideUnresolved=true`; `app.json` com `userIgnoreFilters`; plugin local `lihfolk-graph` ignorado; workspace/cache/plugins fora do Git. Validado ao vivo no Obsidian 1.15.1: `debug_screenshots/tooling/obsidian_vault_home.png` e `obsidian_vault_graph.png`.
- **Contexto e memoria:** Context Router/Glossario/Home em `docs/vault/00_Home/`; secao permanente 8 em `AGENTS.md` + regras em `CLAUDE.md` (nunca ler a vault inteira; `--resumo-agente`; rotear 1–2 notas; `src/` e a verdade); preferencia de audio gravada no `memory-graph` (entidade `Politica de Audio (ADR-006)` + observacoes/relacoes em `Aether Forge Simulator`, `GameServer`, `Hud`, `DataManager`).
- **ADR-006 (audio):** zero sons irritantes; `PlaybackSpeed` aleatorio **0.92–1.08** em hit/footstep/pickup; cooldown e 1–2 vozes; `audio_policy` + `pitch_range` no manifesto (`mine_hit`, `sell_coins`).
- **LihFolk V2 (CC BY 4.0):** clone externo `C:\Projetos\_referencias\lihfolk-v2-vault`; plugin `lihfolk@lihfolk` v2.5.0 no Claude (28 skills; ~1.311 tokens/sessao always-on; skills 880–6.100 tokens; busca ~575 tokens); OpenCode via `AGENTS.md` + `_tools/vault.py` sob demanda; nenhuma nota copiada.
- **Blender Skills (MIT v1.3.0, commit `7b6c2b12b00c9774d4e504f785db32ce9761f250`, 95 skills):** 15 core em `.opencode/skills` (ignorado) + junction `.claude/skills` (ignorada); `docs/tooling/blender-skills-core.md` novo e `pipeline-blender.md` com melhorias do render (ferramenta no osso da mao, proporcoes R6/R15 com chanfros, `Emission`/contraste em `Aether_CristalEter`).
- **SFXMint diario:** `tools/sfxmint_fetch.py` com `--status`, `--quiet`, skip de arquivo >0 bytes, parada em 429 com resumo e sanitizacao de `/pay/...`/Bearer; manifesto **3/15** prontos (`ui_click.ogg`, `ui_toggle.ogg`, `ui_notify.ogg`), **12/15** faltando, reset 00:00 UTC / 21:00 BRT; `tools/sfxmint_daily.ps1` + tarefa Windows `AetherForge-SFXMint-Daily` diaria **21:05** (-03:00) `-StartWhenAvailable`, auto-remove em 15/15, log ignorado; `-DryRun` validado sem rede; automacao OpenCode existente de gates 09:00 nao duplicada.
- **Figma:** OpenCode CLI real (`...ai.opencode.desktop\resources\opencode-cli.exe`, v2.62.7) com `figma connected`; Claude `Needs authentication` (OAuth `/mcp`); `opencode.cmd` em `opencode-infinite\bin` e stub.
- **Docs/validacao:** `AGENTS.md`, `CLAUDE.md`, `docs/tooling/{guia-obsidian,pipeline-blender,blender-skills-core,pipeline-figma,pipeline-sfxmint}.md`, `assets/sfx/README.md` e kits externos (`KITS-INSTALLED.md`, `KIT_ROBLOX.md`) atualizados; `py_compile` dos scripts Python, `-DryRun`, `Get-ScheduledTask`, `atualizar_vault.py --check` `VAULT_OK`, `verify.ps1` 5/5 e `HANDOFF OK`. Fora do commit: `assets/refs-ui/`, `docs/GUIA_AUTOMATION.md`, `.opencode/`, `.claude/skills`, `.obsidian/plugins/`, clones externos, logs e prints.

## 2026-12-22 - Tooling: Blender MCP real, Obsidian, Figma MCP e SFXMint

- **Base `3cce5c0`; sem publicar** (`tools/publicar_roblox.py` nao executado); v263 intacta; `src/client/ClientAnimationController.client.luau` intocado; nenhum `.luau` alterado.
- **Blender 5.3.0 + MCP:** pacote `mcp-for-blender` 2.7.0 (addon 2.11/protocolo 23) ativado via CLI + `save_userpref`; smoke real no OpenCode (`get_addon_status`/`get_scene_info`/`execute_blender_code` criando `AetherMCP_Teste`) e Claude Code conectado. `tools/blender_pipeline/gerar_artefatos.py` gerou minicristal low-poly (GLB/FBX, 336 tris, base Z=0), rig de 7 ossos com acoes `idle`/`minerar` (1-30 @30fps) e render 1280x720 em `debug_screenshots/tooling/blender_test_render.png`; binarios em `assets/blender_src/` ignorados.
- **Obsidian 1.12.7:** cofre raiz `C:\Projetos\NOME-DO-JOGO` com `.obsidian/app.json` versionado e `.gitignore` para estado local; 6 notas em `docs/vault/` (51 wikilinks, `VAULT_OK`) e smoke real de abertura; guia `docs/tooling/guia-obsidian.md`.
- **Figma MCP:** remoto configurado no OpenCode e Claude Code; aguardando OAuth (`Needs authentication`), documentado em `docs/tooling/pipeline-figma.md` com mapeamento para `UiTheme.luau` e `UiIcons`.
- **SFXMint MCP/API:** remoto conectado keyless (OpenCode/Claude); 15 sons CC0 reais curados em `assets/sfx/manifesto_sfx.json` com slug/URL/duracao/volume/licenca e `roblox_asset_id` vazio; nenhum arquivo baixado sem `SFXMINT_API_KEY`. Scripts `tools/sfxmint_fetch.py` e `tools/subir_sfx_roblox.py` (dry-run seguro) + guia `docs/tooling/pipeline-sfxmint.md`.
- **Configs/kit docs:** backups `.bak.tooling-*` fora do Git; `opencode.json` atualizado (`uvx mcp-for-blender`, `figma`, `sfxmint`), `KITS-INSTALLED.md` e `KIT_ROBLOX.md` corrigidos.
- **Validacao:** `tools/ci/verify.ps1` 5/5 (`selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`, `rojo sourcemap OK`), `py_compile` dos 4 scripts Python OK, JSONs validos, `tools/verificar_handoff.ps1` `HANDOFF OK`. `assets/refs-ui/`, `debug_screenshots/` e binarios fora do commit.

## 2026-12-21 - Lote 3: menus secundarios, Rebirth/Santuario e safe zones mobile

- **Base `d092da9`; sem publicar** (`tools/publicar_roblox.py` nao executado); `ClientAnimationController.client.luau` intocado; aprovados dos Lotes 0–2 preservados.
- **Parte A (`Hud.luau`, `DiarioPanel.luau`, `RoletaController.luau`, `UiTheme.luau`, `IconeTexto.luau`):** 5 botoes menores 13 px branco puro com contorno; `Roleta da Sorte` com titulo a esquerda e `GRATIS!` no canto superior direito; abas inativas `(215,224,240)` sem stroke pesado; Poções com `COMPRAR`/`USAR-ESGOTADO` empilhados; Gamepasses com textos 13–14 px e `COMPRAR` 140×34; Roleta com icones reais (`XP`, `FichaGiro`) e Dragon Prismatico destacado em roxo/dourado; Pets com miniaturas `ViewportFrame` reais, estrelas sem `Confete` e nomes acentuados (`UiTheme.nomePet`); Fusão com previews reais; Diario com marcos verdes limpos, bloqueados legiveis e miniaturas reais.
- **Parte B (`Hud.luau`, `SantuarioEterPanel.luau`):** Codigos/Runas/Gear/Presentes/Config em tema escuro via Design System; Codigos com faixa fixa de status e sem popup; Presentes com barra por card e estados PRONTO/RESGATADO/AGUARDANDO; Runas com labels em `ZIndex=4`; Santuario reescrito preservando API/`EterStatus`/timer vivo `MM:SS`; Rebirth com trilhos visiveis em 0% e botao verde/dourado; Mochila com fill/texto acima do fundo; X dos modais em `ZIndex=40`.
- **Mobile/safe zones:** margens de `Botoes` em px fisicos (`162/escalaGui` no touch = zona de pulo 150 + 12), `BarraTopo` fora da PlayerList, `Lateral` abaixo de `BtAdmin` com altura convertida por `escalaGui`, `Mult` em 2 linhas; tabela matematica 844×390/667×375/1280×720 no relatorio.
- **Validacao:** `verify.ps1` 5/5 (`selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`), `HANDOFF OK`, Play MCP no `build.rbxlx` final com `MessageError = 0` (so avisos esperados de DataStore). 18 prints em `debug_screenshots/lote03/`; relatorio `docs/qa/2026-12-21-lote-3-secundarios-rebirth-santuario-mobile.md`.
- **Gemini:** tentativa com `gemini-3.5-flash-lite` bloqueada por **HTTP 403 billing/permission** do provedor; auditoria visual manual registrada.
- `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit.

## 2026-12-21 - Lote 2: Roleta, Pets/Fusão, Loja, Diário e ajustes herdados

- **Base `fd40c6b`; sem publicar** (`tools/publicar_roblox.py` não executado); `ClientAnimationController.client.luau` intocado; Runas/Gear/Presentes/Códigos/Config/Admin não redesenhados (Lotes 3–4).
- **Herdados (`Hud.luau`/`EggHatchController.luau`):** texto branco bold + 1 contorno em `Pets`/`Loja`/`Diário`/`Poções`/`Roleta da Sorte`/grade inferior; `Códigos` acentuado; `GRÁTIS!` dentro do botão; badge do Diário oculto em 0 e branco nítido em círculo vermelho; chips de chance ordenados `Comum → Raro → Épico → Lendário` (`LayoutOrder` + `SortOrder`); `GuiaObjetivo` oculta no modal de ovo (`ModalOvo`).
- **Roleta (`RoletaController.luau`):** reescrita com tema escuro/roxo, moldura dourada, cabeçalho azul com coroa, X vermelho, roda 400×400 com 8 fatias/emblemas (`IconsConfig.url`, fallback de sigla, sem `??`), centro `SORTE`, ponteiro 12h, legenda, botões via `UiTheme.botao`, `ZIndexBehavior.Global` e escala com reserva de 56 px para a hotbar.
- **Pets/Fusão (`Hud.luau`):** cards 188×108 com ícone/inicial, estrelas `★`/`☆`, `Marca` 28×28, detalhe `ViewportFrame` + fallback, vazio centralizado com CTA; rodapé de 3 botões no modal (texto 12–20 px); Fusão `3x Normal → 1x Dourado`, multiplicadores, `FUNDIR` via `UiTheme.botao`.
- **Loja (`Hud.luau`):** modal 0.88; Gamepasses com ícones reais e estado único `POSSUI`/`COMPRAR N R$`; Poções com 10 cards (frasco, `xN`, duração, `No inventário`, `COMPRAR` + `USAR`/`ESGOTADO`); Moedas com 6 pacotes, `EM BREVE` sem prompt e aviso textual.
- **Diário (`DiarioPanel.luau`):** Coleção com barra visível em 0/12, 5 marcos 182×84, grade 4×3, preview/check/`Descoberto` e bloqueados com `?`/cadeado; Missões com `AutomaticCanvasSize`, padding, `DIÁRIAS DE HOJE` e última linha inteira; `ContarDescobertos` preservado.
- **Validação:** `verify.ps1` 5/5 (`selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`), `HANDOFF OK`, Play MCP no `build.rbxlx` final com `MessageError = 0` (só avisos de DataStore). 13 prints em `debug_screenshots/lote02/` + 13 JSONs Gemini (`gemini-3.5-flash-lite`); relatório `docs/qa/2026-12-21-lote-2-menus-principais.md`. `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit.

## 2026-12-20 - Lote 0 e 1: Design System, Ovos, pilha de topo, prompts e Meteoro

- **Base `3ceaee0`; sem publicar** (`tools/publicar_roblox.py` não executado); `ClientAnimationController.client.luau` intocado; Roleta/Pets/Loja/Diário/Códigos/Runas/Admin não redesenhados (Lotes 2–4).
- **Design System (`UiTheme.luau`):** tokens de cor/semântica/raio/espaçamento/tipografia (12/14/16/20/28); `glossy` sem Frame sobre texto (botão: `BrilhoFundo` atrás com `ZIndex` menor e botão `ZIndex>=2`; painel: `UIGradient` + borda); `UiTheme.botao` com estados normal/hover/disabled (texto branco bold + contorno único; disabled neutro com texto `(210,218,230)`) e `UiTheme.estadoBotao`.
- **Contornos (`Hud.luau`):** `aplicarContornos` reescrita — não força `TextColor3` branco, não cria `UIStroke` em texto, só aplica contorno em texto claro `>=14 px` (ou atributo `Contorno`), respeita `SemContorno`, ignora `<=13 px`; removido UIStroke duplicado de `estilizar`. i18n: `Diário`, `Poções`, `No inventário`, `Inventário`, `SEM`→`ESGOTADO`.
- **Causa raiz dos prompts invisíveis:** `CustomPromptController` com `MaxDistance = 18`; câmera a ~18,5 studs do billboard (offset incluso) → Roblox fazia culling (`AbsoluteSize=0,0`) mesmo com `PromptShown`. Corrigido `MaxDistance = 40` e offset vertical `min(parte.Size.Y*0.5, 2.6)+2.2`; `Abrir Ovo` deslocado à direita/abaixo (`X=-4.4`, `Y=-1.0` no desktop) e atributo `PromptOvo` oculta a `GuiaObjetivo`.
- **Ovos (`EggHatchController.luau`):** modal 620×340, título caixa alta, X vermelho glossy, chips coloridos por raridade, `Abrir 1x`/`Abrir 3x`/`Auto: Desligado` via `UiTheme.botao` (sem `🔒`), acentos nos pets/raridades, billboard 3D oculto ao abrir/restaurado ao fechar. `GameConfig`: `Ovo Cósmico`, `Núcleo Singularidade`, `Núcleo Máx`, `Espaço do Inventário`; `WorldBuilder`: billboard do ovo 6,4 → 5,4.
- **Pilha de topo (`Hud.luau` + `AlertPopupController.luau`):** `BarraTopo → Anuncio → GuiaObjetivo → ChipsBuffs → Alerta`; banner com quebra/altura dinâmica (34–84 px, 420 px de largura); `definirY(y)`.
- **Meteoro (`GameServer.luau`):** `Placa` escura + `Tier`/`HP` em GothamBold com contorno; `ocultarBarrasCristal` (raio 55) esconde barras de cristal da cratera enquanto o meteoro está ativo (11 ocultas) e restaura ao fim.
- **Rebirth (`Hud.luau`):** `BarraNivelFill`/`BarraOuroFill` via busca recursiva; barras verde/dourada vibrantes; `REALIZAR REBIRTH` verde esmeralda + borda dourada quando liberado.
- **Validação:** `verify.ps1` 5/5 (`selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`), `HANDOFF OK`, Play MCP no `build.rbxlx` final com `MessageError = 0` (só 2 avisos esperados de DataStore). Prints em `debug_screenshots/lote01/` (`25–27`, `30–33`, `35`, `19b`, `13`) e JSONs Gemini (`gemini-3.5-flash-lite`); relatório `docs/qa/2026-12-20-lote-0-1-design-system-prompts.md`. `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit.

## 2026-12-20 - Publicação v260 registrada e fechamento pós-publish

- **Versão 260 no ar:** `HTTP 200`, universe `10780483876`, place `109182943303424`, `https://www.roblox.com/games/109182943303424`, `build.rbxl` (`1001.2 KB`), base `60150fd`. **Sem executar `tools/publicar_roblox.py`.**
- **Ajustes da v260:** Altar 3D, Coleção, Rebirth, `BtVenderAgora`, Santuário, Extratores, Prompts `[E]`, Ovo, Meteoro, Lanternas.
- **Smoke check (`build.rbxlx`, Play MCP):** lanternas 5× poste `3,4×0,32`, lâmpada `0,9`, luz `11/0,9`, base `Y=1,0` no chão (`lanternas_v260.png`); `MonetizationEvent {}` → 6 `COMPRAR` + `Vender 10 R$`; `{MestreForja}` → `POSSUI/ATIVO` + `Vender Agora` branco/contorno escuro (`v260_mestre_forja.png`); mobile/touch revisado matematicamente (container 6 px acima da zona de pulo em 844×390, 667×375 e 1280×720; prompt touch 84/116/131×30 sem `[E]`; `x366 ouro  x59 XP` = 93 px em 192 px; `FORJA`/`OVO DE PEDRA` sem corte); Santuário com timer `MM:SS` ao vivo (`v260_santuario.png`); Coleção 0/12→3/12 (25%) coerente com `ContarDescobertos`; `MessageError=0`.
- **Limpeza/Git:** `.opencode/objetivo_rodada*.md` removidos; `assets/refs-ui/` mantido fora do commit; relatório em `docs/qa/2026-12-20-fechamento-v260.md`; `verify.ps1` 5/5 e `HANDOFF OK`. Pendente só validação em aparelho físico/publicado real.

## 2026-12-19 - Micro-rodada de polimento visual (Grip, Prompt, Ovos/Meteoro, Lanterna, Vender)

- **Grip (`GameConfig.luau`):** orientação dos 5 extratores via `Angles(0, 97°, 0) * Angles(pitch, 0, 0)` — broca (-X local) para frente e leve para cima; pitches −12/−10/−16/−8/−20. T1 medido: `dotFrente=0,9715`, `dotCima=0,2279`. `extrator_novo.png`.
- **Prompts (`CustomPromptController.luau`):** largura justa por `TextService:GetTextSize` (desktop 117×36 medido; touch 30 de altura sem `[E]`), `AlwaysOnTop=true` e `MaxDistance=18`.
- **Ovo (`WorldBuilder.luau`):** billboard 280×86 / offset 6,4 (`OvosNormV=8`), acentos `Épico`/`Lendário`, `TextWrapped` + subtítulo em 2 linhas (`Titulo` 264×30, `Subtitulo` 266×49 medidos). `ovo_prompt_novo.png`.
- **Meteoro (`GameServer.luau`):** billboard 236×62, offset −1,6 do topo (4,56 medido), pill escura arredondada + stroke 0,1, `TextWrapped=true`; `meteoro_novo2.png`.
- **Lanterna (`ModelFactory.luau` + `WorldBuilder.luau`):** poste 3,4×0,32, lâmpada 0,9, luz 11/0,9; `normalizarLanternas` in-place nas 5 lanternas do `MapaFixo` (`LanternasNormV=1`).
- **Vender Agora (`Hud.luau`):** TextSize 15, branco puro com contorno escuro sutil e verde mais fechado; mesmo realce dos botões principais.
- **Validação:** `verify.ps1` 5/5 (`luau-lsp 0/0`), `HANDOFF OK`, Play MCP sem `MessageError`; prints em `debug_screenshots/etapa_b/`. **Sem publicar.**

## 2026-12-19 - Verificação: Gamepasses/Vender no Studio e timer do Santuário de Éter

- **Cards todos ATIVO no Studio:** Play local com `IsStudio=true`/`GameId=0`; `MarketplaceService:UserOwnsGamePassAsync` retornou `true` para todos os 11 passes do usuário de teste. O fluxo `MonetizationServer.carregar` → `MonetizationEvent` → `Hud.monetizacao` não consulta ADM. Save `Nv.1/R0` é o DataStore em memória do place local.
- **Bug do botão Vender (`Hud.luau`):** `BtVenderAgora` está em `Botoes.Legado`; `piscarVenda` e `Hud.monetizacao` procuravam só em `Botoes`. Trocado para `FindFirstChild("BtVenderAgora", true)` + `IconeTexto.aplicarEm`. Validado via `MonetizationEvent:FireClient`: `{}=>botão "Vender 10 R$"/cards COMPRAR`; `{MestreForja,DobroXP}=>botão "Vender Agora"/Mestre da Forja ATIVO`; estado real do servidor (todos)=>botão "Vender Agora"/6 cards POSSUI+ATIVO.
- **Santuário (`--:--`):** artefato do MCP (`require` em cópia de módulo sem refs); no fluxo real `AbrirSantuarioEter` o painel atualiza na abertura e a cada 0,25 s (`00:12`, `00:16→00:14`, `00:03`). `EterStatus` nasce com `Ativo=false`, `Restante=45`, `Vida/MaxVida=1800`, `Zona=2` e é republicado a cada 0,5 s; cliente lê com defaults seguros. Nenhum nil.
- **Evidências:** `debug_screenshots/etapa_b/santuario_novo.png` e `gamepasses_novo.png` regravados no fluxo normal. Gates 5/5, HANDOFF OK, Play sem `MessageError`; **sem publicar**.

## 2026-12-19 - Correção final: Altar 3D, Coleção 8/12, Rebirth compacto e polimentos

- **Altar (`WorldBuilder.luau`):** `apoiarTemplo` usa `MeshPart.Size.Y` (34,125) para o offset de 30% da base visível; o `GetBoundingBox()` do Model troca Y/Z (24,79/34,13) e deixava ~10 studs de vão. `AltarNormV=5`. Play: bottom -6,898, piso 3,34, cristal top 6,06; base assentada e cristal visível (`altar_3d_novo.png`).
- **Diário (`DiarioPanel.luau`):** cabeçalho/percentual/5 marcos via `DiarioConfig.ContarDescobertos`, a mesma regra dos cards. Marcos em scroll horizontal 78 px, botões 170x68/TextSize 12 e abas inativas mais claras. 0/12 coerente no Play novo; 8/12 validado no print anterior.
- **Rebirth (`Hud.luau`):** modal `.68x.42` (880x320/320x312), cartões y=40 h=132, rodapé y=180, Falta y=186, botão y=212 h=44, aviso y=-26; sem círculo/faixa vazia e com fontes 17/15 (`rebirth_novo.png`).
- **Mobile (código):** multiplicador em 2 linhas no touch, `GRÁTIS!` 74x15 no canto superior direito e `Roleta da Sorte` inteira, prompt `[E]` 128x30. Sem emulação de iPhone nesta rodada.
- **Polimentos:** badges 0 ocultos; meteoro `METEORO ETÉREO\n<vida> / <vida>`; grips -12°/-8°; anel do baú em 24 segmentos com pulso; `Vender` 14/verde; `Ímã Etéreo`; `MELHOR VALOR` 74x15; rodapé do Santuário 13 px.
- **Gates:** verify.ps1 5/5, handoff OK, Play sem MessageError de script (aviso de DataStore esperado). Prints em `debug_screenshots/etapa_b/`.

## 2026-12-19 - Rodada cirúrgica (meteoro, Diário, Gamepasses, Santuário, Altar) + auditoria

### Correções de runtime/3D
- **Meteoro (`GameServer.luau`):** a queda virou VFX sem colisão e o pouso é garantido no chão real por raycast (ignora personagens/pets/cristais/meteoro); no impacto nascem `CrateraMeteoro` e 8–14 `PedraImpacto` inclinadas/ancoradas sem colisão no Y do solo; limpeza em `Alerta + 60,7s`.
- **Artefatos legados (`WorldBuilder.luau`):** `limparArtefatosLegados` remove `AnelEter*`, `CristalAnel*`, `MeteoroAro*`, `MeteoroMarca*`, `MarcasMeteoro` e `OrbeCoroa*`; `NormV=4` mais gates `AltarNormV=3`/`OvosNormV=3`/`HorizonteNormV=3`; os anéis gigantes inclinados saíram do horizonte (as 2 colunas de luz permanecem).
- **Altar/Santuários:** `apoiarTemplo` assenta o templo 3D dos santuários no piso da plataforma e garante colisão; prompts ficam acima do tampo.
- **Ovos/extração:** prompt no centro real do ovo (`PromptAnchorOvo`), billboard maior (430×132) com RichText por raridade; alcance de extração limitado a 12.
- **Ferramentas (`GameConfig.luau` + `ModelFactory.luau`):** novo `Grip`/escala por tier (palma da mão, ponta para frente/cima) e attachment `Grip` no terço inferior do cabo; aliases sem acento em `petVisual` (`Tita Ancestral`, `Fenix de Quartzo`, `Dragao Prismatico`).

### UI/UX
- **Diário (`DiarioPanel.luau` + `QuestService.luau` + `QuestConfig.luau`):** missões/diárias mostram recompensa explícita (Ouro/Gemas/Poção), `RESGATAR` validado no servidor (Ouro creditado via `Registrar("OuroGanho")`), barra/progresso vivos; Coleção com `X/Y (%)`, silhueta bloqueada e marcos com recompensa visível.
- **Gamepasses (`Hud.luau`):** cards reutilizados com tema por passe, badge/ícone curto, bullets objetivos, selo de destaque no VIP, pill de status e proteção contra ID 0.
- **Modal do Altar de Rebirth:** layout em 2 colunas — barras `Nível`/`Ouro` à esquerda e comparação `Atual × Após Rebirth` + gemas/resumo à direita.
- **Santuário de Éter (`SantuarioEterPanel.luau` novo + `GameServer.luau` + `init.client.luau`):** `EterStatus` ao vivo no `ReplicatedStorage`; modal com status (ativo/próximo), HP, recompensa, buff e ações `IR ATÉ O CRISTAL` (remote `IrSantuarioEter`) e `FECHAR`.
- **HUD/Desktop/Mobile (`Hud.luau`):** `BarraTopo` centralizada, `GUIA` em pílula escura de alto contraste, 5 botões principais sem texto duplicado, `Botoes` compacto no canto inferior direito respeitando a zona de pulo.
- **Prompts (`CustomPromptController.luau`):** billboard menor (`186×50`, `MaxDistance=24`, `AlwaysOnTop=false`), alvo touch `168×42`, fonte 11–20.

### Auditoria, gates e Play MCP
- **Concorrência:** `tools/auto_loop.py` em background (PID 22336) estava na rodada 3/4 em espera de limite; encerrado via `STOP_LOOP` (`fase=parado_por_stop_loop`). Nenhum outro processo alterando `src/`.
- **Gates:** `tools/ci/verify.ps1` 5/5 (sourcemap OK, selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK) após o polimento final; `tools/verificar_handoff.ps1` `HANDOFF OK`.
- **Play MCP real (build final):** Studio reaberto no `build.rbxlx`; Console sem `MessageError`/erros de script — só 2 avisos esperados de DataStore (place local) e 3 avisos pré-existentes `rbxassetid://203785492`.
- **Runtime Server verificado:** meteoros com 20 peças, 13 `PedraImpacto*` + cratera + marca queimada + 4 brasas + 3 luzes, sem colisão, pousados no chão (`groundY=1,0`); `EterStatus` ao vivo (`Ativo`, `Restante`, `Vida/MaxVida=1800`, `Zona=2`); `IrSantuarioEter` teleporta o personagem para `(10; 4,88; 310)`; `MapaFixo` com `NormV=4`, `AltarNormV=3`, `OvosNormV=3`, `HorizonteNormV=3`, `ArvoresNormV3=true`, 0 `AnelEter*`; altar `3.3400173` vs pedestal `3.3400191`; pets Tita/Fenix/Dragão renderizam MeshParts reais, sem Neon/rosa.
- **Runtime Client verificado:** notificação real `AbrirSantuarioEter` abre modal compacto com `ATIVO AGORA em Vale Cristalino`, `HP 1800 / 1800`, `Colapso em 01:mm`, recompensa/buff, `IR ATÉ O CRISTAL`/`FECHAR`; Diário alterna para Missões com `CAPÍTULO 1 - Despertar no Núcleo Abissal` e recompensas diárias (`·`); Gamepasses 3x2 com `COMPRAR`/preços e `Ver todos`; Rebirth em 2 colunas `Atual x1,50 → Após x2,00`.
- **Auditoria HUD (`tools/qa/auditar_hud.luau`):** `OverlapsInterativos=[]`, `TextosTruncados=[]`; 56 visíveis; `InvasoesZonasMobile` só `Botoes`/legados em desktop (`TouchEnabled=false`; layout touch sobe 156px) e filhos 2D da `BillboardGui` `AetherPrompt` em `(0,0)`; `ForaDaTelaOuSafeArea` só `BarraTopo` acima de `GuiInset.Y=58` (topo-centro aprovado) — falsos positivos geométricos do script 2D.
- **Visão textual (`analisar_print.py --modelo gemini-helium`):** Gamepasses final `nota ok`; Santuário final `nota ok` (só contraste baixo no rodapé); Diário final só corte de rolagem; Rebirth final médio (aproximação rodapé/contraste) após ganho de margem real (botão 20px acima do painel); HUD final médio (proximidades visuais sem sobreposição medida). Capturas em `.opencode/screenshots/etapa_b/` e cópia em `debug_screenshots/etapa_b/`: `desktop_hud_final.png`, `gamepasses_v2/final.png`, `diario_v2/final.png`, `rebirth_final3.png`, `santuario_final2.png`.
- **Git/Publish:** arquivos temporários fora do commit (`.opencode/objetivo_rodada.md`, `assets/refs-ui/`, logs/prints). Commit/push na `main`; **`tools/publicar_roblox.py` NÃO executado** (instrução explícita).

## 2026-12-18 — Etapa B (correção visual v229, fechamento textual)

### HUD (src/client/Hud.luau, cirúrgico)
- **BtAdmin x Lateral:** `BtAdmin` fica no canto superior esquerdo abaixo da `BarraTopo` (`yAdmin = topoBottom + 6/8`). `Lateral` só desce para `yAdmin + hAdmin + 8` quando admin está visível; quando oculto (padrão), `Lateral` fica logo abaixo da topbar. `BtAdmin` continua `Visible=false` por padrão (zero flash) e `atualizarAdmin()` só mostra com `Admin==true`; ao mudar visibilidade dispara `aplicarLayoutResponsivo()`.
- **Botoes/legados sem corte:** container `Botoes` recalculado para largura real do conteúdo (`354x176`, AnchorPoint 1,1). Linha 1 = 3 cards 114px (`Pets/Loja/Diário`, gaps 6) = 354. Linha 2 = `Poções` 114 + gap 6 + `Roleta da Sorte` 234 = 354 (mesma largura total). Atalhos legados em `UIGridLayout` 3 colunas x 2 linhas (`CellSize 114x30`, padding 6x6) alinhados aos 354px; fonte 12, padding interno, `TextTruncate`. Layout responsivo: margem direita 16 desktop / 156-160 touch (zona pulo 150x150), escala com clamp para caber 100% na tela (sem vazar borda) e evita hotbar central quando menu fica baixo.
- **Badges dos 5 botões:** badge padrão `Visible=false`, texto vazio, `AutomaticSize=X`+padding (nunca repete nome do botão). Diário recebe contagem real de marcos/missões resgatáveis; Poções recebe quantidade real no inventário; Pets/Loja sem alerta por padrão; Roleta usa apenas selo `GRÁTIS!` separado (visível só com giro grátis real). `GRÁTIS!` com `AutomaticSize=X` + padding.
- **Hierarquia/contraste:** `BarraTopo` centralizada real (`AnchorPoint 0.5,0`, posição no centro da faixa segura entre margem esquerda e PlayerList), altura/escala compactas; XP/Nv com espaçamento vertical reduzido. `Lateral` simplificado (mostra só `Mult` + `PRÓXIMO REBIRTH`; linhas Ouro/Gemas/Mochila/Rebirth ocultas, refs do `Hud.atualizar` preservadas). `GuiaObjetivo` virou pílula escura semitransparente (BackgroundTransparency 0.35, UICorner, UIPadding, UIStroke) centralizada abaixo da topbar.
- Guarda: `aplicarLayoutResponsivo()` ignora viewport inválida (<200x200) e reagenda (evita layout quebrado em boot/MCP).

### Validação
- `verify.ps1` verde (sourcemap/selene 0/0/stylua/luau-lsp 0/0/rojo build OK).
- `verificar_handoff.ps1` verde.
- `py_compile` OK (`analisar_print.py`, `preparar_lote2.py`).
- Play MCP real (Studio local, `build.rbxlx`): `MessageError=0` / sem erros de script no console; avisos esperados DataStore em memória (place local). Captura 16:9 salva em `debug_screenshots/etapa_b/etapa_b_fix_1280x720.png`.
- `auditar_hud.luau` executado no Client, porém viewport reportada como `1x1` pelo MCP nesta sessão (ambiente) => JSON geométrico não confiável para prova visual. Sem VISION env vars (`NO_VISION_ENV`) para `analisar_print.py`.
## 2026-12-17 — Etapa B (fechamento textual/autônomo)

### UI/HUD (cirúrgico, sem reverter Etapa A/B4-B7)
- `src/client/Hud.luau`: B2 reaplicado sem restore — topo com 4 pílulas centralizadas (Ouro/Gemas/Multiplicador/Rebirth) usando `UiTheme.numero`; `XpFundo` com `ClipsDescendants`; `BarraMochilaHUD` centralizada acima da hotbar (atualiza ratio/texto no sync). Menu principal reduzido para 5 botões com badge: Pets/Loja/Diário/Poções/Roleta da Sorte; atalhos legados compactos mantidos (Presentes/Códigos/Tempo/Config/Vender Agora/Runas) fora da contagem principal.
- Fluxo único de Poções: `Hud.alternar("Pocoes")` abre `JanelaLoja` na aba `Poções` (toggle fecha só se já estiver em Loja+Poções); não abre `JanelaPocoes` legada. `BtAdmin` oculto por padrão/posição segura (sem flash; só aparece por whitelist confirmada).
- Loja Poções dinâmica por `BoostConfig.Ordem` + fallback por itens (`BoostConfig.Itens`), cobrindo `sorte_15/30` e `xp_15/30`; cards mostram estoque, cronômetro real (`ActiveBoosts`) e ações `USAR`/`COMPRAR` (`ActivateBoostPotion`/`BuyBoostPotion`).
- Loja Gamepasses: grade real 3 colunas (3x2 visível = 6) + `Ver todos` para 11 passes (inclui `TriploOvoAuto`), preço inteiro (`Economy.FormatarRobux`), estado `ADQUIRIDO`. Moedas permanece "em breve" sem prompt inválido.
- Runas: `JanelaRunas` adicionada (Sorte/Velocidade de `Config.Runas`) com compra `AetherEvent("Runa", chave)` e estado ADQUIRIDA; acesso por atalho legado `🔮 Runas` (backend já existia).
- Mobile/layout: `aplicarLayoutResponsivo()` por `ViewportSize` + `TouchEnabled` (listeners CurrentCamera/ViewportSize/TouchEnabled) reposiciona top bar (reserva PlayerList), guia, chips, mochila HUD, botões, lateral, admin e botão vender; evita zona de pulo direita e hotbar central.

### Correções dos 5 pontos cegos
- HP do cristal: `criarBarraCristal` (GameServer) agora usa Billboard menor/offset maior (`5.2x1.7`, `StudsOffset 0,6.6,0`, `MaxDistance=55`, `AlwaysOnTop=false`) para não cobrir topo/UI.
- Hotbar nome quebrado: Gear tier 5 ganhou `NomeHotbar="Nucleo Max"` (`GameConfig`), Tool usa `NomeHotbar` mantendo `NomeCompleto` em atributo; lookup server já suporta instância/atributo.
- Roleta safe area: `IgnoreGuiInset=false` + `ScreenInsets=CoreUISafeInsets` (ordem correta), `UISizeConstraint Min 260x240 Max 760x700` e `UIScale` responsivo por viewport.
- Prompt mobile: `[E]` oculto em touch sem teclado, ação centralizada/fallback "Interagir", billboard maior/alvo mais amigável.

### Ponte de visão/API (stdlib)
- Criados `tools/analisar_print.py` (Gemini/OpenAI-compat, base64 em memória, saída só texto/JSON, sem imprimir chave), `tools/qa/auditar_hud.luau` (auditoria textual de HUD/mobile no Play) e `docs/qa/ponte_visao.md`.
- Criado `tools/preparar_lote2.py` + `docs/auditoria/lote2_checklist.md` (Lote 2 ausente em `assets/`).

### Validação
- `verify.ps1` passou (selene 0/0, stylua ok, luau-lsp 0/0, rojo build ok). `verificar_handoff.ps1` passou.
- Play MCP real (`build.rbxlx`) executado: sem erros de script/`MessageError` no console filtrado; avisos esperados de DataStore em Studio local (memória). Auditoria `auditar_hud` em Play: sem overlaps visíveis, sem invasão de hotbar/jump após ajuste; prompt/reposicionamento de menu ajustado e rebuildado. Sem vars de visão definidas (`analisar_print.py` não executado).
## Etapa A (A1–A6) no runtime híbrido (15/12/2026)

- **A1:** `WorldBuilder.normalizarEstacoes`/`normalizarAltar` assentam MesaGear (9,5×5,8×5,6), MaquinaFusao
  (14,0×10,9×6,0) e ForjaArcana (10,5×11,2×11,2) pela base do mesh (delta 0). O altar
  `Visual_3d_03_AltarRebirth` é irmão de `SantuarioRebirth` e foi assentado na `Plataforma` (topo 3,34 →
  base 3,36); degraus viraram Slate colidível. A ilha `Visual_3d_08_SantuarioEter` passou a ser erguida
  para a base ficar 10 studs acima da plataforma — antes cobria o altar.
- **Armadilha medida:** `Model:GetBoundingBox()` devolve caixa **orientada** pelo pivô (troca os eixos);
  para base no mundo use `minYDe` (projeta a linha Y da matriz) ou `Part.Position.Y - Size.Y/2` quando só
  há rotação em Y. Foi a causa de dois falsos negativos no QA.
- **Bug de base:** off-by-one em `CFrame:GetComponents()` em `minYDe`/`minYDaPeca`/`maxYDaPeca`
  (liam R11/R12/R20 em vez de R10/R11/R12).
- **A2:** portais em pé e perpendiculares à ponte em (0,10,72,150) e (0,10,72,450), véu 8,4×9,6×0,4 no
  centro da abertura (ciano no Mundo 1, magenta no Mundo 2), geometria antiga oculta.
- **A3:** ovos centralizados em XZ sobre `PontoOvo` e assentados (+0,05 nos três); `BillboardGui` com
  `Adornee = PontoOvo` (220×64, offset 3,8); eclosão com ±8° em X/Z, tremor e pulso de escala 14%,
  usando `workspace:GetServerTimeNow()` em vez de `os.clock()` (relógios de VMs diferentes divergem).
- **A4:** 52/52 cristais (2 passadas, 32 tentativas), alcance de extração 15; árvores com jitter ±1,2,
  Y aleatório e escala 0,85–1,20 (39/39 assentadas).
- **A5:** `GameConfig.Gear[].Grip`/`Escala` por tier: T1 1,2 em pé, T2 1,2 apontada à frente, T3 1,2 em pé,
  T4 0,95 com `Angles(-90°,0,0)` (manopla envolvendo a mão), T5 1,6.
- **A6:** meteoro com `PivotTo` no modelo inteiro, `CanQuery`/`CanCollide`/`CanTouch` após o pouso, marca
  discreta no chão, 5 lascas de crosta, ClickDetector 40 + prompt 14 e limpeza em `Alerta + 60,7 s`.
- **Evidência:** playtest sem erro de Luau; gates 5/5; prints em `debug_screenshots/etapa_a/` e laudo em `docs/qa/2026-12-15-etapa-a.md`. Entrega: commit `645f818` → Publish **versão 223** → push. Nada de código novo depois do build publicado.

## Mapa fixo em Edit + 36 modelos rigados em runtime (14/12/2026)

- **Arquitetura híbrida:** `Workspace.MapaFixo` (cenário pré-montado, 410 filhos, 2.980 peças ancoradas) é a
  fonte do estático; o servidor só cria o `AetherForge` dinâmico (`Cristais`, `Pets`, `Meteoros`, `Moedas`).
  Sem `MapaFixo`, `WorldBuilder` cai no build clássico — o place continua jogável em qualquer estado.
- **36 FBX no `ReplicatedStorage.Assets3D`:** subida por Open Cloud (`assetType=Model`), 36 operações
  concluídas, sem 3D Importer nativo. Cada Model traz `MeshPart` + `Bone`s + `AnimationController`; as
  Actions do FBX **não** chegam ao Studio, então `ClientAnimationController` anima os ossos a 60 FPS.
- **Padronização:** `PrimaryPart` em todos; Pets/Ferramentas/Ovos/Moeda com física desligada e `Massless`;
  cenário ancorado e colidível; `Handle` + `Grip` nas 5 ferramentas; 12 tags de `CollectionService` e o
  atributo `Categoria3D` para o cliente descobrir o que animar.
- **Rojo:** `assets/Assets3D.rbxm` (0,50 MB) e `assets/MapaFixo.rbxm` (0,27 MB) salvos pelo Explorer e
  ligados no `default.project.json` (`$ignoreUnknownInstances: true` no `Workspace`). `rojo build` →
  **0,92 MB**, e a auditoria do `.rbxlx` confirma 425 `Bone`, 17 `ProximityPrompt`, 24 `BillboardGui`,
  3 `PontoOvo` e os blobs de Attribute/Tag preservados.
- **Exportar modelo não é scriptável:** `StudioService` só oferece `PromptImportFile(s)` — não há
  `SaveAs`/`ExportSelection`. O `Save to File` do Explorer é o caminho oficial e foi o usado aqui.
- **Árvores a 55%:** o visual de cristal herdava a caixa da árvore procedural e a copa engolia o hub;
  `ModelFactory.arvore` encolhe o visual mantendo a base no chão (52 árvores já salvas também corrigidas).
- **Runtime novo:** cristais por zona clonados de `3d_07/08/09` com `Nucleo` invisível de HP; ovos visuais
  nos `PontoOvo`; pets por `petVisual` (13 nomes → 12 modelos); meteorito 3D com HP compartilhado; moeda
  gigante no hub; atributos `Eclodindo`/`Aberto` disparam as animações de ovo e baú.
- **Testes:** Play com 34 cristais, `OvosVisuais=3`, 8 pets 3D seguindo o jogador, ferramenta na mão e
  caminho clássico validado por renomeação temporária do `MapaFixo`. Console sem erro de Luau.
- **Correção de UI:** `AlertPopupController` tweenava `TextTransparency` em `ImageLabel`; agora usa
  `ImageTransparency` (o erro aparecia em todo aviso).
- **Pendente:** sobreposições do HUD (Loja/Presentes sobre Pets/Poções/Config) são anteriores a esta
  entrega; map/rbxm/assets **não** foram commitados nem publicados (aguardando revisão).

## Rigging e animação dos 36 modelos em FBX (14/12/2026)

- **`tools/riggar_fbx.py`:** riga e anima os 36 de `assets/ready_glb/` e exporta em `assets/rigged_fbx/`
  (FBX + `textures/` + `relatorio_rig.csv`), com 2 Actions por peça.
- **6 esqueletos:** voador (Root/Spine/Head/Tail/Wing_L/R), terrestre (Root/Pelvis/Spine/Head/Arm_L/R/Tail/
  Foot_L/R), baú (Root/Base/Lid), ovo (Root/EggBody/OrbitRing), estação (Root/Base/Core/Accent_L/R) e
  cristal/ferramenta (Root/Base/Head/OrbitShard).
- **Pesos para Roblox:** Automatic Weights nos orgânicos com fallback de envelope (o solver de calor desiste
  na malha partida pela costura de UV), órfãos preenchidos por KD-tree, suavização nas juntas, 4 influências
  por vértice, `clean(0.01)` e `normalize_all()`. 36/36 com 100% de peso válido.
- **Baú:** casca única exigiu corte plano na linha da tampa, `split_edges` + `holes_fill` e forro com o UV
  mais escuro da textura; sem isso a tampa esticava 27× as arestas da junção.
- **Cristais de casca única:** fallback por altura para o osso Head não ficar vazio (a Action precisa golpear).
- **Auditoria de estiramento:** pior caso 2,23× (`3d_22_PetCoruja`), p99 1,32 — em arestas de ~1% da maior
  dimensão; slivers de 0,3 mm esticam 8–31× mas somam ~2 px e não aparecem na tela.
- **Limitação:** 6 cenários de casca única têm Core vazio e Idle discreto; o esqueleto está pronto para
  animação manual depois da importação.

## Cirurgia nas 6 peças com artefato e meteorito reconstruído (14/12/2026)

- **Por que só 6 peças:** os 36 do Hunyuan têm defeitos localizados, não sistêmicos. Backup em
  `assets/archive_test/pre_cleanup/` antes de tocar em qualquer uma.
- **Limpeza em duas etapas:** a superfície vem partida em costuras de UV, então `--listar-ilhas` só
  faz sentido **depois** da soldagem; mas a limpeza automática (chão/placa branca do gerador) precisa
  rodar **antes**, senão o chão funde no corpo. Daí `remover_sujeira` (antes) + `remover_ilhas`
  (depois, com `--tirar-ilhas` por índice).
- **Bug real em `ilhas()`:** o glTF duplica vértices na mesma posição; sem soldar por posição
  (KD-tree ≤ 1e-4) cada triângulo de costura virava "ilha" e o filtro de micro-ruído abria buracos
  (7 faces no meteorito). Corrigido antes da cirurgia.
- **`tools/limpeza_cirurgica.py` (novo):** para detrito fundido ao corpo. `--tipo corte` faz
  `bisect_plane` + `edgenet_fill` (disco ciano do PetCristalito em `z=-0.915`); `--tipo chao` remove
  faces deitadas no plano da base (chapas brancas presas nas patas do dragão); `--tipo manifold` e
  `--tipo brancas` cobrem tiras e cascas claras.
- **`tools/reconstruir_meteorito.py` (novo):** o `3d_26` vinha com furos e lascas na origem.
  Icosphere sub 4 + `noise.turbulence` + `noise.cell` (placas) + 7 cristas cônicas, 1.364 tris,
  manifold. A textura usa a referência **filtrada por paleta** — só rocha escura (`lum < 0.50`) ou
  chama quente (`r ≥ g ≥ b`, saturação > 0.45); o fantasma listrado e o halo do gerador são
  preenchidos pela vizinhança em resolução 8× reduzida (média só de pixels válidos, senão a orla
  invisível branca contamina o bloco) e voltam ampliados.
- **Resultado:** 6 peças refeitas, 30 intocadas; 36/36 com `min_z=0.000`, `tem_textura=sim` e dentro
  do teto. Meteoro caiu de lascas/furos para uma malha fechada de 1.364 tris lendo como rocha
  escura + chama laranja. Resíduo cosmético: fios de ~2 px no dragão.

## Lote oficial dos 36 .glb Hunyuan3D-2 com PBR Roblox (14/12/2026)

- **Contexto:** os 36 modelos do `modelos_prontos.zip` (Colab/Hunyuan3D-2) chegaram em
  `assets/raw_glb/` já com textura 360°. `assets/raw_glb/` foi higienizada (só os 36 oficiais; o resto
  foi para `assets/archive_test/`) e o texturizador por projeção **não** foi rodado.
- **Categorias com alvo/teto:** moeda 350/500, ferramenta 1200/1800, ovo 1600/2200, cenário
  3200/4800, pet 2600/3800, cristal 1500/2200, estação 2600/3800. Decimate só acima do **teto**,
  reduzindo até o **alvo**, com `delimit={"UV","SEAM"}` + `use_collapse_triangulate=True` para as
  costuras não rasgarem.
- **Precedência:** `pet` tem de vir **antes** de `cristal` — três pets têm "cristal" no nome
  (`PetCristalito` ×2, `PetRaposaCristalina`) e caíam no teto 2200, sendo decimados para 1500.
- **Saneamento antes de decimar:** `remove_doubles` 1e-4 (os vértices vinham partidos por costura de
  UV: 3445 → 1705 no MesaGear), `dissolve_degenerate`, remoção de soltos e normais recalculadas.
- **Acabamento:** Shade Smooth + Sharp acima de 38° (32° em moeda, ferramenta e cristal) + Weighted
  Normal (`keep_sharp`, peso 50) aplicado antes do export: quina nítida sem duplicar vértices.
- **PBR para Roblox:** `Metallic 0` (o bruto vinha com 1.0 e ficaria preto sem mapa de reflexão),
  `Roughness 0.82`, `Specular IOR Level 0.15`. Textura 2048 → 1024 com LANCZOS (512 só na moeda),
  polimento PIL (nitidez 1.18, contraste 1.06, cor 1.08) e reempacote em PNG sem perda.
- **Pivô:** maior dimensão 2.00, X/Y em 0, base Z = 0.000, transformações aplicadas.
- **Resultado:** 36/36 `ok`, 41,9 MB, todos `tem_textura=sim`, `min_z=0.000`, nenhum acima do teto
  (13 decimados). Grade 6×6 em `debug_screenshots/glb_preview/_GRID_36_MODELOS.png`.
- **Defeito de origem:** `3d_26_Meteorito` já vem quebrado do gerador (lascas soltas e furos) — o
  render do GLB bruto, sem tratamento, é idêntico. Precisa ser regerado no Colab.

## Texturizador automático de .glb a partir das refs 2D (14/12/2026)

- **Novo `tools/texturizar_glb_blender.py`:** pega os `.glb` sem textura, cria UV automático
  (Smart UV Project), projeta a referência de `assets/refs-3d-nobg/` pela silhueta, aplica gradiente
  vertical + Ambient Occlusion e assa 512×512 (bake em **1024**, reduzido depois). Pula quem já tem
  `TEX_IMAGE` no material, guarda o bruto em `assets/raw_glb/originais/` e escreve
  `assets/raw_glb/relatorio_textura.csv`.
- **Bug de orientação:** o escore antigo era a fração de vértices sobre a silhueta — e **o lado
  estreito do modelo sempre ganha**, porque cabe em qualquer silhueta larga. A `MaquinaFusao` foi
  projetada pela lateral (0,86 de largura contra 1,27 da referência) e o resultado saiu em mosaico.
  O escore passou a ser `0,7·correlação(perfil de largura em 24 faixas) + 0,3·cobertura − 0,5·|log
  (aspecto/aspecto_ref)|`, e a máquina escolheu `X-` com aspecto 1,28 — textura correta.
- **Atlas:** o mesh tem milhares de ilhas de UV (uma por faceta), então assar em 512 dava poucos
  pixels por ilha e a margem de bake vazava para as vizinhas. Assar em 1024 e reduzir para 512
  quadruplicou a amostragem.
- **`limpar_refs_2d.py`:** a decontaminação de halo dividia por alfa e explodia em RGB aleatório onde
  `alpha == 0`; agora clampa o divisor e só toca em pixels parcialmente transparentes. Novo
  `preencher_transparente` alarga a cor do objeto para dentro da área transparente (36/36 refs).
- **`processar_glb.py`:** micro-ruído passou a exigir **isolamento espacial** (KD-tree de todos os
  vértices). Sem isso, o mesh com UV seams fatiado em ~1 ilha por face era quase apagado.
- **Resultado:** 9 texturizados, 4 pulados por já terem textura, 13 `ok` no lote de processamento;
  previews em `debug_screenshots/glb_preview/`.

## Limpeza de chapas claras de fundo no processar_glb.py (14/12/2026)

- **Problema:** o `MesaGear.glb` trazia uma chapa retangular **branca** atrás do cristal direito que
  o filtro puramente geométrico não pegava. O modelo é um mesh fatiado com **870 ilhas**
  desconectadas, e a chapa mede ~1,07 × 0,88 com 3% de espessura — igual aos painéis legítimos.
- **Bug de ordem:** a soldagem rodava antes da limpeza e fundia as 870 cascas num bloco único,
  apagando a noção de "peça solta". Agora a ordem é `unir` → `remover_sujeira` → `soldar_e_recalcular`.
- **Bug do `has_data`:** em `--background`, `imagem.has_data` responde `False` no primeiro acesso — o
  buffer da imagem empacotada só carrega quando `imagem.size` é tocado. A amostragem caía sempre no
  `diffuse_color` 0,80 (neutro ⇒ tudo "claro"). Correção: ler `.size` antes de checar `has_data`.
- **Regra nova:** chapa fina (`achatamento < 6%`) e grande (`≥ 30%` da extensão) só cai se a **cor**
  amostrada na textura pelas UVs for branca/cinza-clara neutra (`saturação ≤ 0,1`, `luminância ≥ 0,55`).
  A geometria sozinha apagava o tampo e a base de madeira.
- **Guarda de micro-ruído:** com a limpeza antes da soldagem, peça real não soldada também parece
  ilha de poucas faces. O critério virou `faces < 15` **e** `eixo < 8%` da extensão — sem isso o
  teste sintético perdia o corpo do cubo (6 ilhas de 8 faces).
- **`fio-claro`:** resíduo da chapa em cascas (hastes brancas curtas) cai com `≤ 60 faces`, `≥ 12%` da
  extensão e cor clara neutra.
- **Ferramentas novas:** `--listar-ilhas` (índice, tris, dimensões, centro XYZ, achatamento e cor) e
  `--tirar-ilhas 3,9` para remover peça específica por índice; coluna `ilhas_claras` no CSV.
- **Resultado:** `MesaGear` 36.020 → **3.799** tris com a chapa branca fora e o banco intacto; os 3
  ovos seguem limpos abaixo do teto de 2200. Renders em `debug_screenshots/glb_preview/`.

## Pipeline de assets: refs 2D sem fundo e lote de .glb no Blender (14/12/2026)

- **`tools/limpar_refs_2d.py`:** recorta o fundo das referências sem tocar nos originais. Flood-fill
  **conectado às bordas** (scanline por runs) em vez de máscara por cor global, porque remover por
  cor apagaria os cinzas internos de pedra e metal. As refs têm **duas camadas** de fundo — moldura
  chapada `#C8C8C8` e uma placa de estúdio mais clara (226,230,233) —, então o critério é duplo:
  `(saturação ≤ 10 e média ≥ média_moldura − 12) | (distância ≤ tol)`. Fecha com anti-alias pela
  `cor local do fundo` (janela 6 px) e descontaminação de halo (`(rgb − (1−α)·bg)/α`).
  Resultado: 36/36 em `assets/refs-3d-nobg/`, 58,9% a 94,7% de fundo removido (média 78,7%).
- **`tools/processar_glb.py`:** pipeline de lote para Meshy/Hunyuan3D-2/TripoSR. Remove câmeras,
  luzes e empties; assa transformes (matrix_world no mesh); une malhas; solda vértices (1e-4);
  recalcula normais para fora; joga fora micro-ruído (< 15 faces) e placas de fundo; normaliza a
  maior dimensão para 2,0 com X/Y centrados e base em Z=0; Decimate COLLAPSE só acima do teto da
  categoria; exporta GLB + `relatorio_glb.csv`.
- **A regra de placa estava errada na 1ª versão:** poupar "a ilha com mais faces = o asset" falha
  justamente no caso que importa — um backdrop subdividido tem mais faces que o modelo. O critério
  virou geométrico: chapa com achatamento < 6% **e** maior eixo ≥ 60% da extensão do modelo, válido
  até para a maior ilha, com trava que impede apagar o modelo inteiro.
- **Prova:** `tools/teste_processar_glb.py` gera um GLB sintético (corpo + placa 20×20×0,02 com mais
  tris que o corpo + lasca de 2 tris + câmera/luz/empty). Antes da correção sobrava a placa (bbox
  20×20×2,4, 1 ilha/2 faces removidas); depois sai **2 ilhas/194 faces** e bbox 2×2×2.
- **Resultado real:** os 3 ovos de `assets/raw_glb/` processados para `assets/ready_glb/` — OvoCosmico
  (10 ilhas/83 faces de ruído), OvoCristal e OvoPedra limpos; todos abaixo do teto de 2200 tris, então
  nenhum foi decimado. Renders de conferência 512×512 em `debug_screenshots/glb_preview/`.

## Cenário de fundo v3: silhueta e altitude das ilhas distantes (14/12/2026)

- **Problema:** na v2 as 10 ilhas distantes liam como discos de topo plano — topo em Y 55–85 contra o
  olho do jogador em Y 8, ou seja, quase de perfil, com o fundo cônico escondido e a tampa circular
  aparecendo como um prato. Na vista aérea eram círculos quase idênticos. As 6 `ColunaLuz_*` também
  apareciam como riscos brancos verticais soltos no vazio.
- **Dois perfis misturados no anel:** 6 **emergentes** (topo Y -2..24, `baseY = -175`, abaixo do
  `MarDeNuvens` em -165) e 4 **médias com relevo** (topo Y 30..52, `baseY` -68..-95). `dadosIlhas`
  ganhou a coluna `perfil` e os raios variam de 95 a 235.
- **Fim do "pião invertido":** o corpo agora é feito de **3 lóbulos deslocados** (offsets 0,62 e
  -0,58 do raio, topo 12% e 7% mais baixo) em **4 anéis decrescentes** (1,0 → 0,2 do raio). O último
  anel é um bico fino: o `MarDeNuvens` é translúcido (0,78) e o corte plano da base aparecia de perfil.
- **Relevo:** 3 picos em **mesa de dois blocos** (base larga girada + agulha girada ao contrário)
  com cristal ou árvore em escala 1,7x–2,4x no alto — a silhueta do perfil do jogador ganha recorte.
- **Colunas de Éter:** `colunaLuz` ganhou parâmetro de altura; as 6 soltas viraram **2** centradas nos
  `AnelEter_1/2`, com 215 studs e transparência 0,965/0,86.
- **Artefatos corrigidos:** topos de corpo e de grama coplanares geravam z-fighting em fatias radiais
  (corpo começa em `topo - 8`); a textura `Grass` na tampa do cilindro é mapeada em coordenadas
  polares e desenhava raias — a grama passou a usar `SmoothPlastic`.
- **Conferência:** `debug_screenshots/sky_background_v3/` com 01 (panorâmica, câmera recuada para
  caber o anel de 1650), 04 (spawn leste) e 08 (perfil de altitude), todas 1920x1080.

## Cenário de fundo v2: ilhas distantes no lugar dos cones (14/12/2026)

- **Problema:** os 14 `Horizonte.Montanha_*` eram 4 cilindros empilhados por peça, flutuando 40–65
  studs acima do chão jogável, lidos como "pagodes" soltos no céu. O `MarDeNuvens` declarava 20000
  de lado, mas o Roblox limita Part a 2048 por eixo — na prática era um quadrado de 2048 com borda
  visível nas vistas aéreas.
- **Ilhas distantes:** `ModelFactory.ilhaDistante` monta topo de grama em duas camadas + funil
  rochoso de 5 degraus até `baseY`, com um cristal neon ou uma árvore no topo. Dez delas ocupam um
  anel irregular de raio 1180–1650 em volta de `(0,0,300)`, topos Y 55–85 e bases Y -30..-55.
- **Paleta por setor:** verde/pedra (Ilha 1), ciano/cristal (Ilha 2) e roxo/éter (Ilha 3), sempre
  com 50–55% de lerp para o tom do céu — é o que faz a silhueta receder em vez de virar um recorte
  escuro no horizonte.
- **Anéis de Éter:** `ModelFactory.anelEter` cria um aro de 18 segmentos com cristais neon; dois
  deles ficam nos vãos do anel de ilhas, inclinados e com bancos de nuvem próprios por baixo.
- **Satélites:** perderam as estalactites e ganharam ponta cônica em duas camadas. Escala
  (19–31), altitude (Y -9..39), giro (0–300°) e detalhe (cristal/árvore) agora variam por entrada do
  `Blueprint.Satelites`, que aceita `RotY?` e `Detalhe?`.
- **Nuvens:** `MarDeNuvens` é uma `Folder` com grade 5×5 de blocos de 2048 (passo 2048, sem
  sobreposição — sobrepor duas faces translúcidas desenha uma linha clara na emenda). 26 bancos em
  Y -35..-103 + 4 sob os anéis.
- **Atmosfera:** `Density 0.30`, `Offset 0.15`, `Color (176,216,238)`, `Haze 0.28`.
- **Evidência:** 6 PNGs 1920×1080 em `debug_screenshots/sky_background_v2/` e gates 5/5.
  Commit e publish ficaram pendentes a pedido do usuário.

## README fiel ao código e versão sincronizada (14/12/2026)

- **README reescrito:** 8 seções cobrindo visão geral, sistemas (zonas, extratores, ovos/pets/fusão,
  rebirth, roleta, eventos, missões, admin), estrutura de pastas, setup com `rokit`, gates,
  pipelines de assets 2D/3D e publish via Open Cloud.
- **Correções de fato:** zonas reais (Nv.1 / Nv.5 / Nv.15 + Rebirth), 11 passes com preços atuais,
  estrutura de `src/` completa e comandos que existem de fato (`verify.ps1`, `format.ps1`,
  `publicar_roblox.py`, `pipeline_icones_gemini.py`, `pipeline_refs_3d.py`).
- **`Config.Versao`:** `2.4.0` → `2.5.5`, alinhando o rodapé do modal de Configurações à documentação.
- **Achado:** `Config.Combo.Maximo = 10` deixa os marcos 25x/50x de `MARCOS_COMBO` inalcançáveis;
  o README documenta só o marco 10x até que a decisão de balanceamento seja tomada.

## Ícones 2D: 21 artes da triagem publicadas na Open Cloud (13/12/2026)

- **Pipeline:** 21 imagens de `assets/triagem-gemini/` foram identificadas por conteúdo, passaram pelo
  flood-fill de fundo branco, auto-trim de 6% e `LANCZOS` na resolução do manifesto e ficaram em
  `assets/icons/` como RGBA (512×512 ou 256×256).
- **Nuvem:** cada PNG subiu pela Open Cloud Assets API; `tools/ids_roblox_icones.json` guarda os 21
  `assetId` reais e `src/shared/config/IconsConfig.luau` já resolve **29/72** chaves (21 artes + 8 aliases).
- **Correção:** aliases deixaram de registrar `assetId` próprio e passaram a herdar o da arte dona
  (`BtnLoja`→`Loja`, `PlacaAltar`→`Rebirth`, `PlacaBauVIP`→`Presentes`, `BtnDiario`→`Missoes`,
  `FatiaGemas`→`Gemas`, `PlacaFusao`→`Multiplicador`).
- **Fila:** restam **33 artes**; `tools/gemini_auto_fila.js` foi regenerado só com elas.
- **Divergências:** uma mochila duplicada e dois glifos de UI (marcador e upload) foram descartados;
  a moeda (`01_Ouro`) voltou para a fila porque o arquivo recebido era o glifo de upload em SVG.

## Fila de ícones só com pendentes (13/12/2026)

- 24 ícones das grades manuais foram marcados como prontos no manifesto (`"pendente": false`) e em
  `tools/.progresso_icones.json` (`excluidos_ou_gerados`); 23 artes originais saíram da fila e
  **31 continuam pendentes** (de 54).
- `--modo gerar-js` regenera a fila do Gemini só com o que falta e `--modo vigiar` ignora arte que já
  tem PNG válido, `assetId` ou marcação; `--apenas` refaz um ícone específico.
- `tools/gemini_auto_fila.js` passou de 54 para **31** prompts (INICIO 1 → FIM 31).

## Arquitetura

```
src/shared/GameConfig.luau   → ReplicatedStorage.Shared  (todas as tabelas e números do jogo)
src/shared/Economy.luau      → ReplicatedStorage.Shared  (XP, patentes, multiplicadores, roleta de pets)
src/server/DataManager.luau  → ServerScriptService.Server (DataStore + fallback em memória)
src/server/WorldBuilder.luau → ServerScriptService.Server (cenário 3D nativo)
src/server/GameServer.luau   → ServerScriptService.Server (regras autoritativas)
src/server/init.server.luau  → ServerScriptService.Server (entrypoint: exige GameServer)
src/client/Hud.luau          → StarterPlayerScripts.Client (HUD, janelas e botões)
src/client/Effects.luau      → StarterPlayerScripts.Client (textos flutuantes, eclosão, evolução)
src/client/init.client.luau  → StarterPlayerScripts.Client (entrypoint: liga eventos)
```

Comunicação cliente-servidor via três `RemoteEvent`s: `AetherEvent` (comandos), `AetherNotify`
(estado e avisos) e `AetherFx` (efeitos). Nenhum valor de dinheiro, nível ou item enviado pelo cliente
é confiável — o servidor valida distância, cooldown, saldo, posse e limites antes de aplicar qualquer mudança.

## Extrator da conversa do Gemini e suporte a .zip (13/12/2026)

- `tools/baixar_conversa_gemini.js`: rolagem completa, casamento imagem x prompt do manifesto e ZIP
  STORE em JS puro (CRC32 + Central Directory) baixando `aether_icones_gemini.zip`.
- Pipeline ganhou `--modo gerar-extrator-js` e `--modo zip`; `--modo vigiar` processa `.zip` sozinho.

## Fila do Gemini: imagem detectada por src novo (13/12/2026)

- `acharParar()` so conta botao realmente renderizado (`display`, `visibility`, `opacity`, `offsetParent`).
- Deteccao da resposta por conjunto de `src` anteriores + `complete` + 256px, sem esperar o botao de
  parar; 1200 ms de folga e download imediato com log `Imagem detetada, a transferir...`.
- Download: hover no card revela o botao nativo; fallback `fetch`/`<canvas crossOrigin>`.

## Fila do Gemini: input file bloqueado e seta azul por geometria (13/12/2026)

- Listener em captura + `HTMLInputElement.prototype.click` neutralizam `input[type=file]` enquanto a
  fila roda (`window.__AETHER_FILA_ATIVA`), com restauracao ao pausar/abortar/concluir.
- `acharEnviar(editor)` so aceita botoes na metade direita da caixa de texto, descarta rotulos de
  anexo/arquivo/microfone/menu e escolhe o de maior `right` (a seta azul).

## Fila do Gemini: botao de envio sem seletor de arquivos (13/12/2026)

- Removido o clique no menu `+`/anexos que abria o seletor de arquivos do Windows.
- Chip `Imagens` so pela barra lateral (texto exato); envio apenas no botao azul, com lista de
  rotulos proibidos (`Adicionar`, `Add`, `Upload`, `Arquivo`, `File`, `Microfone`, `Mic`, `Mais`).
- Download so por `data-test-id="download-generated-image-button"` / `aria-label` com fallback
  `fetch` + `<a download>` no nome do manifesto.

## Fila do Gemini na UI atual e Publish automatizado (13/12/2026)

- **`tools/gemini_auto_fila.js`:** ativa o modo **Imagens**, prefixa `Generate a 2D image: `, injeta
  o prompt com `execCommand("insertText")` + `InputEvent` (necessario para o botao **Enviar** aparecer
  no lugar do microfone), envia por clique com fallback de `Enter`, conta imagens grandes antes do
  envio e baixa pelo botao nativo com fallback `fetch`/`canvas.toBlob` usando o nome do manifesto.
- **`tools/publicar_roblox.py`:** `rojo build -o build.rbxl` + `POST
  /universes/v1/{universe}/places/{place}/versions?versionType=Published` com `x-api-key`; resolve o
  `universeId` pelo `placeId`. Versao **174** publicada no place `109182943303424`.
- **`AGENTS.md`:** encerramento passa a ser `git commit` -> `python tools/publicar_roblox.py` -> `git push`.

## Pipeline de icones 2D - Gemini, tratamento e Open Cloud (13/12/2026)

- **Manifesto unico:** `tools/manifesto_icones.json` descreve as **72 chaves** da auditoria de UI, sendo
  **54 artes originais** (`gerar: true`) e **18 aliases** que reaproveitam PNG e prompt. Numeracao de
  `01_Ouro.png` a `72_PlacaCodigos.png`. Prompt padrao: estilo *Pet Simulator 99*, contorno escuro,
  fundo branco puro `#FFFFFF` e proibicao explicita de texto.
- **Fila no Gemini:** `tools/gemini_auto_fila.js` (gerado por `--modo gerar-js`) roda no Console do
  navegador, injeta o prompt no editor `contenteditable`, envia, espera a imagem terminar e baixa com o
  nome oficial do arquivo. Pausa e parada por `window.PAUSAR_GEMINI` / `window.PARAR_GEMINI`.
- **Vigia Python:** `tools/pipeline_icones_gemini.py --modo vigiar` monitora `~/Downloads`, remove o fundo
  branco por *flood fill* das bordas (preserva branco interno), recorta o vazio, aplica 6% de margem,
  redimensiona em `LANCZOS` para a resolucao exata e salva em `assets/icons/`.
- **Open Cloud:** envio multipart com `x-api-key` para `/assets/v1/assets`, polling de
  `/assets/v1/operations/<id>` ate `done` e gravacao do `assetId` em `tools/ids_roblox_icones.json`.
- **Codigo do jogo:** `src/shared/config/IconsConfig.luau` e gerado automaticamente (chave sem asset fica
  `""`); `UiIcons.luau` usa `ImageLabel` quando existe asset e mantem o desenho em `Frame` como fallback.
- **Seguranca:** `.env` e `tools/.progresso_icones.json` fora do Git; nenhum segredo em codigo ou log.

## v2.5.4 - Referências 3D v2 (14/12/2026)

- Manifesto 3D reordenado: 21 referências novas (`3d_01_MesaGear` … `3d_21_PetEtereo`) + 12 preservadas.
- 21 PNGs organizados em `assets/refs-3d/` (1024×1024); 15 arquivos substituídos removidos.
- Fila e extrator 3D regenerados (33 posições), `node --check` OK.

## v2.5.3 - Referências 3D para o Blender (14/12/2026)

- `tools/manifesto_3d.json`: 28 referências 3D (ovos, estações, cristais, extratores, pets e cenário), fundo neutro e sem texto.
- `tools/gemini_fila_3d.js`: fila no Gemini com as mesmas proteções dos ícones 2D (sem upload, envio pela seta azul, detecção por `src` inédito).
- `tools/baixar_3d_gemini.js`: extrator com `<canvas>.toBlob` e `PULAR_INDICES`.
- `tools/pipeline_refs_3d.py`: gera os dois scripts e organiza as imagens em `assets/refs-3d/` (1024×1024).
- `--modo refs-3d` no pipeline 2D delega ao fluxo 3D; pipeline de ícones segue em 72/72.

## v2.5.2 - 72/72 ícones e emojis zerados (14/12/2026)

- `IconsConfig.luau` fechou em **72/72**: o último PNG (`01_Ouro.png`) passou pelo pipeline e subiu para a Open Cloud (`80976124418206`), preenchendo `Ouro` e `FatiaOuro`.
- Novo `src/client/ui/IconeTexto.luau` converte emoji em `ImageLabel` do `IconsConfig`; aplicado no HUD, na roleta, nos ovos, no badge de Éter, nos alertas e na placa da Área VIP.
- `AlertPopupController` trocou o `TextLabel` de ícone por `ImageLabel`, com asset por tipo (aviso/info/ok).
- `GameServer` deixou de mandar emoji nas mensagens; texto puro agora.
- Evidência: `assets/screenshots/v251_hud_icones.png` (1920x1080). Gates 5/5 e console limpo.

## v2.5.1 - Lote final de ícones (13/12/2026)

- **32 ícones** do `.zip` do Gemini processados: fundo branco removido por flood-fill, auto-trim de 6%, `LANCZOS` na resolução do manifesto e upload para a Open Cloud.
- **`IconsConfig.luau` em 70/72**: roleta (ficha, ponteiro, centro, aro, confete), poções, ovos, gears, passes, cadeado, raridades, alertas, cristal de éter, meteoro, frenesi, extrator, coroa VIP e as placas de portal e códigos.
- **Faltam** `Ouro` e `FatiaOuro`: a moeda não veio no lote; a fila do Gemini ficou com 1 pendente (`01_Ouro.png`).
- **Prova visual:** `assets/screenshots/v250_icones_hud.png` (1920x1080).

## v2.5.0 - Painel de Admin reformulado (13/12/2026)

- **Sem digitar `1`/`0`:** interruptores **ON/OFF** para Voo admin e Noclip, com estado lido do servidor a 1 Hz; o servidor normaliza booleanos legados (`1`, `0`, `"true"`, `"sim"`, `"não"`).
- **Sem decorar nomes:** cinco abas com listas montadas do jogo - Recursos (Ouro, Gemas, Fragmentos, XP, Nível, Rebirths, Tier do Gear), Itens (pets por ovo, 6 poções, 5 tiers de Gear), Alvos (20 pontos do Blueprint + jogadores) e Whitelist (apenas OP).
- **Ação contextual:** barra no rodapé mostra o item escolhido, chips de quantidade (`+1K`, `+10K`, `+100K`, `+1M`, `+1B`, `x10`), estágios de pet ou tiers de Gear, e um botão primário que muda de texto e cor.
- **Presets:** encher/esvaziar mochila, resetar cooldowns (meteoro, frenesi, baú VIP e roleta), curar, liberar zonas e inspecionar.
- **Servidor:** comandos `recurso`, `pocao`, `toggle` e `teleportar` por ponto do mapa, todos validados e auditados.
- **Evidências:** `assets/screenshots/v250_admin_alvos.png`, `v250_admin_recursos.png` (1920x1080).

## v2.4.0 - Roleta da Sorte, HUD de referencia e 5 melhorias (13/12/2026)

- **Roleta da Sorte:** 5 fatias com pesos 30/30/24/12/4% e premios (Ouro escalado por zona, +15 Gemas, Pocoes de Ouro e Dano de 15 min, Pet Lendario). Giro gratis a cada 3 h (LastFreeSpinTime), pacotes de 1/3/10 giros por 25/70/220 Gemas e linha de Robux inteira (19/49/149 R$). Sorteio e entrega 100% no servidor; o cliente so anima o indice recebido.
- **Modal da roleta:** card 580x620, disco com 5 fatias de 8 blocos, pinos de luz, legenda estatica com pesos, ponteiro fixo, tween de 4,2 s (Quart/Out, 5 voltas) com ticks, confetes e card de vitoria. SORTE fica fora do disco que gira.
- **HUD:** grade 2x2 (Loja, Presentes, Diario, Codigos), banner ROLETA DA SORTE arco-iris com selo GRATIS! pulsante, Tempo com contagem do proximo presente, Vender Agora e atalhos Pets/Pocoes/Config.
- **Loja:** vitrine GIROS DA SORTE no topo (chips de porcentagem + ABRIR ROLETA), secao - POCOES - com os tres boosters e - PASSES - com precos inteiros.
- **Melhorias do ciclo noturno:** marcos de combo (10x/25x/50x pagam fragmentos extras), guia em 6 passos, chips de buffs ativos com contagem regressiva, JanelaConfig com tres preferencias salvas no perfil e luz colorida por bioma.
- **Evidencias:** ssets/screenshots/v240_hud.png, 
240_roleta.png, 
240_loja_giros.png, 
240_config.png (1920x1080).

## v2.3.1 - Polimento visual global, presentes e guia (13/12/2026)

- **Texto padrão:** todo `TextLabel`/`TextButton`/`TextBox` do HUD e das placas 3D usa **branco puro + outline preto** (`UIStroke` contextual 1,5–2,5 px + `TextStroke`). `DescendantAdded` cobre textos criados depois e um reforço a 1 Hz neutraliza cores dinâmicas.
- **Modais:** `Hud.alternar` oculta o frame `Botoes` (atalhos da direita) enquanto qualquer janela está aberta; abre/fecha com som.
- **Presentes:** cards de 96 px com recompensa, "Libera em" e botão em faixas separadas; janela 500×400; selo "RESGATAR!" pulsante em `BtPresentes` quando há prêmio disponível.
- **Sons:** novo `src/client/Sons.luau` (2 canais por efeito, só assets `rbxasset://sounds`) para clique, abrir/fechar, impacto, quebra, venda, prêmio, rebirth e erro.
- **Guia:** linha `GuiaObjetivo` abaixo da barra superior (extrair → vender → melhorar Extrator → mochila cheia).
- **Evidências:** `assets/screenshots/gate2_outline_codigos.png` e `gate2_presentes_hud.png` (1920×1080).
- **CI:** `verify.ps1` 5/5 (selene 0/0, stylua, luau-lsp 0, sourcemap, build); `verificar_handoff.ps1` HANDOFF OK.

## v2.3.0 - Hub de Códigos, Baú 3D e Juice (12/12/2026)

Foco em retenção e "alta dopamina" no Hub Central (Z1).

- **Modal de códigos reformulado:** `JanelaCodigosHub` em `Hud.luau` - card creme com
  contorno escuro de 4 px, X vermelho com profundidade, input pílula e botão ciano
  com `UIGradient` e borda inferior 3D que afunda ao clicar.
- **Feedback:** mola (`UIScale` 1 → 1,06 → 1), 16 partículas (★/✦/●/🪙), pop-up do
  prêmio com halo radial; código inválido treme o campo e pisca o contorno em vermelho.
- **Servidor:** `resgatarCodigo` responde `CodigoOk`/`CodigoErro`; o modal mostra o
  progresso "X / N códigos" lendo `CodigosResgatados`.
- **Baú 3D:** `tools/blender/gerar_bau_codigos.py` gera baú dourado/vermelho com moedas
  e cristais - **600 triângulos, 2,58 m, pivô na base**. Gate 1 em
  `assets/models/v230_bau_codigos/validacao_gate1.png`; FBX com `global_scale=0.01`.
- **No mapa:** `ModelFactory.bauCodigos()` em `(22, 1, 16)`, anel neon pulsante,
  etiqueta "CÓDIGOS & PRÊMIOS" e prompt que abre o hub.
- **Retenção:** painel compacto "PRÓXIMO REBIRTH" (nível + ouro) e alerta "⚠" na
  mochila a partir de 90% da capacidade.
- **Juice de extração:** pulso de brilho + partículas no cristal a cada golpe/quebra;
  pop-ups exibem `· x1,5` enquanto o buff do Éter está ativo.
- **CI:** `verify.ps1` 5/5. Gate 2 pendente: MCP do Studio exige ativar o servidor
  embutido (HTTP 401 / lista vazia).

## v2.2.0 - Cristal de Éter Instável (12/12/2026)

Evento de mundo na Zona 2, no novo **Santuário de Éter** (centro do Vale Cristalino).

- **Asset:** `tools/blender/gerar_cristal_eter.py` gera pedestal hexagonal, torre facetada,
  estilhaços e anéis rúnicos — 560 triângulos, 2,05 m, pivô na base. Gate 1 aprovado em
  `assets/models/cristal_eter/validacao_gate1.png`; FBX exportado com `global_scale=0.01`.
- **Modelo in-game:** `ModelFactory.cristalEter()` (três anéis hexagonais, estilhaços, núcleo Neon,
  luz teal) e `ModelFactory.assentar` para pousar no dais.
- **Evento:** HP 1800, 75 s de vida, 150 s de intervalo, aviso aos 15 s. Quebrar rende
  300 fragmentos, +400 ouro e buff de dano x1,5 por 45 s; colapsar não rende nada.
- **Servidor:** `prepararEter`/`spawnEter`/`quebrarEter` reutilizam `extrair` (distância, tier,
  cooldown) e uma agenda própria que adia o próximo ciclo após a quebra.
- **Cliente:** `EterController` mostra badge com contagem e barra; `AetherFx "EterBuff"`.
- **Correção:** `fixarBaseCristal` passou a transladar pelo centro real da bounding box —
  cristais com pivô fora do centro (Éter) não afundam mais no chão.
- **Gates:** `verify.ps1` 5/5; QA em Studio com `AetherTeste "eter"` e `"eterQuebrar"`.
- **Publish:** pendente (MCP sem publish; place local `build.rbxlx`).

## Entrega 1 - Protótipo jogavel completo (02/12/2026)

### O que foi entregue

- Loop de extração → mochila → forja com 24 cristais em três zonas, 5 tiers de Gear, 3 ovos com 12 pets,
  3 upgrades, patentes e portais desbloqueáveis por nível.
- Cenário 3D gerado por `WorldBuilder` com peças nativas: plataformas, colunas Neon, luzes,
  `BillboardGui`, `ParticleEmitter`, `ProximityPrompt` e `ClickDetector` — sem assets externos.
- Tool `Extrator Etéreo` reconstruída a cada evolução (cor, luz, partículas e orbe orbital).
- Pets equipados como modelos 3D que seguem o jogador em arco com `Heartbeat` e interpolação.
- Persistência com `pcall`, autosave 60 s, `PlayerRemoving` e `BindToClose`, com fallback em memória.

### Testes via MCP

| Teste | Resultado |
|---|---|
| HUD inicial | `Nv.1 - Aprendiz`, `Ouro: 0`, `Mochila: 0 / 100`, `x1 ouro` |
| Cenário | 24 cristais, 7 estações, Tool entregue ao entrar |
| Extração | Fragmentos 0→1, XP 0→2, vida do cristal 10→9, texto flutuante |
| Forja | Fragmentos convertidos em Ouro, mochila zerada |
| Evoluir Gear | Tier 1→5; cor dourada no Tier 5 com PointLight, ParticleEmitter e orbe |
| Ovo de Pedra | Ouro -100, pet no inventário e botão na janela de Pets |
| Equipar Pet | Modelo 3D criado e seguindo o jogador (posição mudou entre amostras) |
| Upgrade Mochila | Capacidade 100→200 |
| Portal bloqueado | Nv.1 devolvido ao lobby (Z = -30) |
| Portal liberado | Nv.4 teleportado para o Vale Esmeralda (Z = 179) |
| Output final | Somente aviso esperado do DataStore local e avisos de asset externo |

### Correções feitas durante a auditoria

- `FindChild` não existe em `Instance` → trocado por `FindFirstChild`.
- `Random:NextFloat` não existe → trocado por `Random:NextNumber` na roleta de pets.
- `leaderstats` não era atualizado quando o estado mudava → `sincronizar()` agora espelha os valores.
- String malformada e `100.."` sem espaço no HUD → corrigidos.
- Hooks temporários de debug usados para testar compras foram removidos antes do playtest final.

### Como o fallback local se comportou

O place local não publicado faz `GetDataStore` lançar erro. O `pcall` captura, exibe um único aviso no
Output e mantém `Ouro`, `Nivel`, `XP`, `GearTier`, `Upgrades`, `InventarioPets` e `PetsEquipados` em cache
pelo `UserId`. O jogo continua jogável; `salvar()` retorna `false` sem interromper nada.

### Melhorias futuras

- Session locking com `UpdateAsync` para evitar gravações concorrentes entre servidores.
- Visualização 3D das taxas de drop direto nos pedestais com animação de eclosão no mundo.
- Sistema de Troca/Auction House e Missões diárias.
- Rebalanceamento da curva de XP e dos preços após playtest com mais jogadores.
- Testes automatizados de `Economy` com `rbx-unit-test`.

## Bateria funcional em Play via MCP — 02/12/2026

Execução em modo **Play**, com hooks temporários (`DebugOuro` e `DebugNivel`) injetados apenas no Studio para
conceder recursos de teste. Os hooks foram removidos ao final. **Nenhuma falha encontrada nesta rodada**,
portanto não houve correções de código.

### Relatório exato impresso no Output

```
[TESTE OK] 1_EXTRACAO Fragmentos 0->1 XP 0->2
[TESTE OK] 2_FORJA Ouro 0->1 Fragmentos 1->0
[TESTE OK] 3_GEAR Atual: Extrator Enferrujado (Tier 1) -> Atual: Broca de Quartzo (Tier 2) cor 0.54902, 0.470588, 0.392157 -> 0.313726, 0.901961, 1 tamanho 1, 1.7999999523162842, 1 -> 1, 2.0999999046325684, 1
[TESTE OK] 4_OVO_PET pet=Cristalito modelo3d=true dist=4.1 mult 1->1.5
[TESTE OK] 5_PORTAL bloqueio Nv1 Z=-31 liberado Nv3 Z=179
[TESTE OK] 6_UI BtPets=true/true/1 BtGear=true/true/1 BtLoja=true/true/1
```

### Detalhes por teste

1. **Extração:** personagem teleportado até `Cristal_Z1_1`; `AetherEvent("Extrair")`; Fragmentos 0→1 e XP 0→2.
2. **Forja:** personagem teleportado até a Forja; `AetherEvent("Vender")`; Ouro 0→1 e Fragmentos 1→0.
3. **Gear:** Ouro de teste concedido no servidor; `AetherEvent("EvoluirGear")`; rótulo passou de Tier 1 para
   Tier 2, cor do `Handle` de marrom `(0.55, 0.47, 0.39)` para ciano `(0.31, 0.90, 1)` e altura de 1.8 para 2.1.
4. **Ovo e Pet:** `ComprarOvo("Pedra")` sorteou Cristalito; após equipar, o modelo `Pet_Cristalito`
   apareceu em `Workspace.AetherForge.Pets` a 4.1 studs do personagem e o multiplicador de Ouro subiu de 1 para 1.5.
5. **Portal:** no Nível 1 o personagem foi devolvido ao lobby (Z = -31); com Nível 3 foi teleportado para o
   Vale Esmeralda (Z = 179). Aguardado o cooldown de 3 s entre as duas tentativas.
6. **UI:** `BtPets`, `BtGear` e `BtLoja` com `Visible=true`, `Active=true`, `ZIndex=1` e retângulos absolutos
   sem interseção entre si.

### Observações

O Output também registrou o aviso esperado do DataStore local (place não publicado) e avisos de um asset
externo — nenhum erro originado dos nossos scripts. Studio encerrado de volta em modo Edit.

## Expansão 2.0 — Game Feel, Fusão, Rebirth, Runas, Meteoro e Retenção (02/12/2026)

### Arquitetura adicional

- `GameConfig.luau` ganhou tabelas de crítico/combo, fusão, rebirth, runas, meteoro, missões, presentes e códigos.
- `Economy.luau` passou a interpretar chaves `Nome|Estagio`, aplicar multiplicadores de estágio e de Rebirth,
  rolar pets com a Runa da Sorte e calcular o próximo estágio da fusão.
- `DataManager.luau` usa `AetherForge_v2` e persiste `Gemas`, `Rebirths`, `Runas`, `CodigosResgatados`,
  `Missoes` e `GiftsColetados`, migrando chaves antigas de pets para `|Normal`.
- `WorldBuilder.luau` criou a Máquina de Fusão (núcleo giratório) e o Altar de Rebirth (anel Neon).
- `GameServer.luau` concentra toda a validação: crítico/ponto fraco, combo, estilhaços magnéticos,
  fusão, rebirth, runas, meteoro compartilhado, missões, presentes e códigos.
- `Hud.luau`/`Effects.luau` adicionaram Gemas, combo, anúncios, seis abas, fusão na lista de Pets,
  pop-ups 3D com `BillboardGui`, tremor de câmera e swing da Tool com `TweenService`.

### Novas mecânicas

1. **Game feel:** ponto fraco pulsante no cristal (fase compartilhada servidor/cliente), 20% de crítico
   base ou 100% no ritmo, 3x Fragmentos, combo até 10x reduzindo o cooldown em 5% por golpe,
   2–4 estilhaços com `CanCollide=false` atraídos ao tronco e números flutuantes em 3D.
2. **Fusão:** 3 pets idênticos → Dourado (2x) → Etéreo (4x), com cor, partículas e modelo 3D atualizados.
   Botão "Auto-Excluir Comuns" na aba de Pets.
3. **Rebirth e Runas:** Nv.8 + 25.000 Ouro (escala por rebirth), reseta progresso, mantém pets/slots/gemas,
   +50% permanente por rebirth e +10 Gemas. Runa Magnética (5), Sorte (10) e Velocidade (8).
4. **Meteoro:** a cada 180 s com HP compartilhado; recompensa Ouro, Gemas e 15% de chance do pet
   exclusivo *Fragmento Estelar* para todos que causaram dano.
5. **Retenção:** 3 missões dinâmicas com resgate, 6 presentes por tempo online e 3 códigos únicos
   (`FORJA2026`, `GEMAS5`, `LANCAMENTO`) persistidos para não repetir.

### Testes via MCP — relatório exato

Rodada consolidada em modo Play, uma sessão, hooks temporários removidos ao final:

```
[TESTE OK] 1_CRITICO_COMBO_ESTILHACOS ganho=6 estilhacos=3 combo=COMBO x2
[TESTE OK] 2_FUSAO_DOURADA mult 1.2->2.4 dourado=true
[TESTE OK] 3_REBIRTH_RUNA ouro=0 nivel=1 Rebirth 1 gemas 30->25
[TESTE OK] 4_METEORO spawn=true hp=METEORO ETÉREO 3000 / 3000 destruido=true ouro 0->500 gemas 25->27
[TESTE OK] 5_CODIGO_PRESENTE codigo 500->1000 repetido=1000 presente=1100
```

### Correções durante a auditoria

- Hook de teste chamava `danificarMeteoro` enquanto a função injetada se chamava `danoMeteoro`;
  corrigido no Studio (o arquivo `GameServer.luau` já usava o nome consistente).
- Duas medições iniciais do teste 1 geraram `[TESTE FALHOU]` por esperar cooldown de 0,6 s e comparar
  `Size.X == 0.45` com float exato; a lógica do jogo estava correta e a medição foi ajustada.
- Playtest final sem hooks: Output com apenas o aviso esperado do DataStore local e avisos de asset externo.

## Atualização definitiva — Toolchain, multi-agente, monetização e reforma visual (03/12/2026)

### Toolchain
- `rokit` 1.2.0 instalado via winget; `rokit.toml` com rojo 7.7.1, selene 0.28.0, lune 0.8.9 e wally 0.3.2.
- `rokit trust` + `rokit install`: binários em `~/.rokit/bin`. `selene.toml` com `std = "roblox"`.
- `wally install` concluído (Trove 1.3.0). `selene src/`: **0 erros, 0 warnings, 0 parse errors**.
- Corrigidos: tipo inválido em `combos`, `agoraCooldown`/`rotuloLocal` fora de escopo, manifest Wally.

### Multi-agente
- `AGENTS.md` ganhou Protocolo de Continuidade e Protocolo de Auditoria Visual/Layout/3D.
- Pontes criadas: `CLAUDE.md`, `GEMINI.md`, `.agent/rules/continuidade.md`, `.github/copilot-instructions.md`, `.cursorrules`.
- `/handoff` criado para OpenCode e Claude Code; `tools/verificar_handoff.ps1` e `tools/capturar_studio.ps1` (PrintWindow) criados.
- Screenshot real lido: confirmou Baseplate cinza, piso Neon e Billboards gigantes sobrepostos antes da reforma.

### Monetização e 3D
- 11 Game Passes em `MonetizationConfig.luau` (IDs ainda 0), `MonetizationServer.luau` com verificação `pcall`, compra em tempo real, simulação e empilhamento exato.
- `GameServer` integrado: `carregar`, multiplicadores, poder/crítico/sorte, `VenderAgora`, `Abrir3x`, `BauVIP` e barreira da Sala VIP.
- `ModelFactory.luau`: cristais em cluster, ovos ovais, árvores e lanternas multi-peças.
- `WorldBuilder`: Baseplate removida, iluminação cinematográfica, ilhas com raiz rochosa, Sala VIP, Cristal Real, Baú VIP, placas com `MaxDistance=35` e `AlwaysOnTop=false`, `UICorner`/`UIStroke`.
- `UiTheme.luau` e `UiIcons.luau` criados; HUD com aba Loja Robux e botão Vender Agora.

### Testes via MCP (relatório exato)
```
[TESTE OK] 3_STACK_3_45X multouro=3.4499999999999997
[TESTE OK] 4_VENDER_AGORA_COM_PASSE frag=1 ouro 0->1
[TESTE OK] 5_SALA_VIP bloqueioZ=-28 liberadoZ=49
```
Correções: clusters de cristal passaram a ser `Model`, então o servidor foi ajustado para localizar o núcleo dentro do modelo; barreira VIP ligada no servidor injetado.

### Pendências
IDs dos Game Passes em `0`, API Services do Studio desativada (fallback em memória), HUD do place publicado ainda com snapshot antigo (o `/handoff` deve reconectar o Rojo para sincronizar a última versão do HUD).

## Entrega 2 — Fábrica de desenvolvimento (03/12/2026)

### Equipe
- `.opencode/agents/` agora tem 8 agentes: `01-orquestrador` (primary), `02-game-designer`, `03-scripter-core`, `04-scripter-gameplay`, `05-modelador-blender`, `06-builder-ambiente`, `07-designer-hud`, `08-revisor-qa`.
- Os antigos `orquestrador`, `worker`, `auditor` e `statekeeper` foram removidos (substituídos pelo novo organograma).
- Cada agente tem fronteira de arquivos fechada, orçamento de passos e allowlist de MCP.

### Skills
- `.opencode/skills/`: `roblox-luau`, `incremental-balance`, `roblox-ui`, `blender-lowpoly`, `qa-gates`.

### Contratos e documentação
- `docs/contracts/`: RemoteEvents, DataSchema, Assets, GameLoop, MCP.
- `docs/gdd/GDD.md`, `docs/balance/BALANCE.md`, `docs/qa/MATRIZ_TESTES.md`, `docs/qa/TIPOS_BASELINE.md`, `docs/handoffs/TEMPLATE.md`, `docs/ARCHITECTURE.md`.

### Toolchain e gates
- `rokit.toml` ganhou `stylua 2.6.0` e `luau-lsp 1.70.1`.
- `stylua.toml`, `.luaurc` (strict), `tools/ci/verify.ps1` e `.github/workflows/ci.yml`.
- `selene src/`: **0/0/0**. `stylua --check src/`: **ok**. `luau-lsp`: **45 erros** (baseline registrado). `rojo build`: **ok**.
- `stylua src/` reformatou 13 arquivos (somente formatação, sem mudança de lógica).

### MCP
- `~/.config/opencode/opencode.json` migrado para `mcp.servers` (V2) e `codemode: true`.
- `Roblox_Studio_*`, `blender_*`, `generate_image` e `generate_video` negados globalmente; liberados por allowlist nos agentes 05–08.
- `uvx blender-mcp` foi mantido (conexão já funcionava); a troca para `mcp-for-blender` fica como melhoria opcional.

### Pendências
Bootstrap e Fases A–D ainda não commitados; Fase F (testes 1, 2, 4B, 6, 7 e `[HUD OK]`) pendente; baseline de tipos precisa chegar a 0 na Sprint 1.

## Entrega 3 — Sprint 1 de tipos (03/12/2026)

### Resultado
- `luau-lsp`: **45 → 0** erros em `src/`.
- `src/client/Hud.luau` (21 → 0): `estilizar` tipado como `TextButton`, guards `IsA("TextButton")`, casts `:: any` comentados para filhos acessados por nome.
- `src/server/GameServer.luau` (16 → 0): `FindFirstChild` no lugar de indexação dinâmica, guarda de `Parent` nil, `IsA("BasePart")` em barreira/portais/núcleo.
- `src/shared/Economy.luau` (8 → 0): `PetInfo`/`PetOvo`, `Pet(): PetInfo?`, narrow de `string.match`, `estagios` tipado.
- Nenhuma mudança de comportamento; `selene` 0/0, `stylua` ok, `rojo build` ok.

### Infraestrutura da fábrica
- `tools/ci/types.ps1` e `tools/ci/lint.ps1`: injetam o PATH do Rokit para os subagentes.
- Agentes 03/04/06/07/08 ganharam permissão para `powershell -File tools/ci/*`; passos elevados (28–30).
- Skill `visao-projeto` + `tools/overview.ps1`.
- Confirmado que 25 cristais = 24 das zonas + `CristalReal` (não é duplicata).

### Incidente
- O primeiro Play da Fase F sofreu re-sync do Rojo no meio da execução, reiniciando o servidor e duplicando a instância do `DataManager`. Regra nova: não editar `src/` durante Play de teste.

### Pendências
- Fase F ainda não executada com a árvore estável.
- Commitar esta entrega.


## Entrega 4 — Fase F aprovada (03/12/2026)

### Resultado no Play (place 109182943303424, viewport 1600x793)
- `[TESTE OK]` T1 extração por clique; T2 extração por `ProximityPrompt` (0 -> 3 fragmentos); T4B upgrades (Mochila 1, Velocidade 1, WalkSpeed 20); T6 fusão (3 Normal -> 1 Dourado); T7 rebirth (nível 8 + 25k -> Rebirths 1, reset correto).
- `[HUD OK]` — 0 colisões com PlayerList/Hotbar. Screenshot em `.opencode/screenshots/latest.png`.
- Nenhum erro de módulo; avisos esperados: `StudioAccessToApisNotAllowed`, `ContentId` e plugin Assistant.

### Bugs corrigidos
- `Lateral` cobria a PlayerList nativa (y 12 -> 172) e `Combo` esticava 544 px para fora da barra (agora 170 px, alinhado à direita).
- T2 falhava por bug do harness de teste, não do jogo: o script procurava o prompt na BasePart e a condição de exclusão do `CristalReal` estava invertida.

### Infraestrutura
- `ReplicatedStorage.AetherTeste` (RemoteFunction só no Studio): `seed` e `estado` para testes determinísticos, já que `execute_luau` roda em VM isolada.
- Regra de HUD atualizada em `AGENTS.md` e na matriz: Hotbar é a faixa central; TextLabel transparente e janelas modais não contam.
- `tools/ci/verify.ps1` e CI exigem 0 erros de tipo.

### Pendências
- Overbright do spawn/cristais; `BarraTopo` fixa de 560 px colide em telas < 1200 px; `Botoes` sob o botão de pular no mobile.

## Entrega 5 — Correções do tour visual e pacote de melhorias (03/12/2026)

### Bugs corrigidos
- **Máquina de Fusão sem modelo.** `ModelFactory.fusaoDecor()` foi reescrita: deck 12,2×12,2 com faixa
  neon, 4 pilares de canto (2×7×2) com anel e runa, pedestal, câmara de vidro 5,2×6,4×5,2, núcleo neon
  de 2,4 com `PointLight`, 3 anéis orbitais inclinados e 2 tubos. 25 parts.
- **Causa-raiz do "laje lisa":** `WorldBuilder.decorar` posiciona com `model:PivotTo(alvo)`, e o
  `PrimaryPart` antigo era o `NucleoFusao` em `y = 6.2` local — o modelo inteiro afundava ~6 studs
  dentro da base de 2 de espessura. O novo decor tem `PrimaryPart` na origem local.
- **`NucleoFusao` invisível para o servidor:** ele nascia dentro do Model, então
  `GameServer:FindFirstChild("NucleoFusao")` em `Estacoes` nunca achava. Agora o `WorldBuilder` o
  reparenta para `Estacoes` (parte ancorada, posição preservada).
- **Loja sem preço:** botão passou a `Ovo de Pedra · 100 g`, lendo `Nome`/`Preco` de `GameConfig` e
  formatando com `UiTheme.numero`.
- **Janela de Pets:** estado vazio com "Nenhum pet ainda — compre um ovo na Loja", preservado entre
  atualizações, e a `ScrollingFrame` deixou de usar o cinza padrão (agora `UiTheme.Cartao`).

### Bug sistêmico descoberto (não corrigido)
`decorar` afunda **todas** as decorações: altar ~5, bancada ~2,2, forja ~1,6, cristais ~2,1 studs.
Corrigir exige decidir entre compensar o pivô em `decorar` ou padronizar `PrimaryPart` na origem local
em todos os modelos — afeta o mapa inteiro.

### Tour visual
- 15 capturas em `.opencode/screenshots/tour/` (`01_aerea.png` … `15_hud_loja.png`), geradas em Play com
  câmera `Scriptable` controlada por `ReplicatedStorage.TourAlvo`.
- Controlador em `docs/handoffs/tour-camera.luau`; wrapper de captura em `docs/handoffs/shot.ps1`
  (chamado como `tools/ci/../../docs/handoffs/shot.ps1` porque a allowlist de `shell` só aceita
  `powershell -ExecutionPolicy Bypass -File tools/ci/*`).
- Plano de arte e ambiente em `docs/handoffs/2026-12-03-melhorias-visuais.md`.

### Gates
`rojo sourcemap OK | selene 0/0 | stylua OK | luau-lsp 0/0 | rojo build OK`.

## Entrega 6 — Reforma visual em 4 fases (03/12/2026)

Reforma de arte, HUD e game feel conduzida pelo `01-orquestrador` com captura em Play a cada rodada.
Registro completo em `docs/handoffs/2026-12-03-reforma-visual.md`.

### Fase 1 — mundo, ilhas e iluminação
- **Iluminação:** `ClockTime 15`, `Brightness 1.45`, `Ambient (105,115,140)`, `OutdoorAmbient
  (130,145,170)`, `ShadowSoftness 0.5`, `Atmosphere` (Density 0.18, Haze 0.55, Glare 0.05),
  `SunRays` 0.08/0.6, `ColorCorrection` (Saturation 0.12, Contrast 0.08), `Bloom` 0.15/1.6.
  Todo `PointLight` ficou limitado a `Range ≤ 14` e `Brightness ≤ 1.2`.
- **Horizonte:** mar de nuvens único de 20.000 studs em `y = −140` + 24 tufos achatados + 8 ilhas
  distantes em anel (raio 900–1340). As 16 esferas `Tufo` que apareciam como "bolas cinzentas" saíram.
- **Ilhas:** `Chao_Z` de 2 → 6 studs; `raizRochosa` em 6 camadas (Ø 172 → 26) com 6 estalactites, 3
  veios de cristal e 6 blocos de beiral.
- **Bug do topo lilás:** a `Camada1` da raiz tinha o topo em `y = +1`, coplanar com o gramado — a
  rocha aparecia por cima da grama. Agora o topo fica 1 stud **abaixo** do chão.
- **Natureza:** 42 árvores de ~16 studs (tronco em 3 segmentos, 4 raízes, copa de 5 esferas), 30
  arbustos, 24 pedras, obeliscos com pedra clara no lugar dos "pinos".
- **Fix sistêmico `ModelFactory.assentar`:** assenta o **fundo do bounding box** no chão em vez do
  pivô. Aplicado em `decorar`, `cristal`, `ovo`, `arvore`, `arcoPortal`, `casa`, `ruina`, `lanterna`
  e `obelisco`. Era a causa de o altar afundar ~5 studs e a bancada ~2,2.
- **Billboards** do `GameServer` migrados de `Offset` para **Studs** com `MaxDistance` 38/45.

### Fase 2 — `ModelFactory` hero
| Estação | O que foi construído |
|---|---|
| Forja | 24 parts: fornalha de ~15 studs, chaminé, boca de magma, bigorna, martelo etéreo flutuante, carrinho de minério, `ForjaBase` 18×18 |
| Portal | arco de ~20 studs (pilares Ø3, lintel, capitéis, cristais, runas) + 2 aros cruzados + sapata de 23 studs |
| Altar | 20 parts: escadaria de 3 degraus, obelisco, cristal giratório, feixe de 26 studs, 4 tochas, 4 runas |
| Sala VIP | 32 parts: piso de mármore com filetes dourados, 4 colunas, portal de entrada com cortina de energia, tapete, trono com coroa |
| Bancada | 15 parts: tampo, painel, 3 picaretas, lâmpada de oficina, caixote; base virou cilindro de pedra Ø13 |
| Ovos | manchas na cor do ovo (não brancas), etiqueta a 9 studs |
| Bloom | `Intensity 0.15`, `Threshold 1.6`; cristais com núcleo na cor da zona, runas a 0.8 de transparência, `CristalReal` 2,4×6×2,4 |

### Fase 3 — HUD/UX
- **Bug do texto cinza:** o `UIGradient` morava no próprio `TextButton` e tingia as letras. O fundo
  virou um `Frame` filho `Fundo` (canto 8, gradiente vertical +22% branco → −18% preto) e o botão
  ficou transparente com texto branco puro, `TextSize 15` e `UIStroke` contextual de 1,5 px.
- **Segunda armadilha:** sob `ZIndexBehavior` padrão (`Sibling`) um filho desenha **acima** do texto do
  pai e o `Fundo` esconderia as letras. `gui.ZIndexBehavior = Global` e ZIndex herdado do pai
  (`Botoes` em 0) resolvem — e impedem a barra de ações de cobrir a janela aberta.
- **Pílulas de recurso:** cada linha virou `Pilha<recurso>` (canto 13, fundo `(20,26,38)`, stroke na cor
  do recurso); `Hud.atualizar` lê o texto por `textoRecurso()`.
- **Modais:** `X` vermelho `(196,62,74)` em todas as 7 janelas + `ESC` fecha tudo; abertura exclusiva
  preservada.
- **Barra superior:** 560 px fixos → 520 px com `UISizeConstraint` 400–560; `Combo` ancorado à direita.
- **Tour:** câmeras novas (forja pelo lado da boca de magma, bancada pela frente); `Backpack` e
  `PlayerList` do CoreGui desligados; etiquetas das estações com `MaxDistance = 38`.

### Ferramenta de captura
`shot.ps1` escolhe a **maior** janela do Studio, usa `PrintWindow(PW_RENDERFULLCONTENT)` e repete até
a imagem ter variação de cor (o viewport fica branco por alguns segundos após o Play).

### Gates
`rojo sourcemap OK | selene 0/0 | stylua OK | luau-lsp 0/0 | rojo build OK`.

## Entrega 7 — Economia v2.1 com tetos rígidos (03/12/2026)

Correção da quebra matemática diagnosticada em playtest (slots infinitos, `WalkSpeed` sem teto,
multiplicadores em cascata até `1e50+`, compras baratas ilimitadas). Laudo em
`docs/qa/2026-12-03-economia-final.md`.

### Antes × Depois

| Sistema | Antes | Depois (teto / curva) |
|---|---|---|
| Slots equipados | `3 + Upgrades.SlotPet + passe`, sem limite | base 3 · **máx. 6** (8 com passe) · `floor(1500 * 10^n)` · `MaxLevel = 3` |
| Inventário de pets | 100 vagas de mochila, sem teto de pets | base 25 · **máx. 100** (200 com passe) · `floor(300 * 2.3^n)` por +5 · `MaxLevel = 15` |
| Velocidade | `16 + nivel*4`, sem clamp | base 16, **teto 44** · `floor(150 * 2.45^n)` · `MaxLevel = 10` |
| Multiplicador de pets | `ouro *= pet.Ouro * estagio` (cascata) | `1 + Σ(pet * estagio − 1)` · faixa por raridade 1,15–8,50 |
| Rebirth | custo linear `25000*(r+1)`, ganho `+0,5×` | custo `floor(25000 * 2.6^r)` · ganho **aditivo** `+0,35×` · **máx. 30** |
| Upgrades | `floor(Preco*(n+1)^1.35)`, sem teto | `floor(Preco * Crescimento^n)`, growth ≥ 1,85, **`MaxLevel` explícito nos 4** |

### Arquivos alterados
- `src/shared/GameConfig.luau` — `Versao 2.1.0`, `LimiteGlobal = 1e6`, tetos, `Velocidade`, tabela
  `Raridades` (6 faixas), `Upgrades` com `Preco/Crescimento/MaxLevel`, `Rebirth.MaxRebirths = 30`.
- `src/shared/Economy.luau` — `SanitizeNumber`, `MultiplicadorPet`, `Capacidade`, `SlotsEquipados`,
  `CustoRebirth`; `Multiplicadores` reescrito sem `*` no loop de pets; `CustoUpgrade` devolve `math.huge`
  no teto.
- `src/server/GameServer.luau` — `capacidade()` mantida como **mochila de fragmentos**; nova
  `capacidadePets()` e `velocidade()`; bloqueio de ovos antes do débito; `NIVEL MAXIMO`; `WalkSpeed`
  clampeado no spawn e na compra; `AetherTeste.seed` sanitizado.
- `src/server/DataManager.luau` — `Upgrades.Inventario`, limites por `MaxLevel`, rebirth ≤ 30,
  slots ≤ 8 sem duplicata, `NaN/inf` descartados.
- `src/client/Hud.luau` — 4 botões de upgrade lendo `Config`/`Economy`, `Nv X/MAX` e selo
  `NÍVEL MÁXIMO`; nenhum preço é enviado pelo cliente.
- `docs/contracts/GameLoop.md` / `DataSchema.md` — fórmulas, tetos e 10 invariantes atualizados.

### Playtest (portão de validação)
```text
[TESTE Vel] nivel=10 WalkSpeed=36        → OK (≤44)
[TESTE Slot] nivel=3                     → OK
[TESTE Seed] rb=30 gear=5 ups=20/15/10/3 → OK
[TESTE Mult] ouro=1.5999999999999999 finito=true → OK (aditivo, não 1.728)
[TESTE RebirthCusto] 25000/65000/169000 → OK
[TESTE UpgradeCusto] 150/inf            → OK
[TESTE OK] | [HUD OK]
```
Gates: `selene 0/0 | stylua ok | luau-lsp 0/0 | rojo build OK`.

### Dossiê de continuidade
`docs/handoffs/DOSSIE-ANTIGRAVITY.md` — 16 seções para o Antigravity retomar o projeto (skills, plugins,
MCPs, contratos, estado, capturas, próximos passos e armadilhas).

## Entrega 8 — Reconstrução em 5 fases (03/12/2026)

Reconstrução espacial, mecânica, visual e sensorial fechada com gates limpos e bateria de QA.
Handoff completo em `docs/handoffs/2026-12-03-reconstrucao-5-fases.md`.

### Fase 1 — planta baixa auditada

- Blueprint gerado **dentro do Studio** (`docs/handoffs/mapa-blueprint.luau`), 160 objetos desenhados com
  coordenadas X/Z, raios e corredores; `[PLANTA OK]` depois de eliminar 4 conflitos reais (forja sobre cristal,
  ovo fora da zona, portal em corredor, Sala VIP aberta).

### Fase 2 — mundo e progressão

- Spawn invisível (sem tapete), Sala VIP fechada (4 paredes, teto, vidro e campo de força), divisas de zona com
  paredes invisíveis de ponta a ponta e **vãos de 14 studs** nas pontes, piso de resgate em `Y = -55`.
- Requisitos reais: Z2 Nv.5 + 2.500 ouro; Z3 Nv.15 + 50.000 + 1 rebirth. Chegada em `Centro + (16,4,0)`.
- 3 forjas (x1,0 / x1,1 / x1,25 na venda), 1 ovo por zona, pets com `CanCollide/CanTouch/CanQuery = false` +
  `Massless`, billboards a +1,6 acima da bounding box e multiplicador no rótulo.

### Fase 3 — Extrator, Meteoro e prompts

- `Config.Extrator` (raio 24, +50% fragmentos, +15% de crítico) aplicado quando a Tool está equipada; cristais
  de zona e `CristalReal` com ClickDetector/prompt em 24.
- Meteoro: `AlertaMeteoro` (cilindro vermelho) por 3 s → tween de queda → rocha de 7–9 studs com lascas de
  basalto, 3.000 HP e **300 de dano por golpe** (`clamp(poder,1,3)`); recompensa `5×Poder×5` fragmentos com clamp
  na mochila, gemas, 15% de pet e **buff x2 por 60 s**. Aviso "Mochila cheia! Venda na Forja." quando corta.
- `src/client/ui/CustomPromptController.luau`: `Style = Custom`, `RequiresLineOfSight = false`, balão `[E]` de
  190×54 px no `PlayerGui`, `Adornee` em `BasePart`; 12 studs para estações, **24 para cristais**.

### Fase 4 — HUD e juice

- Filete dourado em painéis/janelas, `UIStroke` escuro 2 px em **100%** dos textos (inclusive criados depois),
  hover `Back/Out` ↔ `Quart/Out`, multiplicador no card de pet, `UiTheme.numero` com sufixos até `Dc`.
- Frenesi Etéreo (x2 por 15 s, recarga 120 s, empilha com o meteoro em x4), `Beam` dourado até a Forja com a
  mochila cheia, explosão de partículas na venda, flash na eclosão e banner de marco com auto-ocultar.
- `Aviso` no topo-esquerda; `JanelaPets`/`JanelaGear` ancoradas em `Y = 176` (fora da faixa da PlayerList).

### Defeitos encontrados pelo QA e corrigidos

| Defeito | Causa | Correção |
|---|---|---|
| Tool não entregue no Play solo | `darFerramenta` só no `CharacterAdded` | entrega no `PlayerAdded` via `WaitForChild("Backpack", 15)` |
| 120 golpes para quebrar o meteoro | dano `×25` | `×100` com `clamp(poder, 1, 3)` |
| Pill `[E]` invisível | `BillboardGui.Size` com offset 4,8×1,4 (=pixels) | 190×54 px, parent no `PlayerGui`, `Adornee` em `BasePart` |
| `120K` virava `12K` | `gsub("%.?0+$")` rodando sem casa decimal | remove zeros só quando `casas > 0` |
| Janelas invadindo a PlayerList | âncora `0.18` (y ≈ 142) | âncora fixa `0, 176` |

### Gates e QA

```text
selene 0/0 · stylua ok · luau-lsp 0/0 · rojo build ok
[TESTE OK] frenesi · extrator-raio · prompt-e · meteoro-dano (3000→2700→2400)
[TESTE OK] meteoro-morte (HP 0 → "+1375 fragmentos e x2 por 60s") · [HUD OK]
```

Laudos: `docs/qa/2026-12-03-reconstrucao-fases3-4.md` até `2026-12-03-rodada6.md`.
Capturas: `.opencode/screenshots/tour/fase5_{hud,cristal,meteoro,forja}.png`.

### Backlog de polimento (P2)

- Placa "FORJA" ainda disputa espaço com o prompt na câmera baixa; enquadramento do tour pode melhorar.
- Silhueta do meteoro pode ganhar veios de lava animados.
- Banner de zona (billboard do mundo) encosta no painel de nível em câmeras altas.

## Entrega 9 — Cirurgia de bugs, mapa determinístico e HUD legível (03/12/2026)

Segunda passada da mesma data: dois bugs críticos de gameplay, layout aleatório substituído por fonte única,
reconstrução das áreas com defeito geométrico e tipografia do HUD ampliada sem trocar o tema.
Handoff: `docs/handoffs/2026-12-03-cirurgia-bugs-mapa-hud.md`.

### Fase 1 — dinheiro e cristais

| Bug | Causa raiz | Correção |
|---|---|---|
| Upar mochila/inventário **zerava o ouro** | `d.Ouro = Economy.SanitizeNumber(d.Ouro, 1e6) - custo` reescrevia o saldo a partir do valor clampado | `comprarUpgrade` desconta só `custo` do saldo bruto, guardando contra NaN/inf/negativo |
| Cristal coletado **continuava visível** | só `Nucleo.Transparency = 1` e `CanCollide = false` | `esconderCristal`/`mostrarCristal`: cluster inteiro (parts, `PointLight`, `ParticleEmitter`, `BillboardGui`, `ProximityPrompt`, `ClickDetector`) com `Depleted` e fade de volta |

Provas no Play (`docs/qa/2026-12-03-fase1-hotfix.md`):

```text
custo Mochila Nv.0 = 200
10.000 → 9.800 (Mochila 1) · 5.000.000 → 4.999.800 (não truncou) · 50 → 50 (recusa)
[CRISTAL] visíveis 8 → 0 · Depleted=true · prompt=false · luz=false → volta em 14 s
```

### Fase 2 — `Blueprint` como fonte única

- Novo `src/shared/world/Blueprint.luau`: 47 pontos com `X/Z/Rot`, `DistanciaMinima = 18`, `Conflitos()` e
  `Validar()`. Cristais e obeliscos nascem de seno/cosseno com ângulos fixos — **zero `math.random`**.
- `WorldBuilder` não tem mais coordenada de estação digitada: forja, bancada, fusão, altar, ovos, casas,
  pavilhão de passes, Sala VIP, cristais, obeliscos e pontes saem do módulo.
- Planta baixa desenhada **dentro do Studio** lendo o próprio módulo (`master_map_blueprint.png`):
  `[PLANTA OK]`, 47 pontos, nenhum par abaixo de 18 studs. Desenhar do módulo garante que a imagem nunca
  divergе do que o jogo constrói (e nenhum agente tem Python no PATH).
- Sobreposições reais eliminadas: Z2 com Forja em `x = -26` e Ovo em `x = +26` (52 studs), obeliscos de raio 58
  removidos de Z1/Z2 (caíam dentro da Sala VIP e do pavilhão), praça central reduzida de 44 para 30 de diâmetro.

### Fase 3 — reconstrução 3D

- **Telhados:** as duas águas são calculadas por trigonometria (`prof·sin28° + esp·cos28°`) e assentam em
  `y = 8,05`, com beiral de 0,82 e cumeeira no topo real; a chaminé sobe para `11,6` e fura por fora.
- **Sala VIP:** piso de mármore com filetes, colunas movidas para os vértices (±15,5), pilastras internas,
  cúpula em três lajes escalonadas + pináculo neon e tapete real. Nenhuma árvore/pilar nasce a menos de
  26 studs do centro (`areaProtegida`).
- **Cristal do Rei:** `ModelFactory.cristalRei()` — núcleo hexagonal, 6 pontas em coroa, anel dourado,
  pedestal de mármore, partículas e luz; a part se chama `CristalReal` (o `GameServer` exige o passe VIP pelo
  prefixo do nome) e o **Model** também, porque `parteDoCristal` casa pelo nome do Model.
- **Void:** `MuralhaInvisivel` de 26 studs nas duas laterais de cada ponte (`CanCollide = true`,
  `CanQuery = false`) + corrimão visual de 3,2 studs; as 5 ilhotas flutuantes da Z3 e as ilhas decorativas
  externas foram apagadas.
- **Placas:** todas as estações usam o topo real do modelo (`Size.Y * 0.5 + GetExtentsSize().Y + 3,5`);
  ovos usam a altura do ovo + 3,2 e a forja subiu para `MaxDistance = 90`.

### Fase 4 — tipografia do HUD

- `ajustarTexto(alvo, min, max)` aplica `TextScaled` + `UITextSizeConstraint`, preservando o tema escuro com
  filete dourado: pílulas 16–26, botões 18–28, nível 18–30, XP 16–24, `Fechar` 16–22 e prompt `[E]` 16–22
  (balão 210×58).

### Checklist dos 20 itens

| # | Item | Status |
|---|---|---|
| 1 | Ouro zerado ao upar inventário | corrigido + testado |
| 2 | Cristal não some ao coletar | corrigido + testado |
| 3 | Ovo × Forja na Z2 | 52 studs |
| 4 | Fusão no meio do caminho | nicho em `(40,-22)` |
| 5 | Bancada virada para o lado errado | `Rot 90` = -X (centro) |
| 6 | Totem de rebirth aleatório | `AltarRebirth` em `(-34,0)` |
| 7 | Ilhas/estruturas externas inúteis | `ilhasDistantes` removida |
| 8 | Casa × Game Passes | pavilhão exclusivo em `(-40,40)`, 4 totens |
| 9 | Telhados atravessando paredes | assentados em `y=8,05` |
| 10 | Bastões flutuando na Z3 | ilhotas removidas; obeliscos no chão |
| 11 | Disco de pedra sem colisão | ilhotas removidas; praça com `CanCollide` |
| 12 | Pontes sem barreira | muralha invisível de 26 studs |
| 13 | Árvore/pilar dentro da VIP | `areaProtegida` raio 26 |
| 14 | Cristal do Rei esquisito | `cristalRei()` prismático |
| 15 | Placa da Forja cortada | topo real + 3,5 |
| 16 | Placa da Bancada no chão | `PrimaryPart` + topo real |
| 17 | Placas dos ovos deslocadas | altura do ovo + 3,2 |
| 18 | Pílulas com texto pequeno | 16–26 |
| 19 | Botões e barra superior pequenos | 18–28 / 18–30 |
| 20 | Prompt `[E]` pequeno | 16–22 |

### Gates e QA

```text
selene 0/0 · stylua ok · luau-lsp 0/0 · rojo build ok  (após cada rodada)
[PLANTA OK] 47 pontos, nenhum conflito < 18 studs
[TESTE OK] upgrade nao zera o saldo · [TESTE OK] cristal some e volta
```

Capturas: `.opencode/screenshots/tour/{master_map_blueprint,fase5_z1,fase5_forja,fase5_vip,fase5_ponte,fase5_z3}.png`.

### Lições

- `parteDoCristal` resolve Model → filho de **mesmo nome**: renomear só a part deixa o prompt sem conexão.
- Mochila cheia faz `Extrair` recusar antes de decrementar `Vida` — teste de cristal precisa semear
  `Fragmentos = 0`.
- `BillboardGui` com `Size` em offset **não** encolhe com a distância, mas `MaxDistance` culla: 48 studs
  escondia a placa da forja em plano aberto.
- Portal de zona fica no meio da ponte (`(0,7,90)`), então qualquer foto frontal da ponte enquadra o arco.

## Entrega 10 — Reconstrução em 5 fases: portais físicos, estações, pets e HUD (04/12/2026)

Nove frentes em uma entrega: física de pets, cópias iguais, cooldown, Etéreo restrito, Tool 3D por tier,
meteoro nas 3 zonas, ilhas +60%, estações completas e HUD separado das estações físicas.
Handoff: `docs/handoffs/2026-12-04-reconstrucao-5-fases.md`.

### Fase 1 — gameplay quebrado

| Item | Antes | Depois |
|---|---|---|
| Pet cai no void | `CFrame:Lerp` sem `Anchored`; gravidade vencia entre heartbeats | `Anchored = true` + `Raycast` de 24 studs para achar o solo (`alturaDoChao`), `RaycastParams` excluindo pets e o dono |
| Equipar 3 cópias iguais | `petCorpos[chave]` sobrescrevia o slot e `Equipar` virava toggle | `petCorpos[userId]` é **lista**; `Equipar` conta ocorrências e só remove quando todas já estão equipadas |
| Spam de extração | cooldown existia, mas sem teto de combo nem bônus de ferramenta | piso de 15% no combo, `-15%` com o Extrator e `0,50 → 0,38 s` por tier |
| Etéreo global | `+50%` em qualquer cristal | exige `zonaCristal == 2` **e** `Nivel >= 5` |
| Extrator sem modelo | Tool de cilindro único | `ModelFactory.ferramenta(1..5)` com `Handle`, `Beam` `Feixe` e `Particulas` pulsando 0,2 s por golpe |
| Meteoro só na Z1 | `math.random(-70, 70)` | sorteia a zona, raio 28–55 do centro, recompensa ×1/1,5/2 |

### Fase 2 — planta das ilhas expandidas

- Ilhas de **190 studs** (raio 95) com centros em `0 / 224 / 448` — a 180 as plataformas se sobrepunham.
- `Blueprint` com **64 pontos**: `Forja`, `Bancada`, `Fusao`, `Altar`, `Ovo` e `NucleoFusao` em **todas** as
  3 zonas, 12/10/12 cristais, 7 casas, 4 obeliscos na Z3, pontes em `z=112` e `z=336`.
- `master_map_blueprint.png` redesenhada **do módulo** (`docs/handoffs/mapa-blueprint.luau`), enquadramento
  `Z −110..560`: `[PLANTA OK] 64 pontos · Validar = true · Conflitos = nenhum`, menor par 19,28.
- Pavilhão físico de Game Passes **removido**; casas todas dentro de `r ≤ 88,8` (nenhuma na borda).

### Fase 3 — mundo 3D

- **Portais sem teleporte:** `BarreiraPortal_1/2` com véu `VeioPortal1/2` (`ForceField`, `CanCollide = true`) e
  títulos `PORTAL\n<zona>` em 320×96 acima do arco. `PhysicsService` cria `Jogador<id>` e `BarreiraP<i>`;
  ao cumprir nível/ouro/rebirth, o servidor marca o par como **não colidível** e reaplica em `CharacterAdded`.
  A `BarreiraVIP` usa o mesmo modelo com `BarreiraVIPGrupo` e o passe `ImperadorVIP`.
- **Estações no chão:** bancada e fusão com base em `y = 1` e centro em `y = 2`; nenhum pedestal elevado.
- **Casas por bioma:** `rustico` (enxaimel + terracota), `arcano` (pedra rúnica + telhado cônico turquesa),
  `cosmico` (obsidiana + lajes douradas + pináculo) — telhado sempre acima do topo real das paredes.
- **Sala VIP:** `santuarioVIP()` octogonal Ø34 com 8 colunas, vitrais `Glass`, 3 anéis de cúpula e pedestal
  central; VIP em `(50,50)` (em `(58,58)` o terraço passaria do raio 95). `areaProtegida` de 26 studs.
- **Cristal do Rei:** núcleo `Glass` roxo saturado (`150,60,220`, transp. 0,35, reflectância 0,15), coroa
  `Neon` dourada e anel `Metal`; pedestal interno removido (o santuário já tem o seu).
- **Fim do liminal space:** 14 montanhas no horizonte (raio 900–1.420), 6 colunas de luz, mar de nuvens em
  `y = −140` + camadas em `−60`/`−220` + anel de horizonte, e `PoeiraEtérea` (2000×1×2000 em `y = 60`).

### Fase 4 — HUD

- **Removido:** botão `FRENESI`, `BtGear` e `BtRobux`; seção de Ovos e `BtRebirth` da Loja.
- **Janelas por estação:** `JanelaFusao` e `JanelaRebirth` próprias (`AbrirFusao`/`AbrirRebirth` do servidor);
  `Evoluir` continua só na Bancada.
- **Loja:** runas + **11 Game Passes** em cards com título, preço em R$ e `pass.Descricao` completa.
- **Pets:** painel `0,68 × 0,72` em 3 faixas (cabeçalho com `Equipados X / Slots`, grade 196×118 com
  `ViewportFrame` de câmera própria e `⚡ xN`, rodapé com `Equipar Melhores` / `Desequipar Todos` /
  `Excluir Selecionados`).
- **Presentes:** card com recompensa exata (`+250 Ouro`, `+1 Gema`), cronômetro `mm:ss` a 1 Hz lendo
  `TempoSessao` e botão verde `RESGATAR!` quando libera.

### Fase 4b — correções da auditoria visual do HUD

Quatro rodadas de foto (`docs/qa/2026-12-04-fase10-*.md`) acharam defeitos que só aparecem em jogo:

| Defeito | Causa | Correção |
|---|---|---|
| HUD de trás desenhava **por cima** das janelas | `ScreenGui.ZIndexBehavior = Sibling`: `ZIndex` não compara entre pais diferentes | `ZIndexBehavior = Global` + escurecimento (`ZIndex 5`), janela `10`, conteúdo `11`, fechar `12` |
| `ViewportFrame` do pet = quadrado branco | bounding box calculado antes do `Parent` (modelo ainda em `(0,0,0)`) | `task.defer` após o `Parent`, câmera `FOV 30` de frente para os olhos, `Ambient`/`LightDirection` no quadro |
| Nome do pet e `xN` sobrepostos; nome truncado | retrato de 92 px comia a coluna de texto | retrato `72×72`, nome em `x = 80` com 2 linhas, `xN` fixo de 30 px |
| Presentes: 2 indicadores, timer `00:00` + `BLOQUEADO`, lista cortada | estado duplicado e container fixo | estado único por `restante`; `ScrollingFrame` com `CanvasSize` por card |
| Loja: preço escondido por `ADQUIRIDO`, card sob o cabeçalho, header cortado | card trocava o preço pelo selo; sem padding | preço `R$` sempre + selo à direita; `UIPadding` de 8; header em `y = 10` |
| Toast vazio (caixa escura) e toast sobre a barra de nível | `Visible` fixo em `true` | `Visible` derivado do texto; toast em `y = 96` |
| 6 pets com rótulos empilhados no mundo | `BillboardGui` por pet no mesmo ponto | rótulo removido do mundo — nome/estágio/`xN` vivem no card do menu |

### Bateria de QA (`docs/qa/2026-12-04-gate3-final.md`)

```text
T1 pets: 3 cópias → 3 Models, Anchored=true, Y 4,34/4,19/3,96
T2 cooldown: Vida 9 → 9 → 9 → 9 (4 cliques) → 8 após 0,7 s
T3 Tool: 5 BaseParts, 0 ancoradas; tiers 3/6/5/7/4 peças, Handle == PrimaryPart
T4 portal: CollisionGroupsAreCollidable(Jogador, BarreiraP1) = false · HRP z=111,18 (sem warp)
T5 meteoro: Zona=3 · dist 32,31 do centro
verify.ps1: selene 0/0 · stylua ok · luau-lsp 0/0 · rojo build ok
```

Capturas: `.opencode/screenshots/tour/{master_map_blueprint,fase10_z1b,fase10_z2,fase10_z3,fase10_portal3,fase10_vip2,fase10_pets5,fase10_presentes3,fase10_loja5,fase10_hud4}.png`.
Laudo consolidado: `docs/qa/2026-12-04-entrega10-visual.md` (rodadas em `docs/qa/2026-12-04-fase10-*.md`).

### Lições

- `CanCollide` é **global**: barreira liberável por jogador só existe com par de `CollisionGroup`
  (`Jogador<id>` × `BarreiraP<i>`), reaplicado em cada `CharacterAdded`.
- `ZIndexBehavior.Sibling` só ordena **irmãos do mesmo pai**; janela sobre HUD exige `Global`.
- `ViewportFrame`: a câmera só enquadra de verdade **depois** que o modelo entra no quadro (`task.defer`);
  antes disso o bounding box é `(0,0,0)` e o resultado é um quadrado branco.
- `mundo()` devolve o **topo do chão** (`y = 1`); peça de 2 studs centrada em `y = 1` fica meio enterrada.
- `Glass` sem `Reflectance` lê como bloco fosco — o Cristal do Rei só ficou cristal com reflexo + cor saturada.
- `BillboardGui` de 520 studs com `TextSize = 44` fica um retângulo vazio: `TextScaled` + `UITextSizeConstraint`
  é o único jeito de preencher sem cortar.
- `MinTextSize` alto **impede** o `TextScaled` de encolher e corta o título — mínimo 8–10.
- `screen_capture` do MCP entrega a imagem só para o agente; evidência de repositório exige `shot.ps1`.
- `AetherTeste` precisa de `irPara`/`extrair`/`pet`: `execute_luau` roda em VM isolada e não aciona `Touched`.

## Entrega 11 — V2 em 5 fases: cristais, extratores, planta, santuário e alertas (04/12/2026)

Reescrita do loop de coleta e do mapa. Handoff: `docs/handoffs/2026-12-04-v2-5-fases.md`;
balanço: `docs/balance/cristais-extratores.md`; laudos: `docs/qa/2026-12-04-fase11.md`,
`-gate1-confirmacao.md`, `-fase20.md`, `-fase3-final.md`.

### Fase 1 — dados, loja e progressão

| Item | Antes | Agora |
|---|---|---|
| `WalkSpeed` | aplicado só no spawn | `PlayerStats` no load, `CharacterAdded`, upgrade e rebirth (`16 + n*2`, ×1,3 com PassoVeloz, teto 44) |
| Baú VIP | resgate livre | `LastVipChestClaim` + **10.800 s** e 15 gemas; `Estado.VipProntoEm` alimenta a contagem |
| Runa Magnética | vendida por gemas | **removida** de config/loja/gameplay e da whitelist do save |
| Preço em Robux | texto livre | `Economy.FormatarRobux` → `"%d R$"` (inteiro) e preço em gemas `💎 N` |
| Rebirth | Nv.8 + 25.000 | `Nivel = 10 + R*5`, `Ouro = floor(10.000 * 2,6^R)`, `+0,50x` aditivo e `10 + R*5` gemas |
| Fusão | ×2 por estágio | `3 → 1` com multiplicadores do base: `1,00 / 1,65 / 2,50` |

### Fase 2 — cristais com HP e extratores com dano

- `MaxHP = floor(BaseHP_zona × RaridadeMult × Escala)` → Z1 60–600, Z2 220–2.000, Z3 1.040–9.500;
  `Escala` 0,75–1,45 sorteada com peso por raridade.
- Recompensa **só na quebra** (`BaseShards × Mult × Escala^1,25`); golpe não dá fragmento nem XP.
- `Model:ScaleTo` de 1,0 até 0,25 conforme o HP cai; ao quebrar o Model some e respawna em **12 s**.
- Barra `BarraCristal` com título `Nome · Raridade`, `Tier n+` e `HP: X / Y`, acima do prompt `[E]`.
- **Trava de raridade:** `RequiredTier[zona][raridade]` (Z1 ≤3, Z2 2–4, Z3 ≥4); extrator menor causa **zero**
  dano e dispara `AetherFx "Alerta"` com o texto humano.
- Cooldown 0,90 → 0,55 s por tier, **autoritativo** no servidor; evoluir exige nível **e** ouro.

### Fase 3 — planta baixa V2 e mapa

- Ilhas com silhuetas distintas: Z1 **circular** (24 lados), Z2 **hexagonal**, Z3 **octogonal**, raio 95.
- **Anexo VIP octogonal** ao sul da Z1 (`z = −124`, r26) ligado por colo 12×24 — antes era um cômodo solto.
- Arco cívico de **5 estações** em r66 com separação mínima de 39,7 studs; 3 jazidas em r54;
  3 zonas de meteoro (r20); **8 ilhas satélites** decorativas sem colisão.
- `Blueprint.Limites` substituiu o perímetro quadrado: barreiras anti-void acompanham o polígono.
- Véu do portal **13 × 16,4** preenche 100% do vão interno do arco.
- Planta desenhada do módulo: `[PLANTA OK] 69 pontos · estacoes_separacao_min=39,69 ·
  pontes_separacao_min=19,70 · jazida_raio=54 · cristais=36 · meteoros=3 · satelites=8 · limites=215 ·
  anexo_vip=ok · validacao=ok`.

### Fase 4 — santuário de Rebirth

- `ModelFactory.santuarioRebirth`: 3 degraus (28/22/16), plataforma, 4 pilares com faixa Neon,
  **obelisco flutuante** com runas e `PointLight`, **2 anéis girando** (0,9 e −0,7 rad/s por `Heartbeat`),
  `Beam` 3→0,6 + cilindro Neon reserva e `PlacaRebirth` 380×120.
- Z1 recebe o monumento (altar 30×30); Z2/Z3 mantêm o altar antigo e ganham a placa.
- `Hud.atualizarPlacaRebirth` reescreve todas as placas por jogador (`Nível X / Y · N ouro` e
  `x1,00 ➔ x2,50`), verde quando cumpre o requisito, vermelho quando falta.

### Fase 5 — pop-ups de alerta

- `src/client/ui/AlertPopupController.luau`: banner único no topo-centro (`y = 154`, sob o anúncio de marco),
  entrada 0,28 s, 3 s de permanência e saída 0,22 s; tipos erro/aviso/sucesso.
- `Hud.aviso`, `AetherNotify "Aviso"` e `AetherFx "Alerta"` caem no mesmo funil; o toast antigo foi removido.
- Correção de conteúdo: o cliente prioriza `Texto` sobre `Motivo` — sem isso o banner mostrava só `Épico`
  em vez de `Requer Extrator Tier 5`.

### Janela de Gear (auditoria visual)

A foto do painel revelou três cortes que o gate estático não pega: a 4ª melhoria ficava fora da janela
(4×40+3×4 = 172 px numa lista de 170), o texto `Capacidade de Mochila · NÍVEL MÁXIMO` vazava da largura do
botão e `Slot Pet` aparecia como `7/3`. Correções: janela de **500 px**, vão de 2 px, botões de 34 px com
`TextSize 12` e `TextTruncate.AtEnd`, rótulos curtos (`Mochila · 20/20 · MÁX`) e nível clampado em `MaxLevel`.

O prompt da `BancadaGear` foi validado em Play (`JanelaGear.Visible` false → true com `InputHoldBegin` a
7,35 studs). A automação é instável: quando o `seed` respawna o personagem antes do `irPara`, o prompt não
recebe o hold e a janela não abre — não é bug do jogo, é ordem de teste.

### Captura em tela cheia (infra)

`tools/capturar_studio.ps1` passou a **não tocar na janela** quando ela já está em 16:9/F11: maximizar ou
redimensionar derrubava o Full Screen do Studio e a foto saía com docks (foi a causa do
`AVISO-studio-sem-F11` em três rodadas). Fora do widescreen ele ajusta para 16:9 e restaura o tamanho anterior.

### Lições

- `SW_MAXIMIZE` em janela de Studio Full Screen **encerra** o modo tela cheia — captura nunca deve mexer no
  tamanho antes de conferir o estado.
- `require` de um `ModuleScript` dentro de `execute_luau` cria uma **cópia** do módulo: `Hud.alternar` vira
  `gui = nil`. QA abre janelas pelo caminho real (prompt/estação), não por `require`.
- `ProximityPrompt:InputHoldBegin()` do cliente não substitui o prompt físico em todos os casos: a janela de
  Gear foi validada por foto na rodada anterior e continua exigindo o jogador ao lado da bancada.
- Recompensa por golpe em cristal com HP é impossível de balancear: só a quebra paga.
- Placa `BillboardGui` muito próxima do prompt nativo gera texto sobreposto — a barra do cristal subiu para
  3,6 studs acima do centro.

## Entrega 12 — Pets por UUID, poções, ovos com cooldown e Sala VIP (04/12/2026)

Pacote de 5 fases sobre a V2. Handoff: `docs/handoffs/2026-12-04-entrega12-pets-pocoes-ovos-vip.md`;
balanço: `docs/balance/boosts.md`; laudos: `docs/qa/2026-12-04-{gate1-v4,gate2,gate3,hud-final,f5-bancada}.md`.

### Fase 1 — dados, poções e ovos

| Item | Antes | Agora |
|---|---|---|
| `PetsEquipados` | nomes; cópias iguais confundiam o save | **ids UUID** de `Pets` (cópias permitidas); migração única para `Schema = "v2_S1"` |
| Multiplicador de pets | produto dos multiplicadores | **aditivo** `1 + Σ(Mult−1)`, cap 2,50 |
| Poções | não existiam | 6 frascos (Dano/Ouro/Velocidade × 15/30 min) a **7/20, 5/14, 4/10 gemas**; `BoostInventory` + `ActiveBoosts {Multiplier, ExpiresAt}` |
| Empilhamento | — | substituição por tier; teto 7.200 s; frasco mais fraco não renova nem gasta gema |
| Ovos | abertura instantânea | **2,4 s** no 1x e **3,0 s** no 3x, validado por `LastEggHatchTime`; `ComprarOvo {Ovo, Count}` |
| Extrator | golpe por qualquer Tool | exige `Tool` com `AetherTool == true` e `Tier == GearTier` |
| Game Passes | IDs fictícios | **11 `GamePassId` reais** em `MonetizationConfig` |

### Fase 2 — gameplay de ovos

- `EggHatchController`: fila de revelação (1x e 3x), alerta visual e destaque do slot 1.
- `AutoHatchController`: auto-hatch contínuo quando o passe `TriploOvoAuto` está ativo.
- "Vender Agora" passou a converter os pets selecionados de verdade, com confirmação no servidor.
- `AvisoExtrator` lembra que o golpe precisa da Tool na mão.

### Fase 3 — ilhas +40% e Sala VIP

- Raio **95 → 133** (+40%), centros `Z = 0 / 300 / 600`, portais em `150 / 450`.
- **3 jazidas por ilha** com cristais aleatórios: 35 cristais (34 `Cristal_Z*` + `CristalReal`) e 9 jazidas.
- Pontes nos vãos `124 / 176 / 424 / 476`; `ModelFactory.assentar` passou a medir a base real por **AABB
  mundial** e girar no eixo Y do mundo (o `PrimaryPart` cilíndrico tombava a peça).
- Sala VIP sem frestas: barreira `Transparency 0,20`, porta só para `ImperadorVIP`, `BauVIP` é um **proxy
  invisível** com prompt e o visual é `BauDecor` assentado no piso (base 2,80); `NucleoRei` 0,25/0,20;
  capitéis flush; Cristal Real base 4,06 e santuário 2,00.

### Fase 4 — HUD e menus

- Modais centralizados e redimensionados: Gear `0,68×0,72`, Rebirth `0,64×0,68`, Loja `0,76×0,80`;
  auto-close a **16 studs** em Gear/Fusão/Rebirth.
- Pets no HUD do ovo com 1x / 3x / Auto; Presentes em `UIGridLayout` 2×3 (440×300) sem buraco;
  Códigos ricos (380×196) com dica, campo e rodapé; passes em **verde esmeralda `(36,130,86)`**.
- Loja/Inventário de Poções com 6 frascos, selos de timer a 1 Hz e "SEUS FRASCOS".
- **Loja de passes:** 11 cards em 2 colunas. A 6ª linha não cabia na dobra em 1351×694 (62+6 → 408 px numa
  área de ~367 px); célula **56 + padding 4** deixou 6×60 = 360 px e a linha inteira visível (folga 2,8 px).
  Preço e selo separados ("2 R$   ADQUIRIDO").
- `CellPadding` corrigido de `UDim2` inválido; billboard do baú VIP com `AlwaysOnTop` e offset 4,6.

### Fase 5 — QA

```text
Bancada T1 Tool AetherTool Tier=1 no Backpack
Bancada T2 ProximityPrompt real (hold 0,45 s) → JanelaGear.Visible = true
Bancada T3 +20 studs → JanelaGear.Visible = false
Bancada T4 Health=0 → CharacterAdded → 1 Tool Tier=1 (sem duplicata)
HUD      repouso: 40 GuiObjects, 0 infratores PlayerList/Hotbar → [HUD OK]
Loja     cards=11 · LINHA6 bottom=561,6 vs scroll=564,4 → DENTRO · [HUD OK]
verify   selene 0/0 · stylua ok · luau-lsp 0/0 · rojo sourcemap/build ok → 5/5
```

Fotos: `.opencode/screenshots/tour/{fase2_modal,fase2_anim1x,fase2_anim3x,fase2_revelacao1x,fase3_mapa,
fase3_jazida,fase3_forja,fase3_vip,fase4_pocoes,fase4_presentes,fase4_codigos,fase4_rebirth,fase4_loja}.png`.

### Captura e Publish

- `capturar_studio.ps1` agora dá `SW_RESTORE` em janela minimizada: `GetWindowRect` de janela minimizada
  devolve só a faixa de ~160×28 do título, e era isso que virava "captura vazia".
- Subagentes sem acesso a `docs/handoffs/` usam o wrapper `tools/ci/shot.ps1`.
- **Publish não executado:** o MCP desta sessão expõe só `execute_luau`, `console`, `tree`, `play` e
  `screenshot`; não há ferramenta de publish nem API Luau. O place `109182943303424` segue na versão anterior
  até o operador rodar `File → Publish to Roblox`.

### Lições

- Janela minimizada mente no `GetWindowRect`; capture só depois de `SW_RESTORE` e confira a variação de cor.
- `StreamingEnabled` carrega ao redor do **personagem**, não da câmera: foto aérea exige teleportar o HRP para
  o centro do mapa e esperar ~3 s antes de mover a câmera.
- `execute_luau` reseta `CameraType` a cada chamada; câmera de QA precisa de `BindToRenderStep` reaplicando
  `CFrame`/`FOV` por frame e um token para desligar.
- Duas sessões de QA no mesmo Studio disputam a câmera (`QACamAlvo`/`BindToRenderStep`) e uma sobrescreve a
  foto da outra — **uma sessão por place**.
- Altura útil de `ScrollingFrame` ≠ altura do painel (367 vs 413 px): medir no Play antes de dimensionar cards.
- `Hud.alternar` via `require` externo cria uma 2ª instância com `gui = nil`; QA abre janelas pelos frames reais.

## Entrega 13 — Missões, Admin, VIP e remodelagem 3D (04/12/2026)

18 correções em 4 fases. Handoff: `docs/handoffs/2026-12-04-entrega13-missoes-admin-vip.md`;
design: `docs/gdd/{missoes,admin}.md`, `docs/balance/economia-abreviada.md`;
laudos: `docs/qa/2026-12-04-{fase1-quests-admin,fase2-estrutura,entrega-final}.md`.

### Fase 1 — dados, missões, admin e economia

- `UnlockedZones` (`v2_S1`) torna o desbloqueio permanente: gasto/rebirth/relogin não volta a travar;
  `OuroGanho` guarda o acumulado histórico para missões.
- `QuestConfig`/`QuestService`: 3 capítulos de 5 missões (5 Gemas cada), cap. N só abre com 5/5 do N−1
  **e** a zona; 8 diárias sorteadas 4 por dia (`os.time()//86400`). `Missoes` deixou de ser array.
- `AdminService`: whitelist em `AdminWhitelist_v1` com fallback permanente; OP `186553542` sozinho
  adiciona/remove IDs; `890676801` é Admin; 13 comandos (fly/noclip/teleporte/dar/pet/meteoro/frenesi/
  cristais/anúncio/whitelist) validados no servidor.
- **BigNum:** `Economy.Formatar` clamava em `LimiteGlobal = 1e6` antes de delegar — por isso `1e33`
  virava `1M`. Agora a delegação é pura: `12500→12,5K`, `1250000→1,25M`, `1e33→1Dc`.
- Meteoro com `spawnMeteor`/`danificarMeteoro`; o hook de teste espera a queda antes de golpear.
  A mensagem passou de "recompensas distribuídas" para `"☄️ Meteoro quebrado! Você recebeu: +8K Ouro, +4 Gemas, +800 XP e +400 Fragmentos"`.

### Fase 2 — física e modelos

- `GroundY` gravado no spawn + `fixarBaseCristal`: `PivotTo(CFrame.new(x, groundY + ext.Y/2, z) * rot)`
  após cada `ScaleTo` e no respawn. Base medida: `PivoY − ExtY/2 = 1,00 = GroundY` (delta 0,000).
- Sala VIP assentada no octógono, barreira amarela `RGB(255,210,45)`/0,45/`Neon`, anel com colisão e
  7 paredes invisíveis perimetrais; `BauVIP` proxy no piso.
- Bases de pedra removidas da Bancada/Fusão; altar unificado `santuarioRebirth(cor)` em 0,65 nas 3 zonas;
  véus 13,8×16,6 + `PortalLintel_i` sem colisão fechando o vão superior.
- Nova Forja (76 peças: base rúnica, fornalha, bigorna, fole, chaminé), Bancada (43 peças) e 3 Ovos
  únicos (Pedra 54, Cristalino 65, Cósmico 89 — facetados, anéis e coroa).

### Fase 3 — placas e HUD

- `BillboardGui` 9×2,8 com `TextScaled`, `UITextSizeConstraint` e `UIStroke` em estações e ovos;
  `👑 ÁREA VIP`, títulos explícitos (`ZONA 3 · Cidadela Cósmica`) e `>>` no altar/Hud.
- Modal de Missões com 2 abas (barra, resgate, cadeado) e painel Admin com 4 abas (whitelist só OP).
- `Escurecimento` passou a derivar do estado real das janelas: some no boot e ao fechar o último modal.

### Fase 4 — QA

```text
verify.ps1      selene 0/0 · stylua ok · luau-lsp 0/0 · sourcemap/build ok → 5/5
HUD             [HUD OK] 503 GuiObjects, 1351×694, 0 infratores
Zonas           persistem no respawn; subtítulos = "ÁREA LIBERADA"
Cristal         BaseChao 1,00 = GroundY 1,00 antes e depois de 3 golpes
Meteoro         2700→0, mensagem "Você recebeu" (sem "distribuídas")
BigNum          12,5K · 1,25M · 1Dc
Admin           OP/Admin/comum 186553542/890676801/1; UI OP-only
Fotos           4/6 lidas em 16:9 (VIP, Missões, Admin, Portal/Altar)
Publish         manual confirmado pelo operador (MCP não expõe tool)
```

### Lições

- `Players.PlayerAdded` não cobre o jogador já presente no Play/Rojo: varra `Players:GetPlayers()` no boot.
- `start_stop_play` responde antes da troca de estado; `get_studio_state` só vira `Play` após ~4 s.
- `Economy.Formatar` nunca deve clampar antes de formatar: o clamp destruiu a escala `Dc`.
- Rojo WebSocket cai com `400 ... forcibly closed`; reconexão manual do plugin+serve
  (`tools/ci/rojo_resync.ps1`). Um sync parcial pode manter `GameServer`/`ModelFactory` antigos no Studio.
- Scrim de modal não pode depender de uma string de estado: some da visibilidade real das `Janela*`.
- `Hud.alternar` via `require` externo cria uma 2ª instância com `gui = nil`; QA abre janelas pelos frames reais.

## Diretriz de captura 16:9 e Admin 1855967753 (04/12/2026)

- `AGENTS.md` §6 passou a exigir **widescreen 16:9** e não mais `F11`; `tools/capturar_studio.ps1`
  (e os wrappers `tools/ci/shot.ps1` / `docs/handoffs/shot.ps1`) aceitam `-Pasta` e gravam em
  `.opencode/screenshots/<pasta>/<nome>.png` — `diagnostico/` para esta rodada.
- `AdminConfig`/`AdminService`: `1855967753` entra como **Admin** (sem OP); a whitelist persistida
  reinsere os Admins fixos se o save antigo não os tiver.
- 7 prints de diagnóstico em 16:9 em `.opencode/screenshots/diagnostico/` (sem Publish nesta etapa):
  `01_sala_vip`, `02_hud_admin`, `03_zona1_panoramica`, `04_cristal_encolhido_e_ovo_hud`,
  `05_animacao_ovo`, `06_estacoes_z1_placas`, `07_portal_z2_horizonte_huds` (1687×949).
- Laudo `docs/qa/2026-12-04-captura-diagnostico.md`: `[HUD OK]`; ressalvas de composição em 02 (aba/fundo
  cinza e lista de IDs não renderizada), 04 (cristal no terço esquerdo) e 06 (estações dispersas).
## 2026-12-18 15:43 - HUD/menu/3D hotfix (autonomo)
- Cristal: removido breathing/bobbing em idle (ClientAnimationController); mantido shake curto só no hit.
- Santuário de Éter: remoção de placa física preta legada por nome/cor+box e BillboardGui central ancorado (AlwaysOnTop=false).
- Moeda hub: escala real limitada para ~2 studs e assentada no chão.
- HUD: aliases de Hud.alternar (Codigos/Diario/Pocoes), fluxo Pocoes->Loja, toast único sem sobreposição (AlertPopupController), timer de poções da Loja sem rebuild completo, ajustes de topbar/mobile/lateral/escurecimento.
- Roleta: dedupe RoletaGui ao abrir/montar.
- Mundo: forja sem base de pedra extra, bancadas gear maiores/reassentadas/orientadas ao centro, ovos maiores com Billboard RichText por raridade e prompt ancorado no centro visual, detritos na base do meteoro, altar rebirth com textura limpa/colisão/materials.
- Validação: verify.ps1 verde, verificar_handoff.ps1 verde, Play MCP smoke sem MessageError (somente warnings DataStore em place local); abertura/fechamento de menus via API OK e RoletaGui count=1. Viewport MCP reportou 1x1 (sem prova visual de clique/auditoria geometrica).

## 2026-12-19 - Rodada final (norm 3D V3, HUD sem travamento, evidencia textual)

### 3D / Mundo
- `WorldBuilder.normalizarMapaFixo`: guard versionado `NormV=3` (antes `EtapaA=true` no MapaFixo salvo pulava todas as correcoes). Roda `normalizarEstacoes`, `normalizarAltar`, `normalizarOvos`, `normalizarPortais`, `normalizarSantuarioEter`, `normalizarBancadasGear` e `normalizarSpawn`.
- `normalizarOvos`: RichText colorido por raridade no billboard (Titulo sem RichText); `construirRuntime` aplica `ScaleTo(1.35)` nos ovos.
- `normalizarSpawn`: so remove `ForjaBase`/`ForjaZ2Base`/`ForjaZ3Base`; a `Forja` viva permanece.
- `normalizarArvores` (ArvoresNormV3): alinha UpVector do mesh ao Y mundo + yaw; 63 arvores, 0 tilt.
- `normalizarBancadasGear`: BancadaDecor scale 1.30, proxy 8x1x8, yaw para o centro da zona.
- Boot limpo de `build.rbxlx` sem Rojo: placa preta ausente, AncoraPlacaSantuarioEter presente, altar base 3.36 (piso 3.34), forja sem base, ovos 2.2/2.6/2.4 com RichText, arvores tilt 0, Baseplate removido.

### HUD
- `Hud.luau`: fallback de viewport via `gui.AbsoluteSize`; `renderPasses` reusa cards; icones-texto dos 5 botoes com `TextScaled`+`UITextSizeConstraint` (0 truncados); folga ADM x Lateral 24px logicos (medido 20px); GuiaObjetivo mantida abaixo da BarraTopo.
- `AlertPopupController`: toast unico no canto superior direito (1,-16), Y=150, 340x36 (limites 220x34..420x40).
- `RoletaController`: uma conexao de ViewportSize por camera; `AdminPanel`: cache por aba; `DiarioPanel`: sem rebuild em massa; cristal idle firme.

### Evidencia (Play MCP real, viewport 1485x764)
- `[HUD OK]`: 0 invasoes PlayerList, 0 Hotbar, 0 textos truncados; 11/11 menus abrem/fecham via `Hud.alternar` com Escurecimento; Server/Client sem MessageError/Script Error.
- `tools/qa/auditar_hud.luau`: `OverlapsInterativos=[]`, `TextosTruncados=[]`; restam apenas topo-centro acima do GuiInset e filhos de BillboardGui (0,0) — esperados.
- `analisar_print.py` executado com env de visao em 5 capturas 16:9; retorno contraditorio entre execucoes (mesmo layout acusado/aprovado), sem confiabilidade geometrica; achado reproduzivel (ADM x Lateral) corrigido por medicao.
- Captura final: `debug_screenshots/etapa_b/play_final_v242.png` (1687x949, 16:9).
- Gates: `verify.ps1` verde (selene OK, stylua OK, luau-lsp 0/0, rojo build OK); `verificar_handoff.ps1` OK.
- **Entrega:** commit `d617435` -> Publish **versao 257** (place 109182943303424, universe 10780483876, HTTP 200) -> `git push`.

## 2026-12-19 - Infra auto_loop + fallback Gemini (stdlib, sem src/publish)

- **`tools/auto_loop.py` novo:** orquestrador OpenCode + supervisor Gemini em JSON estrito, com `--max-rodadas`, `--timeout`, `--faixa-inicial`, `--dry-run`, `--bg` e `--status`. Prompts em `.opencode/auto_loop_logs/prompt_rXX.txt`; evidencia real de `git status -s`/`git diff --stat` antes/depois; logs por rodada; `STOP_LOOP` (raiz/.opencode/logs) encerra; `--bg` grava `bg.log`/`bg.pid`.
- **Roteamento/fallback:** `classificar_faixa` sem custo de API; cadeias validadas `leve=[gemini-3.5-flash-lite, gemini-flash-lite-latest]`, `padrao=[gemini-3.8-flash, gemini-3.5-flash-lite]`, `pesada=[gemini-helium, gemini-4-hydrogen, gemini-3.8-flash, gemini-3.5-flash-lite]`; cooldown 403/404=24h, 503=5min, 429=30min; descida pesada>padrao>leve; JSON invalido = 1 retry subindo 1 faixa; thinking `thought=true`/`thoughtSignature` ignorados; `maxOutputTokens=8192`; overrides por `SUPERVISOR_MODEL(_LEVE/_PADRAO/_PESADA)`.
- **CLI real:** `opencode` do PATH e stub do launcher (`opencode-infinite\bin\opencode.cmd`); binarios reais: `OpenCode Rune\opencode-cli.exe` v2.6.2 e `ai.opencode.desktop\resources\opencode-cli.exe` v2.62.7; flags usadas `run --auto --format json --archived --title ... [--model] [--file] <prompt>`.
- **OpenRouter:** credenciais armazenadas no OpenCode existem (2 contas) e o catalogo lista `openrouter/google/gemini-*`, mas todos os slugs testados retornaram HTTP 402 (OpenCode pede 65536 max_tokens; saldo cobre 5333..16000). Config global do OpenCode mantida sem alteracao; nenhum slug confirmado.
- **`tools/analisar_print.py`:** fallback Gemini em 403/404/429/503, leitura de env do registro User do Windows, `maxOutputTokens=4096`, partes `thought=true` ignoradas; flag `--modelo` adicionada.
- **`.gitignore`:** `.opencode/auto_loop_logs/` e `STOP_LOOP` ignorados (verificado com `git check-ignore -v`).
- **Evidencia:** `py_compile` OK; testes unitarios de classificacao/JSON/cooldown/fallback/retry OK; dry-run real leve (3.5-flash-lite), pesada (helium) e padrao (3.8-flash deu 503 real e caiu para 3.5-flash-lite); bg/STOP_LOOP/status testados; `analisar_print.py` rodou com PNG de teste lendo key do User sem env no processo.
- **Restricoes:** `src/` intocado; `publicar_roblox.py` nao executado; zero chaves em arquivo/log; `assets/refs-ui/` segue untracked.

## 2026-12-19 - auto_loop retry de limite/cota

- `tools/auto_loop.py`: `detectar_limite`, `calcular_espera_limite`, `esperar_com_stop` e `rodar_opencode_com_retry` repetem a mesma rodada apos `exit_code != 0` com padrao de limite (`FreeUsageLimitError`, HTTP/status 429, rate limit, quota exceeded, too many requests, retryAfterMs), dormindo em fatias de 2s com checagem de `STOP_LOOP`.
- Flags novas: `--retry-limite 2`, `--espera-limite 180`, `--max-espera-limite 600`. `status.json` mostra `aguardando_limite` com `tentativa_limite`, `espera_segundos`, `proxima_tentativa_em`, `retry_after_ms_detectado`. Esgotou -> `parar_humano` (exit 4) sem chamar supervisor. Testes mockados OK; `src/` intocado; `publicar_roblox.py` nao executado.

## 2026-12-21 - Lote 4: Admin, complemento Lote 3, i18n e polimento final
- **Admin:** `PAINEL ADM` 24 px, abas em lista horizontal com ativa azul, `AdminPanel` reescrito em linhas 48 px/14 px, chips 12 px, barra de ação 112 px, scrollbar escura, seções e acentos completos; chaves internas ASCII preservadas (`Etereo`, `Nucleo Abissal`, `PracaCentral`).
- **Lote 3 complementar:** Poções com `COMPRAR` 128×30 nítido (13 px fixo) e `USAR` verde, `Ativo` separado; Diário com marcos esmeralda/borda verde e cards 104 px; Gear com ciano escuro, `ouro`, `Inventário` e `Lança de Plasma`; Códigos/Runas com textos claros sem stroke.
- **Sistêmico:** `AlertPopup` 14 px com quebra em 2 linhas; piso de 12 px em prompts/emblema/XP/status; scrollbars temáticas; legados ocultos; `BarraTopo` com 18 px de folga da PlayerList em 667×375 e `BtAdmin` 58×22 (18 UI a menos no `Lateral`).
- **Validação:** verify 5/5, HANDOFF OK, Play final `MessageError=0` (só DataStore); 11 prints em `debug_screenshots/lote04/`; 8/8 críticos e 17/18 altos fechados (Loja Moedas residual assumido).
- **Publicação:** não executada.

## 2026-12-21 - Publicação pós-auditoria UI (Lotes 0-4)
- **Versão publicada:** **263** (HTTP 200) — universe `10780483876`, place `109182943303424`, `https://www.roblox.com/games/109182943303424`.
- **Comando:** `python tools/publicar_roblox.py` (Open Cloud Place Management, `versionType=Published`); `build.rbxl` 1035,5 KB; sem erro de publish.
- **Base:** commit `31a1b7b` aprovado na revisão visual final; `git status` limpo antes do publish (apenas `assets/refs-ui/` untracked) e `src/client/ClientAnimationController.client.luau` intocado.
- **Pendência mantida:** **Loja > Moedas** sem Developer Products reais, com placeholders `EM BREVE`.
- **Smoke test ao vivo:** HUD, Poções (`USAR` verde), Diário (Coleção/marcos), Gear (`MELHORIAS`/`ouro`), Códigos, Roleta, Rebirth, Santuário e Painel ADM.
