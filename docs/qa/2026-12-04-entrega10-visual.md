# Laudo visual — Entrega 10 (mundo + HUD)

- **Data:** 2026-12-04 · **Revisor:** `08-revisor-qa`
- **Place:** `109182943303424` · **Studio:** Edit → Play → Edit em todas as rodadas
- **Método:** `shot.ps1` (`PrintWindow`) em `.opencode/screenshots/tour/`, PNG lido com `Read`; `AetherTeste`
  (`seed`, `pet`) para popular o HUD; auditoria numérica de `GuiObject` para PlayerList/Hotbar.

## Mundo

| Captura | Resultado | Observação |
|---|---|---|
| `master_map_blueprint` | OK | 64 pontos, `Validar = true`, menor par 19,28 — aprovada antes de qualquer alteração do mapa |
| `fase10_z1b` | OK | Ilha 1 pelo lado oposto ao santuário: anel de cristais turquesa, forja com fogo, bancada dourada, 2 casas, pad de spawn |
| `fase10_z2` | OK | Santuário Cristalino: casas arcanas com domo, anel de cristais, forja/bancada/fusão/altar/ovo, Z1 e ponte ao fundo |
| `fase10_z3` | OK | Cidadela: obeliscos, cristais magenta, casas cósmicas, estações completas |
| `fase10_portal3` | OK | Placa `PORTAL / Vale Esmeralda / Nível 5 · 2500 ouro` legível, acima da viga, véu turquesa visível |
| `fase10_vip2` | OK | Cristal do Rei roxo com coroa dourada sobre o pedestal, colunata e cúpula corretas |

**Pendências de arte (não bloqueiam):** a ilha de 190 studs ficou vazia para o tamanho das estações/casas;
as montanhas do horizonte leem como fragmentos flutuando acima do mar de nuvens; o corpo do pet é uma
esfera lisa (sem patas/cauda).

## HUD

| Janela | Defeitos encontrados | Correção | Estado |
|---|---|---|---|
| Pets | nome e `xN` sobrepostos; `ViewportFrame` branco; painel translúcido; rótulos de pet empilhados no mundo | labels separados; câmera própria com bounding box após o `Parent`; fundo opaco; rótulo de mundo removido (dado vive no card) | OK (`fase10_pets5`) |
| Presentes | dois indicadores por card; timer `00:00` com botão `BLOQUEADO`; lista cortada em 240 px | estado único derivado de `restante`; `ScrollingFrame` com `CanvasSize` por card | OK (`fase10_presentes3`) |
| Loja | título/status colados; descrição invadindo o título; preço escondido por `ADQUIRIDO`; primeiro card sob o cabeçalho; janela sob o painel de moedas; cabeçalho cortado | colunas fixas; preço `R$` sempre visível + selo; padding de 8 px no canvas; `ZIndexBehavior = Global`; header em `y = 10` | OK (`fase10_loja5`) |
| HUD global | toast vazio (caixa escura sem texto); toast sobre a barra de nível | `Visible` derivado do texto; toast em `y = 96` | OK (`fase10_hud4`) |

**Auditoria de colisão** (`ViewportSize` 960×675): `[HUD OK]` — nenhum `GuiObject` visível invade a faixa da
PlayerList nem a Hotbar. O primeiro scan deu 22 falsos positivos porque filhos de janelas invisíveis mantêm
`Visible = true`; a versão válida checa a cadeia de ancestrais.

## Erros do Output

Nenhum erro de módulo. Avisos esperados: `ContentId: rbxassetid://203785492 failed … Asset type does not match`
(asset fora de `src/`, ×6) e `Assistant plugin version changed` (MCP).

## Histórico de rodadas

- `2026-12-04-gate3-rodada2.md` — reprovada por **medição** (pets vazios, cristal sem `Vida`), não por produto.
- `2026-12-04-gate3-final.md` — T1–T5 aprovados após os ganchos `pet`/`irPara`/`extrair` do `AetherTeste`.
- `2026-12-04-fase10-pets3-presentes3-loja3.md` — reprovação visual do HUD (origem das correções acima).
- `2026-12-04-fase10-pets4.md` — aprovação das 3 janelas + `[HUD OK]`.
- `2026-12-04-fase10-confirmacao-loja-pet.md` — confirmação final do header e do nome do pet.

## Veredito

**APROVADO** para commit, com as pendências de arte registradas no `PROJECT_STATE.md`.
