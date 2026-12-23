---
id: referencia-second-brain-llm-wiki
tipo: referencia
dominio: referencia
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/atualizar_vault.py, tools/crew.py, docs/tooling/guia-obsidian.md, .gitignore]
tags: [referencia, decisao, agentes]
aliases: ["Veredito Second Brain (LLM Wiki, Crew e SHA-256)"]
---

# Referência — Second Brain, LLM Wiki e Crew

Veredito executado em 23/12/2026 para três repositórios de referência clonados **fora do repo** em `C:\Projetos\_refs_obsidian\` (nunca commitados):

## 1. `alirezarezvani/claude-skills` — `engineering/llm-wiki` (instalar como apoio)

- **Entrou:** skill `llm-wiki` instalada em `~/.config/opencode/skills/llm-wiki/` e `~/.claude/skills/llm-wiki/` (só `SKILL.md`, `references/`, `assets/page-templates/` e licença MIT; sem scripts de escrita); camada `raw/` imutável em [[docs/vault/95_Fontes_Brutas/README|95_Fontes_Brutas]]; `python tools/atualizar_vault.py --analise-grafo` (read-only, stdlib, inspirado em `graph_analyzer.py`); checklist semântico do `wiki-linter` em `docs/tooling/guia-obsidian.md`.
- **Ficou fora:** `update_index.py`, `lint_wiki.py` e demais scripts de ingestão/escrita — `tools/atualizar_vault.py` continua **único escritor automatizado** de `docs/vault/`.

## 2. `eugeniughelbur/obsidian-second-brain` (adoção seletiva)

- **Entrou:** `scripts/crew.py` portado para `tools/crew.py` (stdlib, Windows UTF-8, `.crew.lock`, troca atômica com `os.replace`; subcomando `setup`/hooks removido) e protocolo `/obsidian-challenge` em modo leve (Crew + challenge pré-mudança em `AGENTS.md`, `CLAUDE.md` e [[001 - Context Router (Guia para Agentes)]]).
- **Ficou fora:** plugin/48 comandos completos, `OBSIDIAN_VAULT_PATH`, `validate-ai-first.sh`, `obsidian-bg-agent.sh`, `obsidian-idle-save.sh`, `vault-first-nudge.sh` e instalação de hooks.

## 3. `AgriciDaniel/claude-obsidian` (NÃO instalar como escritor)

- **Entrou:** apenas o padrão de segurança no `tools/atualizar_vault.py` — `--dry-run` com plano e hash geral SHA-256, revalidação SHA-256 antes de escrever (aborta em conflito), staging atômico + rollback em memória, `--aprovar-sha256`.
- **Restrição registrada:** no Windows nativo a escrita do plugin é bloqueada com `UNSUPPORTED_PLATFORM` (escrita exige WSL; nativo só leitura/dry-run, conforme `docs/windows-wsl.md` e `claude_obsidian/capture.py`). Plugin não instalado; WSL não ativado; clone só como referência externa.

## Verificação

- `python tools/atualizar_vault.py --dry-run` (sem escrita), `--analise-grafo` (read-only), `--check` (`VAULT_OK`), `--resumo-agente` (< 650 tokens) e `--licoes` (< 450 tokens/domínio).
- `tools/crew.py`: registro/`show --new` testados em Windows nativo; lições ficam `open` até decisão humana `keep`/`drop`.
- Rotas: [[MOC - Memoria e ADRs]] · [[001 - Context Router (Guia para Agentes)]] · [[docs/tooling/guia-obsidian.md|Guia do Obsidian]]
