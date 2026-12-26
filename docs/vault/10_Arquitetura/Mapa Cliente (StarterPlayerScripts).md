---
id: mapa-cliente
tipo: mapa
dominio: arquitetura
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/client/init.client.luau, src/client/Hud.luau, src/client/UiTheme.luau, src/client/Sons.luau, src/client/ClientAnimationController.client.luau]
tags: [arquitetura, ui]
---

# Mapa Cliente (StarterPlayerScripts)

Entrypoint `src/client/init.client.luau`: escuta `AetherNotify`/`AetherFx`/`MonetizationEvent`, inicializa HUD/controllers e renderiza o estado replicado. O cliente **nunca** decide recompensa.

## Inventário automático

%% AUTO:START %%
Módulos em `src/client` (24 arquivos Luau):

| Arquivo | Linhas | Bytes |
|---|---:|---:|
| `src/client/ClientAnimationController.client.luau` | 190 | 6269 |
| `src/client/Effects.luau` | 535 | 17934 |
| `src/client/gameplay/AdminBootstrap.client.luau` | 7 | 281 |
| `src/client/gameplay/AdminController.luau` | 252 | 6573 |
| `src/client/gameplay/AdminPanel.luau` | 896 | 29405 |
| `src/client/gameplay/AutoHatchController.luau` | 125 | 3330 |
| `src/client/gameplay/EggHatchBootstrap.client.luau` | 11 | 537 |
| `src/client/gameplay/EggHatchController.luau` | 1148 | 33452 |
| `src/client/gameplay/EterController.luau` | 165 | 4652 |
| `src/client/gameplay/PortalController.luau` | 147 | 4839 |
| `src/client/gameplay/RoletaController.luau` | 952 | 31419 |
| `src/client/Hud.luau` | 8351 | 307857 |
| `src/client/init.client.luau` | 146 | 5396 |
| `src/client/Preferencias.luau` | 102 | 3190 |
| `src/client/SfxPlayer.luau` | 115 | 3343 |
| `src/client/Sons.luau` | 100 | 2890 |
| `src/client/ui/AlertPopupController.luau` | 278 | 9038 |
| `src/client/ui/CustomPromptController.luau` | 339 | 12249 |
| `src/client/ui/DiarioPanel.luau` | 1270 | 43014 |
| `src/client/ui/IconeTexto.luau` | 148 | 4321 |
| `src/client/ui/SaldoChip.luau` | 183 | 6107 |
| `src/client/ui/SantuarioEterPanel.luau` | 432 | 11081 |
| `src/client/UiIcons.luau` | 123 | 4324 |
| `src/client/UiTheme.luau` | 478 | 14994 |
| **Total** | **16493** | **566495** |
%% AUTO:END %%

## Responsabilidades

- **`init.client.luau`:** handlers de notificações (`Estado`, `Aviso`, `Anuncio`, `Nivel`, `Abrir*`, `Missoes`, `CodigoOk/Erro`, `RoletaResultado/Erro`, `Combo`, `AdminEstado/Resultado`, `Sucesso`) e de FX/ textos flutuantes; também toca sons locais em eventos.
- **`Hud.luau` (~7.3 mil linhas):** HUD completa, `aplicarLayoutResponsivo()` (safe zones PC/console/mobile), fabrica de paineis/botoes, pilha de topo (`BarraTopo` -> `Anuncio` -> `Guia` -> `Chips` -> `Alerta`), menus (Ovos, Roleta, Pets/Fusao, Loja, Diário, Códigos, Runas, Gear, Presentes, Rebirth, Santuário, Config, ADM). Exporta `criar`, `atualizar`, `alternar`, `mostrarAbaMissoes`, `mostrarAbaAdmin`, `aviso`, `anunciar`, etc.
- **Tema/icones:** `UiTheme.luau` (paleta, botões, `numero`, `nomePet`), `UiIcons.luau` (28 px via `IconsConfig` com fallback desenhado). Ver [[Design System (UiTheme e Icones)]].
- **Apresentação local:** `Effects.luau` (VFX, câmera), `Preferencias.luau` (Som/Popups/Guia), `Sons.luau` (9 sons `rbxasset://` em 2 canais; política em [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).
- **`ui/`:** `DiarioPanel.luau`, `SantuarioEterPanel.luau`, `AlertPopupController.luau`, `CustomPromptController.luau`, `IconeTexto.luau`.
- **`gameplay/`:** `EggHatchController.luau`, `EggHatchBootstrap.client.luau`, `AutoHatchController.luau`, `RoletaController.luau`, `EterController.luau`, `PortalController.luau`, `AdminBootstrap.client.luau`, `AdminController.luau`, `AdminPanel.luau`.
- **`ClientAnimationController.client.luau` (190 L, CONGELADO):** animações procedurais por `CollectionService`; ver [[Animacoes e Trava ClientAnimationController]].

## Regras

- Telas aprovadas na v263 não devem ser refeitas sem pedido explícito ([[Status Auditoria HUD (8 Criticos e 18 Altos)]]).
- Safe zones medidas: [[Safe Zones Mobile e Desktop]]. Telas: [[Mapa de Telas e Modais]].
- `UiIcons`/`IconsConfig` são alimentados pelo pipeline de ícones (ver [[Pipeline Figma para Luau]]).
