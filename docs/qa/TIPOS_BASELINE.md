# Baseline de erros de tipo (luau-lsp)

- **Data:** 2026-12-03
- **Comando:** `luau-lsp analyze --sourcemap=sourcemap.json --definitions=tools/ci/globalTypes.d.luau src/`
- **Total:** 45 erros em 3 arquivos.

| Arquivo | Erros | Causa dominante |
|---|---:|---|
| `src/client/Hud.luau` | 21 | campos customizados em `Frame` (`Hud.Ouro`, `Hud.Lista`, ...) e `Instance` sem tipo |
| `src/server/GameServer.luau` | 16 | tabelas dinâmicas e `Instance?` sem narrowing |
| `src/shared/Economy.luau` | 8 | `Economy.Pet` pode retornar `nil`; tabela de config sem tipo |

## Regra do gate

Até a Sprint 1, o gate aceita **≤ 45** erros (`verify.ps1 -MaxTypeErrors 45`).
A Sprint 1 (`03-scripter-core`) deve zerar o baseline:

1. Tipar os módulos de config (`shared/types`).
2. Trocar campos soltos em `Frame` por tabelas tipadas ou atributos.
3. Narrowing explícito de `Instance?` antes de indexar.
4. `Economy.Pet` retornar `Pet?` e tratar `nil` nos chamadores.

Quando o total chegar a 0, mudar o default para `0` no `verify.ps1` e no CI.

## Por que não corrigir agora

O bootstrap não deve reescrever lógica de jogo. O baseline existe para impedir regressão enquanto a migração não começa.
