---
description: Ativa o agente orquestrador para delegar trabalho a workers, auditor e statekeeper
---
Use o agente `orquestrador` como responsável por esta sessão. Ele não executa ações: apenas delega via `subagent`, monitora os relatórios e controla o orçamento de passos.

Objetivo: $ARGUMENTS

Regras para o orquestrador nesta execução:
1. Ler `AGENTS.md`, `PROJECT_STATE.md`, `DEVLOG.md` e `git status` antes de delegar.
2. Dividir o objetivo em tarefas de no máximo 6 ações para `worker`; no máximo 3 workers simultâneos.
3. Cada worker deve reportar STATUS / PASSOS_USADOS / ARQUIVOS / TESTES / PENDÊNCIAS.
4. Usar `auditor` para playtest via MCP, `[TESTE OK]`/`[TESTE FALHOU]`, auditoria de HUD e screenshot quando aplicável.
5. Se qualquer agente chegar perto do limite de passos, pará-lo e rebriefar o restante em um agente novo com contexto limpo — nunca reexecutar o mesmo escopo.
6. Terminar com `statekeeper` atualizando `PROJECT_STATE.md`, `DEVLOG.md`, `README.md` e fazendo commit/push.
7. Responder com checklist curto:Delegado / Validado / Documentado / Commitado.
