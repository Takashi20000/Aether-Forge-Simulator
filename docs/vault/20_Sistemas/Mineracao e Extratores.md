---
id: mineracao-extratores
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/shared/ValidacaoMineracao.luau, src/server/GameServer.luau]
tags: [sistema, gameplay]
aliases: ["Mineração e Extratores"]
---

# Mineração e Extratores

Fontes: `src/shared/GameConfig.luau:86-178`, `src/shared/Economy.luau:284-314`, `src/server/GameServer.luau:1182-1438`.

## 1. Extratores (Gear, 5 tiers)

| Tier | Nome | Dano | Cooldown | Desbloqueio | Custo |
|---:|---|---:|---:|---|---:|
| 1 | Extrator Enferrujado | 8 | 0,90 s | nível 1 | 0 |
| 2 | Broca de Quartzo | 18 | 0,80 s | nível 3 | 400 |
| 3 | Lança de Plasma | 42 | 0,70 s | nível 5 | 3.000 |
| 4 | Manopla Estelar | 100 | 0,62 s | nível 10 | 12.000 |
| 5 | Núcleo Singularidade | 240 | 0,55 s | nível 15 | 50.000 |

- Piso de cooldown: **0,55 s**. Runa de Velocidade reduz 25%; extrator na mao reduz 15%; boosts de velocidade dividem o cooldown.
- Alcance base 13; extrator na mao 15; Ima Etéreo 35.
- Crítico: 20% de chance, dano x3, ponto fraco alterna em janela de 1,2 s (fase < 0,2 ou > 0,8; tolerância 0,22 s). Combo: max 10, janela 3 s, -5% cooldown por combo até -15%; marcos 10/25/50 geram +3/+8/+20 fragmentos x zona.

## 2. Zonas, cristais e raridades

| Zona | Nome | Base HP / Fragmentos | Cristais | Tier mínimo (C/R/E/L) |
|---:|---|---:|---:|---|
| 1 | Clareira Inicial | 90 / 5 | 18 | 1 / 2 / 2 / 3 |
| 2 | Vale Esmeralda | 300 / 45 | 16 | 2 / 3 / 3 / 4 |
| 3 | Núcleo Abissal | 1.400 / 380 | 18 | 4 / 4 / 5 / 5 |

- Raridade multiplica HP/fragmentos: Comum x1,0 · Raro x1,8 · Épico x3,0 · Lendário x4,5; escala sorteada 0,75–1,45 (mínimo 0,25).
- `HP = floor(BaseHP_zona * MultRaridade * escala)`; `Fragmentos = floor(BaseShards_zona * MultRaridade * escala^1.25)`.
- Distribuição por hash do nome: Comum 60% · Raro 25% · Épico 12% · Lendário 3%. Respawn 12 s.
- Modo Etéreo (Zona 2, Nível >= 5): +50% fragmentos e +15% crítico.

## 3. Validação compartilhada (bugfix pós-F12)

- `src/shared/ValidacaoMineracao.luau` (puro) é usado por cristais comuns, `CristalEterInstavel` e Meteoro: exige extrator válido (`AetherTool` + `Tier = GearTier`) parentado no `Character` (Tool só no Backpack é rejeitada), jogador vivo, alvo ativo/ dentro do `Tempo`, distância e cooldown; o cooldown só é gravado depois de aprovar todos os gates.
- Sem extrator o servidor não altera HP nem paga recompensa e envia `Aviso` + `AetherFx Alerta` (`Motivo = "SemExtrator"`), exibido pela HUD como toast + banner `⛏️ Equipe o Extrator (slot 1)`; prompt E/toque mobile continua nativo (`ProximityPrompt`/ClickDetector).
- Evidência: [[ERR-029 - Meteoro mineravel sem extrator na mao e brechas no validador]], [[WIN-021 - Validador puro de mineracao e reconciliacao idempotente com Play real]] e prints `bugfix_meteoro_*.png`.

## 4. Ligações

- [[Mochila e Venda (Forja)]] · [[Seguranca e Anti-Exploit]] · [[MOC - Sistemas de Gameplay]]
- Nota legada: [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]]
