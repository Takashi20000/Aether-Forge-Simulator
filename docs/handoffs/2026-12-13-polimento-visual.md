# Handoff — v2.3.1: Polimento visual global, Presentes e Guia

**Data:** 2026-12-13 · **Agente:** 01-orquestrador · **Branch:** `main`

## 1. Objetivo

Aplicar o padrão **texto branco puro + outline preto** em 100% da interface, eliminar
sobreposição de botões atrás de modais, refinar o modal de Presentes, adicionar sons de
interface, selo pulsante de prêmio e um guia discreto de objetivo.

## 2. Arquivos alterados

| Arquivo | Mudança |
|---|---|
| `src/client/Hud.luau` | `aplicarContornos` agora força branco + stroke preto + `UIStroke` 1,5–2,5 px e liga som de clique em todo `GuiButton`; `Hud.alternar` oculta `Botoes` e toca abrir/fechar; cards de Presentes 96 px em 3 faixas (sem colisão), janela 500×400; selo "RESGATAR!" pulsante; `GuiaObjetivo` na HUD; reforço branco a 1 Hz; `codigoOk`/`codigoErro` com som |
| `src/client/Sons.luau` | **Novo.** 9 efeitos com 2 canais cada, apenas assets `rbxasset://sounds/*` (sem ContentId externo) |
| `src/client/init.client.luau` | Sons em `FloatText` (impacto/quebra/crítico), `Eclosao`, `Evolucao`; som de venda em `Aviso` |
| `src/server/WorldBuilder.luau` | `etiqueta`: título e subtítulo brancos com `TextStroke` preto; parâmetro `_cor` |
| `src/shared/GameConfig.luau` | `Versao = "2.3.1"` |

Já existentes e validados nesta rodada: autoequipar pets (`Pet {Acao="Melhores"}` no servidor,
botão em `JanelaPets`), 6 presentes progressivos (`Config.Presentes`), resgate de código com
`CodigoOk`/`CodigoErro`, baú 3D e anel pulsante no Hub Central.

## 3. Regras do padrão visual

- **Todo** texto: `TextColor3 = Color3.fromRGB(255, 255, 255)`, `TextStrokeColor3 = 15,15,20`,
  `TextStrokeTransparency = 0.35`, `UIStroke` contextual preto com espessura
  `clamp(TextSize * 0.08, 1.5, 2.5)`.
- `DescendantAdded` aplica o padrão a textos criados depois (cards de pets, avisos, selo).
- Um laço de 1 Hz reaplica branco em todo texto do HUD para neutralizar cores dinâmicas.
- `TextBox` de código usa fundo escuro (`34,38,50`) para contraste do texto branco; placeholder
  claro (`214,218,228`).

## 4. Camadas e sobreposição

- `Hud.alternar` fecha todas as `Janela*`, liga o `Escurecimento` (ZIndex 5) e define o modal
  ativo em ZIndex 10.
- Enquanto `janelaAtual ~= ""`, o frame `Botoes` (Pets, Loja, Missões, Presentes, Códigos,
  Poções, Vender) fica invisível: nada vaza atrás do card.
- Painel de recursos (`Ouro/Gemas/Mochila`) permanece visível acima do scrim, à direita.

## 5. Gate 2 — evidências

- `assets/screenshots/gate2_outline_codigos.png` — modal **Resgatar Códigos**, texto branco com
  outline preto, input escuro, CTA ciano, atalhos da direita ocultos.
- `assets/screenshots/gate2_presentes_hud.png` — modal **Presentes de Sessão** com 6 cards,
  timers "Libera em 0:0X" e botões sem sobreposição.
- Originais (com docks): `.opencode/screenshots/diagnostico/v231_codigos5.png` e
  `v231_presentes5.png` (1687×949, PrintWindow 16:9). Os PNGs de `assets/screenshots` foram
  recortados para a viewport e reescalados para 1920×1080.

## 6. Limitação conhecida do Gate 2

O MCP `Roblox_Studio` foi removido do catálogo nesta sessão (HTTP 401 e lista vazia), então o
Play foi iniciado por automação de teclado (`keybd_event` + truque de foco Alt →
`SetForegroundWindow`) e as capturas por `tools/capturar_studio.ps1`. O console foi verificado
pelo log do Studio (`%LOCALAPPDATA%\Roblox\logs\*Studio*.log`): **sem erros de Luau**; apenas
flags do engine e falhas de fonte `rbxasset://fonts` pré-existentes.

## 7. CI

- `tools/ci/verify.ps1` → **5/5** (selene 0/0, stylua OK, luau-lsp 0, sourcemap, rojo build).
- `tools/verificar_handoff.ps1` → **HANDOFF OK**.

## 8. Próximos passos / pendências

1. **Publish manual** (`File → Publish to Roblox`) — o MCP não expõe tool de publish.
2. Reativar o MCP (`Assistant → … → Manage MCP Servers → Enable Studio as MCP server`) se quiser
   `get_console_output`/`screen_capture` nativos na próxima rodada.
3. Opcional: trocar o selo "RESGATAR!" por contador de prêmios prontos; revisar o espaço vazio
   inferior do modal de Presentes (janela 400 px com 3 linhas de 96 px).
