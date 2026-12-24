# Comparativo de preparo dos SFX para upload — 9/15 baixados

**Gerado por:** `tools/preparar_sfx_upload.py`  
**Data:** 24/12/2026  
**Entrada:** `assets/sfx/manifesto_sfx.json` (somente `arquivo_baixado: true`)  
**Saida gerada:** `assets/sfx/upload/` (ignorada no Git)  
**Originais:** nunca alterados nem apagados; SHA-256 conferido antes e depois.

## Regras do pipeline

- **Corte conservador:** silencio inicial/final >= 0,10 s (detectado a -50 dBFS por >= 30 ms) e cortado com margem de 10 ms e fades de 8/10 ms somente no lado cortado (ataque em t=0 nunca e atenuado).
- **Normalizacao so quando necessario:** pico original < -6,0 dBFS sobe por ganho linear de pico ate -1,5 dBFS; qualquer pico acima de -1,0 dBFS e atenuado para o mesmo alvo; teto final <= -1,0 dBFS (sem clipping).
- **Sem degradacao desnecessaria:** arquivos `PRONTO` (sem corte e sem ganho) sao copiados byte a byte; os demais sao recodificados a partir do original (1 a 4 passadas de refino, sem perda acumulada; OGG Vorbis `-q:a 6`, MP3 `-q:a 2`, WAV/FLAC sem perda).
- **Cauda final:** silencio/cauda final acima de 0,08 s (`--max-tail-click`) tambem dispara corte conservador com margem de 10 ms e fade de 10 ms.
- **Integridade do sinal:** clipping (pico >= 0 dBFS) e proibido antes e depois; piso de ruido maximo -40,0 dBFS e SNR minimo 20,0 dB (RMS/piso em janelas de 10 ms e SNR medidos sobre PCM decodificado; limites ajustaveis por `--piso-ruido-max` e `--snr-minimo`).
- **Remedicao:** toda saida passa por `ffprobe`, `volumedetect`, `silencedetect` e decodificacao PCM para RMS/piso/SNR (`-50 dB` / `30 ms`).
- **Cota SFXMint:** zero; nenhum download, busca ou upload e executado.

## Resumo

- **9/15 arquivos processados:** 4 copiados sem alteracao, 5 com corte de silencio, 1 com normalizacao de ganho.
- **Bytes:** 196.046 antes -> 143.093 depois (-52.953 B).
- **Duracao total:** 11,893787 s antes -> 7,494195 s depois.
- **Originais:** todos os SHA-256 permaneceram identicos.
- **Teto de pico:** todas as saidas <= -1,0 dBFS? SIM.
- **Qualidade de sinal:** sem clipping? SIM; piso <= -40,0 dBFS? SIM; SNR >= 20,0 dB? SIM; cauda residual <= 0,08 s? SIM.
- **Pendentes no manifesto (6):** `roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`.

## Antes x depois por arquivo

| Evento | Arquivo | Acao | Duracao antes -> depois (s) | Sil. inicial antes -> depois (s) | Sil. final antes -> depois (s) | Media antes -> depois (dBFS) | Pico antes -> depois (dBFS) |
|---|---|---|---:|---:|---:|---:|---:|
| `ui_click` | `ui_click.ogg` | **TRIMAR** | 2,000000 -> 1,115125 | 0,000000 -> 0,000000 | 0,894875 -> 0,000000 | -21,9 -> -19,3 | -1,1 -> -1,0 |
| `ui_toggle` | `ui_toggle.ogg` | **TRIMAR + NORMALIZAR** | 1,000000 -> 0,059274 | 0,349478 -> 0,000000 | 0,611247 -> 0,000000 | -50,1 -> -19,6 | -19,6 -> -1,4 |
| `ui_notify` | `ui_notify.ogg` | **TRIMAR** | 2,000000 -> 1,107687 | 0,000000 -> 0,000000 | 0,902313 -> 0,000000 | -26,4 -> -23,9 | -3,7 -> -3,6 |
| `ui_success` | `ui_success.ogg` | **TRIMAR** | 1,000000 -> 0,460363 | 0,000000 -> 0,000000 | 0,549637 -> 0,007098 | -27,1 -> -24,1 | -2,5 -> -2,4 |
| `ui_error` | `ui_error.mp3` | **COPIAR** | 0,343288 -> 0,343288 | 0,000000 -> 0,000000 | 0,067075 -> 0,067075 | -18,2 -> -18,2 | -5,5 -> -5,5 |
| `ui_select` | `ui_select.ogg` | **TRIMAR** | 2,000000 -> 0,857959 | 0,000000 -> 0,000000 | 0,878980 -> 0,000000 | -31,1 -> -27,4 | -5,3 -> -5,3 |
| `mine_hit` | `mine_hit.mp3` | **COPIAR** | 0,488957 -> 0,488957 | 0,000000 -> 0,000000 | 0,031928 -> 0,031928 | -29,6 -> -29,6 | -1,6 -> -1,6 |
| `egg_shake` | `egg_shake.mp3` | **COPIAR** | 1,490045 -> 1,490045 | 0,000000 -> 0,000000 | 0,056349 -> 0,056349 | -26,2 -> -26,2 | -1,4 -> -1,4 |
| `egg_hatch` | `egg_hatch.mp3` | **COPIAR** | 1,571497 -> 1,571497 | 0,000000 -> 0,000000 | 0,055034 -> 0,055034 | -25,0 -> -25,0 | -2,7 -> -2,7 |
| **Total** | **9 arquivos** | — | **11,893787 -> 7,494195** | — | — | — | — |

## Detalhe das acoes

- `ui_click` (`ui_click.ogg`, 29.032 B): TRIMAR — corte 0,000..1,115 s. Saida 19.021 B, 1,115125 s, pico -1,0 dBFS.
- `ui_toggle` (`ui_toggle.ogg`, 16.009 B): TRIMAR + NORMALIZAR — corte 0,339..0,399 s; ganho +18,10 dB. Saida 6.085 B, 0,059274 s, pico -1,4 dBFS.
- `ui_notify` (`ui_notify.ogg`, 34.453 B): TRIMAR — corte 0,000..1,108 s. Saida 21.436 B, 1,107687 s, pico -3,6 dBFS.
- `ui_success` (`ui_success.ogg`, 18.056 B): TRIMAR — corte 0,000..0,460 s. Saida 11.289 B, 0,460363 s, pico -2,4 dBFS.
- `ui_error` (`ui_error.mp3`, 6.730 B): COPIAR — arquivo PRONTO copiado byte a byte. Saida 6.730 B, 0,343288 s, pico -5,5 dBFS.
- `ui_select` (`ui_select.ogg`, 31.452 B): TRIMAR — corte 0,000..0,858 s (2 passadas). Saida 18.218 B, 0,857959 s, pico -5,3 dBFS.
- `mine_hit` (`mine_hit.mp3`, 8.820 B): COPIAR — arquivo PRONTO copiado byte a byte. Saida 8.820 B, 0,488957 s, pico -1,6 dBFS.
- `egg_shake` (`egg_shake.mp3`, 25.120 B): COPIAR — arquivo PRONTO copiado byte a byte. Saida 25.120 B, 1,490045 s, pico -1,4 dBFS.
- `egg_hatch` (`egg_hatch.mp3`, 26.374 B): COPIAR — arquivo PRONTO copiado byte a byte. Saida 26.374 B, 1,571497 s, pico -2,7 dBFS.

## Qualidade de sinal (RMS, piso de ruido, SNR, clipping)

| Evento | RMS antes -> depois (dBFS) | Piso de ruido antes -> depois (dBFS) | SNR antes -> depois (dB) | Clipping antes / depois |
|---|---:|---:|---:|---|
| `ui_click` | -21,9 -> -19,3 | -97,9 -> -54,5 | 96,8 -> 53,4 | nao / nao |
| `ui_toggle` | -50,1 -> -19,6 | -108,6 -> -50,2 | 89,0 -> 48,8 | nao / nao |
| `ui_notify` | -26,5 -> -24,0 | -98,3 -> -56,7 | 94,3 -> 52,8 | nao / nao |
| `ui_success` | -27,7 -> -24,7 | -96,2 -> -71,3 | 93,5 -> 68,7 | nao / nao |
| `ui_error` | -18,2 -> -18,2 | -78,9 -> -78,9 | 73,4 -> 73,4 | nao / nao |
| `ui_select` | -31,2 -> -27,5 | -97,5 -> -82,6 | 92,2 -> 77,4 | nao / nao |
| `mine_hit` | -29,6 -> -29,6 | -73,2 -> -73,2 | 71,5 -> 71,5 | nao / nao |
| `egg_shake` | -26,2 -> -26,2 | -62,4 -> -62,4 | 61,0 -> 61,0 | nao / nao |
| `egg_hatch` | -25,0 -> -25,0 | -67,5 -> -67,5 | 64,8 -> 64,8 | nao / nao |

## Schema do SfxPlayer

Fonte: `src/shared/config/SfxConfig.luau` (somente leitura). O cliente `SfxPlayer.tocar(evento)` devolve `false` sem erro quando `Id` esta vazio; preencha apenas com IDs reais apos upload aprovado.

- **Politica ADR-006:** pitch aleatorio em `hit`, `footstep`, `pickup` entre 0,92 e 1,08; teto de **2 vozes** simultaneas; cooldown por evento em segundos.

| Evento | Id atual | Categoria | Pitch aleatorio | Volume | Cooldown (s) |
|---|---|---|---|---:|---:|
| `ui_click` | vazio (no-op) | `ui` | nao | 0,45 | 0,05 |
| `ui_toggle` | vazio (no-op) | `ui` | nao | 0,50 | 0,05 |
| `ui_notify` | vazio (no-op) | `ui` | nao | 0,50 | 0,15 |
| `ui_success` | vazio (no-op) | `ui` | nao | 0,55 | 0,15 |
| `ui_error` | vazio (no-op) | `ui` | nao | 0,50 | 0,15 |
| `ui_select` | vazio (no-op) | `ui` | nao | 0,45 | 0,06 |
| `mine_hit` | vazio (no-op) | `hit` | sim | 0,55 | 0,10 |
| `egg_shake` | vazio (no-op) | `evento` | nao | 0,50 | 0,12 |
| `egg_hatch` | vazio (no-op) | `evento` | nao | 0,60 | 0,20 |
| `roulette_tick` | vazio (no-op) | `evento` | nao | 0,40 | 0,04 |
| `roulette_win` | vazio (no-op) | `evento` | nao | 0,60 | 0,40 |
| `fusion_complete` | vazio (no-op) | `evento` | nao | 0,60 | 0,40 |
| `rebirth_fanfare` | vazio (no-op) | `evento` | nao | 0,65 | 0,60 |
| `sell_coins` | vazio (no-op) | `pickup` | sim | 0,50 | 0,15 |
| `potion_use` | vazio (no-op) | `evento` | nao | 0,50 | 0,20 |

## Mapeamento de IDs Roblox

1. Subir os arquivos preparados apenas com aprovacao humana (`tools/subir_sfx_roblox.py`) e registrar o ID numerico real em `roblox_asset_id` no manifesto.
2. Conferir o plano sem gravar: `python tools/mapear_sfx_ids.py` (dry-run).
3. Aplicar somente IDs validos: `python tools/mapear_sfx_ids.py --aplicar` (grava `Id = "rbxassetid://<id>"` em `SfxConfig.luau`; conflito exige `--forcar`).
4. Rodar playtest e ouvir cada evento; IDs vazios continuam no-op seguro.

## Integridade (SHA-256)

| Arquivo | Original (antes = depois) | Saida gerada |
|---|---|---|
| `ui_click.ogg` | `bd24e57193e1f20df1b5b13a945d437e9d7372945aac054bde1ab6cd17e5b49d` (OK) | `f28635a9a41632a7e5a0ace782c8e196ba3ec22b22913cc2ba60908229bdce17` |
| `ui_toggle.ogg` | `fa4c70a3389dc6d21db5af8c42bdd4a018a38dfe8ff74e56ad65c2e2ac973c6c` (OK) | `73a17d3a19b3431a31ad24c9d9c18772d6344c065d8ff0f8eafd380906bb4969` |
| `ui_notify.ogg` | `0ad0dbf4170c6ef9b87c4b2f1abc25c39e3ca0704c48a440b1bcd3c5f1d5ac02` (OK) | `b981833462e28b5c859546ab05cbf6383fea9a8a21a823ace7f95db01c2c983f` |
| `ui_success.ogg` | `ddaaef103da23e8aef9730124ee43424d3e7444070cd3597a075f7d8ce68ae6b` (OK) | `7ff28e4ea6f8954371b348c547763c78621d53e490fd1b0be1a967a593aa8f28` |
| `ui_error.mp3` | `e0b5bbf2d63fc55f75c1c53c1c8aed35ddbac041882c24c00c6873e32c78b826` (OK) | `e0b5bbf2d63fc55f75c1c53c1c8aed35ddbac041882c24c00c6873e32c78b826` |
| `ui_select.ogg` | `85f0d5df6380333f3976a5380b9dacc7b748ebaac0a0249350f9c4e2c472e0e2` (OK) | `8a1a8d40630c353428d3f3b834acea05de44cfdcfb6f6f82925d364de23da10b` |
| `mine_hit.mp3` | `43a0271616157cac8e29983a429117c710ff8c252a5f8f8ce2dd61fe3377f411` (OK) | `43a0271616157cac8e29983a429117c710ff8c252a5f8f8ce2dd61fe3377f411` |
| `egg_shake.mp3` | `258864c8d2d73c26abb025b2d583a25046879568ab450252da74d86e67d1f49d` (OK) | `258864c8d2d73c26abb025b2d583a25046879568ab450252da74d86e67d1f49d` |
| `egg_hatch.mp3` | `54e320f24749ec0dcec92d0ec05e4e2ff5c881d1b96110347dbaf52ed92e6a0d` (OK) | `54e320f24749ec0dcec92d0ec05e4e2ff5c881d1b96110347dbaf52ed92e6a0d` |

## Como repetir

```powershell
python tools/preparar_sfx_upload.py
```

O script percorre automaticamente todos os eventos com `arquivo_baixado: true`; quando o manifesto chegar a 15/15 basta reexecutar. A pasta de saida e ignorada no Git e pode ser recriada a qualquer momento a partir dos originais.
