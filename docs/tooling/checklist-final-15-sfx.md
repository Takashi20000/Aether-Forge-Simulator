# Checklist final dos 15 SFX — de 9/15 a 15/15, mapeamento e playtest

**Criado em:** 24/12/2026 (Fase 9 da maratona pré-v265).  
**Substitui como guia operacional:** `docs/tooling/checklist-upload-sfx.md` (histórico de 23/12; mantido só como referência).  
**Estado de partida:** 9/15 baixados em `assets/sfx/` (`ui_click`, `ui_toggle`, `ui_notify`, `ui_success`, `ui_error`, `ui_select`, `mine_hit`, `egg_shake`, `egg_hatch`); 6 pendentes (`roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`).  
**Trava desta sessão:** nada aqui foi executado alem de preparo local e dry-runs. Upload, `--baixar` manual, publish e alteracao de originais exigem acao humana explicita.

## 0. Regras que nunca mudam

- **Nunca** rodar `python tools/sfxmint_fetch.py --baixar` nem `tools/sfxmint_daily.ps1` manualmente: a task `AetherForge-SFXMint-Daily` roda as 21:05 BRT (3 downloads/dia, reset 00:00 UTC / 21:00 BRT). Em 24/12 a previsao e 12/15 e em 25/12, 15/15.
- **Nunca** alterar, mover ou apagar os originais CC0 em `assets/sfx/*.ogg|mp3|wav`; o SHA-256 dos 9 atuais esta em `docs/tooling/sfx-upload-comparativo.md` e `docs/tooling/auditoria-sfx-9-de-15.md`.
- **Nunca** commitar `.env`, chaves, logs (`sfxmint_daily.log`), `assets/sfx/upload/`, audio baixado ou `roblox_asset_id` inventado.
- **Nunca** rodar `python tools/subir_sfx_roblox.py --confirmar` sem aprovacao humana: o upload cria asset permanente no Roblox; o script so envia com `--confirmar` (sem isso e dry-run).
- **Nunca** preencher `SfxConfig.luau` com ID que nao veio do upload real e nao esta registrado no manifesto.

## 1. Aguardar a janela automatica (sem gastar cota)

1. Apos 21:05 BRT de 24/12, conferir o estado local (zero rede):
   ```powershell
   python tools/sfxmint_fetch.py --status
   python tools/auditar_projeto.py
   ```
   Esperado no fim: `SFXMint: 15/15 prontos` e `Manifesto SFX` OK.
2. Conferir no manifesto que os 3 primeiros pendentes viraram `arquivo_baixado: true` (`roulette_tick`, `roulette_win`, `fusion_complete` em 24/12; `rebirth_fanfare`, `sell_coins`, `potion_use` em 25/12), que os arquivos existem e que `bytes > 0`.
3. Em 25/12 repetir a conferencia ate 15/15. Se a task falhar, diagnosticar **sem** rodar `--baixar` manual: verificar `schtasks /Query /TN "AetherForge-SFXMint-Daily" /V /FO LIST` e o historico local (sem imprimir chaves nem URLs assinadas).

## 2. Escuta e aprovacao humana (obrigatoria antes do upload)

1. Ouvir cada arquivo novo em `assets/sfx/` (nunca a copia de `assets/sfx/upload/` ainda) e tambem os 9 ja baixados, com foco em:
   - `ui_toggle` original e praticamente inaudivel (pico -19,6 dBFS; ~39 ms uteis) — o preparo normaliza +18,10 dB;
   - nenhum som pode ser irritante, estridente ou repetitivo (ADR-006: pitch aleatorio 0.92–1.08 em `hit`/`footstep`/`pickup`, cooldown e teto de 2 vozes);
   - cauda longa, clique no fim, corte abrupto ou ruido de fundo audivel.
2. Registrar aprovados/rejeitados por evento no log de handoff (`docs/auditoria/mega-refino-v265-log.md` ou `DEVLOG.md`). Se algum candidato for rejeitado, **nao** gastar cota extra: pedir nova curadoria para a proxima janela diaria e manter o evento pendente ate ouvir outro.
3. Conferir que `docs/tooling/sfx-upload-comparativo.md` (ou a escuta) confirma: os originais continuam CC0 1.0 e nao foram editados.

## 3. Preparar e auditar tecnicamente (24/12/2026, 0 cota)

```powershell
python tools/preparar_sfx_upload.py --dry-run   # so mede; nao grava nada
python tools/preparar_sfx_upload.py             # grava assets/sfx/upload/ + relatorio
python tools/mapear_sfx_ids.py                  # dry-run do mapeamento de IDs
```

Criterios de aceite do preparo (`assets/sfx/upload/` e ignorado no Git):

- [ ] Saida com codigo 0 e **0 problemas**; todos os baixados processados (`9/15` hoje, `15/15` no fim).
- [ ] `--max-tail-click` (padrao 0,08 s): nenhuma cauda residual acima do limite; corte so onde havia silencio/cauda, com margem de 10 ms e fades de 8/10 ms no lado cortado.
- [ ] Normalizacao so quando o pico original esta fora de `-6,0` a `-1,0 dBFS` (alvo `-1,5 dBFS`, teto `-1,0 dBFS`); `COPIAR` continua byte a byte (conferido por SHA-256).
- [ ] Sem clipping antes/depois (`--piso-ruido-max -40`, `--snr-minimo 20` por padrao; RMS/piso/SNR sobre PCM decodificado em janelas de 10 ms). Ajuste os limites apenas com justificativa registrada.
- [ ] Tabela `Qualidade de sinal` e secao `Schema do SfxPlayer` presentes no relatorio regenerado `docs/tooling/sfx-upload-comparativo.md`; 15 eventos listados.
- [ ] Nenhum SHA-256 original mudou (o proprio script confere antes/depois e imprime; conferencia manual de referencia na secao 6).

Estado de referencia em 24/12/2026 (9/15): 196.046 B -> 143.093 B; 11,893787 s -> 7,494195 s; 4 copiados byte a byte (`ui_error`, `mine_hit`, `egg_shake`, `egg_hatch`); 5 aparados (`ui_click`, `ui_toggle` +18,10 dB, `ui_notify`, `ui_success`, `ui_select`); saida com 0 problemas de sinal.

> **Observacao de escopo (Tier C):** `tools/subir_sfx_roblox.py` envia o `arquivo_local` do manifesto (os **originais** em `assets/sfx/`), enquanto `assets/sfx/upload/` guarda as copias otimizadas. Para subir as copias otimizadas use a via manual do Creator Dashboard apontando para `assets/sfx/upload/`; ou, se preferir o script, envie os originais conscientemente (a decisao e humana). Se for desejavel automatizar o envio das copias otimizadas, adicionar suporte a pasta de upload no script em uma tarefa propria e testar em dry-run antes.

## 4. Upload ao Roblox (somente com aprovacao humana)

1. Conferir que `.env` (ou variaveis de ambiente) tem `ROBLOX_OPEN_CLOUD_API_KEY` e `ROBLOX_CREATOR_USER_ID` (ou `ROBLOX_CREATOR_GROUP_ID`); nunca imprimir nem commitar esses valores.
2. Rodar o dry-run do script (sem `--confirmar`):
   ```powershell
   python tools/subir_sfx_roblox.py
   ```
   Conferir o plano (eventos pendentes, limite mensal: 100 uploads/mes com conta verificada por ID, 10 sem verificacao; moderação pode levar alguns instantes).
3. Com aprovacao explicita, subir um evento por vez (recomendado) ou os 15:
   ```powershell
   python tools/subir_sfx_roblox.py --evento ui_click --confirmar
   # ... repetir para cada evento aprovado
   # ou, com aprovacao dos 15:
   python tools/subir_sfx_roblox.py --confirmar
   ```
   Via manual alternativa: Creator Dashboard -> `Development Items`/`Assets` -> `Audio` -> Upload (ou Studio -> Asset Manager -> Bulk Import), usando `assets/sfx/upload/` se optar pelas copias otimizadas; anotar o ID numerico real no manifesto (`roblox_asset_id` e `roblox_content_id`).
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
- Depois de aplicar: `git diff -- src/shared/config/SfxConfig.luau` deve mostrar so linhas de `Id`; rodar `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` (5/5) e `lune run tests/run.luau` (100%).

## 6. Sha-256 de referencia dos 9 originais (24/12/2026)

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

Os 6 arquivos novos (quando baixados) devem ter seus hashes registrados no log da rodada antes de qualquer upload.

## 7. Playtest no Studio e fechamento

- [ ] `python tools/subir_sfx_roblox.py` sem `--confirmar` nao envia nada; nenhum asset criado por engano.
- [ ] 15/15 `Id` reais em `SfxConfig.luau` conferem com `roblox_asset_id` do manifesto; `grep "Id = \"\"" src/shared/config/SfxConfig.luau` vazio.
- [ ] `tools/ci/verify.ps1` 5/5 e `lune run tests/run.luau` 100%; `python tools/auditar_projeto.py` 8/8.
- [ ] Play no Studio com `MessageError = 0`: testar cada um dos 15 eventos (clique, selecao, toggle, sucesso, erro, notificacao, minerar, vender, ovo, roleta, pocoes, fusao, rebirth), pitch variando em `mine_hit` e `sell_coins`, cooldown/teto de 2 vozes, botao de mudo global e ausencia de fallback antigo sobreposto.
- [ ] Sem som irritante/repetitivo; `ui_toggle` audivel e sem os 349 ms de atraso do original.
- [ ] `git status` sem `.env`, audios, logs, `assets/sfx/upload/` ou `build.rbxlx`; commit apenas dos arquivos fonte/docs permitidos; **publish somente com aprovacao humana** (lembrar: a v264 e a versao publicada congelada ate autorizacao; nunca rodar `tools/publicar_roblox.py` por conta propria).

**Referencias:** `docs/tooling/sfx-upload-comparativo.md`, `docs/tooling/auditoria-sfx-9-de-15.md`, `docs/tooling/pipeline-sfxmint.md`, `tools/preparar_sfx_upload.py`, `tools/mapear_sfx_ids.py`, `tools/subir_sfx_roblox.py`, `src/shared/config/SfxConfig.luau`, `assets/sfx/manifesto_sfx.json`.
