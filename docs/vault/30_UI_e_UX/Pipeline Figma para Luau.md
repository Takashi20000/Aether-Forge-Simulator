---
id: pipeline-figma-luau
tipo: guia
dominio: ui
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/tooling/pipeline-figma.md, src/client/UiTheme.luau, src/shared/config/IconsConfig.luau, src/client/UiIcons.luau]
tags: [ui, referencia]
---

# Pipeline Figma para Luau

Guia operacional: `docs/tooling/pipeline-figma.md`. Endpoint remoto oficial: `https://mcp.figma.com/mcp` (OAuth pelo navegador; sem PAT).

## 1. Status real do MCP (22/12/2026)

- **OpenCode CLI 2.62.7:** `opencode-cli.exe mcp list` -> **figma connected** (servidor MCP remoto respondendo autenticado). Executavel real em `C:\Users\w\AppData\Local\Programs\ai.opencode.desktop\resources\opencode-cli.exe` (o `opencode.cmd` em `opencode-infinite\bin` e apenas um stub do launcher `opencodeinf`; nao usar).
- **Claude Code:** `claude mcp list` -> `figma` `Needs authentication` (HTTP). Autenticar em `/mcp` -> `figma` -> `Authenticate`.
- **OpenCode Desktop (se precisar refazer login):** abrir o app -> `/mcps` -> `figma` -> **Sign in** (abre OAuth no navegador; nunca automatizar abertura de janela bloqueante).
- Aviso OpenCode CLI: `opencode-cli.exe mcp list`; `mcp auth figma` existe para reautenticar quando o servidor pedir login. Nao gravar tokens/PAT no repo.

## 2. Tokens Figma -> `UiTheme.luau`

- Nomear estilos/variaveis com os papeis do jogo (`Fundo`, `Cartao`, `CartaoClaro`, `Borda`, `Dourado`, `Ciano`, `Roxo`, `Verde`, `Vermelho`, `Texto`, `TextoSuave`, `TextoEscuro`, semantica `sucesso/acao/aviso/perigo/info/premium`, `raio/pequeno|medio|grande|pilula`, `fonte/mini|pequena|corpo|titulo|destaque`).
- Tabela de referencia completa em [[Design System (UiTheme e Icones)]] e `docs/tooling/pipeline-figma.md`.
- So alterar `UiTheme.luau` para tokens aprovados; telas v263 nao devem ser refeitas ([[ADR-001 - Tema Escuro Unificado]]).

## 3. Icones (PNG -> IconsConfig)

1. Exportar **PNG quadrado com fundo transparente**, sem sombra/brilho chumbado; 512x512 (ou 1024x1024), legivel em 28–64 px.
2. Subir no Roblox (Asset Manager ou pipeline de icones) e registrar o `rbxassetid://` real em `src/shared/config/IconsConfig.luau` (72 chaves atuais geradas por `tools/pipeline_icones_gemini.py`).
3. `UiIcons.luau` consome `IconsConfig.url(chave)`; se vazio, cai no fallback desenhado.
4. **Nunca inventar IDs** nem preencher icones de placeholders `EM BREVE` sem asset real (ex.: pacotes de `Loja > Moedas`).

## 4. Fluxo de trabalho

Figma (prototipo/estilos) -> leitura MCP (`get_design_context`/`get_metadata`/`get_screenshot` conforme ferramentas expostas) -> implementacao em `src/client/ui` + `UiTheme`/`IconsConfig` -> auditoria visual 16:9 e safe zones ([[Safe Zones Mobile e Desktop]]) -> `tools/ci/verify.ps1` + Play sem erros -> publicar somente com aprovacao.

## Ligacoes

- [[MOC - UI e UX]] · [[Mapa de Telas e Modais]] · [[MOC - Arquitetura]]
