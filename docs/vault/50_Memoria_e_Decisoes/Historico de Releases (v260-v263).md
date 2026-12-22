---
id: historico-releases
tipo: referencia
dominio: decisoes
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [DEVLOG.md, PROJECT_STATE.md, docs/qa/2026-12-20-fechamento-v260.md, docs/qa/2026-12-21-lote-4-admin-polimento-final.md]
tags: [referencia, roadmap]
---

# Historico de Releases (v260-v263)

Fonte: `DEVLOG.md`, `PROJECT_STATE.md` e relatorios em `docs/qa/`. **Nao existem registros de v261/v262** no repositorio.

| Versao | Data | Marcos | Evidencia |
|---|---|---|---|
| **v260** | 20/12/2026 | Altar 3D, Colecao, Rebirth, `BtVenderAgora`, Santuario, extratores, prompts, Ovo, Meteoro, lanternas; base `60150fd`; build 1001,2 KB; HTTP 200; universe `10780483876` / place `109182943303424` | `docs/qa/2026-12-20-fechamento-v260.md`, `DEVLOG.md` |
| **v263** | 21/12/2026 | Lotes 0–4 concluidos: 8/8 criticos e 17/18 altos fechados; residual `Loja > Moedas` `EM BREVE`; build 1035,5 KB; HTTP 200; place `109182943303424`, universe `10780483876`; commit de docs `3cce5c0` | `docs/qa/2026-12-21-lote-4-admin-polimento-final.md`, `python tools/publicar_roblox.py` (21/12) |

## Commits relevantes

- `fd40c6b` — base do Lote 2; `d092da9` — Lote 2 (menus principais).
- `c0f4ade` — Lote 3 (menus secundarios, Rebirth, Santuario, mobile).
- `31a1b7b` — Lote 4 (Admin, i18n, polimento) -> publicado como **v263**.
- `3cce5c0` — documentacao/tooling da v263.
- `1933088` — rodada de tooling (Blender/Obsidian/Figma/SFXMint), sem publish.

## Regras

- Publicacao e **ato separado**, somente com aprovacao explicita; nesta rodada de vault (22/12/2026) **nada foi publicado** e nenhum `.luau` foi alterado.
- Gates da v263: `tools/ci/verify.ps1` 5/5 e `tools/verificar_handoff.ps1` `HANDOFF OK`; Play com `MessageError = 0` (2 avisos esperados de DataStore local).
- Proximos passos: [[Proximos Ciclos Pos-v263]]; decisoes: [[MOC - Memoria e ADRs]].
