# Aether Forge Simulator

Simulador Roblox completo em **Luau (`--!strict`)** com pipeline **Rojo** e automação via **OpenCode MCP**.

## Visão geral

Extraia cristais, encha a mochila, venda na Forja, evolua o extrator em cinco tiers, abra ovos e equipe
pets para multiplicar Ouro e XP. Três zonas são desbloqueadas por nível, cada uma com cristais mais rentáveis.

## Sistemas

- **Extração e Forja:** cristais com vida e regeneração, validação de distância/cooldown no servidor,
  feedback flutuante e conversão de Fragmentos em Ouro com multiplicadores.
- **Gear (5 tiers):** Extrator Enferrujado → Broca de Quartzo → Lança de Plasma → Manopla Estelar →
  Núcleo Singularidade. A Tool é reconstruída ao evoluir e o tier persiste.
- **Ovos e Pets:** Ovo de Pedra, Cristalino e Cosmico com 12 pets em quatro raridades. Até 3 pets
  equipados (expansível), com modelos 3D que seguem o jogador em formação de arco.
- **Progressão:** XP progressivo (`100 * Nivel ^ 1.5`), +5% de Ouro por nível e patentes
  (Aprendiz → Minerador → Forjador → Mestre Etéreo).
- **Zonas:** Clareira Inicial (Nv.1), Vale Esmeralda (Nv.3, 4x) e Nucleo Abissal (Nv.6, 15x),
  ligadas por portais que bloqueiam quem não tem o nível necessário.
- **Persistência:** `DataStoreService` com `pcall`, autosave a cada 60 s, save ao sair e no
  `BindToClose`, com fallback seguro em memória no Studio local.

## Estrutura Rojo

```
src/shared/GameConfig.luau    → ReplicatedStorage.Shared  (configurações e catálogos)
src/shared/Economy.luau       → ReplicatedStorage.Shared  (regras puras de economia)
src/server/DataManager.luau   → ServerScriptService.Server (persistência)
src/server/WorldBuilder.luau  → ServerScriptService.Server (cenário 3D)
src/server/GameServer.luau    → ServerScriptService.Server (regras autoritativas)
src/server/init.server.luau   → entrypoint do servidor
src/client/Hud.luau           → StarterPlayerScripts.Client (interface)
src/client/Effects.luau       → StarterPlayerScripts.Client (efeitos)
src/client/init.client.luau   → entrypoint do cliente
tools/                        → scripts auxiliares em Python
```

> No Rojo, apenas arquivos terminados em `.server.luau` e `.client.luau` viram Script e LocalScript.
> Os demais são ModuleScripts; por isso `init.server.luau` exige `GameServer`.

## Como rodar

```bash
rojo serve
```

Clique em **Connect** no plugin do Rojo no Roblox Studio e dê Play. O `WorldBuilder` recria o cenário
automaticamente se `Workspace.AetherForge` não existir.

Para salvar de verdade, publique o place e ative **Game Settings → Options → Enable Studio Access to API Services**.
Sem isso, o `DataManager` avisa no Output e mantém o progresso em memória pela sessão.

## Comandos do OpenCode

- `/criar <funcionalidade>` — implementa, monta 3D via MCP, roda playtest, lê o Output e corrige erros.
- `/salvar "<mensagem>"` — atualiza o README, faz commit e push.
- `/py-ferramenta <objetivo>` — cria scripts auxiliares em `tools/`.

Todas as sessões seguem o `AGENTS.md`: `--!strict`, comentários curtos em português, código em `src/`
e validação obrigatória via playtest MCP antes de finalizar.

## Histórico

Arquitetura, testes e ideias futuras estão no `DEVLOG.md`.
