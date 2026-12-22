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

Ideias **nao comprometidas** e fora do escopo da v263. Nada aqui deve ser implementado sem pedido explicito + ADR/nota + aprovacao.

## Gameplay

- Passe de temporada / eventos sazonais com fitas e recompensas (usar Figma + PNGs limpos).
- Novos ovos/pets e raridades acima de Lendario (Mitico ja existe como faixa no `Economy`).
- Runas adicionais equilibradas (a Runa Magnetica foi removida; nao recriar).
- Missoes cooperativas ou metas de servidor (exigem persistencia e moderacao).
- Melhorias de acessibilidade: opcao de reduzir efeitos/particulas e volume.

## Mundo e 3D

- Modelos importados de pets, extratores, estacoes e decoracao com budgets baixos.
- Variacoes de cristais por zona com materiais compartilhados.
- Eventos de mundo adicionais seguindo o padrao de `Eter`/`Meteoro`.

## Plataforma e ferramentas

- Session locking de DataStore e separacao de `GameServer` em servicos.
- Automacao de upload de icones/SFX com confirmacao explicita e auditoria.
- Ampliar `tools/qa/auditar_hud.luau` para novos paineis conforme forem criados.

## Regras

- Cada ideia promovida deve virar nota de sistema/ADR e entrar em [[Proximos Ciclos Pos-v263]].
- Respeitar [[ADR-002 - Placeholders EM BREVE em Moedas]] (sem IDs ficticios) e [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]].
