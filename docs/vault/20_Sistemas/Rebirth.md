---
id: rebirth
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau:255-262, src/shared/Economy.luau:212-237, src/server/core/RebirthService.luau]
tags: [sistema, gameplay]
---

# Rebirth

Fontes: `src/shared/GameConfig.luau:255-262`, `src/shared/Economy.luau:212-237`, `src/server/core/RebirthService.luau:10-53`.

## Fórmulas

- **Requisito de nível:** `10 + 5 * n` (n = rebirths atuais).
- **Requisito de ouro:** `floor(10000 * 2.6^n)`.
- **Máximo:** 30 rebirths.
- **Recompensa imediata do próximo rebirth:** multiplicador `1 + 0,5 * (n + 1)` (cumulativo no ouro/XP: `1 + 0,50 * rebirths`) e **Gemas = `10 + 5 * n`**.

## O que o reset faz (`RebirthService.Executar:34-53`)

- Zera/restaura: Ouro, Fragmentos, Nível = 1, XP, GearTier = 1 e Zona = 1.
- **Preserva:** Gemas, upgrades, pets, runas, missões, presentes coletados, códigos resgatados e VIP.
- Zona 3 exige nível 15, 50.000 ouro **e 1 rebirth** (`GameConfig.Zonas`; ver [[Santuario de Eter e Meteoro]]).
- Ação de rede: `AetherEvent {acao="Rebirth"}`; requisitos revalidados no servidor.

## Ligações

- [[Mineracao e Extratores]] · [[Loja e Monetizacao]] · [[Diario e Colecao]] · [[MOC - Sistemas de Gameplay]]
- Nota legada: [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]]
