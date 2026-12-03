# Contrato — RemoteEvents

> Fonte: `src/server/GameServer.luau`, `src/server/MonetizationServer.luau`, `src/client/init.client.luau`.
> Qualquer mudança aqui exige atualização deste contrato **antes** do código.

## 1. `AetherEvent` — cliente → servidor (comandos)

`OnServerEvent(jogador, acao: string, carga: any?, extra: any?)`

| `acao` | `carga` | `extra` | Validação no servidor |
|---|---|---|---|
| `Extrair` | `Instance` (BasePart do cristal) | `boolean` (crítico) | distância ≤ `AlcanceExtracao`, cristal vivo, cooldown |
| `Vender` | — | — | carga > 0, jogador vivo |
| `EvoluirGear` | — | — | tier < 5, ouro suficiente |
| `ComprarOvo` | `string` (`Pedra`/`Cristalino`/`Cosmico`) | — | ovo existe, ouro suficiente, slots livres |
| `Pet` | `{ Acao = "Equipar" \| "Melhores" \| "LimparComuns", Nome?: string }` | — | posse do pet, limite de slots |
| `Fusao` | `string` (`Nome\|Estagio`) | — | 3 unidades, estágio válido |
| `Rebirth` | — | — | nível ≥ 8, ouro ≥ 25.000 |
| `Runa` | `string` (`Magnetica`/`Sorte`/`Velocidade`) | — | gemas suficientes, não possui |
| `Codigo` | `string` | — | código existe, não resgatado |
| `Presente` | `number` (índice) | — | índice válido, tempo decorrido |
| `Missao` | `number` (índice) | — | missão completa, não resgatada |
| `Upgrade` | `string` (`Mochila`/`Velocidade`/`SlotPet`) | — | nível < 20, ouro suficiente |
| `DispararMeteoro` | — | — | (debug/evento interno) |

**Regra:** ação desconhecida ou payload de tipo errado é ignorada silenciosamente (sem erro no Output).

## 2. `AetherNotify` — servidor → cliente (estado)

`FireClient(jogador, acao: string, carga: any)`

| `acao` | `carga` | Uso |
|---|---|---|
| `Estado` | tabela de dados públicos | sincroniza HUD |
| `Aviso` | `string` | toast/notificação |
| `AbrirBancada` | `true` | abre loja de gear |
| `AbrirFusao` | `true` | abre fusão de pets |
| `AbrirRebirth` | `true` | abre altar |
| `Anuncio` | `string` | anúncio global (`FireAllClients`) |

## 3. `AetherFx` — servidor → cliente (efeitos)

`FireClient(jogador, acao: string, carga: any)`

| `acao` | `carga` |
|---|---|
| `Critico` | `{ Texto, Posicao }` |
| `FloatText` | `{ Texto, Posicao }` |
| `Evolucao` | `string` (nome do gear/rebirth) |
| `Eclosao` | `{ Nome, Raridade }` |

Efeito nunca altera estado de jogo.

## 4. `MonetizationEvent` — servidor → cliente (status de passes)

`FireClient(jogador, { Passes = { [chave]: boolean }, ... })` e `FireClient(jogador, { Compra = chave, Nome = nome })`.

## 5. `MonetizationCmd` — cliente → servidor (loja)

| `acao` | `carga` | Validação |
|---|---|---|
| `Comprar` | `string` (chave do passe) | passe existe, `GamePassId > 0` |
| `VenderAgora` | — | possui `MestreForja` |

## 6. `AetherTeste` - somente Studio (QA)

`RemoteFunction` criada apenas quando `RunService:IsStudio()`. Em produção ela nao existe: nao ha vetor de cheat publicado.

| `acao` | `carga` | Efeito |
|---|---|---|
| `seed` | tabela com `Ouro`, `Nivel`, `XP`, `Gemas`, `Fragmentos`, `Rebirths`, `GearTier`, `Upgrades`, `InventarioPets` | aplica apenas chaves conhecidas no estado vivo do chamador e sincroniza |
| `estado` | - | devolve `Ouro`, `Nivel`, `Upgrades`, `InventarioPets`, `WalkSpeed`... |

Motivo: `execute_luau` do MCP roda em VM isolada, entao `require(DataManager)` nao altera o servidor vivo. Sem esta API, T4B/T6/T7 nao sao determinísticos.

## Rate limit

Toda ação tem cooldown por jogador. Extração usa `Gear.Cooldown`; portais usam 3 s; compras usam debounce por ação. Nunca confie em `os.clock()` do cliente.

## Checklist de mudança

1. Atualizar esta tabela.
2. Atualizar `docs/contracts/DataSchema.md` se o payload persistir.
3. Adicionar teste na matriz do QA.
4. Rodar `selene`/`luau-lsp` e Play.
