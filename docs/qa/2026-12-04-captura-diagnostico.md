# Laudo QA — Captura de diagnóstico (7 telas)

Data: 2026-12-04 · Revisor: 08-revisor-qa · Place: Aether Forge Simulator [UPDATE 2] (109182943303424)

## Shell
- `tools/ci/shot.ps1 -Nome 00_teste_08 -Pasta diagnostico` → `SHOT_OK ... 16:9, widescreen-16x9` → **SHELL OK**.
- Capturas finais em `.opencode/screenshots/diagnostico/` via `shot.ps1` (16:9). `screen_capture` usado apenas para conferência interna.

## Fotos entregues
1. `01_sala_vip.png` — Baú VIP (fecho dourado) em primeiro plano, sala VIP (tapete vermelho, plataforma, barreira amarela à esquerda). Câmera do SE por dentro da sala; a câmera "ao sul" original ficava atrás de `MuralhaVIP4` (z≈-179), então foi reposicionada para dentro.
2. `02_hud_admin.png` — `JanelaAdmin` na aba `Gerenciar Whitelist` (destaque verde ativo), com `Acao=Listar`, `UserId=1855967753` e `Executar`; `Resultado` = "✓ Comando executado". Obs.: `VirtualInputManager` é negado (capability RobloxScript), então o estado foi reproduzido pela mesma lógica de `pintarAba`/`mostrarAbaAdmin`; a UI não renderiza a lista de IDs (só o label Resultado).
3. `03_zona1_panoramica.png` — Aérea da Z1: disco laranja `MeteoroMarca1` (98,0), cristais verdes, árvores, caminho e estruturas.
4. `04_cristal_encolhido_e_ovo_hud.png` — Cristal `Cristal_Z1_1` encolhido por dano até **Escala 0,347** (Vida 19/67, vivo) no terço esquerdo com rótulo + barra; modal "Ovo de Pedra" aberto. Ferramenta Tier 5 one-shota os cristais da Z1 (encolhimento é transitório); usou-se `seed {GearTier=1}` para obter encolhimento estável.
5. `05_animacao_ovo.png` — Ovo de Pedra em **animação** (palco visível, ovo rachado/brilhando, sem card de revelação). `EggHatchQA` com `lento=true` (fator 4 → 9,6 s) e loop de re-disparo para garantir o quadro durante a animação; HUD oculta.
6. `06_estacoes_z1_placas.png` — Aérea da Z1 a partir de (0,22,95)→(0,2,-35), FOV 112: placa "FORJA" à esquerda, `Bancada`, `Altar` com feixe ao centro, `Ovo de Pedra` à direita e piso colorido (decks rosa/roxo e laranja). Estações espalhadas (~135×123 studs); num único quadro ficam pequenas.
7. `07_portal_z2_horizonte_huds.png` — Vista do lado da Z2 (0,8,235)→(0,10,150), FOV 70: `Ovo Cristalino` (0,1.6,208) em primeiro plano, `ArcoPortal_1` (0,18.5,150) atrás com véu ciano e silhuetas no horizonte; `JanelaGear` à direita (posição 0.90,0.34 para não cobrir o arco).

## HUD
- `[HUD OK]` — PlayerList e Hotbar sem colisão (viewport 1351×694).

## Erros/avisos
- Avisos esperados: `ContentId rbxassetid://203785492` (asset type mismatch) e `DataStore request queued` — não reprovam.
- Nenhum erro de módulo próprio.

## Encerramento
- Play parado; Studio em **Edit**. `QA_Helper` e `QA_*` removidos de StarterPlayerScripts (sem sobras); atributos `QACamAtivo/QACamCFrame/QACamFOV/QAComando/QAResultado/QAEggLoopAtivo` limpos.
- Nenhum código de jogo/modelo/HUD alterado. **Publish NÃO executado.**
