---
id: adr-011-publicacao-manual
tipo: adr
dominio: decisoes
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/publicar_roblox.py, AGENTS.md, PROJECT_STATE.md, DEVLOG.md, docs/qa/2026-12-20-fechamento-v260.md, docs/qa/2026-12-21-lote-4-admin-polimento-final.md, PROMPTS.md]
tags: [decisao, roadmap]
aliases: ["ADR-011 - Publicacao Manual Controlada"]
---

# ADR-011 - Publicação Manual Controlada

- **Status:** Aceito no ciclo pós-v263 (22/12/2026); substitui, na prática, o publish automático por sessão
- **Contexto:** entre 13/12 e 21/12 o publish foi automatizado via Open Cloud (`tools/publicar_roblox.py`, versões 174, 181, 223, 257, 260 e 263). Duas lições operacionais: (a) place aberto no Studio faz o endpoint responder `HTTP 400 Save failed. Server is busy` — é preciso fechar o place antes; (b) publicar junto de mudanças de tooling/vault mistura escopos e coloca no ar algo sem QA visual aprovado. Após a v263 (`3cce5c0`, 21/12, build 1035,5 KB, `HTTP 200`; place `109182943303424`, universe `10780483876`), o usuário determinou rodadas locais **sem publish** e a v263 permanece congelada.

## Decisão

1. **Publicar é ato separado e explícito:** no ciclo pós-v263, **não executar `tools/publicar_roblox.py`** (nem publicar pelo Studio) sem aprovação explícita do usuário.
2. **Pré-condições de qualquer publish aprovado:** `tools/ci/verify.ps1` 5/5, `tools/verificar_handoff.ps1` `HANDOFF OK`, `python tools/atualizar_vault.py --check` quando houver vault, Play com `MessageError = 0` (avisos esperados de DataStore), prints 16:9 das telas afetadas, `PROJECT_STATE.md`/`DEVLOG.md` atualizados e escopo de release limpo (sem tooling/vault misturado).
3. **Ordem fixa quando autorizado:** `git commit` → `python tools/publicar_roblox.py` → `git push`. O script roda `rojo build -o build.rbxl`, envia `POST /universes/v1/{universe}/places/{place}/versions?versionType=Published` e imprime o `versionNumber`.
4. **Sem `.env`:** o script para com instruções (código 2) e o publish vira manual (`File → Publish to Roblox` no Studio). Segredos do `.env` nunca vão para o Git.
5. **Place aberto:** fechar o place no Studio (`close_place` via MCP) antes de publicar; com place aberto o publish falha.
6. **Versionamento:** o `versionNumber` do place (Open Cloud) é a verdade da versão publicada (174, 181, 223, 257, 260, 263); `Config.Versao`/v2.x é versão de conteúdo/documentação. Registrar sempre a base/commit, o build e o HTTP no `PROJECT_STATE.md`/`DEVLOG.md`.
7. **A regra do §5 de `AGENTS.md`** (commit → publish → push) continua sendo o procedimento **quando o publish é autorizado**; neste ciclo, prevalece a aprovação explícita e a v263 segue no ar.

## Consequências

- O repositório pode ficar à frente do jogo publicado por várias rodadas; isso é visível na Home, no `PROJECT_STATE.md` e neste ADR (status `..._NAO_PUBLICADO`).
- Nenhum ID fictício, áudio ou Developer Product entra no ar: `EM BREVE` ([[ADR-002 - Placeholders EM BREVE em Moedas]]) até assets/IDs reais aprovados.
- Mudanças de tooling/vault (`docs/vault`, `tools/atualizar_vault.py`, scripts Blender/SFX) nunca justificam publish.
- A próxima versão pública (v264+) carrega, se aprovada, o acumulado local: Blender v3, fiação `SfxPlayer`, PacotesMoeda recalibrados e o que vier depois.

## Fontes

- `tools/publicar_roblox.py`, `AGENTS.md` §5, `PROJECT_STATE.md` (v260/v263), `DEVLOG.md`, `docs/qa/2026-12-20-fechamento-v260.md`, `docs/qa/2026-12-21-lote-4-admin-polimento-final.md`, `PROMPTS.md` (versão 174).

## Ligações

- [[Historico de Releases (Completo)]] · [[Registro de Diretrizes e Principios]] · [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[000 - Home Aether Forge]]
