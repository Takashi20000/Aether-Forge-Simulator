---
id: glossario-convencoes
tipo: guia
dominio: home
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [AGENTS.md, CLAUDE.md, docs/tooling/guia-obsidian.md, tools/atualizar_vault.py]
tags: [home, guia, referencia]
---

# 002 - Glossario e Convencoes

Vocabulario comum do projeto e regras de escrita. Fonte primaria: `AGENTS.md`; roteamento: [[001 - Context Router (Guia para Agentes)]].

## 1. Termos do jogo

| Termo | Significado |
|---|---|
| Ouro | Moeda principal; obtida vendendo fragmentos na Forja. |
| Gemas | Moeda premium; drops, diario, roleta, missoes, VIP e recompensas. |
| Fragmentos | Saldo da mochila obtido ao quebrar cristais; vendidos por ouro. |
| XP / Nivel | Progressao do jogador; `floor(100 * nivel^1.5)` por nivel; maximo 1000. |
| Extrator (Gear) | Ferramenta de mineracao (Tier 1–5) com dano e cooldown proprios. |
| Tier | Nivel do extrator e requisito minimo de alguns cristais/eventos. |
| Pet | Companheiro coletado em ovos; raridade, multiplicador de ouro/XP e estagio. |
| Estagio | `Normal` -> `Dourado` -> `Etereo` (fusao de 3 pets iguais). |
| Rebirth | Reinicio de progresso por multiplicadores e gemas; maximo 30. |
| Runa | Compra unica de efeito permanente (`Sorte`, `Velocidade`). |
| Boost / Pocao | Buff temporario de dano, ouro, velocidade, sorte ou XP. |
| Eter / Meteoro | Eventos de mundo com HP, recompensas e buff temporario. |
| Game Pass | Beneficio Roblox pago unico (11 passes em `MonetizationConfig`). |
| Developer Product | Produto consumivel Roblox (ainda nao existe no projeto; `Loja > Moedas` em `EM BREVE`). |
| EM BREVE | Placeholder visual honesto para recurso ainda nao disponivel; nunca inventar ID/preco. |

## 2. Convencoes de codigo

- Todo `.luau` comeca com `--!strict` na primeira linha; comentarios curtos em portugues explicando o bloco.
- Fontes vivem em `src/server`, `src/client` e `src/shared`; Rojo mapeia para `ServerScriptService.Server`, `StarterPlayerScripts.Client` e `ReplicatedStorage.Shared` (`default.project.json`).
- Nunca salvar script solto na raiz nem commitar `src/` nesta rodada de vault/tooling.
- Gates: `tools/ci/verify.ps1` (`selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`, 5/5) e `tools/verificar_handoff.ps1` (`HANDOFF OK`).
- Commits semanticos e pequenos (`chore(vault): ...`, `fix(...)`, `docs(...)`). Nesta rodada o commit e `chore(vault): obsidian celestial, context router, blender-skills, lihfolk v2, sfx auto e adr-006`, sem publish.

## 3. Convencoes da vault

- Todo `.md` em `docs/vault/` tem frontmatter YAML com `id`, `tipo`, `dominio`, `status`, `versao_ref`, `atualizado_em`, `arquivos_fonte`, `tags`.
- Tags do grafo: `home`, `sistema`, `arquitetura`, `ui`, `arte3d`, `audio`, `decisao`, `bug`, `qa`, `roadmap`, `referencia`, `template` (configuradas em `.obsidian/graph.json`).
- Blocos gerados usam marcadores de comentario HTML AUTO START/END; edite apenas o texto fora dos marcadores e rode `python tools/atualizar_vault.py`. Nunca duplique `src/` nas notas: resuma e aponte o arquivo/linha.
- Wikilinks aceitam nota simples, nota#secao com alias e caminho relativo ao repo (ex.: `docs/qa/...`). `python tools/atualizar_vault.py --check` exige 0 links quebrados e 0 notas orfas.

## 4. Politica permanente de audio (ADR-006)

- **Zero sons irritantes**, repetitivos ou estridentes. A preferencia do usuario e permanente.
- Randomizar `PlaybackSpeed` em **0.92–1.08** para todo `hit`, `footstep` e `pickup` (e variacoes futuras). No manifesto: `audio_policy.pitch_range = [0.92, 1.08]` e `pitch_range` em `mine_hit` e `sell_coins`.
- Limitar vozes simultaneas e aplicar cooldown por evento; nunca empilhar o mesmo som em rajada.
- Hoje `src/client/Sons.luau` usa 9 sons locais `rbxasset://` em 2 canais alternados; os 15 sons SFXMint ainda nao estao ligados. Ao plugar SFX, seguir [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]].

## 5. Referencias externas e segredos

- LihFolk Vault V2 (CC BY 4.0) e Blender Skills (MIT) ficam fora do repo em `C:\Projetos\_referencias`; ver [[ADR-005 - Uso Controlado de Skills Externas]].
- Segredos nunca entram no repositorio, em logs ou em notas: `.env`, chaves, tokens, URLs `/pay/...`, `.bak`, `workspace*.json`, `debug_screenshots/`, `assets/refs-ui/`, audio baixado e binarios.
