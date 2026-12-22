---
id: arquitetura-e-sistemas
tipo: mapa
dominio: arquitetura
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/server/GameServer.luau, src/client/UiTheme.luau, src/shared/GameConfig.luau]
tags: [aether-forge, arquitetura, sistema]
---

# 01 - Arquitetura e Sistemas

Mapa resumido do estado real do repositorio (v263 + tooling). O roteamento do Rojo esta em `default.project.json`: `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`, `src/client` → `StarterPlayer.StarterPlayerScripts.Client`, alem de `assets/Assets3D.rbxm` e `assets/MapaFixo.rbxm`.

> [[docs/ARCHITECTURE|docs/ARCHITECTURE.md]] descreve o estado antigo e o alvo da migracao (alguns nomes ja mudaram). A fonte da verdade e o codigo em `src/`.

## 1. Shared (`src/shared`) — regras puras e dados

- **Configuracao central:** `GameConfig.luau` (zonas, cristais, Gear, Ovos, pets, Upgrades, Rebirth, VIP, Runas, Meteoro, Eter, missoes, presentes, codigos) e `MonetizationConfig.luau` (11 Game Passes + `Stack` de multiplicadores).
- **Economia:** `Economy.luau` — funcoes puras de XP, patente, multiplicadores de pets/rebirth, roleta de pets, custo de upgrades, requisitos/recompensas de Rebirth, HP e fragmentos de cristais, gate de tier.
- **Matematica:** `math/BigNum.luau` — abreviacao de numeros grandes; usado tambem por `UiTheme.numero`.
- **Configs de dominio (`src/shared/config/`):**
  - `AdminConfig.luau` — abas, recursos, presets, limites e whitelist do Painel ADM (OP `186553542` + admins fixos).
  - `BoostConfig.luau` — 10 pocoes de boost.
  - `DiarioConfig.luau` — catalogo de pets descobertos + marcos (derivado de `GameConfig.Ovos`).
  - `IconsConfig.luau` — gerado por `tools/pipeline_icones_gemini.py`; 72 chaves com `rbxassetid://` reais.
  - `PlayerStats.luau` — calculo e aplicacao de WalkSpeed no Humanoid.
  - `QuestConfig.luau` — 3 capitulos lineares + pool de 8 diarias.
  - `RoletaConfig.luau` — 8 fatias, pesos e precos da Roleta da Sorte.
- **Mundo e modelos:** `ModelFactory.luau` (props proceduralmente gerados), `world/Blueprint.luau` (layout, estacoes, jazidas, meteoros e validacao geometrica), `world/Assets3D.luau` e `world/WorldRefs.luau` (resolve pastas `MapaFixo`/`AetherForge`).
- **Tipos:** `types/PlayerStats.luau`.

## 2. Server (`src/server`) — autoridade

- `init.server.luau` → `require(script.GameServer)`, o composition root em uso.
- `GameServer.luau` — loop autoritativo: extração, venda, upgrades, ovos/pets, rebirth, eventos e remotes.
- `DataManager.luau` — persistencia (DataStore + fallback em memoria).
- `MonetizationServer.luau` — compras e posse dos Game Passes.
- `WorldBuilder.luau` — mapa procedural/fallback e montagem do mundo.
- **Servicos em `core/`:** `AdminService.luau` (valida e aplica acoes do painel ADM), `BoostService.luau`, `QuestService.luau`, `RebirthService.luau`, `RoletaService.luau`.

## 3. Client (`src/client`) — HUD, input e efeitos

- `init.client.luau` — entrypoint; `Hud.luau` — HUD/menus (arquivo grande, ~7,3 mil linhas), `Effects.luau` — VFX/camera/feedback.
- **Tema e icones:** `UiTheme.luau` (cores, gradientes, botoes, `numero`, `nomePet`), `UiIcons.luau` (ImageLabel 28 px via `IconsConfig` com fallback desenhado), `Sons.luau` (9 sons locais `rbxasset://` em dois canais).
- **Estado local:** `Preferencias.luau`, `ClientAnimationController.client.luau` (**nao tocar sem entrega aprovada de animacoes**).
- **UI (`ui/`):** `AlertPopupController.luau`, `CustomPromptController.luau`, `DiarioPanel.luau`, `IconeTexto.luau`, `SantuarioEterPanel.luau`.
- **Gameplay/UI controllers (`gameplay/`):**
  - `AdminBootstrap.client.luau`, `AdminController.luau`, `AdminPanel.luau`;
  - `AutoHatchController.luau`, `EggHatchBootstrap.client.luau`, `EggHatchController.luau`;
  - `EterController.luau`, `PortalController.luau`, `RoletaController.luau`.
- `Hud.luau` concentra `aplicarLayoutResponsivo()` (safe zones PC/console/mobile), fabricas de painel/botao e a pilha de topo (`BarraTopo` → `Anuncio` → `Guia` → `Chips` → `Alerta`).

## 4. Fluxo de dados (resumo)

```text
Configs/GameConfig/Economy (shared, puro)
        │
        ├── GameServer + core/* (autoridade, remotes)
        │        └── DataManager (save/load + fallback memoria)
        │
        └── Hud/UiTheme/UiIcons + gameplay controllers (cliente)
                 └── Effects/Sons/Preferencias (apresentacao local)
```

- O cliente nunca decide recompensa: controllers so enviam intencoes e renderizam estado replicado.
- `WorldRefs` abstrai o caminho das estacoes para funcionar tanto no mapa fixo (`MapaFixo.Estacoes`) quanto no classico (`AetherForge.Estacoes`).
- `AdminService` valida aba/whitelist/limites antes de aplicar; a UI nasce de `AdminConfig`.

## 5. Ferramentas e gates

- `tools/ci/verify.ps1` → `rojo sourcemap`, `selene`, `stylua --check`, `luau-lsp analyze`, `rojo build`.
- `tools/verificar_handoff.ps1` → checagens de documentacao/estado.
- `tools/pipeline_icones_gemini.py` gera `IconsConfig.luau` a partir dos PNGs aprovados.
- Pipelines novos: [[docs/tooling/pipeline-blender|Blender]], [[docs/tooling/pipeline-figma|Figma]], [[docs/tooling/pipeline-sfxmint|SFXMint]].

## 6. Divida tecnica conhecida

- `GameServer.luau` ainda concentra dominios demais; alvo e separar em modulos de gameplay.
- Persistencia alvo com session locking (ProfileStore) ainda pendente de vendorizacao; hoje ha fallback em memoria.
- `Sons.luau` usa apenas sons locais do Roblox; os sons CC0 do SFXMint aguardam chave e upload.
- `Loja > Moedas` sem Developer Products reais (placeholders `EM BREVE`).
- `docs/ARCHITECTURE.md` e `docs/ROADMAP.md` sao documentos de intencao; conferir sempre o codigo atual.
