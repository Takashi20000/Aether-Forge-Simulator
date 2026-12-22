---
id: ERR-010
tipo: erro
dominio: agentes
gravidade: alta
data: 2026-12-19
commit: 799c294
status: mitigado
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/auto_loop.py, tools/analisar_print.py, DEVLOG.md, PROJECT_STATE.md]
tags: [bug]
---

# ERR-010 - OpenRouter HTTP 402 por max_tokens e saldo

- **Domínio:** agentes · **Gravidade:** alta · **Status:** mitigado (fallback Gemini; OpenRouter segue bloqueado por saldo)
- **Data:** 2026-12-19 · **Commit de referência:** `799c294`
- **Versão de referência:** v263

## Sintoma

Chamadas do supervisor/`auto_loop.py` ao **OpenRouter** retornavam **HTTP 402 (Payment Required)** em todos os slugs testados, mesmo com 2 contas autenticadas; o pedido usava `max_tokens = 65536` e o saldo disponível (5333..16000) não cobria esse teto; `OPENROUTER_API_KEY` estava ausente no ambiente do processo. Registro em `DEVLOG.md` (19/12, "19/12 infra auto_loop") e `PROJECT_STATE.md:827-831`.

## Causa raiz

`max_tokens` alto criava uma exigência de saldo maior do que o disponível nas contas + a chave não estava exportada no ambiente em que o loop rodou.

## Correção aplicada

- `tools/auto_loop.py` passou a priorizar a cadeia **Gemini** com fallback por faixa (leve/padrão/pesada), cooldown por tipo de erro e `maxOutputTokens = 8192`; `tools/analisar_print.py` usa `maxOutputTokens = 4096` e fallback Gemini.
- OpenRouter foi classificado como bloqueio por saldo (não insistir em 402); `--dry-run`/mock permitem testar o loop sem rede.
- Pedido de provedor alternativo fica registrado como pendente de chave/saldo válidos.

## Regra preventiva

Na próxima vez, dimensione `max_tokens` ao saldo e valide a chave antes do lote; em 402/403/429/503, deixe a cadeia de fallback e o cooldown agirem.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-011 - Gemini 503 429 timeout e lote 403 billing]] · [[WIN-007 - Fallback em cadeia e cooldown no auto_loop Gemini]] · [[Registro de Diretrizes e Principios]]
