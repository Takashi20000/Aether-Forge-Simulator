# Guia do Obsidian (cofre do projeto)

Status 23/12/2026: **cofre v4.3 / layout Obsidian v4.3** — Home com `Acesso Rápido` 3×3, `História e Aprendizados` 2×2, `Trava Ativa` 3+2 (3 travas + 2 regras em grade escopada) e `Notas Legadas Preservadas` 3×2 (6 links), **2 presets do grafo** (constelação macro + zoom leitura), memória histórica, diretrizes, ERR/WIN e `--licoes` (Obsidian 1.16.2, `C:\Apps\Obsidian\Obsidian.exe`). O cofre é a raiz do repositório (`C:\Projetos\NOME-DO-JOGO`), com configuração versionada em `.obsidian/` e validação automática por `tools/atualizar_vault.py`.

- **Números atuais:** **120 notas Markdown** (114 novas + 6 legadas preservadas), **1.190 wikilinks**, **26 tags**, **4 canvas**, **7 templates**, **12 ADRs**, **23 ERR**, **16 WIN**, **0 órfãs**.
- **Gate:** `python tools/atualizar_vault.py --check` → `VAULT_OK notas=120 links=1190 tags=26 canvas=4 templates=7 adrs=12 err=23 win=16 orfas=0 json=OK sincronizado=OK`.
- **Mapa para agentes (nunca ler a vault inteira):** `python tools/atualizar_vault.py --resumo-agente` (< 560 tokens; ~2.235 caracteres / ~559 tokens) e, antes de tarefa num domínio, `python tools/atualizar_vault.py --licoes <dominio>` (< 390 tokens/domínio; todos os 10 domínios validados, maior ~379 tokens em `agentes`).
- **Evidências (ignoradas pelo Git):** `debug_screenshots/tooling/obsidian_vault_home_v5.png`, `obsidian_vault_graph_v5.png`; versões anteriores `v4` e iniciais preservadas; a captura v6 da rodada v4.2 fica em `obsidian_vault_home_v6.png` (Trava Ativa 3+2), `obsidian_vault_home_v6_topo.png` (contadores) e `obsidian_vault_graph_v6.png`.
- **Escrita única:** `tools/atualizar_vault.py` é o único escritor automatizado da vault (agora com `--dry-run`, `--aprovar-sha256`, revalidação SHA-256, `os.replace` atômico e rollback); `tools/crew.py` é só logbook local de agentes e `95_Fontes_Brutas/` é raw imutável.

## 1. Abrir o cofre

1. Abra o Obsidian.
2. Escolha **Open folder as vault** / **Abrir pasta como cofre**.
3. Selecione `C:\Projetos\NOME-DO-JOGO`.
4. A home é `docs/vault/00_Home/000 - Home Aether Forge.md` (dashboard automático + MOCs + canvas + templates). O roteador é `docs/vault/00_Home/001 - Context Router (Guia para Agentes).md`.
5. As 6 notas legadas da raiz de `docs/vault/` (`00 - Painel Aether Forge.md` … `05 - Pets e Mundo.md`) foram preservadas com o conteúdo original, `status: historico` e tag `historico`.
6. **Quirk do Obsidian 1.16.2:** depois de `Reload app without saving`, a janela pode ficar preta; feche o processo e reabra o app antes de capturar prints ([[ERR-021 - Obsidian 1.16.2 render preto apos reload exige reiniciar]]).

A Home v4.2 mantém o callout superior em **linha única** (`v263 (3cce5c0)` + `vault v4.2 / Obsidian v4.2`) sem duplicar o bloco `Status Atual`. `Acesso Rápido` tem 9 rotas em grade 3×3; os 4 cards históricos ficam no callout próprio `História e Aprendizados` em grade 2×2 (CSS escopado `aether-historia`). A `Trava Ativa` virou o callout escopado `[!aether-trava]` com **3+2**: a primeira linha traz as 3 travas (Controller/ADR-003, Publicação manual/ADR-011, Áudio e IDs reais/ADR-006) e a segunda linha as 2 regras (Contexto sob demanda/ADR-004, Segredos e Git/ERR-018), em grade de 6 colunas (`li` 1–3 com `span 2`, `li` 4–5 com `span 3`) definida em `zz-aether-forge-palette.css` e validada pelo `--check`.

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
├── 40_Arte_3D_e_Audio/     (6)  MOC, Blender+skills, pipeline híbrido Meshy, catálogo 3D,
│                                SFXMint+manifesto, animações
├── 50_Memoria_e_Decisoes/ (59)  MOC, ADR-001…ADR-012, Lições (índice), Histórico (stub compat),
│   ├── Historia/           (4)  Linha do Tempo (AUTO Git), Releases (Completo),
│   │                            Diretrizes e Princípios, Absorção do Cofre/Relatórios
│   ├── Aprendizados/      (39)  23 ERR (ERR-001…ERR-023) + 16 WIN (WIN-001…WIN-016)
│   └── Crew/               (1)  README gerenciado + logbook operacional (`YYYY-MM-DD.md`, `lessons.md` fora do check)
├── 60_QA_e_Auditorias/     (4)  MOC, status auditoria HUD, auditoria técnica pós-v263, checklist pré-publish
├── 70_Roadmap_e_Producao/  (3)  MOC, próximos ciclos, backlog
├── 80_Biblioteca_Externa/  (3)  índices LihFolk V2 e Blender Skills + Referência Second Brain, LLM Wiki e Crew
├── 90_Templates/           (7)  Sistema, ADR, Asset 3D, Bug Post-Mortem, Lote QA, Novo Pet, Aprendizado (ERR/WIN)
├── 95_Fontes_Brutas/       (1)  README da camada raw imutável (demais brutos ficam fora do --check)
└── 99_Canvas/              (4)  Arquitetura, Loop de Gameplay, Ecossistema de Agentes, Linha do Tempo e Lições
```

- As notas são **resumos curtos com ponteiros** para `src/`, `docs/` e ferramentas; `src/` continua sendo a fonte da verdade. Nunca copiar código de `src/` para a vault.
- **Frontmatter obrigatório (8 chaves):** `id, tipo, dominio, status, versao_ref, atualizado_em, arquivos_fonte, tags`. Templates usam `status: template`, `versao_ref: v263`, `arquivos_fonte: []` e tag `template`. Cards `ERR-XXX`/`WIN-XXX` acrescentam `data, commit` (e `gravidade` nos ERR), com `id` igual ao prefixo do arquivo, numeração sequencial e link obrigatório no índice `Licoes Aprendidas e Bugs Resolvidos.md`.
- **Exclusões explícitas do `--check`/grafo:** `50_Memoria_e_Decisoes/Crew/` só valida `README.md` (diários `YYYY-MM-DD.md`, `lessons.md`, `lessons-archive.md` são dados operacionais do Crew); `95_Fontes_Brutas/` só valida `README.md` (fontes brutas adicionais ficam imutáveis fora da validação e nunca recebem escrita da IA).
- **Tags do grafo (13):** `#home #sistema #arquitetura #ui #arte3d #audio #decisao #bug #qa #roadmap #referencia #template #historico`.
- **Blocos automáticos:** `%% AUTO:START %%` … `%% AUTO:END %%` (comentário oculto do Obsidian) são preenchidos por `tools/atualizar_vault.py` (dashboard da Home, mapas de módulos, remotes, tabela SFX, catálogo 3D, skills Blender e últimos commits na Linha do Tempo com fronteira fixa `395ca28`). Edite apenas o texto fora dos marcadores; **nunca** use `<!-- AUTO:START -->` (visível e rejeitado pelo `--check`). `spellcheck=false` no `.obsidian/app.json` evita sublinhado em inglês.

## 3. Tema, CSS e grafo

- `.obsidian/appearance.json`: tema escuro (`theme: "obsidian"`), acento `#64e1ff`, e 13 snippets habilitados: os **12 CSS Celestial** do **LihFolk Vault V2** (CC BY 4.0, copiados sem edição) + `zz-aether-forge-palette.css` (camada local com a paleta do jogo e cores de pasta).
- **Atribuição obrigatória:** `.obsidian/snippets/ATTRIBUTION.md` registra autor (LihFolk), licença CC BY 4.0, URLs e os arquivos copiados. Não remover esse arquivo.
- `.obsidian/graph.json`: `search: "path:docs/vault/"` (esconde ruído do restante do repo), `showOrphans: false`, `hideUnresolved: true`, `showTags: false`, `showAttachments: false` e 13 `colorGroups` por tag:
  `home #e2e8f0 · sistema #6ee696 · arquitetura #5b9dff · ui #f472d0 · arte3d #ffb347 · audio #c084fc · decisao #ffcd5a · bug #ff6b6b · qa #7dd3fc · roadmap #a3e635 · referencia #94a3b8 · template #e2e8f0 · historico #7a6194`.
- **Ajuste do grafo v4.1:** `repelStrength: 20` (faixa 18–22), `textFadeMultiplier: -0.2` (entre -0.2 e 0.0), `linkStrength: 0.7`, `linkDistance: 190`, `centerStrength: 0.35`, além do CSS local que atenua lua/nebulosa/estrelas (`opacity` menor e leve `brightness`) para os rótulos brancos ficarem legíveis. O `scale` é salvo pelo próprio Obsidian conforme a janela; não é contrato fixo.
- **2 presets do grafo (v4.2):**
  1. **Constelação macro (visualização):** no campo de busca do grafo, cole `path:docs/vault/ -file:"ERR-" -file:"WIN-"` para ocultar temporariamente os 39 cards de aprendizado e enxergar a arquitetura/sistemas (78 notas + 4 canvas). É só filtro de visualização: não edite o `graph.json` para isso; o padrão do arquivo continua mostrando a vault inteira (`path:docs/vault/`, 117 notas).
  2. **Zoom leitura:** limpe a busca de volta para `path:docs/vault/` (ou mantenha `path:docs/vault/ -file:"ERR-" -file:"WIN-"` e aproxime com o scroll) e use o zoom salvo pelo Obsidian em `.obsidian/graph.json` (`scale` atual ≈ 0,71; o app reescreve o valor ao fechar a janela, então não é contrato fixo). Para leitura focada de um cluster, clique em um nó para centralizar e aproxime; se o grafo abrir longe, use "Fit to view"/reajuste o zoom — o `.obsidian/graph.json` guarda `search`, forças e `scale`, não o `workspace`.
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

`.obsidian/plugins/` e qualquer `data.json` (na raiz `.obsidian/`, dentro de plugin ou `data.json` avulso) permanecem ignorados pelo `.gitignore`; a exceção é apenas `graph.json`/`app.json`/`appearance.json`, `snippets/*.css`, `ATTRIBUTION.md` e o CSS local. Estado do Crew (`.crew.lock`, `.crew-readers/`, `.crew-writers/`) também é ignorado.

Ficam fora: `workspace*.json`, cache, `plugins/` (incluindo `data.json` de plugins), `data.json`, `community-plugins.json`, `core-plugins.json`, `.crew.lock`, `.crew-readers/`, `.crew-writers/`, áudios baixados, logs, `debug_screenshots/`, `assets/refs-ui/`, `.opencode/` (incluindo as 15 skills core Blender de terceiros) e `.claude/skills` (junction). Confirmado com `git check-ignore -v` para `.obsidian/plugins/...`, `.obsidian/data.json`, `.obsidian/plugins/x/data.json`, `.crew.lock`, `.crew-readers/` e `.obsidian/workspace.json`. **Sempre revisar `git status` antes do commit e usar stage escopado** (sessões concorrentes).

## 6. Ferramentas e validação

```powershell
# Planejar sem escrever (plano + sha256 por arquivo e PLANO_SHA256 geral)
python tools/atualizar_vault.py --dry-run

# Aplicar somente se o plano revisado bater com o hash aprovado
python tools/atualizar_vault.py --aprovar-sha256 <PLANO_SHA256>

# Atualizar blocos AUTO (idempotente) e validar
python tools/atualizar_vault.py
python tools/atualizar_vault.py --check

# Diagnóstico read-only do grafo (hubs, folhas/sinks, componentes, stale, termos, divergências)
python tools/atualizar_vault.py --analise-grafo

# Mapa compacto para agentes (< 560 tokens)
python tools/atualizar_vault.py --resumo-agente

# Lições de um domínio (< 390 tokens) ou visão geral
python tools/atualizar_vault.py --licoes blender
python tools/atualizar_vault.py --licoes all-resumo

# Crew: logbook entre agentes (dados operacionais fora do --check)
python tools/crew.py --help
python tools/crew.py --dir docs/vault/50_Memoria_e_Decisoes/Crew show --agent codex --new

# Compatibilidade com handoffs antigos (delega para --check)
python tools/validar_vault.py

# Sintaxe dos scripts
python -m py_compile tools/atualizar_vault.py tools/crew.py tools/validar_vault.py tools/sfxmint_fetch.py
```

`tools/atualizar_vault.py` (somente stdlib) lê `src/`, `assets/sfx/manifesto_sfx.json`, `debug_screenshots/tooling/blender_resumo.json` e `git log` (até `FRONTEIRA_GITLOG = "395ca28"`) em modo read-only, atualiza os blocos AUTO e valida frontmatter, 100% dos wikilinks contra notas `.md`/`.canvas` do repo, canvas (JSON/nós/arestas/arquivos), JSONs do `.obsidian/`, snippets/atribuição, tags do grafo, camada CSS/estrutura da `Trava Ativa 3+2` (`aether-trava` e 5 cards), órfãs, cards ERR/WIN (sequência, campos, seções e link no índice), ADRs sequenciais, canvas obrigatórios, tamanho de `--licoes`/`--resumo-agente` e sincronização dos blocos. Aceita links simples (`[[Nota]]`), com `#seção`/alias, caminhos relativos ao repo e embeds `![[...]]`. `tools/validar_vault.py` apenas chama `--check`. `--licoes <dominio>` imprime apenas as Regras Preventivas (ERR) e os padrões "Quando repetir" (WIN) do domínio (`ui, economia, arquitetura, blender, sfx, studio, ci, git, agentes, moderacao`).

**Escrita segura (padrão absorvido do `claude-obsidian`, sem instalar o plugin):** `--dry-run` lê a vault e monta o plano com SHA-256 atual → proposto por arquivo e `PLANO_SHA256` geral, sem tocar o disco; `--aprovar-sha256 <hash>` (no `--dry-run` ou no apply) aborta se o plano mudou; ao aplicar, cada arquivo tem o SHA-256 revalidado antes de gravar (alteração externa/sessão concorrente aborta com `CONFLITO SHA-256` sem sobrescrever), a escrita usa arquivo temporário no mesmo diretório + `fsync` + `os.replace` (atômico) e qualquer falha no meio do lote restaura os originais já escritos (rollback). Só `tools/atualizar_vault.py` escreve em `docs/vault/`; `--analise-grafo` nunca escreve.

**Crew (`tools/crew.py`, stdlib, porte local):** logbook Markdown compartilhado entre agentes (OpenCode, Claude Code, Codex, Cursor, Grok Bot) com lock `.crew.lock`, escrita atômica e cursores em `.crew-readers/`; sem hooks, sem stdin de host, sem setup e sem rede. Comandos: `add` (1 linha `HH:MM | agente | área | feito | onde`), `show --agent <x> --new` (consome novidades), `lesson` (sugestão `open`) e `keep`/`drop` (decisão humana explícita que transforma lição em regra). Dados operacionais (`YYYY-MM-DD.md`, `lessons.md`, `lessons-archive.md`) ficam fora do `--check` e do grafo.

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

## 9. Checklist semântico (wiki-linter — revisão periódica, sem escrita)

Inspirado no `wiki-linter` do `llm-wiki`, mas só como checklist de revisão humana/agente; nenhuma ferramenta de terceiros escreve na vault. Rodar em maratonas/revisões periódicas junto com `python tools/atualizar_vault.py --analise-grafo`:

1. **Contradições:** duas notas/ADRs/ERR afirmam estados incompatíveis (ex.: uma trava diz "publicar livre" e outra exige aprovação).
2. **Claims vencidos:** progresso SFXMint (`6/15`), versão publicada (`v263`), contagens de notas/tags ou commits antigos tratados como atuais; `--analise-grafo` lista "Possíveis divergências de estado" (inclui menções antigas a `3/15`, `vault v4.1`, contagens divergentes e `versao_ref` ≠ `v263`).
3. **Conceitos sem página:** termos técnicos repetidos em ≥3 notas sem nota própria (lista em `--analise-grafo`; candidatos a nota ou ponteiro).
4. **Lacunas de fonte:** nota sem `arquivos_fonte`/ponteiro verificável para `src/`, `docs/` ou `tools/` — resumir não substitui a fonte.
5. **Cross-refs:** link apontando para a nota/seção errada ou inexistente; `--check` pega links quebrados, mas revisão humana confere se o alvo é o esperado.
6. **Index drift:** MOC, Context Router, Home ou bloco `%% AUTO %%` defasados em relação às notas novas (`--check` acusa AUTO; revise links manuais nos MOCs).

Saída do checklist é apenas relatório/plano; correções entram em commit próprio (nunca sobrescrever blocos `%% AUTO %%` nem rodar `update_index.py`/`lint_wiki.py`/plugin externo como escritor).

## 10. Plugins do Obsidian 1.16.2 e regra do Local REST API with MCP

Auditoria de 23/12/2026 (somente nomes/status; nenhum `data.json`/token lido ou impresso):

- **Ativo em `.obsidian/community-plugins.json`:** apenas `lihfolk-graph` (plugin local ignorado pelo Git).
- **Pastas instaladas porém desabilitadas** (versão do manifest): `advanced-canvas` 7.1.4, `copilot` 4.2.0, `dataview` 0.5.68, `homepage` 4.6.1, `obsidian-local-rest-api` 5.6.0, `omnisearch` 1.32.0, `realclaudian` (Claudian) 2.3.63, `second-brain` 2.1.21, `terminal` 30.0.1.
- **Conflitos:** **não há** Copilot + Claudian ativos juntos; **não há** plugin Git com auto-commit/auto-backup; **não há** Linter ativo em `docs/vault/`. Nenhuma configuração interna de plugin foi alterada.
- **Blindagem Git:** `.gitignore` cobre `.obsidian/plugins/`, `.obsidian/community-plugins.json`, `.obsidian/core-plugins.json`, `.obsidian/data.json`, `.obsidian/plugins/*/data.json` e `data.json`; `git check-ignore` confirmou. Nunca commitar `data.json`, tokens ou `workspace*.json`.
- **Regra do Local REST API with MCP:** se for ativado no futuro, serve **apenas como complemento consultivo** ao `--licoes`/`--resumo-agente` (consulta pontual), **nunca substitui** `python tools/atualizar_vault.py --licoes <dominio>`, `--check` ou `--resumo-agente`; a escrita na vault continua exclusiva do `tools/atualizar_vault.py`, e a chave/token do plugin nunca vai para o Git.

## 11. Segundo cérebro: veredito `llm-wiki`, Crew e SHA-256

- **`alirezarezvani/claude-skills` (`engineering/llm-wiki`, MIT):** instalado como skill de apoio `llm-wiki` em `~/.config/opencode/skills/llm-wiki/` e `~/.claude/skills/llm-wiki/` (só `SKILL.md`, `references/`, `assets/page-templates/`, `LICENSE`, `ATTRIBUTION.md`; **sem** scripts). Entrou a camada `raw/` em `95_Fontes_Brutas/`, a análise read-only `--analise-grafo` e o checklist semântico da seção 9. `update_index.py` e `lint_wiki.py` ficaram fora e não escrevem na vault.
- **`eugeniughelbur/obsidian-second-brain` (MIT):** adoção seletiva — só `tools/crew.py` (logbook, sem hooks/setup) e protocolo `/obsidian-challenge` (Crew no fechamento/abertura de sessão + challenge pré-mudança no Context Router, `AGENTS.md` §8 e `CLAUDE.md`). Ficaram fora plugin/48 comandos, `OBSIDIAN_VAULT_PATH`, `validate-ai-first.sh`, `obsidian-bg-agent.sh`, `obsidian-idle-save.sh` e `vault-first-nudge.sh`.
- **`AgriciDaniel/claude-obsidian`:** **não instalado**; no Windows nativo a escrita do plugin é bloqueada com `UNSUPPORTED_PLATFORM` (exige WSL, conforme `docs/windows-wsl.md`/`claude_obsidian/capture.py`). Apenas o padrão de segurança foi absorvido no `atualizar_vault.py` (SHA-256, `--dry-run`, `--aprovar-sha256`, rollback e `os.replace`).
- **Clones externos:** `C:\Projetos\_refs_obsidian\` (fora do repo, nunca commitados e sem WSL). Detalhes: `docs/vault/80_Biblioteca_Externa/Referencia Second Brain e LLM Wiki.md`.
