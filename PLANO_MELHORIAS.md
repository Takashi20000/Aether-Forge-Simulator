# Plano de Melhorias — Aether Forge Simulator

Registro de execução do plano de análise geral (Fases A–F), com erros, acertos e verificações.

## Fase A — Sincronização e baseline `[P0]`

**Status:** ✅ Concluída

### Erros encontrados
1. **Duplicatas de sync no place:** `ServerScriptService` tinha a árvore nova (`Server` com filhos) **e** módulos soltos antigos (`init.server`, `DataManager`, `GameServer`, `MonetizationServer`, `WorldBuilder`). `StarterPlayerScripts` tinha um `Folder Client` antigo (HUD 9241 bytes) **e** o `LocalScript Client` novo (HUD 14005 bytes). Resultado: HUD antigo na tela e possível execução dupla do servidor.
2. **`require` quebrado pela estrutura `init.*` do Rojo:** `init.server.luau` usava `require(script.Parent.GameServer)` e `init.client.luau` usava `require(script.Parent.Hud)`. Com `init.server.luau`, o Rojo cria `Server` e **aninha** os módulos como filhos, então o correto é `script.GameServer` / `script.Hud`. O console mostrava `GameServer is not a valid member of ServerScriptService` e `Hud is not a valid member of PlayerScripts`.
3. **HUD ausente no Play** como consequência dos itens 1 e 2 (`ReplicatedStorage` só tinha `Shared`, sem RemoteEvents).

### Correções aplicadas
- Removidas as duplicatas antigas no Studio (6 instâncias).
- `src/server/init.server.luau` → `require(script.GameServer)`.
- `src/client/init.client.luau` → `require(script.Hud)` / `require(script.Effects)`.
- Rojo re-sincronizou automaticamente; `Source` no Studio conferido.

### Verificação
- `ServerScriptService` = 1 filho (`Server`); `StarterPlayerScripts` = 1 filho (`Client`).
- Play: `AetherHud` presente, `Vender Agora` presente, `JanelaRobux` com **11 passes**, RemoteEvents criados (`AetherEvent`, `AetherNotify`, `AetherFx`, `MonetizationEvent`, `MonetizationCmd`).
- Screenshot `FASE_A_HUD` confirma o HUD novo.

### Observações para próximas fases
- O console ainda mostrava `ContentId: rbxassetid://203785492 failed` (asset interno do Studio; não bloqueia).
- A árvore antiga pode reaparecer se o place for publicado a partir de um snapshot antigo; sempre conferir `ServerScriptService` após abrir o place.

---

## Fase B — Luz e atmosfera `[P0]`

**Status:** ⏳ Em execução

### Erros encontrados
1. `Brightness = 2.2` + `Ambient = (95,105,130)` + dezenas de `PointLight` (brilho 2–4, alcance 30–35) estouravam o chão (amarelo/branco).
2. `MarDeNuvens` em `y = -90` com 2000×2000 aparecia como faixa cinza chapada no horizonte.
3. `Raiz_Z*` usava `Part.Shape = Cylinder` com `Size = (90,26,90)`: como o eixo do cilindro é X, a "raiz" virava um cilindro **deitado** (90 studs no eixo X, 26 de diâmetro), praticamente invisível.
4. `ModelFactory.arvore` e `lanterna` tinham o mesmo erro de eixo do cilindro: tronco virava disco horizontal.

### Correções aplicadas
- (em andamento) iluminação cinematográfica suave, nuvens em camadas, raízes cônicas empilhadas, cilindros verticais corrigidos.
