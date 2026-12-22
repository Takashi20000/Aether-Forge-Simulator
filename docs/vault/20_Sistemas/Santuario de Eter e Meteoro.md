---
id: santuario-eter-meteoro
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau:274-310, src/server/GameServer.luau:1020-1163,1860-1931,2994-2999, src/client/ui/SantuarioEterPanel.luau, src/client/gameplay/EterController.luau, docs/gdd/eter-instavel.md]
tags: [sistema, gameplay]
aliases: ["Santuário de Éter e Meteoro"]
---

# Santuário de Éter e Meteoro

Fontes: `src/shared/GameConfig.luau:274-310`, `GameServer.luau:1020-1163,1860-1931,2994-2999`, `SantuarioEterPanel.luau`, `EterController.luau`, `docs/gdd/eter-instavel.md`.

## 1. Santuário de Éter (Cristal de Éter Instável)

| Parâmetro | Valor |
|---|---|
| Zona / posição | Zona 2 (Vale Esmeralda), `(0, 1.6, 300)` |
| Primeiro atraso | 45 s |
| Intervalo | 150 s |
| Vida | 75 s (aviso 15 s) |
| HP | 1.800 |
| Tier mínimo do extrator | 3 |
| Recompensa base | 300 fragmentos + 400 Ouro |
| Buff | Dano de extração x1,5 por 45 s |
| Exceção | Quebrar o cristal adia o próximo ciclo em 150 s; colapso sem prêmio |

- Estado público replicado em `ReplicatedStorage.EterStatus` (atributos `Ativo`, `Restante`, `Vida`, `MaxVida`, `Zona`); UI le esses atributos.
- O extrator Etéreo tem bônus específico na Zona 2 (raio 15, cooldown 0,50 s, +0,5 fragmentos, +15% crítico, +15% por tier).

## 2. Meteoro

| Parâmetro | Valor |
|---|---|
| Ciclo | 180 s; alerta 3 s |
| Raio de queda | 9 studs |
| Tamanho | 6–8 |
| HP | 3.000 |
| Recompensas | 500 Ouro, +5 fragmentos (x poder x5), 2 Gemas, buff x2 por 60 s, 15% de pet exclusivo |
| Escala por zona | multiplicador `{1, 1.5, 2}` nas recompensas |

- Dano por golpe: `dano * clamp(Poder, 1, 3) * 100` (10–30 golpes); contribuintes recebem recompensa proporcional ao poder do Gear.
- Frenesi admin: `{Duracao=15s, x2, Cooldown=120s}`; Frenesi global x2 ou x5 por 1–30 min via admin.
- Ações admin legadas (`DispararMeteoro`, `Frenesi`) revalidam `AdminService.PodeAdmin` (ver [[Painel ADM]] e [[Seguranca e Anti-Exploit]]).

## Ligações

- [[Rebirth]] · [[Mineracao e Extratores]] · [[Mapa de Telas e Modais]] · [[MOC - Sistemas de Gameplay]]
- Nota legada: [[docs/vault/05 - Pets e Mundo|05 - Pets e Mundo]]
