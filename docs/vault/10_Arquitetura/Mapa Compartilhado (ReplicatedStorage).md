---
id: mapa-compartilhado
tipo: mapa
dominio: arquitetura
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/shared/MonetizationConfig.luau, src/shared/ModelFactory.luau, src/shared/world/Blueprint.luau]
tags: [arquitetura, sistema]
---

# Mapa Compartilhado (ReplicatedStorage)

Módulos puros usados por servidor e cliente. Ficam em `ReplicatedStorage.Shared` via Rojo. Números de balanceamento vivem aqui — nunca duplicar valores nas notas.

## Inventário automático

%% AUTO:START %%
Módulos em `src/shared` (25 arquivos Luau):

| Arquivo | Linhas | Bytes |
|---|---:|---:|
| `src/shared/AnalyticsCore.luau` | 267 | 7553 |
| `src/shared/config/AdminConfig.luau` | 180 | 5081 |
| `src/shared/config/BoostConfig.luau` | 35 | 1261 |
| `src/shared/config/DiarioConfig.luau` | 110 | 2348 |
| `src/shared/config/IconsConfig.luau` | 101 | 4359 |
| `src/shared/config/PlayerStats.luau` | 50 | 1880 |
| `src/shared/config/QuestConfig.luau` | 182 | 4382 |
| `src/shared/config/RoletaConfig.luau` | 123 | 2341 |
| `src/shared/config/SfxConfig.luau` | 42 | 2089 |
| `src/shared/Economy.luau` | 504 | 16886 |
| `src/shared/GameConfig.luau` | 358 | 11238 |
| `src/shared/HudLayout.luau` | 399 | 12082 |
| `src/shared/Juice.luau` | 66 | 2364 |
| `src/shared/math/BigNum.luau` | 78 | 2550 |
| `src/shared/ModelFactory.luau` | 3900 | 128279 |
| `src/shared/MonetizationConfig.luau` | 224 | 5529 |
| `src/shared/ProbabilidadesOvo.luau` | 106 | 3315 |
| `src/shared/RateLimit.luau` | 125 | 3535 |
| `src/shared/Retencao.luau` | 182 | 5898 |
| `src/shared/types/PlayerStats.luau` | 3 | 148 |
| `src/shared/ValidacaoMineracao.luau` | 73 | 2296 |
| `src/shared/Validadores.luau` | 116 | 3860 |
| `src/shared/world/Assets3D.luau` | 100 | 2987 |
| `src/shared/world/Blueprint.luau` | 661 | 21728 |
| `src/shared/world/WorldRefs.luau` | 42 | 1238 |
| **Total** | **8027** | **255227** |
%% AUTO:END %%

## Responsabilidades

- **Configs:** `GameConfig.luau` (zonas, cristais, extratores, ovos/pets, upgrades, rebirth, VIP, runas, Meteoro, Éter, missões, presentes, códigos), `MonetizationConfig.luau` (11 Game Passes + `Stack`), `config/AdminConfig.luau`, `BoostConfig.luau`, `DiarioConfig.luau`, `QuestConfig.luau`, `RoletaConfig.luau`, `PlayerStats.luau`, `IconsConfig.luau` (gerado, 72 chaves).
- **`Economy.luau`:** funções puras de XP, multiplicadores de pets/rebirth, roleta de pets, custos, requisitos/recompensas de Rebirth, HP/fragmentos de cristais, gate de tier.
- **`math/BigNum.luau`:** abreviação de números grandes (mesma família de `UiTheme.numero`).
- **Mundo/3D:** `ModelFactory.luau` (props procedurais/fallback), `world/Blueprint.luau` (layout, estações, jazidas, validação), `world/Assets3D.luau`, `world/WorldRefs.luau`.
- **Tipos:** `types/PlayerStats.luau`.

## Referências

- ARQUITETURA: [[MOC - Arquitetura]] · [[Mapa Servidor (ServerScriptService)]] · [[Mapa Cliente (StarterPlayerScripts)]]
- Economia e sistemas: [[MOC - Sistemas de Gameplay]]
- Nota legada: [[docs/vault/01 - Arquitetura e Sistemas|01 - Arquitetura e Sistemas]]
