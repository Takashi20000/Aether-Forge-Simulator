# Handoff — Pipeline de ícones 2D (Gemini → tratamento → Open Cloud → `IconsConfig`)

**Data:** 2026-12-13 · **Agente:** 01-orquestrador · **Branch:** `main`
**Versão do jogo:** inalterada (`2.4.0`) — esta entrega é 100% ferramentaria, sem tocar na economia.

## 1. Objetivo

Automatizar o caminho completo de um ícone 2D: prompt no **Google Gemini** (navegador) →
download → remoção de fundo branco → recorte e redimensionamento → upload na **Roblox Open
Cloud Assets API** → geração do `IconsConfig.luau` com `rbxassetid://` reais.

## 2. Arquivos criados/atualizados

| Arquivo | Tipo | Papel |
|---|---|---|
| `.env.example` | novo | Modelo das variáveis da Open Cloud (`ROBLOX_OPEN_CLOUD_API_KEY`, `ROBLOX_CREATOR_USER_ID`, `ROBLOX_CREATOR_GROUP_ID`, `ROBLOX_ASSET_PRIVACY`) |
| `.gitignore` | alterado | Bloco novo: `.env`, `.env.local`, `.env.*.local` e `tools/.progresso_icones.json` |
| `tools/manifesto_icones.json` | novo | **72 chaves**, 54 artes originais + 18 aliases; campos `id`, `chave`, `arquivo`, `categoria`, `resolucao`, `prompt`, `gerar`, `alias` |
| `tools/gemini_auto_fila.js` | novo (gerado) | Fila no Console do Gemini: escreve prompt, envia, espera a imagem, baixa com o nome oficial |
| `tools/pipeline_icones_gemini.py` | novo | 3 modos: `vigiar`, `upload-pendentes`, `gerar-js` |
| `tools/requirements.txt` | novo | `Pillow>=10.0.0` |
| `tools/ids_roblox_icones.json` | novo | Mapa `chave -> assetId` (começa `{}`) |
| `assets/icons/.gitkeep` | novo | Pasta destino dos PNGs tratados |
| `src/shared/config/IconsConfig.luau` | novo (gerado) | 72 chaves → `"rbxassetid://…"` ou `""`; `url(chave)` e `completo()` |
| `src/client/UiIcons.luau` | reescrito | `ImageLabel` quando há asset; fallback em `Frame` quando a chave está vazia |
| `src/client/Hud.luau` | 1 linha | `linhaRecurso` agora aceita `-> GuiObject` (antes `-> Frame`) |

## 3. Regras do manifesto

- **72 chaves** numeradas `01`…`72`: a primeira é `01_Ouro.png`, a última é `72_PlacaCodigos.png`.
- **54 artes originais** (`"gerar": true`) recebem `arquivo = "<id>_<chave>.png"`.
- **18 aliases** (`"gerar": false`, campo `"alias"`) reaproveitam o PNG e o prompt do alvo:
  `BtnLoja→Loja`, `BtnPresentes→Presentes`, `BtnDiario→Missoes`, `BtnCodigos→PlacaCodigos`,
  `BadgeResgatar→AlertaOk`, `FatiaOuro→Ouro`, `FatiaGemas→Gemas`, `FatiaPocaoOuro→PocaoOuro`,
  `FatiaPocaoDano→PocaoDano`, `PremioFallback→Presentes`, `PlacaAltar→Rebirth`,
  `PlacaForja→GearNormal`, `PlacaBancada→GearNormal`, `PlacaOvos→OvoPedra`,
  `PlacaSantoario→CristalEter`, `PlacaBauVIP→Presentes`, `PlacaFusao→Multiplicador`,
  `CheckVerde→AlertaOk`.
- Todo prompt termina em `plain solid pure white #FFFFFF background, no text, 2D game UI icon`
  e começa com o estilo `Roblox simulator / Pet Simulator 99, thick dark outline`.
- Resoluções usadas: `1024x1024` (só o aro da roleta), `512x512` (ícones principais),
  `256x256` (selos, alertas, ponteiros).

## 4. Como o pipeline funciona

### 4.1 `--modo gerar-js`

Lê o manifesto, filtra as artes originais pela **posição na fila** (`--inicio`/`--fim`, 1..54) e
reescreve `tools/gemini_auto_fila.js` com o array `MANIFESTO` embutido. As constantes `INICIO` e
`FIM` do topo do script JS são as mesmas do CLI.

### 4.2 `--modo vigiar` (padrão)

1. Monitora `~/Downloads` (ou `--pasta`), ignorando arquivos anteriores ao start.
2. Espera o tamanho do arquivo estabilizar (download completo).
3. Casa o nome do arquivo com uma arte do manifesto; se o nome for genérico
   (`Gemini_Generated_Image_*.png`), atribui à **próxima arte pendente** na ordem do manifesto.
4. Remove o fundo: *flood fill* a partir das 4 bordas com tolerância 38 — branco **interno**
   (reflexo, olho) sobrevive porque não é alcançável pelas bordas. Uma passada de *feather*
   suaviza o serrilhado do contorno.
5. Auto-trim (`getbbox`), margem de 6%, tela quadrada e `LANCZOS` para a resolução exata.
6. Salva `assets/icons/<arquivo>.png`.
7. Se houver chave no `.env`, sobe o PNG e consulta a operação até obter o `assetId`.

### 4.3 `--modo upload-pendentes`

Varre `assets/icons/`, envia o que ainda não tem `assetId`, atualiza
`tools/ids_roblox_icones.json` e reescreve o `IconsConfig.luau` a cada ícone concluído.

### 4.4 Open Cloud

- `POST https://apis.roblox.com/assets/v1/assets` com `x-api-key`, multipart:
  `request` (JSON `assetType=Image`, `displayName`, `description`, `creationContext.creator`)
  e `fileContent` (bytes do PNG).
- Resposta: `{"path": "operations/<id>"}`.
- `GET https://apis.roblox.com/assets/v1/operations/<id>` a cada 2,5 s (limite 240 s) até
  `done = true`; o `assetId` sai de `response.assetId`; `error` aborta com mensagem.
- Sem `ROBLOX_OPEN_CLOUD_API_KEY` nada é enviado — o PNG fica pronto para Bulk Import.

## 5. Segurança

- `.env` e `tools/.progresso_icones.json` estão no `.gitignore` (confirmado com
  `git check-ignore -v`).
- Nenhuma chave é escrita em código, log ou JSON versionado. `tools/ids_roblox_icones.json`
  guarda apenas IDs públicos de asset.

## 6. Testes executados

| Teste | Resultado |
|---|---|
| Manifesto | 72 chaves, 54 artes, `01_Ouro.png` … `72_PlacaCodigos.png`, 54 nomes de arquivo únicos |
| Flood fill | canto `(0,0,0,0)`, 1.610 pixels brancos opacos internos preservados |
| Redimensionamento | saída `512x512` `RGBA` a partir de origem 900×700 |
| Vigia E2E | PNG solto em pasta temporária → `[local] 02_Gemas.png (512x512)` → `assets/icons/` |
| IconsConfig | `{"Ouro": "987654321"}` gerou `["Ouro"] = "rbxassetid://987654321"` e `["Gemas"] = ""` |
| Sem chave | `enviar_asset` devolve `""` (não tenta rede) |
| `.env` | parser leu chave e criador (`userId 186553542`) |
| JS | `node --check` OK; 54 entradas; `--inicio 7 --fim 9` produziu `INICIO = 7` / `FIM = 9` |
| Gates | `verify.ps1` 5/5 (selene 0/0, stylua, luau-lsp 0/0, sourcemap, rojo build) |

## 7. Pendências

1. **Gerar as 54 artes** (o Gemini é manual: a fila roda no navegador do operador).
2. **Configurar `.env`** e rodar `--modo upload-pendentes` para publicar os PNGs.
3. **Substituir os ícones restantes** da auditoria (72 itens catalogados) pelos `ImageLabel` do
   `IconsConfig` fora do `UiIcons` (botões, placas, roleta) — hoje só os 5 recursos da barra
   lateral consomem o mapa.
4. **Publish** segue pendente: o MCP desta sessão não expõe tool de publish.
