---
id: adr-009-isolamento-kits
tipo: adr
dominio: agentes
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [C:/Users/w/.config/opencode/AGENTS.md, C:/Users/w/.config/opencode/KIT_ROBLOX.md, C:/Users/w/.config/opencode/KIT_WEB.md, default.project.json]
tags: [decisao, arquitetura]
aliases: ["ADR-009 - Isolamento de Kits (Roblox vs Web)"]
---

# ADR-009 - Isolamento de Kits (Roblox vs Web)

- **Status:** Aceito (configuração global do OpenCode, vigente desde 22/12/2026)
- **Contexto:** o ambiente do usuário atende projetos Roblox e projetos Web. Carregar o kit errado (ou os dois) infla o contexto, induz skills/comandos inadequados e mistura regras (por exemplo, `verify.ps1`/Rojo x Vite/Next/SEO). O roteamento precisa ser decidido por evidência na raiz do projeto.

## Decisão

1. **Inspecionar a raiz antes de agir:**
   - **Kit Roblox** se houver `default.project.json`, `*.project.json`, arquivos `.luau` ou as pastas `src/ServerScriptService`, `src/ReplicatedStorage`, `src/StarterPlayer`.
   - **Kit Web** se houver `package.json`, `index.html`, `*.html`, `vite.config.*`, `next.config.*` ou `src/` com `.tsx`, `.jsx`, `.css`.
2. **Carregar apenas o kit correspondente:**
   - **Roblox:** ler `C:\Users\w\.config\opencode\KIT_ROBLOX.md` e usar as skills `roblox-luau`, `roblox-visual-and-marketing`, `graphify`, `karpathy-guidelines`.
   - **Web:** ler `C:\Users\w\.config\opencode\KIT_WEB.md` e usar as skills `ui-ux-pro-max`, `impeccable`, `performance-optimization`, `accessibility-engineering`, `landing-page-copy`, `content-and-copy`, `seo-keyword`, `seo-onpage`, `seo-technical`, `seo-aeo-geo`.
3. **Se os dois conjuntos de marcadores existirem:** escolher pelo pedido explícito do usuário e declarar o kit ativo; se o pedido for ambíguo, fazer uma pergunta curta **antes** de carregar qualquer kit.
4. **Nunca carregar os dois kits** na mesma sessão sem troca declarada de tarefa; não ler `KITS-INSTALLED.md` sem necessidade.

## Consequências

- Este repositório é **Kit Roblox** (`default.project.json`, `src/server`, `src/client`, `src/shared`); documentos de tooling/web citados nas notas (Figma, OpenCode, Obsidian) não mudam o kit.
- Custo de contexto menor e menos risco de rodar gates/comandos de Web em projeto Roblox.
- Complementa [[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)]]: contexto sob demanda dentro do kit certo.
- Verificação: qualquer sessão nova declara o kit ativo antes de editar/rodar comandos.

## Fontes

- `C:\Users\w\.config\opencode\AGENTS.md`, `KIT_ROBLOX.md`, `KIT_WEB.md`, `KITS-INSTALLED.md`; `default.project.json` deste repositório.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[001 - Context Router (Guia para Agentes)]] · [[000 - Home Aether Forge]]
