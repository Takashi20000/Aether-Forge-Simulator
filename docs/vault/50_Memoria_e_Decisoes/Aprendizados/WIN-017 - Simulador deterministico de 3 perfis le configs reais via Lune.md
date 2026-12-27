---
id: WIN-017
tipo: acerto
dominio: economia
data: 2026-12-24
commit: f23afc6
status: ativo
versao_ref: v264
atualizado_em: 2026-12-26
arquivos_fonte: [tools/ler_configs_v265.luau, tools/simulador_economia_v265.py, tools/simular_economia.py, tools/simular_pacing_rebirth.py, docs/auditoria/simulacao-economia-v265.md, docs/auditoria/cenarios-pacing-rebirth-v265.md, tests/economia-v265.spec.luau]
tags: [economia, ferramenta, balanceamento]
---

# WIN-017 - Simulador deterministico de 3 perfis le configs reais via Lune

- **Domínio:** economia · **Data:** 2026-12-24 · **Commit de referência:** `f23afc6` (Fase 5)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## O que funcionou

`tools/ler_configs_v265.luau` (Lune) extrai as configs reais de `src/shared` para JSON e `tools/simulador_economia_v265.py` simula 3 perfis determinísticos (semente 265): Casual 12 min/dia (365 d), Engajado 37 min/dia (240 d) e Power 90 min/dia com os 11 passes (180 d). O relatório entrega antes × depois por perfil, tabelas Tier × Zona, Rebirth 0→11, ovos, roleta, presentes, códigos, poções, diárias, meteoros/Éter (12/12 invariantes). Resultados pós-correção: Casual R16 (73 h), Engajado R21 (148 h), Power R25 (270 h); Rebirth 10 no Casual dia 22/261 min, Engajado dia 2/52 min, Power dia 1/8 min; venda Power ×220.095.402.

## Por que deu certo

Ler as configs reais evita drift entre documento e jogo; rodar antes e depois no mesmo modelo isolou 5 bugs de fórmula (ERR-025) e quantificou o muro pós-R10 (custo ×2,6 vs bônus linear +0,5). O relatório `docs/auditoria/simulacao-economia-v265.md` registra os números e o backlog de balanceamento.

Em 26/12/2026 o mesmo núcleo ganhou o runner de cenários `tools/simular_pacing_rebirth.py` (somente leitura; sobrescreve `C`/`C_final`/`marco`/`b` em memória) e um desempate determinístico de pets em `S.equipar` por `(mult_pet × mult_estágio, nome)` — o `sorted` original usava hash de string, que varia por processo (`PYTHONHASHSEED`). O estudo `docs/auditoria/cenarios-pacing-rebirth-v265.md` registra baseline R16/R21/R25, Equilibrado R14/R17/R20, Sustentado R23/R29/R30 e o **Híbrido (`C=3,0` até n=10, `C_final=1,8` depois, `b=0,50`)** → Casual R17, Engajado R25, Power R30 d91. No mesmo dia o Híbrido foi **aplicado na `main`** (`GameConfig.luau`/`Economy.luau`), o simulador base passou a ler Rebirth da config (`req_rebirth`/gemas) e `tools/simular_economia.py` reproduziu os números (12/12 checks); a suíte Lune subiu para **93/93**. Reprodução: `python tools/simular_pacing_rebirth.py --listar` e `python tools/simular_pacing_rebirth.py --cenarios baseline h30_18_m10 --json-out "$env:TEMP\\pacing.json"`. `docs/auditoria/simulacao-economia-v265.md` (24/12) permanece snapshot histórico.

## Quando repetir

Antes de alterar preço, recompensa, ovo, roleta, pacote ou curva de Rebirth: rode `python tools/simular_economia.py --json-out "$env:TEMP\\simulacao-economia.json"` e compare com a tabela anterior e os testes Lune de economia; `--relatorio <destino>` grava o Markdown do estado atual (não sobrescrever o snapshot histórico `docs/auditoria/simulacao-economia-v265.md` sem decisão).

## Referência

- `tools/simular_economia.py`, `tools/simulador_economia_v265.py`, `tools/simular_pacing_rebirth.py`, `tools/ler_configs_v265.luau`, `tests/economia-v265.spec.luau`, `docs/auditoria/simulacao-economia-v265.md`, `docs/auditoria/cenarios-pacing-rebirth-v265.md`, [[RFC-Mega-Pesquisa-e-Melhorias-v265+]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Auditoria Mega Refino v265]] · [[ERR-025 - Cinco formulas economicas erradas inflavam ou bloqueavam progresso]] · [[02 - Economia e Balanceamento]]
