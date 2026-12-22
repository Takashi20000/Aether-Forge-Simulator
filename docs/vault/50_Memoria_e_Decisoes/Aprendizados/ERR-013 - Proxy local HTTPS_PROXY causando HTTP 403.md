---
id: ERR-013
tipo: erro
dominio: agentes
gravidade: media
data: 2026-12-20
commit: 3ceaee0
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/analisar_print.py, docs/qa/2026-12-20-auditoria-completa-hud.md, DEVLOG.md]
tags: [bug]
---

# ERR-013 - Proxy local HTTPS_PROXY causando HTTP 403

- **Domínio:** agentes · **Gravidade:** media · **Status:** resolvido
- **Data:** 2026-12-20 · **Commit de referência:** `3ceaee0`
- **Versão de referência:** v263

## Sintoma

As chamadas de visão do `tools/analisar_print.py` para o Gemini retornavam **HTTP 403** enquanto a variável `HTTPS_PROXY=127.0.0.1:18120` (proxy local do ambiente) estava presente. Removendo a variável, a auditoria HUD de 20/12 rodou **39/39** chamadas com exit 0 (`docs/qa/2026-12-20-auditoria-completa-hud.md`).

## Causa raiz

O proxy local no ambiente do processo interceptava/encaminhava as requisições assinadas, gerando 403; o erro parecia de chave/billing, mas era de transporte.

## Correção aplicada

- Removida a variável `HTTPS_PROXY` do processo antes das chamadas (ambiente limpo); o diagnóstico passou a tratar 403 de proxy separado de 403 de billing/modelo.
- Registrado no relatório de auditoria, em [[ERR-011 - Gemini 503 429 timeout e lote 403 billing]] e nas regras de tooling.

## Regra preventiva

Na próxima vez, limpe `HTTPS_PROXY`/`HTTP_PROXY` antes de chamar APIs e diferencie 403 de proxy de 403 de billing.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-011 - Gemini 503 429 timeout e lote 403 billing]] · [[WIN-009 - Auditoria HUD de 45 estados e 39 prints com visao]] · [[MOC - QA e Auditorias]]
