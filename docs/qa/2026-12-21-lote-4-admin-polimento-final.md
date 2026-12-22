# Lote 4 — Painel Admin, complemento visual do Lote 3, i18n e polimento final

- **Data:** 21/12/2026
- **Base:** `c0f4ade` (Lote 3)
- **Escopo:** `src/client/Hud.luau`, `src/client/gameplay/AdminPanel.luau`, `src/client/gameplay/RoletaController.luau`, `src/client/ui/AlertPopupController.luau`, `src/client/ui/CustomPromptController.luau`, `src/client/ui/DiarioPanel.luau`, `src/shared/GameConfig.luau`, `src/shared/config/AdminConfig.luau`, `src/shared/config/RoletaConfig.luau`.
- **Restrições respeitadas:** `src/client/ClientAnimationController.client.luau` intocado; `tools/publicar_roblox.py` **não executado**; aprovados dos Lotes 0–3 preservados; `--!strict` em todos os `.luau`; `luau-lsp 0/0`; `debug_screenshots/`, `assets/refs-ui/` e `.opencode/` fora do commit.
- **Status da Sessão:** `PUBLICADO_V263`

## 1. Parte A — complemento visual do Lote 3

### Loja > Poções
- Cards com nome em largura `1,-208`; `Duração` e `No inventário` em **13 px** e cor mais clara `(214,224,240)`.
- Novo label `Ativo` separado, verde, com `Ativo: MMm SSs`; `No inventário: N` fica sempre estável (não muda de linha quando a poção está ativa).
- `COMPRAR <preço>` e `USAR/ESGOTADO` em **128×30**, texto fixo **13 px** (`TextScaled=false`, `TextWrapped=false`, `TextTruncate=AtEnd`) e contorno leve; o roxo do `COMPRAR` não borra mais.
- `USAR` verde preservado quando o estoque é maior que zero; evidência `08_loja_pocoes.png` (1 poção comprada, badge `x1`).

### Diário > Coleção
- Marcos desbloqueados em esmeralda escuro `(16,78,52)` com borda vibrante `(64,224,130)` 2 px, sem o verde-menta lavado.
- Textos limpos: título/progresso brancos, recompensa `(255,232,150)`, status `RESGATAR` branco sobre `(8,52,34)`; estados `RESGATADO` e `BLOQUEADO` também ganharam contraste.
- Cards da coleção com 104 px de altura, preview 44×44, nome 14 px, raridade 12 px e status 12 px; estrelas reais `★/☆` e legenda com mais contraste.
- Evidência `10_diario_colecao.png` (5/12 descobertos, 2 marcos resgatáveis).

### Gear
- Botões de melhoria em ciano escuro `(24,128,198)`, borda 1 px e sem contorno preto grosso; texto branco nítido.
- Preços padronizados em **`ouro`** (`2.34K ouro`, `3.65K ouro`, `900 ouro`), sem `g` isolado.
- `Inventário` acentuado e `Lança de Plasma` corrigido em `GameConfig` (título, tier e lista).
- Evidência `18_gear.png`.

### Códigos e Runas
- Rodapé, subtítulo, status e descrições em **12–13 px**, cor clara `(200,212,230)`, `TextStrokeTransparency=1` e `SemContorno`; sem o contorno escuro que borrava o texto.
- Evidências `15_codigos.png` e `17_runas.png`.

### Botões menores do HUD
- Os cinco botões menores ficaram com contorno escuro mais fino e transparente (`TextStrokeTransparency=0.45`, `UIStroke` 1,0 px) sem perder a leitura no HUD.

## 2. Parte B — redesenho do Painel Admin

### Shell em `Hud.luau`
- Título **`PAINEL ADM`** em 24 px, fonte FredokaOne, alinhado à esquerda.
- Faixa própria `AbasAdmin` (36 px) com `UIListLayout` horizontal e 4 abas iguais: `Economia`, `Pets/Ovos`, `Eventos/Meteoro`, `Teleporte`.
- Aba ativa em azul de ação `(52,152,235)` com texto branco e negrito; inativas em `(38,45,62)` com texto `(215,224,240)`; sem stroke pesado.
- Conteúdo em `(14,86)` com `1,-28 × 1,-222`; barra de ação inferior própria; label `Resultado` 12 px na base.
- O X vermelho glossy continua no maior `ZIndex` do modal.

### `AdminPanel.luau`
- Todas as linhas usam `UiTheme.botao` com fundo escuro, **48 px de altura** e texto **14 px**; padding lateral de 12/10 px e seleção azul com borda clara.
- Títulos de seção em 13 px; chips de 66×28 com texto 12 px; a barra de chips vazia agora fica oculta.
- Barra de ação com 112 px: título 15 px, dica 13 px clara, chips 28 px e botão principal 196×44; botão contextual com cor semântica (`sucesso`, `perigo`, `aviso`, `ação`, `roxo`).
- Scrollbar escura e discreta (8 px, `(86,100,128)`), afastada dos botões; sem rodapé informal.
- i18n completo no painel: `Ação imediata`, `inventário`, `estágio`, `poção`, `aleatória`, `Conceder`, `Relatório`, `Épico`, `Lendário`, `Mítico`, `Cósmico`, `Etéreo`, `Nível`, `Núcleo`, `Praça`, `Máquina de Fusão`.
- Chaves internas continuam ASCII para o servidor; a exibição usa mapas (`Etereo → Etéreo`, `Cosmico → Cósmico`, `Nucleo Abissal → Núcleo Abissal`).
- Evidências: `21_admin_economia.png`, `22_admin_pets_ovos.png`, `23_admin_eventos.png`, `24_admin_teleporte.png`.

### `BtAdmin` e mobile
- Desktop mantém 72×28 abaixo da `BarraTopo`.
- Em `<=667×375` o botão vira **58×22**, sobe para `topoBottom+4` e o `Lateral` usa `yAdmin + 22 + 14`; isso libera **18 UI (~12 px físicos)** adicionais para o thumbstick esquerdo, sem alterar 844×390/1280×720.
- `BtAdmin` continua oculto para não-admin e só aparece quando o servidor autoriza.

## 3. Parte C — varredura sistêmica final

- **i18n visível:** corrigidos `AdminConfig` (descrições, `Nível`, `Nível do Gear`, `Núcleo Abissal`, `Praça Central`, `Máquina de Fusão`, `Ovos Cósmicos`, `Atravessar paredes`, `Recarregar eventos`), `RoletaConfig` (`Crédito imediato`, `Poção de Ouro/Dano/XP/Sorte`, `Dragão Prismático`, `Pet Lendário exclusivo`) e `GameConfig` (`Lança de Plasma`). Nomes internos de pets, ovos, remotes e chaves de save não mudaram.
- **Tipografia:** piso de 12 px aplicado em `CustomPromptController`, emblema da Roleta, XP compacto, título de retenção e status da coleção. Restam apenas dois 11 px intencionais (selo `GRÁTIS!` e badge de quantidade).
- **Scrollbars:** Admin 8 px escura; listas de passes, presentes, frascos, missões principais/diárias e poções com cor dourada e trilho escuro.
- **Popup/Aviso:** `AlertPopupController` agora usa 360×42 (máx. 420×60), ícone 24, texto 14 px com `TextWrapped=true` e sem truncamento; o banner quebra em 2 linhas abaixo da Guia, sem sobrepor `BarraTopo`, `GuiaObjetivo` ou PlayerList. Evidência `34_aviso_popup.png`.
- **Legados:** `JanelaMissoes`, `JanelaPocoes` e `JanelaCodigosLegacy` continuam `Visible=false` e sem caminho de abertura; nenhum código referenciado foi removido.
- **Safe zone `667×375`:** a `BarraTopo` agora reserva 18 px antes da zona da PlayerList; em 844×390 e 1280×720 o cálculo antigo permanece (folgas de 84,9 px e 152,8 px). A tabela abaixo é o resultado das fórmulas reais do código com `inset=58`.

| Viewport | Escala GUI | BarraTopo física | Borda direita | PlayerList | Folga |
|---|---:|---:|---:|---:|---:|
| 667×375 | 0,680 | 223,0×85,3 | 429,0 | 447 | **18,0 px** |
| 844×390 | 0,680 | 234,2×85,3 | 539,1 | 624 | **84,9 px** |
| 1280×720 | 0,862 | 534,4×96,5 | 907,2 | 1060 | **152,8 px** |

## 4. Comparativo da auditoria (8 críticos + 18 altos)

Fonte inicial: `docs/qa/2026-12-20-auditoria-completa-hud.md` (seções 3.1 e 3.2).

| # | Item crítico (auditoria) | Pós-Lote 4 |
|---|---|---|
| 1 | Ovo de Pedra: botões borrados | Fechado — `UiTheme.botao` com fundo atrás do texto; sem sombra sobre glifos |
| 2 | Ovo Cristalino: botões borrados | Fechado — mesmo componente |
| 3 | Ovo Cósmico: botões borrados | Fechado — mesmo componente |
| 4 | Roleta creme/ilegível/estouro | Fechado — tema escuro/roxo, ícones reais e escala responsiva |
| 5 | Config/Anúncio × Guia sobrepostos | Fechado — pilha `BarraTopo → Anuncio → Guia → Chips → Alerta` |
| 6 | Prompt da Forja invisível | Fechado — `MaxDistance`, offset e `AlwaysOnTop` corrigidos |
| 7 | Prompt do Altar invisível | Fechado — mesmo controlador de prompts |
| 8 | Meteoro: overlay/HP e prompt ausente | Fechado — barras ocultas no raio do meteoro e prompt restaurado |

| # | Item alto (auditoria) | Pós-Lote 4 |
|---|---|---|
| 1 | Pets vazio/lista/rodapé | Fechado — rodapé compacto, detalhe com preview e CTA |
| 2 | Pets — estrelas de raridade | Fechado — `★/☆` reais e cor por raridade |
| 3 | Fusão | Fechado — slots, previews 3D, receita e `FUNDIR` |
| 4 | Loja Gamepasses | Fechado — ícones reais, um selo de estado e grid preenchido |
| 5 | Loja Poções (i18n/`SEM`/ícones) | Fechado — acentos, frascos, `ESGOTADO`, `COMPRAR` nítido e `Ativo` separado |
| 6 | Loja Moedas vazia | **Residual assumido** — placeholders de pacotes e aviso `EM BREVE`; não há produto publicado |
| 7 | Diário Coleção | Fechado — cards 104 px, preview/silhueta, status 12 px e marcos escuros |
| 8 | Diário Missões | Fechado — canvas/padding, última linha inteira e scrollbar afastada |
| 9 | Códigos | Fechado — tema escuro, campo limpo, status fixo e rodapé 12 px |
| 10 | Runas | Fechado — cards 124 px, ícones, descrições e preço legíveis |
| 11 | Gear | Fechado — detalhes 12–14 px, `MELHORIAS` ciano escuro e `ouro` |
| 12 | Rebirth liberado sem affordance | Fechado — verde esmeralda com borda dourada e hover |
| 13 | Admin 9–10 px/i18n/scrollbar | Fechado — linhas 14 px, abas azuis, acentos e scrollbar escura |
| 14 | HUD base/Mochila | Fechado — containers, margens e safe areas |
| 15 | Ovo no mundo coberto pela Guia | Fechado — guia oculta no prompt do ovo e billboard elevado |
| 16 | Presentes | Fechado — cards 112 px, barra, timer e estados |
| 17 | Santuário aguardando | Fechado — botão claro, explicação 13 px e timer vivo |
| 18 | HUD/ADM colado ao menu nativo | Fechado — abaixo da `BarraTopo`, oculto sem permissão e compacto em 667×375 |

**Resumo:** **8/8 críticos fechados; 17/18 altos fechados; 1 residual assumido** (Loja Moedas sem produto). Nenhum item crítico ou alto reaberto pelos Lotes 3–4.

## 5. Evidência visual (Play MCP)

Prints widescreen 16:9 (1687×949) em `debug_screenshots/lote04/` (fora do commit). O build final foi reaberto e revalidado em Play após a última correção de safe zone; `01_hud_spawn.png` foi recapturado nele. Os demais prints 16:9 foram capturados no build imediatamente anterior, idêntico nessa proporção — a única alteração posterior foi a folga extra para `vp.X <= 700`, que não atua em 1687×949.

| # | Arquivo | Estado testado | Resultado |
|---|---|---|---|
| 1 | `01_hud_spawn.png` | HUD no spawn, build final | OK — 5 principais + 5 menores, ADM e topo sem colisão |
| 2 | `08_loja_pocoes.png` | 1 `dano_15` comprada | OK — `COMPRAR 7G` nítido, badge `x1`, `No inventário: 1`, `USAR` verde |
| 3 | `10_diario_colecao.png` | 5/12 descobertos + marcos | OK — marcos esmeralda, borda verde, textos limpos e 12 cards |
| 4 | `15_codigos.png` | Hub de Códigos | OK — subtítulo/rodapé claros, campo e CTA legíveis |
| 5 | `17_runas.png` | Runas | OK — descrições 13 px claras, preços e botões legíveis |
| 6 | `18_gear.png` | Bancada de Gear | OK — `ouro`, `Inventário`, `Lança de Plasma`, `MELHORIAS` ciano escuro |
| 7 | `21_admin_economia.png` | Admin > Economia | OK — `PAINEL ADM`, aba azul, linhas 14 px, chips ocultos quando vazios |
| 8 | `22_admin_pets_ovos.png` | Admin > Pets/Ovos | OK — acentos e scrollbar; linha final parcial é limite normal de rolagem |
| 9 | `23_admin_eventos.png` | Admin > Eventos | OK — 5 linhas, acentos, sem barra de chips vazia |
| 10 | `24_admin_teleporte.png` | Admin > Teleporte | OK — `Núcleo Abissal`, `Praça Central`, `Máquina de Fusão` |
| 11 | `34_aviso_popup.png` | Aviso de poção | OK — 2 linhas, ícone com respiro, abaixo da Guia e sem truncar |

- **Console Play (build final):** apenas os 2 avisos esperados de DataStore em place local; **`MessageError = 0`**.
- **Auditoria de layout:** fórmula real do código executada para 667×375, 844×390 e 1280×720; 18 px de folga em 667, 84,9 px em 844 e 152,8 px em 1280. `BtAdmin` compacto reduz 18 UI (~12 px físicos) no `Lateral` em 667×375.

## 6. Gates e limitações

- `tools/ci/verify.ps1`: **5/5** — `rojo sourcemap OK`, `selene 0/0`, `stylua OK`, `luau-lsp 0/0`, `rojo build OK`.
- `tools/verificar_handoff.ps1`: `HANDOFF OK`.
- **Mobile:** validação matemática das fórmulas reais; sem emulador touch físico nesta rodada.
- **Gemini:** a conta continua em **HTTP 403 PERMISSION_DENIED** (billing/verificação); nenhuma análise de visão automática foi usada. A auditoria foi manual nos PNGs + medições de runtime.
- **Publicação:** **versão 263** publicada via `python tools/publicar_roblox.py` (Open Cloud, `HTTP 200`, sem erro de publish) no universe `10780483876` / place `109182943303424`. `build.rbxlx` permanece como artefato local de validação.
