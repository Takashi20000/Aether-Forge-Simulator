# assets/sfx — kit de áudio do Aether Forge (SFXMint, CC0 1.0)

- `manifesto_sfx.json` (versionado): catálogo curado dos 15 eventos de UI e gameplay com slug real, origem SFXMint, URL, duração, volume sugerido, `arquivo_local`, `arquivo_baixado`, `roblox_asset_id: ""` e política de áudio ADR-006 (`audio_policy` + `pitch_range: [0.92, 1.08]` em `mine_hit` e `sell_coins`).
- **Estado atual (26/12/2026, pós-execuções de 24/12 e 25/12 21:05 BRT): 10/15 baixados** (`ui_click.ogg` 29.032 B, `ui_toggle.ogg` 16.009 B, `ui_notify.ogg` 34.453 B, `ui_success.ogg` 18.056 B, `ui_error.mp3` 6.730 B, `ui_select.ogg` 31.452 B, `mine_hit.mp3` 8.820 B, `egg_shake.mp3` 25.120 B, `egg_hatch.mp3` 26.374 B, `roulette_tick.mp3` 7.148 B); **faltam 5/15** (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`). Em 24/12 21:05 a tarefa baixou `roulette_tick` (10/15) e recebeu HTTP 429; em 25/12 21:05 baixou 0 e recebeu HTTP 429 de imediato. O teto mensal de **10 downloads via API/MCP** do SFXMint foi atingido, então o 429 persiste mesmo após o reset diário: a automação não fecha 15/15 neste ciclo (só após renovação de cota/período ou via manual, sem gastar cota). Tarefa `AetherForge-SFXMint-Daily`: `Ready`, `LastRun=25/12/2026 21:05:01`, `LastResult=0`, `NextRun=26/12/2026 21:05:00`, `MissedRuns=0`. Auditoria técnica histórica em `docs/tooling/auditoria-sfx-9-de-15.md`; relatório atual do preparo em `docs/tooling/sfx-upload-comparativo.md`.
- **Áudios baixados** (`*.mp3`, `*.ogg`, `*.wav`, `*.flac`), logs (`*.log`) e temporários são **locais e ignorados pelo Git** (ver `.gitignore`). Nunca commitar áudio, log ou URL `/pay/...`.
- **Política permanente (ADR-006):** zero sons irritantes; o módulo central `src/shared/config/SfxConfig.luau` + `src/client/SfxPlayer.luau` já aplica `PlaybackSpeed` aleatório em **0.92–1.08** para `hit`/`footstep`/`pickup`, cooldown por evento e teto de 2 vozes. Todos os 15 eventos estão com `Id = ""` (no-op seguro) até upload real; volumes 0,40–0,65 são teto inicial (ouvir antes de aprovar).

## Comandos

```powershell
# Status local sem rede (X/15 prontos, faltam, reset)
python tools/sfxmint_fetch.py --status
python tools/sfxmint_fetch.py --status --quiet

# Baixar o que falta (idempotente; pula arquivo > 0 bytes; para no 429)
python tools/sfxmint_fetch.py --baixar --quiet

# Teste seguro da automação diária (não baixa)
powershell -ExecutionPolicy Bypass -File tools/sfxmint_daily.ps1 -DryRun

# Conferir a tarefa diária do Windows (21:05, -03:00)
Get-ScheduledTask -TaskName AetherForge-SFXMint-Daily | Format-List State,NextRunTime,TaskName

# Dry-run do upload para o Roblox (padrão assets/sfx/upload/; nada é enviado sem --confirmar)
python tools/preparar_sfx_upload.py
python tools/subir_sfx_roblox.py
python tools/subir_sfx_roblox.py --pasta-upload assets/sfx/upload --dry-run
```

- **Automação primária:** Windows Task Scheduler `AetherForge-SFXMint-Daily` roda `tools/sfxmint_daily.ps1` diariamente às **21:05** (-03:00, `-StartWhenAvailable`), após o reset; grava em `assets/sfx/sfxmint_daily.log` e se desregistra ao completar 15/15. Log: `assets/sfx/sfxmint_daily.log` (ignorado).
- **Não duplicar** em OpenCode Automations: já existe a automação de gates (`verify.ps1`, 09:00 `America/Sao_Paulo`).
- O `SFXMINT_API_KEY` é lido do ambiente do usuário e nunca é impresso; em HTTP 429 o script para imediatamente e sanitiza URLs `/pay/...`.
- Depois de baixar 15/15: ouvir, subir com `python tools/subir_sfx_roblox.py --confirmar` (somente com aprovação), preencher `Id = "rbxassetid://<id_real>"` em `src/shared/config/SfxConfig.luau` e chamar `SfxPlayer.tocar("<evento>")` na UI/gameplay; `src/client/Sons.luau` continua como fallback local e chave liga/desliga. Guia curto também em `docs/vault/50_Memoria_e_Decisoes/ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08).md` e em `docs/tooling/pipeline-sfxmint.md`.
- **Pré-flight 21:05 (22/12/2026):** `tools/sfxmint_daily.ps1` resolve `python.exe` por caminho absoluto/fallback, lê `SFXMINT_API_KEY` do escopo User (presente; valor nunca impresso), tarefa `AetherForge-SFXMint-Daily` com ação `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File ...`, `NextRunTime=22/12/2026 21:05:00`; teste `Start-Process -UseNewEnvironment -DryRun` exit 0 gravando `3/15 prontos` no log, sem gastar cota.
- **Execução de 22/12 21:05:** baixou 3 (`ui_success`, `ui_error`, `ui_select`), total **6/15 prontos / 9/15 faltando**; o manifesto foi atualizado (`gerado_em: 2026-12-23T03:53:15Z`) e a vault regenerada. Em seguida a cota bateu em HTTP 429.
- **Disparo extra de 23/12 00:53:15:** executou `--baixar`, baixou **0** e recebeu HTTP 429 (sem gastar nova cota). A tarefa tem **uma única** trigger diária às 21:05 (`StartBoundary=2026-12-22T21:05:00-03:00`, `DaysInterval=1`, `IgnoreNew`, `StartWhenAvailable=true`); `LastRunTime=22/12/2026 21:05:00`, `LastTaskResult=0`, `NextRunTime=23/12/2026 21:05:00`, `NumberOfMissedRuns=0`; nenhuma tarefa SFX duplicada. O log operacional do Task Scheduler está desabilitado, então o chamador não é rastreável — a evidência indica execução manual/externa do script, não catch-up; nenhum ajuste na tarefa foi necessário. Detalhes em `docs/tooling/pipeline-sfxmint.md`.

- **Preparo não destrutivo para upload (26/12/2026):** `python tools/preparar_sfx_upload.py` lê o manifesto, processa só os `arquivo_baixado: true` e grava **cópias** em `assets/sfx/upload/` (ignorada no Git), sem tocar nos originais CC0 (SHA-256 conferido antes/depois). Regras: corte conservador de silêncio ≥ 0,10 s a -50 dBFS com margem 10 ms e fade só no lado cortado; normalização apenas quando pico < -6,0 dBFS (alvo -1,5 dBFS, teto ≤ -1,0 dBFS); `PRONTO` copiado byte a byte; toda saída remedida com `ffprobe`/`volumedetect`/`silencedetect`. **10/15 (inclui `roulette_tick`):** 203.194 B → 147.570 B e 12,277007 s → 7,678118 s (4 cópias, 6 cortes, 1 normalização; `roulette_tick.mp3` 7.148 B → 4.477 B, 0,383220 s → 0,183923 s); 10 arquivos em `assets/sfx/upload/`; SHA-256 dos 10 originais inalterados; relatório antes×depois + hashes em `docs/tooling/sfx-upload-comparativo.md`. Em 15/15 basta reexecutar o script (sem rede/cota); upload ao Roblox continua só após aprovação.
- **Upload padrão (26/12/2026):** `tools/subir_sfx_roblox.py` lê por padrão as cópias preparadas de `assets/sfx/upload/` (ou `--pasta-upload`), exige `arquivo_baixado: true`, arquivo existente e `bytes > 0`; eventos sem arquivo preparado geram `[NAO PREPARADO]` e `AVISO: N/15 evento(s) do manifesto sem arquivo preparado`; os originais de `assets/sfx/` não são enviados. Dry-run é o padrão (`--confirmar` só com aprovação); em 26/12 o dry-run listou 10 arquivos e alertou os 5 eventos ainda não baixados, sem nenhum envio.

Guia completo, tabela de sons e fluxo de upload: `docs/tooling/pipeline-sfxmint.md`.
