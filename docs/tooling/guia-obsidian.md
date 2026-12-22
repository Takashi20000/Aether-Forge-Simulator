# Guia do Obsidian (cofre do projeto)

Status 22/12/2026: **cofre v2 "cérebro de contexto infinito"** (Obsidian 1.12.7, `C:\Users\w\AppData\Local\Programs\Obsidian\Obsidian.exe`). O cofre é a raiz do repositório (`C:\Projetos\NOME-DO-JOGO`), com configuração versionada em `.obsidian/` e validação automática por `tools/atualizar_vault.py`.

- **Números atuais:** **65 notas Markdown** (59 novas + 6 legadas preservadas), **436 wikilinks**, **23 tags**, **3 canvas**, **6 templates**, **6 ADRs**, **0 órfãs**.
- **Gate:** `python tools/atualizar_vault.py --check` → `VAULT_OK notas=65 links=436 tags=23 canvas=3 templates=6 adrs=6 orfas=0 json=OK sincronizado=OK`.
- **Mapa para agentes (nunca ler a vault inteira):** `python tools/atualizar_vault.py --resumo-agente` (< 600 tokens, ~1.892 caracteres).
- **Evidências (ignoradas pelo Git):** `debug_screenshots/tooling/obsidian_vault_home.png` e `debug_screenshots/tooling/obsidian_vault_graph.png`.

## 1. Abrir o cofre

1. Abra o Obsidian.
2. Escolha **Open folder as vault** / **Abrir pasta como cofre**.
3. Selecione `C:\Projetos\NOME-DO-JOGO`.
4. A home é `docs/vault/00_Home/000 - Home Aether Forge.md` (dashboard automático + MOCs + canvas + templates). O roteador é `docs/vault/00_Home/001 - Context Router (Guia para Agentes).md`.
5. As 6 notas legadas da raiz de `docs/vault/` (`00 - Painel Aether Forge.md` … `05 - Pets e Mundo.md`) foram preservadas com o conteúdo original e frontmatter atualizado.

O estado local (`workspace*.json`, cache, `community-plugins.json`, `core-plugins.json`, `plugins/`) é gerado pelo Obsidian e **nunca vai para o Git**. O cofre legado `vault/` foi preservado e fica fora do índice.

## 2. Estrutura da vault (`docs/vault/`)

```text
docs/vault/
├── 00 - Painel Aether Forge.md … 05 - Pets e Mundo.md   (6 legadas preservadas)
├── 00_Home/            (3)  Home, Context Router, Glossário e Convenções
├── 10_Arquitetura/     (7)  MOC, mapas Server/Client/Shared, remotes, DataStore, segurança
├── 20_Sistemas/       (16)  MOC + mineração, forja, pets, ovos, fusão, diário, roleta,
│                            poções, runas, códigos, presentes, rebirth, Santuário/Meteoro, loja, ADM
├── 30_UI_e_UX/         (5)  MOC, Design System, telas/modais, safe zones, pipeline Figma
├── 40_Arte_3D_e_Audio/ (5)  MOC, Blender+skills, catálogo 3D, SFXMint+manifesto, animações
├── 50_Memoria_e_Decisoes/ (9) MOC + ADR-001…ADR-006, lições, histórico v260–v263
├── 60_QA_e_Auditorias/ (3)  MOC, status auditoria HUD, checklist pré-publish
├── 70_Roadmap_e_Producao/ (3) MOC, próximos ciclos, backlog
├── 80_Biblioteca_Externa/ (2) índices LihFolk V2 e Blender Skills (clones ficam fora do repo)
├── 90_Templates/       (6)  Sistema, ADR, Asset 3D, Bug Post-Mortem, Lote QA, Novo Pet
└── 99_Canvas/          (3)  Arquitetura, Loop de Gameplay, Ecossistema de Agentes e Ferramentas
```

- As notas são **resumos curtos com ponteiros** para `src/`, `docs/` e ferramentas; `src/` continua sendo a fonte da verdade. Nunca copiar código de `src/` para a vault.
- **Frontmatter obrigatório (8 chaves):** `id, tipo, dominio, status, versao_ref, atualizado_em, arquivos_fonte, tags`. Templates usam `status: template`, `versao_ref: v263`, `arquivos_fonte: []` e tag `template`.
- **Tags do grafo:** `#home #sistema #arquitetura #ui #arte3d #audio #decisao #bug #qa #roadmap #referencia #template`.
- **Blocos automáticos:** `<!-- AUTO:START --> … <!-- AUTO:END -->` são preenchidos por `tools/atualizar_vault.py` (dashboard da Home, mapas de módulos, remotes, tabela SFX, catálogo 3D e skills Blender). Edite apenas o texto fora dos marcadores; nunca renomeie/duplique marcadores.

## 3. Tema, CSS e grafo

- `.obsidian/appearance.json`: tema escuro (`theme: "obsidian"`), acento `#64e1ff`, e 13 snippets habilitados: os **12 CSS Celestial** do **LihFolk Vault V2** (CC BY 4.0, copiados sem edição) + `zz-aether-forge-palette.css` (camada local com a paleta do jogo e cores de pasta).
- **Atribuição obrigatória:** `.obsidian/snippets/ATTRIBUTION.md` registra autor (LihFolk), licença CC BY 4.0, URLs e os arquivos copiados. Não remover esse arquivo.
- `.obsidian/graph.json`: `showOrphans: false`, `hideUnresolved: true`, `showTags: true`, `showAttachments: false` e 12 `colorGroups` por tag:
  `home #e2e8f0 · sistema #6ee696 · arquitetura #5b9dff · ui #f472d0 · arte3d #ffb347 · audio #c084fc · decisao #ffcd5a · bug #ff6b6b · qa #7dd3fc · roadmap #a3e635 · referencia #94a3b8 · template #e2e8f0`.
- **Plugin opcional local:** `lihfolk-graph` (2,1 KB, sem dependências) fica em `.obsidian/plugins/` (ignorado) e é declarado em `community-plugins.json` (também ignorado). O cofre funciona 100% com CSS + grafo nativo; não é necessário instalar plugin de terceiros.

## 4. O que é ignorado (`userIgnoreFilters` em `.obsidian/app.json`)

- Ferramentas/estado: `.git/`, `.obsidian/`, `.opencode/`, `.claude/`, `.serena/`, `node_modules/`, `debug_screenshots/`, `tools/_vendor/`.
- Cofre legado: `vault/`.
- Referências pesadas/binários: `assets/refs-ui/`, `assets/refs-3d/`, `assets/refs-3d-nobg/`, `assets/triagem-3d/`, `assets/triagem-gemini/`, `assets/raw_glb/`, `assets/rigged_fbx/`, `assets/archive_test/`, `assets/blender_src/`, `assets/obsidian/`, `assets/sfx/*.mp3|ogg|wav|flac|log`.
- Build/artefatos Roblox: `build.rbxl`, `build.rbxlx`, `*.rbxlx`, `*.rbxl`, `sourcemap.json`.

`PROJECT_STATE.md`, `DEVLOG.md`, `docs/qa/`, `docs/tooling/` e `docs/vault/` ficam indexados normalmente.

## 5. O que vai para o Git

O `.gitignore` ignora `.obsidian/*`, exceto:
- `.obsidian/app.json` (filtros/config);
- `.obsidian/appearance.json` (tema/snippets);
- `.obsidian/graph.json` (cores/filtros do grafo);
- `.obsidian/snippets/*.css` e `.obsidian/snippets/ATTRIBUTION.md`.

Ficam fora: `workspace*.json`, cache, `plugins/`, `community-plugins.json`, `core-plugins.json`, `assets/obsidian/`, áudios baixados, logs, `debug_screenshots/`, `assets/refs-ui/`, `.opencode/` (incluindo as 15 skills core Blender de terceiros) e `.claude/skills` (junction). **Sempre revisar `git status` antes do commit.**

## 6. Ferramentas e validação

```powershell
# Atualizar blocos AUTO (idempotente) e validar
python tools/atualizar_vault.py
python tools/atualizar_vault.py --check

# Mapa compacto para agentes (< 600 tokens)
python tools/atualizar_vault.py --resumo-agente

# Compatibilidade com handoffs antigos (delega para --check)
python tools/validar_vault.py

# Sintaxe dos scripts
python -m py_compile tools/atualizar_vault.py tools/validar_vault.py tools/sfxmint_fetch.py
```

`tools/atualizar_vault.py` (somente stdlib) lê `src/`, `assets/sfx/manifesto_sfx.json` e `debug_screenshots/tooling/blender_resumo.json` em modo read-only, atualiza os blocos AUTO e valida frontmatter, 100% dos wikilinks contra notas `.md`/`.canvas` do repo, canvas (JSON/nós/arestas/arquivos), JSONs do `.obsidian/`, snippets/atribuição, tags do grafo, órfãs e sincronização dos blocos. Aceita links simples (`[[Nota]]`), com `#seção`/alias, caminhos relativos ao repo e embeds `![[...]]`. `tools/validar_vault.py` apenas chama `--check`.

## 7. LihFolk Vault V2 (referência externa, CC BY 4.0)

- Clone local **fora do repositório:** `C:\Projetos\_referencias\lihfolk-v2-vault` (commit `43ba05dbad93e9ff4e4b06633d10260ca59f0602`; 59 seções, ~1.333 notas).
- **Claude Code:** plugin oficial `lihfolk@lihfolk` v2.5.0 instalado no escopo de usuário (marketplace `lihfolk`; 28 skills, 3 agentes, 1 hook; custo always-on ~**1.311 tokens/sessão**; skills sob demanda ~**880–6.100 tokens**).
- **OpenCode:** usa o clone externo sob demanda via `AGENTS.md` + `_tools/vault.py`; teste real de busca retornou 3 notas + `SYMPTOMS` a ~**575 tokens**. **Nenhuma nota do LihFolk foi copiada** para `docs/vault/`.
- Só os 12 snippets CSS foram copiados (com atribuição) e o plugin local opcional `lihfolk-graph`; o restante permanece no clone externo. Detalhes: `docs/vault/80_Biblioteca_Externa/Indice LihFolk Vault V2 (59 Secoes).md` e ADR-005.

## 8. Relação com memory-graph, Graphify e Serena

- **Obsidian (`docs/vault/`):** conhecimento humano, navegação por links e contexto de produto (resumos com ponteiros).
- **memory-graph** (MCP local `memory-mcp.cjs`): memória de sessões/agentes; guarda preferências permanentes (ex.: política de áudio ADR-006 em `Politica de Audio (ADR-006)`), não um espelho da vault.
- **Graphify:** grafo automático de código/arquitetura; fica fora de `docs/vault/`.
- **Serena:** busca simbólica no código.
- Regra: roteie pelo Context Router/`--resumo-agente` (1–2 notas), confira números em `src/shared/GameConfig.luau`/configs e rode `--check` após qualquer alteração na vault.
