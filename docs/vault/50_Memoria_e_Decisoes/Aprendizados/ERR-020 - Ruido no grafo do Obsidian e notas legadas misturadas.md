---
id: ERR-020
tipo: erro
dominio: agentes
gravidade: media
data: 2026-12-22
commit: 7297ab8
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [.obsidian/graph.json, .obsidian/appearance.json, .obsidian/snippets/zz-aether-forge-palette.css, docs/tooling/guia-obsidian.md, PROJECT_STATE.md, DEVLOG.md]
tags: [bug, decisao]
---

# ERR-020 - Ruído no grafo do Obsidian e notas legadas misturadas

- **Domínio:** agentes · **Gravidade:** media · **Status:** resolvido (vault v2.1)
- **Data:** 2026-12-22 · **Commit de referência:** `7297ab8` (vault v2.1)
- **Versão de referência:** v263

## Sintoma

O grafo do Obsidian mostrava tags, anexos e notas legadas misturados aos MOCs, além de nós de ruído do restante do repositório (arquivos/ferramentas fora de `docs/vault/`), deixando o grafo poluído e os rótulos pouco legíveis.

## Causa raiz

Configuração padrão do grafo (`showTags=true`, anexos e órfãos visíveis, sem filtro de caminho) e ausência de marcação visual nas 6 notas legadas preservadas (`00`–`05`).

## Correção aplicada

- `.obsidian/graph.json`: `search: "path:docs/vault/"` (filtra ruído da raiz do repo), `showTags=false`, `showAttachments=false`, `hideUnresolved=true`, `showOrphans=false`, **13 `colorGroups`** por tag (inclui `tag:#historico` em cinza) e forças ajustadas (`repelStrength=16`, `textFadeMultiplier=-0,7`, `scale=0,42`, `linkDistance=160`, `linkStrength=0,75`, `centerStrength=0,42`).
- As 6 notas legadas da raiz de `docs/vault/` receberam `status: historico`, tag `historico` e banner apontando para a Home.
- Snippets Celestial (12, CC BY 4.0) preservados sem edição + camada local `zz-aether-forge-palette.css` (v2.1) que escurece o grafo e esconde pastas de ruído só na sidebar.
- Validado ao vivo no Obsidian 1.15.1 (`debug_screenshots/tooling/obsidian_vault_graph_v2.png` e `obsidian_vault_graph_v3.png`) e 1.16.2 (`obsidian_vault_graph_v4.png`, 22/12/2026) e por `atualizar_vault.py --check`.

## Regra preventiva

Na próxima vez, filtre o grafo com `search: path:docs/vault/`, desligue tags/anexos/órfãos, pinte por tag (13 grupos) e confira no print real.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[002 - Glossario e Convencoes]] · [[docs/tooling/guia-obsidian|Guia do Obsidian]] · [[MOC - Memoria e ADRs]]
