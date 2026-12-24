---
id: WIN-019
tipo: acerto
dominio: sfx
data: 2026-12-24
commit: 924796f
status: ativo
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [tools/preparar_sfx_upload.py, tools/mapear_sfx_ids.py, docs/tooling/sfx-upload-comparativo.md, docs/tooling/checklist-final-15-sfx.md, assets/sfx/manifesto_sfx.json]
tags: [sfx, ferramenta, pipeline]
---

# WIN-019 - Auditoria PCM de piso e SNR com mapeamento de IDs SFX em dry-run

- **Domínio:** sfx · **Data:** 2026-12-24 · **Commit de referência:** `924796f` (Fase 9)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## O que funcionou

`tools/preparar_sfx_upload.py` passou a decodificar PCM s16le mono e medir piso de ruído (média de energia dos 10% quadros de 10 ms mais baixos), RMS, SNR, clipping e cauda residual, em vez de depender de `astats` (falso positivo em clipes curtos como `ui_toggle`). No estado 9/15: 0 problemas, 143.093 B (originais 196.046 B), SNR 48,8–77,4 dB, picos ≤ -1,0 dBFS, 9/9 SHA-256 originais intactos. O novo `tools/mapear_sfx_ids.py` só aceita `roblox_asset_id` inteiro positivo e grava em `SfxConfig.luau` apenas com `--aplicar` (dry-run por padrão).

## Por que deu certo

Medir o sinal real em janelas curtas separa silêncio de cauda de ruído de fundo; o mapeamento em dry-run impede IDs inválidos (`rbxassetid://`, zero ou texto) e conflitos acidentais antes do upload aprovado.

## Quando repetir

Em 25/12, com 15/15 prontos: reexecutar o preparo, ouvir/aprovar os 6 novos, subir com aprovação, rodar `mapear_sfx_ids.py` em dry-run, revisar e só então `--aplicar`; nunca gerar IDs fictícios.

## Referência

- `tools/preparar_sfx_upload.py`, `tools/mapear_sfx_ids.py`, `docs/tooling/sfx-upload-comparativo.md`, `docs/tooling/checklist-final-15-sfx.md`, `assets/sfx/manifesto_sfx.json`, [[Pipeline SFXMint e Manifesto]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Auditoria Mega Refino v265]] · [[ERR-023 - SfxPlayer.tocar retornava false em cooldown e acionava o som legado]] · [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]
