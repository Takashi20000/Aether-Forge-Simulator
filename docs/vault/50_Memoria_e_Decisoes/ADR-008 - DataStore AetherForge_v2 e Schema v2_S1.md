---
id: adr-008-datastore-schema
tipo: adr
dominio: arquitetura
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/server/DataManager.luau, src/server/GameServer.luau, src/server/core/AdminService.luau, docs/contracts/DataSchema.md, docs/vault/10_Arquitetura/DataStore e Persistencia.md]
tags: [decisao, arquitetura]
aliases: ["ADR-008 - DataStore AetherForge_v2 e Schema v2_S1"]
---

# ADR-008 - DataStore `AetherForge_v2` e Schema `v2_S1`

- **Status:** Aceito (formulado sobre o código da v263; 22/12/2026)
- **Contexto:** o jogo precisa persistir ouro, fragmentos, gems, XP/nível, pets (agora com UUID), Rebirths, boosts, preferências, missões, diário e whitelist admin sem corromper saves antigos. É preciso fixar o nome do store, a versão do schema e a política de migração.

## Decisão

1. **Identidade do save:** DataStore `AetherForge_v2` (`DataManager.luau:72`), chave = `UserId` do jogador (`:395`, `:524`).
2. **Schema `v2_S1`** (`DataManager.luau:25-55, 91-124`) com os campos: `Ouro`, `OuroGanho`, `Nivel` (1–1000), `XP`, `GearTier` (1–5), `Fragmentos`, `Gemas`, `Rebirths` (0–30), `Upgrades{Mochila,Velocidade,SlotPet,Inventario}`, `Pets{[guid]={Nome,Estagio}}`, `PetsEquipados`, `Schema`, `Runas`, `CodigosResgatados`, `Missoes{Capitulo,Resgatadas,Progresso,Diarias}`, `UnlockedZones`, `GiftsColetados`, `LastVipChestClaim`, `BoostInventory`, `ActiveBoosts`, `LastFreeSpinTime`, `BonusSpins` (0–30), `Preferencias{Som,Popups,Guia}`, `PetsDescobertos`, `DiarioMarcosResgatados`.
3. **Whitelist admin separada:** DataStore `AdminWhitelist_v1`, chave `"lista"` (`AdminService.luau:22,31`), com fallback em memória (`:147-158`) — não mistura com o save do jogador.
4. **Normalização/migração obrigatória:** `DataManager.normalizar` (`:134-377`, migração de formato antigo em `:156-193`) sanitiza e converte todo save carregado; qualquer campo novo precisa nascer com default e passar por `normalizar`.
5. **Ciclo de vida:** `Carregar` (`GetAsync`, `:387`), auto-save a cada 60 s (`GameServer:3331-3338`), `PlayerRemoving` (`:3318-3329`), `game:BindToClose` (`:3339-3343`). Falha de DataStore liga `modoMemoria` **pegajoso** (`DataManager:71-79, 393-403, 523-529`): o jogo continua, mas os dados não persistem entre sessões.
6. **Mudança de schema é ritual:** não alterar campos/nomes sem atualizar `docs/contracts/DataSchema.md`, `DataManager.normalizar`, `PROJECT_STATE.md` e [[DataStore e Persistencia]].

## Consequências e dívidas

- **Dívida crítica:** `GetAsync`/`SetAsync` sem `UpdateAsync`, sem session lock e sem retry — duas sessões/instâncias podem sobrescrever dados. Alvo: ProfileStore ou `UpdateAsync` com lock e retry (só migrar com testes de save/load).
- **Sem `ProcessReceipt`/Developer Products:** compra de moeda não persiste nada ainda ([[ADR-002 - Placeholders EM BREVE em Moedas]]).
- **Verificação:** Play com save/load (incluindo aviso esperado de DataStore em place local), `MessageError = 0`, `verify.ps1` 5/5.

## Fontes

- `src/server/DataManager.luau`, `src/server/GameServer.luau`, `src/server/core/AdminService.luau`, `docs/contracts/DataSchema.md`, [[DataStore e Persistencia]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[MOC - Arquitetura]] · [[000 - Home Aether Forge]]
