---
id: auditoria-mega-refino-v265
tipo: auditoria
dominio: qa
status: ativo
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [docs/auditoria/mega-refino-v265-log.md, docs/auditoria/pente-fino-src-v265.md, docs/auditoria/simulacao-economia-v265.md, docs/auditoria/performance-e-seguranca-v265.md, docs/tooling/avaliacao-mcps-2026.md, docs/tooling/revisao-blender-v5.md, docs/tooling/checklist-final-15-sfx.md, docs/vault/70_Roadmap_e_Producao/RFC-Mega-Pesquisa-e-Melhorias-v265+.md]
tags: [qa, auditoria, roadmap]
---

# Auditoria Mega Refino v265

Maratona autônoma **F1–F12** na branch `feat/mega-refino-v265` (base `d9b8f8d`, 24/12/2026). **v264 (`5d2da70`) segue publicada e congelada**; a v265 está commitada na branch, **não publicada e sem merge**. `ClientAnimationController.client.luau` intocado; `Config.PacotesMoeda` com 6 pacotes `EM BREVE`; originais CC0 em `assets/sfx/` intactos (9/9 SHA-256).

- Voltar: [[MOC - QA e Auditorias]] · [[MOC - Roadmap]] · [[000 - Home Aether Forge]]
- Plano: [[RFC-Mega-Pesquisa-e-Melhorias-v265+]] (matriz ICE de 40 iniciativas) · Índice de aprendizados: [[Licoes Aprendidas e Bugs Resolvidos]]

## Linha do tempo

| Fase | Entrega principal | Evidência |
|---|---|---|
| F1 | Baseline, trava SFX e inventário | `docs/auditoria/mega-refino-v265-log.md` (Fase 1) |
| F2 | Auditoria de MCPs, plugins e ferramentas | `docs/tooling/avaliacao-mcps-2026.md` |
| F3 | Pesquisa 2026 e RFC com matriz ICE | [[RFC-Mega-Pesquisa-e-Melhorias-v265+]] |
| F4 | Pente-fino de `src/`: 0 crítico, 3 ALTO e 5 MÉDIO corrigidos | `docs/auditoria/pente-fino-src-v265.md` |
| F5 | Simulador econômico determinístico (3 perfis) e 5 fórmulas corrigidas | `docs/auditoria/simulacao-economia-v265.md` |
| F6 | UI/UX mobile, SaldoChip, Escape, toggles reais e Admin 4 abas | `docs/auditoria/mega-refino-v265-log.md` (Fase 6) |
| F7 | Juice de mineração, streak/FTUE/coleção e filtros de Pets | `docs/auditoria/mega-refino-v265-log.md` (Fase 7) |
| F8 | Analytics com fila/cota, validadores e rate limit granulares | `docs/auditoria/performance-e-seguranca-v265.md` |
| F9 | Pipeline SFX (piso/SNR PCM, mapeamento dry-run) e Blender v5 | `docs/tooling/revisao-blender-v5.md`, `docs/tooling/checklist-final-15-sfx.md` |
| F10 | Tour visual real desktop/mobile/Admin e suíte Lune 60 testes | `docs/auditoria/mega-refino-v265-log.md` (Fase 10) |
| F11 | Vault sincronizada, cards ERR/WIN, Crew e Obsidian | este documento |
| F12 | Gates finais, handoff e push da branch (sem publish/merge) | `PROJECT_STATE.md`, `DEVLOG.md` |

## Correções de impacto

- **F4 (ALTO):** `GiftsColetados` resetado por sessão no join; perfis retidos após falha ao sair salvos por `DataManager.perfisPendentes()`; requisito de Ouro do 30º Rebirth limitado a `9e15`. MÉDIO: Rebirth imune a NaN/inf, pet do Meteoro respeita capacidade, admin reconcilia Tool/stats/patente, XP sanitizado e nível limitado a 1000.
- **F5 (economia):** venda passa a aplicar passes (`Economy.OuroVenda`); recompensa do Meteoro deixa de multiplicar pelo Poder cru (`PoderMeteoro`/`RecompensaMeteoro`); marco de combo pago só ao avançar (`AvancarCombo`/`BonusMarcoCombo`); gate do Éter unificado em `RequiredTier = 3`; Ouro dos 12 pets alinhado à faixa e ranking por `MultiplicadorPet`.
- **F7/F10 (UI):** SaldoChip em todos os modais, `Escape` e X ampliado, confirmação dupla em exclusão de pets, filtro e estados vazios de Pets, FTUE 60 s e streak 7 dias. Na F10 foram achados e corrigidos dois bloqueantes reais: botões de Poções truncados no desktop/mobile e detalhe de Pets sobreposto no 667×375 (layout compacto adaptativo `ajustarLayoutDetalhePet`).
- **F8/F9:** analytics no-op em Studio/Lune com cota conservadora; 10 buckets de rate limit cobrindo os 22 literais de `FireServer`; pipeline SFX mede piso/SNR em PCM e só mapeia IDs positivos; Blender v5 preserva v4, adiciona polegar opositor e valida botas no depsgraph (`min_z = +0,000169 m`).

## Números-chave

- **Economia (pós-correção):** Casual R16 (73 h), Engajado R21 (148 h), Power R25 (270 h); Rebirth 10 em Casual dia 22/261 min, Engajado dia 2/52 min, Power dia 1/8 min; venda Power ×220.095.402; roleta EV 396 Ouro/giro Z1; pacotes 6 `EM BREVE` monotônicos (172,41 → 375,19 Ouro/R$).
- **Testes e gates:** suíte Lune **60 testes**; `verify.ps1` 5/5; `auditar_projeto.py` 8/8; `atualizar_vault.py --check` OK; `verificar_handoff.ps1` HANDOFF OK.
- **Tour visual:** 16 capturas desktop, 8 mobile (844×390 e 667×375, 4 modais mobile) e 5 renders Blender v5, todas inspecionadas e com veredito no log da F10.
- **SFX:** 9/15 prontos em 24/12 (próxima janela automática 21:05 BRT; 15/15 previsto para 25/12); 6 pendentes: `roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`.

## Pendências e Tier B/C

- **Manual/humano:** ouvir e aprovar os SFX após 15/15; upload e mapeamento de IDs; criar os 6 Developer Products no Creator Hub; autorizar publish futuro (nunca automático).
- **Tier B/C (RFC):** Developer Products ativos, roleta em Robux, eventos cross-server, StreamingEnabled, schema v3, lock distribuído, i18n, gamepad/console, acessibilidade ampliada, PolicyService e live-ops.
- **Achados menores da F10:** nome do 3º card de pet truncado no 667×375; última linha de Admin Eventos/Teleporte sob a barra de ação (rolável); rótulo do Admin pode ficar 1 frame defasado; hotbar CoreGui nativa no Play do Studio não é HUD do jogo.
- **Dívida técnica registrada:** consolidar 7 materiais do Minicristal; validar escala v5 no 3D Importer em sandbox; flush final de analytics em `BindToClose`; HUD de MicroProfiler com 100+ pets; rate limit distribuído.

## Ligações

- [[MOC - QA e Auditorias]] · [[MOC - Roadmap]] · [[RFC-Mega-Pesquisa-e-Melhorias-v265+]] · [[Auditoria Tecnica Pos-v263]]
- [[ERR-024 - Pocoes truncadas e detalhe de Pets sobreposto no mobile]] · [[ERR-025 - Cinco formulas economicas erradas inflavam ou bloqueavam progresso]] · [[ERR-026 - Presentes travados, perfis retidos e admin sem reconciliacao]] · [[ERR-027 - Cliques MCP inertes no Device Simulator e encaixe mobile so previsto]]
- [[WIN-017 - Simulador deterministico de 3 perfis le configs reais via Lune]] · [[WIN-018 - Analytics com fila e cota conservadora mais validadores e rate limit puros]] · [[WIN-019 - Auditoria PCM de piso e SNR com mapeamento de IDs SFX em dry-run]] · [[WIN-020 - Variante v5 nao destrutiva com validacao de depsgraph]]
