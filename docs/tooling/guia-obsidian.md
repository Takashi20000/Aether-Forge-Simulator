# Guia do Obsidian (cofre do projeto)

Status 22/12/2026: **cofre v2.3 — memória histórica, diretrizes, ERR/WIN e `--licoes`** (Obsidian 1.16.2, `C:\Users\w\AppData\Local\Programs\Obsidian\Obsidian.exe`). O cofre é a raiz do repositório (`C:\Projetos\NOME-DO-JOGO`), com configuração versionada em `.obsidian/` e validação automática por `tools/atualizar_vault.py`.

- **Números atuais:** **107 notas Markdown** (101 novas + 6 legadas preservadas), **1.062 wikilinks**, **25 tags**, **4 canvas**, **7 templates**, **12 ADRs**, **20 ERR**, **11 WIN**, **0 órfãs**.
- **Gate:** `python tools/atualizar_vault.py --check` → `VAULT_OK notas=107 links=1062 tags=25 canvas=4 templates=7 adrs=12 err=20 win=11 orfas=0 json=OK sincronizado=OK`.
- **Mapa para agentes (nunca ler a vault inteira):** `python tools/atualizar_vault.py --resumo-agente` (< 650 tokens, ~2.187 caracteres) e, antes de tarefa num domínio, `python tools/atualizar_vault.py --licoes <dominio>` (< 450 tokens/domínio).
- **Evidências (ignoradas pelo Git):** `debug_screenshots/tooling/obsidian_vault_home.png`, `obsidian_vault_graph.png` e versões `v4` quando capturadas.

## 1. Abrir o cofre

1. Abra o Obsidian.
2. Escolha **Open folder as vault** / **Abrir pasta como cofre**.
3. Selecione `C:\Projetos\NOME-DO-JOGO`.
4. A home é `docs/vault/00_Home/000 - Home Aether Forge.md` (dashboard automático + MOCs + canvas + templates). O roteador é `docs/vault/00_Home/001 - Context Router (Guia para Agentes).md`.
5. As 6 notas legadas da raiz de `docs/vault/` (`00 - Painel Aether Forge.md` … `05 - Pets e Mundo.md`) foram preservadas com o conteúdo original, `status: historico` e tag `historico`.

O estado local (`workspace*.json`, cache, `community-plugins.json`, `core-plugins.json`, `plugins/`) é gerado pelo Obsidian e **nunca vai para o Git**. O cofre legado `vault/` foi preservado e fica fora do índice.

## 2. Estrutura da vault (`docs/vault/`)

```text
docs/vault/
├── 00 - Painel Aether Forge.md … 05 - Pets e Mundo.md   (6 legadas preservadas)
├── 00_Home/                (3)  Home, Context Router, Glossário e Convenções
├── 10_Arquitetura/         (7)  MOC, mapas Server/Client/Shared, remotes, DataStore, segurança
├── 20_Sistemas/           (16)  MOC + mineração, forja, pets, ovos, fusão, diário, roleta,
│                                poções, runas, códigos, presentes, rebirth, Santuário/Meteoro, loja, ADM
├── 30_UI_e_UX/             (5)  MOC, Design System, telas/modais, safe zones, pipeline Figma
├── 40_Arte_3D_e_Audio/     (5)  MOC, Blender+skills, catálogo 3D, SFXMint+manifesto, animações
├── 50_Memoria_e_Decisoes/ (15)  MOC, ADR-001…ADR-012, Lições (índice), Histórico (stub compat)
│   ├── Historia/           (4)  Linha do Tempo (AUTO Git), Releases (Completo),
│   │                            Diretrizes e Princípios, Absorção do Cofre/Relatórios
│   └── Aprendizados/      (31)  20 ERR (ERR-001…ERR-020) + 11 WIN (WIN-001…WIN-011)
├── 60_QA_e_Auditorias/     (3)  MOC, status auditoria HUD, checklist pré-publish
├── 70_Roadmap_e_Producao/  (3)  MOC, próximos ciclos, backlog
├── 80_Biblioteca_Externa/  (2)  índices LihFolk V2 e Blender Skills (clones fora do repo)
├── 90_Templates/           (7)  Sistema, ADR, Asset 3D, Bug Post-Mortem, Lote QA, Novo Pet, Aprendizado (ERR/WIN)
└── 99_Canvas/              (4)  Arquitetura, Loop de Gameplay, Ecossistema de Agentes, Linha do Tempo e Lições
```

- As notas são **resumos curtos com ponteiros** para `src/`, `docs/` e ferramentas; `src/` continua sendo a fonte da verdade. Nunca copiar código de `src/` para a vault.
- **Frontmatter obrigatório (8 chaves):** `id, tipo, dominio, status, versao_ref, atualizado_em, arquivos_fonte, tags`. Templates usam `status: template`, `versao_ref: v263`, `arquivos_fonte: []` e tag `template`. Cards `ERR-XXX`/`WIN-XXX` acrescentam `data, commit` (e `gravidade` nos ERR), com `id` igual ao prefixo do arquivo, numeração sequencial e link obrigatório no índice `Licoes Aprendidas e Bugs Resolvidos.md`.
- **Tags do grafo (13):** `#home #sistema #arquitetura #ui #arte3d #audio #decisao #bug #qa #roadmap #referencia #template #historico`.
- **Blocos automáticos:** `%% AUTO:START %%` … `%% AUTO:END %%` (comentário oculto do Obsidian) são preenchidos por `tools/atualizar_vault.py` (dashboard da Home, mapas de módulos, remotes, tabela SFX, catálogo 3D, skills Blender e últimos commits na Linha do Tempo com fronteira fixa `b3cb48a`). Edite apenas o texto fora dos marcadores; **nunca** use `<!-- AUTO:START -->` (visível e rejeitado pelo `--check`). `spellcheck=false` no `.obsidian/app.json` evita sublinhado em inglês.

## 3. Tema, CSS e grafo

- `.obsidian/appearance.json`: tema escuro (`theme: "obsidian"`), acento `#64e1ff`, e 13 snippets habilitados: os **12 CSS Celestial** do **LihFolk Vault V2** (CC BY 4.0, copiados sem edição) + `zz-aether-forge-palette.css` (camada local com a paleta do jogo e cores de pasta).
- **Atribuição obrigatória:** `.obsidian/snippets/ATTRIBUTION.md` registra autor (LihFolk), licença CC BY 4.0, URLs e os arquivos copiados. Não remover esse arquivo.
- `.obsidian/graph.json`: `search: "path:docs/vault/"` (esconde ruído do restante do repo), `showOrphans: false`, `hideUnresolved: true`, `showTags: false`, `showAttachments: false` e 13 `colorGroups` por tag:
  `home #e2e8f0 · sistema #6ee696 · arquitetura #5b9dff · ui #f472d0 · arte3d #ffb347 · audio #c084fc · decisao #ffcd5a · bug #ff6b6b · qa #7dd3fc · roadmap #a3e635 · referencia #94a3b8 · template #e2e8f0 · historico #7a6194`.
- **Plugin opcional local:** `lihfolk-graph` (2,1 KB, sem dependências) fica em `.obsidian/plugins/` (ignorado) e é declarado em `community-plugins.json` (também ignorado). O cofre funciona 100% com CSS + grafo nativo; não é necessário instalar plugin de terceiros.

## 4. O que é ignorado (`userIgnoreFilters` em `.obsidian/app.json`)

- Ferramentas/estado: `.git/`, `.obsidian/`, `.opencode/`, `.claude/`, `.serena/`, `node_modules/`, `debug_screenshots/`, `tools/_vendor/`.
- Cofre legado: `vault/`.
- Referências pesadas/binários: `assets/refs-ui/`, `assets/refs-3d/`, `assets/refs-3d-nobg/`, `assets/triagem-3d/`, `assets/triagem-gemini/`, `assets/raw_glb/`, `assets/rigged_fbx/`, `assets/archive_test/`, `assets/blender_src/`, `assets/obsidian/`, `assets/sfx/*.mp3|ogg|wav|flac|log`.
- Build/artefatos Roblox: `build.rbxl`, `build.rbxlx`, `*.rbxlx`, `*.rbxl`, `sourcemap.json`.

`PROJECT_STATE.md`, `DEVLOG.md`, `docs/qa/`, `docs/tooling/` e `docs/vault/` ficam indexados normalmente.

## 5. O que vai para o Git

O `.gitignore` ignora `.obsidian/*`, exceto:
- `.obsidian/app.json` (filtros/config/spellcheck);
- `.obsidian/appearance.json` (tema/snippets);
- `.obsidian/graph.json` (cores/filtros do grafo);
- `.obsidian/snippets/*.css` e `.obsidian/snippets/ATTRIBUTION.md`.

Ficam fora: `workspace*.json`, cache, `plugins/`, `community-plugins.json`, `core-plugins.json`, `assets/obsidian/`, áudios baixados, logs, `debug_screenshots/`, `assets/refs-ui/`, `.opencode/` (incluindo as 15 skills core Blender de terceiros) e `.claude/skills` (junction). **Sempre revisar `git status` antes do commit e usar stage escopado** (sessões concorrentes).

## 6. Ferramentas e validação

```powershell
# Atualizar blocos AUTO (idempotente) e validar
python tools/atualizar_vault.py
python tools/atualizar_vault.py --check

# Mapa compacto para agentes (< 650 tokens)
python tools/atualizar_vault.py --resumo-agente

# Lições de um domínio (< 450 tokens) ou visão geral
python tools/atualizar_vault.py --licoes blender
python tools/atualizar_vault.py --licoes all-resumo

# Compatibilidade com handoffs antigos (delega para --check)
python tools/validar_vault.py

# Sintaxe dos scripts
python -m py_compile tools/atualizar_vault.py tools/validar_vault.py tools/sfxmint_fetch.py
```

`tools/atualizar_vault.py` (somente stdlib) lê `src/`, `assets/sfx/manifesto_sfx.json`, `debug_screenshots/tooling/blender_resumo.json` e `git log` (até `FRONTEIRA_GITLOG = "b3cb48a"`) em modo read-only, atualiza os blocos AUTO e valida frontmatter, 100% dos wikilinks contra notas `.md`/`.canvas` do repo, canvas (JSON/nós/arestas/arquivos), JSONs do `.obsidian/`, snippets/atribuição, tags do grafo, órfãs, cards ERR/WIN (sequência, campos, seções e link no índice), ADRs sequenciais, canvas obrigatórios, tamanho de `--licoes`/`--resumo-agente` e sincronização dos blocos. Aceita links simples (`[[Nota]]`), com `#seção`/alias, caminhos relativos ao repo e embeds `![[...]]`. `tools/validar_vault.py` apenas chama `--check`. `--licoes <dominio>` imprime apenas as Regras Preventivas (ERR) e os padrões "Quando repetir" (WIN) do domínio (`ui, economia, arquitetura, blender, sfx, studio, ci, git, agentes, moderacao`).

## 7. LihFolk Vault V2 (referência externa, CC BY 4.0)

- Clone local **fora do repositório:** `C:\Projetos\_referencias\lihfolk-v2-vault` (commit `43ba05dbad93e9ff4e4b06633d10260ca59f0602`; 59 seções, ~1.333 notas).
- **Claude Code:** plugin oficial `lihfolk@lihfolk` v2.5.0 instalado no escopo de usuário (marketplace `lihfolk`; 28 skills, 3 agentes, 1 hook; custo always-on ~**1.311 tokens/sessão**; skills sob demanda ~**880–6.100 tokens**).
- **OpenCode:** usa o clone externo sob demanda via `AGENTS.md` + `_tools/vault.py`; teste real de busca retornou 3 notas + `SYMPTOMS` a ~**575 tokens**. **Nenhuma nota do LihFolk foi copiada** para `docs/vault/`.
- Só os 12 snippets CSS foram copiados (com atribuição) e o plugin local opcional `lihfolk-graph`; o restante permanece no clone externo. Detalhes: `docs/vault/80_Biblioteca_Externa/Indice LihFolk Vault V2 (59 Secoes).md` e ADR-005.

## 8. Relação com memory-graph, Graphify e Serena

- **Obsidian (`docs/vault/`):** conhecimento humano, navegação por links e contexto de produto (resumos com ponteiros).
- **memory-graph** (MCP local `memory-mcp.cjs`): memória de sessões/agentes; guarda preferências e regras críticas (ex.: política de áudio ADR-006, `--licoes <dominio>`, stage escopado, reabrir `build.rbxlx` antes de QA Studio), não um espelho da vault.
- **Graphify:** grafo automático de código/arquitetura; fica fora de `docs/vault/`.
- **Serena:** busca simbólica no código.
- Regra: roteie pelo Context Router/`--resumo-agente` (1–2 notas), rode `--licoes <dominio>`, confira números em `src/shared/GameConfig.luau`/configs e rode `--check` após qualquer alteração na vault.
