# Lote 3 - Menus secundários, Santuário, Rebirth, safe zones/mobile + polimentos do Lote 2

- **Data:** 21/12/2026
- **Base:** `d092da9` (Lote 2)
- **Escopo:** `src/client/Hud.luau`, `src/client/UiTheme.luau`, `src/client/ui/DiarioPanel.luau`, `src/client/ui/SantuarioEterPanel.luau`, `src/client/ui/IconeTexto.luau`, `src/client/gameplay/RoletaController.luau`.
- **Restrições respeitadas:** `src/client/ClientAnimationController.client.luau` intocado; `tools/publicar_roblox.py` **não executado**; aprovados dos Lotes 0–2 preservados; `--!strict` em todos os `.luau`; `luau-lsp 0/0`; `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit.
- **Status da Sessão:** `AUDITADO_E_PUSHED`

## 1. Parte A - polimentos do Lote 2

### HUD principal
- Cinco botões principais mantidos (`Pets`, `Loja`, `Diário`, `Poções`, `Roleta da Sorte`); cinco botões menores (`Presentes`, `Códigos`, `Tempo`, `Config`, `Runas`) padronizados em 13 px, branco puro, um contorno escuro e padding lateral de 4 px, sem truncamento.
- `Roleta da Sorte`: título alinhado à esquerda (`x=12`, largura `1,-80`, máximo 16 px) e selo `GRÁTIS!` no canto superior direito (`AnchorPoint (1,0)`, `(1,-6,0,3)`, altura 17, 11 px, padding 5 px), sem espremer o título.

### Loja
- Abas inativas: texto `(215,224,240)` sem stroke pesado (borda 1,2 px, transparência 0,35); aba ativa permanece dourada com texto escuro.
- **Poções:** botões `COMPRAR` e `USAR/ESGOTADO` empilhados à direita (108×28, `y=10` e `y=48`); textos do card com largura `1,-200`. Poção `dano_15` comprada no Play mostrou badge `x1`, `USAR` verde e `COMPRAR` separado.
- **Gamepasses:** título com largura total (`1,-84`, fonte automática 12–16 px); selo na segunda linha à direita (`96×18`); descrição 13 px em até 48 px de altura; status 112×24, 14 px, alto contraste `(255,226,138)` sobre `(58,46,22)`; `COMPRAR` 140×34, 15 px (mínimo 11); `Ver todos os passes` 300×38, 15 px; grade com 60 px reservados.

### Roleta (`RoletaController.luau`)
- `META` corrigido para as chaves reais de `IconsConfig`: `pocao_xp.Chave = "XP"`, `pocao_sorte.Chave = "FichaGiro"`, `pet_lendario.Chave = "FatiaPet"` e rótulo `Dragão Prismático`.
- Fatia do Dragão (roxa) destacada: fundo `(86,58,168)` opaco, aro dourado `(255,224,130)` 2,5 px, ícone ampliado (0,9) e claro; demais fatias mantêm o padrão.

### Pets, Fusão e Diário
- **Pets:** miniaturas reais via `ViewportFrame` + `WorldModel` + `ModelFactory.petVisual(nomePet)`, com câmera própria calculada pelo `GetBoundingBox` (FOV 30, distância `maior × 1,9`); fallback para o ícone/inicial quando o modelo falta. Painel de detalhe com `ViewportFrame` 232×190, nome/raridade/multiplicador/status legíveis e botão `ABRIR FUSÃO`; nome exibido por `UiTheme.nomePet` (`Dragão Prismático`, `Fênix de Quartzo`, `Titã Ancestral`).
- **Estrelas de raridade:** `IconeTexto.aplicarEm` respeita o atributo `SemIconeTexto`; o label `Raridade` dos cards e do detalhe não recebe mais o ícone `Confete` sobre a palavra.
- **Fusão:** janela 420×430; linhas de 70 px com preview 3D real (`ViewportFrame`, `Economy.SepararChave`, câmera por bbox), nome 15 px, receita 12 px, multiplicador 13 px e botão `FUNDIR` 86×36. Rodapé e estado vazio reposicionados sem espaços mortos.
- **Diário:** abas inativas com texto `(215,224,240)` e sem stroke pesado; marcos verdes limpos com labels dedicados (`Titulo`, `Progresso`, `Recompensa`, `Status`) e ações `RESGATADO` / `RESGATAR` / `BLOQUEADO`; coleção com `??? Bloqueado` em `(214,222,238)`, `Raridade`/`Status` ≥ 11–12 px legíveis, descobertos coloridos por raridade e miniaturas reais (`criarMiniaturaPet`).

## 2. Parte B - menus secundários, Santuário, Rebirth e mobile

### Códigos (`Hud.luau`)
- Hub `CÓDIGOS` em tema escuro (460×392): fundo `UiTheme.Fundo` com gradiente, sombra, título 28 px, X vermelho glossy via `UiTheme.botao`, campo escuro de alto contraste com texto branco/placeholder claro e CTA `RESGATAR` verde via `UiTheme.botao`.
- Faixa fixa de status dedicada (sem pop-up central sobre os textos); `Hud.codigoOk` mostra a recompensa na própria faixa (`Código resgatado! +X Ouro  +Y Gemas`), limpa o campo, mantém a mola de escala e as partículas; `Hud.codigoErro` usa vermelho claro `(255,128,138)` e restaura a borda do campo.
- Painel de progresso escuro com rótulo, contador `0 / 3` e barra; rodapé 12 px.

### Presentes (`Hud.luau`)
- Janela `PRESENTES` 520×438, cards 300×112 em grade 2×3 com barra de progresso por card (trilho + fill `Barra`), recompensa, cronômetro vivo e botão `UiTheme.botao`.
- Estados distintos: `PRONTO!` → card verde, borda verde vibrante e botão `RESGATAR!` verde; `RESGATADO` → botão verde escuro desabilitado (`Interactable=false`, `Desabilitado=true`); `AGUARDANDO` → botão neutro desabilitado. Rótulo `Libera em` e cronômetro com ≥ 12 px.

### Runas, Gear e Config (`Hud.luau`)
- **Runas:** janela 560×390, tema escuro, cards 124 px com emblema circular e ícones reais (`CristalEter`, `PocaoVelocidade`), nome 17 px, descrição 13 px, botão `Comprar` roxo via `UiTheme.botao` e preço dourado 14 px; labels com `ZIndex=4` acima do card (corrigia texto invisível) e estado `ADQUIRIDA` via `UiTheme.estadoBotao`.
- **Gear:** `BANCADA DE GEAR` 20 px, extrator atual/dano, cinco tiers de 44 px com ícones reais por tier (`GearNormal`, `GearDourado`, `GearEtereo`), detalhe 12 px, selo de estado, botão `EVOLUIR` compacto 260×40 via `UiTheme.botao`, coluna `MELHORIAS` com botões ciano 38 px; estado desabilitado/habilitado via `UiTheme.estadoBotao` no `Hud.atualizar`.
- **Configurações:** janela 420×366, título `CONFIGURAÇÕES`, X glossy, três toggles PT-BR via `UiTheme.botao` (`Som da interface`, `Números de dano`, `Guia no HUD`) com rótulos `Ativado/Desativado` e `Ativados/Desativados`, verde quando ativo e neutro quando desativado; versão e dica 13–14 px.

### Santuário (`src/client/ui/SantuarioEterPanel.luau`)
- Reescrito em tema escuro com janela 0,62×0,52 (mín. 340×400, máx. 640×440), título 20 px, X vermelho glossy via `UiTheme.botao`, explicação 13 px com quebra (parâmetros de `Config.Eter`), cartões de cristal/recompensa/buff (títulos 12 px, valores 16–17 px), rodapé 12 px e botões `IR ATÉ O CRISTAL` / `FECHAR` com padding para o timer.
- API preservada (`montar`, `abrir`, `fechar`, `estaAberto`) e fallback `vincularRaiz()`; status/timer continuam lendo `EterStatus` ao vivo (`MM:SS`), com o loop de 0,25 s ativo enquanto o painel está aberto.

### Rebirth (`Hud.luau`)
- Título `ALTAR DE REBIRTH · R…` 20 px; cartões escuros com barras verde/douradas, trilhos 14 px `(58,68,92)` com contorno `(120,136,168)` visíveis mesmo em 0%, fills 3 px acima; rodapé com padding e `Falta` dentro do cartão; botão `REALIZAR REBIRTH` 280×44 via `UiTheme.botao`, verde esmeralda com borda dourada quando liberado e estado desabilitado legível quando bloqueado; aviso 13 px com margem (`1,-36`).

### Mobile / safe zones e Mochila (`Hud.luau`)
- `BarraMochilaHUD`: altura 22, texto 12 px em `ZIndex=5` e fill `ZIndex=4` acima do fundo (`ZIndex=3`); em mobile muito pequeno largura 240 UI (senão 300 UI), centralizada acima da hotbar.
- `posicionarPilhaTopo` converte `AbsoluteSize.Y` (px físicos) para unidades de GUI dividindo pela `EscalaGlobal`, evitando sobreposição no mobile.
- `aplicarLayoutResponsivo`: margens de `Botoes` calculadas em pixels físicos e convertidas por `escalaGui`; no touch `margemBaixo = 162/escalaGui` (zona de pulo 150 px + 12 px de folga) e `margemDireita = 12/escalaGui`; escala de `Botoes` limitada por largura/altura úteis; `Lateral` deslocada abaixo de `BtAdmin` quando visível (altura admin medida em px físicos convertida por `escalaGui`); `BarraTopo` com largura/escala responsivas e deslocamento para não invadir a PlayerList nativa.
- Prompt touch sem `[E]` mantido em `CustomPromptController` (`MaxDistance=40`, altura 30, `AlwaysOnTop=false`).
- X genérico dos modais em `UiTheme.botao` vermelho 36×36 com `ZIndex=40`/`Fundo=39` após o passe global de ZIndex, impedindo que fique atrás do conteúdo.

## 3. Matriz mobile (revisão matemática, touch simulado)

Fórmulas do código: `EscalaGlobal = clamp(min(vp.X/1366, max(320, vp.Y - inset)/768), 0.68, 1)`, limitada a `0.9` no touch; `inset` topo assumido em 58 px (safe area típica de celular). `Botoes` base 354×176 UI, âncora `(1,1)`, `margemBaixo = 162/escalaGui` no touch. Zona de pulo nativa 150×150 no canto inferior direito; thumbstick 170×170 no canto inferior esquerdo.

| Viewport | EscalaGlobal | BarraTopo física / folga PlayerList | Botoes físico / folga até zona de pulo / topo físico | BarraMochila (offset inferior físico) | Lateral: base → topo thumbstick (com ADM) |
|---|---|---|---|---|---|
| 844×390 | 0,68 | 234×58, centro 422, borda direita 539 / PlayerList em 624 → **folga 85 px** | 241×120, topo 108, base 228 / jump top 240 → **12 px** | 163×15, offset 70,7 px | base 143,6 → thumb 220 → **76 px** (com ADM: 176,3 → **44 px**) |
| 667×375 | 0,68 | 234×58, centro 322 (deslocada), borda direita 439 / PlayerList em 447 → **folga 8 px** | 241×120, topo 93, base 213 / jump top 225 → **12 px** | 163×15, offset 70,7 px | base 143,6 → thumb 205 → **61 px** (com ADM: 176,3 → **29 px**) |
| 1280×720 | 0,862 | 534×96, centro 640, borda direita 907 / PlayerList em 1060 → **folga 153 px** | 275×136, topo 421, base 558 / jump top 570 → **12 px** | 259×19, offset 89,6 px | base 225,8 → thumb 550 → **324 px** (com ADM: 268,9 → **281 px**) |

- **Gap Botoes × topo:** `Botoes` começa em 108 px (844), 93 px (667) e 421 px (1280); a BarraTopo termina em 63 px (844/667) e 103 px (1280), com folgas de 45/30/318 px.
- **Texto `Mult`:** 2 linhas no touch (`x1,00 ouro` / `x1,00 XP`), largura útil 192 UI em `Lateral` 252 UI; sem `TextScaled` e sem truncate no touch.
- **Roleta da Sorte + GRÁTIS!:** botão 234 UI; título em `x=12` com largura 154 UI (limite x=166), selo automático ancorado à direita em x=228 com padding de 5 px; sem sobreposição.
- **ADM × Lateral:** `BtAdmin` 72×28 UI (físico 19 px em 844/667, 24 px em 1280); `Lateral` desce para `yAdmin + hAdmin + 24` UI apenas com ADM visível.

## 4. Evidência visual (Play MCP, `build.rbxlx` final)

Prints widescreen 16:9 (1687×949) em `debug_screenshots/lote03/` (fora do commit). Todos os prints obrigatórios foram capturados no build final e inspecionados manualmente.

| # | Arquivo | Estado testado | Resultado |
|---|---|---|---|
| 1 | `01_hud_spawn.png` | HUD principal no spawn | OK - 5 principais + 5 menores legíveis, `Roleta da Sorte` + `GRÁTIS!` sem colisão, `Mochila 0/200` visível |
| 2 | `03_pets_lista.png` | 4 pets no inventário | OK - miniaturas 3D reais, estrelas sem sobreposição, nomes acentuados, detalhe com Viewport + `ABRIR FUSÃO` |
| 3 | `05_fusao.png` | 2 receitas fundíveis | OK - previews reais nas linhas, receita/multiplicador legíveis, `FUNDIR` e dica no rodapé |
| 4 | `07_loja_gamepasses_comprar.png` | Gamepasses com `COMPRAR` | OK - abas inativas legíveis, 6 cards com preço/descrição/`COMPRAR` e `Ver todos os passes` |
| 5 | `08_loja_pocoes.png` | 10 poções; `dano_15` comprada | OK - `COMPRAR`/`USAR` empilhados, badge `x1`, `USAR` verde |
| 6 | `10_diario_colecao.png` | 4/12 descobertos + marcos | OK - marcos verdes limpos, bloqueados `??? Bloqueado` legíveis, miniaturas reais, aba Missões contrastante |
| 7 | `13_roleta.png` | Modal da Roleta | OK - Dragão Prismático destacado em roxo/dourado, ícones XP/Sorte reais, legenda correta |
| 8 | `14_presentes.png` (cópia de `14b_presentes_resgatado.png`) | RESGATADO, PRONTO!, AGUARDANDO | OK - 3 estados distintos, barras de progresso e timers ≥ 12 px |
| 9 | `15_codigos.png` | Hub de Códigos | OK - tema escuro, campo de alto contraste, `RESGATAR` verde, status fixo, `0 / 3`, rodapé 12 px |
| 10 | `36_codigo_ok.png` | Código válido resgatado | OK - faixa verde `Código resgatado! +500 Ouro`, contador `1 / 3`, sem popup sobre textos |
| 11 | `36b_codigo_erro.png` | Código inválido | OK - mensagem vermelha clara na faixa fixa, sem popup |
| 12 | `16_config.png` | Configurações | OK - 3 toggles PT-BR verdes, versão e dica legíveis |
| 13 | `17_runas.png` | Runas | OK - labels visíveis (ZIndex corrigido), cards 124 px, ícones reais, preços e `Comprar` |
| 14 | `18_gear.png` | Bancada de Gear | OK - 5 tiers com ícones/detalhes 12 px, `EVOLUIR` verde e 4 `MELHORIAS` ciano |
| 15 | `19_rebirth_bloqueado.png` | Nível 1 / Ouro 0 | OK - trilhos visíveis em 0%, `Falta: 9 níveis · 10K de Ouro`, botão disabled legível |
| 16 | `19b_rebirth_liberado.png` | Nível 12 / Ouro 50K | OK - barras cheias verde/douradas, botão verde com borda dourada, aviso dentro da janela |
| 17 | `20_santuario_aguardando.png` | Evento inativo (`Próximo evento em 01:11`) | OK - AGUARDANDO, explicação 13 px, cartões, `IR ATÉ O CRISTAL`/`FECHAR`, timer vivo |
| 18 | `20_santuario_ativo.png` | Evento ativo (HP 1800/1800) | OK - `ATIVO AGORA · Vale Cristalino`, `Colapso em 00:00` (captura no fim do evento; formato MM:SS com padding) |

- **Console Play (reinício limpo):** `MessageError = 0`; apenas avisos esperados de DataStore em place local (`You must publish this place to the web to access DataStore.`).
- **Santuário:** o timer ao vivo foi confirmado pelo loop real do módulo (`Próximo evento em 01:11` → contagem regressiva); a abertura direta por `Hud.alternar` em `execute_luau` usa cópia isolada do módulo e não inicia o loop, por isso a validação usou o fluxo do servidor (`AetherNotify:FireClient(player, "AbrirSantuarioEter", true)`).

## 5. Análise Gemini (`gemini-3.5-flash-lite`)

- **Tentativa:** `python tools/analisar_print.py --imagem debug_screenshots/lote03/17_runas.png --foco "..." --provedor gemini --saida json --modelo gemini-3.5-flash-lite`, com `HTTPS_PROXY`/`HTTP_PROXY`/`ALL_PROXY`/`NO_PROXY` limpos e `PYTHONIOENCODING=utf-8`.
- **Resultado:** HTTP **403 PERMISSION_DENIED** — `Your billing account has a payment or verification issue. Check your billing details at https://aistudio.google.com/billing to restore service.` (`project-unavailable`). Nenhum JSON de visão foi gerado nesta rodada; a cadeia de fallback do script também não obteve resposta.
- **Contingência:** a auditoria visual foi feita por inspeção manual dos PNGs acima + medições de layout no código e no Play. Reexecutar a análise Gemini quando a conta do provedor estiver regularizada.

## 6. Validação técnica e limitações

- `tools/ci/verify.ps1`: **5/5** — `rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`.
- `tools/verificar_handoff.ps1`: `HANDOFF OK`.
- **Mobile:** os valores da seção 3 são cálculo matemático das fórmulas de layout com `TouchEnabled=true` e inset de topo de 58 px; não houve emulação em aparelho físico nesta rodada (sem emulador touch acessível via MCP). A validação visual dos prints foi feita em 1687×949 (16:9).
- **Santuário ativo:** o print `20_santuario_ativo.png` foi capturado quando o evento estava no fim (`Colapso em 00:00`); o formato e o padding estão corretos, e o timer vivo já havia sido comprovado nos prints de espera.
- **Gemini:** indisponível nesta rodada por HTTP 403 de billing do provedor (seção 5).
- **Publicação:** não executada, conforme instrução explícita. `build.rbxlx` é o artefato local de validação.
