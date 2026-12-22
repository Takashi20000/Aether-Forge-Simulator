---
id: adr-005-skills-externas
tipo: adr
dominio: processo
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/tooling/pipeline-blender.md, .obsidian/snippets/ATTRIBUTION.md, docs/tooling/guia-obsidian.md]
tags: [decisao, referencia]
---

# ADR-005 - Uso Controlado de Skills Externas

- **Status:** Aceito (22/12/2026)
- **Contexto:** existem repositorios externos úteis (LihFolk Vault V2 para Roblox/Figma/UI e `blender-skills` para pipeline 3D). Copiar tudo inflaria o contexto, o repositório e criaria risco de licenca/segredo.

## Decisão

- **LihFolk Vault V2** (`lihfolk-cy/v2-vault`, licença **CC BY 4.0**):
  - clone permanece **fora do repo** em `C:\Projetos\_referencias\lihfolk-v2-vault`;
  - plugin oficial `lihfolk@lihfolk` v2.5.0 instalado no **escopo de usuário do Claude Code** (marketplace `lihfolk`; 28 skills, 3 agentes, 1 hook; ~1.311 tokens/sessao always-on; skills sob demanda ~0,9–6,1 mil tokens);
  - OpenCode usa o clone externo via `AGENTS.md` + `_tools/vault.py` (teste real de busca: 3 notas + sintomas; custo de referência ~575 tokens por busca);
  - 12 snippets CSS Celestial foram copiados para `.obsidian/snippets/` com atribuição em `ATTRIBUTION.md`; o plugin opcional `lihfolk-graph` fica local em `.obsidian/plugins/` (ignorado) e não e obrigatório. Nenhuma nota da vault LihFolk foi copiada.
- **Blender Skills** (`arjun988/blender-skills`, licença **MIT**, v1.3.0, 95 skills):
  - clone fora do repo em `C:\Projetos\_referencias\blender-skills`;
  - apenas **15 skills core** foram espelhadas para `.opencode/skills/` (ignorado pelo Git) e expostas ao Claude via junction `.claude/skills/` (ignorada); documentadas com licença MIT e origem em [[Indice Blender Skills (Core + Catalogo)]] e `docs/tooling/pipeline-blender.md`.
- Regras gerais: carregar no máximo as skills relevantes a tarefa; nunca commitar clones, caches, `.opencode/skills` de terceiros, tokens ou assets pesados; scripts do projeto usam apenas stdlib; plugins de terceiros só entram se forem locais/simples/auditaveis.

## Consequências

- Contexto padrão enxuto e licenças rastreaveis; qualquer atualização de terceiros e manual e documentada.
- Remover o clone externo não quebra o repo; o jogo não depende de ferramentas externas para rodar.

## Fontes

- `docs/tooling/pipeline-blender.md`, `docs/tooling/guia-obsidian.md`, `.obsidian/snippets/ATTRIBUTION.md`, [[ADR-004 - Contexto Sob Demanda (Vault + Kits Isolados)]].
