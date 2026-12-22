---
id: historico-releases
tipo: referencia
dominio: decisoes
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [DEVLOG.md, PROJECT_STATE.md, docs/qa/2026-12-20-fechamento-v260.md, docs/qa/2026-12-21-lote-4-admin-polimento-final.md, docs/vault/50_Memoria_e_Decisoes/Historia/Historico de Releases (Completo).md]
tags: [referencia, roadmap]
aliases: ["Histórico de Releases (v260-v263)"]
---

# Histórico de Releases (v260-v263)

> [!info] Stub de compatibilidade
> O histórico **completo** (place v174…v263, conteúdo v2.2.0–v2.5.5, Etapas A/B e ciclo pós-v263) está em **[[Historico de Releases (Completo)]]**. Esta nota foi mantida para os links antigos e resume apenas v260/v263; **não existem registros de v261/v262** no repositório.

| Versão | Data | Marcos | Evidência |
|---|---|---|---|
| **v260** | 20/12/2026 | Altar 3D, Coleção, Rebirth, `BtVenderAgora`, Santuário, extratores, prompts, Ovo, Meteoro, lanternas; base `60150fd`; build 1001,2 KB; HTTP 200; universe `10780483876` / place `109182943303424` | `docs/qa/2026-12-20-fechamento-v260.md`, `DEVLOG.md` |
| **v263** | 21/12/2026 | Lotes 0–4 concluídos: 8/8 críticos e 17/18 altos fechados; residual `Loja > Moedas` `EM BREVE`; build 1035,5 KB; HTTP 200; place `109182943303424`, universe `10780483876`; commit de docs `3cce5c0` | `docs/qa/2026-12-21-lote-4-admin-polimento-final.md`, `python tools/publicar_roblox.py` (21/12) |

## Commits relevantes

- `fd40c6b` — base do Lote 2; `d092da9` — Lote 2 (menus principais).
- `c0f4ade` — Lote 3 (menus secundários, Rebirth, Santuário, mobile).
- `31a1b7b` — Lote 4 (Admin, i18n, polimento) -> publicado como **v263**.
- `3cce5c0` — documentação/tooling da v263.
- `1933088` — rodada de tooling (Blender/Obsidian/Figma/SFXMint), sem publish.

## Regras

- Publicação é **ato separado**, somente com aprovação explícita ([[ADR-011 - Publicacao Manual Controlada]]); no ciclo pós-v263 nada foi publicado e nenhum `.luau` de produção foi alterado.
- Gates da v263: `tools/ci/verify.ps1` 5/5 e `tools/verificar_handoff.ps1` `HANDOFF OK`; Play com `MessageError = 0` (2 avisos esperados de DataStore local).
- Próximos passos: [[Proximos Ciclos Pos-v263]]; histórico completo: [[Historico de Releases (Completo)|Histórico de Releases (Completo)]]; decisões: [[MOC - Memoria e ADRs]].
