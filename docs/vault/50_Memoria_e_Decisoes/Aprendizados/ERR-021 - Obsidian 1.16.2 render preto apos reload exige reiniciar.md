---
id: ERR-021
tipo: erro
dominio: agentes
gravidade: media
data: 2026-12-22
commit: 0502eb6
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [docs/tooling/guia-obsidian.md, debug_screenshots/tooling/obsidian_vault_home_v4.png, debug_screenshots/tooling/obsidian_vault_graph_v4.png]
tags: [bug, ui]
---

# ERR-021 - Obsidian 1.16.2 render preto após reload exige reiniciar

- **Domínio:** agentes · **Gravidade:** media · **Status:** resolvido
- **Data:** 2026-12-22 · **Commit de referência:** `0502eb6` (vault v2.3; quirk observado nas capturas)
- **Versão de referência:** v263

## Sintoma

No Obsidian **1.16.2**, após executar `Reload app without saving` com arquivos atualizados, a janela ficou completamente preta mesmo com a troca de nota ainda respondendo; capturas por `PrintWindow` e `CopyFromScreen` saíam pretas. Foi necessário capturar novamente após reiniciar o aplicativo (`debug_screenshots/tooling/obsidian_vault_home_v4.png` e `obsidian_vault_graph_v4.png`).

## Causa raiz

O reload interno do Obsidian 1.16.2 deixou o processo em um estado sem pintura do painel; o processo antigo não voltou a renderizar a vault recarregada.

## Correção aplicada

- Fechar o processo Obsidian e reabrir `C:\Apps\Obsidian\Obsidian.exe` com `obsidian://open?vault=NOME-DO-JOGO` restaurou a renderização.
- Capturar com `PrintWindow`/helper local e conferir o PNG antes de aceitar; registrar o quirk em `docs/tooling/guia-obsidian.md`.

## Regra preventiva

Após reload no Obsidian 1.16.2, reinicie o app antes de capturar prints.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[docs/tooling/guia-obsidian|Guia do Obsidian]] · [[ERR-019 - Spellcheck em ingles e marcadores AUTO visiveis no Obsidian]] · [[ERR-020 - Ruido no grafo do Obsidian e notas legadas misturadas]]
