---
name: Visão Geral do Projeto
description: Entrega um resumo completo do Aether Forge — visão geral, estado atual, últimas alterações, bugs corrigidos e próximos passos
---

# Visão Geral do Projeto

Use este skill quando o usuário pedir "visão geral", "resumo do projeto", "onde estamos", "o que mudou" ou "o que falta".

## Objetivo

Produzir um panorama **fiel e verificável** do Aether Forge Simulator, sem inventar nada. Se um dado não estiver nos arquivos, escreva `não registrado`.

## Coleta (nesta ordem)

1. `PROJECT_STATE.md` — estado, pendências e backlog.
2. `DEVLOG.md` — últimas entregas e bugs corrigidos (leia as ~120 linhas finais).
3. `PLANO_MELHORIAS.md` — fases A–F e erros encontrados.
4. `docs/ARCHITECTURE.md` — arquitetura atual e alvo.
5. `docs/ROADMAP.md` — sprints, gates e riscos.
6. `docs/contracts/*.md` — regras de RemoteEvents, dados, assets, loop e MCP.
7. `docs/qa/*.md` — matriz de testes, baseline de tipos e laudos.
8. `git log -n 10 --oneline` e `git status --short`.
9. Contagem rápida de `src/**/*.luau` e tamanho dos arquivos maiores.

Opcional: `powershell -ExecutionPolicy Bypass -File tools/overview.ps1` coleta Git, arquivos e gates em um bloco só.

## Formato da resposta

```markdown
# Aether Forge — Visão Geral (<data>)

## 1. O que é o jogo
<2–3 frases: gênero, fantasia, loop>

## 2. Stack e arquitetura
<Rojo + Luau, mapa procedural, remotes, onde vive cada coisa>

## 3. Estado atual
| Sistema | Status | Observação |
|---|---|---|
| ... | OK / parcial / pendente | ... |

## 4. Últimas alterações
- `<hash>` <mensagem> (<data>)
- Working tree: <limpa | N arquivos>

## 5. Bugs corrigidos recentemente
- <bug> → <correção> (fonte: DEVLOG/PLANO)

## 6. Qualidade e gates
| Gate | Resultado |
|---|---|
| selene | ... |
| stylua | ... |
| luau-lsp | ... |
| rojo build | ... |
| Play/Output | ... |

## 7. Próximos passos
1. <P0> ...
2. <P1> ...

## 8. Riscos e bloqueios
- <risco> → <mitigação>
```

## Regras

- Máximo ~60 linhas; é um panorama, não um despejo de arquivos.
- Sempre cite a fonte de um número (arquivo ou commit).
- Não repita o conteúdo inteiro dos contratos; resuma o que importa para o estado atual.
- Se o working tree estiver sujo, diga exatamente o que está sem commit.
- Se um gate estiver vermelho, diga o número e o arquivo, não "tudo ok".
- Não execute Playtest só para o resumo; use o último laudo do QA.
