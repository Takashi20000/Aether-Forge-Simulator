---
id: moc-arquitetura
tipo: moc
dominio: arquitetura
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [default.project.json, src/server/GameServer.luau, src/client/init.client.luau, src/shared/GameConfig.luau]
tags: [arquitetura, indice]
---

# MOC - Arquitetura

Mapa de entrada da arquitetura real da **v263** (Rojo: `src/shared` -> `ReplicatedStorage.Shared`, `src/server` -> `ServerScriptService.Server`, `src/client` -> `StarterPlayer.StarterPlayerScripts.Client`). Fontes da verdade: código em `src/`; `docs/ARCHITECTURE.md` e visão historica/alvo.

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]
- Nota legada: [[docs/vault/01 - Arquitetura e Sistemas|01 - Arquitetura e Sistemas]]

## Filhos

- [[Mapa Servidor (ServerScriptService)]] — `GameServer`, `DataManager`, `MonetizationServer`, `WorldBuilder` e `core/*`.
- [[Mapa Cliente (StarterPlayerScripts)]] — `Hud`, `UiTheme`, controllers de gameplay/UI, `Sons`, `Effects`.
- [[Mapa Compartilhado (ReplicatedStorage)]] — configs, `Economy`, `BigNum`, `ModelFactory` e `world/*`.
- [[Contratos de Rede (Remotes)]] — remotes reais e ações extraidas do servidor (com bloco AUTO).
- [[DataStore e Persistencia]] — schema `v2_S1`, store `AetherForge_v2`, fallback e riscos.
- [[Seguranca e Anti-Exploit]] — validações autoritativas e dívidas conhecidas.

## Fluxo essencial

```text
Configs shared (GameConfig/Economy/MonetizationConfig/config/*)  [puro]
        |
        +--> GameServer + core/* (autoridade, remotes, eventos)
        |          +--> DataManager (DataStore AetherForge_v2, schema v2_S1, fallback memoria)
        |
        +--> Cliente: Hud/UiTheme/UiIcons + controllers gameplay/ui
                     +--> Effects / Sons / Preferencias / ClientAnimationController (congelado)
```

- Cliente envia intenções (`AetherEvent`, `MonetizationCmd`); servidor valida e replica (`AetherNotify`, `AetherFx`, `MonetizationEvent`).
- `WorldRefs` abstrai `MapaFixo` x `AetherForge`; `assets/Assets3D.rbxm` e `assets/MapaFixo.rbxm` entram pelo Rojo.
- Regra: nenhuma recompensa e decidida no cliente; todo número de economia vem de `src/shared`.
