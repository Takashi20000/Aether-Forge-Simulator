# Auditoria técnica dos SFX SFXMint — 9/15 baixados (pré-v265)

**Data:** 24/12/2026  
**Escopo:** os 9 arquivos já baixados em `assets/sfx/` (`arquivo_baixado: true` no manifesto). Os 6 restantes seguem pendentes na automação diária.  
**Ferramentas:** `ffprobe` e `ffmpeg` (read-only, sem filtros de escrita) + `python tools/auditar_projeto.py` (somente leitura).  
**Invariantes:** originais **não foram alterados**; nenhum download, busca ou upload foi executado; nenhuma cota SFXMint foi gasta; todos os arquivos são **CC0 1.0** (origem SFXMint); nenhum `roblox_asset_id` foi inventado.

## 1. Resumo executivo

- **9/15 baixados**, total de **11,893787 s** de container. Todos são **44.100 Hz, stereo (2 canais)**; os `.ogg` são Ogg Vorbis e os `.mp3` são MPEG Layer III.
- **Nenhum clipping:** o maior pico é `-1,1 dBFS` (`ui_click.ogg`), seguido de `-1,4` (`egg_shake.mp3`) e `-1,6` (`mine_hit.mp3`).
- **Achado principal (Médio):** cinco `.ogg` de UI têm cauda (e às vezes cabeça) silenciosa longa. `ui_toggle.ogg` é o pior caso: 0,349 s de silêncio inicial + 0,611 s final, restando só **~39 ms úteis**, com média `-50,1 dBFS` (praticamente inaudível). `ui_click`, `ui_notify`, `ui_success` e `ui_select` também têm cauda silenciosa; não modificamos os originais.
- **Prontos sem ressalva:** `ui_error.mp3`, `mine_hit.mp3`, `egg_shake.mp3` e `egg_hatch.mp3` (este dois com silêncios internos curtos/estruturais e caudas < 60 ms).
- **Zero corte/ruído detectado:** nenhum arquivo está totalmente silencioso; o manifesto permanece com **9/15** `arquivo_baixado: true` e os 6 eventos restantes (`roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`) seguem para a janela automática de **24/12/2026 21:05 BRT**.
- **Cota SFXMint gasta nesta auditoria: 0.**

## 2. Método (read-only)

```powershell
ffprobe -v error -show_entries format=filename,format_name,duration,bit_rate,size:stream=codec_name,sample_rate,channels,bit_rate -of json assets/sfx/<arquivo>
ffmpeg -hide_banner -nostats -i assets/sfx/<arquivo> -af volumedetect -f null -
ffmpeg -hide_banner -nostats -i assets/sfx/<arquivo> -af silencedetect=noise=-50dB:d=0.03 -f null -
ffmpeg -hide_banner -nostats -i assets/sfx/<arquivo> -af silencedetect=noise=-60dB:d=0.02 -f null -
```

- **Duração:** `format.duration` do `ffprobe` (container).
- **Pico/média:** `max_volume` / `mean_volume` do filtro `volumedetect` (dBFS).
- **Silêncio inicial/final:** primeiro/último trecho abaixo de `-50 dBFS` por pelo menos `30 ms` (`silencedetect`), conferido com `-60 dBFS`/`20 ms`.
- **Silêncios internos:** contagem de eventos de silêncio que não tocam o início nem o fim do arquivo.
- Nenhum filtro de escrita (`-af` só grava em `null`), nenhum `-y`, nenhuma alteração em `assets/sfx/`.

## 3. Tabela por arquivo (9/15)

| Evento | Arquivo | Bytes | Formato/codec | Duração (s) | Silêncio inicial (s) | Silêncio final (s) | Média (dBFS) | Pico (dBFS) | Silêncios internos | Recomendação |
|---|---|---:|---|---:|---:|---:|---:|---:|---:|---|
| `ui_click` | `ui_click.ogg` | 29.032 | ogg / vorbis | 2,000000 | 0,000000 | 0,894875 | -21,9 | -1,1 | 0 | **TRIMAR SILENCIO** |
| `ui_toggle` | `ui_toggle.ogg` | 16.009 | ogg / vorbis | 1,000000 | 0,349478 | 0,611247 | -50,1 | -19,6 | 0 | **TRIMAR SILENCIO + NORMALIZAR** |
| `ui_notify` | `ui_notify.ogg` | 34.453 | ogg / vorbis | 2,000000 | 0,000000 | 0,902313 | -26,4 | -3,7 | 0 | **TRIMAR SILENCIO** |
| `ui_success` | `ui_success.ogg` | 18.056 | ogg / vorbis | 1,000000 | 0,000000 | 0,549637 | -27,1 | -2,5 | 0 | **TRIMAR SILENCIO** |
| `ui_error` | `ui_error.mp3` | 6.730 | mp3 | 0,343288 | 0,000000 | 0,067075 | -18,2 | -5,5 | 0 | **PRONTO** |
| `ui_select` | `ui_select.ogg` | 31.452 | ogg / vorbis | 2,000000 | 0,000000 | 0,878980 | -31,1 | -5,3 | 0 | **TRIMAR SILENCIO** (avaliar ganho) |
| `mine_hit` | `mine_hit.mp3` | 8.820 | mp3 | 0,488957 | 0,000000 | 0,031928 | -29,6 | -1,6 | 0 | **PRONTO** |
| `egg_shake` | `egg_shake.mp3` | 25.120 | mp3 | 1,490045 | 0,000000 | 0,056349 | -26,2 | -1,4 | 1 | **PRONTO** |
| `egg_hatch` | `egg_hatch.mp3` | 26.374 | mp3 | 1,571497 | 0,000000 | 0,055034 | -25,0 | -2,7 | 2 | **PRONTO** |
| **Total** | **9 arquivos** | **196.046** | — | **11,893787** | — | — | — | — | — | **4 PRONTO / 5 TRIMAR SILENCIO** |

### Leitura das recomendações

- **`TRIMAR SILENCIO` (5):** `ui_click`, `ui_notify`, `ui_success`, `ui_select` e `ui_toggle`. A cauda silenciosa ocupa 44–55% desses containers OGG; em `ui_toggle`, início (0,349 s) + fim (0,611 s) somam ~96% do arquivo, restando ~39 ms úteis, e o nível é muito baixo (média `-50,1 dBFS`, pico `-19,6 dBFS`).
- **`TRIMAR SILENCIO + NORMALIZAR` (`ui_toggle`):** além de aparar início/fim (restam ~39 ms úteis), subir o nível para a faixa audível dos demais SFX (pico alvo próximo de `-1` a `-3 dBFS`), sem clipping. `ui_select` tem média `-31,1 dBFS`; opcionalmente aplicar ganho leve.
- **`PRONTO` (4):** `ui_error`, `mine_hit`, `egg_shake` e `egg_hatch` têm silêncio inicial nulo, cauda ≤ 67 ms e pico entre `-5,5` e `-1,4 dBFS`. Os silêncios internos de `egg_shake`/`egg_hatch` são pausas curtas do próprio efeito (não são atraso de início/fim).
- **Foco em atraso de gameplay/UI:** `mine_hit` (0 ms de silêncio inicial, 31,9 ms de cauda), `ui_click` (0 ms inicial, mas 894,9 ms de cauda) e `ui_toggle` (349,5 ms inicial) são os pontos a observar. Para `ui_click`, o atraso de início é zero; a cauda longa só ocupa voz/reprodução.

## 4. SHA-256 dos originais (conferência futura)

| Arquivo | SHA-256 |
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

## 5. Estado do manifesto e próximos passos

- `assets/sfx/manifesto_sfx.json`: 15 eventos, **9** com `arquivo_baixado: true`, todos com `arquivo_local` existente e bytes > 0 (confirmado por `python tools/auditar_projeto.py`, que exibe `Manifesto SFX (9/15)`).
- **Faltam 6/15:** `roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`.
- **Sem gasto de cota:** a próxima execução automática de `AetherForge-SFXMint-Daily` é **24/12/2026 21:05 BRT** (3 downloads/dia; limite diário HTTP 429 já atingido em 23/12).
- **Upload ao Roblox:** só após 15/15 e aprovação humana; o upload usa `tools/subir_sfx_roblox.py` e não foi executado aqui.
- **Preparo executado (24/12/2026):** `tools/preparar_sfx_upload.py` gerou as cópias em `assets/sfx/upload/` (ignorada no Git) e o comparativo antes×depois em `docs/tooling/sfx-upload-comparativo.md`: 196.046 B → 143.093 B, 11,893787 s → 7,494195 s, 5 arquivos aparados (`ui_toggle` +18,10 dB; `ui_select` em 2 passadas até 0,858 s), 4 copiados byte a byte, picos finais ≤ -1,0 dBFS e os 9 SHA-256 originais intactos. Em 15/15 basta reexecutar o script; o upload ao Roblox segue pendente de aprovação.
