# Auditoria completa de HUD, menus e prompts — Aether Forge Simulator

- **Data:** 2026-12-20
- **Base:** `730bdc2` (working tree limpo; nenhum arquivo em `src/` alterado)
- **Build auditado:** `build.rbxlx` reconstruído do fonte com `rojo build default.project.json`
- **Ambiente:** Roblox Studio + Play MCP (`Roblox_Studio`), viewport lógico 1485×764; capturas 1687×949 em 16:9 via `tools/capturar_studio.ps1`
- **Escopo:** leitura/diagnóstico. **Nada foi publicado** (`tools/publicar_roblox.py` não foi executado), nenhuma chave/token exposta, `assets/refs-ui/` intocado.
- **Imagens novas:** `debug_screenshots/auditoria_hud/*.png` (39 capturas). JSONs brutos: `debug_screenshots/auditoria_hud/relatorios_json/*.json` (39). Ambas as pastas são ignoradas pelo Git e **não** foram commitadas.
- **Modelo de visão:** `tools/analisar_print.py --saida json --modelo gemini-3.5-flash-lite` (cadeia de fallback do script: `gemini-3.5-flash-lite` → `gemini-flash-lite-latest` → `gemini-3.8-flash`). 39/39 chamadas retornaram exit 0, sem erro de cota (`429`) ou indisponibilidade (`503`). O proxy local do ambiente (`HTTPS_PROXY=127.0.0.1:18120`) foi removido para as chamadas; sem isso a API devolvia `403`.
- **Console:** `MessageError = 0` na sessão limpa; apenas os dois avisos esperados de DataStore em place local (`[DataManager]` e `[AdminService]`).

---

## 1. Inventário completo

Legenda de status: **OK** (funcional e visualmente aceitável), **Polimento** (funciona, mas abaixo do padrão das referências), **Refazer** (estrutura/visual precisam de redesenho), **Bug** (defeito objetivo de legibilidade, oclusão ou estado).

### 1.1 HUD principal e mundo

| # | Tela / estado | Como foi aberto | Capturada | PNG | Modelo | Status |
|---|---|---|---|---|---|---|
| 1 | HUD principal no spawn (desktop) | Play + spawn natural | Sim | `01_hud_spawn.png` | gemini-3.5-flash-lite | Polimento |
| 2 | HUD com extrator equipado sobre cristal | `AetherTeste:InvokeServer("seed",{GearTier=1})` + `PivotTo` + câmera scriptada | Sim | `29_hud_extrator_cristal.png` | gemini-3.5-flash-lite | Polimento |
| 3 | HUD na Forja (prompt `Vender Fragmentos`) | `PivotTo` para `MapaFixo.Estacoes.Forja` | Sim | `31_forja_prompt.png` | gemini-3.5-flash-lite | Bug |
| 4 | HUD no Baú de Códigos + anúncio global | `PivotTo` + `AetherNotify` de anúncio | Sim | `32_bau_prompt.png` | gemini-3.5-flash-lite | Bug |
| 5 | HUD no Altar de Rebirth (prompt `Rebirth`) | `PivotTo` para `MapaFixo.Estacoes.AltarRebirth` | Sim | `33_altar_prompt.png` | gemini-3.5-flash-lite | Bug |
| 6 | HUD no Ovo de Pedra (billboard + prompt) | `PivotTo` + câmera scriptada | Sim | `30_ovo_prompt.png` | gemini-3.5-flash-lite | Bug |
| 7 | HUD no Meteoro Etéreo | `AetherTeste:InvokeServer("meteoro",{Zona=1})` + `PivotTo` | Sim | `35_meteoro.png` | gemini-3.5-flash-lite | Bug |
| 8 | Aviso / popup de bloqueio | `AetherNotify:FireClient(p,"Aviso",...)` | Sim | `34_aviso_popup.png` | gemini-3.5-flash-lite | Polimento |
| 9 | Anúncio global (banner) | `AetherNotify:FireAllClients("Anuncio",...)` | Sim (em 16 e 32) | `16_config.png`, `32_bau_prompt.png` | gemini-3.5-flash-lite | Bug |

### 1.2 Pets

| # | Tela / aba | Como foi aberto | Capturada | PNG | Modelo | Status |
|---|---|---|---|---|---|---|
| 10 | Pets — estado vazio | Clique real em `Botoes.BtPets` | Sim | `02_pets_vazio.png` | gemini-3.5-flash-lite | Refazer |
| 11 | Pets — lista com 3 espécies | `AetherTeste:InvokeServer("seed",{InventarioPets=...})` | Sim | `03_pets_lista.png` | gemini-3.5-flash-lite | Refazer |
| 12 | Pets — `Equipar Melhores` aplicado | Clique real em `JanelaPets.Rodape.Melhores` | Sim | `04_pets_equipados.png` | gemini-3.5-flash-lite | Refazer |
| 13 | Fusão de pets | `AetherNotify:FireClient(p,"AbrirFusao")` | Sim | `05_fusao.png` | gemini-3.5-flash-lite | Refazer |

### 1.3 Loja

| # | Tela / aba | Como foi aberto | Capturada | PNG | Modelo | Status |
|---|---|---|---|---|---|---|
| 14 | Loja — Gamepasses (estado real, todos possuídos) | Clique real em `Botoes.BtLoja` | Sim | `06_loja_gamepasses.png` | gemini-3.5-flash-lite | Polimento |
| 15 | Loja — Gamepasses (estado `COMPRAR`) | `MonetizationEvent:FireClient(p,{Passes={},...})` | Sim | `07_loja_gamepasses_comprar.png` | gemini-3.5-flash-lite | Polimento |
| 16 | Loja — Poções | Clique real na aba `Poções` | Sim | `08_loja_pocoes.png` | gemini-3.5-flash-lite | Polimento |
| 17 | Loja — Moedas | Clique real na aba `Moedas` | Sim | `09_loja_moedas.png` | gemini-3.5-flash-lite | Refazer |
| 18 | Janela de Poções legada (`JanelaPocoes`) | Inalcançável pelo fluxo atual (redireciona para Loja/Poções) | Não | — | — | Legado |

### 1.4 Diário

| # | Tela / aba | Como foi aberto | Capturada | PNG | Modelo | Status |
|---|---|---|---|---|---|---|
| 19 | Diário — Coleção vazia (0/12) | Clique real em `Botoes.BtMissoes` em sessão limpa | Sim | `10a_diario_colecao_vazia.png` | gemini-3.5-flash-lite | Polimento |
| 20 | Diário — Coleção com 3 pets (25%) | Seed de 3 espécies | Sim | `10_diario_colecao.png` | gemini-3.5-flash-lite | Polimento |
| 21 | Diário — Missões (topo) | Clique real em `JanelaDiario.AbaMissoes` | Sim | `11_diario_missoes.png` | gemini-3.5-flash-lite | Polimento |
| 22 | Diário — Missões (rolagem/diárias) | `user_mouse_input` scrollDown | Sim | `12_diario_missoes_diarias.png` | gemini-3.5-flash-lite | Polimento |
| 23 | Janela de Missões legada (`JanelaMissoes`) | Inalcançável pelo fluxo atual | Não | — | — | Legado |

### 1.5 Sistemas e menus secundários

| # | Tela / aba | Como foi aberto | Capturada | PNG | Modelo | Status |
|---|---|---|---|---|---|---|
| 24 | Roleta da Sorte | Clique real em `Botoes.BtRoleta` | Sim | `13_roleta.png` | gemini-3.5-flash-lite | Refazer |
| 25 | Presentes de sessão (Tempo) | Clique real em `Botoes.Legado.BtPresentes` | Sim | `14_presentes.png` | gemini-3.5-flash-lite | Polimento |
| 26 | Códigos (hub) | Clique real em `Botoes.Legado.BtCodigos` | Sim | `15_codigos.png` | gemini-3.5-flash-lite | Refazer |
| 27 | Código resgatado (status no hub) | `AetherNotify:FireClient(p,"CodigoOk",{...})` | Sim | `36_codigo_ok.png` | gemini-3.5-flash-lite | Bug |
| 28 | Configurações | Clique real em `Botoes.Legado.BtConfig` | Sim | `16_config.png` | gemini-3.5-flash-lite | Bug |
| 29 | Runas | Clique real em `Botoes.Legado.BtRunas` | Sim | `17_runas.png` | gemini-3.5-flash-lite | Refazer |
| 30 | Bancada de Gear | `AetherNotify:FireClient(p,"AbrirBancada")` | Sim | `18_gear.png` | gemini-3.5-flash-lite | Refazer |
| 31 | Altar de Rebirth bloqueado | `AetherNotify:FireClient(p,"AbrirRebirth")` | Sim | `19_rebirth_bloqueado.png` | gemini-3.5-flash-lite | Polimento |
| 32 | Altar de Rebirth liberado | Seed `Nivel=10, Ouro=10000` + `AbrirRebirth` | Sim | `19b_rebirth_liberado.png` | gemini-3.5-flash-lite | Bug |
| 33 | Santuário de Éter — aguardando | `AetherNotify:FireClient(p,"AbrirSantuarioEter")` | Sim | `20_santuario_aguardando.png` | gemini-3.5-flash-lite | Polimento |
| 34 | Santuário de Éter — ativo | Evento ativo + `AbrirSantuarioEter` | Sim | `20_santuario_ativo.png` | gemini-3.5-flash-lite | OK |
| 35 | Códigos legado (`JanelaCodigosLegacy`) | Inalcançável pelo fluxo atual | Não | — | — | Legado |
| 36 | Tela "Tempo" separada | Não existe: `BtTempo` abre `Presentes` | Não | — | — | Inexistente |
| 37 | Painel ADM — Economia | Clique real em `BtAdmin` | Sim | `21_admin_economia.png` | gemini-3.5-flash-lite | Polimento |
| 38 | Painel ADM — Pets/Ovos | Clique real em `Aba_pets_ovos` | Sim | `22_admin_pets_ovos.png` | gemini-3.5-flash-lite | Polimento |
| 39 | Painel ADM — Eventos/Meteoro | Clique real em `Aba_eventos` | Sim | `23_admin_eventos.png` | gemini-3.5-flash-lite | OK |
| 40 | Painel ADM — Teleporte | Clique real em `Aba_teleporte` | Sim | `24_admin_teleporte.png` | gemini-3.5-flash-lite | Polimento |

### 1.6 Ovos

| # | Tela / estado | Como foi aberto | Capturada | PNG | Modelo | Status |
|---|---|---|---|---|---|---|
| 41 | Ovo de Pedra — modal | `ReplicatedStorage.EggHatchQA:Invoke("abrir","Pedra")` | Sim | `25_ovo_pedra.png` | gemini-3.5-flash-lite | Bug |
| 42 | Ovo Cristalino — modal | `EggHatchQA:Invoke("abrir","Cristalino")` | Sim | `26_ovo_cristalino.png` | gemini-3.5-flash-lite | Bug |
| 43 | Ovo Cósmico — modal | `EggHatchQA:Invoke("abrir","Cosmico")` | Sim | `27_ovo_cosmico.png` | gemini-3.5-flash-lite | Bug |
| 44 | Resultado de abertura | `EggHatchQA:Invoke("animar",1)` | Sim | `28_ovo_resultado.png` | gemini-3.5-flash-lite | Polimento |
| 45 | Palco/abertura animada (estado intermediário) | `EggHatchQA:Invoke("animar",3)` | Não (só o resultado final) | — | — | Não capturado |

### 1.7 Prompts, notificações e estados não capturados

| # | Estado | Situação |
|---|---|---|
| 46 | Prompt `[E] Extrair Fragmentos` | Capturado em `29_hud_extrator_cristal.png` — OK |
| 47 | Prompt `[E] Abrir Ovo` | Capturado em `30_ovo_prompt.png` — OK, mas Guia cobre o topo do billboard |
| 48 | Prompt `[E] Vender Fragmentos` (Forja) | `AetherPrompt.Enabled = true` (188×36), **invisível na captura** — `31_forja_prompt.png` |
| 49 | Prompt `[E] Abrir Códigos` (Baú) | Capturado em `32_bau_prompt.png` — visível, mas o banner de anúncio está truncado/sobreposto |
| 50 | Prompt `[E] Rebirth` (Altar) | `AetherPrompt.Enabled = true` (104×36), **invisível na captura** — `33_altar_prompt.png` |
| 51 | Prompt `Minerar Meteoro` | Não apareceu na captura `35_meteoro.png` |
| 52 | Notificação `Nível` (subiu de nível) | Não capturada (usa o mesmo `AlertaPopup` do aviso) |
| 53 | `CodigoErro` (inválido/usado) | Não capturado (mesma superfície do status do hub) |
| 54 | `RoletaResultado` / `RoletaErro` | Não capturados (dependem de giro autoritativo) |
| 55 | `Combo` | Não capturado (usa `Hud.anunciar`) |
| 56 | Popup de prêmio de código (`mostrarPremio`) | Não apareceu no print 36 (tempo de exibição curto) |

**Resumo do inventário:** 39 capturas novas cobrindo 40 estados/telas distintos; 6 telas/estados existentes no código não são alcançáveis pelo fluxo atual (legado/inexistente); 5 estados dinâmicos (resultado de roleta, erro de código, nível, combo, palco de ovo) ficaram sem captura por dependerem de temporização ou sorteio.

---

## 2. Referências em `assets/refs-ui/`

Nenhum arquivo foi alterado ou commitado. Padrões extraídos:

| Arquivo | Conteúdo | Padrões que servem de alvo |
|---|---|---|
| `ui_01_HUDPrincipal.png` | HUD no mapa | Pílulas de recursos glossy com ícones 3D (ouro/gemas/multiplicador/rebirth), texto branco bold com contorno escuro limpo; botões grandes com ícone e cor vibrante (Pets laranja, Loja vermelho, Diário azul, Poções roxo); badges vermelhos; mochila com barra verde; botão da Roleta com badge `!`. |
| `ui_02_Loja.png` | Modal Loja | Moldura dourada grossa, ribbon azul "LOJA" com coroa, X vermelho glossy 3D, abas coloridas com ícone, 6 cards em gradiente com ícone grande, nome branco contornado e botão verde `R$`; sem área vazia. |
| `ui_03_MenuPets.png` | Modal Pets | Fundo azul com cantos dourados, ribbon "PETS", X vermelho, abas de filtro (Todos/Lendários/Raros/Equipados), grade 4 colunas com preview do pet, badge de quantidade e check verde; painel de destaque com preview 3D grande, nome grande, 5 estrelas douradas, chips e botões `EQUIPAR MELHORES`/`FUSÃO`. |
| `ui_04_DiarioIndex.png` | Diário | Ribbon "DIÁRIO", barra `24/36 Descobertos` + baú 3D, grade de cards com previews coloridos e silhuetas `?` com cadeado nos bloqueados, checks verdes; textura e hierarquia fortes. |
| `ui_05_Pocoes.png` | Poções | Ribbon "POÇÕES", cabeçalho `Inventário de Poções 48/100`, filtros (Todas/Sorte/Dano/Ouro/XP), cards coloridos por tipo com frasco 3D, badge de quantidade, barra de duração e botões `COMPRAR`/`USAR`; modal preenchido. |
| `ui_06_RoletaSorte.png` | Roleta | Modal roxo, ribbon "ROLETA DA SORTE", roda física dourada com 8 fatias coloridas e ícones, ponteiro, botão verde glossy `GIRAR GRÁTIS`, cartas de raridade nos cantos; tema coerente. |

**Síntese do alvo:** moldura escura com contorno grosso, ribbon de título, X vermelho glossy, tipografia branca bold com **um** contorno escuro limpo, botões vibrantes com gradiente/brilho e ícone, cards com preview 3D/ícone e raridade, barras de progresso, badges, estados bloqueados com silhueta/cadeado e aproveitamento total do modal.

---

## 3. Problemas por severidade

### 3.1 Críticos (8)

| Tela | Arquivo/linha aprox. | Problema | Desvio das referências | Correção sugerida |
|---|---|---|---|---|
| Ovo de Pedra (25) | `src/client/UiTheme.luau:19-34`; `src/client/gameplay/EggHatchController.luau:123-140,325-348` | Botões `Abrir 1x — 100 ouro` e `🔒 Ovo Triplo & Auto` borrados/ilegíveis. **Propriedade exata:** `UiTheme.glossy` cria um `Frame` preto `BackgroundTransparency=0.5`, `Size=(1,0,1,0)`, `Position=(0,4,0,4)` como filho **do próprio TextButton**, desenhado por cima do texto; soma-se `TextColor3=(14,18,26)` escuro sobre fundo inativo `(58,68,60)`/`(66,58,78)` e `UIStroke` 2.5 colorido com `ApplyStrokeMode=Contextual` (contorna os glifos). | Botões das refs têm texto branco com contorno escuro e brilho **atrás**, nunca uma sombra sobre o texto. | Mover a sombra para um Frame irmão atrás do botão (`ZIndex` menor) ou usar `UIStroke`/`UIGradient` sem filho sobreposto; recalcular `TextColor3` ao entrar em estado inativo; texto branco com contorno escuro. |
| Ovo Cristalino (26) | idem | Mesmo defeito nos botões (`Abrir 1x — 1K ouro`, `3x`/`Auto`). | idem | idem |
| Ovo Cósmico (27) | idem | Mesmo defeito (`Abrir 1x — 10K ouro`, `3x`/`Auto`). | idem | idem |
| Roleta da Sorte (13) | `src/client/gameplay/RoletaController.luau:330-334,49-52,154-188,476-478` | Painel creme `(248,245,236)` fora do tema escuro; título com contorno duplo/sujo; rótulos das fatias girados 90°, sobrepostos e ilegíveis; emojis viram `??`; botões ciano com texto preto grosso; painel estoura a base em 764 px. | Modal deveria ser escuro/roxo com ribbon, roda legível e botão verde glossy. | Redesenhar o modal no tema escuro, rótulos horizontais ou com ícones, substituir emojis por `UiIcons`, reduzir altura/`UIScale` responsivo e revisar contraste dos botões. |
| Config / anúncio global (16) e Baú (32) | `src/client/Hud.luau:2077-2090,4296,5108-5136` | Banner `Anuncio` (Y 96..132) e `GuiaObjetivo` (Y 114..142) se sobrepõem em 18 px por design; o anúncio `METEORO A CAMINHO! Saia da área de...` aparece truncado/coberto. | Referências não empilham banners; cada faixa tem zona própria. | Definir uma pilha vertical única (BarraTopo → Anuncio → Guia → Alerta) com offsets calculados e `TextWrapped`/`TextTruncate` corretos. |
| Forja (31) | `src/client/ui/CustomPromptController.luau:53-100`; `Hud.luau:1871,4296` | `AetherPrompt` está `Enabled=true` (188×36, `Vender Fragmentos`) mas **não aparece** no print; suspeita de oclusão pela `BarraTopo`/`GuiaObjetivo` (billboard world-space atrás de UI em screen-space) ou posição alta no modelo. | Prompt deve flutuar acima da estação, sempre legível. | Testar `AlwaysOnTop` + `DisplayOrder`/`ZIndexBehavior`, reposicionar o adornee e limitar a altura do balão à área livre da tela. |
| Altar de Rebirth (33) | idem | Prompt `Rebirth` `Enabled=true` (104×36) **invisível** na captura; câmera dentro do arco. | idem | idem |
| Meteoro (35) | `src/server/GameServer.luau` (billboard do meteoro); `Hud.luau` (overlay do cristal) | Overlay `Cristal Z3 16 · Épico / HP 4830/4830` sobrepõe o billboard `METEORO ETÉREO 3000/3000`; prompt `Minerar Meteoro` não apareceu. | UI de evento deve ter prioridade e não colidir com billboard. | Unificar o card de evento no HUD (uma única superfície), esconder/realocar o overlay do cristal e garantir o prompt do meteoro. |

### 3.2 Altos (18)

| Tela | Arquivo/linha aprox. | Problema | Desvio das referências | Correção sugerida |
|---|---|---|---|---|
| Pets vazio/lista/equipados (02/03/04) | `Hud.luau:783-960,2408-2532` | Rodapé com 3 botões gigantes vaza a margem do modal e sobrepõe o HUD atrás; título pequeno; detalhe quase vazio; dica minúscula. | Rodapé de botões compactos e coloridos, painel de detalhe rico. | Reduzir/ancorar o rodapé dentro do modal, aumentar tipografia e preencher o detalhe. |
| Pets — raridade (03/04) | `Hud.luau:639-642` | Estrelas renderizadas como `*----` em vez de 5 estrelas. | 5 estrelas douradas. | Trocar por `UiIcons`/`★` com cor por raridade. |
| Fusão (05) | `Hud.luau:2593+` | Receita textual `◆ 3x Normal >> 1x Dourado · x1.35 >> x2.23 · x6`, lista vazia, sem ilustração. | Tela visual com slots, previews e botão. | Redesenhar com slots de pets, setas, preview do resultado e CTA. |
| Loja Gamepasses (06/07) | `Hud.luau:2949-3068` | Selos `POSSUI` + `ATIVO` duplicados por card; ícones são siglas de 3 letras (`VEL`,`BAG`,`IMA`,`FOR`,`XP2`,`25`); área vazia inferior. | Cards com ícone grande, gradiente e botão. | Um único selo de estado, ícones reais e grid que preencha o modal. |
| Loja Poções (08) | `Hud.luau:3158-3175` | `No inventario` sem acento; botão `SEM` (inglês/abreviação); sem frascos/ícones; lista densa. | Cards com frasco 3D, filtros e barras. | Corrigir i18n, usar ícones de frasco e separar por tipo. |
| Loja Moedas (09) | `Hud.luau` (aba Moedas) | 90% do modal vazio com uma linha `Pacotes de moedas em breve...`. | Grid de pacotes com ícones. | Criar placeholders visuais ou esconder a aba até existir produto. |
| Diário Coleção (10/10a) | `DiarioPanel.luau:449-501` | Cards sem preview do pet; `Abra ovos para revelar` cortado na base dos cards; marcos comprimidos; barra sem preenchimento em 0/12. | Cards com preview/silhueta e cadeado, baú e barra. | Aumentar padding/altura dos cards e adicionar preview/silhueta. |
| Diário Missões (11/12) | `DiarioPanel.luau:591-608` | Seção `DIÁRIAS DE HOJE` e a última linha ficam cortadas na borda inferior; scrollbar sobre a lista. | Lista com respiro e indicador de rolagem. | Ajustar `CanvasSize`/padding inferior e afastar a scrollbar. |
| Códigos (15/36) | `Hud.luau:3651-3668,3683-3694,472-511` | Modal papel creme fora do tema; título/subtítulo com **contorno duplo** (TextStroke 0.35 + `UIStroke` contextual 1.5–2.1) e aspecto borrado; status verde sobreposto a outro texto; rodapé minúsculo. | Modal escuro com contorno único e texto limpo. | Remover `UIStroke` contextual de texto, padronizar 1 px, escurecer o modal e separar o status. |
| Runas (17) | `Hud.luau:2739-2800` | Modal 624×297 com 2 linhas no topo e ~60% vazio; preços 9–11 px. | Cards/preview e preenchimento. | Aumentar cards, ícones de runa e CTA por linha. |
| Gear (18) | `Hud.luau:2618-2638,2703` | Detalhes dos tiers em 11 px; botão `Nv. 3 necessário` 488×40 gigante e inativo; painel de melhorias sem ícones. | Lista legível e botão de evolução destacado. | Aumentar fonte, compactar o botão e adicionar ícones/estado bloqueado claro. |
| Rebirth liberado (19b) | `Hud.luau` (JanelaRebirth) | `REALIZAR REBIRTH` sem preenchimento sólido (fundo igual ao painel), baixa affordance. | Botão vibrante e dominante. | Aplicar cor de destaque (verde/dourado), sombra e hover. |
| Admin (21–24) | `Hud.luau:3539-3553` | Linhas 814×29 com texto 9–10 px; acentos faltando (`Dragao`, `Cosmico`, `Nucleo`); rodapé informal; scrollbar branca. | Painel denso, mas legível e com hierarquia. | Aumentar fonte mínima para 12 px, corrigir i18n e separar seções. |
| HUD base (29/34/35) | `Hud.luau:2138+` (Botoes/Mochila/hotbar) | `Mochila`, `Extrator Enferrujad[o]` e barras colados/cortados na base; grade inferior perto da zona de pulo. | HUD com margens e containers. | Ancorar com safe area, padding e containers visíveis. |
| Ovo no mundo (30) | `Hud.luau:4296`; `WorldBuilder` (billboard) | `GuiaObjetivo` cobre o topo do billboard `OVO DE PEDRA`; selo `ÁREA VIP` sobreposto. | Billboard livre e legível. | Reposicionar guia/selo ou elevar o billboard; testar em 16:9 e mobile. |
| Presentes (14) | `Hud.luau:1008-1054,1061+` | Cards legíveis, porém pequenos, sem barra de progresso/glow e com timers minúsculos. | Cards glossy com barra e badge. | Aumentar tipografia, adicionar barra de tempo e brilho de `PRONTO`. |
| Santuário aguardando (20a) | `SantuarioEterPanel.luau` | Botão `FECHAR` cinza escuro com contraste inferior; explicação 10 px. | Botão secundário legível. | Clarear o botão e aumentar a explicação. |
| HUD/ADM (01/29) | `Hud.luau` (`BtAdmin`) | `ADM` flutua no topo-esquerdo colado ao menu nativo do Roblox. | HUD respeita safe zone. | Mover para dentro da barra ou ocultar em mobile. |

### 3.3 Médios (resumo)

- **Acentos/i18n:** `Epico`/`Lendario` (chances dos 3 ovos), `Ovo Cosmico`, `Dragao Prismatico`, `Nucleo`, `Inventario`, `No inventario`, `Auto: OFF`, `SEM`, `selecao`.
- **Ovos:** grande vazio inferior (40% do modal); `Continuar` perto da borda; card de resultado sem preview 3D.
- **Códigos:** campo escuro com placeholder claro; progresso `0/3` e rodapé minúsculos; vazio interno.
- **Roleta:** subtítulo `6 prêmios • servidor autoritativo...` pequeno e fora do padrão; botão `Robux` como texto.
- **HUD:** pílulas de recurso sem ícones; barra XP fina/baixa; `GRÁTIS!` cortado no topo do botão Roleta; `AlertaPopup` com texto colado ao ícone.
- **Admin:** rodapé informal e scrollbar chamativa; linhas sem ícones.
- **Rebirth bloqueado:** textos de progresso colados à esquerda; nota de requisitos com contraste fraco.
- **Santuário ativo:** `Colapso em 01:09` colado à borda do card; texto descritivo denso.

### 3.4 Baixos (resumo)

- Falta de respiro em `Ver todos os passes`, `MELHOR VALOR` e cards de presentes.
- Selo `ADM` com estilo diferente do resto do HUD.
- `Marca` dos cards de pet é um botão vazio de 28×28.
- Scrollbars claras em painéis escuros.
- Textos de dica em 9–11 px em várias telas.
- `Posição do Extrator` 3D encostando em barras/modais em algumas câmeras.

---

## 4. Padrões sistêmicos (insumo para o Design System)

1. **Não existe um Design System aplicado.** `UiTheme` tem paleta e fontes, mas cada tela constrói botões, cards e cabeçalhos à mão; tamanhos, raios, strokes e espaçamentos variam.
2. **`UiTheme.glossy` está quebrado por design.** A "sombra" é um Frame filho desenhado sobre o conteúdo; qualquer botão que use `glossy` perde legibilidade. Corrigir na raiz resolve Ovos e melhora todos os CTAs.
3. **`aplicarContornos` força contorno duplo global.** Todo texto do `AetherHud` recebe `TextColor3` branco + `TextStroke` 0.35 + `UIStroke` contextual 1.5–2.5. Isso apaga cores semânticas (status, títulos), borra fontes pequenas e cria o efeito "embossado" de Códigos e Admin.
4. **Dois temas competindo:** escuro (HUD, Pets, Loja, Diário) × papel creme (Roleta e Códigos). O creme não tem relação com as referências nem com o resto do jogo.
5. **Tipografia pequena demais.** 9–13 px em Admin, Gear, Diário, Loja e dicas; as referências usam 16–24 px com hierarquia clara.
6. **Ausência de ícones e previews.** Siglas de 3 letras nos gamepasses, sem frascos nas poções, sem preview nos pets/coleção/resultado de ovo. É o maior distanciamento das referências.
7. **Estados vazios e modais não preenchidos.** Loja Moedas, Runas, Fusão e partes de Pets/Diário deixam grandes áreas vazias.
8. **Camadas de topo sem pilha definida.** `BarraTopo` (8–104), `Anuncio` (96–132), `GuiaObjetivo` (114–142) e `AlertaPopup` (150) se sobrepõem; billboards world-space e prompts não respeitam a UI.
9. **Prompts e billboards sem safe zone.** Forja/Altar invisíveis, meteoro com prompt ausente e overlay de cristal por cima, ovo com guia sobre o título.
10. **i18n/acentuação inconsistente.** `Epico`, `Lendario`, `Cosmico`, `Dragao`, `Nucleo`, `Inventario`, `OFF`, `SEM` convivem com textos acentuados.
11. **Emojis não renderizam** (`🔒`, `⚡`, `??` na Roleta). Usar `UiIcons`/`ImageLabel`.
12. **Estados `disabled` não têm receita visual.** Os botões só escurecem o fundo sem recalcular texto/stroke, gerando texto escuro sobre fundo escuro.
13. **Mobile não é um layout, é um scale.** O container `Botoes` termina 6 px acima da zona de pulo em 844×390/667×375/1280×720; falta margem de segurança real e testes em emulador (não disponível no MCP).
14. **Hierarquia de modal inconsistente.** Tamanhos (0.42×0.42 a 0.78×0.74), cabeçalhos, X e rodapés variam sem padrão.

---

## 5. Roadmap proposto em lotes pequenos

### Lote 0 — Design System e correções de raiz (1–2 dias)
- Corrigir `UiTheme.glossy` (sombra atrás, não sobre), criar `UiTheme.botao` com estados normal/hover/disabled e texto branco + contorno único.
- Substituir `aplicarContornos` por uma política de contorno por classe (título/corpo/dica), sem `UIStroke` contextual em textos pequenos.
- Tokens de tipografia (12/14/16/20/28), espaçamento, raio, cores semânticas e safe zones.
- Corrigir i18n (`Épico`, `Lendário`, `Cósmico`, `Dragão`, `Núcleo`, `Inventário`, `Auto: OFF` → `Auto: desligado`, `SEM` → `ESGOTADO`).
- **Aceite:** Ovos, Códigos e Admin sem contorno duplo; botões legíveis em todos os estados; console limpo.

### Lote 1 — Ovos, botões e mundo (1 dia)
- Redesenhar o modal de ovo (640×500 → layout com palco/preview, chances com cores, botões 1x/3x/Auto e rodapé).
- Corrigir os 3 billboards e prompts (ovo, forja, altar, meteoro), incluindo `AlwaysOnTop`, safe zone e prioridade sobre overlays.
- Resolver a pilha `BarraTopo → Anuncio → Guia → Alerta`.
- **Aceite:** prints 25–27, 30–33 e 35 sem texto borrado, prompt visível e sem sobreposição.

### Lote 2 — Menus principais (2–3 dias)
- Pets: cards com preview/ícone, estrelas reais, rodapé compacto e detalhe preenchido.
- Loja: ícones reais, um selo de estado, abas coloridas, Poções com frascos e Moedas com placeholders.
- Diário: cards com preview/silhueta, marcos com respiro e lista de missões sem corte.
- Roleta: tema escuro, roda legível, ícones no lugar de emojis e layout responsivo.
- **Aceite:** prints 02–13 sem cortes, com hierarquia e ícones comparáveis às refs.

### Lote 3 — Secundários + mobile (2 dias)
- Runas, Gear, Rebirth, Presentes, Códigos, Config e Santuário no mesmo padrão.
- Revisão mobile 844×390/667×375/1280×720 com margens reais, botões ≥ 44 px e textos sem truncar.
- **Aceite:** auditoria matemática + prints mobile (emulador físico) sem colisão com pulo/hotbar.

### Lote 4 — Admin e polimento final (1 dia)
- Admin com fonte mínima 12 px, seções e acentos.
- Revisão final de contraste, foco, estados vazios e consistência de modais.
- **Aceite:** nova rodada de prints + `MessageError = 0` + checklist visual.

---

## 6. Top 6 prints mais críticos

1. `C:\Projetos\NOME-DO-JOGO\debug_screenshots\auditoria_hud\25_ovo_pedra.png` — botões de abertura ilegíveis (sombra de `UiTheme.glossy` sobre o texto + texto escuro em fundo escuro).
2. `C:\Projetos\NOME-DO-JOGO\debug_screenshots\auditoria_hud\13_roleta.png` — modal creme fora do tema, rótulos girados/sobrepostos e emojis `??`.
3. `C:\Projetos\NOME-DO-JOGO\debug_screenshots\auditoria_hud\32_bau_prompt.png` — banner `METEORO A CAMINHO!` truncado e sobreposto pela `GuiaObjetivo`.
4. `C:\Projetos\NOME-DO-JOGO\debug_screenshots\auditoria_hud\33_altar_prompt.png` — prompt `Rebirth` existe (`Enabled=true`) mas não aparece na tela.
5. `C:\Projetos\NOME-DO-JOGO\debug_screenshots\auditoria_hud\35_meteoro.png` — overlay do cristal cobre o billboard do meteoro e o prompt de minerar não aparece.
6. `C:\Projetos\NOME-DO-JOGO\debug_screenshots\auditoria_hud\19b_rebirth_liberado.png` — CTA `REALIZAR REBIRTH` sem preenchimento/contraste, baixa affordance.

---

## 7. Limitações e o que não foi validado

- **Mobile/touch:** não há emulador de dispositivo nas ferramentas MCP; a revisão foi matemática (dados da rodada v260: container `Botoes` 6 px acima da zona de pulo em 844×390, 667×375 e 1280×720; prompt touch esconde `[E]`; `x366 ouro  x59 XP` mede 93 px em label de 192 px). Falta validação em aparelho físico.
- **DataStore real:** o Play local mantém progresso em memória; avisos de DataStore são esperados.
- **Compras:** `MonetizationEvent` foi simulado no cliente real; não houve compra/conta secundária.
- **Estados dinâmicos:** resultado/erro de roleta, nível, combo, erro de código e palco de ovo não foram capturados por dependerem de temporização/sorteio.
- **Telas legadas:** `JanelaMissoes`, `JanelaPocoes` e `JanelaCodigosLegacy` não são alcançáveis pelo fluxo atual e foram registradas como legado, sem forçar `Visible=true`.
- **Print 31 (Forja):** o modelo Gemini confundiu o texto do extrator com o prompt; a análise real é a de runtime (`AetherPrompt.Enabled=true`, invisível).
- **Print 26/27:** o modelo trocou os nomes dos ovos em uma das respostas; os dados de runtime (título, preço e chances) foram usados como fonte de verdade.
