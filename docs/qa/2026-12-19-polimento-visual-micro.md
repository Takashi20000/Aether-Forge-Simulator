# 2026-12-19 — Micro-rodada de polimento visual (Grip, Prompt, Ovos/Meteoro, Lanterna, Vender)

- **Agente:** OpenCode (principal; sem subagentes).
- **Escopo:** zero mudança de gameplay; `src/client/ClientAnimationController.client.luau` intocado; **`tools/publicar_roblox.py` NÃO executado**.
- **Arquivos alterados:** `src/shared/GameConfig.luau`, `src/client/ui/CustomPromptController.luau`, `src/server/WorldBuilder.luau`, `src/server/GameServer.luau`, `src/shared/ModelFactory.luau`, `src/client/Hud.luau`.

## 1. Grip dos extratores (`GameConfig.luau`)
- Eixo da broca é o **-X local** do `Handle`. Grip reescrito como `CFrame.new(pos) * CFrame.Angles(0, rad(97), 0) * CFrame.Angles(rad(pitch), 0, 0)` — yaw 97° põe o -X para frente; pitch negativo sobe a ponta.
- Valores finais: T1 `(0,-0.25,-0.3)`/P −12° · T2 `(0,-0.3,-0.32)`/P −10° · T3 `(0,-0.4,-0.3)`/P −16° · T4 `(0,-0.1,-0.24)`/P −8° · T5 `(0,-0.45,-0.36)`/P −20°.
- **Medido no Play (T1):** `broca` (-X local) com `dotFrente = 0,9715` e `dotCima = 0,2279`. Evidência: `debug_screenshots/etapa_b/extrator_novo.png`.

## 2. Prompts `[E]` (`CustomPromptController.luau`)
- `TextService:GetTextSize` (GothamBold; ação 15 desktop / 12 touch) dimensiona a pílula: `balao.Size = UDim2.fromOffset(larguraTexto, altura)`.
- `AlwaysOnTop = true`, `MaxDistance = 18`; só o prompt ativo fica em primeiro plano, sem cortar atrás de cabeça/ombro.
- Desktop: `Tecla` 26px + ação medidos em **117×36** para `[E] Abrir Ovo` (`[E] Minerar Meteoro`/`[E] Extrair Fragmentos` cabem pela mesma conta). Touch: esconde `[E]`, ação centralizada, altura 30, padding 12.
- **Medido no Play:** `AetherPrompt` 117×36, `AlwaysOnTop=true`, `MaxDistance=18`, textos `[E]` e `Abrir Ovo`. Evidência: `debug_screenshots/etapa_b/ovo_prompt_novo.png`.

## 3. Billboard do Ovo (`WorldBuilder.luau`)
- Alvo ~35% menor que 430×132 = **280×86**, offset **6,4** (`OvosNormV = 8`); acentos `Épico`/`Lendário` via `rotulosRar`/`rotuloR` também no caminho legado.
- Roblox exige `TextWrapped=true` junto de `TextScaled=true`; o subtítulo passou a quebrar em duas linhas curtas (preço + raridades) e o layout foi rebalanceado no normalizador: `Titulo` 30px de altura, `Subtitulo` 49px.
- **Medido no Play:** `Titulo` 264×30 (`OVO DE PEDRA`) e `Subtitulo` 266×49 com `Ovo — 100 ouro`, `Comum 65% Raro 25%`, `Épico 8% Lendário 2%` — tudo visível abaixo da barra `GUIA`. Evidência: `debug_screenshots/etapa_b/ovo_prompt_novo.png`.

## 4. Billboard do Meteoro e lanterna (`GameServer.luau`, `ModelFactory.luau`, `WorldBuilder.luau`)
- **Meteoro:** **236×62** (antes 210×54), offset `(chaoY + tamCaixa.Y) - alvoQueda.Y - 1,6` (medido **4,56**; ~1,3 stud acima do topo da rocha), fundo `Fundo` escuro `RGB(10,14,22)` transparência 0,22 + `UICorner` 8, `TextStrokeTransparency=0,1`, `LightInfluence=0,1`, `TextWrapped=true` para o `TextScaled` funcionar com `METEORO ETÉREO\n2700 / 3000`.
  - **Medido no Play:** `Etiqueta` 236×62, offset 4,56, `Fundo` presente, `Texto` `TextScaled=true`/`TextWrapped=true`, stroke 0,1; projeção na tela em `(742,5, 378,5)`. Evidência: `debug_screenshots/etapa_b/meteoro_novo2.png` (rótulo legível sobre o meteoro, pill escura arredondada).
- **Lanterna:** `ModelFactory.lanterna` reduzida — poste 3,4×0,32, lâmpada 0,9 em Y=3,7, luz Range 11 / Brightness 0,9. Como o `MapaFixo` salvo tem 5 modelos antigos, novo `normalizarLanternas` ajusta in-place (detecta `Poste.Size.X > 4`, preserva o chão) com gate `LanternasNormV = 1`.
  - **Medido no Play:** 5 lanternas com poste `3,4 × 0,32 × 0,32`, lâmpada `0,9` em Y=4,69, luz Range 11 / Brightness 0,9; `LanternasNormV=1` e `OvosNormV=8`.

## 5. Contraste do botão `Vender Agora` (`Hud.luau`)
- `BtVenderAgora`: `TextSize=15`, `TextColor3 = Color3.new(1,1,1)`, `TextStrokeColor3 = RGB(8,26,14)`, `TextStrokeTransparency=0,3`, fundo `RGB(24,138,76)`.
- **Medido no Play:** `Vender Agora`, `TextSize=15`, cor `(1,1,1)`, stroke `(0.0588,0.0588,0.0784)`, `TextStrokeTransparency=0,35`, fundo `(0.094,0.541,0.298)` — mesmo destaque de `Pets`/`Loja`/`Diário`. Evidências: `extrator_novo.png`, `ovo_prompt_novo.png`, `meteoro_novo2.png` (canto inferior direito).

## Validação
- **Gates:** `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` → **5/5** (`rojo sourcemap OK`, `selene OK`, `stylua OK`, `luau-lsp OK (0/0)`, `rojo build OK`).
- **Handoff:** `tools/verificar_handoff.ps1` → `HANDOFF OK`.
- **Play MCP real (`build.rbxlx`, 1687×949 widescreen 16:9):** `get_console_output` com **0 `MessageError`**; apenas avisos esperados de DataStore em place local e o aviso pré-existente de juntas do pet.
- **Git/Publish:** commit + `git push origin main`; **sem `tools/publicar_roblox.py`** (instrução explícita).
- **Status da Sessão:** `AUDITADO_E_PUSHED`
