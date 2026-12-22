---
id: adr-001-tema-escuro
tipo: adr
dominio: ui
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/client/UiTheme.luau, .obsidian/appearance.json, .obsidian/snippets/zz-aether-forge-palette.css]
tags: [decisao, ui]
---

# ADR-001 - Tema Escuro Unificado

- **Status:** Aceito (v263; reafirmado em 22/12/2026)
- **Contexto:** telas antigas misturavam tons; a auditoria HUD (20/12/2026) apontou contraste inconsistente e botoes borrados. O cofre Obsidian tambem precisava de tema coerente com o jogo.

## Decisao

- `src/client/UiTheme.luau` e a **unica fonte de tokens visuais** do jogo (paleta escura "glossy RPG": `Fundo 18,22,32`, `Cartao 28,34,48`, `Dourado 255,205,90`, `Ciano 100,225,255`, semanticas etc.; ver [[Design System (UiTheme e Icones)]]).
- Telas novas/refeitas usam os tokens e componentes `UiTheme.botao`/`glossy`; nao introduzir paleta paralela.
- No cofre Obsidian: tema escuro (`theme: obsidian`), acento `#64e1ff`, 12 snippets Celestial (CC BY 4.0, LihFolk Vault V2) + camada local `zz-aether-forge-palette.css` com a paleta Aether e cores de pasta; `graph.json` usa a mesma paleta por tag.

## Consequencias

- Mudanca de token exige atualizar `UiTheme.luau`, a nota de design system e prints 16:9; a paleta dos snippets do cofre e apenas cosmetica de documentacao.
- Telas aprovadas na v263 nao devem ser refeitas sem pedido explicito.

## Fontes

- `src/client/UiTheme.luau`, `.obsidian/appearance.json`, `.obsidian/snippets/ATTRIBUTION.md`, [[MOC - UI e UX]].
