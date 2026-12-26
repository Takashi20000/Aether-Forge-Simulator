# Pipeline SFXMint → áudio do Aether Forge

Status 26/12/2026 (pós-execuções de 24/12 e 25/12 21:05 BRT): **chave configurada no ambiente do usuário (`SFXMINT_API_KEY`, nunca impressa/commitada); 10/15 sons baixados** (`ui_click.ogg` 29.032 B, `ui_toggle.ogg` 16.009 B, `ui_notify.ogg` 34.453 B, `ui_success.ogg` 18.056 B, `ui_error.mp3` 6.730 B, `ui_select.ogg` 31.452 B, `mine_hit.mp3` 8.820 B, `egg_shake.mp3` 25.120 B, `egg_hatch.mp3` 26.374 B, `roulette_tick.mp3` 7.148 B) e **5/15 faltando** (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`); coleta diária automatizada no Windows Task Scheduler. Em 24/12 21:05 a tarefa baixou `roulette_tick` (10/15) e recebeu HTTP 429; em 25/12 21:05 baixou 0 e recebeu HTTP 429 de imediato: o **teto mensal de 10 downloads via API/MCP** do SFXMint foi atingido, então a automação não fecha 15/15 neste ciclo (só após renovação de cota/período ou via manual, sem gastar cota). O manifesto versionado `assets/sfx/manifesto_sfx.json` tem os 15 eventos CC0 curados, `audio_policy` (ADR-006), `pitch_range` nos eventos aplicáveis e `roblox_asset_id: ""` (nenhum ID inventado). A v264 (`5d2da70`) segue publicada e intacta; sem publish nesta rodada.

Fontes oficiais verificadas:
- `https://sfxmint.com`, `https://sfxmint.com/for-ai`
- `https://sfxmint.com/api/docs` e `https://sfxmint.com/api/openapi.json`
- MCP remoto (Streamable HTTP): `https://sfxmint.com/mcp` (servidor `sfxmint` v1.13.0, protocolo MCP `2025-06-18`)
- Chave gratuita: `https://sfxmint.com/dashboard/keys`
- Licença: **CC0 1.0** (sem exigência de atribuição; registramos a origem por rastreabilidade).

Limites oficiais: **3 downloads diferentes/dia** (site + API somados), reset **00:00 UTC / 21:00 BRT**; até **10/mês** via API/MCP e 100 chamadas/dia com chave. Sem chave, a busca semântica funciona (20 lookups/dia por rede), mas não há download. Em **HTTP 429**, respeite o limite (não repetir de outro IP/endereço). O script já faz fallback sem proxy local em caso de `403`.

## 1. MCP e chave

```json
// ~/.config/opencode/opencode.json (mcp.servers.sfxmint)
"sfxmint": {
  "type": "remote",
  "url": "https://sfxmint.com/mcp"
}
```

```powershell
# Claude Code (escopo usuário)
claude mcp add --scope user --transport http sfxmint https://sfxmint.com/mcp

# Chave gratuita no ambiente (ação manual, nunca commitar)
[Environment]::SetEnvironmentVariable("SFXMINT_API_KEY", "<sua-chave>", "User")
```

O MCP fica **keyless** para busca/consulta; downloads são feitos pelo script Python lendo a chave do ambiente. O script também lê o registro de ambiente do usuário no Windows e nunca imprime a chave. Em logs/erros, URLs assinadas `/pay/...` e Bearer são redigidos (`sanitizar_texto`).

## 2. Ferramenta `tools/sfxmint_fetch.py` (stdlib)

| Comando | Para que serve |
|---|---|
| `python tools/sfxmint_fetch.py --estado` | Mostra se a chave existe, se o manifesto existe e quais áudios locais existem |
| `python tools/sfxmint_fetch.py --status` | **Sem rede:** mostra X/15 prontos, faltam Y/15, reset `00:00 UTC / 21:00 BRT` e política de áudio |
| `python tools/sfxmint_fetch.py --status --quiet` | Mesma saída em 1 linha (usada pela automação diária) |
| `python tools/sfxmint_fetch.py --baixar` | Baixa o que falta para `assets/sfx/` (exige chave; 3/dia); idempotente |
| `python tools/sfxmint_fetch.py --baixar --quiet` | Igual, com log por evento suprimido (1 linha de resumo) |
| `python tools/sfxmint_fetch.py --testar-mcp` | Handshake MCP + lista de ferramentas (não consome lookup) |
| `python tools/sfxmint_fetch.py --curar` | Re-consulta os 15 eventos via `batch_search_sounds` (consome lookups) |
| `python tools/sfxmint_fetch.py --manifesto-local` | Regenera o manifesto a partir da curadoria local (sem rede) |
| `python tools/sfxmint_fetch.py --buscar "texto"` | Busca avulsa de candidatos |
| `python tools/sfxmint_fetch.py --forcar` | Sobrescreve arquivos já baixados |

Regras do `--baixar`:
- **Idempotente:** pula arquivo existente com `tamanho > 0` (marca `arquivo_baixado: true` no manifesto, com bytes e pitch); nunca rebaixa o que já está pronto.
- Se todos os 15 já existirem, retorna sucesso **sem exigir chave nem rede**.
- Em **HTTP 429**: para o loop imediatamente, registra o motivo sanitizado e imprime baixados nesta execução + total pronto X/15 + faltando Y/15 + reset `00:00 UTC / 21:00 BRT`. Nunca imprime URL `/pay/...`.
- Formatos: `--formato auto` (padrão; usa o formato do evento, prefere OGG/MP3) ou `ogg`, `wav`, `mp3`.
- Candidatos brutos ficam em `debug_screenshots/tooling/` (ignorados). Para trocar um som: edite `SELECAO` com outro slug real de `--buscar`, rode `--manifesto-local` e depois `--baixar`.

## 3. Política de áudio permanente (ADR-006) no manifesto

Preferência permanente do usuário: **zero sons irritantes/repetitivos/estridentes** no Aether Forge.

- `audio_policy` no manifesto: `no_annoying_sounds: true`, `randomize_pitch_categories: ["hit", "footstep", "pickup"]`, `pitch_range: [0.92, 1.08]`.
- `pitch_range: [0.92, 1.08]` nos eventos aplicáveis: hoje **`mine_hit`** (hit) e **`sell_coins`** (pickup); futuros `footstep`/`pickup` seguem a mesma regra.
- Implementação local (22/12/2026, sem publish): `src/shared/config/SfxConfig.luau` (`--!strict`) centraliza os 15 eventos com `Id = ""` (vazio = no-op), `Categoria`, `Volume`, `Cooldown`, `CategoriasPitch = {"hit", "footstep", "pickup"}`, `PitchMin = 0.92`, `PitchMax = 1.08`, `MaxVozes = 2`; `src/client/SfxPlayer.luau` (`--!strict`) aplica pitch aleatório em `hit`/`footstep`/`pickup`, cooldown por evento, 2 canais reutilizáveis, teto de 2 vozes e respeita `Sons.estaLigado()`; `Id` vazio retorna `false` sem erro.
- Detalhes e guia curto de fiação: `docs/vault/50_Memoria_e_Decisoes/ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08).md` e `AGENTS.md` §8. A memória do projeto (`memory-graph`) guarda a entidade `Politica de Audio (ADR-006)`.

## 4. Automação diária (Task Scheduler + OpenCode Automations)

- **Windows Task Scheduler (primário):** tarefa **`AetherForge-SFXMint-Daily`**, diária às **21:05** no fuso local (`-03:00`, `E. South America Standard Time`; 5 min após o reset 21:00 BRT), com `-StartWhenAvailable` e `ExecutionTimeLimit=PT15M`.
  - Ação (atualizada 22/12/2026): `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "C:\Projetos\NOME-DO-JOGO\tools\sfxmint_daily.ps1"`.
  - O script resolve `python.exe` por caminho absoluto/fallback (não depende do `PATH` do Task Scheduler), lê `SFXMINT_API_KEY` do escopo User (fallback para o processo) sem imprimir, roda `--status --quiet`; se 15/15, grava `COMPLETO (15/15)` em `assets/sfx/sfxmint_daily.log` e **desregistra a própria tarefa**; senão executa `--baixar --quiet`, grava data/hora + saída no log (ignorado pelo Git) e roda `python tools/atualizar_vault.py` se baixou arquivo novo. **Nunca commita.**
  - Teste seguro sem consumir cota: `powershell -ExecutionPolicy Bypass -File tools/sfxmint_daily.ps1 -DryRun` (imprime `DRYRUN - sem download | SFXMint: X/15 prontos | faltam Y/15 | reset ...`).
  - **Pré-flight 22/12/2026:** `SFXMINT_API_KEY` presente no escopo User (`True`), ausente no processo (`False`); `Start-Process -UseNewEnvironment -DryRun` exit 0 e log `[2026-12-22 18:08:49] DRYRUN - sem download | SFXMint: 3/15 prontos | faltam 12/15 | reset 00:00 UTC / 21:00 BRT`; tarefa `Ready`, `NextRunTime=22/12/2026 21:05:00`, `LastTaskResult=267011`, `NumberOfMissedRuns=0`, `StartWhenAvailable=True`. Nenhuma cota gasta no teste.
  - Conferir sem rodar: `Get-ScheduledTask -TaskName AetherForge-SFXMint-Daily | Format-List State,NextRunTime,TaskName` e `Get-ScheduledTaskInfo -TaskName AetherForge-SFXMint-Daily`.
- **OpenCode Automations:** já existe a automação ativa **`Verificação diária de gates (verify.ps1)`** às 09:00 (`America/Sao_Paulo`, cron `0 9 * * *`). **Não duplicar** a coleta SFXMint no Automation: a tarefa do Windows roda sem tokens e com o app fechado.
- **Estado atual (26/12/2026, pós-execuções de 24/12 e 25/12 21:05 BRT):** 10/15 prontos; faltam 5/15 (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`); `Get-ScheduledTaskInfo`: `State=Ready`, `LastRun=25/12/2026 21:05:01`, `LastTaskResult=0`, `NextRun=26/12/2026 21:05:00`, `NumberOfMissedRuns=0`. **Não rodar `--baixar` manualmente** enquanto a cota estiver bloqueada (HTTP 429).
- **Execução agendada de 2026-12-24 21:05:** log `[2026-12-24 21:05:06] baixar (exit 0): SFXMint: 1 baixado(s) nesta execucao | 10/15 prontos | faltam 5/15 | reset 00:00 UTC / 21:00 BRT | limite diario HTTP 429`; baixou `roulette_tick.mp3` (7.148 B; `gerado_em` do manifesto atualizado) e a tentativa seguinte (`roulette_win`) bateu 429. O loop de `tools/sfxmint_fetch.py` (`cmd_baixar`) pula arquivos existentes sem rede e para no primeiro 429. `roulette_tick` foi o 10º download permitido via API/MCP.
- **Execução agendada de 2026-12-25 21:05:** log `[2026-12-25 21:05:05] baixar (exit 0): SFXMint: 0 baixado(s) nesta execucao | 10/15 prontos | faltam 5/15 | reset 00:00 UTC / 21:00 BRT | limite diario HTTP 429`; nenhum arquivo novo, `roulette_win` (1º faltante) bateu 429 de imediato e o loop parou. **Causa:** o teto mensal de 10 downloads via API/MCP do SFXMint foi atingido em 24/12; o 429 persiste mesmo após o reset diário. **Projeção:** a automação não fecha 15/15 neste ciclo; os 5 restantes dependem de renovação de cota/período ou de fonte manual (sem gastar cota). A tarefa só se auto-remove ao atingir 15/15 e segue `Ready` com `NextRun=26/12/2026 21:05:00`.
- **Execução agendada de 2026-12-23 21:05:** log `[2026-12-23 21:05:11] baixar (exit 0): SFXMint: 3 baixado(s) nesta execucao | 9/15 prontos | faltam 6/15 | reset 00:00 UTC / 21:00 BRT | limite diario HTTP 429` e `[2026-12-23 21:05:13] vault atualizado apos 3 audio(s) novo(s)`; manifesto atualizado (`gerado_em: 2026-12-24T00:05:11Z`) e AUTO da Home/Pipeline regenerados. A cota de 3/dia foi esgotada pelos próprios 3 downloads (HTTP 429 esperado ao final).
- **Auditoria do disparo extra de 2026-12-23 00:53:15:** a tarefa `AetherForge-SFXMint-Daily` tem **uma única** `CalendarTrigger` diária (`StartBoundary=2026-12-22T21:05:00-03:00`, `DaysInterval=1`), `MultipleInstancesPolicy=IgnoreNew`, `StartWhenAvailable=true`, `ExecutionTimeLimit=PT15M`; `Get-ScheduledTaskInfo` mostra `LastRunTime=22/12/2026 21:05:00`, `LastTaskResult=0`, `NextRunTime=23/12/2026 21:05:00`, `NumberOfMissedRuns=0`, e não há outra tarefa SFX agendada. O log operacional `Microsoft-Windows-TaskScheduler/Operational` está desabilitado (`IsEnabled=False`), então o chamador de 00:53 não é rastreável; pela evidência (execução agendada de 21:05 bem-sucedida, `MissedRuns=0`, sem trigger duplicada) foi uma **execução manual/externa de `tools/sfxmint_daily.ps1`**, não catch-up do Task Scheduler. Nenhuma alteração na tarefa foi necessária; o script registrou `0 baixado(s) | 6/15 prontos | faltam 9/15 | HTTP 429` e atualizou a vault sem baixar nada.

## 5. Sons curados (`assets/sfx/manifesto_sfx.json`)

Status de download: ✅ baixado (`arquivo_baixado: true`) · ⏳ pendente (`false`). Todos com `roblox_asset_id: ""` até upload real.

| Evento | Slug SFXMint | Formato | Duração | Volume | Fit | Download |
|---|---|---|---|---:|---|---|
| `ui_click` | `ui-click-57` | ogg | 0,915 s | 0,45 | full/exact | ✅ |
| `ui_toggle` | `ui-toggle-09` | ogg | 0,140 s | 0,50 | closest/exact | ✅ |
| `ui_notify` | `futuristic-ui-button-chime-01` | ogg | 1,045 s | 0,50 | closest/partial | ✅ |
| `ui_success` | `feedback-success-67` | ogg | 0,430 s | 0,55 | closest/partial | ✅ |
| `ui_error` | `feedback-error-76` | mp3 | 0,344 s | 0,50 | closest/partial | ✅ |
| `ui_select` | `ui-menu-09` | ogg | 0,925 s | 0,45 | closest/partial | ✅ |
| `mine_hit` | `rock-crumbling-03` | mp3 | 0,425 s | 0,55 | closest/partial | ⏳ |
| `egg_shake` | `spray-paint-06` | mp3 | 1,490 s | 0,50 | closest/partial (aproximação; ouvir antes) | ⏳ |
| `egg_hatch` | `egg-crack-09` | mp3 | 1,572 s | 0,60 | closest/partial | ⏳ |
| `roulette_tick` | `prize-wheel-spin-11` | mp3 | 0,384 s | 0,40 | full/exact | ⏳ |
| `roulette_win` | `casino-jackpot-chime-04` | mp3 | 2,210 s | 0,60 | closest/partial | ⏳ |
| `fusion_complete` | `magic-buff-01` | mp3 | 1,894 s | 0,60 | closest/partial | ⏳ |
| `rebirth_fanfare` | `feedback-achievement-39` | ogg | 0,910 s | 0,65 | closest/partial | ⏳ |
| `sell_coins` | `office-cash-register-13` | ogg | 1,185 s | 0,50 | closest/partial | ⏳ |
| `potion_use` | `magic-sparkle-21` | mp3 | 1,473 s | 0,50 | closest/partial | ⏳ |

Cada entrada guarda ainda `id_sfxmint` (`sfxmint:<slug>`), `sfxmint_url`, página original, descrição, licença, duração original, formatos disponíveis, `arquivo_local`, `arquivo_baixado` e `pitch_range` (quando aplicável). Ouça os `closest/partial` antes de aprovar; o `egg_shake` é o mais aproximado. Os áudios baixados ficam em `assets/sfx/<evento>.<ext>` e **são ignorados pelo Git**.

## 6. Subir para o Roblox (Open Cloud Assets API)

Roblox official docs: `https://create.roblox.com/docs/cloud/open-cloud/usage-assets`. O script `tools/subir_sfx_roblox.py` usa `assets/v1/assets` (beta) com `x-api-key` lida do `.env`/ambiente (`ROBLOX_OPEN_CLOUD_API_KEY`, `ROBLOX_CREATOR_USER_ID` ou `ROBLOX_CREATOR_GROUP_ID`), envia `request` JSON + `fileContent` (`audio/ogg`, `audio/mpeg`, `audio/wav`, `audio/flac`), consulta a operação e grava `roblox_asset_id` + `roblox_content_id` (`rbxassetid://<id>`) no manifesto.

**Seguro por padrão:** sem `--confirmar` é só dry-run; nada é enviado nem nesta rodada.

```powershell
python tools/subir_sfx_roblox.py                    # mostra o plano, não envia nada
python tools/subir_sfx_roblox.py --confirmar        # envia de verdade (somente com aprovação)
python tools/subir_sfx_roblox.py --evento ui_click --confirmar
python tools/subir_sfx_roblox.py --reenviar --confirmar
```

Regras e limites:
- Upload cria **asset permanente** (não dá para apagar via API; apenas pelo Creator Dashboard).
- Áudio até 7 minutos; `.mp3`, `.ogg`, `.wav`, `.flac`.
- Limite mensal: **100 uploads** em conta verificada por ID; **10 uploads** sem verificação. O kit tem 15 sons.
- O asset entra em moderação/processamento; a operação pode levar alguns instantes.
- A chave Open Cloud precisa das permissões de Assets (Add assets / Read / Write) e o endpoint é beta — confira as docs antes de rodar.
- Enviar só depois de baixar, ouvir e aprovar; nunca inventar `rbxassetid://`.

### Preparo não destrutivo antes do upload (`tools/preparar_sfx_upload.py`, 24/12/2026)

```powershell
python tools/preparar_sfx_upload.py             # gera assets/sfx/upload/ + docs/tooling/sfx-upload-comparativo.md
python tools/preparar_sfx_upload.py --dry-run   # só mede e imprime o plano, sem gravar
```

- Lê `assets/sfx/manifesto_sfx.json` (`arquivo_baixado: true`), nunca altera os originais CC0 em `assets/sfx/` e grava as cópias em `assets/sfx/upload/` (ignorada no Git).
- Corta silêncio inicial/final ≥ 0,10 s detectado a -50 dBFS/30 ms com margem de 10 ms e fade-in 8 ms/fade-out 10 ms **só no lado cortado**; cauda final acima de `--max-tail-click` (padrão 0,08 s) também dispara o corte; normaliza apenas pico < -6,0 dBFS (alvo -1,5 dBFS, teto ≤ -1,0 dBFS); `PRONTO` é copiado byte a byte; o resto é reencodado a partir do original (OGG `-q:a 6`, MP3 `-q:a 2`, WAV/FLAC sem perda) e remedido com `ffprobe`/`volumedetect`/`silencedetect` + PCM decodificado para RMS/piso de ruído (janelas de 10 ms) e SNR.
- **Auditoria de sinal (Fase 9):** flags `--max-tail-click`, `--piso-ruido-max`, `--snr-minimo`, `--config-sfx`; bloqueia clipping antes/depois, piso de ruído > -40 dBFS e SNR < 20 dB; o relatório ganhou a tabela de qualidade de sinal, o schema do `SfxPlayer`/`SfxConfig` e o passo a passo de mapeamento (`tools/mapear_sfx_ids.py`, dry-run por padrão, `--aplicar`, conflito exige `--forcar`, só aceita `roblox_asset_id` numérico positivo).
- **Resultado 10/15 (26/12/2026):** 203.194 B → 147.570 B (-55.624 B); 12,277007 s → 7,678118 s; 4 cópias idênticas (`ui_error`, `mine_hit`, `egg_shake`, `egg_hatch`), 6 aparados (`ui_click`, `ui_toggle` +18,10 dB, `ui_notify`, `ui_success`, `ui_select`, e `roulette_tick` 0,383220 s → 0,183923 s, 7.148 B → 4.477 B), 1 normalização; picos finais ≤ -1,0 dBFS; 0 problemas de sinal; 10 SHA-256 originais inalterados; 10 arquivos em `assets/sfx/upload/`; 5 pendentes no manifesto. Tabela completa em `docs/tooling/sfx-upload-comparativo.md`. (Histórico 9/15 em 24/12: 196.046 B → 143.093 B, 11,893787 s → 7,494195 s.) Em 15/15 basta reexecutar (zero rede/cota SFXMint); checklist final em `docs/tooling/checklist-final-15-sfx.md`.

> **Upload padrão (26/12/2026):** `tools/subir_sfx_roblox.py` lê por padrão as cópias preparadas de `assets/sfx/upload/` (ou `--pasta-upload`), exige `arquivo_baixado: true`, arquivo existente e `bytes > 0`. Eventos sem arquivo preparado geram `[NAO PREPARADO]` e um `AVISO: N/15 evento(s) do manifesto sem arquivo preparado ...` (com a lista), e os originais em `assets/sfx/` não são enviados. O dry-run é o padrão (`--confirmar` só com aprovação humana): em 26/12 listou 10 arquivos preparados e alertou os 5 ainda faltantes (`roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`), sem nenhum envio real. A antiga limitação Tier C (enviar originais) não se aplica mais.

### Alternativa manual (Asset Manager)

1. Creator Dashboard → `Development Items` / `Assets` → `Audio` → Upload (ou Studio → Asset Manager → Bulk Import).
2. Envie os arquivos baixados de `assets/sfx/`; aguarde moderação.
3. Copie cada ID real e preencha `roblox_asset_id` (e `roblox_content_id`) no `manifesto_sfx.json`; depois copie `rbxassetid://<id_real>` para o evento correspondente em `src/shared/config/SfxConfig.luau`.

## 7. Fiação no jogo (módulo central pronto; IDs reais pendentes)

- **Criado nesta rodada (sem publish):** `src/shared/config/SfxConfig.luau` (`--!strict`, 15 eventos do manifesto, todos com `Id = ""`; categorias, volumes, cooldowns; `CategoriasPitch`, `PitchMin/PitchMax`, `MaxVozes`) e `src/client/SfxPlayer.luau` (`--!strict`, `tocar(evento)`, `pararTudo()`, no-op silencioso sem `Id`, cooldown por evento, 2 canais por evento, teto de 2 vozes, pitch aleatório em `hit`/`footstep`/`pickup`, respeita `Sons.estaLigado()`).
- **Hoje (pós-v263, 23/12/2026):** os 24 call sites reais (8 arquivos, cobrindo os 15 eventos, inclusive `fusion_complete`/`rebirth_fanfare` via `Evolucao` dinâmico no cliente) já chamam `SfxPlayer.tocar`; como todos os `Id` seguem vazios, `SfxPlayer` devolve `false` em no-op e o fallback legado `Sons.luau` (9 sons `rbxasset://sounds/...` em 2 canais alternados: `Clique`, `Abrir`, `Fechar`, `Impacto`, `Quebra`, `Venda`, `Premio`, `Rebirth`, `Erro`) continua tocando como antes, com custo zero e zero erro de Output. Em cooldown, `SfxPlayer.tocar` devolve `true` (evento tratado) para não acionar o fallback legado por cima. Revisão completa e observações de trim em `docs/tooling/auditoria_sfx_6_15.md`; upload em `docs/tooling/checklist-upload-sfx.md`. `src/client/ClientAnimationController.client.luau` permanece intocado. Detalhe: o parágrafo de 22/12 que dizia "SfxPlayer não é chamado por nenhuma tela ainda" ficou histórico — a fiação foi feita na maratona pós-v263.
- **Guia curto de fiação (quando houver IDs reais):** após ouvir/aprovar e subir os 15 sons, preencher `Id = "rbxassetid://<id_real>"` em `SfxConfig.luau` e, no cliente (UI/gameplay), chamar:
  ```luau
  local SfxPlayer = require(script.Parent.SfxPlayer)
  SfxPlayer.tocar("ui_click")   -- true só com Id real, cooldown ok e som ligado
  SfxPlayer.tocar("mine_hit")   -- hit: PlaybackSpeed aleatório 0.92–1.08
  SfxPlayer.tocar("sell_coins") -- pickup: PlaybackSpeed aleatório 0.92–1.08
  ```
- **Eventos-alvo:** UI (`ui_click`, `ui_toggle`, `ui_notify`, `ui_success`, `ui_error`, `ui_select`) e gameplay (`mine_hit`, `egg_shake`, `egg_hatch`, `roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`).
- **Antes do publish:** `tools/ci/verify.ps1`, Play MCP com `MessageError = 0` e auditoria de áudio em desktop/mobile. `tools/subir_sfx_roblox.py` imprime o destino `src/shared/config/SfxConfig.luau` no dry-run e após upload.
- Nunca commitar IDs fictícios, áudios ou logs nem trocar sons aprovados sem teste auditivo.
