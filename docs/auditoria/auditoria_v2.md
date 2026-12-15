# Auditoria Visual, Estrutural e de UX — Aether Forge Simulator

- **Data:** 14/12/2026
- **Modo:** auditoria somente leitura. Nenhum script foi alterado, o `MapaFixo` não foi modificado em Edit e nada foi commitado, pushado ou publicado.
- **Escopo:** hub/spawn, portal, estações 3D, cristais/jazidas, árvores, ovos, pets, ferramentas, meteorito, VIP, HUD superior, Loja, Diário/Missões, Pets, Poções, Presentes, Roleta, Admin e Config.
- **Evidências:** `debug_screenshots/auditoria_v2/` (capturas 16:9 da janela do Studio) e capturas limpas de viewport via MCP `screen_capture` anexadas no chat. O MCP não persiste o PNG em disco; por isso as imagens de arquivo mantêm o chrome do Studio.
- **Estado do repositório:** as mudanças da arquitetura híbrida (`MapaFixo` + `Assets3D`) continuam não commitadas. O último commit é `ca27e5f` (pipeline de rigging, local, não pushado).

> **Atualização 14/12 (segunda passada):** o pacote `assets/ref_lote2.zip` e a conferência dos 15 recortes estão em **`docs/auditoria/recortes_lote2.md`**; o plano de execução consolidado está em **`docs/auditoria/plano_execucao_v2.md`**. A segunda passada confirmou: (a) o “portal antigo” são `Pilar1/2`/`Viga` invisíveis mas colidindo e `Montante1/2` visíveis dentro do `3d_23_Portal`; (b) os quadrados brancos são o plinth embutido nos meshes v1 `3d_01/02/07`, e a pedra da ForjaArcana é esse plinth; (c) os círculos verdes e o círculo vermelho/laranja vêm do caminho clássico (`ModelFactory.jazida`, `MarcasMeteoro`), não do `MapaFixo` híbrido; (d) o `PontoOvo` está dentro do `Pedestal` (topo em `y=5,2`, ponto em `y=2,5`), o `VisualOvo` está ausente e o billboard tem `Adornee=nil`; (e) o `3d_26_Meteorito` nasce com `CanQuery=false` e o `GameServer` nunca o reativa. Os 15 recortes passaram em alpha, fundo preso e halo real; `assets/refs-ui/` tem os 6 PNGs. Nada foi alterado/commitado/publicado.

---

## 1. Veredito por área

| Área | Veredito | Motivo curto |
|---|---|---|
| Spawn / praça | **REPROVADO** | `AroPraca` e `PracaCentral` não existem no `MapaFixo`; `SpawnAether` é invisível. O jogador nasce num gramado vazio. |
| Portal | **REPROVADO** | Arco 3D diagonal (pivô 35,7°), peças do portal antigo ainda no mapa e plano de energia dividido/desalinhado. |
| Estações 3D | **REPROVADO** | MesaGear é um banco de jardim flutuando 0,58; Forja tem 15 studs e flutua 1,0; Santuário é uma ilha de 34 studs; altar fica escondido. |
| Cristais / jazidas | **REPROVADO** | Visual 3D a 16,8 studs horizontais e 12,7 verticais do nó invisível que tem o prompt. Cristais flutuam; não há anéis verdes. |
| Árvores | **REPROVADO** | Partes procedurais com `Transparency=1`; visual 3D de 1,1 studs enterrado em y=-5,1. Não há árvores visíveis. |
| Ovos | **REPROVADO** | `VisualOvo` nasce sem âncora, cai e é destruído; billboard gigante sem `Adornee`; `OvoModal` abre um palco vazio. |
| Pets (menu) | **REPROVADO** | `ViewportFrame` mostra esfera com dois olhos; `ModelFactory.petVisual` nunca é usado no menu. |
| Ferramentas | **REPROVADO** | `Tool.Grip` é identidade; a besta de 4,4 studs é segurada atravessada no peito/rosto. |
| Meteorito | **REPROVADO** | Todas as partes com `CanQuery=false`; `ClickDetector` adicionado depois não recebe clique; cai de 60 studs. |
| VIP | **REPROVADO** | Barreira é um retângulo neon amarelo sólido, sem placa, cadeado ou feedback de compra. |
| HUD superior | **PARCIAL** | Barra central legível, mas guia de 11px, alerta cobre a barra e `Retencao.Fill` vaza 66px para fora da viewport. |
| Loja | **REPROVADO** | Chips só com pesos (30/30/26/12/4), runas sem botão, todos os passes como `ADQUIRIDO` na conta de dev; lista sem footer. |
| Diário/Missões | **REPROVADO** | Marca-texto da aba ultrapassa o botão, “Resgatar (5 Gemas)” quebra em duas linhas, contraste baixo. |
| Pets / Poções / Presentes | **REPROVADO** | Portraits esféricos; lista de frascos cinza-clara; countdown e botão de presente vazios. |
| Roleta | **REPROVADO** | Estilo creme/desenho à mão, todos os prêmios “+10%”, preços “R$ 19 · 49 · 149 (em breve)” em botões ativos. |
| Admin | **PARCIAL** | Funcional, mas 8 linhas de 12px sem grupos/ícones, ações destrutivas sem cor de perigo e nota de dev visível. |
| Config | **PARCIAL** | O menos quebrado; botões roxos destoam do dourado e o texto é pequeno. |

---

## 2. Evidências visuais

### 2.1 Arquivos em `debug_screenshots/auditoria_v2/`

| Arquivo | O que mostra | Achado principal |
|---|---|---|
| `h1_hud_base.png` | HUD completo no spawn | Barra central, `Lateral`, grade de botões, `Admin` roxo no topo esquerdo, barra verde de retenção vazando à direita. |
| `c1_mesagear.png` | MesaGear | Banco de jardim com cristal azul; base branca do mesh exposta; flutua 0,58. |
| `c2_forja.png` | ForjaArcana | Torre de pedra de 15 studs isolada no gramado, sem caminho ou prompt visível. |
| `c3_fusao.png` | MaquinaFusao | Máquina sci-fi inclinada, billboard “MÁQUINA DE FUSÃO” coberto pela barra superior, casinha de madeira sem composição. |
| `c4_portal.png` | Portal do Mundo 1 | Arco diagonal em relação à ponte; energia ciano em duas placas à direita; peças antigas sob o arco. |
| `c5_spawn.png` | Spawn | Gramado liso; sem praça, anel, círculo ou plataforma; baú/placa/poste isolados. |
| `c6_altar.png` | Santuário/Rebirth | Ilha de pedra gigante flutuante com pavilhão; altar pequeno escondido no topo; billboard cortado. |
| `c7_ovo.png` / `c7b_ovo_pos_rebuild.png` | Pedestal do ovo | Disco de pedra vazio; billboard preto gigante no rodapé; ovo inexistente. |
| `c8_vip.png` | Barreira VIP | Retângulo amarelo neon sólido tapando a entrada do templo branco. |
| `c9_jazida.png` | Cristais | Cristais flutuando como ilhas; nenhum anel verde ou alvo de prompt visível no chão. |
| `a1_mesagear.png` | Tentativa de câmera em Edit | Não serve como evidência de enquadramento; a câmera de Edit não é a `Workspace.CurrentCamera`. |

### 2.2 Capturas limpas de viewport (anexadas no chat, não persistidas pelo MCP)

- **HUD base:** `BarraTopo` 520×76 em (482,12), `Lateral` 250×230 em (1223,172), `Botoes` 360×300 em (1113,394), `BtAdmin` 150×38 em (12,96). A `Retencao.Fill` mede **312×8** dentro de um container de **218×8**; começa em x=1239 e termina em x=1551, além da viewport de 1485.
- **Loja:** card 1132×532 em x=178..1310; “GIROS DA SORTE” com chips `30% 30% 26% 12% 4%`; 11 passes, todos `ADQUIRIDO`; runas sem botão.
- **Missões:** card 556×430 em x=472..1028; aba ativa com marca-texto amarelo fora dos limites; `Resgatar (5 Gemas)` em duas linhas.
- **Pets:** card 1010×480; 33 pets; `ViewportFrame` 72×72 com esfera colorida e dois olhos; checkboxes 20×20 sem check.
- **Poções:** card 900×462; 6 botões 440×52; `Frascos` com fundo cinza-claro e uma linha 885×28 sem botão.
- **Presentes:** card 500×400; “Libera em” sem tempo; `Resgatar` sem texto.
- **Roleta:** card 570×600; estilo creme/marker; 5 fatias pastel; todos os chips “+10%”.
- **Admin:** card 876×495; 8 linhas 856×32; aba ativa verde; nota de dev visível.
- **Config:** card 380×365; 3 botões roxos 340×42; compacto.
- **Portal 2 (z=450):** mesma geometria diagonal; energia magenta dividida; tema roxo da zona 2 coerente, mas o arco é o mesmo asset cinza.
- **Ferramenta:** personagem com “Nucleo Singularidade”; `Handle` 4,396×4,4×2,119; `Tool.Grip=identity`; arma atravessada no peito/rosto.
- **OvoModal:** painel 640×500 com título “Ovo”, X vermelho e **palco 588×388 totalmente vazio**.
- **Árvore:** `Arvore_1_1` em (45,9,38,7) não tem tronco/copa visíveis; só gramado, um arbusto e um poste.

---

## 3. Mapa de causas por problema

### 3.1 Spawn sem praça, anel ou plataforma

**Sintoma:** o jogador nasce em um gramado verde liso, sem identidade de hub. Não há círculo, anel dourado ou praça.

**Instâncias:**
- `Workspace.MapaFixo.SpawnAether` — `SpawnLocation` 8×1×8 em (0,2,0), `Transparency=1`, `CanCollide=false`.
- `Workspace.MapaFixo.PisoResgate` — Part 900×2×1000 em (0,-55,250), `Transparency=1`, `CanCollide=false`. É piso de resgate, não piso visível.
- `AroPraca` — **0 ocorrências** em `MapaFixo`.
- `PracaCentral` — **0 ocorrências** em `MapaFixo`.

**Causa raiz:** a extração do `MapaFixo` manteve o `SpawnLocation` invisível e o piso de resgate, mas perdeu a praça e o anel procedurais. O `AroPraca` de 31,5 studs citado em versões antigas não foi salvo no `.rbxm`.

**Correção A:** criar uma praça visível em (0,1,0) com 30×30, anel dourado de 31,5 studs em y=1,1, `SpawnLocation` visível ou plataforma + spawn invisível, decal de “MUNDO 1” e caminho para as estações. O `PisoResgate` continua como rede de segurança, mas precisa de um piso visível acima dele.

**Teste:** o personagem nasce sobre a praça; o anel é visível a 30 studs; não há fall no primeiro minuto.

---

### 3.2 Portal diagonal, duplicado e sem teleporte confiável

**Sintoma:** o arco 3D fica girado ~35,7° em relação à ponte; uma perna cai sobre a mureta, a outra no caminho; o plano de energia aparece como duas placas verticais à direita; peças antigas continuam sob o arco.

**Instâncias:**
- `MapaFixo.Estacoes` → `3d_23_Portal` em (0,11,2,150) e (0,11,2,450), bbox 20,4×10,8×19,3.
- Peças antigas: `PortalAro_1_1` 12×13,5×0,2 transp 0,55; `PortalAro_1_2` 13,5×12×0,2 transp 0,75; `VeioPortal1` 1,8×16,6×0,6 transp 0,55; `PortalLintel_1` 2,4×1×3; `PortalSapata_1` 23×1,2×10; `BarreiraPortal_1` (Model).
- `3d_23` minY=1,51; topo da `PortalSapata` ~1,0 → flutua ~0,5.

**Causa raiz:**
1. Todos os 36 templates de `Assets3D` têm rotação de pivô Y=35,7° (`GetPivot`), e `Assets3D.aplicar` preserva essa rotação.
2. O portal antigo não foi removido; o `BarreiraPortal_1` continua sendo o volume de teleporte.
3. `PortalController` procura `workspace.AetherForge.Estacoes`, que não existe no modo híbrido (ver 3.3).

**Correção A:** remover/desativar `PortalAro_*`, `VeioPortal*`, `PortalLintel_*`, `PortalSapata_*`; alinhar o arco ao eixo da ponte (rotação 0/180 ou correção de -35,7°); centrar a passagem; criar **um** plano de energia 8×10×0,2 dentro do arco; mover o volume de teleporte para o plano; corrigir o path do `PortalController`; adicionar placa “MUNDO 2” acima do arco.

**Teste:** o arco fica perpendicular à ponte; a passagem central tem ≥8 studs; o plano é único; atravessar teleporta; o prompt “Entrar no Mundo 2” aparece.

---

### 3.3 Estações: path errado no cliente (bug sistêmico)

**Sintoma:** o viewport do ovo fica vazio, o portal não teleporta e os vigias de proximidade das estações não funcionam.

**Código:**
- `src/client/gameplay/EggHatchController.luau` L402-404 e L837-839.
- `src/client/gameplay/PortalController.luau` L30-32 e L136-140.
- `src/client/Hud.luau` L932-934, L3421-3423, L3569-3571.

Todos procuram `workspace.AetherForge.Estacoes`. No modo híbrido, `AetherForge` só tem `Cristais`, `Pets`, `Meteoros` e `Moedas`; as estações estão em `workspace.MapaFixo.Estacoes` (68 filhos). O servidor resolve `mapaFixo.Estacoes` em `GameServer.luau` L37-40; o cliente não.

**Correção A:** criar um resolvedor compartilhado (ex.: `ReplicatedStorage.WorldRefs.estacoes()`) que devolva `MapaFixo.Estacoes` e, como fallback, `AetherForge.Estacoes`; trocar os 6 call sites. Não criar uma pasta duplicada em `AetherForge` — os prompts/atributos precisam ser os mesmos.

**Teste:** no Play, `WorldRefs.estacoes() == workspace.MapaFixo.Estacoes`; o `OvoModal` cria o `ViewportFrame`; o portal teleporta; o HUD abre/fecha a estação por proximidade.

---

### 3.4 Ovo sem visual, caindo, e billboard desmembrado

**Sintoma:** o pedestal tem um disco de pedra e nenhum ovo; um retângulo preto gigante com “Ovo de Pedra” aparece no rodapé da tela.

**Causa raiz:**
- `ModelFactory.ovoVisual` (L3810-3817) clona o MeshPart de `Assets3D` sem ancorar.
- `WorldBuilder.construirRuntime` L487-502 posiciona e parenta o visual, mas não define `Anchored=true`.
- O MeshPart tem `Anchored=false`, `CanCollide=false`, `Massless=true`; a gravidade o puxa. Medição: y=-2,56 → -11,88 → -32,76 → -11,96 → -17,83 → -53,43 em 6 s, até `FallenPartsDestroyHeight=-500`.
- O `BillboardGui` do pedestal tem `Adornee=nil`, `StudsOffsetWorldSpace=(0,10,0)` e `Size={9,0},{2,8,0}`; fica enorme e solto.
- `EggHatchController` não encontra `AetherForge.Estacoes` (3.3); o `Palco` 588×388 fica vazio.

**Correção A:**
1. Ancorar todas as `BasePart` do ovo e usar `ModelFactory.assentar` com o topo do `PontoOvo`.
2. `BillboardGui.Adornee = pontoOvo` (ou visual), `StudsOffsetWorldSpace=(0,3.5,0)`, `Size=UDim2.fromOffset(220,60)` ou `{4,0},{1,2,0}`, `MaxDistance=40`.
3. No `EggHatchController`, usar o resolvedor, criar o `ViewportFrame` no `Palco`, clonar o **visual do ovo** (não o pedestal inteiro) e enquadrar com `cf.Position + Vector3.new(size.X*0.45, size.Y*0.25, size.Magnitude*1.45)`.
4. Título do modal com o nome do ovo, preço, chances e botões; nunca abrir um palco vazio.

**Teste:** após 60 s, o `VisualOvo` continua a ±0,1 do `PontoOvo`; o billboard tem 4×1,2 studs acima do ovo; o modal mostra o ovo 3D e os botões.

---

### 3.5 Cristais: visual e nó de gameplay em lugares diferentes

**Sintoma:** cristais flutuam a 6–16 studs do chão como ilhas; o prompt “Extrair Fragmentos” não aparece no cristal visível; não há anel verde no chão.

**Instâncias (exemplo `Cristal_Z1_1`):**
- Visual `3d_07_CristalPedraAmbar` em **(-55,71,14,87,7,22)**.
- Nó invisível `Cristal_Z1_1` (1,7×2,3×1,7, `Transparency=1`, `CanQuery=false`) com `ClickDetector` + `ProximityPrompt` em **(-65,48,2,15,-8,68)**.
- Distância: 16,8 studs horizontais e 12,7 verticais. Bbox do cluster: 22,37×16,17×6,79.
- `AetherForge.Cristais` tem 34 clusters; `MapaFixo.Jazidas` não existe.

**Causa raiz:** `WorldBuilder.povoarCristais` L403-457 chama `ModelFactory.assentar(cluster, ...)` e depois usa o `Nucleo` como nó. O `assentar` alinha o **pivô/bbox do cluster**, que não coincide com o `Nucleo`; o visual é deslocado para um canto do cluster. O `Nucleo` é invisível e fica na origem, longe do mesh.

**Correção A:**
1. Definir o `Nucleo` como `PrimaryPart` do cluster e posicionar o cluster com `PivotTo(CFrame.new(x,y,z) * CFrame.Angles(0,rot,0))`.
2. Centrar o visual no `Nucleo` (o mesh deve envolver o nó) e assentar pela base do mesh.
3. Colocar o `ClickDetector`/prompt no mesh visível ou a 1–2 studs do centro visual, não no nó escondido.
4. Adicionar um anel verde/neon 8–10 studs no chão, com `Decal`/`Part` `Neon`, para telegraphar a jazida.
5. Reduzir a cota se necessário: 34 cristais em 9 clusters é denso; 18–24 no hub/zona 1 melhora a leitura.

**Teste:** a distância XZ entre o centro do mesh e o nó é <1 stud; o prompt aparece ao mirar o cristal; o anel verde é visível a 20 studs; a extração reduz o HP e o cristal desaparece.

---

### 3.6 Árvores invisíveis

**Sintoma:** o mapa não tem árvores; só arbustos de 2–3 studs, pedras e postes.

**Instâncias:**
- `MapaFixo.Arvore_1_1` (e 51 outras): `Tronco1..3`, `Raiz1..4`, `Copa1..5` com `Transparency=1,00`.
- `Visual_3d_28_ArvoreCristal`: MeshPart 1,1×1,0×1,0 em y=-5,1 (enterrado).
- `3d_28` é uma planta/cristal pequeno, não uma árvore; o procedural foi ocultado pelo `Assets3D.aplicar`.

**Correção A (paliativo):** reexibir as partes procedurais ou remover o visual 3D e usar as árvores procedurais até o lote 2. **Correção B:** modelar 3 variantes de árvore (8–12 studs) e substituir as 52 instâncias com rotação/escala/tilt variados.

**Teste:** 3 silhuetas de árvore visíveis a 50 studs; copas não invadem o hub; variação de escala 0,85–1,2 e rotação Y aleatória.

---

### 3.7 Estações flutuando e com escala errada

**Sintoma:** MesaGear parece um banco de jardim; Forja é uma torre de 15 studs; Santuário é uma ilha de 34 studs; altar fica escondido; bases brancas aparecem.

**Medições:**
- MesaGear `3d_01`: bbox 6,9×4,1×4,2; minY=1,58; chão ~1,0 → **flutua 0,58**. O “quadrado branco” é o plinth do próprio mesh; as Parts `BancadaGear` 6×1×6 são brancas com `Transparency=1` e `CanCollide=false` (não são peças visíveis).
- Forja `3d_02`: 14,1×15,0×15,1; minY=2,0 → flutua 1,0; 3× a altura do jogador.
- Maquina `3d_07`: 12,7×5,5×9,9; minY=1,31; inclinada.
- Santuário `3d_08`: 25,7×34,1×24,8; minY=1,0; ilha flutuante gigante.
- Altar `3d_03`: 5,3×5,6×2,7 em (-8,6,6,-91,7); minY=5,29; fica ~5 studs acima do gramado, sem escada; prompt `Rebirth` na Part invisível 6×1×6 em y=3,3.

**Causa raiz:** `Assets3D.aplicar` encaixa o visual pela **maior dimensão** do alvo e pelo **centro da bbox**, mas não assenta pela base nem corrige a escala da estação; `ModelFactory.assentar` não é aplicado depois do `aplicar` em todos os casos.

**Correção A:**
1. Chamar `ModelFactory.assentar(visual, posicaoDoSuporte)` depois de cada `Assets3D.aplicar`.
2. MesaGear: escalar para ~8–9 de largura / 5 de altura ou substituir por bancada real (lote 2); assentar o plinth no chão.
3. Forja: reduzir para ~7–8 de altura ou enterrar a base em uma fundação; adicionar caminho e placa.
4. Santuário: reduzir a ilha para ~12×10×12 e adicionar escada/rampa até o altar; o altar deve ficar a ≤3 studs do piso de acesso.
5. Maquina: alinhar a rotação ao eixo da praça e assentar as juntas.
6. Não usar as Parts brancas 6×1 como visual; elas são âncoras invisíveis de interação.

**Teste:** todas as bases a ±0,05 do chão; nenhuma estação >2,5× a altura do jogador; o altar é alcançável a pé; o prompt fica no mesh visível.

---

### 3.8 Ferramentas sem `Tool.Grip`

**Sintoma:** a besta “Nucleo Singularidade” é segurada atravessada no peito/rosto; o `Handle` de 4,4 studs fica centrado na mão.

**Código:** `ModelFactory.ferramenta` L2539-2583 clona 3d_11..3d_15, renomeia o `PrimaryPart` para `Handle`, cria um **Attachment** `Grip` em (0,0,0) e escala 2,2; **não define `Tool.Grip`**. No runtime, `Tool.Grip = identity`, `GripPos = (0,0,0)`.

**Correção A:**
1. Criar uma tabela `GripCFrame` por tier em `GameConfig.Gear` (posição + rotação).
2. No `GameServer`/`ModelFactory`, ao criar o `Tool`, definir `Tool.Grip = CFrame.new(...) * CFrame.Angles(...)`.
3. Ajustar o pivô do `Handle` para o ponto de empunhadura (cabo), não o centro do mesh.
4. Testar as 5 ferramentas: Extrator, Broca, Lança, Manopla e Núcleo; a Manopla (`3d_14`, 1,20×0,87×2,00) precisa da mão dentro da luva; a besta precisa do cabo na mão e do arco à frente.

**Teste:** em 1ª e 3ª pessoa, nenhuma ferramenta atravessa o rosto/torso; o `Grip` está no cabo; a animação de ataque não descola a mão.

---

### 3.9 Meteorito sem clique

**Sintoma:** o meteoro cai de 60 studs, mas o clique não causa dano.

**Código:** `ModelFactory.meteorito` L3840-3853 define `CanQuery=false` em todas as partes. `GameServer` L1877-1980 cria o modelo, tweena o `PrimaryPart` de y=60 até `tam/2+1`, e só depois adiciona `ClickDetector` (L1963) e `ProximityPrompt` (L1969). O `ClickDetector` depende de raycast; `CanQuery=false` impede o clique. O prompt pode funcionar por não exigir line of sight, mas o alvo continua invisível para o mouse.

**Correção A:** após a queda, `m.CanQuery=true` e `m.CanCollide=true`; adicionar o `ClickDetector` no mesh visível; manter o prompt; usar `PivotTo` no modelo (não `Position` no primário) para não separar partes; criar `MarcaMeteoro` no chão e uma barra de HP; limpar o meteoro após 60 s.

**Teste:** clicar no meteoro reduz o HP; o prompt “Minerar Meteoro” aparece; o modelo pousa inteiro; a marca no chão é visível.

---

### 3.10 VIP: barreira sólida sem sinalização

**Sintoma:** um retângulo amarelo neon cobre a entrada do templo de mármore; não há placa “VIP”, cadeado, texto ou feedback de compra.

**Instâncias:** `BarreiraVIP` 9×8,4×0,6, `Neon`, transp 0,45, z=-146,3; `PlacaVIPAncora` em y=38,1 (fora de vista); templo branco na borda do mapa.

**Correção A (paliativo):** reduzir a barreira para uma faixa de energia 9×6,0,65, adicionar placa “SALA VIP” em y=8–10, cadeado, texto “VIP necessário” e prompt de compra; criar um caminho dourado do hub até a porta. **Correção B:** usar `3d_29_SalaVIP` como portal/gate e construir o interior.

**Teste:** a barreira não tapa a arquitetura; a placa é legível a 30 studs; tocar mostra a compra; VIP atravessa.

---

### 3.11 HUD superior e grades de ação

**Sintomas e causas:**
- `BarraTopo` 520×76 em (482,12): nível 32px e XP 14px legíveis; `GuiaObjetivo` 460×20 em (512,94) com 11px e baixo contraste; `Anuncio` em (462,~106) cobre o guia e os chips.
- `Lateral` 250×230 em (1223,172): `Retencao.Fill` 312×8 vs container 218×8; vaza 66px além da viewport (1485). `Retencao` termina em y=398 e `Botoes` começa em y=394 → 4px de sobreposição.
- `Botoes` 360×300 em (1113,394): 4 botões 142×64 (Loja/Presentes/Diário/Códigos), Roleta 292×56 arco-íris, Tempo 142×36, Vender 292×38, coluna Pets/Poções/Config 60×60 em x=1413..1473 (12px da borda).
- `BtAdmin` 150×38 em (12,96), pílula roxa sempre visível.
- `Escurecimento` 0,45; `Janela*` ZIndex 10; o HUD continua dimmado nas laterais dos modais e o “Vender Agora” aparece por baixo da Loja.

**Correção A:** `Retencao.Fill` 218×8 ou `Size=UDim2.fromScale(1,1)`; mover `Botoes` para y=402; esconder `BtAdmin` para não-admins; mover `Anuncio` para y=150 ou para toast inferior; guia 13–14px com contraste; esconder a grade de ações quando um modal estiver aberto; coluna Pets/Poções/Config com margem de 16px.

**Teste:** nenhum elemento ultrapassa 1485; sem sobreposição `Retencao`/`Botoes`; anúncio não cobre a barra; Admin invisível para jogador comum; modal cobre o HUD.

---

### 3.12 Loja, Missões, Pets, Poções, Presentes, Roleta e Admin

**Loja:** `JanelaLoja` 1132×532 em x=178..1310. “GIROS DA SORTE” mostra pesos `30% 30% 26% 12% 4%` sem nome de prêmio; runas `Nv.1/1` com preços “10 Gemas”/“8 Gemas” sem botão; 11 passes em 2 colunas, todos `ADQUIRIDO` na conta de dev; lista cortada no rodapé sem footer. **Ação:** chips com nome + peso; botão de compra de runa; testar passes em conta limpa; scroll/footer; tabs.

**Missões:** `JanelaMissoes` 556×430 em x=472..1028. A aba ativa tem um retângulo amarelo que ultrapassa o botão de 252×30; a aba inativa é texto puro; `Resgatar (5 Gemas)` 138×36 quebra em duas linhas; `CAPÍTULO 3` minúsculo; muito espaço vazio. **Ação:** fundo do tab dentro dos limites, botão 160×36 ou texto “Resgatar 5”, 12–14px, footer.

**Pets:** `JanelaPets` 1010×480. `ViewportFrame` 72×72 com esfera e dois olhos; `ModelFactory.petVisual` não é usado; nomes longos quebram; checkboxes 20×20 sem check; 3 botões 321×40 no rodapé. **Ação:** usar `petVisual` + `CurrentCamera`; auto-enquadrar; cards 120×120 com ícone/contagem; painel de detalhe com stats; check com `ImageLabel`; footer com padding.

**Poções:** `JanelaPocoes` 900×462. `Frascos` 893×180 com fundo cinza-claro e uma linha 885×28 sem botão; 6 botões 440×52 com texto 12px; preços sem ícone; “Ativos” vazio. **Ação:** cards com arte, contagem, timer, `Comprar`/`Usar`; fundo escuro; 14px; seção de ativos.

**Presentes:** `JanelaPresentes` 500×400. “Libera em” sem tempo; `Resgatar` sem texto; fundo cinza-claro. **Ação:** countdown real (`2h 13m`), botão “Resgatar”/“Em 2h”, estado desabilitado, tema escuro.

**Roleta:** `AetherRoleta` 570×600. Estilo creme/marker; 5 fatias pastel; todos os chips “+10%”; preços “R$ 19 · 49 · 149 (em breve)” em botões ativos. **Ação:** adotar `ui_06_RoletaSorte.png`: 8 fatias com nomes/ícones, rim dourado, pointer, “GIRAR GRÁTIS”, timer 24h, tickets; odds reais; sem “em breve” em botão ativo.

**Admin:** `JanelaAdmin` 876×495. Aba ativa verde; 8 linhas 856×32 com 12px; ações destrutivas sem cor; nota de dev. **Ação:** grupos Jogador/Mundo/Itens, ícones, 14px, confirmação para resetar/esvaziar, esconder nota, footer de status.

**Config:** `JanelaConfig` 380×365; 3 botões roxos 340×42; compacto. **Ação:** recoloriar para dourado/azul, 14px, manter.

---

## 4. Etapa A — correções imediatas (sem arte nova)

Prioridade: **P0** = bloqueia gameplay; **P1** = quebra a apresentação; **P2** = polimento.

| ID | P | Onde | Ação | Aceite |
|---|---|---|---|---|
| A1 | P0 | `EggHatchController` L402-404/L837-839; `PortalController` L30-32/L136-140; `Hud` L932-934/L3421-3423/L3569-3571 | Criar `WorldRefs.estacoes()` e trocar os 6 call sites | Viewport do ovo criado; portal teleporta; HUD de estação funciona |
| A2 | P0 | `ModelFactory.ovoVisual` L3810-3817; `WorldBuilder` L487-502 | Ancorar o visual, assentar no `PontoOvo`, billboard 4×1,2 com `Adornee` | Ovo parado após 60 s; billboard no ovo |
| A3 | P0 | `WorldBuilder.povoarCristais` L403-457; `ModelFactory.assentar` | `Nucleo` como `PrimaryPart`; `PivotTo` no nó; visual centrado; anel verde | Distância XZ <1 stud; prompt no mesh; anel visível |
| A4 | P0 | `ModelFactory.ferramenta` L2539-2583 | `Tool.Grip` por tier; pivô no cabo; testar 5 ferramentas | Nenhuma arma atravessa o rosto; cabo na mão |
| A5 | P0 | `GameServer` L1877-1980; `ModelFactory.meteorito` L3840-3853 | `CanQuery=true` após pousar; `PivotTo` no modelo; marca/HP | Clique e prompt causam dano |
| A6 | P0 | `MapaFixo.Estacoes` | Alinhar `3d_23` ao eixo da ponte; remover portal antigo; um plano de energia; teleporte no plano | Arco perpendicular; um plano; teleporte |
| A7 | P1 | `MapaFixo` | Praça 30×30 + `AroPraca` 31,5 + spawn visível + caminho | Spawn com praça/anel; sem fall |
| A8 | P1 | `Assets3D.aplicar` + `MapaFixo.Estacoes` | `assentar` após aplicar; escalar Forja/Santuário/Altar; escada | Bases no chão; altar alcançável |
| A9 | P1 | `MapaFixo.Arvore_*` | Reexibir procedural ou remover visual 3D até o lote 2 | Árvores visíveis |
| A10 | P1 | `BarreiraVIP` | Faixa de energia + placa/cadeado/prompt + caminho | Barreira não tapa o templo; compra visível |
| A11 | P1 | HUD | `Retencao.Fill` 218; mover `Botoes`; esconder `BtAdmin`; mover `Anuncio`; guia 13px | Sem overflow/sobreposição |
| A12 | P1 | Loja/Missões/Poções/Presentes | Chips com nome; botão de runa; tab dentro do limite; cards de frascos; countdown/botão | Nenhum texto vazio; sem corte |
| A13 | P1 | Pets | `petVisual` + `ViewportFrame.CurrentCamera`; check de 20×20 | Pet 3D no card/detalhe |
| A14 | P2 | Admin/Config | Grupos/ícones/perigo; recoloriar Config | Admin legível; Config no tema |
| A15 | P1 | QA | Conta limpa (passes/VIP), mobile/console, screenshot gates, `selene`/`stylua`/`luau-lsp`/`rojo build` | `[TESTE OK]` e `[HUD OK]` |

**Ordem de execução sugerida:** A1 → A2 → A3 → A4 → A5 → A6 (gameplay), depois A7–A10 (cena), A11–A13 (HUD), A14–A15 (polimento/QA).

---

## 5. Etapa B — lote 2 high-poly (10 refs novas)

As refs `3d_29..3d_38` já existem em `assets/refs-3d/` e ainda não têm modelo. Elas são o lote 2. Orçamento sugerido: **hero 10–15k tris / textura 2048**, **props 3–6k / 1024**, **uma MeshPart por asset** (com partes separadas só onde houver colisão/abertura). Pivô na base, Y-up, 1 unidade = 2 studs, como no lote 1.

| Slot | Ref | Destino | Tamanho alvo | Tris | Textura | Colisão | Qtd |
|---|---|---|---|---|---|---|---|
| B1 | `3d_29_SalaVIP` | Entrada da Sala VIP em z=-146; substitui a barreira | 12×16×6 | 12–15k | 2048 | colunas/escada; vão livre | 1 |
| B2 | `3d_30_CasaFerreiro` | Forja do hub; casa do ferreiro com forja/ bigorna | 18×14×16 | 12–15k | 2048 | paredes/chão; interior | 1 |
| B3 | `3d_31_Observatorio` | Marco da zona 3 (z≈690) | 12×24×12 | 12–15k | 2048 | torre/escada | 1 |
| B4 | `3d_32_TemploIlha` | Templo da zona 2 (z≈300); substitui/encima o Santuário | 20×16×20 | 12–15k | 2048 | escada/colunas; interior | 1 |
| B5 | `3d_33_IlhaFlutuante_M1` | Ilha do spawn/hub (opcional) | 40×18×40 | 10–12k | 2048 | topo; borda | 1 |
| B6 | `3d_34_IlhaFlutuante_M2` | Ilha da zona 2 | 40×18×40 | 10–12k | 2048 | topo; borda | 1 |
| B7 | `3d_35_PedraEstilizada` | Pedras da zona 1/2 | 4–6 | 2–3k | 1024 | sim | 12–20 |
| B8 | `3d_36_ConjuntoRochas` | Conjuntos de rocha | 6–8 | 3–4k | 1024 | sim | 8–12 |
| B9 | `3d_37_ArbustoEstilizado` | Arbustos do hub/zonas | 4–6 | 3–4k | 1024 | não | 30–40 |
| B10 | `3d_38_PosteArcano` | Postes de luz dos caminhos | 8–10 | 2–3k | 1024 | sim | 10–14 |

**Especificações transversais:**
- **Pivô:** base no chão (`minY=0`), frente para -Z; exportar FBX com `apply_transform`.
- **Escala:** 1 unidade = 2 studs; o modelo normalizado tem 2 studs; o slot define o `ScaleTo`.
- **Materiais:** PBR Roblox (`Metallic 0`, `Roughness 0.82`), textura PNG embutida; emissivos separados (`Neon`) para cristais/chamas.
- **Colisão:** `CanCollide=true` só no piso/paredes/colunas; detalhes `CanQuery=false`; `CanTouch=false`.
- **LOD/perf:** 1 MeshPart por asset; props com `CastShadow=false` quando pequenos; ilhas com topo colidível e borda `CanCollide=false`.
- **Integração:** nomear `3d_29_SalaVIP` etc.; tag `Estacao3D`/`Cenario3D`; atributo `Categoria3D`; slot em `MapaFixo.Estacoes`/`MapaFixo.Decoracao`; `Assets3D.aplicar`/`assentar`.
- **Dependência:** B1–B4 são hero e precisam de revisão de escala no mapa antes do bake final; B5/B6 mudam o layout do hub/zona 2 (decisão do usuário).

---

## 6. Etapa C — reconstrução dos HUDs com `assets/refs-ui/`

As seis refs (`ui_01_HUDPrincipal`, `ui_02_Loja`, `ui_03_MenuPets`, `ui_04_DiarioIndex`, `ui_05_Pocoes`, `ui_06_RoletaSorte`) são uma **linguagem visual diferente** do HUD atual: cartunesca, glossy, colorida, com contornos grossos, fontes arredondadas e cartões grandes. O HUD atual é escuro/dourado, fino e denso. Não é um ajuste de cor; é uma reconstrução.

### 6.1 Tokens de design (extraídos das refs)

| Token | Valor sugerido |
|---|---|
| Fundo | `#0B1026` / `#111936` |
| Card | `#5B4BC4` / `#3B2E8F` |
| Ouro | `#F5C542` / `#FFE08A` |
| Azul | `#3B82F6` / `#7DD3FC` |
| Verde | `#35C759` / `#86EFAC` |
| Vermelho | `#EF4444` / `#FCA5A5` |
| Rosa | `#EC4899` |
| Creme | `#F5E6C8` |
| Fonte | Fredoka One / Baloo 2 / Gotham Black; texto 14–18px, título 28–36px |
| Borda | 3–4px, contorno escuro + brilho interno |
| Raio | 18–24px |
| Sombra | `UIStroke` + `ImageLabel` de brilho; sem blur pesado |

### 6.2 Layout do HUD (ref `ui_01`)

- **Topo:** 4 pílulas grandes — Ouro, Gemas, Multiplicador, Rebirth — em y=16, ~220×56 cada, com ícone 44px e valor 24px. O nível/XP do jogo não existe na ref: criar um card compacto `Nv.43` + barra XP 10px acima da Mochila ou sob as pílulas.
- **Base esquerda:** Mochila 220×64 com barra de capacidade; ícone de mochila.
- **Base centro:** 4 quadrados 86×86 — Pets, Loja, Diário, Poções — com ícone 40px, label 14px e badge de notificação.
- **Base direita:** Roleta da Sorte 150×100 verde, com badge “!”.
- **Secundários:** Presentes, Códigos, Tempo, Vender, Config e Admin não cabem na ref. Decisão: menu “Mais” (grid 3×2) ou linha secundária acima da hotbar; o `Vender Agora` pode virar um botão contextual perto da mochila.
- **Guia/Buffs:** toasts compactos sob as pílulas (y=92), não uma barra fixa; o alerta entra em y=140 com fila.
- **Responsivo:** 16:9 (1485×706), 4:3 e mobile; ancorar as pílulas no topo, ações no rodapé, respeitar PlayerList (x>1265, y<160) e hotbar (centro inferior).

### 6.3 Telas

| Tela | Ref | Mudança |
|---|---|---|
| Loja | `ui_02_Loja` | Card 3×2 com tabs Gamepasses/Poções/Moedas; cards 300×220 com ícone, nome, preço e botão verde; coroa no topo; scroll para os 11 passes; runas em tab própria. |
| Pets | `ui_03_MenuPets` | Grid 4×3 à esquerda (cards 120×120, contagem, check), detalhe 300×420 à direita com `ViewportFrame` 260×220, nome, 5 estrelas, stats, `EQUIPAR MELHORES` verde, `FUSÃO` vermelho; tabs Todos/Lendários/Raros/Equipados. |
| Diário | `ui_04_DiarioIndex` | **Decisão:** a ref é um índice de coleção (24/36 descobertos, grid, locks, tabs Pets/Cristais/Raros/Segredos), não um log de missões. Renomear o atual para “Missões” e criar o “Diário” de coleção, ou unificar as abas. |
| Poções | `ui_05_Pocoes` | Card roxo, tabs Todas/Sorte/Dano/Ouro/XP, contador 48/100, cards 240×280 com garrafa, contagem, timer e `COMPRAR`/`USAR`. |
| Roleta | `ui_06_RoletaSorte` | Card roxo/dourado, roda de 8 fatias com nomes/ícones, rim dourado, pointer, `GIRAR GRÁTIS`, timer 24h, tickets Lendário 1%/Épico 6%; odds reais; não usar “em breve” em botão ativo. |
| Presentes | — | Reestilizar no mesmo tema; countdown e botão reais. |
| Admin/Config | — | Admin com grupos/perigo; Config dourado/azul. |

### 6.4 Acessibilidade e QA visual

- Contraste ≥4.5:1 para texto pequeno; ≥3:1 para títulos grandes; não usar só cor para estado (owned/locked/disabled).
- 14px mínimo em labels; 16–18px em botões; 24–32px em títulos.
- Estados hover/press/disabled/gamepad; `Selectable` e `SelectionImageObject`.
- Testar em 1485×706, 1280×720, 1024×768 e 390×844; sem corte de texto, sem sobreposição com PlayerList/hotbar.
- Animações curtas (0.15–0.25s) e `ReducedMotion` para a roleta.

---

## 7. Dúvidas, riscos e decisões pendentes

1. **Layout do HUD:** adotar a ref `ui_01` (4 pílulas + 4 ações + Mochila + Roleta) ou manter o layout atual e só reestilizar? A ref muda a arquitetura de informação e não tem nível/XP, Presentes, Códigos, Tempo, Vender, Config e Admin. **Decisão necessária antes da Etapa C.**
2. **Diário vs Missões:** a ref `ui_04` é um índice de coleção, mas o botão “Diário” atual abre missões. Criar duas telas, renomear ou unificar?
3. **Loja:** manter os 11 passes (scroll) ou reduzir para os 6 da ref? Validar o `ADQUIRIDO` em conta limpa; a conta de dev pode ter todos.
4. **Pets:** 33 pets no grid; usar 1 viewport de detalhe + ícones 2D nos cards (recomendado) ou 33 viewports (caro)? O `petVisual` tem 12 modelos para 13 nomes; há nomes sem modelo dedicado.
5. **Lote 2:** modelar as 10 refs no pipeline Hunyuan (high-poly) ou manual? O orçamento de 10–15k por hero é maior que o lote 1 (~3k); o total pode passar de 200k tris com o mapa atual. Definir budget mobile.
6. **Spawn:** usar `3d_33_IlhaFlutuante_M1` como ilha/praça (muda o layout e as coordenadas do Blueprint) ou construir uma praça modular no gramado atual?
7. **Portal:** remover o portal antigo (e mover o volume de teleporte) ou manter os dois? O antigo tem a lógica de teleporte; o novo é visual.
8. **VIP:** o `3d_29` é um **gate** com escadaria, não uma sala; construir o interior/lounge atrás dele ou usar só como entrada?
9. **Árvores:** o lote 2 não inclui uma árvore; usar as árvores do `3d_33` (pinheiros) e criar um asset de árvore, ou restaurar as procedurais?
10. **Performance:** 404 filhos, ~2.980 BaseParts, 34 clusters, 52 árvores, 33 pets, 36 assets; o lote 2 + viewports pode estourar mobile. Precisa de orçamento e streaming/LOD.
11. **Conta de teste:** a auditoria usou a conta de dev (admin, todos os passes). Loja/VIP/quests precisam de conta limpa para validar.
12. **Commit/publish:** as mudanças do mapa continuam não commitadas; a auditoria não alterou o mapa. O próximo passo é aprovar o plano e dividir o commit (assets, código, mapa) antes do publish.

---

## 8. O que não foi feito (respeitando o modo auditoria)

- Nenhum script foi editado.
- Nenhuma instância do `MapaFixo` foi alterada em Edit; o Play foi encerrado e o Studio está em Edit.
- Nenhum commit, push ou publish.
- As capturas limpas de viewport via MCP ficaram no chat; o MCP não salvou os PNGs em disco. As imagens em `debug_screenshots/auditoria_v2/` são as capturas 16:9 da janela do Studio.

## 9. Próximo passo recomendado

1. Usuário revisa este relatório e responde às decisões 1–9 (principalmente HUD, Diário, Loja, spawn/VIP).
2. Aprovar a Etapa A P0 (A1–A6) para uma sessão de correção funcional, com prints antes/depois.
3. Em paralelo, fechar as especificações do lote 2 (B1–B10) e a ordem de modelagem.
4. Só depois da Etapa A validada, iniciar a Etapa C (HUD) com as refs e uma conta limpa.
