# Handoff — Reconstrução em 5 fases (portais, estações, pets, HUD)

- **Data:** 2026-12-04
- **Agente:** `01-orquestrador` (delegou `03`, `04`, `06`, `07`, `08`)
- **Commit:** pendente

## Status

- [x] Concluído

## Objetivo

Corrigir 9 frentes de gameplay/mundo/UI — pets no void, cópias iguais, cooldown, Etéreo, Extrator 3D,
meteoros nas 3 zonas, ilhas +60%, estações completas nas 3 ilhas, portais bidirecionais sem teleporte,
Sala VIP, placas e HUD separado das estações.

## Arquivos alterados

- `src/shared/GameConfig.luau` — centros `0/224/448`, `RaioIlha = 190`, portais `112/336`, cooldowns
  `0,50→0,38`, `Extrator.{Raio=13, ZonaBonus=2, PoderPorTier}`, `Combo.ReducaoMaxima`, `Meteoro.{RaioZona, MultiplicadorZona}`.
- `src/shared/world/Blueprint.luau` — 64 pontos, 3 ilhas de r=95, estações em todas as zonas, 7 casas,
  VIP em `(50,50)`, obeliscos a 22,5°, `Validar() = true`, menor par 19,28.
- `src/shared/ModelFactory.luau` — `casaTematica` (rústico/arcano/cósmico), `santuarioVIP`, `barreiraPortal`,
  `montanhaDistante`, `colunaLuz`, `poeiraEterea`, `ferramenta(1..5)`, `extratorEtereo`, `cristalRei` revisto.
- `src/server/WorldBuilder.luau` — consome o Blueprint; 3× forja/bancada/fusão/altar/ovo, casas temáticas,
  bancada e fusão no chão (`y = 2`), terraço e santuário VIP, barreiras de portal, horizonte e poeira etérea.
- `src/server/GameServer.luau` — pets ancorados com raycast de solo, cópias iguais, `DesequiparTodos`,
  `ExcluirSelecionados`, `TempoSessao`, cooldown por tier com teto de combo, Etéreo só na Zona 2,
  Tool 3D por `ModelFactory.ferramenta`, meteoro nas 3 zonas, portais por `CollisionGroup`,
  ganchos de teste `pet`/`irPara`/`extrair`.
- `src/server/DataManager.luau` — `PetsEquipados` aceita cópias até o teto de slots.
- `src/client/Hud.luau` — `JanelaFusao` e `JanelaRebirth` separadas, `Loja` só com runas + 11 Game Passes
  descritos, menu de Pets em 3 faixas com `ViewportFrame`, menu de Presentes com prêmio e cronômetro.
- `src/client/init.client.luau` — `AbrirFusao`/`AbrirRebirth` abrem as janelas próprias.
- `docs/contracts/{RemoteEvents,DataSchema,GameLoop}.md` — portais sem teleporte, payload `Estado`, cópias de pet.
- `docs/handoffs/mapa-blueprint.luau` — desenha a planta a partir do módulo (não do Workspace).

## Testes

| Gate | Resultado |
|---|---|
| `selene src/` | 0 erros / 0 warnings / 0 parse errors |
| `stylua --check src/` | ok |
| `luau-lsp analyze` | 0 erros (baseline 0) |
| `rojo build` | ok |
| Play / Output | sem erro de módulo; só `ContentId rbxassetid://203785492` (×6) |
| Screenshot | `.opencode/screenshots/tour/fase10_*.png`, `master_map_blueprint.png` |

Bateria de comportamento (`docs/qa/2026-12-04-gate3-final.md`):

```text
T1 pets: 3 cópias equipadas, 3 Models Pet_, Anchored=true, Y≈4,34/4,19/3,96
T2 cooldown: Vida 9 → 9 (×4 cliques) → 8 após 0,7 s
T3 Tool: 5 BaseParts, 0 ancoradas; tiers 3/6/5/7/4 peças, Handle == PrimaryPart
T4 portal: CollisionGroupsAreCollidable(Jogador, BarreiraP1) = false, HRP z=111,18 (sem warp)
T5 meteoro: Zona=3, dist 32,31 do centro
```

## Decisões

- **Portal sem teleporte:** barreira física + `PhysicsService` com grupo por jogador. `CanCollide` é global,
  então a liberação por jogador só é possível por par de grupos (`Jogador<id>` × `BarreiraP<i>`), reaplicada
  em `CharacterAdded`.
- **Etéreo restrito:** exige `zonaCristal == 2` **e** `Nivel >= 5`; fora da Zona 2 a Tool dá apenas rendimento
  (+50% fragmentos, +15% crítico, −15% cooldown, alcance 13).
- **Ilhas de 190 studs** com centros a 224 (não 180): com 190 de lado, 180 faria as plataformas se sobreporem.
- **Sala VIP em `(50,50)`:** em `(58,58)` a borda do santuário passaria do raio 95 e o terraço ficaria pendurado.
- **Bancada/Fusão em `y = 2`:** `mundo()` devolve o topo do chão (`y = 1`); com centro em `y = 1` a peça de
  2 studs ficava meio enterrada.
- **Banner de zona a `MaxDistance 90`:** a 260 competia com a placa do portal na ponte e tornava ambas ilegíveis.
- **Ganchos `AetherTeste`:** `execute_luau` roda em VM isolada e não aciona `Touched`/`FireServer` de forma
  confiável; `pet`/`irPara`/`extrair` chamam as funções reais do servidor (só em `IsStudio`).

## Pendências

1. `08` deve fechar o laudo visual com `fase10_portal2`, `fase10_vip2`, `fase10_z1/z2/z3` (placa e cristal já corrigidos).
2. Publicar o place e preencher os 11 `GamePassId` (seguem `0`/fictícios no Studio).
3. Ativar *Studio Access to API Services* para DataStore real.
4. `shot.ps1` só roda como `tools/ci/../../docs/handoffs/shot.ps1`; `screen_capture` não grava PNG em disco.
5. Ajustar a escala das montanhas distantes (leem pequenas de perto) e revisar o bloom do santuário em 4K.

## Riscos

- **Colisão por grupo:** se o `PhysicsService:RegisterCollisionGroup` falhar (hot reload), `pcall` engole o erro
  e o portal fica sempre bloqueado. Mitigação: o `Touched` avisa a falta e o jogador pode reconectar.
- **`seed` do teste não limpa `PetsEquipados`:** QA precisa chamar `DesequiparTodos` antes de contar slots.
- **Persistência:** cópias iguais exigem o `DataManager` novo; um save antigo com chaves repetidas migra sozinho.
