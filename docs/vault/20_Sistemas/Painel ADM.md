---
id: painel-adm
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/config/AdminConfig.luau, src/server/core/AdminService.luau, src/server/GameServer.luau, src/client/gameplay/AdminPanel.luau, docs/contracts/Admin.md]
tags: [sistema, gameplay]
---

# Painel ADM

Fontes: `src/shared/config/AdminConfig.luau:32-111`, `src/server/core/AdminService.luau:176-678`, `src/server/GameServer.luau:3060-3221`, `src/client/gameplay/AdminPanel.luau`, `docs/contracts/Admin.md`.

## 1. Permissoes

- **OP fixo:** `186553542`. **Admins fixos:** `890676801`, `1855967753` (lista padrao inclui os tres).
- Whitelist persistida em `AdminWhitelist_v1` (chave `"lista"`), maximo **20** entradas; **somente o OP** altera a whitelist; o OP nao pode ser removido.
- `AdminService.PodeAdmin` e revalidado no servidor antes de qualquer comando; UI e apenas apresentacao.
- **4 abas:** Economia, Pets/Ovos, Eventos/Meteoro, Teleporte. **6 presets:** Encher/Esvaziar Mochila, Resetar Cooldowns, Curar, Liberar Zonas, Inspecionar.
- Limites: Nivel 1000, Rebirths 30, Gear 5, quantidade 1e9, texto 200, velocidade 16–200, whitelist 20.

## 2. Comandos

- `virar`, `noclip`, `toggle`, `velocidade`, `liberarAreas`, `teleportar`, `recurso`, `pocao`, `dar`, `inspecionar`, `anuncio` (max 200), `whitelist`, `preset`.
- Legados validados em `GameServer`: `meteoro`, `frenesi`, `cristais`, `pet`.
- Acoes de rede: `AdminComando` (`{Comando, Args}` ou string + extra); `DispararMeteoro`/`Frenesi` sao legados e checam `PodeAdmin`.

## 3. UI e historico

- `AdminPanel.luau` (833 L) reescrito no Lote 4: shell `PAINEL ADM`, abas azuis `(52,152,235)`, chips 66x28, linhas 48 px; `AdminController` controla voo/noclip; `BtAdmin` 58x22 em `<=700x400`, senao 72x28.
- 8/8 criticos e 17/18 altos da auditoria HUD fechados; ver [[Status Auditoria HUD (8 Criticos e 18 Altos)]].
- Risco conhecido: `AetherTeste` (Studio) nao exige admin ([[Seguranca e Anti-Exploit]]).

## Ligacoes

- [[Loja e Monetizacao]] · [[MOC - Sistemas de Gameplay]] · [[Checklist Pre-Publish e Smoke Test]]
