# Aether Forge Simulator

Simulador Roblox em **Luau (`--!strict`)** com Rojo, MCP `Roblox_Studio`, DataStore e 11 Game Passes.

## Sistemas

- Extração com crítico/combo/estilhaços, Forja, Gear 5 tiers, ovos/pets e fusão.
- Rebirth, runas, meteoro, missões, presentes e códigos promocionais.
- Zonas: Clareira (Nv.1), Vale Esmeralda (Nv.3) e Núcleo Abissal (Nv.6).
- Persistência `AetherForge_v2` com fallback em memória no Studio.

## Game Passes (2 R$ – 500 R$)

| Pass | Preço | Benefício |
| :--- | ---: | :--- |
| PassoVeloz | 2 R$ | +30% WalkSpeed e rastro |
| MochilaDupla | 5 R$ | Capacidade de Fragmentos ×2 |
| ImaEtereo | 8 R$ | Atração em 35 studs e +10% Fragmentos |
| MestreForja | 10 R$ | Vender Agora no HUD e +15% Ouro |
| DobroXP | 25 R$ | XP ×2 |
| DobroOuro | 45 R$ | Ouro ×2 |
| MaisSlotsPet | 65 R$ | +2 slots de pet |
| SorteDivina | 95 R$ | Chance de pets raros ×2 |
| TriploOvoAuto | 180 R$ | Abrir 3x e Auto-Chocar |
| PoderTitanico | 300 R$ | Poder ×2 e +15% crítico |
| ImperadorVIP | 500 R$ | Tag VIP, aura, +50% Ouro/XP, +1 slot e Sala VIP |

**Empilhamento:** `MultOuro = DobroOuro(2) × MestreForja(1.15) × VIP(1.5)` = **3.45x**;
`MultXP = DobroXP(2) × VIP(1.5)` = **3.0x**; capacidade ×2 com MochilaDupla;
slots `3 + upgrade + 2 (MaisSlotsPet) + 1 (VIP)` (teto 7).

## Publicando os passes

1. Acesse `create.roblox.com` → seu experience → **Passes** → **Create Pass**.
2. Crie um passe para cada linha da tabela, com o mesmo nome da coluna `Pass`.
3. Copie o **Game Pass ID** de cada um e cole no campo `GamePassId` correspondente em `src/shared/MonetizationConfig.luau` (hoje todos estão em `0`).
4. Publique o place e ative **Game Settings → Options → Enable Studio Access to API Services** para persistência real.

No Studio, enquanto os IDs estiverem em `0`, use `MonetizationCmd` com `Simular` para ligar/desligar passes em memória.

## Estrutura

```
src/shared/    GameConfig, Economy, MonetizationConfig, ModelFactory
src/server/    DataManager, WorldBuilder, GameServer, MonetizationServer, init.server
src/client/    Hud, Effects, UiTheme, UiIcons, init.client
tools/         capturar_studio.ps1, verificar_handoff.ps1
```

> Rojo: só `.server.luau` e `.client.luau` viram Script/LocalScript; os demais são ModuleScripts.

## Multi-agente

`AGENTS.md` + `PROJECT_STATE.md` são a fonte única de verdade. Pontes: `CLAUDE.md`, `GEMINI.md`,
`.agent/rules/continuidade.md`, `.github/copilot-instructions.md`, `.cursorrules`.
Comandos: `/criar`, `/salvar`, `/py-ferramenta`, `/orquestrar`, `/handoff`.
Auditoria: `tools/verificar_handoff.ps1` e `tools/capturar_studio.ps1`.
