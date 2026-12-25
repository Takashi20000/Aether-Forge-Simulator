---
id: ERR-029
tipo: erro
dominio: arquitetura
gravidade: alta
data: 2026-12-24
commit: 723624e
status: resolvido
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [src/shared/ValidacaoMineracao.luau, src/server/GameServer.luau, tests/bugfix-spawn-meteoro.spec.luau]
tags: [bug, mineracao, meteoro, anti-exploit, qa]
---

# ERR-029 - Meteoro mineravel sem extrator na mao e brechas no validador

- **Domínio:** arquitetura · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-24 · **Commit de referência:** `723624e` (base do bugfix pós-F12)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## Sintoma

Era possível extrair o Meteoro sem o Extrator equipado na mão: com o extrator apenas no Backpack ou por `AetherEvent:FireServer("Extrair", parte)` o HP caía e a recompensa era creditada. Os cristais comuns e o `CristalEterInstavel` já exigiam Tool no Character via `Character:FindFirstChildOfClass("Tool")`, mas a validação era inline/duplicada e tinha brechas: não checava jogador vivo, expiração (`Tempo` do Éter) nem consumia cooldown só depois dos gates — `agoraCooldown` gravava antes da checagem de raridade/tier.

## Causa raiz

`danificarMeteoro` (HEAD linha 2016) só checava o HumanoidRootPart e lia o atributo `HP`; não validava Tool/extrator, tier, vida do jogador ou cooldown. `extrair` (HEAD linha 1286) repetia a checagem de Tool no corpo da função, sem helper compartilhado e sem `jogadorVivo`/`TempoRestante`. `agoraCooldown` (HEAD linha 730, chamado na linha 1371) mutava o cooldown antes dos gates de raridade. O handler `AetherEvent "Extrair"` mandava qualquer Instance para `extrair`, e não havia teste unitário cobrindo o fluxo. O Meteoro ficava acessível por ProximityPrompt/ClickDetector e pelo remote sem passar por extrator.

## Correção aplicada

- Novo `src/shared/ValidacaoMineracao.luau` puro (sem APIs Roblox): `EhExtrator`, `SelecionarFerramenta(naMao, naMochila)` (considera só Tools parentadas no Character; mochila é ignorada de propósito) e `Validar(estado)` na ordem `sem_perfil`, `jogador_morto`, `sem_extrator`, `extrator_invalido` (inclui Tier diferente do `GearTier`), `alvo_inativo` (HP ≤ 0, `Tempo` expirado ou `Depleted`), `fora_alcance` e `cooldown`.
- `GameServer` centraliza adaptadores `ferramentaNaMao`, `jogadorVivo` e `tempoDesdeUltimo`; `extrair` e `danificarMeteoro` usam o mesmo validador puro e só gravam `cooldowns[userId]`/`cooldownMeteoro[userId]` depois de aprovar todos os gates.
- `AetherEvent "Extrair"` roteia parte/descendente de `meteorAtual` para `danificarMeteoro`; alertas `alertarSemExtrator` (Aviso + `AetherFx` `Alerta` com `Motivo = "SemExtrator"`) mostram `"Equipe seu Extrator na mão para minerar o meteoro!"` nos cristais e no meteoro. Prompt E/toque mobile e ClickDetector seguem funcionando; dano (`Economy.PoderMeteoro`) e recompensas não mudaram.

## Evidência

- 17 testes Lune novos (total 77/77): 13 de `ValidacaoMineracao` (sem ferramenta, só no Backpack, outra Tool, extrator válido no Character, tier errado, fora de alcance, jogador morto, HP zero, expirado/inativo, Éter dentro do tempo, cooldown, sem perfil), 2 de `PlayerStats.WalkSpeed` e 2 de `ReconciliarPetsEquipados`.
- Play real sem extrator na mão (só no Backpack): tecla E no prompt → toast `⚠️ Equipe seu Extrator na mão para minerar o meteoro!` + banner `⛏️ Equipe o Extrator (slot 1)`, HP 3000 intacto e Ouro/Gemas/Fragmentos/XP intactos; exploit remoto 4× `AetherEvent:FireServer("Extrair", part)` → HP 3000 e zero recompensa.
- Com extrator equipado via `Humanoid:EquipTool`: E → HP 3000→2900; com HP de teste 100, novo E → meteoro destruído e recompensa `+1000 Ouro`, `+4 Gemas`, `+50 Fragmentos`, `+100 XP` (nível 1→2).
- Prints `bugfix_meteoro_sem_extrator.png` e `bugfix_meteoro_com_extrator.png` (1280×720, `.opencode/screenshots/tour/`); console final só com os 2 avisos esperados de DataStore local.

## Regra preventiva

Na próxima vez, valide toda mineração (cristal, Éter, meteoro) por um helper puro único (Tool no Character, vivo, alvo ativo, alcance, cooldown) antes de mutar estado e teste o remote direto.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[Auditoria Mega Refino v265]] · [[ERR-028 - Spawn inicial sem velocidade e pets ate o primeiro reset]] · [[WIN-021 - Validador puro de mineracao e reconciliacao idempotente com Play real]] · [[Mineracao e Extratores]] · [[Santuario de Eter e Meteoro]]
