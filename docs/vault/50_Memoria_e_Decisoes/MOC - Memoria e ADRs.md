---
id: moc-memoria-adrs
tipo: moc
dominio: decisoes
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/tooling/guia-obsidian.md, PROJECT_STATE.md, DEVLOG.md, AGENTS.md]
tags: [decisao, indice]
---

# MOC - Memoria e ADRs

Decisoes arquiteturais e licoes que valem para qualquer sessao futura. ADR = Architecture Decision Record; use [[Template - ADR]] para novos registros.

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]

## ADRs

- [[ADR-001 - Tema Escuro Unificado]] — paleta unica `UiTheme` + tema escuro do cofre Obsidian.
- [[ADR-002 - Placeholders EM BREVE em Moedas]] — sem IDs ficticios; `Loja > Moedas` aguarda Developer Products/`ProcessReceipt`.
- [[ADR-003 - Trava em ClientAnimationController]] — arquivo congelado na v263 sem animacoes reais aprovadas.
- [[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)]] — router + `--resumo-agente`; nunca ler a vault inteira; clones externos fora do repo.
- [[ADR-005 - Uso Controlado de Skills Externas]] — LihFolk Vault V2 (CC BY 4.0) e 15 skills core Blender (MIT) com uso controlado.
- [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]] — **preferencia permanente**: zero sons irritantes, pitch 0.92–1.08 em hit/footstep/pickup, cooldown/limite de vozes.

## Historico e licoes

- [[Licoes Aprendidas e Bugs Resolvidos]] — SFXMint 429/URLs, OpenCode CLI real, Obsidian volatil, Lotes 0–4.
- [[Historico de Releases (v260-v263)]] — v260, v263 (sem registros de v261/v262) e commits.
- Estado atual: [[PROJECT_STATE|PROJECT_STATE.md]] e [[DEVLOG|DEVLOG.md]].
