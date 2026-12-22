---
id: template-bug-postmortem
tipo: template
dominio: qa
status: template
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: []
tags: [template, bug]
---

# Template - Bug Post-Mortem

> Registrar em [[Licoes Aprendidas e Bugs Resolvidos]] quando o bug for relevante para sessões futuras.

## Sintoma

- O que o jogador/operador viu; versão, dispositivo e viewport (ex.: 667x375, 16:9).
- Evidência: print em `debug_screenshots/...` (ignorado), log ou mensagem do Output.

## Causa raiz

- Arquivo/linha e por que aconteceu.
- Por que os testes/gates anteriores não pegaram.

## Correção

- O que mudou (commit) e por que e seguro.
- Teste executado (Play `MessageError = 0`, `verify.ps1`, print 16:9).

## Prevenção

- Novo gate/checklist/nota para evitar recorrencia.
- Atualizar [[Checklist Pre-Publish e Smoke Test]] se aplicável.

## Ligações

- [[MOC - QA e Auditorias]] · [[MOC - Memoria e ADRs]] · [[000 - Home Aether Forge]]
