---
id: template-lote-qa
tipo: template
dominio: qa
status: template
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: []
tags: [template, qa]
---

# Template - Lote QA

> Modelo dos relatórios de lote em `docs/qa/` (ex.: `2026-12-21-lote-4-admin-polimento-final.md`).

## Cabecalho

- **Data:** | **Lote:** | **Base (commit):** | **Versão alvo:** v263
- **Escopo:** telas/sistemas tocados.

## Evidências

- Prints 16:9 em `debug_screenshots/...` (caminhos e nomes).
- Play via MCP: `MessageError = 0` (avisos esperados anotados).
- `tools/ci/verify.ps1` (5/5) e `tools/verificar_handoff.ps1` (`HANDOFF OK`).

## Matriz

| Tela/Estado | 667x375 | 844x390 | 1280x720 | Resultado |
|---|---|---|---|---|
| | | | | |

## Achados

- Críticos fechados: X/Y
- Altos fechados: X/Y
- Residuais assumidos (com link para ADR/nota)

## Veredito

- [ ] Aprovado para publicar (somente com aprovação explícita)
- [ ] Precisa de nova rodada

## Ligações

- [[MOC - QA e Auditorias]] · [[Status Auditoria HUD (8 Criticos e 18 Altos)]] · [[Checklist Pre-Publish e Smoke Test]]
