---
id: adr-006-audio-pitch
tipo: adr
dominio: audio
status: aceito
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [assets/sfx/manifesto_sfx.json, src/shared/config/SfxConfig.luau, src/client/SfxPlayer.luau, src/client/Sons.luau, tools/sfxmint_fetch.py, tools/subir_sfx_roblox.py, docs/tooling/pipeline-sfxmint.md]
tags: [decisao, audio]
aliases: ["ADR-006 - Áudio Sem Sons Irritantes (Pitch Aleatório 0.92-1.08)"]
---

# ADR-006 - Áudio Sem Sons Irritantes (Pitch Aleatório 0.92-1.08)

- **Status:** Aceito e **permanente** (preferência explícita do usuário, 22/12/2026); implementado em módulo central no código local (sem publish nesta rodada; v263 permanece publicada)
- **Contexto:** efeitos sonoros repetitivos no mesmo tom (mineração, passos, coleta) cansam e soam irritantes/estridentes em sessão longa, especialmente em mobile. O jogo também não deve depender de sons altos ou sobrepostos.

## Preferência permanente (texto do usuário, preservado)

> "nada de sons irritantes" — zero sons repetitivos, estridentes ou cansativos; randomizar o pitch (PlaybackSpeed) entre **0.92 e 1.08** em todo som de **hit**, **footstep** e **pickup**; respeitar cooldown e limite de vozes.

## Decisão

1. **Política global no manifesto** (`assets/sfx/manifesto_sfx.json`):
   `audio_policy = { "no_annoying_sounds": true, "randomize_pitch_categories": ["hit", "footstep", "pickup"], "pitch_range": [0.92, 1.08] }`.
   Itens aplicáveis recebem `pitch_range: [0.92, 1.08]` — hoje `mine_hit` (hit) e `sell_coins` (pickup/coins); futuros `footstep` e `pickup` entram na mesma regra.
2. **Módulo central obrigatório (`SfxConfig` + `SfxPlayer`):** todo `hit`, `footstep` e `pickup` usa `PlaybackSpeed` aleatório em `[0.92, 1.08]` (nunca pitch fixo 1.0 em repetição) e recebe um coeficiente diferente a cada disparo.
3. **Cooldown e limite de vozes:** no máximo 2 instâncias simultâneas (teto global `MaxVozes = 2`), com cooldown mínimo por evento (rajadas são descartadas, não enfileiradas); volumes sugeridos do manifesto (0,40–0,65) são teto inicial e devem ser ouvidos/ajustados.
4. **Som deve ser agradável/curto:** evitar chimes longos/estridentes; `Sons.luau` atual usa apenas `rbxasset://` locais em 2 canais alternados e permanece como fallback e chave de liga/desliga até haver IDs reais aprovados.
5. **Persistência:** além deste ADR, a regra fica registrada em `AGENTS.md`/`CLAUDE.md`, no memory-graph (`audio_policy`), no manifesto e nos documentos de tooling SFXMint. `tools/sfxmint_fetch.py` regrava `audio_policy` e `pitch_range` em `--manifesto-local`/`--baixar`.

## Implementação local (22/12/2026 — sem publish)

- **`src/shared/config/SfxConfig.luau`** (`--!strict`): catálogo dos **15 eventos** do manifesto (`ui_click`, `ui_toggle`, `ui_notify`, `ui_success`, `ui_error`, `ui_select`, `mine_hit`, `egg_shake`, `egg_hatch`, `roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`), cada um com `Id = ""`, `Categoria`, `Volume` e `Cooldown`; constantes `CategoriasPitch = {"hit", "footstep", "pickup"}`, `PitchMin = 0.92`, `PitchMax = 1.08`, `MaxVozes = 2`.
- **`src/client/SfxPlayer.luau`** (`--!strict`): `SfxPlayer.tocar(evento)` devolve `false` (no-op silencioso, sem erro no Output) quando `Id == ""` ou quando `Sons.estaLigado() == false`; respeita cooldown por evento; cria sob demanda 2 canais reutilizáveis por evento; limita a 2 vozes simultâneas; sorteia `PlaybackSpeed` em `[0.92, 1.08]` para toda categoria em `CategoriasPitch`; `SfxPlayer.pararTudo()` interrompe tudo.
- **Nenhum ID inventado:** todos os 15 eventos permanecem `Id = ""` até o upload real e aprovação auditiva; nenhuma chamada foi ligada em `Hud.luau`/gameplay ainda, então o jogo continua com `Sons.luau` como está (v263 intacta).

### Guia curto de fiação (quando houver IDs reais)

1. Baixar os 5 sons restantes (10/15 já baixados em 24/12; tarefa `AetherForge-SFXMint-Daily` segue `Ready`, mas o HTTP 429 de 24–25/12 indica teto mensal de 10 downloads via API/MCP atingido — só após renovação de cota/período ou fonte manual, sem gastar cota), ouvir e aprovar; subir com `python tools/subir_sfx_roblox.py --confirmar` (somente com aprovação; lê as cópias preparadas de `assets/sfx/upload/` por padrão) e preencher `Id = "rbxassetid://<id_real>"` em `src/shared/config/SfxConfig.luau`.
2. No cliente (UI/gameplay), chamar o módulo central em vez de criar `Sound` novo:
   ```luau
   local SfxPlayer = require(script.Parent.SfxPlayer)
   SfxPlayer.tocar("ui_click")   -- true só com Id real, cooldown ok e som ligado
   SfxPlayer.tocar("mine_hit")   -- categoria hit: pitch aleatório 0.92–1.08
   SfxPlayer.tocar("sell_coins") -- categoria pickup: pitch aleatório 0.92–1.08
   ```
3. `Sons.luau` continua sendo o fallback local e o estado liga/desliga (`Sons.estaLigado()`, `alternar()`, `definir()`); não alterar `src/client/ClientAnimationController.client.luau` ([[ADR-003 - Trava em ClientAnimationController]]).
4. Validar com `tools/ci/verify.ps1`, playtest com `MessageError = 0` e auditoria de áudio antes do próximo publish controlado.

## Consequências

- Sons ficam menos mecânicos e menos irritantes sem custo de asset; a regra deixa de depender de disciplina manual porque `SfxPlayer` centraliza pitch, cooldown e vozes.
- `mine_hit` e `sell_coins` já carregam `pitch_range` no manifesto; a tabela viva em [[Pipeline SFXMint e Manifesto]] mostra o estado.
- Toda revisão de áudio deve checar: sem pitch fixo em hit/footstep/pickup, sem rajada sobreposta, volume moderado, sem URL `/pay/...` em logs e `Id` vazio = no-op (nunca erro).

## Fontes

- `assets/sfx/manifesto_sfx.json` (`audio_policy`, `pitch_range`), `src/shared/config/SfxConfig.luau`, `src/client/SfxPlayer.luau`, `src/client/Sons.luau`, `tools/sfxmint_fetch.py`, `tools/subir_sfx_roblox.py`, `docs/tooling/pipeline-sfxmint.md`, memory-graph (`Aether Forge Simulator`), [[Pipeline SFXMint e Manifesto]].
