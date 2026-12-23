---
id: painel-adm
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [src/shared/config/AdminConfig.luau, src/server/core/AdminService.luau, src/server/GameServer.luau, src/client/gameplay/AdminPanel.luau, docs/contracts/Admin.md]
tags: [sistema, gameplay]
---

# Painel ADM

Fontes: `src/shared/config/AdminConfig.luau:32-111`, `src/server/core/AdminService.luau:176-678`, `src/server/GameServer.luau:3060-3221`, `src/client/gameplay/AdminPanel.luau`, `docs/contracts/Admin.md`.

## 1. Permissões

- **OP fixo:** `186553542`. **Admins fixos:** `890676801`, `1855967753` (lista padrão inclui os três).
- Whitelist persistida em `AdminWhitelist_v1` (chave `"lista"`), máximo **20** entradas; **somente o OP** altera a whitelist; o OP não pode ser removido.
- `AdminService.PodeAdmin` e revalidado no servidor antes de qualquer comando; UI e apenas apresentação.
- **4 abas:** Economia, Pets/Ovos, Eventos/Meteoro, Teleporte. **6 presets:** Encher/Esvaziar Mochila, Resetar Cooldowns, Curar, Liberar Zonas, Inspecionar.
- Limites: Nível 1000, Rebirths 30, Gear 5, quantidade 1e9, texto 200, velocidade 16–200, whitelist 20.

## 2. Comandos

- `virar`, `noclip`, `toggle`, `velocidade`, `liberarAreas`, `teleportar`, `recurso`, `pocao`, `dar`, `inspecionar`, `anuncio` (max 200), `whitelist`, `preset`.
- Legados validados em `GameServer`: `meteoro`, `frenesi`, `cristais`, `pet`.
- Ações de rede: `AdminComando` (`{Comando, Args}` ou string + extra); `DispararMeteoro`/`Frenesi` são legados e checam `PodeAdmin`.

## 3. UI e histórico

- `AdminPanel.luau` (896 L) reescrito no Lote 4: shell `PAINEL ADM`, abas azuis `(52,152,235)`, chips 66x28, linhas 48 px; `AdminController` controla voo/noclip; `BtAdmin` 58x22 em `<=700x400`, senão 72x28.
- **Ajuste pré-v264 (23/12/2026):** `criarLinha` aceita altura opcional 30 px para interruptores/recursos (48 px nas demais), `criarTituloSecao` 18 px, ordens corrigidas em interruptores/economia, `Conteudo` `1,-206`, página com padding 3/6/2/20 e `UIListLayout` gap 4 px, scrollbar `COR_SCROLL (148,168,200)` com transparência 0 e `BarraAcao` 92 px. No Play 1280×720 (viewport dock 1096×394) ficam 4 recursos visíveis (Ouro, Gemas, Fragmentos, XP) e Nível/Rebirths/Nível do Gear/UTILIDADES acessíveis por rolagem (canvas 362 px > página 175 px), com Voo admin Ativado/Desativado validado (`AdminFly=true/false`).
- 8/8 críticos e 17/18 altos da auditoria HUD fechados; ver [[Status Auditoria HUD (8 Criticos e 18 Altos)]].
- Risco conhecido: `AetherTeste` (Studio) não exige admin ([[Seguranca e Anti-Exploit]]).

## Ligações

- [[Loja e Monetizacao]] · [[MOC - Sistemas de Gameplay]] · [[Checklist Pre-Publish e Smoke Test]]
