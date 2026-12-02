# AGENTS.md — Regras Permanentes do `NOME-DO-JOGO`

Estas diretrizes são **obrigatórias para todas as sessões** do OpenCode neste repositório. Leia-as antes de escrever qualquer código.

## 1. Padrão dos scripts Luau
- Todo arquivo `.luau` deve começar com `--!strict` na **primeira linha**.
- Comente cada bloco com frases **curtas em português**, explicando o raciocínio (finalidade de aprendizado).
- Prefira `local` explícito, nomes descritivos e funções pequenas com uma única responsabilidade.

## 2. Onde salvar os arquivos
- `src/server/` — lógica autoritativa (mapeada para `ServerScriptService` pelo Rojo).
- `src/client/` — interface, input e efeitos locais (mapeada para `StarterPlayerScripts`).
- `src/shared/` — módulos, constantes e tipos usados por servidor e cliente (mapeada para `ReplicatedStorage`).

Nunca salve scripts soltos na raiz do projeto: isso quebra a sincronização com o Rojo e suja o histórico do Git.

## 3. Fluxo obrigatório ao criar/alterar uma mecânica
1. Use o MCP `Roblox_Studio` para criar/ajustar as peças 3D no `Workspace` (quando necessário).
2. Inicie um **playtest** pelo MCP.
3. Leia os logs da janela **Output** pelo MCP.
4. Corrija **qualquer erro** encontrado antes de finalizar a resposta.
5. Somente então entregue o resumo ao usuário.

## 4. Fluxo de trabalho e ferramentas
- Após alterações, revise com `git status` e `git diff` e faça commits pequenos e descritivos.
- Use os comandos personalizados em `.opencode/commands/`: `criar`, `salvar` e `py-ferramenta`.
- Scripts auxiliares em Python ficam em `tools/`; gere `requirements.txt` quando usar bibliotecas externas.
