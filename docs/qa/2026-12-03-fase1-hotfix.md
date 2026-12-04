# Laudo QA — Fase 1 (hotfixes no `GameServer.luau`)

**Data:** 2026-12-03 · **Agente:** 08-revisor-qa · **Place:** 💎 Aether Forge Simulator [UPDATE 1] (`109182943303424`)
**Playtest:** Play a partir de Edit, 8 s de carga, Studio devolvido em **Edit**.

## Escopo
1. `comprarUpgrade` (`GameServer.luau:1063`): desconta só o custo do saldo bruto, sem reescrever o saldo via `SanitizeNumber`.
2. `esconderCristal`/`mostrarCristal` (`386–448`): cluster some com `Vida <= 0` e volta após `Config.CristalRegen`.

## Teste A — upgrade não zera o saldo — **APROVADO**
`custo Mochila (nível 0) = 200`.

| Caso | Esperado | Observado |
|---|---|---|
| seed 10.000, `Mochila = 0` | 9.800 + Mochila 1 | **9.800, Mochila 1** |
| seed 5.000.000, `Mochila = 0` | 4.999.800 | **4.999.800** (não truncou para 999.800) |
| seed 50, `Mochila = 0` | 50, sem compra | **50, Mochila 0** |

Output: `[TESTE OK] upgrade nao zera o saldo`.
Observação: na 1ª rodada o `seed` sem `Upgrades` herdou `Mochila = 20` e a compra foi recusada (custo do nível 20 > 10.000) — comportamento correto, falha só do harness.

## Teste B — cristal some e volta — **APROVADO**
Alvo correto: `Model Cristal_Z1_1` → BasePart filha de **mesmo nome** (`parteDoCristal`); não existe `Nucleo`.

- `Vida` 10 → 0 em 10 extrações (`cfg.CristalVida = 10`, distância 8,2 < alcance 18).
- Depletado: `visíveis 8 → 0`, `Depleted = true`, `ProximityPrompt.Enabled = false`, `PointLight.Enabled = false`, `ClickDetector.MaxActivationDistance = 0`.
- Após 14 s (`CristalRegen` = 12 s): `visíveis = 8`, `Depleted = false`, `prompt = true`, `luz = true` → `[TESTE OK] cristal some e volta`.

Output: `[CRISTAL] alvo=Cristal_Z1_1 antes=8 restantes=0 depleted=true prompt=false luz=false vida=8->0` e `[TESTE OK] cristal some e volta`.

**Nota de harness:** `Extrair` é recusado quando a mochila está cheia (`GameServer:542`). Com `Fragmentos = 200` (capacidade 200) o cristal ficou em `Vida = 10→8` e o teste falso-negativo. A rodada válida usou `seed { Fragmentos = 0, Upgrades = { Mochila = 50 } }`. Testes futuros devem zerar `Fragmentos` ou aumentar a mochila.

## Output / avisos
- Sem erros de módulo. Avisos esperados: 6× `ContentId: rbxassetid://203785492`, `Assistant plugin version changed`.
- HUD não auditado nesta rodada (escopo restrito aos dois hotfixes).

## Gates
**Nenhum gate foi rodado nesta rodada** — código já certificado pelo `04` (`PROJECT_STATE`: selene 0/0, stylua ok, luau-lsp 0/0, rojo ok).

## Veredito
**APROVADO** — os dois hotfixes da Fase 1 se comportam como especificado. Nenhuma correção aplicada.
