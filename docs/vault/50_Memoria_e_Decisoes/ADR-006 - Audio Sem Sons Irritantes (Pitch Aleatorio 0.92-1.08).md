---
id: adr-006-audio-pitch
tipo: adr
dominio: audio
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [assets/sfx/manifesto_sfx.json, src/client/Sons.luau, tools/sfxmint_fetch.py, docs/tooling/pipeline-sfxmint.md]
tags: [decisao, audio]
---

# ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)

- **Status:** Aceito e **permanente** (preferencia explicita do usuario, 22/12/2026)
- **Contexto:** efeitos sonoros repetitivos no mesmo tom (mineracao, passos, coleta) cansam e soam irritantes/estridentes em sessao longa, especialmente em mobile. O jogo tambem nao deve depender de sons altos ou sobrepostos.

## Preferencia permanente (texto do usuario, preservado)

> "nada de sons irritantes" — zero sons repetitivos, estridentes ou cansativos; randomizar o pitch (PlaybackSpeed) entre **0.92 e 1.08** em todo som de **hit**, **footstep** e **pickup**; respeitar cooldown e limite de vozes.

## Decisao

1. **Politica global no manifesto** (`assets/sfx/manifesto_sfx.json`):
   `audio_policy = { "no_annoying_sounds": true, "randomize_pitch_categories": ["hit", "footstep", "pickup"], "pitch_range": [0.92, 1.08] }`.
   Itens aplicaveis recebem `pitch_range: [0.92, 1.08]` — hoje `mine_hit` (hit) e `sell_coins` (pickup/coins); futuros `footstep` e `pickup` entram na mesma regra.
2. **Obrigatorio ao plugar qualquer SFX no jogo:** todo `hit`, `footstep` e `pickup` usa `PlaybackSpeed` aleatorio em `[0.92, 1.08]` (nunca pitch fixo 1.0 em repeticao) e residencia um coeficiente diferente a cada disparo.
3. **Cooldown e limite de vozes:** no maximo 1–2 instancias simultaneas por evento, com cooldown minimo por evento (rajadas sao descartadas, nao enfileiradas); volumes sugeridos do manifesto (0,40–0,65) sao teto inicial e devem ser ouvidos/ajustados.
4. **Som deve ser agradavel/curto:** evitar chimes longos/estridentes; `Sons.luau` atual usa apenas `rbxasset://` locais em 2 canais alternados e permanece como fallback ate haver IDs reais aprovados.
5. **Persistencia:** alem deste ADR, a regra fica registrada em `AGENTS.md`/`CLAUDE.md`, no memory-graph (`audio_policy`), no manifesto e nos documentos de tooling SFXMint. `tools/sfxmint_fetch.py` regrava `audio_policy` e `pitch_range` em `--manifesto-local`/`--baixar`.

## Snippet Luau de referencia (usar ao integrar; nao editado nesta rodada)

```luau
--!strict
-- Toca um som com pitch aleatorio seguro (ADR-006): 0.92 a 1.08.
local function tocarComPitch(som: Sound, minimo: number?, maximo: number?): ()
    local piso = minimo or 0.92
    local teto = maximo or 1.08
    som.PlaybackSpeed = piso + math.random() * (teto - piso)
    som:Play()
end
```

- Para `hit`/`pickup` repetitivos, chamar `tocarComPitch` apenas apos checar cooldown do evento e disponibilidade de canal (pool de 2–4 vozes).
- **Nao alterar `src/` nesta rodada:** a regra vale para a integracao futura dos 15 sons SFXMint e para qualquer som novo.

## Consequencias

- Sons ficam menos mecanicos e menos irritantes sem custo de asset.
- `mine_hit` e `sell_coins` ja carregam `pitch_range` no manifesto; a tabela viva em [[Pipeline SFXMint e Manifesto]] mostra o estado.
- Toda revisao de audio deve checar: sem pitch fixo em hit/footstep/pickup, sem rajada sobreposta, volume moderado, sem URL `/pay/...` em logs.

## Fontes

- `assets/sfx/manifesto_sfx.json` (`audio_policy`, `pitch_range`), `src/client/Sons.luau` (estado atual), `tools/sfxmint_fetch.py`, `docs/tooling/pipeline-sfxmint.md`, memory-graph (`Aether Forge Simulator`), [[Pipeline SFXMint e Manifesto]].
