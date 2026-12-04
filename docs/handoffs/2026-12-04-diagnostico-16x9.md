# Handoff — Diretriz 16:9 sem F11 + 7 prints de diagnóstico

- **Data:** 2026-12-04
- **Agente:** 01-orquestrador (delegou `08-revisor-qa`)
- **Commit:** nesta rodada (hash em `git log -n 1 --oneline`)
- **Publish:** **não executado** (pedido explícito do operador)

## Status

- [x] `AGENTS.md` §6 e `tools/capturar_studio.ps1` atualizados para **widescreen 16:9 sem F11**
- [x] Wrappers `tools/ci/shot.ps1` e `docs/handoffs/shot.ps1` com `-Pasta` (padrão `tour`; `diagnostico`)
- [x] `1855967753` incluído como **Admin** (sem OP) em `AdminConfig`/`AdminService`
- [x] 7 prints em `.opencode/screenshots/diagnostico/` (1687×949, 16:9)
- [x] `[HUD OK]` no Play (PlayerList/Hotbar, 0 infratores)
- [x] Studio deixado em **Edit**, sem `QA_*`/atributos de captura

## Regra de captura

- Toda captura usa **16:9** (janela 1687×949); **não exige F11**.
- `powershell -ExecutionPolicy Bypass -File tools/ci/shot.ps1 -Nome <nome> -Pasta diagnostico`
  grava `.opencode/screenshots/diagnostico/<nome>.png` e `latest.png`.
- O script mede a proporção e, fora de 16:9 (tolerância 3,5%), redimensiona/restaura a janela.

## Admin

| Papel | UserId | Poderes |
|---|---:|---|
| OP | `186553542` | todos os comandos + mutar whitelist |
| Admin | `890676801`, `1855967753` | todos os comandos, sem mutar whitelist |
| Comum | — | sem UI/remote de admin |

`AdminService.garantirAdmins()` reinsere os Admins fixos se o save antigo não os tiver.

## 7 prints

| # | Arquivo | Conteúdo |
|---|---|---|
| 1 | `.opencode/screenshots/diagnostico/01_sala_vip.png` | Baú VIP (fecho dourado) em 1º plano, sala VIP e barreira amarela |
| 2 | `.opencode/screenshots/diagnostico/02_hud_admin.png` | Painel Admin na aba Whitelist (`Listar`/`1855967753`/`Executar`) |
| 3 | `.opencode/screenshots/diagnostico/03_zona1_panoramica.png` | Aérea da Z1: disco laranja `MeteoroMarca1`, cristais, árvores |
| 4 | `.opencode/screenshots/diagnostico/04_cristal_encolhido_e_ovo_hud.png` | Cristal `Escala 0,347` + prompt `Extrair` + modal Ovo de Pedra |
| 5 | `.opencode/screenshots/diagnostico/05_animacao_ovo.png` | Ovo de Pedra no palco de animação (sem card de revelação) |
| 6 | `.opencode/screenshots/diagnostico/06_estacoes_z1_placas.png` | Aérea das estações: placa FORJA, Bancada, Altar+feixe, OvoPedra |
| 7 | `.opencode/screenshots/diagnostico/07_portal_z2_horizonte_huds.png` | Ovo Cristalino em 1º plano, Portal 1 atrás, horizonte e `JanelaGear` |

## Testes

| Gate | Resultado |
|---|---|
| `tools/ci/format.ps1` + `verify.ps1` | **5/5** (selene 0/0, stylua ok, luau-lsp 0/0, sourcemap/build ok) |
| Captura | `SHOT_OK ... (1687 x 949, widescreen-16x9)` nas 7 |
| HUD | `[HUD OK]` (PlayerList/Hotbar, 0 infratores) |
| Admin | `AdminConfig.WhitelistPadrao` = `186553542, 890676801, 1855967753`; `adminCheck(1855967753)` OK |

## Ressalvas

- **02:** a aba ativa é pintada pela lógica de `pintarAba`; a UI não lista os IDs (só o label `Resultado`),
  e o fundo da página fica cinza — defeito visual registrado, não corrigido nesta rodada (HUD intocada).
- **06:** as estações da Z1 ocupam ~135×123 studs; num único quadro as placas de Bancada/OvoPedra ficam
  pequenas. A placa FORJA e o feixe do Altar são legíveis.
- **04:** o encolhimento do cristal é estável com `GearTier` baixo; Tier 5 one-shota.
- Avisos esperados: `ContentId rbxassetid://203785492`, `DataStore request queued`.

## Próximos passos

1. `[P1]` Se o operador quiser, refazer o tour `fase4_*` com as mesmas câmeras.
2. `[P2]` Corrigir o fundo cinza/lista de IDs do painel Admin (HUD) em rodada própria.
3. `[P2]` Aproximar a câmera de 06 ou dividir em 2 quadros para as placas de Bancada/OvoPedra.
