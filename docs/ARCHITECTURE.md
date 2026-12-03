# Arquitetura — estado atual e alvo

## Hoje (v2, funcional)

```text
src/shared/GameConfig.luau        → números do jogo
src/shared/Economy.luau           → fórmulas puras
src/shared/MonetizationConfig.luau→ 11 Game Passes
src/shared/ModelFactory.luau      → peças 3D procedurais
src/server/DataManager.luau       → DataStore + fallback em memória
src/server/WorldBuilder.luau      → mapa procedural (fonte da verdade)
src/server/GameServer.luau        → regras autoritativas (loop completo)
src/server/MonetizationServer.luau→ compras e posse
src/server/init.server.luau       → entrypoint (require(script.GameServer))
src/client/Hud.luau               → HUD e janelas
src/client/Effects.luau           → VFX, câmera, feedback
src/client/UiTheme.luau           → cores/fontes
src/client/UiIcons.luau           → ícones
src/client/init.client.luau       → entrypoint (require(script.Hud/Effects))
```

## Alvo (após migração)

```text
src/server/
├── core/          persistência (ProfileStore), economia, remotes, anti-cheat
├── gameplay/      extração, pets, fusão, rebirth, eventos
└── world/         WorldBuilder, zonas, colisões

src/client/
├── ui/            HUD, menus, componentes
└── gameplay/      input, VFX, câmera, sons

src/shared/
├── config/        balance, pets, rebirth, passes
├── math/          BigNum, NumberFormat
├── world/         definições de zona
└── types/         tipos compartilhados

assets/
├── models/        FBX + previews
├── textures/      SurfaceAppearance
└── sounds/

tests/
├── unit/          BigNum, NumberFormat, economia
└── integration/   compra, rebirth, hatch
```

## Regras de migração

1. **Não reescrever de uma vez.** Cada sprint move um módulo e mantém o jogo jogável.
2. `GameServer.luau` vira composition root: só cria remotes, liga handlers e delega.
3. `DataManager` vira adapter de ProfileStore com fallback em memória.
4. `GameConfig` é a semente de `shared/config/*`; números migram sem mudar de valor.
5. `WorldBuilder`/`ModelFactory` continuam como fallback procedural; FBX entram como `MeshPart`.
6. `Hud.luau` vira `client/ui` com componentes reutilizáveis.

## Decisões técnicas

| Tema | Decisão | Motivo |
|---|---|---|
| UI declarativa | **Fusion** (`elttob/fusion@0.3.0`) quando a UI crescer | mais leve para equipe pequena |
| BigNum | **próprio** (`shared/math/BigNum.luau`) com testes | evitar dependência sem manutenção |
| Replicação | **RemoteEvents + Attributes** no MVP | simplicidade; Replica só se necessário |
| Persistência | **ProfileStore** na migração | session locking e autosave |
| Mundo | procedural primeiro | Studio MCP não importa FBX |

## Dívida técnica

- `GameServer.luau` tem ~36 KB e concentra domínios demais.
- Sem BigNum, sem pity, sem session locking.
- Assets Blender exportados mas não usados.
- `GamePassId = 0` nos 11 passes.
