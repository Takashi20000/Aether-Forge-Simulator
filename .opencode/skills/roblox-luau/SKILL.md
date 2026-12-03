---
name: Roblox Luau (Rojo)
description: Padrões de Luau strict, layout Rojo, requires, gates e armadilhas conhecidas do Aether Forge
---

# Roblox Luau + Rojo

Use este skill antes de escrever ou revisar qualquer `.luau` no repositório.

## Estrutura e mapeamento

```text
src/shared/  → ReplicatedStorage.Shared   (módulos puros, config, tipos, math)
src/server/  → ServerScriptService.Server (lógica autoritativa)
src/client/  → StarterPlayerScripts.Client (UI, input, VFX)
```

- `init.server.luau` e `init.client.luau` transformam a pasta em um `Script` e **anexam os irmãos como filhos**.
- Por isso, dentro do entrypoint, o require correto é `require(script.GameServer)` / `require(script.Hud)` — **nunca** `script.Parent.GameServer`.
- Fora do entrypoint (módulos normais), use `script.Parent` normalmente.
- Nunca crie script solto na raiz do projeto: quebra o sync do Rojo.

## Regras de código

1. `--!strict` na primeira linha de todo `.luau`.
2. Comentários curtos em português, explicando o porquê.
3. `local` explícito, nomes descritivos, funções pequenas com uma responsabilidade.
4. Tipos exportados quando o módulo é compartilhado: `export type Dados = { ... }`.
5. Prefira `if/then/else` expression do Luau quando couber em uma linha.
6. Não use `wait()`; use `task.wait()`. Não use `spawn()`; use `task.spawn()`/`task.defer()`.
7. `Instance.new` sempre com `Parent` definido por último (performance).

## Autoridade do servidor

- O cliente **pede**; o servidor **valida** tipo, faixa, distância, cooldown, saldo e posse.
- Nunca confie em `Ouro`, `XP`, `GearTier`, chances de ovo ou nomes de pet vindos do cliente.
- Rate limit por jogador e por ação (token bucket) em toda RemoteEvent.
- Efeito visual nunca altera estado.

## Fonte da verdade

- O código gera o mundo. `WorldBuilder` destrói `AetherForge` e reconstrói no boot.
- Nunca dependa de peças editadas à mão no Studio: o próximo Play apaga.
- `GameServer` precisa terminar com `return true`; sem isso o Studio falha com `Module code did not return exactly one value`.

## Gates (rodar antes de reportar)

```powershell
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json src/
selene src/
stylua --check src/
rojo build default.project.json -o build.rbxlx
```

Aceite: `selene` 0 erros / 0 warnings, `stylua --check` sem diff, `luau-lsp` 0 erros, build OK.

## Erros recorrentes e correção

| Sintoma | Causa provável | Correção |
|---|---|---|
| `Module code did not return exactly one value` | módulo sem `return` | adicione `return true`/`return Modulo` |
| `Attempt to index nil` no entrypoint | require com `script.Parent` | use `script.Modulo` |
| Prompt não dispara em cristal | cristal é `Model`, não `BasePart` | resolva com `parteDoCristal()` |
| Peça duplicada no mapa | build não idempotente | destruir folder antes de gerar |
| HUD desloca no mobile | falta `UIScale`/safe area | ver skill `roblox-ui` |
