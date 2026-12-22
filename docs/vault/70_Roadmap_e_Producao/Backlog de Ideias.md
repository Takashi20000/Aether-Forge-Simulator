---
id: backlog-ideias
tipo: backlog
dominio: roadmap
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/ROADMAP.md, docs/gdd/GDD.md]
tags: [roadmap, referencia]
---

# Backlog de Ideias

Ideias **não comprometidas** e fora do escopo da v263. Nada aqui deve ser implementado sem pedido explícito + ADR/nota + aprovação.

## Gameplay

- Passe de temporada / eventos sazonais com fitas e recompensas (usar Figma + PNGs limpos).
- Novos ovos/pets e raridades acima de Lendário (Mítico já existe como faixa no `Economy`).
- Runas adicionais equilibradas (a Runa Magnética foi removida; não recriar).
- Missões cooperativas ou metas de servidor (exigem persistência e moderacao).
- Melhorias de acessibilidade: opção de reduzir efeitos/particulas e volume.

## Mundo e 3D

- Modelos importados de pets, extratores, estações e decoração com budgets baixos.
- Variações de cristais por zona com materiais compartilhados.
- Eventos de mundo adicionais seguindo o padrão de `Eter`/`Meteoro`.

## Plataforma e ferramentas

- Session locking de DataStore e separação de `GameServer` em servicos.
- Automação de upload de icones/SFX com confirmação explícita e auditoria.
- Ampliar `tools/qa/auditar_hud.luau` para novos painéis conforme forem criados.

## Regras

- Cada ideia promovida deve virar nota de sistema/ADR e entrar em [[Proximos Ciclos Pos-v263]].
- Respeitar [[ADR-002 - Placeholders EM BREVE em Moedas]] (sem IDs fictícios) e [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]].
