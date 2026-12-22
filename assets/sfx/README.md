# assets/sfx — kit de áudio do Aether Forge (SFXMint, CC0 1.0)

- `manifesto_sfx.json` (versionado): catálogo curado dos 15 eventos de UI e gameplay com slug real, origem SFXMint, URL, duração, volume sugerido, `arquivo_local`, `arquivo_baixado`, `roblox_asset_id: ""` e política de áudio ADR-006 (`audio_policy` + `pitch_range: [0.92, 1.08]` em `mine_hit` e `sell_coins`).
- **Estado atual (22/12/2026): 3/15 baixados** (`ui_click.ogg` 29.032 B, `ui_toggle.ogg` 16.009 B, `ui_notify.ogg` 34.453 B); **faltam 12/15**. Reset: **00:00 UTC / 21:00 BRT** (3 downloads/dia).
- **Áudios baixados** (`*.mp3`, `*.ogg`, `*.wav`, `*.flac`), logs (`*.log`) e temporários são **locais e ignorados pelo Git** (ver `.gitignore`). Nunca commitar áudio, log ou URL `/pay/...`.
- **Política permanente (ADR-006):** zero sons irritantes; ao integrar, randomizar `PlaybackSpeed` em **0.92–1.08** em todo `hit`/`footstep`/`pickup`, com cooldown por evento e limite de 1–2 vozes. Volumes 0,40–0,65 são teto inicial (ouvir antes de aprovar).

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

# Dry-run do upload para o Roblox (nada é enviado sem --confirmar)
python tools/subir_sfx_roblox.py
```

- **Automação primária:** Windows Task Scheduler `AetherForge-SFXMint-Daily` roda `tools/sfxmint_daily.ps1` diariamente às **21:05** (-03:00, `-StartWhenAvailable`), após o reset; grava em `assets/sfx/sfxmint_daily.log` e se desregistra ao completar 15/15. Log: `assets/sfx/sfxmint_daily.log` (ignorado).
- **Não duplicar** em OpenCode Automations: já existe a automação de gates (`verify.ps1`, 09:00 `America/Sao_Paulo`).
- O `SFXMINT_API_KEY` é lido do ambiente do usuário e nunca é impresso; em HTTP 429 o script para imediatamente e sanitiza URLs `/pay/...`.
- Depois de baixar 15/15: ouvir, subir com `python tools/subir_sfx_roblox.py --confirmar` (somente com aprovação) e só então planejar a integração em `src/client/Sons.luau` com IDs reais.

Guia completo, tabela de sons e fluxo de upload: `docs/tooling/pipeline-sfxmint.md`.
