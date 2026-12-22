---
id: ERR-011
tipo: erro
dominio: agentes
gravidade: alta
data: 2026-12-19
commit: 799c294
status: mitigado
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/auto_loop.py, tools/analisar_print.py, DEVLOG.md, PROJECT_STATE.md, docs/qa/2026-12-20-auditoria-completa-hud.md]
tags: [bug]
---

# ERR-011 - Gemini 503, 429, timeout e lote 403 billing

- **Domínio:** agentes · **Gravidade:** alta · **Status:** mitigado (fallback/cooldown; billing de lote segue limitante)
- **Data:** 2026-12-19 · **Commit de referência:** `799c294` (+ `ea0da5a`)
- **Versão de referência:** v263

## Sintoma

Testes de modelos Gemini no supervisor/visão: `gemini-3.5-flash` → **503**; `4-carbon` / `4-neon` / `pro-latest` / `3.1-pro-preview` → **429**; `3.7-flash` / `3.6-flash` → **timeout**; lotes de 3–4 chamadas de visão → **403 billing**. Funcionaram `3.5-flash-lite`, `flash-lite-latest`, `3.8-flash`, `helium` e `4-hydrogen` (`DEVLOG.md`, `PROJECT_STATE.md:827-831`).

## Causa raiz

Indisponibilidade/cota por modelo e billing/cota do projeto em chamadas paralelas; a escolha manual de modelo não tinha fallback nem cooldown por classe de erro.

## Correção aplicada

- `tools/auto_loop.py`: cadeias de fallback por faixa — leve `[gemini-3.5-flash-lite, gemini-flash-lite-latest]`; padrão `[gemini-3.8-flash, gemini-3.5-flash-lite]`; pesada `[gemini-helium, gemini-4-hydrogen, gemini-3.8-flash, gemini-3.5-flash-lite]`; cooldown **403/404 = 24 h, 503 = 5 min, 429 = 30 min**; JSON inválido sobe de faixa; `maxOutputTokens = 8192`; retry de limite curto com `--retry-limite`, `--espera-limite`, `--max-espera-limite` (`ea0da5a`).
- `tools/analisar_print.py`: fallback Gemini + `--modelo`, `maxOutputTokens = 4096`; na auditoria HUD de 20/12, **39/39** chamadas retornaram exit 0 com `gemini-3.5-flash-lite` (após limpar o proxy local — [[ERR-013 - Proxy local HTTPS_PROXY causando HTTP 403]]).
- Lotes de 3–4 chamadas de visão (Lote 3/4) ficaram bloqueados por **403 billing**; a mitigação é reduzir o lote/aguardar billing e usar fallback.

## Regra preventiva

Na próxima vez, não troque modelo a cada 503/429: use a cadeia de fallback por faixa e só rode lotes de visão após conferir billing/cota.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-010 - OpenRouter HTTP 402 por max_tokens e saldo]] · [[ERR-013 - Proxy local HTTPS_PROXY causando HTTP 403]] · [[WIN-007 - Fallback em cadeia e cooldown no auto_loop Gemini]] · [[Registro de Diretrizes e Principios]]
