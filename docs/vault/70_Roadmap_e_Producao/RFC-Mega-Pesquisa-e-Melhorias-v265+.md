---
id: rfc-mega-pesquisa-melhorias-v265
tipo: roadmap
dominio: roadmap
status: ativo
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/shared/MonetizationConfig.luau, src/shared/config/RoletaConfig.luau, src/shared/config/QuestConfig.luau, src/shared/config/BoostConfig.luau, docs/auditoria/mega-refino-v265-log.md]
tags: [roadmap, economia, pesquisa, qa]
---

# RFC — Mega Pesquisa e Melhorias v265+

Pesquisa aplicada da maratona `feat/mega-refino-v265` (24/12/2026). **v264 (`5d2da70`) segue publicada e congelada**; este RFC planeja a v265 sem publicar. Origem: [[Proximos Ciclos Pos-v263]], [[Backlog de Ideias]] e [[Auditoria Tecnica Pos-v263]].

- Voltar: [[MOC - Roadmap]] · [[000 - Home Aether Forge]]
- Ligações: [[02 - Economia e Balanceamento]] · [[ADR-007 - Autoridade do Servidor e Anti-Exploit]] · [[ADR-012 - Moeda Premium Robux e Escala por Rebirth]]

## 1. Diagnóstico do estado (v264 + branch)

- **Base sólida:** 5 extratores, 3 zonas, 3 ovos (4 pets cada, chances somando 100%), fusão 3→1 em 3 estágios, rebirth com teto 30, 11 Game Passes, diário/coleção, 22 testes Lune puros, gates 5/5.
- **Lacunas de retenção:** sem streak diário, sem conquistas/marcos de progressão, sem bônus passivo de coleção, sem indicador de "próxima meta", FTUE sem trilha guiada.
- **Lacunas de UI/UX:** `BarraTopo` oculta em modais sem saldo interno; sem `Escape`; toggles de `JanelaConfig` incompletos; ausência de confirmação dupla em exclusão de pets; percentuais de ovos não expostos de forma exata; contraste/legibilidade de mini-botões mobile.
- **Lacunas de infraestrutura:** sem `AnalyticsService` (funis/economia/eventos), sem rate limit granular por ação, `ProcessReceipt` já corrigido na rodada anterior, performance de loops/partículas sem auditoria formal.
- **Lacunas de pipeline:** SFX 9/15 (6 pendentes na janela das 21:05 BRT); pipeline de upload sem `--dry-run`/checagem de piso de ruído; scripts Blender com typo (`roblog`) e sem variante v5 do close-up da mão.

## 2. Pesquisa externa (Roblox 2026) — fatos verificados

Fontes oficiais consultadas via Context7 (`/roblox/creator-docs`) e documentação `create.roblox.com/docs`:

- **AnalyticsService — limites oficiais:** rate limit global `120 + (20 * CCU)` requisições/minuto; **≤10 funis**, **≤100 passos por funil**, **≤10 recursos (moedas)** em eventos de economia, **≤3 custom fields** por evento, `eventNames` ≤100 (custom events), `transactionTypes` ilimitados mas agrupados em "Other" após 20, `itemSkus` após 100, valores de custom field após 8.000 valores combinados. Métodos: `LogOnboardingFunnelStepEvent`, `LogFunnelStepEvent`, `LogEconomyEvent`, `LogCustomEvent`, `LogProgressionStartEvent/CompleteEvent`.
- **Implicação:** o wrapper de analytics precisa de fila + throttle local (orçamento por minuto), sanitização de strings e enumeração fechada de recursos/funis. Em Studio/Lune (jogo não publicado) deve ser no-op seguro com `pcall`.
- **PolicyService:** `PolicyService:GetPolicyInfoForPlayerAsync(player)` retorna `ArePaidRandomItemsRestricted` e `IsEligibleToPurchaseCommerceProduct`; `ArePaidRandomItemsRestricted` deve gatear ovos/gacha pagos com Robux e exibir probabilidades. O jogo não tem loot box paga em Robux (ovos usam Ouro), mas a divulgação de `%` exata dos ovos atende transparência e a política de itens aleatórios.
- **Persistência e escala:** `UpdateAsync` com lock lógico e timeout (já aplicado no `DataManager`), `MemoryStoreService`/`MessagingService` para eventos cross-server (Tier B; hoje evento de Éter/Meteoro é por servidor).
- **Streaming/performance:** `StreamingEnabled` + `InstanceStreamingBehavior` para mundos grandes (Tier B); em partículas decorativas usar `Anchored=true`, `CanCollide/CanTouch/CanQuery=false` e `CastShadow=false`.
- **Acessibilidade/console/i18n:** contraste WCAG 2.2 AA, alvos de toque ≥36–44 px, navegação por gamepad (`GuiService`/`SelectionGroup`), `Escape` fecha modal, textos sem jargão e sem inglês vazado; i18n via `LocalizationService` (Tier B).

## 3. Pesquisa de game design (simuladores / incremental)

- **5 engrenagens do gênero:** (1) loop curto quebrar→vender→upgrade; (2) coleção (pets/ovos/fusão); (3) prestígio (Rebirth) com bônus permanente; (4) eventos temporários (Meteoro/Cristal de Éter); (5) progressão passiva/retorno diário (presentes/streak).
- **FTUE 60 s:** o primeiro ciclo deve completar em <60 s (primeiro cristal em ~7 s, primeira venda e primeiro upgrade em ~3–7 min). Medir em funil de onboarding de 8 passos.
- **Juice sem estroboscopia:** squash/stretch e flash curto (40–80 ms), números flutuantes com pooling, tremor de câmera decrescente e desligável, combo/streak de mineração com reset por pausa.
- **Retenção:** streak de login 7 dias, conquistas/marcos, bônus passivo de coleção (1/3/6/9/12 pets) e próxima meta visível sem poluir mobile.
- **Economia:** rebirth geométrico (×2,6) cresce mais rápido que o bônus permanente linear (+0,5/rebirth), criando muro natural após R3–R5 que pets/fusão/boosts devem amortecer.

## 4. Diagnóstico econômico preliminar (base: configs reais)

Fórmulas extraídas de `Economy.luau`/`GameConfig.luau` (o simulador determinístico da Fase 5 refinará estes números):

- **Rebirth** (`RequisitosRebirth`/`RecompensasRebirth`):

| Rebirth | Nível exigido | Ouro exigido | Mult. permanente | Gemas |
|---:|---:|---:|---:|---:|
| 0→1 | 10 | 10.000 | 1,5× | 10 |
| 1→2 | 15 | 26.000 | 2,0× | 15 |
| 2→3 | 20 | 67.600 | 2,5× | 20 |
| 3→4 | 25 | 175.760 | 3,0× | 25 |
| 4→5 | 30 | 456.976 | 3,5× | 30 |
| 5→6 | 35 | 1.188.137 | 4,0× | 35 |
| 9→10 | 55 | 54.295.036 | 6,0× | 55 |

- **Upgrades:** Mochila `200×1,85^n` (máx. 20; último nível ~23,8M), Inventário `300×2,3^n` (máx. 15), Velocidade `150×2,45^n` (máx. 10), SlotPet `1500×10^n` (máx. 3; níveis 1.500 / 15.000 / 150.000).
- **Ovos (EV de Ouro = Σ chance×mult):** Pedra custo 100 / EV 1,375 (73 Ouro por ponto); Cristalino 1.000 / 2,75 (364); Cósmico 10.000 / 8,43 (1.186). O ouro direto do ovo não paga o custo; o valor está no multiplicador permanente do pet (`+20%` a `+250%` por pet equipado) e na fusão (`×1,65`/`×2,5`).
- **Roleta (8 fatias, pesos somam 100):** giro grátis a cada 3 h (10.800 s); EV por giro grátis ≈ 396 Ouro (zona 1) + 3 Gemas + 40% boost + 4% pet Lendário; giros pagos (25/70/220 Gemas) são sink de gemas. `BonusSpins` existe no perfil mas não é consumido no `girarRoleta` (candidato a bug F4).
- **Presentes:** 4.850 Ouro + 19 Gemas ao longo de 20 min de sessão (1/3/6/10/15/20 min); ótimo para retenção inicial, irrelevante no late game (correto).
- **Pacotes de moeda (`PacotesMoeda`, 6, todos `EM BREVE`):** Ouro/Robux cresce de 172 (moedas_1) a 375 (moedas_6, "MELHOR VALOR"); sem inversão de custo-benefício. Escala só por Rebirth (`1 + n×0,5`), conforme [[ADR-012 - Moeda Premium Robux e Escala por Rebirth]].
- **Tempos-alvo estimados (ativos, sem passes):**
  - *Casual* (10–15 min/dia, sem otimizar): 1ª venda ~2 min, 1º upgrade (Mochila 200) ~7 min, 1º ovo ~3,5 min, 1º pet equipado ~4 min, 1ª fusão (3 comuns) ~17 min, Rebirth 1 ~45–60 min acumulados (~4–5 dias), R2 ~+40%, R3 ~+60%, R5 em ~3–4 semanas.
  - *Engajado* (30–45 min/dia, usa códigos/roleta/presentes/boost): 1º ovo ~2 min, 1ª fusão ~10 min, R1 ~25–35 min (~1–2 dias), R3 ~1 semana, R5 ~3 semanas.
  - *Power user* (farm otimizado, fusão/poções, rebirth rápido): R1 ~15 min, R3 ~3–4 dias, R5 ~1–2 semanas, R10 limitado pelo muro de Ouro (~×2,6 por rebirth vs bônus +0,5).
- **Muros/inflação:** o custo de Rebirth cresce ×2,6 enquanto o multiplicador permanente é linear (+0,5). A partir de R4–R5 o tempo por rebirth cresce se não houver pets fundidos/eventos; recomenda-se acompanhar no simulador e balancear com bônus de coleção/streak e recompensas de evento, sem inflacionar moeda.

## 5. Matriz ICE (40 iniciativas)

ICE = Impacto (1–5) × Confiança (1–5) × Facilidade (1–5). **Tier A** = implementar nesta maratona; **Tier B** = arquitetura/spec para próximo ciclo; **Tier C** = longo prazo/live-ops. São **25 no Tier A (A01–A25) + 10 no Tier B (B01–B10) + 5 no Tier C (C01–C05) = 40 iniciativas**.

**Status em 24/12/2026:** Tier A executado e documentado nas Fases 4–11 (suíte Lune com **60 testes**; 2 bloqueantes visuais corrigidos na F10; branch `feat/mega-refino-v265` pronta para revisão, **sem publish e sem merge**). Tier B/C seguem como backlog do próximo ciclo.

### Tier A — implementar agora (v265-dev)

| # | Iniciativa | I | C | E | ICE | Fase |
|---|---|---|---:|---:|---:|---:|---:|---|
| A01 | AnalyticsService com wrapper seguro, fila, rate-limit e no-op fora de produção | 5 | 5 | 4 | 100 | F8 |
| A02 | Funil de onboarding 8 passos + funil de Loja + eventos de economia padronizados | 5 | 4 | 4 | 80 | F8 |
| A03 | Rate limit por ação + validação de tipos/NaN/negativos/ids no servidor | 5 | 5 | 4 | 100 | F4/F8 |
| A04 | Chip de saldo (Ouro/Gemas/Fragmentos) dentro de todo modal | 5 | 5 | 5 | 125 | F6 |
| A05 | `Escape` fecha modal ativo + `X` com alvo ≥36–44 px no mobile | 4 | 5 | 5 | 100 | F6 |
| A06 | Legibilidade/contraste dos mini-botões e card PRÓXIMO REBIRTH (844×390 / 667×375) | 4 | 5 | 4 | 80 | F6 |
| A07 | Toggles reais em Config: tremor de tela, partículas reduzidas, som/volume, popups, números de dano | 4 | 5 | 4 | 80 | F6 |
| A08 | Probabilidades exatas (%) de cada pet ao interagir/aproximar dos ovos | 4 | 5 | 4 | 80 | F6 |
| A09 | Confirmação dupla em exclusão de pets (raros/épicos/lendários) e aviso de mochila 90%/100% | 4 | 5 | 5 | 100 | F6 |
| A10 | Auditoria das 4 abas Admin com `Voo admin` ON/OFF e scroll RECURSOS | 4 | 4 | 4 | 64 | F6 |
| A11 | Juice de mineração: squash/flash 40–80 ms, faíscas por tier, tremor decrescente, combo visual | 4 | 4 | 4 | 64 | F7 |
| A12 | Números flutuantes com pooling leve + destaque crítico + toggle | 4 | 5 | 4 | 80 | F7 |
| A13 | Conquistas/marcos no Diário (1º cristal, 100 cristais, 1º ovo, raro/lendário, 1ª fusão, R1, Éter) | 4 | 4 | 4 | 64 | F7 |
| A14 | Streak de login 7 dias retrocompatível (sem duplicar Presentes) | 4 | 4 | 3 | 48 | F7 |
| A15 | Bônus passivo de coleção de pets (1/3/6/9/12) + próxima meta inteligente | 4 | 4 | 4 | 64 | F7 |
| A16 | FTUE 60 s: trilha Spawn→Cristal→Venda→Upgrade→Ovo→Equipar com feixe leve | 4 | 4 | 3 | 48 | F7 |
| A17 | Eventos dinâmicos: avisos/countdown/beacon de Éter e Meteoro + feedback de participação | 4 | 4 | 4 | 64 | F7 |
| A18 | Simulador econômico offline determinístico (3 perfis) + correção de fórmulas | 5 | 5 | 4 | 100 | F5 |
| A19 | Correções CRÍTICO/ALTO/MÉDIO do pente-fino `src/` + testes Lune | 5 | 5 | 4 | 100 | F4 |
| A20 | Performance: throttle de loops, pooling de partículas, remotes enxutos, flags de decoração | 4 | 4 | 4 | 64 | F8 |
| A21 | Pipeline SFX: `--dry-run`, `--max-tail-click`, checagem de piso/SNR, mapeamento de IDs | 4 | 5 | 5 | 100 | F9 |
| A22 | Blender: corrigir typo `roblog`, remover deprecations e gerar variante v5 do close-up (sem sobrescrever v4) | 3 | 4 | 4 | 48 | F9 |
| A23 | Suíte Lune 40+ (persistência legada, formatação, economia, validadores, analytics, streak) | 5 | 5 | 4 | 100 | F10 |
| A24 | Tour visual real no Studio (desktop, mobile, admin, Blender) com inspeção de cada print | 5 | 4 | 3 | 60 | F10 |
| A25 | Vault v4.4 sincronizada + cards ERR/WIN + relatório visual | 4 | 5 | 5 | 100 | F11 |

### Tier B — arquitetura e specs (próximo ciclo)

| # | Iniciativa | I | C | E | ICE | Motivo para não fazer agora |
|---|---|---|---:|---:|---:|---:|---|
| B01 | Ativar Developer Products reais e `ProcessReceipt` em produção | 5 | 4 | 2 | 40 | Depende de criar produtos no Creator Hub (manual, [[ADR-002 - Placeholders EM BREVE em Moedas]]) |
| B02 | Produtos Robux da Roleta (`ProdutoId` hoje 0) | 4 | 4 | 2 | 32 | Mesma dependência de catálogo |
| B03 | Eventos cross-server com `MemoryStoreService`/`MessagingService` | 3 | 4 | 3 | 36 | Exige orçamento de memória/quotas e teste multi-servidor |
| B04 | `StreamingEnabled` + `InstanceStreamingBehavior` no mundo | 4 | 4 | 3 | 48 | Requer validação em dispositivos e ajuste de streaming |
| B05 | Schema v3 com perfil versionado e migração incremental | 4 | 4 | 2 | 32 | Já existe normalização retrocompatível; migrar só com dados reais |
| B06 | Sessão lock distribuída (MemoryStore) contra servidor duplicado | 4 | 3 | 2 | 24 | DataStore atual já tem lock lógico local |
| B07 | i18n (`LocalizationService`) PT/EN/ES | 3 | 3 | 3 | 27 | Custo de tradução e QA |
| B08 | Suporte completo a gamepad/console (SelectionGroup, foco) | 4 | 4 | 3 | 48 | Precisa de QA em console real |
| B09 | Acessibilidade ampliada (modo alto contraste, escala de fonte) | 3 | 4 | 4 | 48 | Depende de tokens de UI |
| B10 | `PolicyService` gate para futuras compras aleatórias em Robux | 4 | 4 | 4 | 64 | Só relevante quando B01/B02 ativarem |

### Tier C — longo prazo / live-ops / experimentos

| # | Iniciativa | I | C | E | ICE | Horizonte |
|---|---|---|---:|---:|---:|---:|---|
| C01 | Calendário live-ops de 4 semanas (eventos rotativos, metas semanais) | 4 | 3 | 2 | 24 | Semanas 1–4 pós-v265 |
| C02 | A/B de FTUE (trilha guiada vs livre) e de preço de boosts | 3 | 3 | 2 | 18 | Pós-analytics com amostra |
| C03 | Thumbnails/ícone/QPTR e página da loja | 4 | 3 | 2 | 24 | Pré-marketing |
| C04 | Temporadas com passe de progressão (não pago em Robux inicialmente) | 4 | 3 | 2 | 24 | Pós-15/15 SFX e catálogo |
| C05 | Trading/loja entre jogadores (com mitigação anti-fraude) | 3 | 2 | 1 | 6 | Só após autoridade/lock consolidados |

## 6. Plano de execução da maratona

- **F4 (pente-fino):** caçar e corrigir CRÍTICO/ALTO/MÉDIO com testes Lune; documento `docs/auditoria/pente-fino-src-v265.md`.
- **F5 (economia):** `tools/simular_economia.py` lendo configs reais, 3 perfis, doc `docs/auditoria/simulacao-economia-v265.md`.
- **F6 (UI/UX):** itens A04–A10; recapturas mobile/desktop/admin.
- **F7 (juice/retenção):** itens A11–A17; persistência retrocompatível.
- **F8 (analytics/performance/segurança):** itens A01–A03, A20; `docs/auditoria/performance-e-seguranca-v265.md`.
- **F9 (áudio/Blender):** itens A21–A22; `docs/tooling/revisao-blender-v5.md`, `checklist-final-15-sfx.md`.
- **F10 (QA):** suíte 40+ e tour visual; **F11:** docs/vault/Obsidian; **F12:** gates finais + push da branch (sem publish/merge).

## 7. Riscos e travas

- Não alterar `ClientAnimationController.client.luau` ([[ADR-003 - Trava em ClientAnimationController]]).
- Não publicar (`tools/publicar_roblox.py` nunca nesta maratona); v264 `5d2da70` permanece publicada.
- SFXMint 9/15; janela automática 21:05 BRT; nunca baixar manualmente nem tocar originais CC0.
- `Config.PacotesMoeda` mantém 6 pacotes com `developerProductId=0`/`ativo=false` ([[ADR-002 - Placeholders EM BREVE em Moedas]]).
- Analytics respeita cotas oficiais (10 funis, 100 passos, 10 recursos, 3 custom fields, `120 + 20*CCU` req/min).
