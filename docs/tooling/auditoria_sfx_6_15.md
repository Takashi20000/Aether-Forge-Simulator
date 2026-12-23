# Auditoria técnica dos SFX SFXMint — 6/15 baixados (pós-v263)

**Data:** 23/12/2026  
**Escopo:** somente os 6 arquivos já baixados em `assets/sfx/` (`arquivo_baixado: true` no manifesto). Os 9 restantes seguem pendentes na automação diária (sem cota gasta nesta auditoria).  
**Ferramentas:** `ffprobe` e `ffmpeg` 9.0.2 (Gyan build) no PATH; `python tools/auditar_projeto.py` (somente leitura).  
**Invariantes:** originais **não foram alterados**; nenhum download, busca ou upload foi executado; nenhum `roblox_asset_id` foi inventado; licença de todos os 6 é **CC0 1.0** (origem SFXMint).

## 1. Resumo executivo

- Os 6 arquivos existem, têm bytes idênticos aos registrados no manifesto e SHA-256 registrado na seção 4 para conferência futura.
- Todos são **44.100 Hz, stereo (2 canais), 128 kbps nominais** (Ogg Vorbis ou MP3). Nenhum está totalmente silencioso e **nenhum se aproxima de clipping**: o maior pico é `-1,1 dBFS` (`ui_click.ogg`), ainda confortavelmente abaixo do limite de alerta `-0,5 dB`.
- **Achado principal (Médio):** os 5 arquivos `.ogg` baixados são o **container original** da API SFXMint (`duracao_original_ms`: 2,0 s para `ui_click`/`ui_notify`/`ui_select`; 1,0 s para `ui_toggle`/`ui_success`), ainda **com silêncio não aparado**. O campo `duracao_ms`/`duracao_s` do manifesto é a duração-alvo aparada da API e `audible_ms` é o trecho ativo detectado por ela — não a duração real do arquivo baixado.
  - `ui_click.ogg`, `ui_notify.ogg` e `ui_select.ogg` têm container de **2,000 s (> 1,5 s)** com cerca de **0,88–0,90 s de cauda silenciosa** (abaixo de -50 dB). O conteúdo útil termina em ~1,11 s, ~1,10 s e ~1,12 s.
  - `ui_success.ogg` (1,000 s) tem ~0,55 s de cauda silenciosa; `ui_toggle.ogg` (1,000 s) tem **~349 ms de silêncio inicial** e apenas **~39 ms úteis** acima de -50 dB.
- **Achado crítico de qualidade (Alto para UX):** `ui_toggle.ogg` é praticamente inaudível em volume normal — pico `-19,6 dB`, RMS `-50,1 dB`, `-40,0 LUFS` — e ainda atrasa ~349 ms antes do blip. Recomenda-se **aparar o silêncio inicial** (e reavaliar ganho/normalização) antes do upload real no Roblox.
- `ui_error.mp3` é curto (0,343 s), tem pico `-5,5 dB`, RMS `-18,2 dB` e silêncio final de apenas ~67 ms; o `ebur128` não é representativo para arquivos com menos de 0,4 s (retorna `-70,0 LUFS` por gating), então a referência de loudness é RMS/peak.
- **Revisão do `SfxPlayer` + call sites:** 24 call sites reais em 8 arquivos cobrem os 15 eventos do catálogo (incluindo `fusion_complete`/`rebirth_fanfare` via `Evolucao` dinâmico no cliente). O player respeita o mudo global (`Sons.estaLigado()`), aplica cooldown por evento, teto de 2 vozes, pitch aleatório 0,92–1,08 em `hit`/`footstep`/`pickup`, e é no-op seguro (`false`, sem erro) enquanto `Id == ""`. Foi aplicada **uma correção de robustez**: durante o cooldown o `tocar()` devolve `true` (evento tratado pelo SfxPlayer), evitando que um chamador com fallback legado acione `Sons.tocar` por cima do cooldown quando os IDs reais forem preenchidos. Com `Id == ""` continua devolvendo `false`, preservando o legado atual.
- Manifesto íntegro para os 6 baixados: sem URL assinada (`?g=`), sem `/pay/`, `roblox_asset_id` vazio em todos os 15. Cota SFXMint gasta nesta auditoria: **0**. Estado permanece **6/15**.

## 2. Metodologia (comandos executados)

```powershell
ffprobe -v error -show_entries format=filename,format_name,duration,bit_rate,size:stream=codec_name,sample_rate,channels,channel_layout,bit_rate -of json assets/sfx/<arquivo>
ffmpeg -hide_banner -nostats -i assets/sfx/<arquivo> -af volumedetect -f null -
ffmpeg -hide_banner -nostats -i assets/sfx/<arquivo> -af "astats=metadata=1:reset=0:measure_perchannel=none:measure_overall=RMS_level+Peak_level+DC_offset+Number_of_samples" -f null -
ffmpeg -hide_banner -nostats -i assets/sfx/<arquivo> -af ebur128=peak=true -f null -
ffmpeg -hide_banner -nostats -i assets/sfx/<arquivo> -af silencedetect=noise=-50dB:d=0.03 -f null -
ffmpeg -hide_banner -nostats -i assets/sfx/<arquivo> -af silencedetect=noise=-60dB:d=0.02 -f null -
python tools/auditar_projeto.py
```

Convenções das medições:

- **Container:** duração de `format.duration` do `ffprobe`.
- **Ativo (-50 dB):** primeiro trecho audível até o início do silêncio final em `silencedetect=noise=-50dB:d=0.03`.
- **Pico:** `Peak level` do `astats` (amostra); **True peak:** `ebur128=peak=true` (inter-sample).
- **RMS:** `RMS_level` do `astats`; **LUFS:** `Integrated loudness` do `ebur128`.
- **Silêncio inicial/final:** obtidos de `silencedetect` (a -50 dB; quando relevante, -60 dB é citado).
- Limiares de sinalização pedidos: duração `> 1,5 s`, arquivo silencioso, pico `> -0,5 dB`.

## 3. Métricas técnicas e de silêncio

| Arquivo | Codec | Hz / canais | Bitrate stream / container | Bytes | Container (s) | Ativo -50 dB (s) | Silêncio inicial (s) | Silêncio final (s) | `duracao_s` manifesto | `duracao_original_ms` | `audible_ms` API |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `ui_click.ogg` | vorbis | 44.100 / 2 | 128 / 116,1 kbps | 29.032 | 2,000000 | 1,105 | 0 | 0,894875 | 0,915 | 2000 | 835 |
| `ui_toggle.ogg` | vorbis | 44.100 / 2 | 128 / 128,1 kbps | 16.009 | 1,000000 | 0,039 | **0,349478** | 0,611247 | 0,140 | 1000 | 50 |
| `ui_notify.ogg` | vorbis | 44.100 / 2 | 128 / 137,8 kbps | 34.453 | 2,000000 | 1,098 | 0 | 0,902313 | 1,045 | 2000 | 965 |
| `ui_success.ogg` | vorbis | 44.100 / 2 | 128 / 144,4 kbps | 18.056 | 1,000000 | 0,450 | 0 | 0,549637 | 0,430 | 1000 | 350 |
| `ui_error.mp3` | mp3 | 44.100 / 2 | 128 / 156,8 kbps | 6.730 | 0,343288 | 0,276 | 0,025 (delay MP3) | 0,067075 | 0,344 | 344 | — |
| `ui_select.ogg` | vorbis | 44.100 / 2 | 128 / 125,8 kbps | 31.452 | 2,000000 | 1,121 | 0 | 0,878980 | 0,925 | 2000 | 845 |

Notas:

- `ui_select.ogg` tem micro-silêncios internos entre -50 e -60 dB (0,030–0,272 s), coerentes com o blip; o último trecho de fala/efeito termina em ~1,121 s e depois vem a cauda silenciosa até 2,000 s (`-60 dB`: 0,777 s de cauda).
- Em `-60 dB`, as caudas finais ficam em: `ui_click` 0,762 s; `ui_toggle` 0,605 s; `ui_notify` 0,657 s; `ui_success` 0,479 s; `ui_error` 0,030 s; `ui_select` 0,777 s.
- A diferença entre `duracao_s` (manifesto) e o container é explicada pelo par `duracao_original_ms` (o que foi efetivamente salvo em disco) × `duracao_ms` (alvo aparado da API). Os Ogg baixados **não passaram por trim**.

## 4. Loudness, pico e integridade

| Arquivo | Pico amostra (dBFS) | True peak (dBFS) | RMS (dB) | `mean_volume` (dB) | LUFS integrado (I) | LRA (LU) | Pico > -0,5 dB? | Silencioso? |
|---|---:|---:|---:|---:|---:|---:|---|---|
| `ui_click.ogg` | -1,101891 | -1,1 | -21,901732 | -21,9 | **-19,6** | 0,0 | Não (margem 0,60 dB) | Não |
| `ui_toggle.ogg` | -19,553646 | -18,2 | -50,113271 | -50,1 | **-40,0** | 0,0 | Não | **Quase silencioso** (39 ms úteis) |
| `ui_notify.ogg` | -3,673115 | -3,6 | -26,416598 | -26,4 | **-19,3** | 0,0 | Não | Não |
| `ui_success.ogg` | -2,505566 | -2,5 | -27,118152 | -27,1 | **-20,9** | 0,0 | Não | Não |
| `ui_error.mp3` | -5,536220 | -5,5 | -18,183859 | -18,2 | **-70,0 (N/A)**¹ | 0,0 | Não | Não |
| `ui_select.ogg` | -5,277120 | -5,2 | -31,077762 | -31,1 | **-25,5** | 0,0 | Não | Não |

¹ O `ebur128` não produz leitura integrada válida para `ui_error.mp3` porque o arquivo tem 0,343 s (< 0,4 s de janela de gating); usar RMS (-18,2 dB) e pico (-5,5 dB) como referência.

SHA-256 dos originais (linha de base — arquivos intocados):

```text
bd24e57193e1f20df1b5b13a945d437e9d7372945aac054bde1ab6cd17e5b49d  ui_click.ogg
fa4c70a3389dc6d21db5af8c42bdd4a018a38dfe8ff74e56ad65c2e2ac973c6c  ui_toggle.ogg
0ad0dbf4170c6ef9b87c4b2f1abc25c39e3ca0704c48a440b1bcd3c5f1d5ac02  ui_notify.ogg
ddaaef103da23e8aef9730124ee43424d3e7444070cd3597a075f7d8ce68ae6b  ui_success.ogg
e0b5bbf2d63fc55f75c1c53c1c8aed35ddbac041882c24c00c6873e32c78b826  ui_error.mp3
85f0d5df6380333f3976a5380b9dacc7b748ebaac0a0249350f9c4e2c472e0e2  ui_select.ogg
```

Bytes no disco conferem com `bytes` do manifesto nos 6 arquivos. Todos com `roblox_asset_id: ""`.

## 5. Sinalizações e recomendações

| Arquivo | Sinalização | Evidência | Recomendação |
|---|---|---|---|
| `ui_toggle.ogg` | **Alto (UX):** silêncio inicial de 0,349 s + trecho útil de apenas 0,039 s (-50 dB), quase inaudível | Tabela 3/4; `silencedetect` -50 dB: 0→0,349478 e 0,388753→1,0; pico -19,6 dB, RMS -50,1 dB, -40 LUFS | Aparar o silêncio inicial (e reavaliar ganho) antes de subir; testar em volume típico de UI; não usar como está se o objetivo for clique audível |
| `ui_click.ogg` | Médio: container 2,0 s (> 1,5 s) com 0,895 s de cauda silenciosa | `silencedetect` -50 dB: 1,105125→2,0; container 2,000000 | Considerar trim da cauda antes do upload (opcional; conteúdo útil ~1,1 s) |
| `ui_notify.ogg` | Médio: container 2,0 s (> 1,5 s) com 0,902 s de cauda | `silencedetect` -50 dB: 1,097687→2,0 | Idem; conteúdo útil ~1,1 s |
| `ui_select.ogg` | Médio: container 2,0 s (> 1,5 s) com 0,879 s de cauda | `silencedetect` -50 dB: 1,12102→2,0 | Idem; conteúdo útil ~1,12 s |
| `ui_success.ogg` | Baixo: container 1,0 s com 0,550 s de cauda | `silencedetect` -50 dB: 0,450363→1,0 | Trim da cauda é opcional |
| `ui_error.mp3` | Informativo: LUFS N/A (<0,4 s); delay de 25 ms do MP3 | `ebur128` I -70,0 LUFS; `start: 0.025057` | Usar RMS/pico; delay de 25 ms é aceitável para UI |
| Todos | **OK:** nenhum pico > -0,5 dB; nenhum silencioso total; sem clipping | Tabela 4 | Manter volumes do `SfxConfig`; validar de ouvido após os IDs |

**Impacto no `SfxPlayer`:** as caudas silenciosas mantêm o `Sound` com `IsPlaying == true` até o fim do container; com `MaxVozes = 2`, um clique de UI de 2 s pode ocupar um slot de voz mesmo após o som útil ter terminado. O player mitiga com 2 canais por evento e roubo da voz mais antiga, mas o trim antes do upload reduz desperdício de vozes e latência percebida (especialmente `ui_toggle`).

**Zero cota:** nenhuma chamada de download/upload foi feita. O manifesto permanece com 6/15 `arquivo_baixado: true`. A tarefa `AetherForge-SFXMint-Daily` das 21:05 BRT segue responsável pelos próximos 3/dia até 15/15 (meta 25/12/2026); não executar `--baixar` manualmente.

## 6. Revisão do `SfxPlayer` e dos call sites

### 6.1 `src/client/SfxPlayer.luau` + `src/shared/config/SfxConfig.luau`

- **Catálogo:** 15 eventos com `Id = ""`, `Categoria`, `Volume` (0,40–0,65), `Cooldown` (0,04–0,60 s); `CategoriasPitch = {"hit", "footstep", "pickup"}`, `PitchMin = 0.92`, `PitchMax = 1.08`, `MaxVozes = 2`. Não existe evento `footstep` ainda (categoria reservada para o futuro).
- **No-op seguro:** se `Sons.estaLigado()` for falso, ou o evento não existir, ou `Id == ""`, `SfxPlayer.tocar` retorna `false` sem criar `Sound` e sem erro. O mudo global do jogo (`Sons`) desliga os dois players.
- **Cooldown por evento:** `ultimoDisparo[evento]` em `os.clock()`; chamadas dentro da janela são suprimidas. **Ajuste aplicado nesta auditoria:** dentro do cooldown `tocar` retorna `true` (evento tratado pelo SfxPlayer), para que chamadores com `if not SfxPlayer.tocar(...) then Sons.tocar(...) end` não toquem o fallback legado por cima da supressão. Com `Id == ""` continua retornando `false`, então o legado segue funcionando enquanto os IDs não chegam.
- **Canais e vozes:** 2 canais reutilizáveis por evento, criados só quando há `Id` real; `limparVozes` remove sons que terminaram; se `#vozesAtivas >= 2`, a voz mais antiga é parada antes de tocar a nova. `som.TimePosition = 0` antes de `Play()`.
- **Pitch aleatório:** somente nas categorias `hit`, `footstep` e `pickup` (`0.92 + random * 0.16`). No catálogo atual isso atinge `mine_hit` (hit) e `sell_coins` (pickup); `footstep` fica pronto para quando existir.
- **Sem sobreposição:** cooldown + teto de 2 vozes limitam venda/fusão/rebirth/roleta; a correção do retorno em cooldown fecha a brecha do fallback legado disparar durante repetição rápida. `pararTudo()` para todas as vozes ativas.

### 6.2 Call sites (24 chamadas reais em 8 arquivos; 15 eventos alcançáveis)

| Evento | Categoria / Vol / Cooldown | Call sites (`arquivo:linha`) | Fallback legado quando `tocar` devolve `false` |
|---|---|---|---|
| `ui_click` | ui / 0.45 / 0.05 | `Hud.luau:494` | `Sons.tocar("Clique")` |
| `ui_toggle` | ui / 0.50 / 0.05 | `Hud.luau:4644`, `Hud.luau:5666` | — |
| `ui_notify` | ui / 0.50 / 0.15 | `Hud.luau:6526` | — |
| `ui_success` | ui / 0.55 / 0.15 | `Hud.luau:6422`; `init.client.luau:118/125` (via `evento` padrão de `Evolucao`) | `Sons.tocar("Premio")` (Hud) / `Sons.tocar("Rebirth")` (Evolucao) |
| `ui_error` | ui / 0.50 / 0.15 | `Hud.luau:6465`, `RoletaController.luau:888` | `Sons.tocar("Erro")` |
| `ui_select` | ui / 0.45 / 0.06 | `Hud.luau:4632`, `4636`, `4640`; `AdminPanel.luau:227`, `399`; `DiarioPanel.luau:504`, `524` | — |
| `mine_hit` | hit / 0.55 / 0.10 | `init.client.luau:101` (com fallback), `109` (direto) | `Sons.tocar("Impacto")` (somente linha 101) |
| `egg_shake` | evento / 0.50 / 0.12 | `EggHatchController.luau:636` | — |
| `egg_hatch` | evento / 0.60 / 0.20 | `init.client.luau:112` | `Sons.tocar("Premio")` |
| `roulette_tick` | evento / 0.40 / 0.04 | `RoletaController.luau:359` | — |
| `roulette_win` | evento / 0.60 / 0.40 | `RoletaController.luau:367` | `Sons.tocar("OvoLendario")` |
| `fusion_complete` | evento / 0.60 / 0.40 | `init.client.luau:119–125` (`Evolucao` com `"->"` no texto) | `Sons.tocar("Rebirth")` |
| `rebirth_fanfare` | evento / 0.65 / 0.60 | `init.client.luau:121–125` (`Evolucao` com `"REBIRTH"` no texto) | `Sons.tocar("Rebirth")` |
| `sell_coins` | pickup / 0.50 / 0.15 | `init.client.luau:48` | `Sons.tocar("Venda")` |
| `potion_use` | evento / 0.50 / 0.20 | `Hud.luau:4553`, `Hud.luau:5505` | — |

Observações:

- `init.client.luau:125` é uma chamada dinâmica que cobre `ui_success` (padrão), `fusion_complete` (texto com `->`) e `rebirth_fanfare` (texto com `REBIRTH`).
- `Sons.luau` legado continua ativo para eventos fora do catálogo (`Clique`, `Janela`, `Premio`, `Erro`, `Venda`, `Quebra`, `Impacto`, `Rebirth`, `OvoLendario`) e como fallback quando `SfxPlayer.tocar` retorna `false` (hoje, IDs vazios; amanhã, somente se o áudio estiver desligado, o evento não existir ou ainda estiver sem ID). Ele usa `rbxasset://sounds/...` locais, 2 canais por nome e não tem cooldown/pitch aleatório — por isso a meta é preencher os 15 IDs reais e passar a preferir os SFX novos.
- Enquanto os 15 `Id` forem vazios, o comportamento audível do jogo permanece o legado e o Output fica limpo (o no-op do `SfxPlayer` não cria instâncias nem erros).

## 7. Conclusão

Os 6 arquivos baixados são íntegros, seguros em nível (sem clipping) e adequados ao formato do Roblox (44,1 kHz, stereo, 128 kbps, < 7 min), mas **não estão aparados**: três passam de 1,5 s apenas por cauda silenciosa e `ui_toggle.ogg` tem silêncio inicial longo e nível muito baixo. A auditoria recomenda aparar o silêncio (com atenção especial a `ui_toggle`) antes do upload real — sem alterar os originais agora — e seguir o `docs/tooling/checklist-upload-sfx.md` quando o manifesto chegar a 15/15 (esperado em 25/12/2026). A fiação (`SfxConfig` + `SfxPlayer` + 24 call sites) está pronta e revisada.
