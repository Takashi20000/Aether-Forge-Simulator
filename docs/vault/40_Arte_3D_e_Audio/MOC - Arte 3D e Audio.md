---
id: moc-arte-audio
tipo: moc
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [docs/tooling/pipeline-blender.md, docs/tooling/pipeline-sfxmint.md, assets/sfx/manifesto_sfx.json]
tags: [arte3d, audio, indice]
---

# MOC - Arte 3D e Audio

Mapa de entrada dos pipelines de arte 3D e audio da **v263** (apenas documentacao/tooling nesta rodada; nenhum asset de jogo foi alterado).

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]
- Nota legada: [[docs/vault/04 - Roadmap e Modelos 3D|04 - Roadmap e Modelos 3D]]

## Filhos

- [[Pipeline Blender e Skills]] — MCP Blender conectado, 15 skills core (MIT), convencoes e melhorias do render de teste.
- [[Catalogo de Assets 3D]] — inventario real dos artefatos (`MinicristalEter`, `MineradorRig`) e pendencias de importacao.
- [[Pipeline SFXMint e Manifesto]] — tabela viva dos 15 sons CC0, politica de audio (ADR-006), automacao diaria e limites.
- [[Animacoes e Trava ClientAnimationController]] — animacoes procedurais atuais e regra de congelamento da v263.

## Regras-chave

- **Blender:** 1 unidade = 1 m; base em Z=0; frente em -Y; studs ≈ metros / 0,28; revisar escala apos importar (GLB x3,57 / FBX x28 sao armadilhas comuns). Nunca inventar IDs.
- **Audio (ADR-006):** zero sons irritantes; pitch aleatorio **0.92–1.08** em hit/footstep/pickup; cooldown e limite de vozes; ver [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]].
- **SFXMint:** 3 downloads/dia (reset 00:00 UTC / 21:00 BRT); automacao `AetherForge-SFXMint-Daily` 21:05; arquivos baixados ficam em `assets/sfx/` (ignorados no Git).
