---
id: crew-logbook-readme
tipo: guia
dominio: agentes
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/crew.py, AGENTS.md, CLAUDE.md, .gitignore]
tags: [referencia, agentes]
aliases: ["Crew — Logbook Compartilhado"]
---

# Crew — logbook compartilhado entre agentes

Logbook Markdown simples (porte local do `crew.py` do `obsidian-second-brain`, MIT, somente stdlib) para evitar colisões entre sessões OpenCode / Claude Code / Codex. O lock `.crew.lock`, os cursores `.crew-readers/` e o mapa `.crew-writers/` são locais e ignorados pelo Git.

## Como registrar e ler

```powershell
# Ao encerrar uma rodada relevante: 1 linha (agente, área, resultado, evidência)
python tools/crew.py --dir docs/vault/50_Memoria_e_Decisoes/Crew add --agent opencode --area vault --did "Resumo curto da entrega" --where "commit/arquivo/evidência"

# Ao abrir sessão nova: ler registros recentes de outros agentes (consome o cursor deste agente)
python tools/crew.py --dir docs/vault/50_Memoria_e_Decisoes/Crew show --agent codex --new

# Sugestão de lição: fica aberta até um humano rodar keep ou drop
python tools/crew.py --dir docs/vault/50_Memoria_e_Decisoes/Crew lesson --from opencode --for all --kind lesson --text "..." --evidence "..."

# Decisão humana explícita
python tools/crew.py --dir docs/vault/50_Memoria_e_Decisoes/Crew keep L1
python tools/crew.py --dir docs/vault/50_Memoria_e_Decisoes/Crew drop L1
```

- **Regra:** registros do logbook (`YYYY-MM-DD.md`, `lessons.md`, `lessons-archive.md`) são dados operacionais do Crew, não notas de conhecimento; ficam fora da validação de frontmatter/grafo do `atualizar_vault.py`.
- **Protocolo:** [[001 - Context Router (Guia para Agentes)]] · [[MOC - Memoria e ADRs]] · [[Referencia Second Brain e LLM Wiki]]
