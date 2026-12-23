---
id: WIN-005
tipo: acerto
dominio: sfx
data: 2026-12-22
commit: c68cc48
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/sfxmint_fetch.py, tools/sfxmint_daily.ps1, assets/sfx/manifesto_sfx.json, docs/tooling/pipeline-sfxmint.md]
tags: [audio, decisao]
---

# WIN-005 - SFXMint idempotente com DryRun e auto-remocao

- **Domínio:** sfx · **Data:** 2026-12-22 · **Commit de referência:** `c68cc48` (+ pré-flight em `7297ab8`)
- **Versão de referência:** v263

## O que funcionou

`tools/sfxmint_fetch.py` ficou idempotente (pula arquivo existente com tamanho > 0 bytes), ganhou `--status` local sem rede e `--quiet`, para o loop imediatamente no HTTP 429 com resumo e sanitiza URLs `/pay/...`/Bearer em logs. `tools/sfxmint_daily.ps1` resolve `python.exe` absoluto, lê `SFXMINT_API_KEY` do escopo User (fallback processo), registra a tarefa Windows `AetherForge-SFXMint-Daily` às **21:05 (-03:00)** com `-StartWhenAvailable`, tem `-DryRun` sem rede/consumo e **auto-remove a tarefa ao atingir 15/15**. Estado atual (23/12): **6/15 prontos** (`ui_click.ogg` 29.032 B, `ui_toggle.ogg` 16.009 B, `ui_notify.ogg` 34.453 B, `ui_success.ogg` 18.056 B, `ui_error.mp3` 6.730 B, `ui_select.ogg` 31.452 B), 9/15 faltando; a execução de 22/12 21:05 baixou 3 e a extra de 23/12 00:53 parou no 429 com 0 baixados. Auditoria: uma única trigger diária 21:05 (`DaysInterval=1`, `IgnoreNew`, `MissedRuns=0`), log operacional do agendador desabilitado — chamador de 00:53 não rastreável, provável execução manual/externa; a automação de gates existente no OpenCode não foi duplicada.

## Por que deu certo

Idempotência verificada antes de qualquer download + status/dry-run sem gastar cota + agendador nativo do Windows (roda sem tokens/agente e com o app fechado) respeitando o reset (00:00 UTC / 21:00 BRT) e a cota de 3/dia.

## Quando repetir

Repita para rotina de cota externa: idempotência local primeiro, status/dry-run sem rede, parada explícita no limite e agendamento nativo fora do agente.

## Referência

- `tools/sfxmint_fetch.py`, `tools/sfxmint_daily.ps1`, [[Pipeline SFXMint e Manifesto]], `docs/tooling/pipeline-sfxmint.md`.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-014 - SFXMint HTTP 429 e URLs pay vazando em logs]] · [[WIN-002 - No-op-first do SfxPlayer com IDs vazios e fallback legado]] · [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]
