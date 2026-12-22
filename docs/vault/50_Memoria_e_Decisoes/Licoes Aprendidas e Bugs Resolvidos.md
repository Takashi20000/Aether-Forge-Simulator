---
id: licoes-aprendidas
tipo: referencia
dominio: decisoes
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/sfxmint_fetch.py, tools/sfxmint_daily.ps1, AGENTS.md, docs/qa/2026-12-20-auditoria-completa-hud.md, docs/qa/2026-12-21-lote-4-admin-polimento-final.md]
tags: [decisao, bug]
aliases: ["Lições Aprendidas e Bugs Resolvidos"]
---

# Lições Aprendidas e Bugs Resolvidos

Registro curto para não repetir erros. Detalhes completos: [[MOC - QA e Auditorias]], [[MOC - Memoria e ADRs]], `DEVLOG.md`.

## Tooling (22/12/2026)

- **SFXMint HTTP 429 (`download_limit`):** a cota diária e 3 downloads/dia e o corpo do erro pode conter URL assinada `/pay/...`. `tools/sfxmint_fetch.py` agora: para o loop imediatamente no 429, imprime baixados-esta-execução + prontos X/15 + faltam Y/15 + reset 00:00 UTC / 21:00 BRT e **redige URLs `/pay/...` e Bearer** em logs (`sanitizar_texto`). Idempotencia real: só pula arquivo existente com `tamanho > 0` (preserva `ui_click.ogg`, `ui_toggle.ogg`, `ui_notify.ogg`).
- **Não repetir 429 de outro IP/endereco:** respeitar o limite; automatizar apenas após o reset.
- **OpenCode — launcher x CLI real:** `where opencode` aponta para `C:\Users\w\AppData\Local\opencode-infinite\bin\opencode.cmd`, que e um stub do launcher `opencodeinf` (não e o CLI). O binário real do OpenCode Desktop e `C:\Users\w\AppData\Local\Programs\ai.opencode.desktop\resources\opencode-cli.exe` (**opencode v2.62.7**), que suporta `mcp list`/`mcp auth` e respondeu `figma connected`, `blender connected`, `sfxmint connected`.
- **Claude Code x OpenCode para MCP:** `claude mcp list` pode mostrar `figma Needs authentication` mesmo com o OpenCode autenticado (cada cliente guarda seu próprio OAuth). Conferir o cliente certo antes de concluir que o MCP caiu.
- **Obsidian:** estado volátil (`workspace*.json`, cache, plugins, `community-plugins.json`) nunca vai para o Git; só `app.json`, `appearance.json`, `graph.json` e `snippets/*.css` + `ATTRIBUTION.md`. Fazer backup antes de mexer em configs globais.
- **Editar scripts PowerShell:** evitar `$Nome:` dentro de string (usar `${Nome}:`); validar com `[System.Management.Automation.Language.Parser]::ParseFile` antes de rodar.
- **OpenCode Automations:** já existia a automação diária de gates (`verify.ps1`, 09:00 America/Sao_Paulo); não duplicar a coleta SFXMint no Automation — Task Scheduler (`AetherForge-SFXMint-Daily`, 21:05, `-StartWhenAvailable`) roda sem tokens e com o app fechado.

## Lotes 0–4 (auditoria HUD v263)

- **Lote 0–1 (20/12):** design system, ovos e pilha de topo; corrigiram botões borrados, Roleta creme/ilegivel, Config/Anuncio x Guia (18 px), prompts invisíveis e overlay do Meteoro. Lição: **prompt com `MaxDistance` alto fica oculto** — validar distância e ordem (`AlwaysOnTop`) em prints reais.
- **Lote 2 (21/12):** menus principais (Roleta, Pets/Fusao, Loja, Diário); base commit `fd40c6b` -> `d092da9`.
- **Lote 3 (21/12):** menus secundários, Rebirth, Santuário e safe zones mobile; base `d092da9` -> `c0f4ade`. Lição: **medir colisão matemática** (`tools/qa/auditar_hud.luau`) e não confiar só em screenshot; PlayerList nativa ocupa ~220 px a direita e a zona de pulo 150 px embaixo.
- **Lote 4 (21/12):** Admin reescrito (`PAINEL ADM`), i18n e polimento final; base `c0f4ade` -> `31a1b7b`, **publicado v263** em 21/12 (build 1035,5 KB, HTTP 200). Fechou 8/8 críticos e 17/18 altos; **1 residual:** `Loja > Moedas` `EM BREVE` por falta de Developer Products reais ([[ADR-002 - Placeholders EM BREVE em Moedas]]).
- **Lição geral:** nunca publicar junto de mudança de tooling; `ClientAnimationController` e outros arquivos da v263 permanecem intocados; gates e Play com `MessageError = 0` antes de qualquer declaracao de pronto.
