---
id: indice-lihfolk-v2
tipo: indice-externo
dominio: referencia
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [.obsidian/snippets/ATTRIBUTION.md, .obsidian/appearance.json, docs/tooling/guia-obsidian.md, docs/tooling/pipeline-figma.md]
tags: [referencia]
aliases: ["Índice LihFolk Vault V2 (59 Seções)"]
---

# Índice LihFolk Vault V2 (59 Seções)

Referência externa **não copiada** para o repositório. Clone local: `C:\Projetos\_referencias\lihfolk-v2-vault` (fora do Git, 1804 arquivos / 56,7 MB). Origem: `https://github.com/lihfolk-cy/v2-vault`; licença **CC BY 4.0**.

## O que existe no clone externo

- `LihFolk Vault V2/`: **59 seções numericas** (01–19, 21–29, 32–62) com ~1.333 notas Markdown sobre Roblox/Luau, UI, VFX, Figma, SFX, worldbuilding, performance, anti-exploit, monetização etc.
- `.obsidian/snippets/`: 12 CSS **Celestial** (celestial-v2, celestial-lite, celestial-fx, celestial-v2-notes/hud/banners/chrome, celestial-base, lihfolk-home, graph-cosmic, vault-folder-colors, vault-polish).
- `.obsidian/plugins/lihfolk-graph/`: plugin local leve (2,1 KB, sem dependencias, minAppVersion 1.4.0) opcional.
- `skills/`: **22 skills** (ex.: `lihfolk`, `lihfolk-ui`, `lihfolk-figma`, `lihfolk-sfx`, `lihfolk-systems`, `roblox-ui-builder`, `roblox-blender-modeling`, `roblox-datastore-safety`, `roblox-anti-exploit-review`, `roblox-performance-audit`).
- `AGENTS.md` + `_tools/vault.py`: busca por palavra-chave com TL;DR e SYMPTOMS (útil para OpenCode).
- `LICENSE.md`: CC BY 4.0 (atribuição exigida para CSS/plugin/notas).
- Asset pack separado **não** foi clonado.

## Como foi integrado (sem poluir o repo)

1. **Claude Code:** plugin oficial instalado no escopo usuário (`/plugin marketplace add lihfolk-cy/v2-vault` + `/plugin install lihfolk@lihfolk` -> `lihfolk@lihfolk` **v2.5.0**; 28 skills, 3 agentes, 1 hook PostToolUse; custo always-on ~**1.311 tokens/sessao**; skills sob demanda ~880–6.100 tokens).
2. **OpenCode:** usa o clone externo sob demanda (`AGENTS.md` + `_tools/vault.py`); **não** há copia de notas. Teste real: `python "C:\Projetos\_referencias\lihfolk-v2-vault\LihFolk Vault V2\_tools\vault.py" "pets eggs odds fusion datastore session lock" -k 3` -> 3 notas + SYMPTOMS; custo de referência ~**575 tokens** por busca.
3. **Obsidian local:** os 12 snippets foram copiados sem edição para `.obsidian/snippets/` com crédito em `ATTRIBUTION.md`; a camada `zz-aether-forge-palette.css` adapta a paleta Aether Forge e cores de pasta; `lihfolk-graph` ficou apenas em `.obsidian/plugins/` (ignorado). O cofre funciona 100% com CSS + `graph.json` nativo.
4. **Não copiar** notas do clone para `docs/vault/`; consulte o clone externo e registre apenas decisoes/aprendizados próprios ([[ADR-005 - Uso Controlado de Skills Externas]]).

## Ligações

- [[000 - Home Aether Forge]] · [[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)]] · [[ADR-005 - Uso Controlado de Skills Externas]] · `docs/tooling/guia-obsidian.md`
