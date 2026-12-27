# Contrato — RemoteEvents

> Fonte: `src/server/GameServer.luau`, `src/server/MonetizationServer.luau`, `src/client/init.client.luau`.
> Qualquer mudança aqui exige atualização deste contrato **antes** do código.

## 1. `AetherEvent` — cliente → servidor (comandos)

`OnServerEvent(jogador, acao: string, carga: any?, extra: any?)`

| `acao` | `carga` | `extra` | Validação no servidor |
|---|---|---|---|
| `Extrair` | `Instance` (BasePart do cristal) | `boolean` (crítico) | distância ≤ `AlcanceExtracao`, cristal vivo, cooldown ≥ 0,55 s, **Extrator na mão** (`Tool` com `AetherTool` e `Tier == GearTier`) e tier ≥ `RequiredTier`; sem a Tool o golpe é rejeitado e o cliente recebe `AetherFx "Alerta"` (`Motivo = "SemExtrator"`) |
| `Vender` | — | — | carga > 0, jogador vivo |
| `EvoluirGear` | — | — | tier < 5, **nível e ouro** do próximo tier |
| `ComprarOvo` | `string` (`Pedra`/`Cristalino`/`Cosmico`) **ou** `{ Ovo = string, Count = 1 \| 3 }` | — | ovo existe; cooldown **2,4 s** (1x) / **3,0 s** (3x) por jogador; `Count = 3` exige Game Pass `TriploOvoAuto`, ouro ×3 e **3 vagas livres** |
| `Pet` | `{ Acao = "Equipar" \| "Melhores" \| "Limpar" \| "LimparComuns" \| "DesequiparTodos" \| "ExcluirSelecionados", Id?: string, Nome?: string, Nomes?: { string } }` | — | posse do pet, limite de slots; `Equipar` aceita **`Id` (UUID)** e, por compatibilidade, `Nome` (chave); `Nomes` é lido como chave legada |
| `Fusao` | `string` (`Nome\|Estagio`) | — | 3 unidades, estágio válido |
| `Rebirth` | — | — | `RebirthService.PodeExecutar`: `Nivel >= Config.Rebirth.Nivel + rebirths * NivelPorRebirth` (`10 + rebirths*5`) e `Ouro >= Economy.RequisitosRebirth(rebirths).Ouro` (Híbrido: `10.000 * 3,0^n` até n=10; `1,8^(n-10)` depois) |
| `Runa` | `string` (`Sorte`/`Velocidade`) | — | gemas suficientes, não possui (a `Magnetica` foi removida) |
| `Codigo` | `string` | — | código existe, não resgatado |
| `Presente` | `number` (índice) | — | índice válido, tempo decorrido |
| `Missao` | `number` (índice) | — | **legado**; o cliente novo usa `ResgatarMissao` |
| `ResgatarMissao` | `string` (`id` da missão) | — | missão existe, capítulo liberado, progresso ≥ meta, ainda não resgatada; paga 5 Gemas (ou a poção da diária) |
| `VIPComprado` | — | — | revalida `UserOwnsGamePassAsync` do `ImperadorVIP` e atualiza `HasVIP` |
| `AdminComando` | `string` (comando) | `table` (args) | **`AdminService.PodeAdmin(jogador)` em toda chamada**; comandos validados no servidor |
| `Upgrade` | `string` (`Mochila`/`Velocidade`/`SlotPet`) | — | nível < 20, ouro suficiente |
| `DispararMeteoro` | — | — | (debug/evento interno) |
| `BuyBoostPotion` | `string` (`dano_15`…`vel_30`) | — | id válido, gemas ≥ preço; desconta e soma 1 frasco |
| `ActivateBoostPotion` | `string` (id) | — | 1 frasco no inventário; tier ≥ ativo (senão bloqueia sem consumir) |

**Regra:** ação desconhecida ou payload de tipo errado é ignorada silenciosamente (sem erro no Output).

## 2. `AetherNotify` — servidor → cliente (estado)

`FireClient(jogador, acao: string, carga: any)`

| `acao` | `carga` | Uso |
|---|---|---|
| `Estado` | tabela de dados públicos | sincroniza HUD |
| `Aviso` | `string` | toast/notificação |
| `AbrirBancada` | `true` | abre a janela de Gear (Bancada física) |
| `AbrirFusao` | `true` | abre a janela de Fusão (máquina física) |
| `AbrirRebirth` | `true` | abre a janela de Rebirth (altar físico) |
| `AbrirOvo` | `string` (`Pedra`/`Cristalino`/`Cosmico`) | abre o modal do ovo (`EggHatchController`); a abertura real vem de `ComprarOvo` |
| `Missoes` | tabela `QuestService.Estado` | progresso dos capítulos + diárias; reenviado a cada mudança |
| `Zonas` | `{ [1]=true, [2]=bool, [3]=bool }` | áreas permanentemente liberadas; o cliente oculta os requisitos |
| `VIPComprar` | `true` | jogador sem `ImperadorVIP` tocou na barreira; o cliente abre o prompt do passe |
| `VIPAtivo` | `boolean` | `HasVIP` replicado para o cliente |
| `AdminEstado` | `{ EhAdmin, EhOP, Whitelist }` | só enviado a quem está na whitelist; jogador comum nunca recebe |
| `AdminResultado` | `{ ok: boolean, mensagem: string }` | resposta de um comando de admin |
| `Anuncio` | `string` | anúncio global (`FireAllClients`) |

Payload de `Estado` (campos consumidos pelo cliente):

| Campo | Tipo | Uso |
|---|---|---|
| `Ouro`, `Fragmentos`, `Gemas`, `Nivel`, `XP`, `XpNecessario`, `Patente` | `number`/`string` | topo do HUD |
| `GearTier`, `GearNome` | `number`/`string` | janela de Gear |
| `Rebirths`, `Runas`, `Upgrades` | `number`/`table` | estado de progressão |
| `VipProntoEm` | `number` (timestamp Unix) | contagem do Baú VIP (`LastVipChestClaim + 10800`) |
| `Pets` | `{ [InstanceId]: { Nome, Estagio } }` | inventário por instância (fonte da verdade) |
| `PetsEquipados` | `{string}` | **ids** de `Pets`, na ordem dos slots |
| `InventarioPets` | `{[string]: number}` | **derivado** (chave `Nome\|Estagio` → quantidade); compatibilidade do HUD |
| `Slots`, `Capacidade` | `number` | limites de pets e de fragmentos |
| `Missoes`, `GiftsColetados`, `CodigosResgatados` | `table` | menus; `Missoes` segue `QuestService.Estado` (capítulos + diárias) |
| `Zonas` | `{ [1]=true, [2]=bool, [3]=bool }` | áreas permanentemente liberadas |
| `VIP` | `boolean` | atalho de `HasVIP` para o HUD |
| `TempoSessao` | `number` | segundos desde o login; cronômetro dos presentes |
| `MultOuro`, `MultXp`, `Combo`, `EmMemoria` | `number`/`boolean` | indicadores |

## 3. `AetherFx` — servidor → cliente (efeitos)

`FireClient(jogador, acao: string, carga: any)`

| `acao` | `carga` |
|---|---|
| `Critico` | `{ Texto, Posicao }` |
| `FloatText` | `{ Texto, Posicao }` |
| `Evolucao` | `string` (nome do gear/rebirth) |
| `Eclosao` | `{ Nome, Raridade }` |
| `EterBuff` | `{ Duracao, Multiplicador }` — badge do Cristal de Éter Instável |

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
| `seed` | tabela com `Ouro`, `Nivel`, `XP`, `Gemas`, `Fragmentos`, `Rebirths`, `GearTier`, `Upgrades`, `InventarioPets` | aplica apenas chaves conhecidas no estado vivo do chamador e sincroniza; **`GearTier` também reconstrói a Tool** |
| `estado` | - | devolve `Ouro`, `Nivel`, `XP`, `Gemas`, `Fragmentos`, `Rebirths`, `GearTier`, `Upgrades`, `InventarioPets`, `PetsEquipados`, `Runas`, `VipProntoEm`, `TempoSessao`, `WalkSpeed` |
| `pet` | `{ Acao, Nome?, Nomes? }` | chama o **mesmo** `acaoPet` do cliente e devolve `#PetsEquipados` |
| `irPara` | `{ X, Y?, Z }` | move o `HumanoidRootPart` do chamador, devolve `boolean` |
| `extrair` | - | extrai o cristal a ≤30 studs e devolve `{ Vida, HP, MaxHP, Escala, Raridade, RequiredTier, Nome, Zona }` ou `nil` |
| `cristais` | - | devolve 5 cristais por zona (`Nome`, `Zona`, `Raridade`, `MaxHP`, `Vida`, `RequiredTier`) |
| `gear` | - | devolve `{ GearTier, Nome, Dano, Nivel, Ouro }` |
| `evoluir` | - | chama `evoluirGear` e devolve o novo `GearTier` |
| `rebirth` | - | chama `rebirth` e devolve o novo `Rebirths` |
| `vip` | - | chama o resgate do Baú VIP e devolve `{ Gemas, LastVipChestClaim }` |
| `fundir` | `string` (chave do pet) | chama `fundirPet` e devolve a quantidade restante (0 se zerou) |
| `meteoro` | - | aplica 1 golpe no meteoro ativo e devolve o HP restante |
| `zonas` | - | devolve `UnlockedZones` do chamador |
| `missoes` | - | devolve `QuestService.Estado` do chamador |
| `resgatarMissao` | `string` (id) | chama `QuestService.Resgatar` e devolve `{ ok, mensagem }` |
| `vipEstado` | - | devolve `{ HasVIP, Colide }` |
| `adminCheck` | `number` (UserId) | devolve `{ Admin, OP, Lista }` — somente Studio, para QA da whitelist |
| `eter` | - | força o Cristal de Éter Instável e devolve `Nome`, `HP`, `MaxHP`, `Tempo`, `Zona`, `RequiredTier`, `Posicao`, `BuffAtivo` |
| `eterQuebrar` | - | simula o último golpe do Éter (fragmentos + XP + recompensa) e devolve `Ouro`, `Fragmentos`, `BuffSegundos`, `CristalNoMapa` |

Motivo: `execute_luau` do MCP roda em VM isolada, entao `require(DataManager)` nao altera o servidor vivo. Sem esta API, T4B/T6/T7 nao sao determinísticos.

## Portais (sem teleporte)

Portais **não** usam `RemoteEvent` nem warp de `CFrame`. Cada ponte tem uma barreira física
(`BarreiraPortal_1` em `z=112`, `BarreiraPortal_2` em `z=336`) cujo véu (`VeioPortal1/2`)
carrega `NivelRequerido`, `OuroRequerido`, `RebirthRequerido`, `Zona` e `Portal`.

- O véu nasce `CanCollide = true` no grupo `BarreiraP<i>`; cada personagem entra no grupo `Jogador<userId>`.
- Ao tocar o véu com os requisitos cumpridos, o servidor grava `UnlockedZones[zona] = true` (permanente),
  marca o par `(Jogador<id>, BarreiraP<i>)` como não colidível e mantém a liberação em `CharacterAdded`.
  Gastar ouro, dar rebirth ou relogar **não** re-bloqueia; o cliente recebe `Zonas` e oculta os requisitos.
- Sem requisito, o `Touched` apenas notifica; nunca move o jogador.
- A `BarreiraVIP` é **amarela translúcida** (`255,210,45`, `Transparency 0,45`, `Neon`) e usa o grupo
  `BarreiraVIPGrupo` com o passe `ImperadorVIP`: quem tem o passe atravessa; quem não tem continua colidindo
  e recebe `VIPComprar` para abrir `PromptGamePassPurchase`.

## Rate limit

Toda ação tem cooldown por jogador. Extração: `Gear.Cooldown` (0,50 s no tier 1 → 0,38 s no tier 5),
reduzido por combo (teto `Combo.ReducaoMaxima = 0,15`), pelo Extrator Etéreo (−15%) e pela runa
`Velocidade`. Compras usam debounce por ação. Nunca confie em `os.clock()` do cliente.

## Checklist de mudança

1. Atualizar esta tabela.
2. Atualizar `docs/contracts/DataSchema.md` se o payload persistir.
3. Adicionar teste na matriz do QA.
4. Rodar `selene`/`luau-lsp` e Play.
