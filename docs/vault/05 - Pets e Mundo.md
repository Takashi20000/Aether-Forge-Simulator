---
id: pets-e-mundo
tipo: referencia
dominio: gameplay
status: historico
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/shared/world/Blueprint.luau]
tags: [aether-forge, pets, mundo, eventos, sistema, historico]
---

# 05 - Pets e Mundo

> [!aether-rule] Nota legada preservada (status: histórico)
> Este arquivo foi substituído pela [[000 - Home Aether Forge|Home Aether Forge v2.1]] e pelos MOCs. Mantido como histórico; não é rota principal.

Resumo dos dados reais de `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/shared/world/Blueprint.luau` e configs relacionados. Economia de gemas/ouro/upgrades fica em [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]].

## 1. Ovos e pets

Nomes exibidos usam acentuacao via `UiTheme.nomePet`; as chaves internas no código são ASCII.

| Ovo | Preço | Pet | Raridade | Chance | Ouro | XP |
|---|---:|---|---|---:|---:|---:|
| Ovo de Pedra | 100 | Golem de Rocha | Comum | 0,65 | 1,2 | 1 |
| | | Cristalito | Raro | 0,25 | 1,5 | 1 |
| | | Guardião de Magma | Épico | 0,08 | 2,0 | 1 |
| | | Tita Ancestral (Titã) | Lendário | 0,02 | 3,0 | 1 |
| Ovo Cristalino | 1.000 | Sprite Azul | Comum | 0,60 | 2,2 | 1,2 |
| | | Prisma Vivo | Raro | 0,28 | 3,0 | 1,4 |
| | | Fênix de Quartzo (Fênix) | Épico | 0,10 | 4,5 | 1,7 |
| | | Dragão Prismatico (Dragão) | Lendário | 0,02 | 7,0 | 2,2 |
| Ovo Cósmico | 10.000 | Orbe Astral | Comum | 0,55 | 6,0 | 1,8 |
| | | Cometa | Raro | 0,30 | 9,0 | 2,3 |
| | | Nebulosa | Épico | 0,12 | 14,0 | 3,0 |
| | | Entidade Celestial | Lendário | 0,03 | 25,0 | 4,5 |

- **Exclusivo:** `Fragmento Estelar` (Lendário, 30 Ouro, 5 XP).
- **Raridades e faixas de multiplicador:** Comum 1,15–1,35; Incomum 1,45–1,75; Raro 1,9–2,4; Épico 2,6–3,5; Lendário 3,8–5,2; Mítico 6–8,5. `Economy.MultiplicadorPet` limita o Ouro do pet a faixa da raridade.
- **Sorteio (`Economy.RolarPet`):** pesos são as chances da tabela; com Runa da Sorte ativa (ou efeito de sorte), pesos de raridades diferentes de Comum dobram. O Game Pass `Sorte Divina` dobra chance de raros/lendarios na loja (consta em `MonetizationConfig`).
- **Fusão:** 3 pets iguais viram 1 do próximo estágio (`Normal` → `Dourado` → `Etereo`); multiplicadores 1× / 1,65× / 2,5× sobre o multiplicador base da raridade. Chave do inventário: `Nome|Estagio`.
- **Limites:** 3 slots equipados base; +1 por upgrade de slot (max 3 upgrades) e +2 do Game Pass `Mais Slots de Pet`; teto 6 normal / 8 com passe. Inventário base 25 (+5 por upgrade de Espaço do Inventário, max 15) até 100/200 com passe.
- **Diário:** 12 pets únicos no catálogo (3 ovos × 4), com marcos de recompensa (ver nota de economia). Ovo Cósmico custa 10.000 de ouro.

## 2. Zonas e mapa

| Zona | Nome | Desbloqueio | Centro | Mult. ouro | Cristais | Base HP / Fragmentos |
|---:|---|---|---|---:|---:|---|
| 1 | Clareira Inicial | nível 1, 0 ouro, 0 rebirth | (0, 0, 0) | 1× | 18 | 90 / 5 |
| 2 | Vale Esmeralda | nível 5, 2.500 ouro, 0 rebirth | (0, 0, 300) | 4× | 16 | 300 / 45 |
| 3 | Núcleo Abissal | nível 15, 50.000 ouro, 1 rebirth | (0, 0, 600) | 15× | 18 | 1.400 / 380 |

- Ilhas com raio 190 studs, centros separados por 300 studs em Z. Portais: `Portal do Vale` (Zona 2) em (0,7,150) e `Portal Abissal` (Zona 3) em (0,7,450).
- **Estações por zona** (arco civico em `Blueprint.luau`, raio 92 a partir do centro): Forja, Bancada, Fusão, Altar de Rebirth e Ovo (`OvoPedra`, `OvoCristalino`, `OvoCosmico`).
- **Pontos do mundo:** PracaCentral, SalaVIP em (0, 0, -162), Casas 1–7, pontes entre ilhas, jazidas de cristal por zona, obeliscos na Zona 3 e 3 discos de risco de meteoro (um por zona).
- **Cristais:** HP e fragmentos escalam por zona, raridade (Comum 1,0 / Raro 1,8 / Épico 3,0 / Lendário 4,5) e escala sorteada; Tier mínimo do extrator por zona/raridade (Z1 1/2/2/3; Z2 2/3/3/4; Z3 4/4/5/5). Detalhe numérico em [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]].

## 3. Eventos de mundo

### Meteoro (`GameConfig.Meteoro`)

- Ciclo: a cada 180 s, alerta de 3 s, raio de queda 9, tamanho 6–8, vida 3.000, posição (0, 45, 30).
- Recompensas: 500 de ouro, +5 de bônus de fragmentos, 2 gemas, **15% de chance de pet**, buff de multiplicador 2× por 60 s.
- Escala por zona: raio 55 studs e multiplicador de recompensa `{1, 1.5, 2}` para Zonas 1–3.
- No Blueprint existem 3 discos de risco (um por zona), validados contra jazidas/estacoes.

### Santuário de Éter / Cristal de Éter Instável (`GameConfig.Eter`)

- Evento da **Zona 2** (Vale Esmeralda), no Santuário de Éter; posição (0, 1.6, 300).
- Tempo: primeiro atraso 45 s, intervalo 150 s, duração 75 s, aviso de queda 15 s.
- Cristal com 1.800 de HP, tier mínimo de extrator 3; recompensa 300, bônus de ouro 400 e buff de dano de extração 1,5× por 45 s.
- O extrator Etéreo tem bônus específico na Zona 2 (raio 15, cooldown 0,50 s, +0,5 fragmentos, +15% crítico, +15% por tier). UI em `src/client/ui/SantuarioEterPanel.luau` e `EterController.luau`; GDD em [[docs/gdd/eter-instavel|docs/gdd/éter-instável.md]].

## 4. Onde vive cada coisa no código

- Dados puros: `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/shared/world/Blueprint.luau`.
- Servidor: `src/server/GameServer.luau` (loop autoritativo), `RebirthService.luau`, `RoletaService.luau`, `BoostService.luau`.
- Cliente: `src/client/gameplay/EggHatchController.luau`, `AutoHatchController.luau`, `EterController.luau`, `PortalController.luau`, `RoletaController.luau`.
- Modelos: `src/shared/ModelFactory.luau` (procedural/fallback) e `assets/Assets3D.rbxm`/`assets/MapaFixo.rbxm` carregados pelo Rojo (ver `default.project.json`).
- Ícones de ovos, raridades, CristalEter e Meteoro vivem em `IconsConfig.luau` / `UiIcons.luau` (ver [[docs/vault/03 - Design System UI|03 - Design System UI]]).
