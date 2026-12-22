# Pipeline Figma → UI Luau / ícones Roblox

Status desta rodada: **MCP remoto configurado no OpenCode e no Claude Code, aguardando autenticacao OAuth do usuario**. O endpoint oficial respondeu `HTTP 401` com desafio OAuth (`mcp:connect`); nenhum token foi gravado em arquivo, repositorio ou config versionada.

Fontes oficiais lidas:
- `https://developers.figma.com/docs/figma-mcp-server/`
- `https://developers.figma.com/docs/figma-mcp-server/remote-server-installation/`

## 1. Qual servidor usar

- **Remoto (recomendado pela Figma):** `https://mcp.figma.com/mcp`, sem precisar do app desktop. A autenticacao e **OAuth pelo navegador** na primeira conexao (nao exige Personal Access Token).
- **Desktop local (alternativa):** exige o app Figma desktop aberto e assento Dev/Full pago. Nao usado nesta rodada.

### OpenCode (`~/.config/opencode/opencode.json`)

```json
"figma": {
  "type": "remote",
  "url": "https://mcp.figma.com/mcp"
}
```

### Claude Code

```powershell
claude mcp add --scope user --transport http figma https://mcp.figma.com/mcp
```

Depois, autentique pelo navegador:
- No Claude Code: rode `/mcp` e escolha **figma** → **Authenticate**.
- No OpenCode: acione a autenticacao MCP do servidor `figma` quando o cliente solicitar login.

Nao e necessario criar PAT. Se um cliente antigo exigir token manual, prefira atualizar o cliente; qualquer segredo deve vir de variavel de ambiente, nunca literal no JSON versionado.

### Smoke test

- Antes do login: `initialize` em `https://mcp.figma.com/mcp` retorna `401 Unauthorized` com `WWW-Authenticate: Bearer resource_metadata=...` — comportamento esperado.
- Depois do login: listar ferramentas (`tools/list`) e ler metadados de um arquivo Figma (ex.: `get_metadata`/`get_design_context` conforme as ferramentas expostas pelo servidor). Registre aqui a data e o file key usado.

## 2. Tokens do Figma → `src/client/UiTheme.luau`

O design system atual ja vive em `UiTheme.luau`; use o Figma como **fonte visual** e transporte os valores manualmente ou via leitura MCP, sem sobrescrever a UI aprovada as cegas.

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

Semanticas: `sucesso (46,186,108)`, `acao (52,152,235)`, `aviso (255,196,64)`, `perigo (214,72,86)`, `info (120,180,255)`, `premium (156,96,235)`.

### Raios, espacos e tipografia

- `UiTheme.raio = { pequeno = 6, medio = 10, grande = 16, pilula = 999 }`
- `UiTheme.espaco = { xs = 4, sm = 8, md = 12, lg = 16, xl = 24 }`
- `UiTheme.fonte = { mini = 12, pequena = 14, corpo = 16, titulo = 20, destaque = 28 }` — piso de 12 px.
- Fontes: `Titulo = FredokaOne`; `Corpo = Gotham`; `CorpoBold = GothamBold`; `CorpoBlack = GothamBlack`.
- Botoes `UiTheme.botao`: padrao 220×48, raio 10, gradiente vertical (topo clareia 26%, base escurece 20%), `UIStroke` externo 2 px `(12,15,22)` a 25% de transparencia, hover clareia 14%, desabilitado `(52,58,74)`, texto com contorno `(10,12,18)` a 35%, animacao hover `Back/Out 0.18s` escala 1.06 / saida `Quart/Out 0.16s`.
- Paineis `UiTheme.glossy`: gradiente vertical + `UIStroke` 1,5 px a 20% de transparencia.

### Como transportar

1. No Figma, nomeie variaveis/estilos com os mesmos papeis (`Fundo`, `Cartao`, `Dourado`, `acao`, `perigo`, `raio/medio`, `fonte/titulo` etc.).
2. Leia os valores via MCP (ou inspecione manualmente) e compare com a tabela acima.
3. Altere `UiTheme.luau` somente para tokens realmente novos/aprovados; rode `verify.ps1` e valide visualmente (16:9) antes de considerar pronto.
4. Nao reescreva telas ja aprovadas na v263 (Lotes 0–4) sem pedido explicito.

## 3. Icones e sprites em PNG limpo

- Exporte **PNG quadrado com fundo transparente**, sem sombra/brilho chumbado no bitmap, com margem visual consistente. Tamanho recomendado para upload no Roblox: 512×512 (ou 1024×1024 para artes mais ricas), sem texto miudo.
- Itens de UI (moedas, pacotes, fitas, eventos) devem funcionar em 28–64 px; teste reducao antes de exportar.
- O catalogo `src/shared/config/IconsConfig.luau` e **gerado** por `tools/pipeline_icones_gemini.py` e ja tem 72 chaves com `rbxassetid://` reais. Nao edite a mao sem seguir o pipeline; chaves vazias sao fallback desenhado em `UiIcons.luau`.
- Fluxo: exportar PNG do Figma → subir no Roblox (Asset Manager ou pipeline de icones) → registrar o `rbxassetid://` real na chave correspondente → usar em `UiIcons` / `IconeTexto`.
- Novos exemplos previstos: icones de pacotes da tela `Loja > Moedas` (quando os Developer Products reais existirem), fitas de evento e recompensas sazonais.

## 4. Onde o Figma entra no fluxo

- **Bom para:** telas grandes novas (ex.: `Loja > Moedas` com Developer Products reais, passe de temporada, central de eventos), exploracao de layout, sistemas de icones e handoff visual.
- **Nao refazer:** telas ja aprovadas e publicadas na v263 (HUD, Loja, Poderes, Diario, Roleta, Rebirth, Santuario, Admin etc.). Use prints da v263 apenas como referencia.
- **Fluxo sugerido:** prototipo no Figma → leitura via MCP (estrutura/variaveis/assets) → implementacao em `src/client/ui` + `UiTheme` → auditoria visual 16:9 e matematica de safe zones → gate `verify.ps1` + Play sem erros → publicacao somente com aprovacao.

## 5. Pendencias manuais

1. Autenticar o MCP `figma` via OAuth no cliente desejado (`/mcp` no Claude Code ou fluxo MCP do OpenCode).
2. Criar/organizar um arquivo Figma do Aether Forge com os estilos nomeados; opcionalmente compartilhar o link/file key no proximo handoff.
3. Sem login, o estado correto e: **MCP instalado/configurado — aguardando autenticacao do usuario**.
