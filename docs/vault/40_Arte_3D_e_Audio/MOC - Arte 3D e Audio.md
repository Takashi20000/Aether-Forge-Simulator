---
id: moc-arte-audio
tipo: moc
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [docs/tooling/pipeline-blender.md, docs/tooling/pipeline-hibrido-meshy.md, docs/tooling/pipeline-sfxmint.md, docs/tooling/auditoria_sfx_6_15.md, tools/blender_pipeline/limpar_meshy.py, assets/sfx/manifesto_sfx.json]
tags: [arte3d, audio, indice]
aliases: ["MOC - Arte 3D e Áudio"]
---

# MOC - Arte 3D e Áudio

Mapa de entrada dos pipelines de arte 3D e áudio da **v263** (apenas documentacao/tooling nesta rodada; nenhum asset de jogo foi alterado).

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]
- Nota legada: [[docs/vault/04 - Roadmap e Modelos 3D|04 - Roadmap e Modelos 3D]]

## Filhos

- [[Pipeline Blender e Skills]] — MCP Blender conectado, 15 skills core (MIT), convenções e melhorias v4 do render de teste.
- [[Pipeline Hibrido Meshy e Blender]] — triagem de 3 rotas, `limpar_meshy.py` headless (1 unidade = 1 stud), `--preserve-rig` e Gate 2 visual.
- [[Catalogo de Assets 3D]] — inventário real dos artefatos (`MinicristalEter`, `MineradorRig` v4, `CristalEterInstavel` v3.1) e checklist de importação.
- [[Pipeline SFXMint e Manifesto]] — tabela viva dos 15 sons CC0, política de áudio (ADR-006), automação diária e limites; auditoria em `docs/tooling/auditoria_sfx_6_15.md`.
- [[Animacoes e Trava ClientAnimationController]] — animações procedurais atuais e regra de congelamento da v263.

## Regras-chave

- **Blender:** 1 unidade = 1 m; base em Z=0; frente em -Y; studs ≈ metros / 0,28; revisar escala após importar (GLB x3,57 / FBX x28 são armadilhas comuns). Nunca inventar IDs.
- **Híbrido Meshy:** `limpar_meshy.py` usa **1 unidade = 1 stud** (convenção diferente do pipeline autoral); escolha a rota na matriz antes de gerar e nunca gaste créditos do Meshy sem pedido explícito ([[Pipeline Hibrido Meshy e Blender]]).
- **Áudio (ADR-006):** zero sons irritantes; pitch aleatório **0.92–1.08** em hit/footstep/pickup; cooldown e limite de vozes; ver [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]].
- **SFXMint:** 3 downloads/dia (reset 00:00 UTC / 21:00 BRT; até 10/mês via API/MCP); automação `AetherForge-SFXMint-Daily` 21:05; arquivos baixados ficam em `assets/sfx/` (ignorados no Git); **10/15 baixados em 24/12/2026** (`roulette_tick` entrou em 24/12; faltam 5/15: `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`); em 24/12 e 25/12 o HTTP 429 veio do teto mensal de 10 downloads via API/MCP, então a automação não fecha 15/15 neste ciclo. `preparar_sfx_upload.py` gerou 10 cópias em `assets/sfx/upload/` e `subir_sfx_roblox.py` agora lê essa pasta por padrão (dry-run, alerta dos 5 faltantes); [[WIN-016 - Auditoria FFmpeg dos 6 SFX antes do upload Roblox]].
