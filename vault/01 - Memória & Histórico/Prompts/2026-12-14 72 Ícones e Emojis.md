# 2026-12-14 — 72 ícones e fim dos emojis

## Prompt (resumo fiel)

> "Feche o último ícone (`01_Ouro.png` / alias `FatiaOuro`) levando o `IconsConfig.luau`
> a 72/72, revise tudo que ficou fora do HUD (roleta, alertas, modais, inventário, fusão,
> bancada, hub de códigos e placas 3D) trocando emoji por `ImageLabel`, valide gates e
> playtest 1920×1080, publique e suba na `main`."

## O que foi feito

### Fechamento dos ícones

`assets/icons/01_Ouro.png` chegou como PNG 2048×2048 com fundo branco. Passou pelo pipeline
(flood-fill das bordas, auto-trim 6%, `LANCZOS`) e virou 512×512 RGBA com alfa real; foi
publicado na Open Cloud como `80976124418206` e o `IconsConfig.luau` ficou **72/72**, com
`Ouro` e `FatiaOuro` apontando para o mesmo asset.

A fila do Gemini respondeu `nenhuma arte pendente: manifesto ja concluido` — 54/54 artes.

### `IconeTexto.luau`

Módulo novo em `src/client/ui/`:

- mapa emoji → chave do `IconsConfig` (maior sequência primeiro, para `⚠️` vencer `⚠`);
- remove o caractere do texto e injeta um `ImageLabel` dentro do próprio rótulo;
- texto que era só emoji: o ícone preenche o espaço (caso dos checks e do cadeado);
- texto com mais conteúdo: ícone à esquerda com `UIPadding` de 34 px;
- rótulo centrado apenas perde o emoji — assim o ícone nunca cobre a primeira letra
  (foi o que acontecia no banner `ROLETA DA SORTE`).

Aplicado no `Hud.luau` (passada final, `DescendantAdded` e uma passada por `atualizar`),
`RoletaController`, `EggHatchController`, `EterController` e `AlertPopupController`.

### Fora do HUD

- `AlertPopupController`: o ícone virou `ImageLabel` e troca de asset por tipo
  (`AlertaAviso`, `AlertaInfo`, `AlertaOk`), inclusive nas transparências.
- `WorldBuilder`: a coroa da ÁREA VIP virou `ImageLabel` (`CoroaVIP`) dentro da placa.
- `GameServer`: mensagens de Éter, meteoro e frenesi perderam o emoji — o servidor só
  manda texto e quem desenha ícone é o cliente.

## Validação

- `verify.ps1` 5/5 (selene 0/0, stylua OK, luau-lsp 0/0, sourcemap, rojo build).
- Playtest via MCP: console sem erros de asset nem de script.
- Evidência: `assets/screenshots/v251_hud_icones.png` (1920×1080).

## Pendências

Nenhuma bloqueante. A fila de ícones está zerada; novos ícones entram por `--apenas` ou
pelo manifesto.
