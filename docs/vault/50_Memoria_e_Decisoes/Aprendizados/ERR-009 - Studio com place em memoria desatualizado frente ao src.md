---
id: ERR-009
tipo: erro
dominio: studio
gravidade: alta
data: 2026-12-22
commit: b3cb48a
status: aberto
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [PROJECT_STATE.md, DEVLOG.md, build.rbxlx, default.project.json, src/client/gameplay/AdminPanel.luau, src/client/SfxPlayer.luau]
tags: [bug]
---

# ERR-009 - Studio com place em memória desatualizado frente ao `src`

- **Domínio:** studio · **Gravidade:** alta · **Status:** aberto (reabrir `build.rbxlx` e validar visualmente)
- **Data:** 2026-12-22 · **Commit de referência:** `b3cb48a`
- **Versão de referência:** v263

## Sintoma

No smoke via MCP no Studio (place em memória), o cliente rodava código antigo: `AdminPanel` ainda mostrava `LIGADO/DESLIGADO` (o `src` já tinha `Ativado/Desativado`) e `SfxPlayer` estava ausente no Client; os dados do 5º marco do Diário já apareciam novos (`Poção Sorte +50% (15min)`). O Output não mostrou erro de `SfxPlayer.tocar` (apenas avisos esperados de DataStore/rig). Registro em `PROJECT_STATE.md`/`DEVLOG.md` (22/12).

## Causa raiz

O Studio estava com o place em memória de um build anterior; o `build.rbxlx` recém-gerado não foi reaberto antes do QA. O QA via MCP leu o runtime antigo, misturando dados novos e código velho.

## Correção aplicada

- Sessão encerrada sem salvar/publicar; Play encerrado via `start_stop_play(false)` e Studio deixado em **Edit**; `build.rbxlx`/produção intocados.
- Registrado como pré-requisito: **reabrir o `build.rbxlx` recém-gerado** (via MCP/Studio) antes do próximo smoke/QA de qualquer build novo.

## Regra preventiva

Na próxima vez, antes de qualquer QA no Studio, gere e reabra o `build.rbxlx` recém-gerado (não confie no place em memória) e confira um marcador de versão no Output/cliente.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Checklist Pre-Publish e Smoke Test]] · [[MOC - QA e Auditorias]] · [[Registro de Diretrizes e Principios]]
