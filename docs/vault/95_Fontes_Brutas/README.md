---
id: fontes-brutas-readme
tipo: guia
dominio: referencia
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [docs/tooling/guia-obsidian.md, tools/atualizar_vault.py]
tags: [referencia, decisao]
aliases: ["Fontes Brutas (raw imutável)"]
---

# 95_Fontes_Brutas — raw imutável

Camada `raw/` do segundo cérebro: **fontes externas brutas** entram aqui — documentação Roblox, changelogs, artigos, papers, transcrições e anexos originais. A IA **nunca edita nem apaga** nada nesta pasta; apenas lê e cria resumos/notas linkadas (com fonte) dentro de `docs/vault/`.

- **Escrita na vault:** somente `tools/atualizar_vault.py` (blocos `%% AUTO:START/END %%`); arquivos brutos em `95_Fontes_Brutas/` diferentes do `README.md` ficam fora de `--check`/`--analise-grafo` e nunca recebem escrita automatizada.
- **Fluxo de ingestão:** deposite o bruto aqui → resuma em uma nota linkada dentro das pastas de conhecimento → referencie a fonte no frontmatter (`arquivos_fonte`) e no corpo.
- **Rotas:** [[001 - Context Router (Guia para Agentes)]] · [[MOC - Memoria e ADRs]] · [[Referencia Second Brain e LLM Wiki]]
