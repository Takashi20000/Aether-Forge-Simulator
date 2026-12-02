# DEVLOG — Aether Forge Simulator

Registro de arquitetura, entregas, testes e ideias futuras.

## Arquitetura

```
src/shared/GameConfig.luau   → ReplicatedStorage.Shared  (todas as tabelas e números do jogo)
src/shared/Economy.luau      → ReplicatedStorage.Shared  (XP, patentes, multiplicadores, roleta de pets)
src/server/DataManager.luau  → ServerScriptService.Server (DataStore + fallback em memória)
src/server/WorldBuilder.luau → ServerScriptService.Server (cenário 3D nativo)
src/server/GameServer.luau   → ServerScriptService.Server (regras autoritativas)
src/server/init.server.luau  → ServerScriptService.Server (entrypoint: exige GameServer)
src/client/Hud.luau          → StarterPlayerScripts.Client (HUD, janelas e botões)
src/client/Effects.luau      → StarterPlayerScripts.Client (textos flutuantes, eclosão, evolução)
src/client/init.client.luau  → StarterPlayerScripts.Client (entrypoint: liga eventos)
```

Comunicação cliente-servidor via três `RemoteEvent`s: `AetherEvent` (comandos), `AetherNotify`
(estado e avisos) e `AetherFx` (efeitos). Nenhum valor de dinheiro, nível ou item enviado pelo cliente
é confiável — o servidor valida distância, cooldown, saldo, posse e limites antes de aplicar qualquer mudança.

## Entrega 1 — Protótipo jogavel completo (02/12/2026)

### O que foi entregue

- Loop de extração → mochila → forja com 24 cristais em três zonas, 5 tiers de Gear, 3 ovos com 12 pets,
  3 upgrades, patentes e portais desbloqueáveis por nível.
- Cenário 3D gerado por `WorldBuilder` com peças nativas: plataformas, colunas Neon, luzes,
  `BillboardGui`, `ParticleEmitter`, `ProximityPrompt` e `ClickDetector` — sem assets externos.
- Tool `Extrator Etéreo` reconstruída a cada evolução (cor, luz, partículas e orbe orbital).
- Pets equipados como modelos 3D que seguem o jogador em arco com `Heartbeat` e interpolação.
- Persistência com `pcall`, autosave 60 s, `PlayerRemoving` e `BindToClose`, com fallback em memória.

### Testes via MCP

| Teste | Resultado |
|---|---|
| HUD inicial | `Nv.1 - Aprendiz`, `Ouro: 0`, `Mochila: 0 / 100`, `x1 ouro` |
| Cenário | 24 cristais, 7 estações, Tool entregue ao entrar |
| Extração | Fragmentos 0→1, XP 0→2, vida do cristal 10→9, texto flutuante |
| Forja | Fragmentos convertidos em Ouro, mochila zerada |
| Evoluir Gear | Tier 1→5; cor dourada no Tier 5 com PointLight, ParticleEmitter e orbe |
| Ovo de Pedra | Ouro -100, pet no inventário e botão na janela de Pets |
| Equipar Pet | Modelo 3D criado e seguindo o jogador (posição mudou entre amostras) |
| Upgrade Mochila | Capacidade 100→200 |
| Portal bloqueado | Nv.1 devolvido ao lobby (Z = -30) |
| Portal liberado | Nv.4 teleportado para o Vale Esmeralda (Z = 179) |
| Output final | Somente aviso esperado do DataStore local e avisos de asset externo |

### Correções feitas durante a auditoria

- `FindChild` não existe em `Instance` → trocado por `FindFirstChild`.
- `Random:NextFloat` não existe → trocado por `Random:NextNumber` na roleta de pets.
- `leaderstats` não era atualizado quando o estado mudava → `sincronizar()` agora espelha os valores.
- String malformada e `100.."` sem espaço no HUD → corrigidos.
- Hooks temporários de debug usados para testar compras foram removidos antes do playtest final.

### Como o fallback local se comportou

O place local não publicado faz `GetDataStore` lançar erro. O `pcall` captura, exibe um único aviso no
Output e mantém `Ouro`, `Nivel`, `XP`, `GearTier`, `Upgrades`, `InventarioPets` e `PetsEquipados` em cache
pelo `UserId`. O jogo continua jogável; `salvar()` retorna `false` sem interromper nada.

### Melhorias futuras

- Session locking com `UpdateAsync` para evitar gravações concorrentes entre servidores.
- Visualização 3D das taxas de drop direto nos pedestais com animação de eclosão no mundo.
- Sistema de Troca/Auction House e Missões diárias.
- Rebalanceamento da curva de XP e dos preços após playtest com mais jogadores.
- Testes automatizados de `Economy` com `rbx-unit-test`.
