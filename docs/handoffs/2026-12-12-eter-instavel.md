# Handoff — Cristal de Éter Instável (12/12/2026)

- **Agente:** 01-orquestrador
- **Versão:** 2.2.0
- **Gates:** `tools/ci/verify.ps1` 5/5 (selene 0/0, stylua ok, luau-lsp 0, sourcemap, build)
- **Publish:** **pendente** — o MCP não expõe `publish`; o place está aberto como `build.rbxlx`
  (`persistedToCloud: false`) e precisa de `File → Publish to Roblox` manual.

## 1. O que entrou

### Código

| Arquivo | Mudança |
|---|---|
| `src/shared/GameConfig.luau` | bloco `Eter` (HP 1800, 300 fragmentos, +400 ouro, tier 3, 75/150/45 s, buff x1,5/45 s) e `Versao = "2.2.0"` |
| `src/shared/ModelFactory.luau` | `ModelFactory.cristalEter()`: pedestal, 3 anéis hexagonais, 3 estilhaços, núcleo e luz |
| `src/server/WorldBuilder.luau` | Santuário de Éter: dais, disco neon, 4 pilares com runas, placa e `AncoraEter` |
| `src/server/GameServer.luau` | `prepararEter`, `spawnEter`, `quebrarEter`, buff no dano, agenda de 150 s e hooks `eter`/`eterQuebrar` |
| `src/client/gameplay/EterController.luau` | badge do buff com contagem e barra |
| `src/client/init.client.luau` | liga `EterController` e trata `AetherFx "EterBuff"` |

### Correção relevante

`fixarBaseCristal` assumia que o pivô do modelo era o centro da bounding box. No cristal de Éter
o pivô é o núcleo, então o modelo afundava 0,975 studs no dais. A função agora mede
`GetBoundingBox()` e translada o modelo pelo delta real, preservando rotação e X/Z.
O ajuste foi validado também em um cristal comum (`Cristal_Z1_7`: fundo 0,9999 vs `GroundY` 1,0000).

## 2. Evidências

- **Gate 1 (Blender):** `assets/models/cristal_eter/validacao_gate1.png` (1280×720, referência humana 1,75 m)
- **Asset:** `assets/models/cristal_eter/cristal_eter.fbx` — 560 triângulos, 2,05 m, pivô na base
- **Preview:** `assets/models/cristal_eter/preview_3d.png`
- **Gate 2 (Studio, playtest):**
  - `assets/screenshots/gate2_eter_santuario.png` (1920×1080) — cristal no santuário, HP 1800, prompt `Extrair Éter`
  - `assets/screenshots/gate2_eter_buff.png` (1920×1080) — badge `ÉTER INSTÁVEL 26s`, dais vazio, +400 ouro
- **Console do servidor/cliente:** sem erros do jogo. Apenas avisos esperados de DataStore
  (place não publicado) e um `ContentId` de asset pré-existente.
- **QA em runtime:**
  - `AetherTeste "eter"` → `HP 1800`, `MaxHP 1800`, `Zona 2`, `RequiredTier 3`, `Posicao (0, 8.15, 300)`
  - `AetherTeste "eterQuebrar"` → `Ouro 400`, `Fragmentos 300`, `BuffSegundos 45`, `CristalNoMapa false`
  - base do modelo em `1.6000` = topo do dais; altura total `7.475`

## 3. Marketing

- `assets/marketing/eter_thumbnail_1920x1080.png` — key art com espaço negativo à esquerda
- `assets/marketing/eter_icon_512.png` — ícone quadrado
- Script: `tools/blender/render_marketing.py` (reaproveita `gerar_cristal_eter.py`, emissão reforçada só no render)

## 4. Pendências

1. **Publish manual** do place (AGENTS §5) — sem ferramenta MCP de publish.
2. Se o cristal quebrar rápido demais em servidor cheio, subir `MaxHP` para 2600.
3. Monitorar `Fragmentos` por sessão para confirmar que 300 a cada 150 s não inflaciona.
