---
id: roadmap-e-modelos-3d
tipo: roadmap
dominio: roadmap
status: historico
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [PROJECT_STATE.md, docs/ROADMAP.md, docs/tooling/pipeline-blender.md]
tags: [aether-forge, roadmap, arte3d, historico]
---

# 04 - Roadmap e Modelos 3D

> [!aether-rule] Nota legada preservada (status: histórico)
> Este arquivo foi substituído pela [[000 - Home Aether Forge|Home Aether Forge v2.1]] e pelos MOCs. Mantido como histórico; não é rota principal.

Ponto de partida: **v263 publicada** (Lotes 0–4 aprovados; commit de docs `3cce5c0`). O tooling desta rodada não pública nada e mantém `src/client/ClientAnimationController.client.luau` intocado. Visão de sprints/gates em [[docs/ROADMAP|docs/ROADMAP.md]] e estado em [[PROJECT_STATE|PROJECT_STATE]].

## 1. Prioridade imediata — `Loja > Moedas` (Developer Products reais)

- Residual assumido no [[docs/qa/2026-12-21-lote-4-admin-polimento-final|Lote 4]]: a aba `Loja > Moedas` mostra placeholders `EM BREVE` porque não existem Developer Products reais.
- Próximos passos: criar os produtos no Creator Dashboard (packs de moedas), configurar IDs reais no servidor/config, substituir o placeholder por cards com `ProcessReceipt` idempotente, testar compra em Studio (API Services) e só publicar com aprovação.
- Há também `ProdutoId = 0` nos pacotes em Robux da Roleta (`RoletaConfig.Precos`); resolver junto se os packs em Robux forem comercializados.
- **Nunca inventar IDs** nem valores de Robux fora do que for criado no dashboard.

## 2. Animações 3D (Blender → Roblox)

- Pipeline pronto e testado em [[docs/tooling/pipeline-blender|Pipeline Blender]]: `tools/blender_pipeline/gerar_artefatos.py` gera asset low-poly (`MinicristalEter`, 336 tris, base em Z=0) e rig blocky `MineradorRig` com takes `idle` e `minerar` (30 frames, 30 fps) exportados em FBX/GLB.
- Próximos passos:
  1. Importar o FBX do rig em place sandbox, medir `GetBoundingBox()` e validar escala/eixos.
  2. Decidir entre R6/R15 real; ajustar esqueleto/nomes e exportar as animações como assets próprios.
  3. Subir animações reais e só entao planejar a integração em `ClientAnimationController.client.luau` (feature flag, fallback, teste de Play com `MessageError = 0`, prints 16:9).
  4. Aplicar o mesmo pipeline a modelos de pets, extratores, estações e decoração; materiais compartilhados e budgets de triângulos.

## 3. SFX (SFXMint → Roblox)

- Catálogo curado pronto em `assets/sfx/manifesto_sfx.json` (15 sons CC0 1.0: 6 de UI + 9 de gameplay), documentado em [[docs/tooling/pipeline-sfxmint|Pipeline SFXMint]].
- Pendências: criar chave gratuita e configurar `SFXMINT_API_KEY`; baixar (`python tools/sfxmint_fetch.py --baixar`, limite 3/dia); ouvir e aprovar (atenção ao `egg_shake`, aproximado); rodar `python tools/subir_sfx_roblox.py` (dry-run) e depois `--confirmar` com aprovação (limite 10 ou 100 uploads/mes); preencher IDs reais e só entao evoluir `src/client/Sons.luau` mantendo os fallbacks atuais.
- Produção usa apenas `rbxasset://sounds/...` locais hoje; nenhum áudio novo entra sem ID real e teste auditivo.

## 4. Modelos 3D e pipeline de assets

- Saídas do Blender (`.glb`, `.fbx`, `.blend`) ficam em `assets/blender_src/`, ignoradas pelo Git; `assets/blender_src/README.md` documenta como regenerar.
- `ModelFactory.luau` segue como gerador procedural/fallback; modelos finais importados viram `MeshPart`/Modelos no mapa.
- Sempre validar no Studio: escala real (`GetBoundingBox`), origem no chão, orientação da frente, colisão, modulacao/materiais e custo de triângulos.
- Referências de UI (`assets/refs-ui/`) e `debug_screenshots/` continuam locais e fora do Git.

## 5. Figma e Design System

- Use [[docs/tooling/pipeline-figma|Pipeline Figma]] para telas grandes novas (`Loja > Moedas`, passe de temporada, central de eventos) e para PNGs limpos de icones/fitas.
- Tokens do Figma mapeiam para `src/client/UiTheme.luau` (paleta, raios, tipografia 12/14/16/20/28, strokes); ícones sobem para o Roblox e entram em `IconsConfig`/`UiIcons`.
- Telas aprovadas na v263 não devem ser refeitas; o design system atual e a base (ver [[docs/vault/03 - Design System UI|03 - Design System UI]]).

## 6. Qualidade, performance e dívidas

- Gates obrigatorios a cada entrega: `tools/ci/verify.ps1` (`selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`), `tools/verificar_handoff.ps1` (`HANDOFF OK`), Play MCP com `MessageError = 0` e auditoria de HUD/safe zones.
- Metas de [[docs/ROADMAP|ROADMAP]]: FPS mobile >= 30, heartbeat estavel, sem vazamento de conexoes; budgets de memoria/StreamingEnabled conforme crescerem pets e mapa.
- Dívida de persistência: alvo com session locking (ProfileStore) e fallback explícito; `GameServer.luau` continua grande e pode ser dividido em módulos de gameplay.
- Testes: manter `tools/qa/auditar_hud.luau`, matriz em [[docs/qa/MATRIZ_TESTES|MATRIZ_TESTES]] e baseline de tipos zerado ([[docs/qa/TIPOS_BASELINE|TIPOS_BASELINE]]).

## 7. Pendências manuais desta rodada de tooling

- **Figma:** autenticar OAuth no cliente (remoto `https://mcp.figma.com/mcp`); estado atual e "aguardando autenticação do usuário".
- **SFXMint:** criar chave em `https://sfxmint.com/dashboard/keys` e definir `SFXMINT_API_KEY` como variável de usuário; depois rodar `--baixar`.
- **Upload de áudio:** só rodar `python tools/subir_sfx_roblox.py --confirmar` após ouvir/aprovar e conferir os limites mensais.
- **Importação 3D no Studio:** fazer em place sandbox, sem salvar sobre `build.rbxlx` nem publicar.
