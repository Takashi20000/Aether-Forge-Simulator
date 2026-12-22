---
id: template-sistema
tipo: template
dominio: gameplay
status: template
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: []
tags: [template, sistema]
---

# Template - Sistema

> Copie este arquivo para a pasta de dominio, renomeie e preencha com fatos do codigo. Nunca duplique valores: aponte o arquivo/linha.

## Frontmatter sugerido

```yaml
id: nome-do-sistema
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau]
tags: [sistema]
```

## Objetivo

- O que o sistema faz para o jogador e por que existe.

## Onde vive

- Config/dados: `src/shared/...` (linhas)
- Servidor: `src/server/...` (funcao/linha)
- Cliente/UI: `src/client/...`
- Remotes: acao em [[Contratos de Rede (Remotes)]]

## Regras e numeros reais

| Parametro | Valor | Fonte |
|---|---:|---|
| | | |

## Riscos e validacoes

- O que o servidor revalida ([[Seguranca e Anti-Exploit]]).
- Casos de borda, limites e textos de UI.

## Ligacoes

- [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]] · [[MOC - Sistemas de Gameplay]]
