# Contrato — DataSchema

> Fonte: `src/server/DataManager.luau` (versão `AetherForge_v2`).

## Estrutura (`Dados`)

| Campo | Tipo | Default | Limite |
|---|---|---|---|
| `Ouro` | `number` | `0` | ≥ 0, inteiro |
| `Nivel` | `number` | `1` | 1–1000 |
| `XP` | `number` | `0` | ≥ 0 |
| `GearTier` | `number` | `1` | 1–5 |
| `Fragmentos` | `number` | `0` | ≥ 0 |
| `Gemas` | `number` | `0` | ≥ 0 |
| `Rebirths` | `number` | `0` | 0–30 (`Config.Rebirth.MaxRebirths`) |
| `Upgrades` | `{ Mochila, Inventario, Velocidade, SlotPet }` | `0,0,0,0` | Mochila 0–20 · Inventario 0–15 · Velocidade 0–10 · SlotPet 0–3 |
| `Pets` | `{ [InstanceId]: { Nome, Estagio } }` | `{}` | `InstanceId` = GUID (`HttpService:GenerateGUID(false)`); máx. 100 (200 com Game Pass) |
| `PetsEquipados` | `{ string }` | `{}` | **ids** de `Pets` (nunca nomes); máx. 6 (8 com Game Pass); cópias iguais permitidas |
| `Schema` | `string` | `"v2_S1"` | carimbo de migração; `normalizar` migra `InventarioPets` uma única vez |
| `UnlockedZones` | `{ [1..3]: boolean }` | `{ [1] = true }` | desbloqueio **permanente** de área; `[1]` sempre `true`; nunca é resetado por gasto, rebirth ou relogin |
| `OuroGanho` | `number` | `0` | ouro **acumulado histórico** (não cai ao gastar); alimenta as missões `OuroGanho` |
| `BoostInventory` | `{ [boostId]: number }` | `{}` | id de `BoostConfig.Itens`; inteiro 0–99 |
| `ActiveBoosts` | `{ [tipo]: { Multiplier, ExpiresAt } }` | `{}` | tipo Dano/Ouro/Velocidade; `ExpiresAt` Unix, teto de **7.200 s** por tipo |
| `Runas` | `{ [string]: boolean }` | todas `false` | **somente** chaves de `GameConfig.Runas` (whitelist no load) |
| `LastVipChestClaim` | `number` | `0` | timestamp Unix do último Baú VIP; recarga de **10.800 s** |
| `CodigosResgatados` | `{ [string]: boolean }` | `{}` | — |
| `Missoes` | `{ Capitulo, Resgatadas, Progresso, Diarias }` | capítulo 1, tudo zerado | ver abaixo |
| `GiftsColetados` | `{ [number]: boolean }` | `{}` | — |
| `ComprasProcessadas` | `{ string }` | `{}` | últimos 64 `PurchaseId`s válidos (1–128 chars, sem espaços), sem duplicatas; base da idempotência do `ProcessReceipt` |

> Todos os limites acima são lidos de `GameConfig.luau` — o `DataManager` não hardcoda números.
> `normalizar()` descarta valores `NaN`/`inf`/negativos via `Economy.SanitizeNumber`.
> `Runas` é copiado por **whitelist**: chave fora de `Config.Runas` (ex.: a antiga `Magnetica`) é descartada.

## Estrutura de `Missoes`

```lua
Missoes = {
    Capitulo = 1,              -- capítulo atual (1..3)
    Resgatadas = { [id] = true },   -- missões principais já pagas
    Progresso = { [id] = number },  -- contadores por missão (OuroGanho/Nivel usam valor absoluto)
    Diarias = {
        Dia = 0,               -- os.time() // 86400 da última geração
        Ids = {},              -- 4 ids sorteados do pool
        Progresso = {},
        Resgatadas = {},
    },
}
```

- Capítulo N só libera com **5/5 resgatadas** do capítulo N−1 **e** `UnlockedZones[RequerZona]`.
- Diárias renovam quando `Dia` muda; progresso/resgates zeram juntos.
- O array antigo de 3 missões é descartado no load (sem erro); `Progresso` é o contador que
  `AbrirOvo`/`Fusao`/`CristalRaro`/`Pocao`/`Presente` incrementam.

## Chave de pet

`"<Nome>|<Estagio>"`, com `Estagio ∈ { Normal, Dourado, Etereo }`.
Chaves antigas sem `|` migram para `|Normal` no load.

## Migração e sanitização

1. Todo valor vindo do DataStore passa por `normalizar()`.
2. Tipo errado → usa o default.
3. Número fora da faixa → `math.clamp`.
4. Chaves desconhecidas são descartadas.
5. Nunca confie no formato salvo: um perfil corrompido deve virar um perfil novo, não derrubar o servidor.

## Persistência

- Store: `DataStoreService:GetDataStore("AetherForge_v2")`.
- `GetAsync` e `UpdateAsync` (até 3 tentativas/backoff, lock em processo `gravando`/`travarGravacao`, cópia profunda) com `pcall`; `DataManager.persistirCompra` grava `Ouro` + `ComprasProcessadas` atomicamente.
- Falha de API → `modoMemoria = true`, aviso único no Output e progresso só na sessão.
- Aviso esperado em Studio: `StudioAccessToApisNotAllowed`.

## Alvo (migração para ProfileStore)

| Requisito | Hoje | Alvo |
|---|---|---|
| Session locking | não | sim |
| Autosave | só em eventos | a cada 60 s |
| Migração versionada | `normalizar` | `SchemaVersion` + migradores |
| Fallback Studio | memória | memória explícita |
| Teste de dupe | manual | automático em `tests/integration` |

## Invariantes

- Saldo nunca negativo.
- `PetsEquipados` nunca contém pet que o jogador não possui.
- `Rebirth` nunca reduz conquistas permanentes.
- Uma compra não pode ser aplicada duas vezes (`ProcessReceiptService` + `ComprasProcessadas` + `DataManager.persistirCompra`; 6 pacotes ainda `EM BREVE`).
