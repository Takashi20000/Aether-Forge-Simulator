---
id: ERR-028
tipo: erro
dominio: arquitetura
gravidade: alta
data: 2026-12-24
commit: 723624e
status: resolvido
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [src/server/GameServer.luau, src/server/MonetizationServer.luau, src/server/DataManager.luau, src/shared/config/PlayerStats.luau, src/shared/Economy.luau, tests/bugfix-spawn-meteoro.spec.luau]
tags: [bug, spawn, pets, velocidade, qa]
---

# ERR-028 - Spawn inicial sem velocidade e pets ate o primeiro reset

- **Domínio:** arquitetura · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-24 · **Commit de referência:** `723624e` (base do bugfix pós-F12)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## Sintoma

Ao entrar no jogo, o `WalkSpeed` e os pets já equipados no perfil só passavam a valer depois de morrer/resetar o personagem. Um perfil com 2 pets equipados e `Upgrades.Velocidade = 2` abria com velocidade/base e sem modelos de pets no mundo; após o reset, voltavam. O join também chamava `aoEntrar` duas vezes (PlayerAdded + varredura de `GetPlayers`), gerando um segundo aviso de `GetDataStore` e conexões duplicadas.

## Causa raiz

Em `src/server/GameServer.luau`, `aoEntrar` (HEAD linha 3581) aguardava `DataManager.carregar` e `Monetization.carregar` antes de conectar `CharacterAdded`; quem nascia durante essas esperas perdia o listener, e o fallback só chamava `aposPersonagem` (sem velocidade nem pets). O `task.defer(aplicarStats)` rodava antes de `Monetization.carregar` terminar, então o `PassoVeloz` ainda não existia no cálculo. `reconstruirPets` só existia dentro do listener perdido. `MonetizationServer` não avisava ninguém quando o cache de passes carregava/mudava. Além disso, `WalkSpeed` ficava embutido em `aplicarStats` (sem função pura testável), e `CharacterAdded` no Roblox dispara antes de o modelo entrar no Workspace (`Parent == nil`): a primeira versão da correção retornava nesse estado e causou regressão no respawn (velocidade 16, sem tool/patente).

## Correção aplicada

- `PlayerStats.WalkSpeed(dados, bonusVelocidade, passoVeloz?)` puro: base 16 + 2/nível, ×(1+bônus) com teto 2,5, ×1,3 de `PassoVeloz`, clamp 0..44 e sanitização de NaN/inf; `DataManager.AplicarStats(jogador, passoVeloz?)` repassa o passe.
- `MonetizationServer.aoMudar(ouvinte)` + `notificarOuvintes` após carga, ativação e compra de passe; `GameServer` registra ouvinte que reaplica velocidade, pets e sincronização.
- `Economy.ReconciliarPetsEquipados(Pets, PetsEquipados)` idempotente (remove órfãos/duplicatas; lista vazia continua vazia — não auto-equipa o inventário e respeita `Desequipar Todos`). `sincronizarPetsEquipados` reconcilia e recria apenas os pets salvos; pets dão Ouro/XP e não alteram `WalkSpeed`; a Runa de Velocidade atua só no cooldown de mineração.
- `aguardarPersonagemNoMundo` (espera até 10 s o modelo virar descendente do Workspace) + `prepararPersonagem` idempotente (marca `AetherPreparado` antes dos awaits, recria patente/VIP/rastro/tool se faltarem e sempre aplica velocidade, pets e sincronização) + listener único de `CharacterAdded` com fallback para personagem já existente e defer pós-carga.
- Guard `entrando[userId]` em `aoEntrar`/`PlayerRemoving` elimina a chamada dupla e o segundo aviso de DataStore.
- `AetherTeste` ganhou os setores `PetsEquipados`/`Runas` e reaplica velocidade/pets/sincronização ao final do seed.

## Evidência

- 17 testes Lune novos (total 77/77), incluindo `PlayerStats.WalkSpeed` determinístico (antes/depois de reset, bônus, `PassoVeloz`, cap) e `ReconciliarPetsEquipados` idempotente.
- Play real sem reset: seed com 2 pets e `Upgrades.Velocidade = 2` → `WalkSpeed = 20`, `Equipados: 2 / 3`, 2 modelos `Pet_*`; ligar `PassoVeloz` → `WalkSpeed = 26` e `Equipados: 2 / 5` na hora; seed repetido manteve 2 modelos (`petParts = 2`).
- Após morte/reset: `WalkSpeed = 26`, `AetherPreparado = true`, `Patente`/`RastroPassoVeloz`/`AuraVIP` e tool no Backpack restaurados, 2 pets sem duplicatas.
- Print `bugfix_spawn_sem_reset.png` (1280×720, `.opencode/screenshots/tour/`); console final só com os 2 avisos esperados de DataStore local.

## Regra preventiva

Na próxima vez, conecte `CharacterAdded` após o personagem entrar no Workspace, centralize velocidade/pets em funções puras e reaja a cargas de GamePass e fallback de personagem existente.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[Auditoria Mega Refino v265]] · [[ERR-029 - Meteoro mineravel sem extrator na mao e brechas no validador]] · [[WIN-021 - Validador puro de mineracao e reconciliacao idempotente com Play real]]
