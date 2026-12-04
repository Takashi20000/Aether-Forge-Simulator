# QA — Fase 2A: estrutura, cristal e fotos 16:9 — 2026-12-04

Agente: `08-revisor-qa` · Play encerrado, Studio em **Edit** · fotos 16:9 (janela)

## 1. Gates (`tools/ci/verify.ps1`) — **4/5**

| Gate | Status | Detalhe |
|---|---|---|
| rojo sourcemap | OK | |
| selene | **FALHOU (1)** | `error[ifs_same_cond]` — `src/server/GameServer.luau:2710` tem `elseif acao == "cristalBase"` **duplicado** (o primeiro está em `2669`) |
| stylua | OK | |
| luau-lsp | OK (0 erros de tipo) | mas imprime `GameServer.luau(2710,10): DuplicateCondition: Condition has already been checked on line 2669` |
| rojo build | OK | `build.rbxlx` |

O ramo de `2669` é o que executa (retorna `GroundY/ExtY/PivoY`); o de `2710` é **código morto** — precisa ser removido.

## 2. Cristal — `[TESTE OK] cristal base no chao`

Cristal mais próximo: `Cristal_Z1_2` (43,2 studs no spawn → teleportado para 6 studs).

| Medida | Antes | Depois de 3 extrações |
|---|---|---|
| Escala | 0,75 | 0,75 |
| `ExtY` | 4,416 | 4,416 |
| `PivoY` | 3,208 | 3,208 |
| base (`PivoY − ExtY/2`) | **1,000** | **1,000** |
| `GroundY` | 1,000 | 1,000 |
| delta | **0,000** | **0,000** (tolerância 0,05) |

`AetherTeste.extrair` 3× devolveu tabela nas três (sem erro), mas `HP` ficou em **67** antes e depois — as extrações atingiram outro cristal do grupo ou o alvo regenerou; o assentamento, que era o objeto do teste, está correto. **Respawn não repetido** (orçamento).

## 3. Fotos (16:9, câmera por `screen_capture`)

| Shot | Enquadramento | O que mostra |
|---|---|---|
| `fase2_vip` | eye `(0,7,-132)` → `(0,5,-162)` | Sala VIP com 4 pilares e pórtico de pedra assentados no lajeado; **véu amarelo translúcido** cobrindo o vão (bem saturado, quase opaco — não se vê o interior); laje e degraus sem flutuação. **Anel sólido não visível neste ângulo.** |
| `fase2_altar` | `AltarRebirth` `(-8,3,3,-91,6)` + `(30,18,30)` | Altar sobre pedestal de pedra com 4 colunas e feixe de luz vertical; placa "ALTAR DE REBIRTH" com subtítulo **parcialmente ilegível** (texto sobreposto); cristais de menta em jazidas circulares no piso; portal amarelo ao fundo. |
| `fase2_portal` | `BarreiraPortal_1` `(0,10,150)` → eye `(0,18,175)` | Véu **ciano** preenchendo o arco; **fresta escura entre o topo do véu e a viga** (véu começa ~40 px abaixo do lintel) e folga lateral de ~20 px; placa "PORTAL / NÍVEL 15 · 50000 OURO / ÁREA LIBERADA" **encoberta pelo HUD** do jogador. |
| `fase2_bases` | meio Bancada↔Fusão `(-74,1.5,-47)` + `(18,12,18)` | `MaquinaFusao` assentada no terreno com aro/acentos amarelos e placa "MÁQUINA DE FUSÃO"; **nenhuma base de pedra** sob as máquinas; a `BancadaGear` aparece **cortada na borda esquerda** (madeira, sem base). |

## 4. Achados visuais

1. **Estrutura escura flutuante** no canto superior esquerdo em **três** fotos (altar, portal, bases) — bloco escuro com "pernas" suspenso no céu, sem apoio; provável resto de ponte/ilha ou peça órfã do WorldBuilder.
2. **Fresta no topo do véu do portal** (shot `fase2_portal`) — o véu não encosta na viga superior.
3. Placas de altar/portal são **cobertas pelo HUD** no enquadramento padrão (não é defeito de mapa, mas atrapalha evidência).
4. `BancadaGear` cortada na borda da foto de bases (enquadramento, não geometria).
5. Modelos de Forja/Bancada **não avaliados** (06 ainda remodelando, conforme combinado).

## 5. Veredito

**REPROVADO** — gate **selene 1 erro** (`cristalBase` duplicado em `GameServer.luau:2710`, código morto) e **fresta no véu do portal**. Cristal aprovado (delta 0,000 antes/depois); VIP, altar e bases assentados sem base de pedra. Corrigir o ramo duplicado, fechar a fresta do véu e investigar o bloco escuro flutuante antes da Fase 2B.
