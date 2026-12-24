# Checklist de upload dos 15 SFX no Roblox (guia de ~5 minutos)

> **Atualizado em 24/12/2026 (Fase 9):** este arquivo e historico. O guia operacional completo, com preparo nao destrutivo, auditoria de sinal e `tools/mapear_sfx_ids.py`, esta em `docs/tooling/checklist-final-15-sfx.md`.

**Quando usar:** assim que `assets/sfx/manifesto_sfx.json` estiver com **15/15** arquivos baixados (`arquivo_baixado: true`) e você já tiver ouvido e aprovado os candidatos `closest/partial` (atenção especial a `egg_shake` e ao silêncio inicial de `ui_toggle`, ver `auditoria_sfx_6_15.md`).  
**Estado atual (23/12/2026, pós-21:05 BRT):** 9/15 baixados; os 6 restantes (`roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`) entram pela tarefa diária `AetherForge-SFXMint-Daily` (21:05 BRT, 3/dia, previsão 25/12/2026). **Não rode `--baixar` manualmente.**

## 1. Pré-requisitos (1 min)

1. Conferir estado sem gastar cota:
   ```powershell
   python tools/sfxmint_fetch.py --status
   python tools/auditar_projeto.py
   ```
   Esperado: `SFXMint: 15/15 prontos` e `Manifesto SFX` OK. (`--status` é local, sem rede; não use `--baixar` aqui.)
2. Conferir se todos os arquivos `arquivo_local` do manifesto existem em `assets/sfx/` com `bytes > 0`.
3. Ouvir os 15 arquivos; se algum `closest/partial` não convencer, troque o candidato/peça nova curadoria **antes** do upload (upload gera asset permanente).
4. **Recomendado antes do upload (opcional, com aprovação):** aparar silêncio inicial/final dos Oggs, principalmente `ui_toggle.ogg` (349 ms de silêncio inicial e só 39 ms úteis). Os originais baixados não foram modificados pela auditoria; se aparar, gere cópias aprovadas e atualize `arquivo_local`, `bytes` e durações no manifesto de forma consciente. O `ffmpeg` 9.0.2 local tem o filtro `silenceremove`; ex.: testar em uma cópia com `-af "silenceremove=start_periods=1:start_threshold=-50dB:stop_periods=1:stop_duration=0.05:stop_threshold=-50dB"` e ouvir o resultado.
5. Confirmar que o mudo global (`Sons.estaLigado()`) está funcionando e que o arquivo `.env` com as chaves Open Cloud **não** está rastreado pelo Git.

## 2. Upload (2 min) — escolha UMA via

### Via A — script Open Cloud (recomendada; mesmo caminho do dry-run)

Requer no ambiente ou `.env` (nunca commitar): `ROBLOX_OPEN_CLOUD_API_KEY` e `ROBLOX_CREATOR_USER_ID` (ou `ROBLOX_CREATOR_GROUP_ID`). A chave precisa de permissão de Assets (Add/Read/Write). O script só envia com `--confirmar`; sem ele é dry-run.

```powershell
python tools/subir_sfx_roblox.py                          # dry-run: mostra plano, não envia nada
python tools/subir_sfx_roblox.py --evento ui_click --confirmar   # um evento por vez (recomendado)
# ou, após aprovação explícita para os 15:
python tools/subir_sfx_roblox.py --confirmar
```

- O script envia `POST https://apis.roblox.com/assets/v1/assets` (multipart `request` + `fileContent`), consulta a operação, e grava `roblox_asset_id` + `roblox_content_id` (`rbxassetid://<id>`) no `assets/sfx/manifesto_sfx.json`.
- Limites/consequências: upload cria **asset permanente** (remoção só pelo Creator Dashboard); conta verificada por ID tem **100 uploads/mês**, sem verificação **10/mês** (o kit tem 15 sons); moderação/processamento pode levar instantes; o endpoint é beta — confira `https://create.roblox.com/docs/cloud/open-cloud/usage-assets`.
- **Nunca** invente `rbxassetid://`, nunca cole URL assinada (`?g=`) ou `/pay/` em arquivo rastreado.

### Via B — manual no Creator Hub

1. Creator Dashboard → `Development Items` / `Assets` → `Audio` → Upload (ou Studio → Asset Manager → Bulk Import).
2. Envie os arquivos de `assets/sfx/` na ordem da tabela abaixo, aguarde a moderação e copie cada ID real.
3. Anote `roblox_asset_id`/`roblox_content_id` no manifesto (mesmos campos que o script grava) e prossiga para a seção 3.

## 3. Ordem de upload e tabela dos 15 eventos

Ordem sugerida: primeiro a UI (mais usada), depois gameplay. Cada upload deve ter o ID real anotado na coluna final **antes** de colar no `SfxConfig.luau`.

| # | Evento | Arquivo esperado (`assets/sfx/`) | Formato | Duração alvo (`duracao_s`) / container original | Cat. / Vol / Cooldown | Status | `roblox_asset_id` real |
|---:|---|---|---|---|---|---|---|
| 1 | `ui_click` | `ui_click.ogg` | ogg | 0,915 s / container 2,000 s (aprox. 1,105 s útil) | ui / 0.45 / 0.05 | [ ] baixado [ ] aprovado [ ] subido | |
| 2 | `ui_select` | `ui_select.ogg` | ogg | 0,925 s / container 2,000 s (aprox. 1,121 s útil) | ui / 0.45 / 0.06 | [ ] baixado [ ] aprovado [ ] subido | |
| 3 | `ui_toggle` | `ui_toggle.ogg` | ogg | 0,140 s / container 1,000 s (**349 ms de silêncio inicial**; aparar/avaliar) | ui / 0.50 / 0.05 | [ ] baixado [ ] aprovado [ ] subido | |
| 4 | `ui_success` | `ui_success.ogg` | ogg | 0,430 s / container 1,000 s | ui / 0.55 / 0.15 | [ ] baixado [ ] aprovado [ ] subido | |
| 5 | `ui_error` | `ui_error.mp3` | mp3 | 0,344 s / container 0,343 s | ui / 0.50 / 0.15 | [ ] baixado [ ] aprovado [ ] subido | |
| 6 | `ui_notify` | `ui_notify.ogg` | ogg | 1,045 s / container 2,000 s | ui / 0.50 / 0.15 | [ ] baixado [ ] aprovado [ ] subido | |
| 7 | `mine_hit` | `mine_hit.mp3` | mp3 (auto: ogg→mp3→wav) | 0,425 s / original 489 ms | hit / 0.55 / 0.10 | [ ] baixado [ ] aprovado [ ] subido | |
| 8 | `sell_coins` | `sell_coins.ogg` | ogg | 1,185 s / original 2,000 s | pickup / 0.50 / 0.15 | [ ] baixado [ ] aprovado [ ] subido | |
| 9 | `egg_shake` | `egg_shake.mp3` | mp3 | 1,490 s / original 1,490 s | evento / 0.50 / 0.12 | [ ] baixado [ ] aprovado [ ] subido | |
| 10 | `egg_hatch` | `egg_hatch.mp3` | mp3 | 1,572 s / original 1,572 s | evento / 0.60 / 0.20 | [ ] baixado [ ] aprovado [ ] subido | |
| 11 | `roulette_tick` | `roulette_tick.mp3` | mp3 | 0,384 s / original 384 ms | evento / 0.40 / 0.04 | [ ] baixado [ ] aprovado [ ] subido | |
| 12 | `roulette_win` | `roulette_win.mp3` | mp3 | 2,210 s / original 2,356 s | evento / 0.60 / 0.40 | [ ] baixado [ ] aprovado [ ] subido | |
| 13 | `potion_use` | `potion_use.mp3` | mp3 | 1,473 s / original 1,473 s | evento / 0.50 / 0.20 | [ ] baixado [ ] aprovado [ ] subido | |
| 14 | `fusion_complete` | `fusion_complete.mp3` | mp3 | 1,894 s / original 1,929 s | evento / 0.60 / 0.40 | [ ] baixado [ ] aprovado [ ] subido | |
| 15 | `rebirth_fanfare` | `rebirth_fanfare.ogg` | ogg | 0,910 s / original 2,000 s | evento / 0.65 / 0.60 | [ ] baixado [ ] aprovado [ ] subido | |

Notas:

- `--baixar` usa `--formato auto` = **ogg quando disponível, senão mp3, senão wav**; confira o `arquivo_local`/`formato` finais no manifesto em 15/15 (a tabela segue o manifesto atual; o script de download atualiza os campos se o formato mudar).
- `mine_hit` e `sell_coins` são os eventos com `pitch_range: [0.92, 1.08]` no manifesto; a política é aplicada pelo `SfxPlayer` a qualquer evento de categoria `hit`, `footstep` ou `pickup`.
- Os 6 primeiros podem ter container maior que a duração alvo (ver auditoria); isso não impede o upload, mas o trim recomendado evita caudas silenciosas ocupando vozes.

## 4. Colar os IDs no `src/shared/config/SfxConfig.luau` (1 min)

Todas as 15 linhas atuais ficam entre as linhas 16–30 do arquivo. Troque **somente** o `Id = ""` pelo `rbxassetid://<id_real>` do evento correspondente; não invente IDs, não altere Categoria/Volume/Cooldown sem aprovação, e mantenha o arquivo `--!strict`.

Bloco para substituição (com os IDs reais já copiados do manifesto/Creator Dashboard):

```luau
local Eventos: { [string]: EventoSfx } = {
	ui_click = { Id = "rbxassetid://<ID_REAL_ui_click>", Categoria = "ui", Volume = 0.45, Cooldown = 0.05 },
	ui_toggle = { Id = "rbxassetid://<ID_REAL_ui_toggle>", Categoria = "ui", Volume = 0.50, Cooldown = 0.05 },
	ui_notify = { Id = "rbxassetid://<ID_REAL_ui_notify>", Categoria = "ui", Volume = 0.50, Cooldown = 0.15 },
	ui_success = { Id = "rbxassetid://<ID_REAL_ui_success>", Categoria = "ui", Volume = 0.55, Cooldown = 0.15 },
	ui_error = { Id = "rbxassetid://<ID_REAL_ui_error>", Categoria = "ui", Volume = 0.50, Cooldown = 0.15 },
	ui_select = { Id = "rbxassetid://<ID_REAL_ui_select>", Categoria = "ui", Volume = 0.45, Cooldown = 0.06 },
	mine_hit = { Id = "rbxassetid://<ID_REAL_mine_hit>", Categoria = "hit", Volume = 0.55, Cooldown = 0.10 },
	egg_shake = { Id = "rbxassetid://<ID_REAL_egg_shake>", Categoria = "evento", Volume = 0.50, Cooldown = 0.12 },
	egg_hatch = { Id = "rbxassetid://<ID_REAL_egg_hatch>", Categoria = "evento", Volume = 0.60, Cooldown = 0.20 },
	roulette_tick = { Id = "rbxassetid://<ID_REAL_roulette_tick>", Categoria = "evento", Volume = 0.40, Cooldown = 0.04 },
	roulette_win = { Id = "rbxassetid://<ID_REAL_roulette_win>", Categoria = "evento", Volume = 0.60, Cooldown = 0.40 },
	fusion_complete = { Id = "rbxassetid://<ID_REAL_fusion_complete>", Categoria = "evento", Volume = 0.60, Cooldown = 0.40 },
	rebirth_fanfare = { Id = "rbxassetid://<ID_REAL_rebirth_fanfare>", Categoria = "evento", Volume = 0.65, Cooldown = 0.60 },
	sell_coins = { Id = "rbxassetid://<ID_REAL_sell_coins>", Categoria = "pickup", Volume = 0.50, Cooldown = 0.15 },
	potion_use = { Id = "rbxassetid://<ID_REAL_potion_use>", Categoria = "evento", Volume = 0.50, Cooldown = 0.20 },
}
```

Conferência rápida (PowerShell): contar `Id = "rbxassetid://` no arquivo deve dar **15** e não deve sobrar `Id = ""`.

```powershell
(Select-String -Path src/shared/config/SfxConfig.luau -Pattern 'Id = "rbxassetid://').Count   # esperado: 15
(Select-String -Path src/shared/config/SfxConfig.luau -Pattern 'Id = ""').Count              # esperado: 0
```

## 5. Checklist pós-colagem (1 min)

- [ ] Os 15 `Id` no `SfxConfig.luau` são IDs reais (numéricos) e batem com `roblox_asset_id`/`roblox_content_id` no manifesto; nenhum placeholder `<ID_REAL>` restou.
- [ ] `python tools/auditar_projeto.py` → `RESULTADO: OK (8 verificações)` (inclui manifesto sem URL assinada e textos ≥ 12 px; ele **não** valida se o ID existe no Roblox — confira no Creator Dashboard).
- [ ] `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` → 5/5 (selene, stylua, luau-lsp, rojo build).
- [ ] Play no Studio: testar clique (`ui_click`), seleção (`ui_select`), toggle (`ui_toggle`), sucesso/erro (`ui_success`/`ui_error`), notificação (`ui_notify`), minerar (`mine_hit` com pitch variando 0.92–1.08), vender (`sell_coins` com pitch variando e sem sobreposição), ovo (`egg_shake`/`egg_hatch`), roleta (`roulette_tick`/`roulette_win`), poção (`potion_use`), fusão (`fusion_complete`), rebirth (`rebirth_fanfare`).
- [ ] Testar o botão de mudo global (desliga `SfxPlayer` e `Sons`) e confirmar retorno ao normal.
- [ ] Repetir cliques rápidos: cooldown por evento e teto de 2 vozes devem suprimir sem tocar o fallback legado (`Sons.luau`) por cima.
- [ ] Confirmar `ui_toggle` audível e sem 349 ms de atraso (se aparado) e que nenhum som soa estridente/repetitivo (ADR-006).
- [ ] Output do Play limpo (somente os 2 avisos esperados de DataStore em Studio); nenhum erro de ContentId/URL assinada.
- [ ] `git status` limpo do que não deve entrar (`.env`, áudios em `assets/sfx/*.ogg|mp3|wav`, logs, `debug_screenshots/`, `assets/refs-ui/` continuam fora do Git); `git diff` contém só `SfxConfig.luau` (e manifesto se for versionado com IDs) + eventual trim aprovado + docs.
- [ ] Commit e publish **somente com aprovação** (regra do projeto: `git commit` → `python tools/publicar_roblox.py` → `git push`; nunca publicar antes de auditoria visual/Studio e nunca commitar chaves).

**Referências:** `docs/tooling/auditoria_sfx_6_15.md` (métricas e achados), `docs/tooling/pipeline-sfxmint.md` (pipeline, créditos e automação diária), `assets/sfx/manifesto_sfx.json` (fonte de verdade dos 15 eventos).
