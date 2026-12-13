# 2026-12-13 — Pipeline de ícones 2D (Gemini → Open Cloud)

## Prompt (resumo fiel)

> "Atue como Engenheiro de Ferramentas, Automação e Pipeline de Assets sob `KIT_ROBLOX.md` e crie
> uma pipeline totalmente automatizada: (1) enviar os prompts de ícones em fila no
> `gemini.google.com` e baixar cada imagem; (2) detectar o download, remover o fundo branco
> preservando transparência, redimensionar para a resolução exata e salvar em `assets/icons/`;
> (3) enviar os PNGs para a Open Cloud Assets API com chave em `.env` (gitignored), capturar o
> `assetId` e gerar `IconsConfig.luau` com os `rbxassetid://` reais."

## Componentes entregues

| Componente | Arquivo |
|---|---|
| Segredos e `.gitignore` | `.env.example`, `.gitignore` |
| Manifesto de 72 chaves / 54 artes | `tools/manifesto_icones.json` |
| Fila no navegador | `tools/gemini_auto_fila.js` |
| Vigia + upload + gerador de config | `tools/pipeline_icones_gemini.py` |
| Mapa `chave → assetId` | `tools/ids_roblox_icones.json` |
| Código do jogo | `src/shared/config/IconsConfig.luau`, `src/client/UiIcons.luau` |

## Decisões técnicas

- **Aliases no manifesto:** 18 chaves reaproveitam a arte de outra (`FatiaOuro → Ouro`,
  `BtnCodigos → PlacaCodigos`, `PlacaSantoario → CristalEter`…), então só 54 imagens são geradas.
  O campo `"gerar": false` marca isso; o JS e o CLI filtram por posição na fila (1..54).
- **Nome do download controlado:** o JS salva com o nome oficial do manifesto (`01_Ouro.png`)
  via `data:`/`fetch`/`canvas`, e só usa o botão nativo do Gemini como último recurso. Assim o
  vigia Python casa arquivo ↔ ícone sem adivinhar.
- **Flood fill das bordas, não "branco global":** apagar todo branco destruiria reflexos e olhos.
  A inundação só alcança o branco conectado às quatro bordas; uma passada de *feather* suaviza o
  contorno anti-aliased.
- **Fallback obrigatório na UI:** `IconsConfig` nasce com todas as chaves vazias, e
  `UiIcons.luau` mantém o desenho em `Frame` quando `url(chave) == ""` — a HUD nunca fica com
  quadrados vazios antes do primeiro upload.
- **Sem chave, sem rede:** `enviar_asset` devolve `""` quando o `.env` está ausente; o PNG fica
  em `assets/icons/` para o Bulk Import manual do Studio.

## Evidências

- 72 chaves, 54 artes, 54 nomes de arquivo únicos (`01_Ouro.png` … `72_PlacaCodigos.png`).
- Flood fill: canto `(0,0,0,0)` e 1.610 pixels brancos opacos internos preservados.
- Vigia E2E: PNG em pasta temporária → `assets/icons/02_Gemas.png` `512x512` `RGBA`.
- `IconsConfig` com `{"Ouro": "987654321"}` gerou `["Ouro"] = "rbxassetid://987654321"`.
- `verify.ps1` 5/5 e `node --check` no JS.
