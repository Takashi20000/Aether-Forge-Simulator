---
id: WIN-016
tipo: acerto
dominio: sfx
data: 2026-12-23
commit: 395ca28
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [docs/tooling/auditoria_sfx_6_15.md, docs/tooling/checklist-upload-sfx.md, assets/sfx/manifesto_sfx.json, assets/sfx/ui_toggle.ogg]
tags: [audio, decisao, qa]
---

# WIN-016 - Auditoria FFmpeg dos 6 SFX antes do upload Roblox

- **Domínio:** sfx · **Data:** 2026-12-23 · **Commit de referência:** `395ca28` (Fase 4 auditoria SFX)
- **Versão de referência:** v263

## O que funcionou

`ffprobe`/`ffmpeg` 9.0.2 (volumedetect, astats, ebur128, silencedetect) + `python tools/auditar_projeto.py` mediram duração, codec, 44.100 Hz stereo, bitrate, pico, RMS, LUFS e silêncio inicial/final dos **6 arquivos já baixados** sem alterar originais e sem gastar cota (estado permaneceu 6/15). Os achados viraram `docs/tooling/auditoria_sfx_6_15.md` (com SHA-256 dos originais) e `docs/tooling/checklist-upload-sfx.md`: `ui_toggle.ogg` é quase inaudível (349 ms de silêncio inicial, 39 ms úteis, pico -19,6 dB, -40 LUFS); `ui_click.ogg`, `ui_notify.ogg` e `ui_select.ogg` têm container 2,0 s (> 1,5 s) com cauda silenciosa de ~0,88–0,90 s; `ui_error.mp3` tem LUFS N/A (<0,4 s) e RMS -18,2 dB; nenhum pico > -0,5 dB. Também foi corrigido o retorno em cooldown do `SfxPlayer` ([[ERR-023 - SfxPlayer.tocar retornava false em cooldown e acionava o som legado]]).

## Por que deu certo

Medir antes do upload evita cristalizar problema em asset permanente (não apagável via API) e revelou a diferença entre a duração-alvo da API (`duracao_ms`/`audible_ms`) e o container real baixado (`duracao_original_ms`). A auditoria não tocou nos arquivos, manteve a cota intacta e deixou métricas + hashes para comparar depois de qualquer trim.

## Quando repetir

Antes de subir qualquer áudio ao Roblox, audite com `ffprobe`/`ffmpeg`, registre pico/RMS/LUFS e silêncios, gere hashes e só então faça upload (preferindo `--evento ... --confirmar`); se aparar silêncio, gere cópia aprovada e atualize manifesto/checklist.

## Referência

- `docs/tooling/auditoria_sfx_6_15.md`, `docs/tooling/checklist-upload-sfx.md`, `assets/sfx/manifesto_sfx.json`, [[Pipeline SFXMint e Manifesto]], [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Auditoria Tecnica Pos-v263]] · [[WIN-002 - No-op-first do SfxPlayer com IDs vazios e fallback legado]] · [[MOC - Arte 3D e Audio]]
