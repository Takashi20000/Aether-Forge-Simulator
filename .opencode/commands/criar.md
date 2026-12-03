---
description: Cria uma mecânica delegando para a equipe e validando com o QA
---
Crie a seguinte funcionalidade no jogo: $ARGUMENTS.

Siga o fluxo da fábrica:
1. Se a mudança envolve números, comece com `02-game-designer`.
2. Delegue a implementação ao especialista responsável (`03-scripter-core`, `04-scripter-gameplay`, `06-builder-ambiente` ou `07-designer-hud`).
3. Peça ao `08-revisor-qa` para rodar os gates, o Playtest e a auditoria de HUD.
4. Corrija o que o QA reprovar (com um novo briefing, não reabrindo o mesmo escopo).
5. Atualize `PROJECT_STATE.md`/`DEVLOG.md` e entregue um resumo curto do que foi feito, dos testes e dos conceitos de programação usados.
