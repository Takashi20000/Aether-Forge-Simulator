# Aether Forge Simulator

Simulador Roblox completo em **Luau (`--!strict`)** com pipeline **Rojo** e automação via **OpenCode MCP**.

## Visão geral

Extraia cristais, encha a mochila, venda na Forja, evolua o extrator em cinco tiers, abra ovos, fusione pets
e faça Rebirth para ganhar multiplicadores permanentes. Três zonas são desbloqueadas por nível e um meteoro
colossal cai periodicamente com recompensas compartilhadas.

## Sistemas

- **Extração com game feel:** ponto fraco pulsante, 20% de crítico (100% no ritmo), 3x Fragmentos,
  combo até 10x com cooldown reduzido, estilhaços magnéticos e números flutuantes 3D.
- **Forja:** converte Fragmentos em Ouro com multiplicadores de nível, Rebirth e pets.
- **Gear (5 tiers):** Extrator Enferrujado → Broca de Quartzo → Lança de Plasma → Manopla Estelar →
  Núcleo Singularidade, com Tool reconstruída a cada evolução e swing animado por `TweenService`.
- **Ovos e Pets:** 3 ovos, 12 pets em 4 raridades, eclosão animada, 3 slots expansíveis, modelos 3D que
  seguem o jogador e fusão 3→1 para Dourado e Etéreo (2x e 4x).
- **Rebirth e Runas:** a partir do Nv.8 com 25.000 Ouro; reseta progresso, mantém pets/gemas e concede
  +50% permanente por rebirth. Runas Magnetica, Sorte e Velocidade compradas com Gemas.
- **Meteoro Colossal:** evento a cada 180 s com HP compartilhado, Ouro/Gemas e 15% de pet exclusivo.
- **Retenção:** 3 missões dinâmicas, 6 presentes por tempo online e códigos promocionais únicos.
- **Zonas:** Clareira Inicial (Nv.1), Vale Esmeralda (Nv.3, 4x) e Núcleo Abissal (Nv.6, 15x).
- **Persistência:** `DataStoreService` (`AetherForge_v2`) com `pcall`, autosave 60 s, `PlayerRemoving`
  e `BindToClose`, com fallback em memória no Studio local.

## Estrutura Rojo

```
src/shared/GameConfig.luau    → ReplicatedStorage.Shared  (configurações e catálogos)
src/shared/Economy.luau       → ReplicatedStorage.Shared  (regras puras de economia)
src/server/DataManager.luau   → ServerScriptService.Server (persistência)
src/server/WorldBuilder.luau  → ServerScriptService.Server (cenário 3D)
src/server/GameServer.luau    → ServerScriptService.Server (regras autoritativas)
src/server/init.server.luau   → entrypoint do servidor
src/client/Hud.luau           → StarterPlayerScripts.Client (interface e janelas)
src/client/Effects.luau       → StarterPlayerScripts.Client (efeitos e pop-ups 3D)
src/client/init.client.luau   → entrypoint do cliente
tools/                        → scripts auxiliares em Python
```

> No Rojo, só `.server.luau` e `.client.luau` viram Script/LocalScript; os demais são ModuleScripts.
> Por isso `init.server.luau` exige `GameServer`.

## Como rodar

```bash
rojo serve
```

Clique em **Connect** no plugin do Rojo e dê Play. O `WorldBuilder` recria o cenário se
`Workspace.AetherForge` não existir. Para salvar de verdade, publique o place e ative
**Game Settings → Options → Enable Studio Access to API Services**.

## Comandos do OpenCode

- `/criar <funcionalidade>` — implementa, monta 3D via MCP, roda playtest e corrige erros.
- `/salvar "<mensagem>"` — atualiza o README, faz commit e push.
- `/py-ferramenta <objetivo>` — cria scripts auxiliares em `tools/`.

Todas as sessões seguem o `AGENTS.md`: `--!strict`, comentários curtos em português, código em `src/`
e validação obrigatória via playtest MCP. Histórico detalhado em `DEVLOG.md`.
