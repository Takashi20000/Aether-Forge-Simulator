# Blender Skills — 15 skills core (MIT) para o Aether Forge

Referência externa de terceiros usada **apenas como guia de produção**, fora do Git. O repositório do jogo não redistribui as skills: elas vivem no clone externo e em uma cópia local ignorada.

## Origem e licença

- **Projeto:** `arjun988/blender-skills` — `https://github.com/arjun988/blender-skills`
- **Versão:** `v1.3.0` (catálogo com 95 skills; `version.json`)
- **Commit clonado:** `7b6c2b12b00c9774d4e504f785db32ce9761f250` (2026-12-10)
- **Clone local (fora do repo):** `C:\Projetos\_referencias\blender-skills`
- **Licença:** MIT — Copyright (c) 2026 blender-skills contributors

```text
MIT License

Copyright (c) 2026 blender-skills contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Como está instalado (sem poluir o Git)

1. As **15 skills core** foram copiadas sem alteração de `C:\Projetos\_referencias\blender-skills\.claude\skills\<nome>` para `.opencode/skills/<nome>/` (local correto do kit Roblox; não vai para o kit Web).
2. `.claude/skills` é uma **junction** do Windows apontando para `.opencode/skills`, então o Claude Code enxerga as mesmas 15 skills sem duplicar arquivos.
3. `.opencode/skills/<nome>/` das 15 skills e `.claude/skills` estão no `.gitignore`; **nenhum arquivo de terceiros entra no commit**. O clone externo permanece a fonte de verdade.
4. Atualizações são manuais: atualize o clone, recopie os arquivos e registre o novo commit aqui. Não adicionar skills além do core sem necessidade (95 skills inflariam o contexto).

## As 15 skills core

| Skill | Quando carregar | Papel no Aether Forge |
|---|---|---|
| `blender-director` | ao coordenar um modelo/pipeline 3D | Organizar etapas, escopo e critérios de entrega |
| `lowpoly-style` | base de qualquer asset Roblox | Estilo low-poly limpo, silhueta legível e budget baixo |
| `stylized-style` | definição de forma/cor | Direção estilizada coerente com o jogo |
| `prop-artist` | picareta, base, decoração | Props de cena e ferramentas |
| `character-artist` | minerador/personagens | Anatomia e proporções (R6/R15) |
| `creature-artist` | pets/criaturas | Criaturas estilizadas legíveis |
| `materials` | Principled/`Emission`/contraste | Materiais `Aether_*`, realce do cristal de Éter |
| `uv-workflow` | quando houver textura | UVs, texel density e empacotamento |
| `rigging` | rig do minerador/pets | Armature, ossos e encaixe da ferramenta na mão |
| `animation` | takes `idle`/`minerar` | Loops curtos a 30 fps e exportação de takes |
| `lighting` | cena/render de preview | Luz key/fill/rim e leitura do render |
| `asset-optimization` | antes de exportar | Revisar triângulos, objetos e limpeza |
| `qa-review` | revisão final do asset | Checklist visual/técnico e veredito |
| `export-pipeline` | exportação FBX/GLB | Eixos, origem, escala e animações corretas |
| `lookdev` | iteração de aparência | Ciclo render → correção → render |

- **Uso controlado:** carregue só a skill relevante para a tarefa (ex.: `rigging` + `animation` para o mineiro; `materials` + `lookdev` para o cristal de Éter). Não carregar o catálogo inteiro; detalhes em `docs/vault/50_Memoria_e_Decisoes/ADR-005 - Uso Controlado de Skills Externas.md`.
- **Contexto:** o Blender MCP (`mcp-for-blender` 2.7.0, Blender 5.3.0) está conectado; as skills orientam o trabalho, mas nenhuma alteração de `src/` ou animação no jogo é feita nesta rodada.

## Aplicação no render de teste (melhorias alvo)

O render `debug_screenshots/tooling/blender_test_render.png` mostra o minicristal de Éter (ciano/roxo, base octogonal, aro dourado) e o minerador blocky. Antes de importar para o jogo, evoluir com as skills:

1. **Encaixe de ferramenta (`rigging` + `prop-artist`):** prender o cabo da picareta/ferramenta de forma limpa ao osso da mão (`Hand_R`/`Arm_R`) do `MineradorRig`, sem flutuar, atravessar o braço ou sair nas poses `idle`/`minerar`; usar parent/constraint ao osso correto e revisar a animação.
2. **Proporções (`character-artist` + `lowpoly-style`):** definir R6 ou R15 real e ajustar torso/braços/pernas do minerador; aplicar **chanfros leves (bevel)** nas silhuetas principais para melhor leitura de luz, mantendo o budget de triângulos baixo.
3. **Cristal de Éter (`materials` + `lookdev`):** aumentar contraste/brilho com `Emission` controlada no material `Aether_CristalEter` e realce no aro dourado, evitando aspecto pálido/plano no pedestal; comparar render antes/depois no Cycles e depois no Studio.
4. **Exportação (`export-pipeline` + `asset-optimization` + `qa-review`):** revisar escala/origem (base Z=0, 1 m ≈ 3,57 studs, frente -Y), nomes `Aether_*`, triângulos e takes; importar apenas em sandbox no Studio, conferir `GetBoundingBox()` e nunca salvar sobre `build.rbxlx`.

Ver também `docs/tooling/pipeline-blender.md`, `docs/vault/40_Arte_3D_e_Audio/Pipeline Blender e Skills.md` e `docs/vault/40_Arte_3D_e_Audio/Catalogo de Assets 3D.md`.
