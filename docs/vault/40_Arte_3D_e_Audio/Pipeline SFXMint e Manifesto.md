---
id: pipeline-sfxmint-manifesto
tipo: guia
dominio: audio
status: ativo
versao_ref: v263
atualizado_em: 2026-12-27
arquivos_fonte: [assets/sfx/manifesto_sfx.json, tools/sfxmint_fetch.py, tools/sfxmint_daily.ps1, tools/subir_sfx_roblox.py, tools/preparar_sfx_upload.py, src/shared/config/SfxConfig.luau, src/client/SfxPlayer.luau, src/client/Sons.luau, src/client/init.client.luau, src/client/Hud.luau, src/client/gameplay/RoletaController.luau, src/client/gameplay/EggHatchController.luau, src/client/gameplay/AdminPanel.luau, src/client/ui/DiarioPanel.luau, docs/tooling/pipeline-sfxmint.md]
tags: [audio, referencia]
---

# Pipeline SFXMint e Manifesto

Guia operacional: `docs/tooling/pipeline-sfxmint.md`. Catálogo curado: `assets/sfx/manifesto_sfx.json` (15 sons **CC0 1.0** de `https://sfxmint.com`, MCP `https://sfxmint.com/mcp`). Nenhum `rbxassetid://` inventado; nenhum áudio vai para o Git.

## Tabela viva do manifesto

%% AUTO:START %%
Política de áudio: `no_annoying_sounds=True`, categorias `hit, footstep, pickup`, pitch `[0.92, 1.08]` (ADR-006).

| Evento | Arquivo local | Estado | Formato | Duração (s) | Volume | Pitch | Slug SFXMint | Asset Roblox |
|---|---|---|---|---:|---:|---|---|---|
| `ui_click` | `assets/sfx/ui_click.ogg` | pronto (29032 B) | ogg | 0.915 | 0.45 | — | `ui-click-57` | — |
| `ui_toggle` | `assets/sfx/ui_toggle.ogg` | pronto (16009 B) | ogg | 0.140 | 0.5 | — | `ui-toggle-09` | — |
| `ui_notify` | `assets/sfx/ui_notify.ogg` | pronto (34453 B) | ogg | 1.045 | 0.5 | — | `futuristic-ui-button-chime-01` | — |
| `ui_success` | `assets/sfx/ui_success.ogg` | pronto (18056 B) | ogg | 0.430 | 0.55 | — | `feedback-success-67` | — |
| `ui_error` | `assets/sfx/ui_error.mp3` | pronto (6730 B) | mp3 | 0.344 | 0.5 | — | `feedback-error-76` | — |
| `ui_select` | `assets/sfx/ui_select.ogg` | pronto (31452 B) | ogg | 0.925 | 0.45 | — | `ui-menu-09` | — |
| `mine_hit` | `assets/sfx/mine_hit.mp3` | pronto (8820 B) | mp3 | 0.425 | 0.55 | 0.92-1.08 | `rock-crumbling-03` | — |
| `egg_shake` | `assets/sfx/egg_shake.mp3` | pronto (25120 B) | mp3 | 1.490 | 0.5 | — | `spray-paint-06` | — |
| `egg_hatch` | `assets/sfx/egg_hatch.mp3` | pronto (26374 B) | mp3 | 1.572 | 0.6 | — | `egg-crack-09` | — |
| `roulette_tick` | `assets/sfx/roulette_tick.mp3` | pronto (7148 B) | mp3 | 0.384 | 0.4 | — | `prize-wheel-spin-11` | — |
| `roulette_win` | `assets/sfx/roulette_win.mp3` | faltando | mp3 | 2.210 | 0.6 | — | `casino-jackpot-chime-04` | — |
| `fusion_complete` | `assets/sfx/fusion_complete.mp3` | faltando | mp3 | 1.894 | 0.6 | — | `magic-buff-01` | — |
| `rebirth_fanfare` | `assets/sfx/rebirth_fanfare.ogg` | faltando | ogg | 0.910 | 0.65 | — | `feedback-achievement-39` | — |
| `sell_coins` | `assets/sfx/sell_coins.ogg` | faltando | ogg | 1.185 | 0.5 | 0.92-1.08 | `office-cash-register-13` | — |
| `potion_use` | `assets/sfx/potion_use.mp3` | faltando | mp3 | 1.473 | 0.5 | — | `magic-sparkle-21` | — |

**Prontos:** 10/15 · faltam 5/15 · limite SFXMint 3 downloads/dia · reset 00:00 UTC / 21:00 BRT · automação Windows `AetherForge-SFXMint-Daily` 21:05.
%% AUTO:END %%

## Política permanente de áudio (ADR-006)

- **Zero sons irritantes**, repetitivos ou estridentes; preferência permanente do usuário ([[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).
- **Pitch aleatório 0.92–1.08** (`Sound.PlaybackSpeed`) obrigatório em todo `hit` (ex.: `mine_hit`), `footstep` (futuro) e `pickup` (ex.: `sell_coins` e futuros pickups). No manifesto: `audio_policy` global + `pitch_range` em `mine_hit` e `sell_coins`.
- **Limite de vozes e cooldown:** no máximo 1–2 instâncias simultâneas por evento e cooldown mínimo por evento (ex.: hits não disparam mais de uma vez a cada ~0,05–0,10 s; nunca sobrepor o mesmo som em rajada). `Sons.luau` hoje alterna 2 canais; ao integrar os 15 sons, manter pool limitado e respeitar cooldown.
- Volumes sugeridos no manifesto (0,40–0,65) são teto inicial; ouvir cada arquivo antes de subir/aprovar.

## Automação diária (SFXMint)

- **Limite:** 3 downloads diferentes/dia (site + API somados); reset **00:00 UTC / 21:00 BRT**; até **10/mês via API/MCP** (teto atingido em 24/12/2026 — ver execuções abaixo).
- **Task Scheduler:** tarefa Windows `AetherForge-SFXMint-Daily` diária às **21:05** (horário local -03:00) com `-StartWhenAvailable`; executa `tools/sfxmint_daily.ps1` (lê `SFXMINT_API_KEY` do escopo User sem imprimir; consulta `--status`; se 15/15 grava `COMPLETO (15/15)` em `assets/sfx/sfxmint_daily.log` e remove a própria tarefa; senão roda `--baixar --quiet`, loga e atualiza a vault com `tools/atualizar_vault.py` se baixou arquivo novo). **Nunca commita.**
- **OpenCode Automations:** já existe a automação "Verificação diária de gates (verify.ps1)" às 09:00 `America/Sao_Paulo`; não duplicar a coleta SFXMint (Task Scheduler e o primário, roda sem tokens e com app fechado). Opcionalmente, o agente pode ler `assets/sfx/sfxmint_daily.log` ou rodar `--status` sob demanda.
- **Comandos úteis:**
  - `python tools/sfxmint_fetch.py --status` (local, sem rede: X/15, faltam, reset);
  - `python tools/sfxmint_fetch.py --baixar --quiet` (1 linha; pula arquivo existente > 0 bytes; em HTTP 429 para imediatamente e oculta URLs `/pay/...` nos logs);
  - `powershell -ExecutionPolicy Bypass -File tools/sfxmint_daily.ps1 -DryRun` (teste seguro, sem gastar cota);
  - `python tools/subir_sfx_roblox.py` (dry-run por padrão; lê `assets/sfx/upload/` por padrão e alerta eventos sem arquivo preparado; só `--confirmar` com aprovação).

## Pré-flight da automação 21:05 (22/12/2026 — sem gastar cota)

- **`python.exe` resolvido:** `tools/sfxmint_daily.ps1` agora procura o caminho absoluto (`C:\Users\w\AppData\Local\Programs\Python\Python312\python.exe`, fallbacks em `LOCALAPPDATA` e `Get-Command python.exe`) e falha com código 2 se não achar; não depende do `PATH` do Task Scheduler.
- **Ação da tarefa:** `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "C:\Projetos\NOME-DO-JOGO\tools\sfxmint_daily.ps1"` (fuso local -03:00, `StartWhenAvailable=True`, `ExecutionTimeLimit=PT15M`).
- **Chave `SFXMINT_API_KEY`:** presente no escopo **User** (`USER_SCOPE_KEY_PRESENT=True`, `PROCESS_SCOPE_KEY_PRESENT=False`); o script copia para o processo sem imprimir o valor. **Nunca** registrar a chave em log/arquivo.
- **Teste mínimo (`Start-Process -UseNewEnvironment -DryRun`):** exit 0 e log gravado em `assets/sfx/sfxmint_daily.log` (registro histórico de 22/12/2026: SFXMint com 3 de 15 prontos, faltavam 12 de 15; reset 00:00 UTC / 21:00 BRT).
- **Task Scheduler:** `State=Ready`, `NextRunTime=22/12/2026 21:05:00`, `LastTaskResult=267011` (ainda não executou), `NumberOfMissedRuns=0`.
- **Cota:** 3/3 downloads do dia já gastos; nenhum `--baixar` foi executado neste pré-flight; a tarefa roda às 21:05 BRT, após o reset (00:00 UTC).

## Execuções e auditoria (22–25/12/2026)

- **22/12 21:05 (agendada):** baixou **3** (`ui_success.ogg` 18.056 B, `ui_error.mp3` 6.730 B, `ui_select.ogg` 31.452 B) → **6/15 prontos, 9/15 faltando**; `assets/sfx/manifesto_sfx.json` atualizado (`gerado_em: 2026-12-23T03:53:15Z`, `arquivo_baixado: true` e `bytes` nos 6) e vault regenerada. Em seguida a cota diária respondeu HTTP 429.
- **23/12 21:05 (agendada):** baixou **3** (`mine_hit.mp3` 8.820 B, `egg_shake.mp3` 25.120 B, `egg_hatch.mp3` 26.374 B) → **9/15 prontos, 6/15 faltando**; `Get-ScheduledTaskInfo` → `LastRunTime=23/12/2026 21:05:01`, `LastTaskResult=0`, `NumberOfMissedRuns=0`, `NextRunTime=24/12/2026 21:05:00`; log `[2026-12-23 21:05:11] baixar (exit 0): SFXMint: 3 baixado(s) nesta execucao | 9/15 prontos | faltam 6/15` + `vault atualizado apos 3 audio(s) novo(s)`; a cota diária respondeu HTTP 429 após os 3 downloads. `assets/sfx/manifesto_sfx.json` atualizado (`gerado_em: 2026-12-24T00:05:11Z`, `arquivo_baixado: true` e `bytes` nos 9). Restam 6 (`roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`); próximas execuções 24/12 e 25/12 às 21:05 BRT (12/15 → 15/15, auto-remove em 15/15).
- **23/12 00:53:15 (extra):** rodou `--baixar`, baixou **0** e recebeu HTTP 429 (nenhuma cota nova). Auditoria read-only: `AetherForge-SFXMint-Daily` tem **uma única** `CalendarTrigger` diária (`StartBoundary=2026-12-22T21:05:00-03:00`, `DaysInterval=1`), `MultipleInstancesPolicy=IgnoreNew`, `StartWhenAvailable=true`, `ExecutionTimeLimit=PT15M`; `LastRunTime=22/12/2026 21:05:00`, `LastTaskResult=0`, `NextRunTime=23/12/2026 21:05:00`, `NumberOfMissedRuns=0`; nenhuma outra tarefa SFX. O log `Microsoft-Windows-TaskScheduler/Operational` está desabilitado (`IsEnabled=False`), então o chamador não é rastreável; a evidência indica execução manual/externa do script, não catch-up do agendador. Nenhum ajuste na tarefa foi necessário.
- **24/12 21:05 (agendada):** baixou **1** (`roulette_tick.mp3` 7.148 B) → **10/15 prontos, 5/15 faltando**; log `[2026-12-24 21:05:06] baixar (exit 0): SFXMint: 1 baixado(s) nesta execucao | 10/15 prontos | faltam 5/15 | reset 00:00 UTC / 21:00 BRT | limite diario HTTP 429`; a tentativa seguinte (`roulette_win`) recebeu HTTP 429. `roulette_tick` foi o 10º download permitido via API/MCP; `assets/sfx/manifesto_sfx.json` atualizado (`gerado_em: 2026-12-25T00:05:06Z`).
- **25/12 21:05 (agendada):** baixou **0** (`roulette_win` bateu HTTP 429 de imediato e o loop de `tools/sfxmint_fetch.py` parou) → **10/15 prontos, 5/15 faltando**; log `[2026-12-25 21:05:05] baixar (exit 0): SFXMint: 0 baixado(s) nesta execucao | 10/15 prontos | faltam 5/15 | reset 00:00 UTC / 21:00 BRT | limite diario HTTP 429`; manifesto só atualizou `gerado_em: 2026-12-26T00:05:05Z`; nenhum arquivo novo. `Get-ScheduledTaskInfo`: `State=Ready`, `LastRun=25/12/2026 21:05:01`, `LastResult=0`, `NextRun=26/12/2026 21:05:00`, `MissedRuns=0`. **Causa/projeção:** o teto mensal de 10 downloads via API/MCP do SFXMint foi atingido em 24/12; o 429 persiste mesmo após o reset diário, então a automação não fecha 15/15 neste ciclo — os 5 restantes (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`) só após renovação de cota/período ou fonte manual (sem gastar cota). A tarefa só se auto-remove ao atingir 15/15.

## Integração (módulo central criado; IDs reais pendentes)

- **`src/shared/config/SfxConfig.luau`** (`--!strict`): catálogo dos **15 eventos** do manifesto com `Id = ""` (vazio = no-op seguro), `Categoria`, `Volume`, `Cooldown`; `CategoriasPitch = {"hit", "footstep", "pickup"}`, `PitchMin = 0.92`, `PitchMax = 1.08`, `MaxVozes = 2`.
- **`src/client/SfxPlayer.luau`** (`--!strict`): `SfxPlayer.tocar(evento)` retorna `false` sem erro quando o `Id` está vazio ou o som está desligado (`Sons.estaLigado()`), respeita cooldown, usa 2 canais reutilizáveis por evento, limita a 2 vozes simultâneas e randomiza `PlaybackSpeed` em `[0.92, 1.08]` para `hit`/`footstep`/`pickup`. `pararTudo()` interrompe os SFX.
- **Fallback e não-sobreposição:** nos pontos que já tinham som local, a chamada é `if not SfxPlayer.tocar("evento") then Sons.tocar("Legado") end`. Com todos os `Id == ""`, `tocar()` devolve `false` sem erro/aviso e o som legado continua igual (nenhum `rbxassetid://` inventado). Quando os IDs reais forem preenchidos, o `SfxPlayer` substitui o legado em vez de somar. Avisos que acompanham um evento próprio (venda, fusão, rebirth, gear) não disparam `ui_notify`; o `FloatText` de venda não dispara `mine_hit`/`Impacto`.

## Fiação dos 15 eventos no cliente

| Evento | Arquivo / ponto de chamada | Fluxo real |
|---|---|---|
| `ui_click` | `src/client/Hud.luau` — `aplicarContornos` (hook global de `GuiButton.MouseButton1Click`) | Qualquer botão do HUD/janelas; fallback `Sons.tocar("Clique")` |
| `ui_toggle` | `src/client/Hud.luau` — `botaoPreferencia` (Config) e `btnVerTodos` (Loja) | Alternar Som/Popups/Guia e Mostrar todos os passes |
| `ui_notify` | `src/client/Hud.luau` — `Hud.aviso` (quando `semSfx` é falso) | Avisos gerais; venda/fusão/rebirth/gear usam evento próprio |
| `ui_success` | `src/client/Hud.luau` — `Hud.codigoOk` (fallback `Premio`) e `src/client/init.client.luau` — `Evolucao` sem `->`/`REBIRTH` (upgrade de Gear, Baú VIP; fallback `Rebirth`) | Código resgatado, upgrade de Gear, Baú VIP |
| `ui_error` | `src/client/Hud.luau` — `Hud.codigoErro` (fallback `Erro`) e `src/client/gameplay/RoletaController.luau` — `RoletaController.erro` (fallback `Erro`) | Código inválido/usado e erro de roleta |
| `ui_select` | `src/client/Hud.luau` — abas Gamepasses/Poções/Moedas; `src/client/ui/DiarioPanel.luau` — abas Coleção/Missões; `src/client/gameplay/AdminPanel.luau` — `escolher` (linhas) e chips | Troca de aba e seleção de item no Admin |
| `mine_hit` | `src/client/init.client.luau` — `FloatText` de mineração (fallback `Impacto`) e `Critico` (golpe crítico/quebra) | Batida no extrator/cristal; pitch 0.92–1.08 (hit) |
| `egg_shake` | `src/client/gameplay/EggHatchController.luau` — início de `animarUm` | Início da chacoalhada do ovo (1x ou 3x) |
| `egg_hatch` | `src/client/init.client.luau` — `Eclosao` (fallback `Premio`) | Eclosão de ovo |
| `roulette_tick` | `src/client/gameplay/RoletaController.luau` — `girar` (loop `task.wait` acelerando, sem `RenderStepped`) | Giro da roleta |
| `roulette_win` | `src/client/gameplay/RoletaController.luau` — `girar` ao fim do tween (fallback `Sons.tocar("OvoLendario")`, no-op legado) | Prêmio da roleta |
| `fusion_complete` | `src/client/init.client.luau` — `Evolucao` com `"->"` (fallback `Rebirth`) | Fusão de pets concluída |
| `rebirth_fanfare` | `src/client/init.client.luau` — `Evolucao` com `"REBIRTH"` (fallback `Rebirth`) | Rebirth concluído |
| `sell_coins` | `src/client/init.client.luau` — `Aviso` com `"vendid"` (fallback `Venda`) | Venda na Forja; pitch 0.92–1.08 (pickup) |
| `potion_use` | `src/client/Hud.luau` — botão `Ativar` da Loja > Poções e clique no frasco (`Frascos`) | Ativar poção de boost |

- **Guia para ativar os sons:** depois de ouvir/aprovar e subir os 15 sons (`python tools/subir_sfx_roblox.py --confirmar`), preencher cada `Id` em `SfxConfig.luau` com `rbxassetid://<id_real>`. `Sons.luau` continua com os 9 sons locais `rbxasset://` em 2 canais como fallback e chave liga/desliga; `src/client/ClientAnimationController.client.luau` permanece intocado.
- `tools/subir_sfx_roblox.py` imprime, no dry-run e após upload, o destino exato em `src/shared/config/SfxConfig.luau`; nenhum ID fictício foi criado. A entrega no jogo fica para o próximo publish controlado (v264 `5d2da70` segue publicada).

## Preparo não destrutivo para upload (24/12/2026)

- **`tools/preparar_sfx_upload.py`** (stdlib + `ffmpeg`/`ffprobe`): lê o manifesto (`arquivo_baixado: true`), mede com `silencedetect` (-50 dB/30 ms) e `volumedetect`, corta silêncio inicial/final ≥ 0,10 s com margem 10 ms e fade-in 8 ms/fade-out 10 ms **só no lado cortado**, normaliza apenas pico < -6,0 dBFS (alvo -1,5 dBFS; teto ≤ -1,0 dBFS) e copia byte a byte os `PRONTO`; nunca altera os originais CC0 em `assets/sfx/`, grava em `assets/sfx/upload/` (ignorada no Git), revalida cada saída e gera `docs/tooling/sfx-upload-comparativo.md`.
- **Resultado 10/15 (26/12/2026):** total 203.194 B → 147.570 B; 12,277007 s → 7,678118 s; 6 aparados (`ui_click`, `ui_toggle` +18,10 dB, `ui_notify`, `ui_success`, `ui_select`, `roulette_tick` 0,383220 s → 0,183923 s e 7.148 B → 4.477 B), 4 cópias idênticas (`ui_error`, `mine_hit`, `egg_shake`, `egg_hatch`), 1 normalização; picos finais ≤ -1,0 dBFS; SHA-256 dos 10 originais inalterados; 10 arquivos em `assets/sfx/upload/`; 5 pendentes (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`). (Histórico 9/15 em 24/12: 196.046 B → 143.093 B; 11,893787 s → 7,494195 s.) Em 15/15 basta reexecutar o script (sem rede/cota SFXMint).
- **Cota e upload:** 10/15 baixados; a tarefa `AetherForge-SFXMint-Daily` está **`State=Disabled`** desde 26/12/2026 20:16:10 -03:00 (em 27/12/2026: `LastRunTime=25/12/2026 21:05:01`, `LastTaskResult=0`, `NextRunTime=27/12/2026 21:05:00`, `NumberOfMissedRuns=1`), pois o teto mensal de 10 downloads via API/MCP foi atingido (HTTP 429 em 24–25/12). `tools/subir_sfx_roblox.py` agora lê `assets/sfx/upload/` por padrão, valida existência/`bytes > 0`/`arquivo_baixado` e alerta os 5 eventos não preparados; dry-run listou 10 arquivos em 26/12 sem enviar nada.
- **Pré-requisito de código/HUD da v265 (27/12/2026):** OK — **congelado em `152a40e`** (docs-only; ciclo HUD/Código encerrado, `src/`/`tests/` sem diff desde `152a40e`). Retomada: fechar os 5 faltantes (reativar `AetherForge-SFXMint-Daily` na virada da cota mensal com `Enable-ScheduledTask -TaskName "AetherForge-SFXMint-Daily"` ou adicionar 5 arquivos CC0 manuais em `assets/sfx/`), rodar `python tools/preparar_sfx_upload.py` (15/15), ouvir manualmente `ui_toggle.ogg` (`59 ms`, `+18,10 dB`) e `ui_click.ogg` (`1,115 s`, pico `-1,0 dBFS`), subir os 15 via `tools/subir_sfx_roblox.py` (lê `assets/sfx/upload/`), preencher `roblox_asset_id` no manifesto e rodar `tools/mapear_sfx_ids.py` (dry-run → `--aplicar`); no dia do publish trocar `Config.VersaoExibicao` em `src/shared/GameConfig.luau:7` para `"Aether Forge · v265"`; guia em `docs/tooling/checklist-final-15-sfx.md`. Os 6 `Config.PacotesMoeda` seguem `EM BREVE` até a criação manual dos Developer Products.

## Ligações

- [[MOC - Arte 3D e Audio]] · [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]] · [[docs/vault/04 - Roadmap e Modelos 3D|04 - Roadmap e Modelos 3D]] · `docs/tooling/pipeline-sfxmint.md`
