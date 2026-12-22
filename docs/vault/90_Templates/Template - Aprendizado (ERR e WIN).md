---
id: template-aprendizado
tipo: template
dominio: decisoes
status: template
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: []
tags: [template, bug]
---

# Template - Aprendizado (ERR e WIN)

> Use para registrar erros (`ERR-XXX`) e acertos (`WIN-XXX`) em `50_Memoria_e_Decisoes/Aprendizados/`. Numere sequencialmente e linke o card no índice [[Licoes Aprendidas e Bugs Resolvidos]]. Consulte por domínio com `python tools/atualizar_vault.py --licoes <dominio>`. Exemplos: [[ERR-001 - Nome PassoVeloz censurado e exibicao Botas Aladas]] e [[WIN-003 - Helper puro calcularOuroPacote com escala por Rebirth]].

## Frontmatter

```yaml
---
id: ERR-000            # ou WIN-000 (único e sequencial)
tipo: erro             # erro | acerto
dominio: ui            # ui, economia, arquitetura, blender, sfx, studio, ci, git, agentes, moderacao
gravidade: media       # só em ERR: critica | alta | media | baixa
data: 2026-12-22
commit: <hash>         # commit de referência (ou "não confirmado em Git")
status: resolvido      # resolvido | mitigado | pendente | aberto | ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [caminho/relativo]
tags: [bug]
---
```

## Card ERR (`tipo: erro`)

### Título

`# ERR-XXX - <Sintoma em uma linha>`

- **Domínio:** `<dominio>` · **Gravidade:** `<critica|alta|media|baixa>` · **Status:** `<...>`
- **Data:** AAAA-MM-DD · **Commit de referência:** `<hash>`
- **Versão de referência:** v263

### Sintoma

O que o jogador/operador/QA viu, com número/print/log; se for `fonte: memória/contexto`, declara.

### Causa raiz

Arquivo/linha e por que aconteceu; por que os testes anteriores não pegaram.

### Correção aplicada

O que mudou (arquivos/commit), qual regra/ADR formaliza e a evidência (gates, print 16:9, Output).

### Regra preventiva

Uma linha executável começando por "Na próxima vez, ...".

### Ligações

Índice, notas relacionadas e checklist.

## Card WIN (`tipo: acerto`)

### Título

`# WIN-XXX - <Padrão que funcionou>`

- **Domínio:** `<dominio>` · **Data:** AAAA-MM-DD · **Commit de referência:** `<hash>`
- **Versão de referência:** v263

### O que funcionou

A prática concreta com números/caminhos reais.

### Por que deu certo

A razão verificável do sucesso.

### Quando repetir

Uma linha executável começando por "Repita quando ...".

### Referência

Arquivos, commits, relatórios/prints e ADRs.

### Ligações

Índice e notas relacionadas.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[000 - Home Aether Forge]] · [[Template - Bug Post-Mortem]]
