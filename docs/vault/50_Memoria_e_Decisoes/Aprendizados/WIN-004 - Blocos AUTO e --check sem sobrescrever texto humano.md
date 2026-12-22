---
id: WIN-004
tipo: acerto
dominio: agentes
data: 2026-12-22
commit: c68cc48
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/atualizar_vault.py, docs/vault/00_Home/000 - Home Aether Forge.md, docs/vault/50_Memoria_e_Decisoes/Historia/Linha do Tempo Completa do Projeto.md]
tags: [decisao]
---

# WIN-004 - Blocos AUTO e --check sem sobrescrever texto humano

- **Domínio:** agentes · **Data:** 2026-12-22 · **Commit de referência:** `c68cc48` (estendido nesta rodada)
- **Versão de referência:** v263

## O que funcionou

`tools/atualizar_vault.py` (somente stdlib, read-only sobre `src/`) preenche apenas o trecho entre `%% AUTO:START %%` e `%% AUTO:END %%` com o resultado dos geradores registrados em `GERADORES` (Home, mapas server/client/shared, remotes, tabela SFX, catálogo 3D, skills Blender e, nesta rodada, o log Git fixado em `FRONTEIRA_GITLOG = "b3cb48a"`). `--check` recalcula os blocos sem gravar nada, falha com `Bloco AUTO desatualizado` se divergirem e rejeita marcadores legados `<!-- AUTO -->`.

## Por que deu certo

Todo texto curado fora dos marcadores é intocável; o conteúdo gerado é idempotente e auditável, e os números vêm de fontes reais (`src/`, manifesto SFX, JSONs Blender, `git log`) em vez de digitação. Fixar a fronteira do log em `b3cb48a` mantém o `--check` verde depois do commit da própria rodada.

## Quando repetir

Repita para todo número/tabela de `src/`/assets/Git: gere em `%% AUTO:START/END %%`, registre em `GERADORES` e valide com `--check` — nunca edite à mão.

## Referência

- `tools/atualizar_vault.py`, `docs/vault/00_Home/000 - Home Aether Forge.md`, [[Linha do Tempo Completa do Projeto]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-019 - Spellcheck em ingles e marcadores AUTO visiveis no Obsidian]] · [[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)]] · [[001 - Context Router (Guia para Agentes)]]
