---
id: WIN-008
tipo: acerto
dominio: agentes
data: 2026-12-22
commit: c68cc48
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [AGENTS.md, CLAUDE.md, docs/tooling/blender-skills-core.md, docs/tooling/guia-obsidian.md, docs/tooling/pipeline-figma.md, .obsidian/snippets/ATTRIBUTION.md]
tags: [decisao, referencia]
---

# WIN-008 - Skills externas sob demanda com clones fora do repo e atribuicao

- **Domínio:** agentes · **Data:** 2026-12-22 · **Commit de referência:** `c68cc48`
- **Versão de referência:** v263

## O que funcionou

Referências externas ficaram **fora do repositório** e são consumidas sob demanda: **LihFolk Vault V2** (CC BY 4.0) em `C:\Projetos\_referencias\lihfolk-v2-vault`, via ponte `AGENTS.md` + `_tools/vault.py` (~575 tokens/busca) no OpenCode e plugin oficial `lihfolk@lihfolk` v2.5.0 no Claude Code (28 skills/3 agentes/1 hook; ~1.311 tokens/sessão always-on; skills ~880–6.100 tokens quando invocadas); **Blender Skills** (MIT v1.3.0, 95 skills) em `C:\Projetos\_referencias\blender-skills`, com 15 skills core espelhadas em `.opencode/skills/` (ignorado) e expostas ao Claude por junction `.claude/skills/` (ignorada), créditos em `docs/tooling/blender-skills-core.md`; 12 snippets CSS Celestial copiados com `ATTRIBUTION.md` (CC BY 4.0) e **nenhuma nota externa copiada** para `docs/vault/`.

## Por que deu certo

Custo de tokens baixo (carrega só a skill/consulta necessária), licenças e origem preservadas, repositório limpo (sem clones, binários ou material de terceiros) e atribuição exigida registrada.

## Quando repetir

Repita ao usar biblioteca/skill externa: clone fora do repo, carregue só a necessária, registre licença e não copie notas para a vault.

## Referência

- [[ADR-005 - Uso Controlado de Skills Externas]], `docs/tooling/blender-skills-core.md`, `docs/tooling/guia-obsidian.md`, `AGENTS.md` §8.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Indice LihFolk Vault V2 (59 Secoes)]] · [[Indice Blender Skills (Core + Catalogo)]] · [[Registro de Diretrizes e Principios]]
