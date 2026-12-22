---
id: pets-e-mundo
tipo: referencia
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/shared/world/Blueprint.luau]
tags: [aether-forge, pets, mundo, eventos, sistema]
---

# 05 - Pets e Mundo

Resumo dos dados reais de `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/shared/world/Blueprint.luau` e configs relacionados. Economia de gemas/ouro/upgrades fica em [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]].

## 1. Ovos e pets

Nomes exibidos usam acentuacao via `UiTheme.nomePet`; as chaves internas no codigo sao ASCII.

| Ovo | Preco | Pet | Raridade | Chance | Ouro | XP |
|---|---:|---|---|---:|---:|---:|
| Ovo de Pedra | 100 | Golem de Rocha | Comum | 0,65 | 1,2 | 1 |
| | | Cristalito | Raro | 0,25 | 1,5 | 1 |
| | | Guardiao de Magma | Epico | 0,08 | 2,0 | 1 |
| | | Tita Ancestral (Titã) | Lendario | 0,02 | 3,0 | 1 |
| Ovo Cristalino | 1.000 | Sprite Azul | Comum | 0,60 | 2,2 | 1,2 |
| | | Prisma Vivo | Raro | 0,28 | 3,0 | 1,4 |
| | | Fenix de Quartzo (Fênix) | Epico | 0,10 | 4,5 | 1,7 |
| | | Dragao Prismatico (Dragão) | Lendario | 0,02 | 7,0 | 2,2 |
| Ovo Cosmico | 10.000 | Orbe Astral | Comum | 0,55 | 6,0 | 1,8 |
| | | Cometa | Raro | 0,30 | 9,0 | 2,3 |
| | | Nebulosa | Epico | 0,12 | 14,0 | 3,0 |
| | | Entidade Celestial | Lendario | 0,03 | 25,0 | 4,5 |

- **Exclusivo:** `Fragmento Estelar` (Lendario, 30 Ouro, 5 XP).
- **Raridades e faixas de multiplicador:** Comum 1,15–1,35; Incomum 1,45–1,75; Raro 1,9–2,4; Epico 2,6–3,5; Lendario 3,8–5,2; Mitico 6–8,5. `Economy.MultiplicadorPet` limita o Ouro do pet a faixa da raridade.
- **Sorteio (`Economy.RolarPet`):** pesos sao as chances da tabela; com Runa da Sorte ativa (ou efeito de sorte), pesos de raridades diferentes de Comum dobram. O Game Pass `Sorte Divina` dobra chance de raros/lendarios na loja (consta em `MonetizationConfig`).
- **Fusao:** 3 pets iguais viram 1 do proximo estagio (`Normal` → `Dourado` → `Etereo`); multiplicadores 1× / 1,65× / 2,5× sobre o multiplicador base da raridade. Chave do inventario: `Nome|Estagio`.
- **Limites:** 3 slots equipados base; +1 por upgrade de slot (max 3 upgrades) e +2 do Game Pass `Mais Slots de Pet`; teto 6 normal / 8 com passe. Inventario base 25 (+5 por upgrade de Espaco do Inventario, max 15) ate 100/200 com passe.
- **Diario:** 12 pets unicos no catalogo (3 ovos × 4), com marcos de recompensa (ver nota de economia). Ovo Cosmico custa 10.000 de ouro.

## 2. Zonas e mapa

| Zona | Nome | Desbloqueio | Centro | Mult. ouro | Cristais | Base HP / Fragmentos |
|---:|---|---|---|---:|---:|---|
| 1 | Clareira Inicial | nivel 1, 0 ouro, 0 rebirth | (0, 0, 0) | 1× | 18 | 90 / 5 |
| 2 | Vale Esmeralda | nivel 5, 2.500 ouro, 0 rebirth | (0, 0, 300) | 4× | 16 | 300 / 45 |
| 3 | Nucleo Abissal | nivel 15, 50.000 ouro, 1 rebirth | (0, 0, 600) | 15× | 18 | 1.400 / 380 |

- Ilhas com raio 190 studs, centros separados por 300 studs em Z. Portais: `Portal do Vale` (Zona 2) em (0,7,150) e `Portal Abissal` (Zona 3) em (0,7,450).
- **Estacoes por zona** (arco civico em `Blueprint.luau`, raio 92 a partir do centro): Forja, Bancada, Fusao, Altar de Rebirth e Ovo (`OvoPedra`, `OvoCristalino`, `OvoCosmico`).
- **Pontos do mundo:** PracaCentral, SalaVIP em (0, 0, -162), Casas 1–7, pontes entre ilhas, jazidas de cristal por zona, obeliscos na Zona 3 e 3 discos de risco de meteoro (um por zona).
- **Cristais:** HP e fragmentos escalam por zona, raridade (Comum 1,0 / Raro 1,8 / Epico 3,0 / Lendario 4,5) e escala sorteada; Tier minimo do extrator por zona/raridade (Z1 1/2/2/3; Z2 2/3/3/4; Z3 4/4/5/5). Detalhe numerico em [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]].

## 3. Eventos de mundo

### Meteoro (`GameConfig.Meteoro`)

- Ciclo: a cada 180 s, alerta de 3 s, raio de queda 9, tamanho 6–8, vida 3.000, posicao (0, 45, 30).
- Recompensas: 500 de ouro, +5 de bonus de fragmentos, 2 gemas, **15% de chance de pet**, buff de multiplicador 2× por 60 s.
- Escala por zona: raio 55 studs e multiplicador de recompensa `{1, 1.5, 2}` para Zonas 1–3.
- No Blueprint existem 3 discos de risco (um por zona), validados contra jazidas/estacoes.

### Santuario de Eter / Cristal de Eter Instavel (`GameConfig.Eter`)

- Evento da **Zona 2** (Vale Esmeralda), no Santuario de Eter; posicao (0, 1.6, 300).
- Tempo: primeiro atraso 45 s, intervalo 150 s, duracao 75 s, aviso de queda 15 s.
- Cristal com 1.800 de HP, tier minimo de extrator 3; recompensa 300, bonus de ouro 400 e buff de dano de extracao 1,5× por 45 s.
- O extrator Etereo tem bonus especifico na Zona 2 (raio 15, cooldown 0,50 s, +0,5 fragmentos, +15% critico, +15% por tier). UI em `src/client/ui/SantuarioEterPanel.luau` e `EterController.luau`; GDD em [[docs/gdd/eter-instavel|docs/gdd/eter-instavel.md]].

## 4. Onde vive cada coisa no codigo

- Dados puros: `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/shared/world/Blueprint.luau`.
- Servidor: `src/server/GameServer.luau` (loop autoritativo), `RebirthService.luau`, `RoletaService.luau`, `BoostService.luau`.
- Cliente: `src/client/gameplay/EggHatchController.luau`, `AutoHatchController.luau`, `EterController.luau`, `PortalController.luau`, `RoletaController.luau`.
- Modelos: `src/shared/ModelFactory.luau` (procedural/fallback) e `assets/Assets3D.rbxm`/`assets/MapaFixo.rbxm` carregados pelo Rojo (ver `default.project.json`).
- Icones de ovos, raridades, CristalEter e Meteoro vivem em `IconsConfig.luau` / `UiIcons.luau` (ver [[docs/vault/03 - Design System UI|03 - Design System UI]]).
