---
id: ERR-023
tipo: erro
dominio: sfx
gravidade: media
data: 2026-12-23
commit: 395ca28
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [src/client/SfxPlayer.luau, src/shared/config/SfxConfig.luau, src/client/Sons.luau, docs/tooling/auditoria_sfx_6_15.md]
tags: [bug, audio]
---

# ERR-023 - SfxPlayer.tocar retornava false em cooldown e acionava o som legado

- **Domínio:** sfx · **Gravidade:** media · **Status:** resolvido
- **Data:** 2026-12-23 · **Commit de referência:** `395ca28` (Fase 4 auditoria SFX)
- **Versão de referência:** v263

## Sintoma

Na revisão do `SfxPlayer` durante a auditoria dos 6/15 SFX, chamadas dentro da janela de cooldown devolviam `false`. Os call sites com fallback legado (`if not SfxPlayer.tocar(evento) then Sons.tocar("Legado") end`) passariam a tocar o som antigo por cima da supressão assim que os IDs reais fossem preenchidos, gerando sobreposição.

## Causa raiz

O retorno de `SfxPlayer.tocar` significava "um som real tocou agora"; o cooldown era tratado como falha, igual a áudio desligado, evento inexistente ou `Id == ""`. O chamador não tinha como distinguir "evento tratado/suprimido" de "evento não tratado".

## Correção aplicada

- Em `src/client/SfxPlayer.luau` (`395ca28`), dentro do cooldown `tocar` devolve **`true`** (o evento pertence ao SfxPlayer e não deve cair no legado); `false` fica restrito a `Sons.estaLigado()` falso, evento inexistente ou `Id == ""`.
- Comportamento com IDs vazios preservado (no-op `false` → legado continua como antes). Documentado em `docs/tooling/auditoria_sfx_6_15.md` e `docs/tooling/checklist-upload-sfx.md`.

## Regra preventiva

Em player com fallback legado, diferencie no retorno "tratado/suprimido" de "não tratado" (`true` em cooldown e em reprodução; `false` só quando desligado, inexistente ou sem ID) para impedir sobreposição entre camadas.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Pipeline SFXMint e Manifesto]] · [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]] · [[WIN-002 - No-op-first do SfxPlayer com IDs vazios e fallback legado]] · [[Auditoria Tecnica Pos-v263]]
