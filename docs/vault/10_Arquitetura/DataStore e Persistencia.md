---
id: datastore-persistencia
tipo: referencia
dominio: arquitetura
status: ativo
versao_ref: v263
atualizado_em: 2026-12-24
arquivos_fonte: [src/server/DataManager.luau, src/server/GameServer.luau, src/server/core/ProcessReceiptService.luau, src/server/core/AdminService.luau, docs/contracts/DataSchema.md]
tags: [arquitetura, sistema]
aliases: ["DataStore e Persistência"]
---

# DataStore e Persistência

Fonte: `src/server/DataManager.luau`, `src/server/GameServer.luau`, `docs/contracts/DataSchema.md`.

## 1. Store e schema

- **DataStore:** `AetherForge_v2` (`DataManager.luau:72`), chave = `UserId` do jogador (`:395`, `:524`).
- **Schema:** `v2_S1` (`DataManager.luau:25-55,91-124`). Campos principais: `Ouro`, `OuroGanho`, `Nivel` (1–1000), `XP`, `GearTier` (1–5), `Fragmentos`, `Gemas`, `Rebirths` (0–30), `Upgrades{Mochila,Velocidade,SlotPet,Inventario}`, `Pets{[guid]={Nome,Estagio}}`, `PetsEquipados`, `Schema`, `Runas`, `CodigosResgatados`, `Missoes{Capitulo,Resgatadas,Progresso,Diarias}`, `UnlockedZones`, `GiftsColetados`, `LastVipChestClaim`, `BoostInventory`, `ActiveBoosts`, `LastFreeSpinTime`, `BonusSpins` (0–30), `Preferencias{Som,Popups,Guia}`, `PetsDescobertos`, `DiarioMarcosResgatados`, `ComprasProcessadas` (últimos 64 `PurchaseId`s processados, ordenados e sem duplicatas).
- **Migração legada:** normalização em `:134-377` (inclui migração de formato antigo em `:156-193`).
- **Whitelist admin:** store separado `AdminWhitelist_v1`, chave `"lista"` (`AdminService.luau:22,31`), com fallback em memória (`:147-158`).

## 2. Ciclo de vida

- **Carregar:** `DataManager.carregar` usa `GetAsync`. **Salvar:** `DataManager.salvar` usa `UpdateAsync` (até 3 tentativas/backoff, lock em processo `gravando`/`travarGravacao` e cópia profunda `copiaPersistencia`); `DataManager.persistirCompra` grava Ouro + `ComprasProcessadas` no mesmo `UpdateAsync` (até 3 tentativas, histórico montado da cópia atual no lock) e, em `"OK"`, **sincroniza a memória com o salvo** (`perfil.Ouro` + `registrarNoHistorico`); em `"DUPLICADA"` só garante o ID no histórico (sem creditar Ouro); lock ocupado (timeout 8 s) devolve `"FALHA"`. **Sincronizar:** `:534`; `marcarZona :539`; `creditarOuroGanho :560`.
- **Auto-save:** a cada 60 s no loop do `GameServer` (`:3331-3338`). **Saída:** `PlayerRemoving` (`:3318-3329`) e `game:BindToClose` (`:3339-3343`).
- **Fallback:** falha de DataStore liga `modoMemoria` **pegajoso** (`DataManager.luau:71-79,393-403,523-529`); cache em `:59,404`. Em modo memória os dados não persistem entre sessões.

## 3. Riscos e alvo

- **Sem session lock entre servidores:** `UpdateAsync` + retry + lock em processo reduzem corrida local, mas duas sessões/instâncias ainda podem sobrescrever dados (alvo: ProfileStore ou session locking).
- Não mudar o schema sem atualizar `docs/contracts/DataSchema.md`, `DataManager.normalizar`, `PROJECT_STATE.md` e esta nota.
- **ProcessReceipt (24/12/2026):** só `GameServer.luau` atribui `MarketplaceService.ProcessReceipt` (`processarRecibo` em `pcall`); `ProcessReceiptService.processar` aplica o delta de Ouro sobre o perfil **atual** (não snapshot pré-persistência) e só quando o callback ainda não sincronizou o histórico (`jaProcessada`), evitando crédito duplo e perda de alteração concorrente; `"FALHA"`/exceção → `NotProcessedYet` sem mutar. Cobertura: `tests/processreceipt.spec.luau` com 12 cenários (concorrência durante `persistir`, persistência que já sincroniza, contenção real de lock via `DataManager.persistirCompra` no harness Lune) e suíte total 22/22. Os 6 pacotes seguem `developerProductId = 0`/`ativo == false` (`EM BREVE`) ([[ADR-002 - Placeholders EM BREVE em Moedas]], [[Loja e Monetizacao]]).

## Ligações

- [[Mapa Servidor (ServerScriptService)]] · [[Seguranca e Anti-Exploit]] · [[Contratos de Rede (Remotes)]]
