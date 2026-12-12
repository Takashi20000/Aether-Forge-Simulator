# Handoff - v2.3.0: Hub de Códigos, Baú 3D e Juice

- **Data:** 12/12/2026
- **Agente:** 01-orquestrador
- **Branch:** `main`
- **Status:** código entregue e validado por CI; **Gate 2 e Publish pendentes** (MCP do Studio offline).

## 1. O que foi entregue

### Hub de Códigos & Prêmios (UI)
Arquivo: `src/client/Hud.luau` (bloco `JanelaCodigosHub`, funções `Hud.codigoOk` / `Hud.codigoErro`).

- Card creme `250,247,238`, `UICorner` 24, `UIStroke` 4 px escuro e sombra deslocada.
- Título `GothamBlack` 29 com contorno claro; subtítulo e dica em PT-BR.
- X vermelho `(245,66,86)` 44×44 com contorno 3 px.
- Input pílula (`UICorner` 1,0) de 380×50 e botão **RESGATAR!** ciano com `UIGradient`
  (150,250,255 → 40,186,226), borda inferior escura e afundamento de 5 px ao clicar.
- **Sucesso:** `UIScale` 1 → 1,06 → 1 (Back/Out), 16 partículas ★/✦/●/🪙, pop-up com
  ícone e halo radial, status verde.
- **Erro:** shake horizontal de 6 passos + contorno vermelho por 0,5 s; mensagens
  distintas para `invalido`, `usado` e `vazio`.
- **Progresso:** "X / N códigos resgatados" + barra, lendo `CodigosResgatados` do estado.
- O modal antigo (`JanelaCodigosLegacy`) ficou desativado; o botão `BtCodigos` abre o hub novo.

### Servidor
Arquivo: `src/server/GameServer.luau`.

- `resgatarCodigo` envia `AetherNotify "CodigoOk"` com `{ Codigo, Ouro, Gemas }`
  ou `"CodigoErro"` com `{ Motivo }`; mantém `sincronizar` e `QuestService`.
- Conexão do `ProximityPrompt` do baú (`estacoes.BauCodigos`) para `AbrirCodigos`.
- `pulsoImpacto(parte, forca)`: sobe o `PointLight` por 0,12 s e emite partículas do cristal.
- Pop-ups de dano/quebra recebem sufixo `· x1,5` quando `buffEter` está ativo.

### Baú 3D
- `tools/blender/gerar_bau_codigos.py` → `assets/models/v230_bau_codigos/`:
  - `validacao_gate1.png` (1280×720, referência humana de 1,75 m);
  - `bau_codigos.fbx` (`global_scale=0.01`, pivô na base);
  - `preview_3d.png`.
- Métricas: **600 triângulos, 352 vértices, 2,582 m de altura, bbox X 7,05 / Y 5,47**,
  pivô `(0,0,0)`, base em Z=0.
- `ModelFactory.bauCodigos()` replica o asset com primitivas (baú vermelho/dourado,
  fecho ciano, 10 moedas, 2 cristais) no Hub Central `(22, 1, 16)`, com anel neon
  pulsante e etiqueta `CÓDIGOS & PRÊMIOS` (44 studs).

### Retenção na HUD
- Painel `Retencao` em `(16, 96)`: "PRÓXIMO REBIRTH" com nível/ouro e barra; vira
  "REBIRTH DISPONÍVEL" em verde quando os requisitos são atingidos.
- Mochila: `⚠` e borda vermelha na pílula a partir de 90% da capacidade.

## 2. Validação

| Gate | Resultado |
|---|---|
| `stylua --check` | OK |
| `selene src/` | 0 erros, 0 warnings |
| `luau-lsp analyze` | 0 erros |
| `rojo sourcemap` | OK |
| `rojo build` | OK |
| `verificar_handoff.ps1` | HANDOFF OK |
| Gate 1 Blender | aprovado (imagem + métricas acima) |
| Gate 2 Studio | **bloqueado** |

### Bloqueio do Gate 2
`list_roblox_studios` → `{"studios":[]}` e `http://127.0.0.1:13469/` → **401**.
O Studio 0.750 exige o toggle embutido:

1. Abrir o Studio e o place (`build.rbxlx` ou o place publicado).
2. `Assistant` → menu `…` → **Manage MCP Servers** → **Enable Studio as MCP server**.
3. Confirmar que o indicador "MCP off" virou conectado.
4. Rodar o Play e executar:
   - `AetherTeste "eter"` para o cristal;
   - abrir o baú em `(22, 1, 16)` e resgatar `FORJA2026`;
   - capturar `gate2_v230_codigos.png` e `gate2_v230_hud.png` em 1920×1080.

## 3. Arquivos alterados
- `src/client/Hud.luau`
- `src/client/init.client.luau`
- `src/server/GameServer.luau`
- `src/server/WorldBuilder.luau`
- `src/shared/ModelFactory.luau`
- `tools/blender/gerar_bau_codigos.py` (novo)
- `assets/models/v230_bau_codigos/` (novo)
- `PROJECT_STATE.md`, `DEVLOG.md`, este handoff

## 4. Próximos passos
1. Ativar o MCP no Studio e validar o Gate 2 (prints + console limpo).
2. Publicar o place (`File → Publish to Roblox`).
3. Opcional: ícone/thumbnail de marketing do baú reaproveitando `preview_3d.png`.
