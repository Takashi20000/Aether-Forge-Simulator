---
id: mapa-servidor
tipo: mapa
dominio: arquitetura
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/server/init.server.luau, src/server/GameServer.luau, src/server/DataManager.luau, src/server/MonetizationServer.luau, src/server/WorldBuilder.luau, src/server/core/AdminService.luau]
tags: [arquitetura, sistema]
---

# Mapa Servidor (ServerScriptService)

Entrypoint `src/server/init.server.luau` faz `require(script.GameServer)`. O servidor e a autoridade total sobre economia, pets, mundos, eventos e administracao.

## Inventario automatico

<!-- AUTO:START -->
Modulos em `src/server` (10 arquivos Luau):

| Arquivo | Linhas | Bytes |
|---|---:|---:|
| `src/server/core/AdminService.luau` | 681 | 19807 |
| `src/server/core/BoostService.luau` | 131 | 4243 |
| `src/server/core/QuestService.luau` | 329 | 9728 |
| `src/server/core/RebirthService.luau` | 55 | 2005 |
| `src/server/core/RoletaService.luau` | 70 | 2014 |
| `src/server/DataManager.luau` | 574 | 17712 |
| `src/server/GameServer.luau` | 3810 | 130554 |
| `src/server/init.server.luau` | 3 | 121 |
| `src/server/MonetizationServer.luau` | 168 | 5667 |
| `src/server/WorldBuilder.luau` | 3039 | 106904 |
| **Total** | **8860** | **298755** |
<!-- AUTO:END -->

## Responsabilidades

- **`GameServer.luau` (~3.8 mil linhas):** composition root autoritativo. Cria remotes e `EterStatus`; mantem `dadosJogador`, cooldowns, corpos de pets, combos, sessao e contribuidores; implementa extracao (`extrair`), venda, upgrades, ovos/pets/fusao, rebirth, runas, codigos, presentes, missoes, diario, roleta, Eter, Meteoro, Frenesi, handlers de `AetherEvent`/`MonetizationCmd`/`AetherTeste`, join/save e loop de auto-save (60 s).
- **`DataManager.luau`:** carrega/salva/normaliza dados (`AetherForge_v2`, schema `v2_S1`), fallback `modoMemoria`. Ver [[DataStore e Persistencia]].
- **`MonetizationServer.luau`:** posse/cache de Game Passes, multiplicadores (`MonetizationConfig`), `PromptGamePassPurchase`, `MonetizationEvent`/`MonetizationCmd`, simulacao apenas em Studio. Sem `ProcessReceipt`.
- **`WorldBuilder.luau`:** construcao/fallback do mapa, estacoes, jazidas, portais, Santuario de Eter, discos de meteoro e validacao geometrica (`src/shared/world/Blueprint.luau`).
- **`core/AdminService.luau`:** valida e executa comandos do Painel ADM, whitelist `AdminWhitelist_v1` e limites. **`core/BoostService.luau`:** compra/ativacao de pocoes. **`core/QuestService.luau`:** missoes lineares e diarias. **`core/RebirthService.luau`:** requisitos e reset. **`core/RoletaService.luau`:** sorteio e precos da roleta.

## Pontos de atencao

- `GameServer.luau` concentra dominios demais; alvo e extrair modulos de gameplay (ver [[MOC - Roadmap]]).
- `AetherTeste` so existe em Studio, mas nao exige admin (ver [[Seguranca e Anti-Exploit]]).
- Contratos detalhados: [[Contratos de Rede (Remotes)]], `docs/contracts/RemoteEvents.md`, `docs/contracts/GameLoop.md`, `docs/contracts/Admin.md`.
