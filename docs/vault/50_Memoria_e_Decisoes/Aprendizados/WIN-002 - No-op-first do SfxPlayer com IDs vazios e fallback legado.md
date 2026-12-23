---
id: WIN-002
tipo: acerto
dominio: sfx
data: 2026-12-22
commit: b3cb48a
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/config/SfxConfig.luau, src/client/SfxPlayer.luau, src/client/Sons.luau, src/client/init.client.luau, src/client/Hud.luau, docs/vault/40_Arte_3D_e_Audio/Pipeline SFXMint e Manifesto.md]
tags: [audio, decisao]
---

# WIN-002 - No-op-first do SfxPlayer com IDs vazios e fallback legado

- **Domínio:** sfx · **Data:** 2026-12-22 · **Commit de referência:** `b3cb48a` (criado em `7297ab8`)
- **Versão de referência:** v263

## O que funcionou

`SfxConfig.luau` definiu os 15 eventos do manifesto com `Id = ""`, categoria, volume e cooldown; `SfxPlayer.luau` retorna `false` sem erro/aviso quando o `Id` está vazio ou o áudio está desligado, aplica cooldown por evento, 2 canais reutilizáveis por evento, teto de **2 vozes** e `PlaybackSpeed` aleatório em **0,92–1,08** para `hit`/`footstep`/`pickup`. A fiação dos 15 eventos no cliente (`init.client.luau`, `Hud.luau`, `RoletaController`, `EggHatchController`, `AdminPanel`, `DiarioPanel`) usa `if not SfxPlayer.tocar("evento") then Sons.tocar("Legado") end`, mantendo os 9 sons locais de `Sons.luau` e **zero `rbxassetid://` inventado**.

## Por que deu certo

No-op-first (ADR-006 + ADR-002) permitiu plugar toda a fiação antes de existir asset real: com IDs vazios o `SfxPlayer` é silencioso e o legado continua tocando; quando os 9 sons restantes forem baixados/aprovados e enviados, basta preencher `SfxConfig.luau` que o fallback legado sai sozinho (6/15 já baixados em 23/12). Sem sobreposição: avisos de venda/fusão/rebirth/gear não tocam `ui_notify`, e FloatText de venda não toca `mine_hit`.

## Quando repetir

Repita ao plugar qualquer SFX: nasça com `Id = ""` e fallback legado, valide no-op silencioso e só troque IDs após aprovação/upload, mantendo pitch 0.92–1.08, cooldown e teto de 2 vozes.

## Referência

- `src/shared/config/SfxConfig.luau`, `src/client/SfxPlayer.luau`, `src/client/Sons.luau`, [[Pipeline SFXMint e Manifesto]], [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]], [[ADR-002 - Placeholders EM BREVE em Moedas]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-014 - SFXMint HTTP 429 e URLs pay vazando em logs]] · [[WIN-005 - SFXMint idempotente com DryRun e auto-remocao]] · [[Registro de Diretrizes e Principios]]
