---
id: ERR-014
tipo: erro
dominio: sfx
gravidade: alta
data: 2026-12-22
commit: c68cc48
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/sfxmint_fetch.py, tools/sfxmint_daily.ps1, assets/sfx/manifesto_sfx.json, docs/tooling/pipeline-sfxmint.md, PROJECT_STATE.md]
tags: [bug]
---

# ERR-014 - SFXMint HTTP 429 e URLs pay vazando em logs

- **Domínio:** sfx · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-22 · **Commit de referência:** `c68cc48`
- **Versão de referência:** v263

## Sintoma

Após a cota diária do SFXMint (**3 downloads/dia**), o script continuava tentando baixar e recebia **HTTP 429 (`download_limit`)**; o corpo do erro pode conter URL assinada `/pay/...` e `Bearer`, que iam crus para o log (risco de vazamento e de repetição indevida). Estado atual do manifesto (23/12): **6/15 prontos** (`ui_click.ogg` 29.032 B, `ui_toggle.ogg` 16.009 B, `ui_notify.ogg` 34.453 B, `ui_success.ogg` 18.056 B, `ui_error.mp3` 6.730 B, `ui_select.ogg` 31.452 B), 9/15 faltando; a execução extra de 23/12 00:53 parou no 429 com 0 baixados.

## Causa raiz

Loop de download sem tratamento específico de 429 e log sem sanitização; idempotência não era explícita.

## Correção aplicada

- `tools/sfxmint_fetch.py`: **para o loop imediatamente no 429** e imprime resumo (baixados nesta execução, prontos X/15, faltam Y/15, reset **00:00 UTC / 21:00 BRT**); sanitiza URLs `/pay/...` e `Bearer` (`sanitizar_texto`); idempotência real só pula arquivo existente com **tamanho > 0**; `--status` local sem rede e `--quiet`.
- `tools/sfxmint_daily.ps1`: resolve `python.exe` absoluto, lê `SFXMINT_API_KEY` do escopo User (fallback processo), tarefa Windows `AetherForge-SFXMint-Daily` às **21:05 (-03:00)** com `-StartWhenAvailable` e `ExecutionTimeLimit=PT15M`; **auto-remove a tarefa ao atingir 15/15**. DryRun validado sem gastar cota; **não duplicar** no OpenCode Automations (lá já existe a verificação diária de gates às 09:00).
- Nunca repetir o 429 em outro IP/endereço; aguardar o reset.

## Regra preventiva

Na próxima vez, pare no 429 e respeite o reset (00:00 UTC / 21:00 BRT), nunca troque de IP; sanitize `/pay/...`/Bearer em qualquer log e só baixe arquivo com > 0 bytes.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[WIN-002 - No-op-first do SfxPlayer com IDs vazios e fallback legado]] · [[WIN-005 - SFXMint idempotente com DryRun e auto-remocao]] · [[Pipeline SFXMint e Manifesto]] · [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]
