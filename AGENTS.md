# AGENTS.md — Regras Permanentes do `Aether Forge Simulator`

Estas diretrizes são **obrigatórias para todas as sessões** do OpenCode neste repositório. Leia-as antes de escrever qualquer código.

## 1. Padrão dos scripts Luau
- Todo arquivo `.luau` deve começar com `--!strict` na **primeira linha**.
- Comente cada bloco com frases **curtas em português**, explicando o raciocínio (finalidade de aprendizado).
- Prefira `local` explícito, nomes descritivos e funções pequenas com uma única responsabilidade.

## 2. Onde salvar os arquivos
- `src/server/` — lógica autoritativa (mapeada para `ServerScriptService` pelo Rojo).
- `src/client/` — interface, input e efeitos locais (mapeada para `StarterPlayerScripts`).
- `src/shared/` — módulos, constantes e tipos usados por servidor e cliente (mapeada para `ReplicatedStorage`).

Nunca salve scripts soltos na raiz do projeto: isso quebra a sincronização com o Rojo e suja o histórico do Git.

## 3. Fluxo obrigatório ao criar/alterar uma mecânica
1. Delegue ao especialista certo (ver Seção 7): `02-game-designer` para números, `03-scripter-core` para dados/economia, `04-scripter-gameplay` para o loop, `06-builder-ambiente` para o mapa, `07-designer-hud` para a interface.
2. O agente com MCP faz o playtest e lê o **Output**.
3. `08-revisor-qa` roda os gates e imprime `[TESTE OK]`/`[TESTE FALHOU]` e `[HUD OK]`/`[HUD ERRO]`.
4. Corrija **qualquer erro** encontrado antes de finalizar a resposta.
5. Somente então entregue o resumo ao usuário.

**MCP é negado por padrão.** O chat principal não tem acesso a `Roblox_Studio_*` nem `blender_*`; use os agentes com allowlist (05, 06, 07 e 08). Detalhes em `docs/contracts/MCP.md`.

## 4. Fluxo de trabalho e ferramentas
- Antes de reportar, rode `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1`.
- Gates: `selene src/` (0/0), `stylua --check src/` (ok), `luau-lsp analyze` (≤ baseline), `rojo build` (ok).
- Após alterações, revise com `git status` e `git diff` e faça commits pequenos e descritivos.
- Use os comandos personalizados em `.opencode/commands/`: `orquestrar`, `criar`, `salvar` e `py-ferramenta`.
- Scripts auxiliares em Python ficam em `tools/`; gere `requirements.txt` quando usar bibliotecas externas.

## 5. Protocolo de Continuidade Multi-Agente (OBRIGATÓRIO)

**Ao INICIAR qualquer sessão ou tarefa:** leia `PROJECT_STATE.md` (além deste `AGENTS.md`) e execute `git status` e `git log -n 3 --oneline` antes de editar qualquer arquivo. Assim você sabe exatamente o que foi feito por último e qual é a próxima prioridade.

**Ao FINALIZAR qualquer tarefa (antes de responder ao usuário):**
1. Atualize `PROJECT_STATE.md`, movendo itens concluídos da Seção 4 para a Seção 2, registrando o nome do agente, o resumo exato das alterações e os novos próximos passos.
2. Atualize o `DEVLOG.md` se houve mudança funcional ou visual relevante.
3. Rode `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1`.
4. Execute `git add .`, `git commit` com mensagem semântica clara e `git push` se houver `origin`. Deixe a working tree limpa para o próximo agente.
5. **Regra Permanente de Publicação:** Toda vez que concluir qualquer entrega ou sessão de alterações, **antes de encerrar**, execute obrigatoriamente o **Publish do Place no Roblox** com `python tools/publicar_roblox.py` (Open Cloud, Place Management) **antes** do `git push`. Ordem fixa: `git commit` → `python tools/publicar_roblox.py` → `git push`. O script roda `rojo build -o build.rbxl`, publica via `POST /universes/v1/{universe}/places/{place}/versions?versionType=Published` e imprime o `versionNumber`. Sem `.env` configurado ele para com instruções (código 2) e o Publish vira manual (`File → Publish to Roblox`). Se o Publish falhar, registre o erro exato em `PROJECT_STATE.md` e não declare a entrega concluída.

> Publish = `python tools/publicar_roblox.py` (Open Cloud) ou *File → Publish to Roblox* no Studio. Publicar é o último ato da sessão, depois do commit e antes do push: o repositório e o jogo publicado nunca ficam em versões diferentes por esquecimento.

 Pontes para outros agentes: `CLAUDE.md`, `GEMINI.md`, `.agent/rules/continuidade.md`, `.github/copilot-instructions.md` e `.cursorrules` apontam todas para este arquivo e para `PROJECT_STATE.md`.

## 6. Protocolo de Auditoria Visual, Layout & 3D (OBRIGATÓRIO)

- **Idempotência de mapa:** sempre destrua a pasta anterior (`MapaAether` / `AetherForge`) no `Workspace` antes de gerar o cenário novamente, evitando peças e placas duplicadas.
- **Inspeção visual real (WIDESCREEN `16:9` OBRIGATÓRIO, SEM `F11`):** todas as capturas desta e das próximas rodadas são feitas em **proporção widescreen `16:9`** (janela maximizada ou redimensionada para 16:9). **Não é preciso ativar `F11`/tela cheia**; se o operador já estiver em tela cheia, o script apenas detecta e não mexe na janela. Ao alterar HUD, iluminação ou modelos 3D, inicie o Playtest via MCP `Roblox_Studio`, aguarde 2 segundos, execute `powershell -ExecutionPolicy Bypass -File tools/capturar_studio.ps1 -Nome <nome> [-Pasta <subpasta>]` e leia o PNG em `.opencode/screenshots/<subpasta>/<nome>.png` (`tour/` por padrão; `diagnostico/` para os prints de diagnóstico) com a ferramenta `Read`. O script escolhe a **maior** janela do `RobloxStudioBeta` (ignora splash), mede a proporção e, fora de 16:9 (tolerância 3,5%), redimensiona a janela para 16:9, captura e restaura o tamanho anterior; usa `PrintWindow(PW_RENDERFULLCONTENT)` repetindo até a imagem ter variação de cor e grava `<subpasta>/<nome>.png` **e** `latest.png`. Em tela cheia ele não toca na janela; o rodapé informa `fullscreen` ou `widescreen-16x9`. Ele **não** alterna o `F11` por conta própria (o Windows descarta a troca de primeiro plano neste ambiente). Capturas com docks espremendo a viewport não são evidência. Subagentes chamam o **wrapper** `tools/ci/../../docs/handoffs/shot.ps1 -Nome <nome> [-Pasta <subpasta>]` (o caminho direto `tools/capturar_studio.ps1` é negado pela allowlist de subagente; `tools/ci/` é liberado), que repassa ao script real. Para copiar PNGs já existentes, `tools/ci/copiar_prints.ps1 -Destino <pasta> -Mapa "origem=destino;..." [-Lista "a,b"]`. Corrija textos sobrepostos, chão estourado, painéis cortados ou quadrados vazios antes de responder.
- **Enquadramento de câmera:** para fotos de cena, fixe a câmera no cliente com `CameraType = Scriptable` reaplicado a cada 0,03 s por um token em `workspace`; mate o token antes de cada foto e encerre o Play deixando o Studio em **Edit**.
- **Auditoria matemática de colisão do HUD:** via MCP no Playtest, percorra os `GuiObject`s visíveis e leia `AbsolutePosition`/`AbsoluteSize`. Imprima `[HUD OK]` ou `[HUD ERRO]` se algum elemento invadir a PlayerList nativa (`X > ViewportSize.X - 220` e `Y < 160`) ou a faixa da Hotbar (`|centroX - ViewportSize.X/2| < 340` e `Y + Altura > ViewportSize.Y - 90`; paineis no canto inferior direito nao contam, pois a Hotbar e central). TextLabels com fundo transparente nao contam para a PlayerList.
- **Auto-enquadramento de `ViewportFrame`:** todo `ViewportFrame` de Pet/Ovo/Gear deve ter `CurrentCamera` própria; calcule `local cf, size = model:GetBoundingBox()` e posicione a câmera em `CFrame.lookAt(cf.Position + Vector3.new(size.X * 0.45, size.Y * 0.25, size.Magnitude * 1.45), cf.Position)`. Nunca deixe quadros vazios.

## 7. Fábrica de agentes (OpenCode)

```text
01-orquestrador (primary)  delega, integra, documenta e fecha o Git
├── 02-game-designer       docs/gdd, docs/balance
├── 03-scripter-core       src/server/core, src/shared/{config,math,types}, tests
├── 04-scripter-gameplay   src/server/gameplay, src/client/gameplay
├── 05-modelador-blender   assets/models, assets/textures, tools/blender
├── 06-builder-ambiente    src/server/world, src/shared/world, WorldBuilder
├── 07-designer-hud        src/client/ui, Hud, UiTheme, UiIcons
└── 08-revisor-qa          docs/qa (somente leitura de código)
```

- Fronteiras e permissões vivem em `.opencode/agents/*.md`.
- Skills em `.opencode/skills/` (`roblox-luau`, `incremental-balance`, `roblox-ui`, `blender-lowpoly`, `qa-gates`).
- Contratos em `docs/contracts/`; handoffs em `docs/handoffs/`.
