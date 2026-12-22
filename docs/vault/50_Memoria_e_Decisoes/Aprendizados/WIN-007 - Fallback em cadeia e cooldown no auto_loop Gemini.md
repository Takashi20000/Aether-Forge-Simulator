---
id: WIN-007
tipo: acerto
dominio: agentes
data: 2026-12-19
commit: 799c294
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/auto_loop.py, tools/analisar_print.py, DEVLOG.md, PROJECT_STATE.md, docs/qa/2026-12-20-auditoria-completa-hud.md]
tags: [decisao]
---

# WIN-007 - Fallback em cadeia e cooldown no auto_loop Gemini

- **Domínio:** agentes · **Data:** 2026-12-19 · **Commit de referência:** `799c294` (+ `ea0da5a`)
- **Versão de referência:** v263

## O que funcionou

`tools/auto_loop.py` passou a usar cadeias de fallback por faixa: leve `[gemini-3.5-flash-lite, gemini-flash-lite-latest]`, padrão `[gemini-3.8-flash, gemini-3.5-flash-lite]`, pesada `[gemini-helium, gemini-4-hydrogen, gemini-3.8-flash, gemini-3.5-flash-lite]`, com `maxOutputTokens = 8192`, JSON inválido subindo de faixa e cooldown por classe de erro (**403/404 = 24 h, 503 = 5 min, 429 = 30 min**). `ea0da5a` adicionou retry com espera curta (`--retry-limite`, `--espera-limite`, `--max-espera-limite`). `tools/analisar_print.py` ganhou fallback Gemini e `maxOutputTokens = 4096`; após limpar o proxy local, a auditoria HUD fechou **39/39** chamadas com `gemini-3.5-flash-lite` (exit 0).

## Por que deu certo

Em vez de trocar modelo manualmente a cada 402/403/429/503, a cadeia + cooldown migra sozinha e registra o bloqueio; o limite de tokens ficou compatível com o saldo e os lotes de visão só rodaram com cota/billing conferidos.

## Quando repetir

Repita ao integrar LLM/visão: cadeia por faixa, cooldown por tipo de erro e limite de tokens compatível, deixando o fallback agir.

## Referência

- `tools/auto_loop.py`, `tools/analisar_print.py`, `DEVLOG.md` (19–20/12), [[ERR-010 - OpenRouter HTTP 402 por max_tokens e saldo]], [[ERR-011 - Gemini 503 429 timeout e lote 403 billing]], [[ERR-013 - Proxy local HTTPS_PROXY causando HTTP 403]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Registro de Diretrizes e Principios]] · [[MOC - QA e Auditorias]] · [[Status Auditoria HUD (8 Criticos e 18 Altos)]]
