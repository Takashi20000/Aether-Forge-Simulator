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

## Inventario automatico

<!-- AUTO:START -->
Modulos em `src/client` (22 arquivos Luau):

| Arquivo | Linhas | Bytes |
|---|---:|---:|
| `src/client/ClientAnimationController.client.luau` | 190 | 6269 |
| `src/client/Effects.luau` | 223 | 7832 |
| `src/client/gameplay/AdminBootstrap.client.luau` | 7 | 281 |
| `src/client/gameplay/AdminController.luau` | 252 | 6573 |
| `src/client/gameplay/AdminPanel.luau` | 878 | 28534 |
| `src/client/gameplay/AutoHatchController.luau` | 125 | 3330 |
| `src/client/gameplay/EggHatchBootstrap.client.luau` | 11 | 537 |
| `src/client/gameplay/EggHatchController.luau` | 1116 | 32072 |
| `src/client/gameplay/EterController.luau` | 165 | 4652 |
| `src/client/gameplay/PortalController.luau` | 149 | 4947 |
| `src/client/gameplay/RoletaController.luau` | 911 | 29878 |
| `src/client/Hud.luau` | 7320 | 266072 |
| `src/client/init.client.luau` | 117 | 4026 |
| `src/client/Preferencias.luau` | 54 | 1486 |
| `src/client/Sons.luau` | 77 | 2342 |
| `src/client/ui/AlertPopupController.luau` | 264 | 8340 |
| `src/client/ui/CustomPromptController.luau` | 221 | 7799 |
| `src/client/ui/DiarioPanel.luau` | 1184 | 39776 |
| `src/client/ui/IconeTexto.luau` | 148 | 4321 |
| `src/client/ui/SantuarioEterPanel.luau` | 429 | 10894 |
| `src/client/UiIcons.luau` | 123 | 4324 |
| `src/client/UiTheme.luau` | 305 | 10063 |
| **Total** | **14269** | **484348** |
<!-- AUTO:END -->

## Responsabilidades

- **`init.client.luau`:** handlers de notificacoes (`Estado`, `Aviso`, `Anuncio`, `Nivel`, `Abrir*`, `Missoes`, `CodigoOk/Erro`, `RoletaResultado/Erro`, `Combo`, `AdminEstado/Resultado`, `Sucesso`) e de FX/ textos flutuantes; tambem toca sons locais em eventos.
- **`Hud.luau` (~7.3 mil linhas):** HUD completa, `aplicarLayoutResponsivo()` (safe zones PC/console/mobile), fabrica de paineis/botoes, pilha de topo (`BarraTopo` -> `Anuncio` -> `Guia` -> `Chips` -> `Alerta`), menus (Ovos, Roleta, Pets/Fusao, Loja, Diario, Codigos, Runas, Gear, Presentes, Rebirth, Santuario, Config, ADM). Exporta `criar`, `atualizar`, `alternar`, `mostrarAbaMissoes`, `mostrarAbaAdmin`, `aviso`, `anunciar`, etc.
- **Tema/icones:** `UiTheme.luau` (paleta, botoes, `numero`, `nomePet`), `UiIcons.luau` (28 px via `IconsConfig` com fallback desenhado). Ver [[Design System (UiTheme e Icones)]].
- **Apresentacao local:** `Effects.luau` (VFX, camera), `Preferencias.luau` (Som/Popups/Guia), `Sons.luau` (9 sons `rbxasset://` em 2 canais; politica em [[ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08)]]).
- **`ui/`:** `DiarioPanel.luau`, `SantuarioEterPanel.luau`, `AlertPopupController.luau`, `CustomPromptController.luau`, `IconeTexto.luau`.
- **`gameplay/`:** `EggHatchController.luau`, `EggHatchBootstrap.client.luau`, `AutoHatchController.luau`, `RoletaController.luau`, `EterController.luau`, `PortalController.luau`, `AdminBootstrap.client.luau`, `AdminController.luau`, `AdminPanel.luau`.
- **`ClientAnimationController.client.luau` (190 L, CONGELADO):** animacoes procedurais por `CollectionService`; ver [[Animacoes e Trava ClientAnimationController]].

## Regras

- Telas aprovadas na v263 nao devem ser refeitas sem pedido explicito ([[Status Auditoria HUD (8 Criticos e 18 Altos)]]).
- Safe zones medidas: [[Safe Zones Mobile e Desktop]]. Telas: [[Mapa de Telas e Modais]].
- `UiIcons`/`IconsConfig` sao alimentados pelo pipeline de icones (ver [[Pipeline Figma para Luau]]).
