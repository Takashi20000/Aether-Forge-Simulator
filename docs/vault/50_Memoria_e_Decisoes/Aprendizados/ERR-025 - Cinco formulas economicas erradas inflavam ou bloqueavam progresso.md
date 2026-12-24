---
id: ERR-025
tipo: erro
dominio: economia
gravidade: alta
data: 2026-12-24
commit: f23afc6
status: resolvido
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [src/shared/Economy.luau, src/shared/GameConfig.luau, src/server/GameServer.luau, docs/auditoria/pente-fino-src-v265.md, docs/auditoria/simulacao-economia-v265.md]
tags: [bug, economia, balanceamento]
---

# ERR-025 - Cinco formulas economicas erradas inflavam ou bloqueavam progresso

- **Domínio:** economia · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-24 · **Commit de referência:** `f23afc6` (Fase 5)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## Sintoma

O simulador econômico e o pente-fino revelaram cinco erros de fórmula: (1) a venda ignorava Dobro Ouro, Mestre da Forja e Imperador VIP; (2) a recompensa do Meteoro multiplicava pelo Poder cru e pagava até 240.000 Ouro no T5; (3) o marco de combo 10 disparava a cada golpe no teto, inflando fragmentos, e 25/50 eram inalcançáveis; (4) o gate do Éter divergia da config (`Lendario`/Zona 2 vs `RequiredTier = 3`); (5) 12 pets tinham Ouro fora da faixa de raridade e o ranking usava o valor cru.

## Causa raiz

Fórmulas de recompensa duplicadas dentro dos handlers do servidor, configs desalinhadas das tabelas de tier e testes cobrindo só casos felizes; sem simulação de longo prazo não era possível ver o impacto no Ouro total dos perfis.

## Correção aplicada

- Helpers puros em `Economy`: `OuroVenda`, `PoderMeteoro`, `RecompensaMeteoro`, `AvancarCombo`, `BonusMarcoCombo`, `PodeQuebrarAlvo`, `MultiplicadorPet`; `Config.Combo.Marcos = {{10,3},{25,8},{50,20}}`; config dos pets alinhada ao valor efetivo.
- `GameServer.vender/extrair/danificarMeteoro/prepararEter` passaram a usar os helpers; ranking `Melhores` usa `Economy.MultiplicadorPet`.
- `tests/economia-v265.spec.luau` (5 testes), `tools/ler_configs_v265.luau` e simulador de 3 perfis (`tools/simular_economia.py`) com 12/12 invariantes.

## Regra preventiva

Toda fórmula de recompensa, limite ou bônus vive em módulo puro compartilhado, coberta por teste Lune e pelo simulador determinístico antes de qualquer ajuste de número.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Auditoria Mega Refino v265]] · [[RFC-Mega-Pesquisa-e-Melhorias-v265+]] · [[WIN-017 - Simulador deterministico de 3 perfis le configs reais via Lune]]
