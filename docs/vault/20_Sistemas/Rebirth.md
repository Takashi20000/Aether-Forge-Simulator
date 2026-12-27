---
id: rebirth
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v264
atualizado_em: 2026-12-27
arquivos_fonte: [src/shared/GameConfig.luau:269-281, src/shared/Economy.luau:270-318, src/server/core/RebirthService.luau, src/client/Hud.luau:986-1050, src/client/Hud.luau:1985-2001, src/client/Hud.luau:5393-5402, src/client/Hud.luau:7564-7600, src/client/Hud.luau:8088-8158]
tags: [sistema, gameplay]
---

# Rebirth

Fontes: `src/shared/GameConfig.luau:269-281`, `src/shared/Economy.luau:270-318`, `src/server/core/RebirthService.luau:10-53`.

## Fórmulas (Híbrido v265, aplicado em 26/12/2026)

- **Requisito de nível:** `10 + 5 * n` (`Config.Rebirth.Nivel + n * Config.Rebirth.NivelPorRebirth`; n = rebirths atuais).
- **Requisito de ouro:** `floor(10000 * 3,0^n)` para `n <= 10`; `floor(10000 * 3,0^10 * 1,8^(n-10))` para `n > 10` (teto `9e15`; `CustoRebirth(30) = 75.277.060.034.197`, abaixo do teto).
- **Máximo:** 30 rebirths.
- **Recompensa imediata do próximo rebirth:** multiplicador `1 + 0,5 * (n + 1)` (cumulativo no ouro/XP: `1 + 0,50 * rebirths`) e **Gemas = `10 + 5 * n`** — tudo lido de `Config.Rebirth` via `Economy.RequisitosRebirth`/`Economy.RecompensasRebirth` (fonte única).

## O que o reset faz (`RebirthService.Executar:34-53`)

- Zera/restaura: Ouro, Fragmentos, Nível = 1, XP, GearTier = 1 e Zona = 1.
- **Preserva:** Gemas, upgrades, pets, runas, missões, presentes coletados, códigos resgatados e VIP.
- Zona 3 exige nível 15, 50.000 ouro **e 1 rebirth** (`GameConfig.Zonas`; ver [[Santuario de Eter e Meteoro]]).
- Ação de rede: `AetherEvent {acao="Rebirth"}`; requisitos revalidados no servidor.

## Limite e HUD (v3, 27/12/2026)

- No teto (`MaxRebirths = 30`), `RebirthService.PodeExecutar` rejeita (`rebirths >= MaxRebirths`); o HUD mostra `Falta: Limite de 30 Rebirths atingido`, `BtRebirth` `REBIRTH MÁXIMO` (`Interactable=false`) e o card lateral `REBIRTH MÁXIMO` / `Limite de 30 atingido`.
- `src/client/Hud.luau` lê `Config.Rebirth.BonusPorRebirth` (sem literal `0.5`) em `atualizarPlacaRebirth`, na comparação do modal e no resumo `ResumoRebirth` (texto único, 2 linhas no 667×375). Evidência: `docs/auditoria/revisao-hud-v265.md` §8.

## Ligações

- [[Mineracao e Extratores]] · [[Loja e Monetizacao]] · [[Diario e Colecao]] · [[MOC - Sistemas de Gameplay]]
- Nota legada: [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]]
