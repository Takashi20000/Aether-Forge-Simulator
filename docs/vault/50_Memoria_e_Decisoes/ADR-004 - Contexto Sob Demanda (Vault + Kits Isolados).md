---
id: adr-004-contexto-sob-demanda
tipo: adr
dominio: processo
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/atualizar_vault.py, AGENTS.md, CLAUDE.md, docs/tooling/guia-obsidian.md]
tags: [decisao, home]
---

# ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)

- **Status:** Aceito (22/12/2026)
- **Contexto:** a documentação cresceu (vault com dezenas de notas + clones de referência com milhares de notas). Ler tudo estoura contexto e aumenta custo; carregar dois kits ao mesmo tempo polui regras.

## Decisão

- **Context Router** ([[001 - Context Router (Guia para Agentes)]]): toda tarefa começa por uma tabela "tarefa -> 1–2 notas -> arquivos-fonte". O agente **nunca le a vault inteira**.
- `python tools/atualizar_vault.py --resumo-agente` imprime um mapa compacto (< 600 tokens) com rotas, regras invioláveis e comandos; e a fonte para `AGENTS.md`/`CLAUDE.md`.
- **Kits isolados:** carregar apenas o kit correspondente ao projeto (Roblox x Web); nunca os dois sem necessidade. Clones externos de terceiros ficam fora do repo (`C:\Projetos\_referencias`), são consultados sob demanda e nunca commitados.
- Notas são **resumos com ponteiros** para arquivos/linhas reais; `src/` é a fonte da verdade. Blocos automáticos (`AUTO:START`/`AUTO:END`) mantém contagens/tabelas sem duplicar dados.
- Custo de contexto medido/referencia: plugin LihFolk (Claude Code) ~1.311 tokens/sessao always-on; skills LihFolk ~880–6.100 tokens quando invocadas; uma busca na vault LihFolk ~575 tokens; resumo-agente local < 600 tokens (alvo).

## Consequências

- Agentes devem rodar `--resumo-agente` e abrir apenas os arquivos indicados; notas crescidas são quebradas por domínio.
- Atualização da vault e barata e verificavel (`python tools/atualizar_vault.py --check`).
- Clones externos não contaminam Git nem contexto global.

## Fontes

- `tools/atualizar_vault.py`, `AGENTS.md`, `CLAUDE.md`, [[000 - Home Aether Forge]], [[002 - Glossario e Convencoes]].
