---
id: ERR-017
tipo: erro
dominio: ui
gravidade: alta
data: 2026-12-21
commit: 31a1b7b
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/client/Hud.luau, src/client/UiTheme.luau, src/client/gameplay/AdminPanel.luau, src/client/ui/DiarioPanel.luau, src/client/ui/SantuarioEterPanel.luau, tools/qa/auditar_hud.luau, docs/qa/2026-12-21-lote-2-menus-principais.md, docs/qa/2026-12-21-lote-3-secundarios-rebirth-santuario-mobile.md, docs/qa/2026-12-21-lote-4-admin-polimento-final.md]
tags: [bug, ui, qa]
---

# ERR-017 - Safe zones mobile, piso 12 px e contraste nos Lotes 2–4

- **Domínio:** ui · **Gravidade:** alta · **Status:** resolvido (Lotes 2–4; 1 residual)
- **Data:** 2026-12-21 · **Commit de referência:** `31a1b7b` (Lotes 2 `d092da9`, 3 `c0f4ade`, 4 `31a1b7b`; base `fd40c6b`)
- **Versão de referência:** v263

## Sintoma

Após o Lote 0–1, a auditoria ainda apontava: textos truncados/contraste fraco, fontes abaixo de 12 px em prompts/status, telas mobile sem área segura (Diário/Pets), `PAINEL ADM` apertado/ilegível, `LIGADO/DESLIGADO` no Admin, `Poção de Sorte +50%` sem padrão de tempo e `Loja > Moedas` com preços em `R$`. Safe zones de 667×375, 844×390 e 1280×720 não eram respeitadas em conjunto com a PlayerList nativa e a hotbar.

## Causa raiz

Layouts sem reserva matemática para a PlayerList (~220 px à direita, topo 160 px) e para a faixa da hotbar (`|centroX − W/2| < 340`, `Y + altura > H − 90`); textos herdados sem piso tipográfico nem i18n/acentuação; preço de pacote sem tipo/Robux explícito ([[ERR-015 - R$ ambiguo e teto 39.999 descolado do Rebirth]]).

## Correção aplicada

- **Lote 2** (`fd40c6b` → `d092da9`): Roleta reescrita (tema escuro/roxo, roda 400×400 com 8 fatias e emblemas reais), Pets/Fusão com `ViewportFrame` reais e estrelas limpas, Loja com estados únicos, Diário/Coleção com 5 marcos 182×84 e grade 4×3; textos branco puro + 1 contorno.
- **Lote 3** (`d092da9` → `c0f4ade`): menus secundários, Rebirth, Santuário/Meteoro com timer vivo; margens mobile em px físicos (`162/escalaGui` na zona de pulo 150 + 12), `BarraTopo` fora da PlayerList, `Lateral` abaixo de `BtAdmin`, `Mult` em 2 linhas; tabela matemática para 844×390/667×375/1280×720.
- **Lote 4** (`c0f4ade` → `31a1b7b`): `PAINEL ADM` 24 px, linhas 48 px/14 px, abas horizontais e acentos completos mantendo chaves ASCII; piso de 12 px em prompts/emblema/XP/status; `Ativado/Desativado` e `Poção Sorte +50% (15min)` (micro-ajustes `7297ab8`); scrollbars e popup de alerta sob a pilha de topo.
- **Resultado:** **8/8 críticos** e **17/18 altos** fechados; residual assumido `Loja > Moedas` em `EM BREVE` ([[ADR-002 - Placeholders EM BREVE em Moedas]]), precificado em Robux e recalibrado em `bd70b37` ([[ADR-012 - Moeda Premium Robux e Escala por Rebirth]]). Evidência: `tools/qa/auditar_hud.luau`, relatórios dos Lotes 2–4 e `MessageError = 0` no Play (2 avisos esperados de DataStore).

## Regra preventiva

Na próxima vez, meça a colisão da HUD com `tools/qa/auditar_hud.luau` nas 3 resoluções (667×375, 844×390, 1280×720) e mantenha o piso de 12 px e o contraste conferidos em print 16:9 antes de aprovar.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Status Auditoria HUD (8 Criticos e 18 Altos)]] · [[Safe Zones Mobile e Desktop]] · [[Design System (UiTheme e Icones)]] · [[Painel ADM]] · [[Checklist Pre-Publish e Smoke Test]]
