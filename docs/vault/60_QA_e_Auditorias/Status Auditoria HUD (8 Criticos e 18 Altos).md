---
id: status-auditoria-hud
tipo: relatorio
dominio: qa
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/qa/2026-12-20-auditoria-completa-hud.md, docs/qa/2026-12-21-lote-4-admin-polimento-final.md, docs/qa/2026-12-20-lote-0-1-design-system-prompts.md, docs/qa/2026-12-21-lote-2-menus-principais.md, docs/qa/2026-12-21-lote-3-secundarios-rebirth-santuario-mobile.md]
tags: [qa, ui]
aliases: ["Status Auditoria HUD (8 Críticos e 18 Altos)"]
---

# Status Auditoria HUD (8 Críticos e 18 Altos)

Fonte: `docs/qa/2026-12-20-auditoria-completa-hud.md` (base `730bdc2`, 45 estados, 39 prints), fechamentos por lote e `docs/qa/2026-12-21-lote-4-admin-polimento-final.md`.

## 1. Panorama

| Indicador | Valor |
|---|---:|
| Críticos encontrados | 8 |
| Críticos fechados | **8/8** |
| Altos encontrados | 18 |
| Altos fechados | **17/18** |
| Padrões sistêmicos registrados | 14 |
| Residual | `Loja > Moedas` (`EM BREVE`) |

## 2. Os 8 críticos (todos fechados nos Lotes 0–4)

1. Botões de Ovo Pedra/Cristalino/Cosmico borrados (glossy) -> corrigidos nos Lotes 0–1.
2. Roleta com fundo creme/ilegivel -> Lote 2.
3. Config x Anúncio x Guia sobrepostos (18 px) -> Lotes 0–1/4.
4. Prompts invisíveis na Forja/Altar (`MaxDistance` 18) -> Lotes 0–1.
5. Prompt de Ovo oculto/ilegivel -> Lotes 0–1.
6. Overlay do Meteoro cobrindo HUD -> Lotes 0–1/2.
7. Admin apertado/ilegivel -> Lote 4 (reescrita `PAINEL ADM`).
8. Estados mobile de Diario/Pets sem área segura -> Lote 3/4.

*(Os itens acima resumem os achados do relatório; o texto completo com prints esta em `docs/qa/2026-12-20-auditoria-completa-hud.md`.)*

## 3. Altos: 17/18 fechados e 1 residual

- **Fechados:** contraste/tamanhos, bordas, alinhamentos, chips, tooltips, botões duplicados, estados vazios, etc., distribuidos entre Lotes 0–4.
- **Residual assumido:** `Loja > Moedas` exibe placeholders **EM BREVE** porque não existem Developer Products reais; não inventar IDs ([[ADR-002 - Placeholders EM BREVE em Moedas]]).
- Detalhamento por lote: [[Historico de Releases (v260-v263)]].

## 4. Lotes e commits

| Lote | Data | Base -> Commit | Escopo |
|---|---|---|---|
| 0–1 | 20/12 | base `3ceaee0` -> `fd40c6b` | design system, ovos, pilha de topo, prompts, Meteoro |
| 2 | 21/12 | `fd40c6b` -> `d092da9` | Roleta, Pets/Fusao, Loja, Diário |
| 3 | 21/12 | `d092da9` -> `c0f4ade` | menus secundários, Rebirth, Santuário, safe zones mobile |
| 4 | 21/12 | `c0f4ade` -> `31a1b7b` | Admin (`PAINEL ADM`), i18n, polimento final -> **v263 publicada** |

## Ligações

- [[MOC - QA e Auditorias]] · [[Checklist Pre-Publish e Smoke Test]] · [[docs/qa/2026-12-20-auditoria-completa-hud|Auditoria completa]]
