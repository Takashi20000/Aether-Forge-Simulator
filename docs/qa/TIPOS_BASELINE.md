# Baseline de erros de tipo (luau-lsp)

- **Data:** 2026-12-03
- **Status:** **ZERADO — 0 erros em `src/`**
- **Comando:** `luau-lsp analyze --sourcemap=sourcemap.json --definitions=tools/ci/globalTypes.d.luau src/`
- **Atalho:** `powershell -ExecutionPolicy Bypass -File tools/ci/types.ps1`

## Histórico

| Momento | Erros | Distribuição |
|---|---:|---|
| Bootstrap da fábrica | 45 | `Hud.luau` 21 · `GameServer.luau` 16 · `Economy.luau` 8 |
| Sprint 1 (tipos) | **0** | — |

## O que foi corrigido

### `src/client/Hud.luau` (21 → 0)
- `estilizar(b: GuiButton)` → `estilizar(b: TextButton)`; `TextColor3`/`Font` existem no tipo.
- `Hud.monetizacao`: guarda de `FindFirstChild` + `IsA("TextButton")` antes de ler `Text`/`BackgroundColor3`.
- `Hud.atualizar`: casts locais `:: any` **comentados** para filhos acessados por nome (`BarraTopo`, `Lateral`, janelas).
- `lista` mantém tipo forte `ScrollingFrame`.

### `src/server/GameServer.luau` (16 → 0)
- Indexação dinâmica (`hrp.Patente`, `m.Etiqueta`, `estacoes.Forja`, ...) trocada por `FindFirstChild`.
- `corpo.Parent` com guarda de `nil`.
- `barreira`/`portais`/`nucleo` com `IsA("BasePart")` antes de `Touched`/`Rotation`.

### `src/shared/Economy.luau` (8 → 0)
- `export type PetInfo` e `PetOvo = PetInfo & { Chance: number }`.
- `Economy.Pet(nome: string): PetInfo?`.
- `SepararChave` com narrow de `string.match` e fallback `"Normal"`.
- `ProximoEstagio` com `local estagios: { string }`.
- `Multiplicadores` com `local rb: number`.

## Regra do gate

`tools/ci/verify.ps1` e o CI agora exigem **0** erros (`-MaxTypeErrors 0`).
Não reintroduza `:: any` sem comentário curto explicando o acesso dinâmico.
