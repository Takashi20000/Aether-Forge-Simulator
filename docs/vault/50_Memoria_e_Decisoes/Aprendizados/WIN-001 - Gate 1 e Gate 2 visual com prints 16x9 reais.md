---
id: WIN-001
tipo: acerto
dominio: ui
data: 2026-12-04
commit: 1dcb058
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/qa/2026-12-04-gate1-v4.md, docs/qa/2026-12-04-gate2.md, docs/qa/2026-12-04-captura-diagnostico.md, tools/capturar_studio.ps1, AGENTS.md]
tags: [qa, ui]
---

# WIN-001 - Gate 1 e Gate 2 visual com prints 16x9 reais

- **Domínio:** ui · **Data:** 2026-12-04 · **Commit de referência:** `1dcb058`
- **Versão de referência:** v263

## O que funcionou

O Gate 1 fechou **6/6 asserções** com `[TESTE OK]` (b, c, c-controle, d, e, f, g; `docs/qa/2026-12-04-gate1-v4.md`) e o Gate 2 validou modal, animação, auto-hatch, Vender Agora e aviso de extrator por bateria no cliente (`docs/qa/2026-12-04-gate2.md`). As capturas passaram a sair de `tools/capturar_studio.ps1`: escolhe a maior janela do Studio, mede a proporção e, fora de 16:9 (tolerância 3,5%), ajusta a janela, captura com `PrintWindow(PW_RENDERFULLCONTENT)` repetindo até variar a cor e restaura o tamanho — **sem exigir F11** (ex.: prints 1687×949).

## Por que deu certo

Asserções verificáveis no Output + evidência visual real do Studio + proporção medida matematicamente, em vez de confiar em tela cheia ou janela com docks.

## Quando repetir

Repita sempre que aprovar HUD, cena ou tela: valide asserções no Output, capture print 16:9 real via `capturar_studio.ps1` (ou wrapper `docs/handoffs/shot.ps1`) e confira a imagem antes de marcar pronto.

## Referência

- `docs/qa/2026-12-04-gate1-v4.md`, `docs/qa/2026-12-04-gate2.md`, `docs/qa/2026-12-04-captura-diagnostico.md`, `tools/capturar_studio.ps1`, `AGENTS.md` §6.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Checklist Pre-Publish e Smoke Test]] · [[MOC - QA e Auditorias]] · [[Status Auditoria HUD (8 Criticos e 18 Altos)]]
