---
id: pipeline-sfxmint-manifesto
tipo: guia
dominio: audio
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [assets/sfx/manifesto_sfx.json, tools/sfxmint_fetch.py, tools/sfxmint_daily.ps1, tools/subir_sfx_roblox.py, src/shared/config/SfxConfig.luau, src/client/SfxPlayer.luau, src/client/Sons.luau, docs/tooling/pipeline-sfxmint.md]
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
| `ui_success` | `assets/sfx/ui_success.ogg` | faltando | ogg | 0.430 | 0.55 | — | `feedback-success-67` | — |
| `ui_error` | `assets/sfx/ui_error.mp3` | faltando | mp3 | 0.344 | 0.5 | — | `feedback-error-76` | — |
| `ui_select` | `assets/sfx/ui_select.ogg` | faltando | ogg | 0.925 | 0.45 | — | `ui-menu-09` | — |
| `mine_hit` | `assets/sfx/mine_hit.mp3` | faltando | mp3 | 0.425 | 0.55 | 0.92-1.08 | `rock-crumbling-03` | — |
| `egg_shake` | `assets/sfx/egg_shake.mp3` | faltando | mp3 | 1.490 | 0.5 | — | `spray-paint-06` | — |
| `egg_hatch` | `assets/sfx/egg_hatch.mp3` | faltando | mp3 | 1.572 | 0.6 | — | `egg-crack-09` | — |
| `roulette_tick` | `assets/sfx/roulette_tick.mp3` | faltando | mp3 | 0.384 | 0.4 | — | `prize-wheel-spin-11` | — |
| `roulette_win` | `assets/sfx/roulette_win.mp3` | faltando | mp3 | 2.210 | 0.6 | — | `casino-jackpot-chime-04` | — |
| `fusion_complete` | `assets/sfx/fusion_complete.mp3` | faltando | mp3 | 1.894 | 0.6 | — | `magic-buff-01` | — |
| `rebirth_fanfare` | `assets/sfx/rebirth_fanfare.ogg` | faltando | ogg | 0.910 | 0.65 | — | `feedback-achievement-39` | — |
| `sell_coins` | `assets/sfx/sell_coins.ogg` | faltando | ogg | 1.185 | 0.5 | 0.92-1.08 | `office-cash-register-13` | — |
| `potion_use` | `assets/sfx/potion_use.mp3` | faltando | mp3 | 1.473 | 0.5 | — | `magic-sparkle-21` | — |

**Prontos:** 3/15 · faltam 12/15 · limite SFXMint 3 downloads/dia · reset 00:00 UTC / 21:00 BRT · automação Windows `AetherForge-SFXMint-Daily` 21:05.
%% AUTO:END %%

## Política permanente de áudio (ADR-006)

- **Zero sons irritantes**, repetitivos ou estridentes; preferência permanente do usuário ([[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).
- **Pitch aleatório 0.92–1.08** (`Sound.PlaybackSpeed`) obrigatório em todo `hit` (ex.: `mine_hit`), `footstep` (futuro) e `pickup` (ex.: `sell_coins` e futuros pickups). No manifesto: `audio_policy` global + `pitch_range` em `mine_hit` e `sell_coins`.
- **Limite de vozes e cooldown:** no máximo 1–2 instâncias simultâneas por evento e cooldown mínimo por evento (ex.: hits não disparam mais de uma vez a cada ~0,05–0,10 s; nunca sobrepor o mesmo som em rajada). `Sons.luau` hoje alterna 2 canais; ao integrar os 15 sons, manter pool limitado e respeitar cooldown.
- Volumes sugeridos no manifesto (0,40–0,65) são teto inicial; ouvir cada arquivo antes de subir/aprovar.

## Automação diária (SFXMint)

- **Limite:** 3 downloads diferentes/dia (site + API somados); reset **00:00 UTC / 21:00 BRT**.
- **Task Scheduler:** tarefa Windows `AetherForge-SFXMint-Daily` diária às **21:05** (horário local -03:00) com `-StartWhenAvailable`; executa `tools/sfxmint_daily.ps1` (lê `SFXMINT_API_KEY` do escopo User sem imprimir; consulta `--status`; se 15/15 grava `COMPLETO (15/15)` em `assets/sfx/sfxmint_daily.log` e remove a própria tarefa; senão roda `--baixar --quiet`, loga e atualiza a vault com `tools/atualizar_vault.py` se baixou arquivo novo). **Nunca commita.**
- **OpenCode Automations:** já existe a automação "Verificação diária de gates (verify.ps1)" às 09:00 `America/Sao_Paulo`; não duplicar a coleta SFXMint (Task Scheduler e o primário, roda sem tokens e com app fechado). Opcionalmente, o agente pode ler `assets/sfx/sfxmint_daily.log` ou rodar `--status` sob demanda.
- **Comandos úteis:**
  - `python tools/sfxmint_fetch.py --status` (local, sem rede: X/15, faltam, reset);
  - `python tools/sfxmint_fetch.py --baixar --quiet` (1 linha; pula arquivo existente > 0 bytes; em HTTP 429 para imediatamente e oculta URLs `/pay/...` nos logs);
  - `powershell -ExecutionPolicy Bypass -File tools/sfxmint_daily.ps1 -DryRun` (teste seguro, sem gastar cota);
  - `python tools/subir_sfx_roblox.py` (dry-run por padrão; só `--confirmar` com aprovação).

## Pré-flight da automação 21:05 (22/12/2026 — sem gastar cota)

- **`python.exe` resolvido:** `tools/sfxmint_daily.ps1` agora procura o caminho absoluto (`C:\Users\w\AppData\Local\Programs\Python\Python312\python.exe`, fallbacks em `LOCALAPPDATA` e `Get-Command python.exe`) e falha com código 2 se não achar; não depende do `PATH` do Task Scheduler.
- **Ação da tarefa:** `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "C:\Projetos\NOME-DO-JOGO\tools\sfxmint_daily.ps1"` (fuso local -03:00, `StartWhenAvailable=True`, `ExecutionTimeLimit=PT15M`).
- **Chave `SFXMINT_API_KEY`:** presente no escopo **User** (`USER_SCOPE_KEY_PRESENT=True`, `PROCESS_SCOPE_KEY_PRESENT=False`); o script copia para o processo sem imprimir o valor. **Nunca** registrar a chave em log/arquivo.
- **Teste mínimo (`Start-Process -UseNewEnvironment -DryRun`):** exit 0 e log gravado em `assets/sfx/sfxmint_daily.log`: `[2026-12-22 18:08:49] DRYRUN - sem download | SFXMint: 3/15 prontos | faltam 12/15 | reset 00:00 UTC / 21:00 BRT`.
- **Task Scheduler:** `State=Ready`, `NextRunTime=22/12/2026 21:05:00`, `LastTaskResult=267011` (ainda não executou), `NumberOfMissedRuns=0`.
- **Cota:** 3/3 downloads do dia já gastos; nenhum `--baixar` foi executado neste pré-flight; a tarefa roda às 21:05 BRT, após o reset (00:00 UTC).

## Integração (módulo central criado; IDs reais pendentes)

- **`src/shared/config/SfxConfig.luau`** (`--!strict`): catálogo dos **15 eventos** do manifesto com `Id = ""` (vazio = no-op seguro), `Categoria`, `Volume`, `Cooldown`; `CategoriasPitch = {"hit", "footstep", "pickup"}`, `PitchMin = 0.92`, `PitchMax = 1.08`, `MaxVozes = 2`.
- **`src/client/SfxPlayer.luau`** (`--!strict`): `SfxPlayer.tocar(evento)` retorna `false` sem erro quando o `Id` está vazio ou o som está desligado (`Sons.estaLigado()`), respeita cooldown, usa 2 canais reutilizáveis por evento, limita a 2 vozes simultâneas e randomiza `PlaybackSpeed` em `[0.92, 1.08]` para `hit`/`footstep`/`pickup`. `pararTudo()` interrompe os SFX.
- **Guia de fiação futura:** depois de ouvir/aprovar e subir os 15 sons (`python tools/subir_sfx_roblox.py --confirmar`), preencher cada `Id` em `SfxConfig.luau` com `rbxassetid://<id_real>` e chamar `SfxPlayer.tocar("ui_click")`/`"mine_hit"`/`"sell_coins"` etc. na UI/gameplay (cliente). `Sons.luau` continua com os 9 sons locais `rbxasset://` em 2 canais como fallback e chave liga/desliga; nenhum dos 15 eventos SFXMint está ligado ainda e `src/client/ClientAnimationController.client.luau` permanece intocado.
- `tools/subir_sfx_roblox.py` imprime, no dry-run e após upload, o destino exato em `src/shared/config/SfxConfig.luau`; nenhum ID fictício foi criado. A entrega no jogo fica para o próximo publish controlado (v263 segue publicada).

## Ligações

- [[MOC - Arte 3D e Audio]] · [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]] · [[docs/vault/04 - Roadmap e Modelos 3D|04 - Roadmap e Modelos 3D]] · `docs/tooling/pipeline-sfxmint.md`
