# NOME-DO-JOGO

Projeto Roblox limpo em **Luau (`--!strict`)**, com pipeline **Rojo** e automação via **OpenCode MCP**.

## Visão geral

Este repositório é o ponto de partida de um novo jogo. A infraestrutura foi preparada para manter o código
sincronizado com o Roblox Studio pelo Rojo e as regras de trabalho aplicadas automaticamente pelo OpenCode.
Nenhuma mecânica de testes anteriores foi trazida para cá.

## Estrutura Rojo

```
default.project.json
├── ReplicatedStorage.Shared  ← src/shared/   (módulos e configurações)
├── ServerScriptService.Server ← src/server/  (lógica autoritativa)
├── StarterPlayerScripts.Client ← src/client/ (interface e input)
└── Workspace                 (baseplate e cenário)
```

Arquivos iniciais:

| Arquivo | Função |
|---|---|
| `src/shared/GameConfig.luau` | Configurações gerais e valores padrão do jogo |
| `src/server/init.server.luau` | Ponto de entrada do servidor |
| `src/client/init.client.luau` | Ponto de entrada do cliente |
| `tools/.gitkeep` | Pasta reservada para ferramentas em Python |
| `AGENTS.md` | Regras permanentes para todas as sessões do OpenCode |
| `DEVLOG.md` | Registro das próximas entregas |

## Fluxo de desenvolvimento

1. No terminal do projeto, execute `rojo serve`.
2. No plugin do Rojo dentro do Roblox Studio, clique em **Connect**.
3. No OpenCode, use `/criar <funcionalidade>` para implementar, montar objetos 3D via MCP,
   rodar o playtest, ler o Output e corrigir erros antes de finalizar.
4. Use `/salvar "<mensagem>"` para atualizar o README, fazer commit e push.
5. Use `/py-ferramenta <objetivo>` para criar scripts auxiliares em `tools/`.

## Regras de código

Todas as sessões seguem o `AGENTS.md`:

- `--!strict` na primeira linha de todo arquivo Luau.
- Comentários curtos em português explicando o raciocínio.
- Código sempre em `src/server`, `src/client` ou `src/shared`.
- Toda mecânica nova passa por playtest via MCP e leitura do Output.

## Git

Branch principal: `main`. Commits devem ser pequenos e descritivos; o histórico de entregas fica no `DEVLOG.md`.
