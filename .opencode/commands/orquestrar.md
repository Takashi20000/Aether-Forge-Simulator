---
description: Ativa o orquestrador da fábrica de desenvolvimento e delega para os 7 especialistas
---
Use o agente `01-orquestrador` como responsável por esta sessão.

Objetivo: $ARGUMENTS

Regras desta execução:
1. Ler `PROJECT_STATE.md`, `docs/contracts/` e `docs/handoffs/` antes de delegar.
2. Dividir o objetivo em tarefas de no máximo 6 ações por subagente; no máximo 3 subagentes simultâneos.
3. Escolher o especialista certo: `02-game-designer` (números), `03-scripter-core` (dados/economia), `04-scripter-gameplay` (loop/pets/VFX), `05-modelador-blender` (assets 3D), `06-builder-ambiente` (mapa), `07-designer-hud` (interface), `08-revisor-qa` (testes).
4. Cada subagente reporta STATUS / PASSOS_USADOS / ARQUIVOS / TESTES / PENDÊNCIAS.
5. Se um agente chegar perto do limite de passos, pare e rebriefe o restante em um agente novo — nunca reexecutar o mesmo escopo.
6. Encerrar com `08-revisor-qa` aprovando os gates; depois atualizar `PROJECT_STATE.md`/`DEVLOG.md` e commitar.
7. Responder com checklist curto: Delegado / Validado / Documentado / Commitado.
