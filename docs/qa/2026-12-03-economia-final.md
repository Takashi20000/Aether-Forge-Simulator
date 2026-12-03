# Laudo QA — Validação Final da Economia (2026-12-03)

**Agente:** `08-revisor-qa` · **Studio:** `💎 Aether Forge Simulator [UPDATE 1]` (placeId 109182943303424)
**Playtest:** iniciado via MCP, mantido em **Play** ao final (a pedido do orquestrador). Place não foi alterado.
**Viewport do Play:** 960×675 · **Personagem:** `Tugossauro`

## Gates (todos passaram)

| Gate | Resultado |
|---|---|
| `rojo sourcemap` | OK |
| `selene src/` | 0 erros / 0 warnings / 0 parse errors |
| `stylua --check src/` | OK (sem diff) |
| `luau-lsp analyze` | **TOTAL: 0** (meta 0) |
| `rojo build` | OK → `build.rbxlx` |

Executado com `tools/ci/verify.ps1` (todos os gates "OK") + `types.ps1` + `lint.ps1`.

## Playtest — RemoteFunction `AetherTeste` + `AetherEvent`

Script `TesteEconomia` (LocalScript em `PlayerGui`, criado via servidor).

```text
[TESTE Vel] nivel=10 WalkSpeed=36
[TESTE Slot] nivel=3
[TESTE Seed] rb=30 gear=5 ups=20/15/10/3
[TESTE Mult] ouro=1.5999999999999999 xp=1 finito=true
[TESTE RebirthCusto] 25000/65000/169000
[TESTE UpgradeCusto] 150/inf
```

| Critério | Esperado | Obtido | Veredito |
|---|---|---|---|
| Velocidade | 10, WalkSpeed ≤ 44 | 10 / 36 | OK |
| SlotPet | 3 | 3 | OK |
| Seed clamp | rb=30, gear=5, ups=20/15/10/3 | idêntico | OK |
| Multiplicadores (3 Golem comum) | ouro ≈ 1.6 aditivo, finito | 1.6 / xp 1 / finito=true | OK — **não** há cascata (não deu 1.728) |
| CustoRebirth | 25000 / 65000 / 169000 | idêntico (2.6^n) | OK |
| CustoUpgrade ("Velocidade") | 150 no nível 0, inf no teto | 150 / inf | OK |

## HUD (auditoria matemática em 960×675, 51 GuiObjects visíveis)

- `[HUD OK]` para a faixa da **PlayerList** (0 colisões).
- **Sobreposição na faixa da Hotbar:** `AetherHud.Botoes` (588,355 · 360×250) e seus filhos `BtVenderAgora`/`Fundo` (588,551 · 352×40). É o painel do canto inferior direito; a regra da matriz dispensa painéis desse canto, e a 1280+ não colide (em 1280 o centro ficaria a 448 px da borda). Já registrado como pendência **P2 nº 8** ("Painel Botoes fica sob o botão de pulo no mobile") — **não bloqueia** esta entrega.

## Avisos no Output (não reprovam)

1. `StudioAccessToApisNotAllowed` (GetAsync, DataStore `AetherForge_v2`) — fallback em memória, esperado.
2. `[DataManager] GetAsync falhou ... API Services` — consequência do item 1.
3. `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (6×) — id **não existe em `src/`**; vem de asset do place, não do código sincronizado pelo Rojo. Sugerir correção do `ContentId` (provavelmente som/imagem trocado por MeshPart ou vice-versa).
4. Plugin `Assistant` mudou de versão (93214a3 → 9062069) — reiniciar Studio.

**Nenhum erro de módulo, nenhum `attempt to index nil`.**

## Observação fora do escopo (para o orquestrador)

O HUD exibiu **Gemas 10K** após o seed de `Gemas = 1000` + seed parcial que não toca em Gemas. Verificar se `AetherTeste("seed")` aplica valor padrão em campos omitidos (ou se é só formatação). Os critérios da tarefa não cobrem Gemas.

## Veredito

**APROVADO** — economia consistente: multiplicadores aditivos e finitos, custos nas curvas documentadas, clamps de seed e de upgrade respeitados.
