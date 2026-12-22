---
id: codigos-promocionais
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau:337-341, src/server/GameServer.luau, src/client/Hud.luau]
tags: [sistema, gameplay]
aliases: ["Códigos Promocionais"]
---

# Códigos Promocionais

Fontes: `src/shared/GameConfig.luau:337-341`, handler `resgatarCodigo` no `GameServer.luau`, `Hud.luau` (`JanelaCodigosHub`, `codigoOk`/`codigoErro`), campo `CodigosResgatados` no save.

| Código | Recompensa | Limite |
|---|---|---|
| `FORJA2026` | 500 Ouro | 1x por conta |
| `GEMAS5` | 5 Gemas | 1x por conta |
| `LANCAMENTO` | 1.000 Ouro + 3 Gemas | 1x por conta |

- Ação de rede: `AetherEvent {acao="Codigo", carga="CODIGO"}`; servidor valida e registra em `CodigosResgatados`.
- UI: hub de códigos acessado pelo HUD (janela `CodigosHub`); feedback por `AetherNotify` (`CodigoOk`/`CodigoErro`).
- Novos códigos: adicionar em `GameConfig.luau`, atualizar esta nota, testar em Play e não inventar recompensas fora do código.

## Ligações

- [[Presentes e Tempo Jogado]] · [[Loja e Monetizacao]] · [[MOC - Sistemas de Gameplay]]
