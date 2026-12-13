# 2026-12-13 — Auditoria de Ícones 2D

## Prompt (resumo fiel)

> "Atue como Auditor de UI/UX e Assets 2D em modo somente leitura. Elimine 100% dos emojis
> Unicode e 100% dos polígonos improvisados (`Frame`s, círculos, losangos) usados como ícone,
> substituindo por `ImageLabel`/`ImageButton` via `rbxassetid://`. Liste tudo em 5 categorias,
> com chave sugerida para um `IconsConfig.luau`, arquivo/linha e descrição do asset ideal."

## Diagnóstico

- **0** `ImageLabel`/`ImageButton` em todo o projeto — nenhum ícone usa `rbxassetid://`.
- **69** ocorrências de emoji em 8 arquivos.
- `src/client/UiIcons.luau` é 100% `Frame`s (quadrados e losangos com `Rotation = 45/30`) para
  Ouro, Gemas, Fragmentos, XP, Pets, Gear, Rebirth, Missões, Presentes e Loja.
- O disco da roleta usa 40 `Frame`s coloridos + ponteiro losango + textos de porcentagem.

## Catálogo entregue

72 itens em 5 categorias:

1. Moedas, recursos e barra de status (10 itens).
2. Botões do HUD e navegação (14 itens).
3. Roleta da Sorte (12 itens).
4. Poções, ovos, extratores, passes e raridades (13 itens).
5. Emojis residuais em alertas, pop-ups e modais (13 itens) + 10 placas `BillboardGui` sem ícone.

## Encaminhamento

- `UiIcons.luau` deve passar a devolver `ImageLabel` mantendo a assinatura `(pai, x, y)` para não
  quebrar `linhaRecurso` em `Hud.luau`.
- O disco pode virar um único `ImageLabel` 1024×1024 com o aro desenhado; o ponteiro vira asset.
- Emojis dentro de `string.format` exigem `ImageLabel` ao lado do texto — trocar a string não basta.
- `GameServer` só envia strings: anúncios com emoji devem virar texto puro + chave de ícone.

Nenhum arquivo foi alterado nesta auditoria.
