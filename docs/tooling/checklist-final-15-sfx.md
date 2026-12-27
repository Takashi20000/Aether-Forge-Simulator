# Checklist final dos 15 SFX e roteiro unico ate o publish v265

**Criado em:** 24/12/2026 (Fase 9 da maratona pre-v265).
**Atualizado em:** 27/12/2026 (encerramento formal do ciclo HUD/Código da v265 — **code freeze em `152a40e`**, docs-only).
**Substitui como guia operacional:** `docs/tooling/checklist-upload-sfx.md` (historico de 23/12).

**Estado verificado em 27/12/2026 (pós-code freeze em `152a40e`):**
- **Pré-requisito de código/HUD da v265: OK — congelado em `152a40e`** (ciclo HUD/Código **ENCERRADO / CONGELADO**; zero diff em `src/`/`tests/` desde `152a40e`; `a7e8c08` `_hudv2` → `54662cd` Híbrido → `152a40e` `_hudv3`). `main` = `origin/main` = `152a40e`.
- **10/15 baixados** em `assets/sfx/`: `ui_click`, `ui_toggle`, `ui_notify`, `ui_success`, `ui_error`, `ui_select`, `mine_hit`, `egg_shake`, `egg_hatch`, `roulette_tick`.
- **5/15 faltantes** (`arquivo_baixado: false`): `roulette_win.mp3`, `fusion_complete.mp3`, `rebirth_fanfare.ogg`, `sell_coins.ogg`, `potion_use.mp3`.
- `assets/sfx/upload/` (ignorada no Git) tem **10 preparados**; `docs/tooling/sfx-upload-comparativo.md` (gerado em 26/12) confere com a pasta: 203.194 B -> 147.570 B, 12,277007 s -> 7,678118 s, 0 problemas de sinal, originais intactos.
- Tarefa `AetherForge-SFXMint-Daily`: **`State=Disabled`** desde 26/12/2026 20:16:10 -03:00 (pausada antes da janela das 21:05 para nao gastar cota em HTTP 429). Em 27/12/2026: `LastRunTime=25/12/2026 21:05:01`, `LastTaskResult=0`, `NextRunTime=27/12/2026 21:05:00`, `NumberOfMissedRuns=1`.
- **v264 (`5d2da70`) publicada e congelada** (universe `10780483876`, place `109182943303424`). A v265 foi integrada por fast-forward na `main` em `a7e8c08` e **nao foi publicada**. Nenhum upload real de SFX foi feito. 10/10 originais CC0 com SHA-256 intactos (0 divergencias em 27/12/2026).

> **Trava desta rodada:** nada abaixo de download/upload/publish roda sem aprovacao humana explicita. `tools/publicar_roblox.py` **nao** foi executado; o roteiro abaixo e o caminho unico ate o publish v265.

## 0. Regras que nunca mudam

- **Nunca** rodar `python tools/sfxmint_fetch.py --baixar` nem `tools/sfxmint_daily.ps1` manualmente: a automacao usa a task `AetherForge-SFXMint-Daily` (3 downloads/dia; reset 00:00 UTC / 21:00 BRT; teto de **10 downloads/mes** via API/MCP, atingido em 24/12 -> HTTP 429 persiste mesmo apos o reset diario).
- **Nunca** alterar, mover ou apagar os 10 originais CC0 em `assets/sfx/*.ogg|mp3`; o SHA-256 de referencia esta na secao 6 e em `docs/tooling/sfx-upload-comparativo.md`.
- **Nunca** commitar `.env`, chaves, logs (`sfxmint_daily.log`), `assets/sfx/upload/`, `assets/refs-ui/`, `build.rbxlx`, `sourcemap.json`, audio baixado ou `roblox_asset_id` inventado.
- **Nunca** rodar `python tools/subir_sfx_roblox.py --confirmar` sem aprovacao humana: o upload cria asset permanente no Roblox; sem `--confirmar` o script e dry-run.
- **Nunca** preencher `SfxConfig.luau` com ID que nao veio de upload real e nao esta registrado em `assets/sfx/manifesto_sfx.json`.

## 1. Fechar os 5 faltantes (escolher 1 dos 2 caminhos)

### Caminho (a) — reativar a automacao apos a renovacao da cota mensal SFXMint

1. Reativar a task (somente quando a cota mensal renovar; 3 downloads/dia, teto API/MCP 10/mes):
   ```powershell
   Enable-ScheduledTask -TaskName "AetherForge-SFXMint-Daily"
   ```
2. Apos cada janela das 21:05 BRT, conferir sem gastar cota:
   ```powershell
   python tools/sfxmint_fetch.py --status
   python tools/auditar_projeto.py
   ```
   Esperado no fim: `SFXMint: 15/15 prontos` e `Manifesto SFX` OK. A task se auto-remove ao atingir 15/15.
3. Se a task falhar ou continuar em 429: nao rodar `--baixar` manual; usar o Caminho (b) ou aguardar a renovacao real da cota. Registrar o erro em `PROJECT_STATE.md`.

### Caminho (b) — adicionar 5 arquivos CC0 manuais

1. Colocar em `assets/sfx/` os 5 arquivos com os nomes/formato esperados pelo manifesto:
   - `roulette_win.mp3` (`roulette_win`)
   - `fusion_complete.mp3` (`fusion_complete`)
   - `rebirth_fanfare.ogg` (`rebirth_fanfare`)
   - `sell_coins.ogg` (`sell_coins`)
   - `potion_use.mp3` (`potion_use`)
2. Registrar no manifesto cada arquivo com `arquivo_baixado: true`, `bytes` real e a **origem/licenca CC0 correta** (nao fingir origem SFXMint se o arquivo vier de outra fonte; manter `roblox_asset_id: ""`).
3. Gerar as copias preparadas e o relatorio (grava `assets/sfx/upload/` + `docs/tooling/sfx-upload-comparativo.md`):
   ```powershell
   python tools/preparar_sfx_upload.py
   ```
   Conferir: 15/15 processados, 0 problemas, originais com SHA-256 intacto, 5 novos arquivos em `assets/sfx/upload/`.

## 2. Escuta humana obrigatoria (antes de qualquer upload)

1. Ouvir cada arquivo novo em `assets/sfx/` e tambem os 10 ja baixados/preparados; registrar aprovados/rejeitados no log de handoff (`docs/auditoria/mega-refino-v265-log.md` ou `DEVLOG.md`).
2. Pontos de atencao obrigatorios:
   - `ui_toggle.ogg`: original praticamente inaudivel (pico -19,6 dBFS; ~59 ms uteis); o preparo normaliza **+18,10 dB** (corte 0,339..0,399 s -> 0,059274 s, pico -1,4 dBFS). Ouvir antes de aprovar.
   - `ui_click.ogg`: apos corte de 2,000 s para **1,115 s**, pico **-1,0 dBFS** e RMS -19,3 dBFS; conferir que nao ficou alto/estalado.
   - Nenhum som pode ser irritante, estridente ou repetitivo (ADR-006: `PlaybackSpeed` 0,92–1,08 em `hit`/`footstep`/`pickup`, cooldown por evento e teto de 2 vozes).
3. Rejeitado = **nao gastar cota extra**: manter o evento pendente e pedir nova curadoria na proxima janela/rodada.

## 3. Preparo e auditoria tecnica (estado 26/12, 0 cota)

Dry-runs ja executados nesta rodada (nao gravam nada):

```powershell
python tools/preparar_sfx_upload.py --dry-run   # so mede; nao grava nada
python tools/subir_sfx_roblox.py                # dry-run padrao (sem --confirmar)
python tools/mapear_sfx_ids.py                  # dry-run do mapeamento de IDs
```

Saidas atuais:

- `preparar_sfx_upload.py --dry-run`: `Pipeline SFX nao destrutivo: 10/15 baixados`; plano de 10 arquivos (cortes listados no comparativo); exit 0. O dry-run de `TRIMAR`/`NORMALIZAR` executa as mesmas passadas reais em pasta temporaria (`tempfile.TemporaryDirectory`) e imprime o detalhe real (ex.: `ui_select` `corte 0,000..0,858 s (2 passadas)`), batendo com `docs/tooling/sfx-upload-comparativo.md`; nao grava `assets/sfx/upload/` nem o relatorio e nao toca nos originais.
- `subir_sfx_roblox.py` (sem `--confirmar`): plano de 10 arquivos de `assets/sfx/upload/`; 5 eventos `[NAO PREPARADO]` + `AVISO: 5/15 evento(s) do manifesto sem arquivo preparado`; `DRY-RUN: nenhum asset foi criado`; criador=`userId`; chave=`presente`; exit 0.
- `mapear_sfx_ids.py` (dry-run): `Mapeamento SFX (DRY-RUN): 15 sons no manifesto`; todos `PENDENTE` `(vazio)`; `Resumo: prontos=0 pendentes=15 invalidos=0 sem_evento=0 conflitos=0 alterados=0`; exit 0.

Criterios de aceite do preparo (`assets/sfx/upload/` e ignorada no Git):

- [ ] Codigo 0 e **0 problemas**; todos os baixados processados (`10/15` hoje, `15/15` no fim).
- [ ] `--max-tail-click` (padrao 0,08 s): nenhuma cauda residual acima do limite; corte so onde havia silencio/cauda, com margem de 10 ms e fades de 8/10 ms no lado cortado.
- [ ] Normalizacao so quando o pico original esta fora de `-6,0` a `-1,0 dBFS` (alvo `-1,5 dBFS`, teto `-1,0 dBFS`); `COPIAR` continua byte a byte (conferido por SHA-256).
- [ ] Sem clipping antes/depois (`--piso-ruido-max -40`, `--snr-minimo 20` por padrao; RMS/piso/SNR sobre PCM decodificado em janelas de 10 ms).
- [ ] Tabela `Qualidade de sinal` e secao `Schema do SfxPlayer` presentes em `docs/tooling/sfx-upload-comparativo.md`; 15 eventos listados quando 15/15.
- [ ] Nenhum SHA-256 original mudou (o proprio script confere antes/depois e imprime; conferencia manual na secao 6).

Estado de referencia em 26/12/2026 (10/15): 203.194 B -> 147.570 B (-55.624 B); 12,277007 s -> 7,678118 s; **4 copiados byte a byte** (`ui_error`, `mine_hit`, `egg_shake`, `egg_hatch`), **6 com corte** (5 so corte + `ui_toggle` corte+normalizacao) e **1 normalizado** (`ui_toggle`, +18,10 dB); 0 problemas de sinal. Detalhe por evento no comparativo.

> **Escopo do upload (corrigido em 26/12):** `tools/subir_sfx_roblox.py` le por padrao a copia preparada em `assets/sfx/upload/` (`--pasta-upload`), **nao** os originais `arquivo_local`. Eventos sem copia preparada geram `[NAO PREPARADO]` e o script alerta os faltantes. A observacao antiga de que o script enviava os originais esta obsoleta.

## 4. Upload ao Roblox (somente com aprovacao humana)

1. Conferir que `.env` (ou variaveis de ambiente) tem `ROBLOX_OPEN_CLOUD_API_KEY` e `ROBLOX_CREATOR_USER_ID` (ou `ROBLOX_CREATOR_GROUP_ID`); nunca imprimir nem commitar esses valores.
2. Com 15/15 preparados, rodar o dry-run:
   ```powershell
   python tools/subir_sfx_roblox.py
   ```
   Esperado: `Plano de upload: 15 arquivo(s)`, **zero** `[NAO PREPARADO]`, `DRY-RUN: nenhum asset foi criado`. Limite: 100 uploads/mes (conta verificada por ID) ou 10 sem verificacao; moderacao pode levar alguns instantes.
3. Com aprovacao explicita humana, subir (um evento por vez e recomendado; ou os 15 de uma vez):
   ```powershell
   python tools/subir_sfx_roblox.py --evento ui_click --confirmar
   # ... repetir para cada evento aprovado
   # ou, com aprovacao dos 15:
   python tools/subir_sfx_roblox.py --confirmar
   ```
   Via manual alternativa: Creator Dashboard -> `Development Items`/`Assets` -> `Audio` -> Upload (ou Studio -> Asset Manager -> Bulk Import), usando `assets/sfx/upload/`; anotar o ID numerico real no manifesto (`roblox_asset_id` e `roblox_content_id`).
4. Conferir que `assets/sfx/manifesto_sfx.json` recebeu `roblox_asset_id` **numerico** (sem `rbxassetid://` no campo bruto) e `roblox_content_id` para cada evento enviado; se a moderacao rejeitar, **nao** inventar ID nem preencher a config.
5. Custo/cota SFXMint: zero. O upload usa Open Cloud Assets API, nao o SFXMint.

## 5. Mapear IDs para `SfxConfig.luau` com seguranca

```powershell
python tools/mapear_sfx_ids.py            # dry-run: tabela evento x estado x acao
python tools/mapear_sfx_ids.py --aplicar  # grava apenas Id = "rbxassetid://<digits>"
```

- Somente `roblox_asset_id` numerico positivo (`^[0-9]+$`) e aceito; `rbxassetid://123`, texto, zero, vazio ficam `INVALIDO`/`PENDENTE` e **nao** sao gravados.
- `--aplicar` altera apenas o campo `Id` do evento correspondente em `src/shared/config/SfxConfig.luau` (resto do arquivo preservado); se o `Id` ja estiver preenchido com outro valor, o conflito e mantido e exige `--forcar` consciente.
- Sem IDs prontos, `--aplicar` nao altera o arquivo. Vazio continua sendo no-op seguro no `SfxPlayer`.
- Depois de aplicar: `git diff -- src/shared/config/SfxConfig.luau` deve mostrar so linhas de `Id`; rodar `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` (5/5), `lune run tests/run.luau` (100%) e `python tools/auditar_projeto.py` (8/8).

## 6. SHA-256 de referencia dos 10 originais (conferidos em 26–27/12/2026: 0 divergencias)

| Arquivo | SHA-256 original |
|---|---|
| `ui_click.ogg` | `bd24e57193e1f20df1b5b13a945d437e9d7372945aac054bde1ab6cd17e5b49d` |
| `ui_toggle.ogg` | `fa4c70a3389dc6d21db5af8c42bdd4a018a38dfe8ff74e56ad65c2e2ac973c6c` |
| `ui_notify.ogg` | `0ad0dbf4170c6ef9b87c4b2f1abc25c39e3ca0704c48a440b1bcd3c5f1d5ac02` |
| `ui_success.ogg` | `ddaaef103da23e8aef9730124ee43424d3e7444070cd3597a075f7d8ce68ae6b` |
| `ui_error.mp3` | `e0b5bbf2d63fc55f75c1c53c1c8aed35ddbac041882c24c00c6873e32c78b826` |
| `ui_select.ogg` | `85f0d5df6380333f3976a5380b9dacc7b748ebaac0a0249350f9c4e2c472e0e2` |
| `mine_hit.mp3` | `43a0271616157cac8e29983a429117c710ff8c252a5f8f8ce2dd61fe3377f411` |
| `egg_shake.mp3` | `258864c8d2d73c26abb025b2d583a25046879568ab450252da74d86e67d1f49d` |
| `egg_hatch.mp3` | `54e320f24749ec0dcec92d0ec05e4e2ff5c881d1b96110347dbaf52ed92e6a0d` |
| `roulette_tick.mp3` | `bd16e538e66aa5bf322aa7837d30deec72a52caa926735b411cfedc66a6b55c4` |

Os 5 arquivos novos (quando baixados/adicionados) devem ter seus hashes e bytes registrados no manifesto e no log da rodada antes de qualquer upload.

## 7. Roteiro unico ate o publish v265 (ordem fixa)

0. **Pre-requisito de codigo/HUD:** `OK — congelado em 152a40e` (docs-only; `src/`/`tests/` sem diff desde `152a40e`; so voltam a ser tocados no `--aplicar` dos IDs de SFX e na troca de `VersaoExibicao` no dia do publish). **Roteiro de Retomada v265:** fechar os 5 SFX faltantes (caminho (a) `Enable-ScheduledTask -TaskName "AetherForge-SFXMint-Daily"` na virada da cota mensal **ou** caminho (b) 5 arquivos CC0 manuais em `assets/sfx/`) -> `python tools/preparar_sfx_upload.py` (**15/15**) -> ouvir manualmente `ui_toggle.ogg` (`59 ms`, `+18,10 dB`) e `ui_click.ogg` (`1,115 s`, pico `-1,0 dBFS`) -> subir os 15 via `tools/subir_sfx_roblox.py` (le `assets/sfx/upload/`), preencher `roblox_asset_id` no manifesto -> `tools/mapear_sfx_ids.py` (dry-run -> `--aplicar`) -> no dia do publish trocar `Config.VersaoExibicao` em `src/shared/GameConfig.luau:7` para `"Aether Forge · v265"` -> `verify.ps1` + Lune + auditoria + smoke rapido (SFX + modal `Rebirth`) -> autorizar `tools/publicar_roblox.py`. Os 6 `Config.PacotesMoeda` seguem `EM BREVE` ate a criacao manual dos Developer Products. Detalhe do code freeze: `docs/auditoria/revisao-hud-v265.md` secao 9.
1. **Fechar 15/15:** executar o Caminho (a) ou (b) da secao 1; conferir o SHA-256 dos 5 novos; rodar `python tools/preparar_sfx_upload.py` (sem `--dry-run`) e conferir `docs/tooling/sfx-upload-comparativo.md` (15/15, 0 problemas).
2. **Escuta humana:** aprovar/rejeitar os novos e revisar `ui_toggle`/`ui_click` (secao 2); registrar no log.
3. **Upload real (aprovacao humana):** dry-run `python tools/subir_sfx_roblox.py` (15/15, zero faltantes) -> `python tools/subir_sfx_roblox.py --confirmar` (ou via manual com `assets/sfx/upload/`) -> conferir `roblox_asset_id` numerico no manifesto.
4. **Mapear IDs:** `python tools/mapear_sfx_ids.py` (dry-run; esperado `prontos=15`) -> `python tools/mapear_sfx_ids.py --aplicar` -> `git diff -- src/shared/config/SfxConfig.luau` so com linhas `Id`; validar `verify.ps1` (5/5), `lune run tests/run.luau` (100%), `auditar_projeto.py` (8/8).
5. **No dia do publish (e somente nele):** em `src/shared/GameConfig.luau:7`, trocar
   `VersaoExibicao = "Aether Forge · v265 (pré-publish)"` por
   `VersaoExibicao = "Aether Forge · v265"` (remover apenas ` (pré-publish)`; manter `Versao = "2.5.5"` na linha 5 e o comentario da linha 6). Unico uso em runtime: `src/client/Hud.luau:6366` (`versaoConfig.Text = Config.VersaoExibicao`).
6. **`Config.PacotesMoeda` (status):** os 6 pacotes (`moedas_1..moedas_6`) em `src/shared/MonetizationConfig.luau` (bloco ~L104–188) permanecem **EM BREVE** (`developerProductId = 0`, `ativo = false`) ate o cadastro manual dos 6 Developer Products no Creator Hub; a escala por Rebirth de `Config.calcularOuroPacote` usa `GameConfig.Rebirth.BonusPorRebirth` (sem empilhar passes/pocoes). Nao alterar esses campos no roteiro de SFX/publicacao.
7. **Gates + commit e publish (aprovacao humana explicita):** rodar `tools/ci/verify.ps1` (5/5), `lune run tests/run.luau` (93/93) e `python tools/auditar_projeto.py` (8/8) + smoke rapido (SFX + modal `Rebirth`) -> `git add` explicito apenas dos arquivos permitidos -> `git commit` -> `python tools/publicar_roblox.py` (Open Cloud; requer `.env` configurado; imprime `versionNumber`; se falhar, registrar o erro em `PROJECT_STATE.md` e nao declarar entrega) -> `git push origin main`. **Nunca** rodar `publicar_roblox.py` por conta propria; ate la a v264 (`5d2da70`) segue no ar.

## 8. Playtest no Studio e fechamento

- [ ] `python tools/subir_sfx_roblox.py` sem `--confirmar` nao envia nada; `python tools/mapear_sfx_ids.py` sem `--aplicar` nao altera `SfxConfig.luau`.
- [ ] 15/15 `Id` reais em `SfxConfig.luau` conferem com `roblox_asset_id` do manifesto; `grep 'Id = ""' src/shared/config/SfxConfig.luau` vazio.
- [ ] `tools/ci/verify.ps1` 5/5, `lune run tests/run.luau` 93/93 (ou 100% da suite vigente), `python tools/auditar_projeto.py` 8/8.
- [ ] Play no Studio com `MessageError = 0`: testar os 15 eventos (clique, selecao, toggle, sucesso, erro, notificacao, minerar, vender, ovo, roleta, pocoes, fusao, rebirth), pitch variando em `mine_hit` e `sell_coins`, cooldown/teto de 2 vozes, botao de mudo global e ausencia de fallback antigo sobreposto.
- [ ] Sem som irritante/repetitivo; `ui_toggle` audivel e sem os ~349 ms de atraso do original.
- [ ] `git status` sem `.env`, audios, logs, `assets/sfx/upload/`, `assets/refs-ui/` ou `build.rbxlx`; commit apenas dos arquivos fonte/docs permitidos; publish somente com aprovacao humana.

**Referencias:** `docs/tooling/sfx-upload-comparativo.md`, `docs/tooling/auditoria-sfx-9-de-15.md`, `docs/tooling/auditoria_sfx_6_15.md`, `docs/tooling/pipeline-sfxmint.md`, `tools/preparar_sfx_upload.py`, `tools/mapear_sfx_ids.py`, `tools/subir_sfx_roblox.py`, `src/shared/config/SfxConfig.luau`, `src/shared/GameConfig.luau`, `src/shared/MonetizationConfig.luau`, `assets/sfx/manifesto_sfx.json`.
