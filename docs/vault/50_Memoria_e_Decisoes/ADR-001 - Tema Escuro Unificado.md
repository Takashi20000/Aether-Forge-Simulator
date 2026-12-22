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
- **Contexto:** telas antigas misturavam tons; a auditoria HUD (20/12/2026) apontou contraste inconsistente e botões borrados. O cofre Obsidian também precisava de tema coerente com o jogo.

## Decisão

- `src/client/UiTheme.luau` e a **única fonte de tokens visuais** do jogo (paleta escura "glossy RPG": `Fundo 18,22,32`, `Cartao 28,34,48`, `Dourado 255,205,90`, `Ciano 100,225,255`, semânticas etc.; ver [[Design System (UiTheme e Icones)]]).
- Telas novas/refeitas usam os tokens e componentes `UiTheme.botao`/`glossy`; não introduzir paleta paralela.
- No cofre Obsidian: tema escuro (`theme: obsidian`), acento `#64e1ff`, 12 snippets Celestial (CC BY 4.0, LihFolk Vault V2) + camada local `zz-aether-forge-palette.css` com a paleta Aether e cores de pasta; `graph.json` usa a mesma paleta por tag.

## Consequências

- Mudança de token exige atualizar `UiTheme.luau`, a nota de design system e prints 16:9; a paleta dos snippets do cofre e apenas cosmetica de documentação.
- Telas aprovadas na v263 não devem ser refeitas sem pedido explícito.

## Fontes

- `src/client/UiTheme.luau`, `.obsidian/appearance.json`, `.obsidian/snippets/ATTRIBUTION.md`, [[MOC - UI e UX]].
