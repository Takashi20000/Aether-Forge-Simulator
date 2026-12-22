# Guia rápido: automações (`/automation`)

> **Versão:** 1.1 · **Atualizado em:** 2026-12-22 · **Escopo:** automações do OpenCode (`/automation`) neste projeto.
> Automações do Windows Task Scheduler ficam fora do `/automation` (ex.: `AetherForge-SFXMint-Daily`, 21:05 BRT); nunca duplicar a mesma tarefa nos dois lugares.

O `/automation` permite pedir ao agente que crie e gerencie tarefas recorrentes ou agendadas para este projeto — sem precisar abrir um terminal toda vez. Basta descrever em português o que deve rodar e quando.

## Em uma frase

> "Crie uma automação que roda `tools/ci/verify.ps1` todos os dias às 9h."

O agente usa as ferramentas de automação e devolve o nome, o horário e a próxima execução.

## O que dá para pedir

- **Listar:** "Quais automações deste projeto existem?"
- **Criar:** "Crie uma automação que me avise toda sexta às 17h para revisar o `PROJECT_STATE.md`."
- **Alterar:** "Mude a verificação diária para rodar às 8h30."
- **Pausar / retomar:** "Pause a verificação diária." / "Retome a verificação diária."
- **Excluir:** "Exclua a automação de verificação diária."

## Quando roda (gatilhos)

| Gatilho | Exemplo de pedido | Observação |
|---|---|---|
| `at` | "Daqui a 20 minutos" ou "amanhã às 9h" | Roda uma vez só. |
| `every` | "A cada 2 horas" | Intervalo fixo a partir da criação. |
| `cron` | "Todo dia às 9h" (`0 9 * * *`) | Aceita fuso horário (padrão: `America/Sao_Paulo`). |
| `event` | Evento enviado por um servidor MCP conectado | Só funciona se o servidor suportar push. |

Exemplos de cron: `*/30 * * * *` (a cada 30 min), `0 9 * * 1-5` (dias úteis às 9h), `0 17 * * 5` (sextas às 17h).

## O que faz (ações)

- **`prompt`** — envia uma mensagem a uma sessão ou subagente. Ex.: "Toda manhã, revise `PROJECT_STATE.md` e aponte a próxima prioridade." Pode ir para um subagente (ex.: `08-revisor-qa`).
- **`shell`** — executa um comando fixo, sem modelo. Ex.: `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1`.
- **`code`** — roda um script JavaScript no Code Mode, com estado JSON entre execuções e envio opcional de mensagem. Use para lógica condicional ("pare depois de 3 checagens").

Extras opcionais: `timeout` (limite de duração para `shell`/`code`) e `expires` (data/hora em que a automação para sozinha).

## Automação já ativa neste projeto

| Nome | Gatilho | Ação | Status |
|---|---|---|---|
| Verificação diária de gates (`verify.ps1`) | Todo dia às 09:00 (`0 9 * * *`, America/Sao_Paulo) | `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` | ativa |

Próxima execução: 2026-12-23 às 09:00. Para mudar o horário, basta pedir "mude a verificação diária para as 10h".

## Receitas úteis

- **Lembrete de handoff:** "Toda sexta às 16h, crie uma automação que envie um prompt para revisar `PROJECT_STATE.md` e o `DEVLOG.md`."
- **Checagem de build:** "A cada 6 horas, rode `rojo build -o build.rbxl` e registre o resultado."
- **Revisão de QA:** "Segunda-feira às 8h, peça ao subagente `08-revisor-qa` para rodar os gates e imprimir `[TESTE OK]` ou `[TESTE FALHOU]`."
- **Cobrança pós-prazo:** "Em 3 dias, me lembre de publicar o place."

## Boas práticas

1. **Diga o horário e o fuso** se não quiser o padrão do servidor.
2. **Prefira `shell` para comandos fixos** (mais barato e determinístico) e `prompt` quando precisar de análise.
3. **Use `expires`** em lembretes temporários para não deixar lixo agendado.
4. **Revise o que foi criado:** depois de criar, peça a lista para confirmar nome, gatilho e próxima execução.
5. **Não crie automações com efeitos destrutivos** (publish, deploy, exclusão) sem revisão humana — prefira um prompt que apenas avise.

## Limites e cuidados

- Automações pertencem a este projeto; `list` mostra só as deste workspace.
- `shell` e `code` rodam sem modelo e têm o `timeout` interrompido ao estourar (não vão para segundo plano).
- Ações `code` só podem chamar ferramentas autorizadas no momento da criação.
- Automações com gatilho `at` perdido rodam uma vez ao retomar; timers repetitivos voltam no próximo slot.
- Excluir é permanente; se só quiser pausar, use `pause`.

## Problema comum

**Não sei o que está agendado.** Peça: "Liste as automações deste projeto com nome, gatilho, status e próxima execução." A resposta traz id, status e `nextDueAt` de cada uma.
