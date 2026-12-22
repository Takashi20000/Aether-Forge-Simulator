# Pipeline Figma → UI Luau / ícones Roblox

Status 22/12/2026: **MCP remoto configurado e autenticado no OpenCode Desktop** (`figma connected`), pendente de OAuth no Claude Code (`Needs authentication`). Nenhum token/PAT foi gravado no repositório.

## 1. Cliente real e estado da autenticação

- **OpenCode (funcionando):** o CLI real do OpenCode Desktop é `C:\Users\w\AppData\Local\Programs\ai.opencode.desktop\resources\opencode-cli.exe` (**`opencode v2.62.7`**).
  - O `opencode.cmd` em `C:\Users\w\AppData\Local\opencode-infinite\bin\` é apenas um stub do launcher (`opencodeinf`) — **não usar** para testar MCP.
  - `opencode-cli.exe mcp list` mostra `figma connected` (junto de `blender`, `context7`, `memory-graph`, `playwright`, `Roblox_Studio`, `sequential-thinking`, `serena`, `sfxmint`). O servidor remoto respondendo autenticado é o **Figma MCP oficial**.
  - Se precisar refazer o login no Desktop: abra o app → `/mcps` → `figma` → **Sign in** (OAuth no navegador). Acesso direto às ferramentas desta sessão OpenCode está liberado (`tools.figma.*`).
- **Claude Code (pendente):** `claude mcp list` mostra `figma Needs authentication`. Para autenticar: `claude` → `/mcp` → `figma` → **Authenticate** (OAuth pelo navegador). Sem login, o Claude não lê arquivos Figma.

Fontes oficiais lidas:
- `https://developers.figma.com/docs/figma-mcp-server/`
- `https://developers.figma.com/docs/figma-mcp-server/remote-server-installation/`

## 2. Servidor e configuração

- **Remoto (recomendado pela Figma):** `https://mcp.figma.com/mcp`, sem app desktop. Autenticação **OAuth pelo navegador** (não exige Personal Access Token).
- **Desktop local (alternativa):** exige app Figma desktop aberto e assento Dev/Full pago. Não usado.

Config já presente:

```json
// ~/.config/opencode/opencode.json (mcp.servers.figma)
"figma": {
  "type": "remote",
  "url": "https://mcp.figma.com/mcp"
}
```

```powershell
# Claude Code (escopo usuário)
claude mcp add --scope user --transport http figma https://mcp.figma.com/mcp
```

- Antes do login, `initialize` retorna `HTTP 401 Unauthorized` com `WWW-Authenticate: Bearer resource_metadata=...` — comportamento esperado.
- Nunca é necessário criar PAT; se um cliente antigo exigir token manual, prefira atualizar o cliente. Qualquer segredo deve vir de variável de ambiente, nunca literal em JSON versionado.
- Smoke test após login: listar ferramentas (`tools/list`) e ler metadados de um arquivo Figma de teste (`get_metadata`, `get_design_context`). Registre a data e o file key usado em `docs/vault/30_UI_e_UX/Pipeline Figma para Luau.md`.

## 3. Tokens do Figma → `src/client/UiTheme.luau`

O design system vive em `UiTheme.luau`; use o Figma como **fonte visual** e transporte valores manualmente ou via leitura MCP, sem sobrescrever a UI aprovada às cegas.

### Cores atuais (`UiTheme.luau`)

| Papel | Hex aprox. | RGB |
|---|---|---|
| Fundo | `#121620` | 18, 22, 32 |
| Cartao | `#1C2230` | 28, 34, 48 |
| CartaoClaro | `#242C3E` | 36, 44, 62 |
| Borda | `#465878` | 70, 88, 120 |
| Dourado | `#FFCD5A` | 255, 205, 90 |
| Ciano | `#64E1FF` | 100, 225, 255 |
| Roxo | `#BE78FF` | 190, 120, 255 |
| Verde | `#6EE696` | 110, 230, 150 |
| Vermelho | `#FF6464` | 255, 100, 100 |
| Texto | `#FFFFFF` | 255, 255, 255 |
| TextoSuave | `#D2DAE6` | 210, 218, 230 |
| TextoEscuro | `#0E121A` | 14, 18, 26 |

Semânticas: `sucesso (46,186,108)`, `acao (52,152,235)`, `aviso (255,196,64)`, `perigo (214,72,86)`, `info (120,180,255)`, `premium (156,96,235)`.

### Raios, espaços e tipografia

- `UiTheme.raio = { pequeno = 6, medio = 10, grande = 16, pilula = 999 }`
- `UiTheme.espaco = { xs = 4, sm = 8, md = 12, lg = 16, xl = 24 }`
- `UiTheme.fonte = { mini = 12, pequena = 14, corpo = 16, titulo = 20, destaque = 28 }` — piso visual de 12 px.
- Fontes: `Titulo = FredokaOne`; `Corpo = Gotham`; `CorpoBold = GothamBold`; `CorpoBlack = GothamBlack`.
- Botões `UiTheme.botao`: padrão 220×48, raio 10, gradiente vertical (topo clareia 26%, base escurece 20%), `UIStroke` externo 2 px `(12,15,22)` a 25% de transparência, hover clareia 14%, desabilitado `(52,58,74)`, texto com contorno `(10,12,18)` a 35%, animação hover `Back/Out 0.18s` escala 1.06 / saída `Quart/Out 0.16s`.
- Painéis `UiTheme.glossy`: gradiente vertical + `UIStroke` 1,5 px a 20% de transparência.

### Como transportar

1. No Figma, nomeie variáveis/estilos com os mesmos papéis (`Fundo`, `Cartao`, `Dourado`, `acao`, `perigo`, `raio/medio`, `fonte/titulo` etc.).
2. Leia os valores via MCP e compare com a tabela acima.
3. Altere `UiTheme.luau` somente para tokens realmente novos/aprovados; rode `tools/ci/verify.ps1` e valide visualmente em prints **16:9** antes de considerar pronto.
4. **Não reescreva** telas já aprovadas na v263 (Lotes 0–4) sem pedido explícito.

## 4. Ícones e sprites em PNG limpo

- Exporte **PNG quadrado com fundo transparente**, sem sombra/brilho chumbado no bitmap, com margem visual consistente. Tamanho recomendado para upload no Roblox: 512×512 (ou 1024×1024 para artes mais ricas), sem texto miúdo.
- Itens de UI (moedas, pacotes, fitas, eventos) devem funcionar em 28–64 px; teste redução antes de exportar.
- O catálogo `src/shared/config/IconsConfig.luau` é **gerado** por `tools/pipeline_icones_gemini.py` e já tem 72 chaves com `rbxassetid://` reais. Não edite à mão sem seguir o pipeline; chaves vazias caem no fallback desenhado em `UiIcons.luau`.
- Fluxo: exportar PNG do Figma → subir no Roblox (Asset Manager ou pipeline de ícones) → registrar o `rbxassetid://` real na chave correspondente → usar em `UiIcons` / `IconeTexto`.
- **Nunca inventar IDs** nem preencher ícones de placeholders `EM BREVE` (ex.: pacotes de `Loja > Moedas`) sem asset real.

## 5. Onde o Figma entra no fluxo

- **Bom para:** telas grandes novas (ex.: `Loja > Moedas` com Developer Products reais, passe de temporada, central de eventos), exploração de layout, sistemas de ícones e handoff visual.
- **Não refazer:** telas aprovadas/publicadas na v263 (HUD, Loja, Poções, Diário, Roleta, Rebirth, Santuário, Admin etc.). Use prints da v263 apenas como referência.
- **Fluxo:** protótipo no Figma → leitura via MCP (`get_design_context`/`get_metadata`/`get_screenshot` conforme ferramentas expostas) → implementação em `src/client/ui` + `UiTheme`/`IconsConfig` → auditoria visual 16:9 e matemática de safe zones (`tools/qa/auditar_hud.luau`) → `tools/ci/verify.ps1` + Play sem erros → publicação somente com aprovação.

## 6. Pendências manuais

1. **Claude Code:** autenticar `figma` via `/mcp` → `figma` → `Authenticate` (OpenCode já está conectado).
2. Criar/organizar um arquivo Figma do Aether Forge com os estilos nomeados; opcionalmente compartilhar o link/file key no próximo handoff.
3. Sem login no Claude, o estado correto é: **MCP configurado no Claude — aguardando OAuth do usuário**; no OpenCode: **conectado**.
