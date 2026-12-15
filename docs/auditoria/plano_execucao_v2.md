# Plano Técnico de Execução — Aether Forge v2

- **Data:** 14/12/2026
- **Modo:** auditoria e preparação. **Nenhum script do jogo foi alterado, nenhuma instância do `MapaFixo` foi editada e não houve commit, push ou publish.**
- **Evidência principal:** `docs/auditoria/auditoria_v2.md` (auditoria visual e de UX) e `docs/auditoria/recortes_lote2.md` (pacote do lote 2).
- **Prints:** `debug_screenshots/auditoria_v2/` (12 capturas 16:9 da janela do Studio) + `lote2_contato_escuro.png`, `lote2_contato_xadrez.png` e `lote2_fundo_preso.png`. As capturas limpas de viewport feitas via MCP ficaram anexadas no chat da auditoria.
- **Estado do repositório:** a arquitetura híbrida (`MapaFixo` + `Assets3D`) continua **não commitada**. O último commit é `ca27e5f` (pipeline de rigging, local, não pushado). O `Publish` segue pendente.

---

## 0. Resumo executivo

1. **Pacote do lote 2 pronto:** `assets/ref_lote2.zip` com **15 PNGs** recortados, 10,78 MB, sem os 36 antigos. Os 15 recortes passaram em alpha de borda, fundo preso e halo real; as 6 referências de UI estão em `assets/refs-ui/`.
2. **Auditoria da segunda passada confirma os P0:** path `AetherForge.Estacoes` vs `MapaFixo.Estacoes`; ovo sem âncora e `PontoOvo` dentro do pedestal; cristal visual longe do nó; `Tool.Grip` identidade; meteoro `CanQuery=false`; portal 3D com yaw interno de ~35,7° e peças antigas colidindo; spawn sem praça visível.
3. **Ordem de execução:** **Etapa A** (P0 funcionais) → **Etapa B** (cena e substituições v2) → **Etapa C** (HUDs) → **Etapa D** (lote 2 high-poly). A Etapa B não deve começar antes de A1–A6, porque o portal, os ovos e os cristais precisam de um runtime estável para validar o resto.
4. **Decisões pendentes** no fim do documento (HUD, Diário, Loja, spawn, VIP, portal, orçamento do lote 2). Sem essas decisões, a Etapa C e o lote 2 ficam bloqueados.

---

## 1. Pacote de referências do lote 2

### 1.1 O que foi entregue

- **Recortes:** `assets/refs-3d-nobg/` com os 15 PNGs do lote 2.
- **Pacote Colab:** `assets/ref_lote2.zip` — **15 entradas**, `testzip()` OK, **10,78 MB**.
- **Verificação:** `docs/auditoria/recortes_lote2.md` com tabela por arquivo (transparência, borda, fundo preso, halo, bbox e SHA-256).
- **Ferramentas:** `tools/limpar_refs_2d.py` foi ajustado para remover também o fundo preso dentro da silhueta (vão de arco, janelas, espaços entre colunas) e para corrigir pixels de borda que ainda estivessem com a cor do fundo. `tools/verificar_recortes.py` foi adicionado para conferir os 15.
- **Referências de UI:** `assets/refs-ui/` tem **6 PNGs** 1344×756: `ui_01_HUDPrincipal`, `ui_02_Loja`, `ui_03_MenuPets`, `ui_04_DiarioIndex`, `ui_05_Pocoes`, `ui_06_RoletaSorte`.

### 1.2 Resultado da conferência

```
OK: 15 recortes com alpha limpo, sem fundo preso e sem halo real.
```

- **Borda alpha = 0** em 15/15.
- **Fundo preso = 0** em 15/15 (o vão do `3d_29_SalaVIP`, as janelas do Observatório e os vãos do Templo/Altar/Santuário ficaram transparentes).
- **Halo real = 0** em 15/15 (teste conservador: pixel semitransparente com a cor da moldura encostado em objeto de outra cor).
- **Inspeção visual:** contatos em fundo escuro e xadrez, sem orla cinza. Os PNGs têm 1024×1024 e alpha real; o objeto não toca a borda.

### 1.3 O que **não** entra no ZIP

- Os 36 recortes antigos de `assets/refs-3d-nobg/` não entram.
- As 6 referências de UI não entram (o Colab do lote 2 usa apenas as 15 imagens 3D).
- Nenhum script, `.rbxm` ou textura.

---

## 2. Portais e Pontes

### 2.1 O que está no mapa hoje

O portal não é uma peça única: é um conjunto de três Models por zona.

| Instância | Conteúdo | Estado |
|---|---|---|
| `Estacoes.ArcoPortal_1` | 16 filhos; `3d_23_Portal` + peças antigas | Visual novo + colisores invisíveis |
| `Estacoes.BarreiraPortal_1` | 5 filhos; `VeioPortal1`, `Montante1/2`, `Coroa1/2` | Plano de energia + montantes visíveis |
| `Estacoes.ArcoPortal_2` / `BarreiraPortal_2` | Cópia em `z=450` | Tema magenta |

**O arco novo:** `3d_23_Portal` [MeshPart] `20,4 × 19,3 × 10,8`, posição `(0, 11,2, 150)` (e `450`), `Transparency=0`, `CanCollide=false`, `CanQuery=false`, `CFrame` com `rotY=0`.

**O portal antigo que aparece por baixo:**

- `BarreiraPortal_1.Montante1` e `Montante2` [Part] `1 × 17,8 × 1` em `(±1,6, 9,9, 150)`, `Material=Metal`, `Transparency=0`, `CanCollide=true`, `CanQuery=true`. São **dois montantes metálicos visíveis dentro do vão do arco novo**.
- `BarreiraPortal_1.VeioPortal1` [Part] `1,8 × 16,6 × 0,6` em `(0, 9,3, 150)`, `Material=ForceField`, `Color=(0,24, 0,90, 0,86)`, `Transparency=0,55`, `CanCollide=true`. É o plano de energia ciano; no arco novo ele aparece deslocado/estreito.
- `ArcoPortal_1.Pilar1` e `Pilar2` [Part] `15 × 3 × 3` em `(±8, 8,5, 150)`, `Transparency=1`, `CanCollide=true`, `CanQuery=true`. São **paredes invisíveis** sob o arco; o jogador bate nelas.
- `ArcoPortal_1.Viga` [Part] `19 × 2,6 × 3,4` em `(0, 18,5, 150)`, `Transparency=1`, `CanCollide=true`. É uma viga invisível no topo.
- `BasePilar1/2`, `Capitel1/2`, `Chave`, `Cristal1/2`, `Runa1/2 Interna/Externa`, `VigaAlta`: `Transparency=1`, `CanCollide=false`; são resíduos do portal procedural.
- O `3d_23_Portal` tem `CanCollide=false` e `CanQuery=false`; ele é **só visual**. A colisão e o teleporte ainda dependem das peças antigas.

**Por que o arco está na diagonal:** o `CFrame` do MeshPart está com `rotY=0`, mas a **geometria interna do mesh** foi modelada girada ~35,7° em relação ao eixo da ponte (o mesmo yaw de pivô dos 36 templates de `Assets3D`). O `Assets3D.aplicar` preserva o pivô; o resultado é o arco diagonal, com uma perna sobre a mureta e a outra no caminho. A ponte e os `Pilar1/2` antigos estão alinhados em `x=±8`; o mesh novo é que está torto.

**Tema atual:** Mundo 1 ciano `(0,24, 0,90, 0,86)`; Mundo 2 magenta `(0,67, 0,35, 1,00)`. As cores já existem no `VeioPortal` e nas `Coroa`, mas o arco de pedra é o mesmo cinza nas duas zonas e não tem placa/runas temáticas.

### 2.2 Correção proposta

1. **Corrigir o yaw:** girar o `3d_23_Portal` em `-35,7°` em Y (`CFrame.Angles(0, math.rad(-35.7), 0)`) ou corrigir o pivô do template no Blender. Validar com a ponte: o arco deve ficar perpendicular ao eixo `Z`, com a passagem central em `x=0`.
2. **Limpar o portal antigo:** remover `Pilar1/2`, `Viga`, `VigaAlta`, `BasePilar*`, `Capitel*`, `Chave`, `Cristal*`, `Runa*` e `Montante*`. Manter **um único** `VeioPortal` `8 × 12 × 0,2` no centro do arco, `CanCollide=false`, `CanQuery=false`, `CanTouch=true`, e um volume de teleporte `8 × 12 × 6` atrás dele (ou usar o `GatilhoZona` existente, 14×12×4 em `z=150/450`).
3. **Um teleporte por zona:** o `PortalController` deve usar o resolvedor `WorldRefs.estacoes()` (ver A1) e o volume novo; não manter dois volumes (o antigo `BarreiraPortal` e o `GatilhoZona`).
4. **Tema por zona:** Mundo 1 = ciano/azul; Mundo 2 = magenta/roxo. Aplicar:
   - `Color3` de tint no MeshPart (multiplica a textura) ou `SurfaceAppearance` com textura tingida;
   - runas/neon `Color3.fromRGB(60, 230, 220)` (Z1) e `(170, 90, 255)` (Z2);
   - partículas/`PointLight` na cor da zona;
   - placa `MUNDO 2` acima do arco, com seta;
   - chão do portal com um decal circular discreto (não um bloco neon).
5. **Colisão:** o arco visual pode ser `CanCollide=false`; a colisão deve ser duas colunas finas nas laterais e uma viga no topo, fora do vão central. Não usar `Pilar1/2` de 15 studs.

### 2.3 Aceite

- O arco fica perpendicular à ponte; a passagem central tem ≥8 studs livres.
- Não há montantes metálicos nem paredes invisíveis dentro do vão.
- Atravessar o `VeioPortal` teleporta para a zona 2 (e volta).
- O plano de energia é único e central; as cores são distintas por zona.
- O `PortalController` não depende de `AetherForge.Estacoes`.

---

## 3. Estações e marcadores indesejados

### 3.1 Quadrados brancos sob MesaGear, ForjaArcana e MaquinaFusao

Os quadrados **não são Parts separadas**: são a base clara embutida nos meshes v1.

| Estação | Mesh v1 | Base visível | Parts invisíveis | Correção |
|---|---|---|---|---|
| MesaGear | `3d_01_MesaGear` `6,9×4,2×4,1` | Plinth branco do mesh | `TampoCentral` 5,4×0,2×5,4 e `Painel` 4,8×3,8×0,3 (`CanCollide=true`) | Substituir pelo `3d_01_MesaGear_v2`, assentar pela base e remover o pad invisível |
| ForjaArcana | `3d_02_ForjaArcana` `14,1×15,1×15,0` | Pedra/plinth branco do mesh | `Corpo` 4,2×6,2×6,2 e `BigornaFace` (`CanCollide=true`) | Substituir pelo `3d_02_ForjaArcana_v2`, apoiar direto na grama; o v2 não tem a pedra de base |
| MaquinaFusao | `3d_07_MaquinaFusao` `12,7×9,9×5,5` | Base clara do mesh | `PilarFusao1..4` 2×7×2 (`CanCollide=true`) | Substituir pelo `3d_07_MaquinaFusao_v2`, assentar e usar um collider de base |

**ForjaArcana:** a “pedra de base” é o plinth do v1. O v2 é uma forja/chaminé limpa, sem a laje; ao trocar, a forja deve ficar com a base em `y≈1,0` (topo da grama), sem flutuar. Se o v2 ainda tiver uma base, ela deve ser enterrada 0,05–0,1 stud ou removida no Blender.

**MesaGear:** o mesh v1 é um banco de jardim com cristal, não uma bancada de gear. O v2 é a bancada correta. Substituir **o mesh**, não só escalar o v1.

### 3.2 Círculos verdes com pedras e blocos neon

Eles **não estão no `MapaFixo` híbrido**. Vêm do caminho clássico:

- `ModelFactory.jazida` cria `VeioBase` (cilindro neon) + `Cristal1..4` (Neon verde) + 6 pedras.
- `WorldBuilder` clássico L910–930 cria a pasta `Jazidas` e distribui os cristais (L932+).
- No modo híbrido, `MapaFixo` não tem `Jazidas`; o place clássico/publicado ainda tem.

**Decisão de arte:** não reaproveitar o cilindro neon. A jazida deve ser um conjunto natural:

- 3–5 pedras (`3d_35_PedraEstilizada`/`3d_36_ConjuntoRochas`) em volta de 3–4 cristais 3D;
- um decal circular verde/azul no chão, 8–10 studs, `Transparency=0,6`, `CanCollide=false`, `CanQuery=false`, apenas como leitura;
- nenhum bloco/cylinder Neon vertical;
- `CollectionService` tag `Jazida` para o servidor;
- 9 jazidas no total (3 por zona), com 2–4 cristais cada.

No caminho clássico, remover `VeioBase`/`Cristal1..4` ou esconder atrás de uma flag `USAR_JAZIDA_3D`. No híbrido, criar `MapaFixo.Jazidas` com os 9 conjuntos e usar `AetherForge.Cristais` apenas para o runtime.

### 3.3 Círculo vermelho/laranja no canto da ilha

Vem do `WorldBuilder` clássico L866–908:

- `MarcasMeteoro` com `MeteoroMarca*` (cilindro Neon `(255,110,90)`, `Transparency=0,72`, raio `met.Raio*2`);
- `MeteoroAro*_*` (24 blocos tangentes Neon `(255,150,120)`, `Transparency=0,45`).

O `MapaFixo` híbrido não tem esses objetos; eles aparecem no place clássico. **Correção:** remover o cilindro e os 24 blocos; usar:

- um decal de queimado no chão (raio 10–14, alpha 0,5) quando o meteoro estiver ativo;
- 8–12 pedras pequenas em volta do impacto;
- um anel de brasas `ParticleEmitter`/`PointLight` temporário, não geometria Neon permanente;
- limpar a marca 10 s após o meteoro ser destruído.

### 3.4 Círculo de spawn inicial (deve ficar invisível)

No clássico, `WorldBuilder` L1886–1909 cria `PracaCentral` (cilindro de pedra raio 30) e `AroPraca` (cilindro de metal raio 31,5, `Transparency=0`). No híbrido, **`PracaCentral` e `AroPraca` não existem**; `SpawnAether` é invisível (`8×1×8`, `Transparency=1`, `CanCollide=false`).

**Decisão:** o spawn não deve ter um círculo neon visível. Construir uma praça natural:

- piso de pedra 30×30 em `(0,1,0)`, com tiles/paralelepípedo;
- 4 lanternas (`3d_38_PosteArcano`), 2 bancos e uma placa “MUNDO 1”;
- `SpawnAether` invisível no centro, `CanCollide=false`, `CanQuery=false`;
- nenhum `AroPraca`/`PracaCentral` visível; se o clássico for usado, definir `Transparency=1` no aro e manter só a colisão do piso;
- `PisoResgate` invisível em `y=-55` como rede de segurança, com `Touched` + fallback por `Y`.

### 3.5 Escalas e grounding

| Estação | Atual (bbox) | Alvo | Ação |
|---|---|---|---|
| MesaGear | 6,9×4,2×4,1 | **9,5×5,8×6,5** | `ScaleTo` ~1,38 e assentar; substituir pelo v2 |
| ForjaArcana | 14,1×15,1×15,0 | **10,5×11,2×11,2** | `ScaleTo` ~0,74; remover plinth; assentar |
| MaquinaFusao | 12,7×9,9×5,5 | **14,0×10,9×6,1** | `ScaleTo` ~1,10; assentar; collider de base |
| SantuarioEter | 25,7×34,1×24,8 | **18×24×18** | Substituir pelo `3d_08_SantuarioEter_v2`; assentar |
| AltarRebirth | 5,3×2,7×5,6 | **6×3×6** | Assentar no piso do pavilhão; adicionar escada/rampa |

Regra: `ModelFactory.assentar(visual, posicaoDoSuporte)` depois de cada `Assets3D.aplicar`; a base do mesh deve ficar a ±0,05 do chão. Não usar o centro da bbox como referência de chão.

---

## 4. Colisões, escalas e Sala VIP

### 4.1 `3d_03_AltarRebirth` flutuando e sem colisão

**Estado:** `3d_03_AltarRebirth` [MeshPart] `5,3×2,7×5,6` em `(-8, 6,6, -91,7)`, `minY=5,29`; o piso do `SantuarioRebirth` fica em `y≈5,25`; o `AltarRebirth` invisível `6×1×6` está em `y=3,3`; o `SantuarioRebirth` tem `25,7×34,1×24,8` e não tem escada/rampa visível.

**Problema:** o altar está no piso elevado do pavilhão, mas o jogador não vê como subir; o prompt está numa Part invisível 2 studs abaixo do altar; o mesh pode ser `CanCollide=true`, mas a base é fina e o altar “flutua” visualmente.

**Correção:**

1. Assentar o altar no piso do pavilhão (`minY` = piso + 0,02) e manter `CanCollide=true`.
2. Adicionar uma escada/rampa de 3–4 degraus (1,2 studs de altura cada) do gramado até o piso, alinhada ao eixo `-Z` do santuário.
3. Mover o prompt para o mesh visível ou para uma Part `AltarTopo` `6×0,3×6` no topo, `CanCollide=false`, `CanQuery=true`.
4. Adicionar um `BillboardGui` “ALTAR DE REBIRTH” a 3,5 studs acima do altar, `Size=220×64`, `MaxDistance=40`.
5. Quando o rebirth estiver disponível, um feixe/anel discreto; quando não, sem efeito.

### 4.2 MesaGear

- O mesh `3d_01` é `CanCollide=false`; a colisão é `TampoCentral` 5,4×0,2×5,4 e `Painel` 4,8×3,8×0,3, invisíveis, `CanCollide=true`.
- **Correção:** definir o mesh (ou um collider `7×4×7`) como `CanCollide=true` e `CanQuery=true`; remover `TampoCentral`/`Painel`; assentar; escalar para 9,5×5,8×6,5; substituir pelo v2.

### 4.3 MaquinaFusao

- O mesh `3d_07` é `CanCollide=false`; a colisão são `PilarFusao1..4` 2×7×2 em `y=4,8`, invisíveis, `CanCollide=true`/`CanQuery=true`; `DeckFusao` 12,2×0,3×12,2 é transparente.
- **Correção:** remover os 4 pilares invisíveis; criar `BaseFusao` 12×1×10 `CanCollide=true`; definir o mesh `CanCollide=true` no corpo; assentar; escalar 1,10; substituir pelo v2.

### 4.4 Barreira invisível da Sala VIP

**Estado:** `Estacoes.BarreiraVIP` é uma Part `9×8,4×0,6` em `(0, 6,8, -146,3)`, `Color=(1,0,82,0,18)`, `Material=Neon`, `Transparency=0,45`, `CanCollide=true`, `CanQuery=false`. A entrada do `SantuarioVIP` é um vão de 9 studs entre `ParedeFrontalA/B` (2×10,6×0,5 em `x=±5,5`), com `Lintel` 9×2,6×0,5 em `y=12,1`, `Limiar` 9×0,1×1 em `y=2,9` e `AncoraPorta` 9×8×0,2 invisível em `(0,6,4,-146,3)`. `PlacaVIPAncora` está em `y=38,1`, fora de vista.

**Problema:** a barreira é um plano âmbar translúcido que tapa o vão; não tem placa, cadeado, preço ou feedback de compra. O jogador só descobre que é VIP quando bate.

**Correção:**

1. Remover a `BarreiraVIP` âmbar.
2. Posicionar `3d_29_SalaVIP` como portal de entrada, escala **11×12×5**, base em `y=2,9`, frente para `-Z`, centralizado em `x=0`, `z=-146,3`. O vão interno do gate (após o recorte) fica livre.
3. Criar `PortaVIPColisor` `9×8×0,4` no vão, `CanCollide=true`, `CanQuery=false`, `Transparency=1`, no grupo `BarreiraVIPGrupo`; para VIP, `CanCollide=false` e o gate abre (tween de rotação/translação) ou some.
4. Criar `PlacaVIP`/`BillboardGui` “SALA VIP” a 3,5 studs acima do lintel, `Size=260×72`, `MaxDistance=50`; mover `PlacaVIPAncora` para `y=12` e usá-la como `Adornee`.
5. Adicionar `ProximityPrompt` “Entrar na Sala VIP” no gate, `MaxActivationDistance=14`, `ObjectText="Sala VIP"`, `ActionText="Abrir"`; se o jogador não for VIP, abrir a Loja de VIP/Game Pass com preço e descrição.
6. Construir o interior/lounge atrás (o `3d_29` é um **gate**, não uma sala): piso, 2 sofás, baú VIP, balcão e iluminação. Se não houver interior, usar o gate como entrada para uma sala já existente.

### 4.5 Spawn e `PisoResgate`

- `SpawnAether` invisível `8×1×8` em `(0,2,0)`, `CanCollide=false`, `CanQuery=true`.
- `PisoResgate` `900×2×1000` em `(0,-55,250)`, `Transparency=1`, `CanCollide=false`, `CanTouch=true`.
- **Correção:** praça visível 30×30 em `(0,1,0)` (ver 3.4); spawn invisível no centro; queda detectada por `Humanoid.StateChanged`/`Heartbeat` (`RootPart.Position.Y < -40`) e teleportada para o spawn; `PisoResgate` mantido como rede, com `Touched` + `CanTouch=true`; testar queda a partir da borda.

---

## 5. Cristais, árvores e meteoro

### 5.1 Cristais: spawn abundante sem colisão com estruturas

**Estado:** `AetherForge.Cristais` tem 34 clusters (12/10/12), 9 jazidas, distribuição em anel de 6–16 studs; cada cluster tem um `Nucleo` invisível 2×2×2 com `ProximityPrompt` nativo; o visual 3D pode ficar 16,8 studs na horizontal e 12,7 na vertical longe do nó; não há `Jazidas` no `MapaFixo` híbrido.

**Correção:**

1. **Reduzir a cota:** 24–27 clusters (Z1 10, Z2 7, Z3 7) em vez de 34. A densidade atual polui o hub e dificulta a leitura.
2. **Nó = PrimaryPart:** definir `Nucleo` como `PrimaryPart` do cluster e posicionar o cluster com `PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, rot, 0))`.
3. **Visual centrado:** o mesh do cristal deve envolver o `Nucleo`; assentar pela base do mesh, não pelo centro da bbox. A distância XZ entre o centro do mesh e o nó deve ser **<1 stud**.
4. **Validação de espaço:** antes de spawnar, usar `workspace:GetPartBoundsInBox` com `OverlapParams` contra `MapaFixo` (exceto chão), `AetherForge.Cristais` e estações; exigir ≥4 studs de estruturas e ≥8 studs de outro cluster; raycast para o chão.
5. **Prompt no mesh visível:** `ProximityPrompt` no MeshPart (ou em uma Part 2×2×2 no centro visual), `MaxActivationDistance=20`, `HoldDuration=0,2`, `ActionText="Extrair"`, `ObjectText="Cristal"`, `UIOffset=(0,80)`; `ClickDetector` no mesh com `CanQuery=true`. Aumentar o alvo de clique, não só o texto.
6. **Anel verde:** usar um `Decal`/Part chato 8–10 studs, `Transparency=0,6`, `Material=Neon`, cor da zona, `CanCollide=false`, `CanQuery=false`; não usar cilindro/bloco neon. O anel é leitura, não colisão.
7. **Colisão:** o cristal visual pode ser `CanCollide=false`; a colisão deve ser o `Nucleo`/uma Part 2×2×2 no centro, para o jogador não atravessar. Não criar colisão nas folhas/pedras decorativas.
8. **Config:** `Config.Extrator.Raio=20`; `Config.Zonas[i].Cristais` = 10/7/7; `Meteoro` etc. inalterados.

### 5.2 Árvores: variação de posição, rotação e escala

**Estado:** 52 `Arvore_*` no `MapaFixo`; todas as partes procedurais (`Tronco*`, `Copa*`, `Raiz*`) estão `Transparency=1`; o `3d_28_ArvoreCristal` mede `1,1×1,0×1,0` e está enterrado em `y≈-5,1`. O mapa não tem árvores visíveis.

**Correção:**

1. Usar o `3d_28_ArvoreCristal` como base, escala **2,5–3,0** (resultado 2,75–3,0 studs de altura? O template tem 2 studs; escala 2,5 = 5 studs). O alvo visual é **4–6 studs**.
2. Três variantes:
   - A: escala 2,4, copa verde-clara;
   - B: escala 2,8, copa verde-escura;
   - C: escala 3,2, copa azul-esverdeada.
3. Variação por instância: `ScaleTo` 0,85–1,15 da variante, yaw aleatório 0–360°, tilt ±4°, offset de posição 2–4 studs; manter a base no chão.
4. Reduzir de 52 para **36–40** árvores; remover as que estão no hub, no portal, nas estações e nos caminhos; manter 3 clusters por zona.
5. Se o `3d_28` não tiver silhueta de árvore, usar o procedural `ModelFactory.arvore` com as partes visíveis (tronco/copa) e o cristal 3D no topo; o procedural já tem variação de escala/cor. O lote 2 não inclui uma árvore nova; se precisar, entra no lote 3.
6. Não usar `Transparency=1` nas partes procedurais; se o visual 3D for aplicado, esconder o procedural **só** quando o mesh estiver visível e assentado.

### 5.3 `3d_26_Meteorito` não funciona

**Estado:** `ModelFactory.meteorito` clona `3d_26_Meteorito` (template `2,0×1,7×1,9`) e seta **todas** as partes `Anchored=true`, `CanCollide=false`, `CanTouch=false`, `CanQuery=false` (L3840–3854). O `GameServer` L1877+ escala, `PivotTo(CFrame.new(centro.X, 60, centro.Z))`, tweena `m.Position` até `tam/2+1`, depois seta `CanCollide=true` e adiciona `ClickDetector` (L1963) e `ProximityPrompt` (L1969), mas **nunca seta `CanQuery=true`**. O `ClickDetector` depende de raycast; o clique não funciona. O tween em `m.Position` também pode separar partes se o modelo não for um MeshPart único.

**Correção:**

1. `PivotTo` no **Model** (não `Position` no PrimaryPart) para manter as partes juntas.
2. Após a queda, setar `CanQuery=true` e `CanCollide=true` no MeshPart principal; `ClickDetector` e `ProximityPrompt` no mesh visível, não no PrimaryPart invisível.
3. Criar `MarcaMeteoro` no chão (decal de queimado, 12–14 studs) no ponto de impacto; `BillboardGui` de HP `METEORO ETÉREO 1000/1000` a 4 studs acima; `ProximityPrompt` “Minerar Meteoro” com `MaxActivationDistance=24`, `HoldDuration=0,3`.
4. Limpar o meteoro e a marca após 60 s; manter o buff de zona.
5. Testar o clique em 1ª e 3ª pessoa, com o `CanQuery` do mesh e do `Handle`; validar que o HP cai e as recompensas são entregues.

---

## 6. Ovos, pets e ferramentas

### 6.1 Área dedicada dos ovos

**Estado:** `Estacoes.Ovo_Pedra` (55 filhos), `Ovo_Cristalino` (66) e `Ovo_Cosmico` (90) em `(46, -79,7)`, `(-0,2, 208,0)` e `(-46, 520,3)`. O `PontoOvo` é `2×2×2` em `y=2,5`, `Transparency=1`, `CanCollide=false`; o `Pedestal` é `1,2×7,2×7,2` centrado em `y=1,6` (**topo em `y=5,2`**), então o `PontoOvo` está **dentro** do pedestal. O `VisualOvo` está ausente e o atributo `OvosVisuais` é `nil`. O `BillboardGui` fica no `Pedestal`, com `Adornee=nil`, `StudsOffsetWorldSpace=(0,10,0)` e `Size={9,0},{2,8,0}` — por isso o título aparece gigante e longe do ovo. Há dezenas de billboards/etiquetas no modelo.

**Correção:**

1. **Praça dos ovos:** em cada zona, uma área de 3 pads 8×1×8, com piso de pedra, 2 tochas e uma placa “OVOS”. Posições: Z1 em `(46, 1, -79,7)`, Z2 em `(-0,2, 1, 208,0)`, Z3 em `(-46, 1, 520,3)`.
2. **Pedestal baixo:** substituir o `Pedestal` 1,2×7,2×7,2 por um pedestal 6×1,2×6 (ou 6×1×6), com topo em `y=2,2`; o ovo fica em cima, não dentro.
3. **PontoOvo:** mover para o topo do pedestal + metade da altura do ovo; `PontoOvo` invisível, `CanCollide=false`, `CanQuery=false`; o `VisualOvo` deve ser ancorado (`Anchored=true`) em todas as BaseParts e assentado no `PontoOvo`.
4. **Visual:** clonar `ModelFactory.ovoVisual` (3d_04/05/06), `assentar` no topo, `ScaleTo` 1,0–1,2; adicionar uma cúpula de vidro/runas se necessário.
5. **Billboard:** `Adornee = PontoOvo` ou o `VisualOvo`; `StudsOffsetWorldSpace=(0,3,5,0)`; `Size=UDim2.fromOffset(220,64)`; `MaxDistance=40`; texto “Ovo de Pedra” + preço + botão; remover etiquetas duplicadas.
6. **Prompt:** `ProximityPrompt` no pedestal, `MaxActivationDistance=14`, `ActionText="Abrir"`, `ObjectText="Ovo de Pedra"`; `ClickDetector` no visual.
7. **Modal:** `EggHatchController` deve usar `WorldRefs.estacoes()`; criar o `ViewportFrame` no `Palco` (588×388), clonar o **visual do ovo** (não o pedestal) e enquadrar com `cf.Position + Vector3.new(size.X*0.45, size.Y*0.25, size.Magnitude*1.45)`.

### 6.2 Animação de eclosão

**Estado:** `ClientAnimationController.client.luau` L147–159 lê os atributos `Eclodindo`/`Aberto` e anima o ovo; não há inclinação lateral. O `EggHatchController` abre o `OvoModal`, mas o `Palco` fica vazio porque procura `AetherForge.Estacoes`.

**Correção:**

- Enquanto `Eclodindo`:
  - `CFrame` do visual: `base * CFrame.Angles(0, 0, math.rad(math.sin(t * 10) * 8))` (inclina ±8° para os lados);
  - shake de posição: `Vector3.new(math.sin(t*18)*0,15, 0, math.cos(t*15)*0,15)`;
  - escala pulsante: `1 + 0,06 * math.sin(t*12)`;
  - partículas/faíscas na cor do ovo e som de casca.
- Aos 2,5 s, setar `Aberto=true`, parar o tilt, abrir a casca (duas metades) e spawnar o pet.
- O servidor é a autoridade: `Eclodindo=true` por 2,5 s, depois `Aberto=true`; o cliente só anima.
- Se o jogador sair, resetar os atributos e o visual.

### 6.3 Pets no mundo e nos `ViewportFrame` do menu

**Estado:** o `GameServer` spawna pets em `AetherForge.Pets` via `ModelFactory.petVisual` (12 modelos para 13 nomes); após o `Builder.build()` manual da auditoria, `AetherForge.Pets` ficou vazio. No menu, `Hud.montarRetratoPet` desenha uma esfera colorida com dois olhos; o `ViewportFrame` 72×72 nunca recebe o modelo 3D.

**Correção:**

1. **Mundo:** garantir que `GameServer` crie `AetherForge.Pets` no join e que os pets sigam o jogador com `AlignPosition`/`BodyPosition` ou `CFrame` interpolado; validar 8 pets equipados, animação Idle/Move e colisão desligada.
2. **Menu:** usar `ModelFactory.petVisual(nome)` no painel de detalhe (300×420) com `ViewportFrame` 260×220 e `CurrentCamera` própria; auto-enquadrar com `cf.Position + Vector3.new(size.X*0.45, size.Y*0.25, size.Magnitude*1.45)`.
3. **Cards:** 33 `ViewportFrame` de 72×72 é caro; renderizar **thumbnails 2D** uma vez (ou usar um único viewport compartilhado) e mostrar o 3D só no detalhe. Cards 120×120 com ícone, nome, raridade, contagem e checkbox.
4. **Dados:** 5 estrelas, stats, `EQUIPAR MELHORES` e `FUSÃO`; tabs Todos/Lendários/Raros/Equipados; checkbox 20×20 com check visível.
5. **Nomes sem modelo dedicado:** `ModelFactory.petVisual` tem 12 modelos para 13 nomes; criar um fallback por raridade ou um modelo genérico.

### 6.4 Grip das ferramentas (especialmente `3d_14_ManoplaEstelar`)

**Estado:** `ModelFactory.ferramenta` L2539–2583 clona `3d_11..3d_15`, renomeia o `PrimaryPart` para `Handle`, cria um **Attachment** `Grip` em `(0,0,0)` e escala 2,2, mas **não define `Tool.Grip`/`GripPos`**. No runtime, `Tool.Grip=identity`; a `3d_15_NucleoSingularidade` aparece como uma besta horizontal atravessando o peito/rosto. A `3d_14_ManoplaEstelar` tem template `1,2×0,9×2,0` (eixo longo em Z).

**Correção:**

1. Adicionar uma tabela `GripCFrame` por tier em `GameConfig.Gear`:
   - `3d_11_ExtratorEnferrujado`: `CFrame.new(0, -0,2, 0,4) * CFrame.Angles(math.rad(-20), math.rad(180), 0)`;
   - `3d_12_BrocaQuartzo`: `CFrame.new(0, -0,2, 0,5) * CFrame.Angles(math.rad(-15), math.rad(180), 0)`;
   - `3d_13_LancaPlasma`: `CFrame.new(0, -0,3, 0,8) * CFrame.Angles(math.rad(-10), math.rad(180), 0)`;
   - `3d_14_ManoplaEstelar`: `CFrame.new(0, 0, 0,2) * CFrame.Angles(math.rad(90), math.rad(180), 0)` (mão dentro da luva; eixo longo ao longo do antebraço);
   - `3d_15_NucleoSingularidade`: `CFrame.new(0, -0,1, 0,6) * CFrame.Angles(math.rad(-15), math.rad(180), 0)`.
   *Valores iniciais; ajustar em Play com print em 1ª e 3ª pessoa.*
2. Definir `Tool.Grip = GripCFrame` ao criar a Tool; o `Attachment Grip` não é usado pelo Roblox para soldar na mão.
3. Mover o pivô do `Handle` para o ponto de empunhadura (cabo/palma), não o centro do mesh.
4. Testar as 5 ferramentas: a mão não atravessa o modelo; o cabo fica na mão; a animação de ataque não descola.
5. A `3d_14` deve ficar com a mão **dentro** da manopla e o eixo longo ao longo do antebraço; a `3d_15` deve ficar com o cabo na mão e o arco à frente.

---

## 7. HUDs e Menu Admin

### 7.1 HUD superior

**Estado medido (viewport 1485×706):**

| Elemento | Posição/tamanho | Problema |
|---|---|---|
| `BarraTopo` | (482,12) 520×76 | Nível/XP legíveis; recursos não estão centralizados |
| `Lateral` | (1223,172) 250×230 | Ouro/Gemas/Mochila/Mult/PRESTÍGIO separados do topo |
| `Botoes` | (1113,394) 360×300 | 4 botões 142×64 + Roleta 292×56 + Tempo/Vender; coluna 60×60 a 12 px da borda |
| `BtAdmin` | (12,96) 150×38 | Visível para todos; resquício de dev |
| `GuiaObjetivo` | (512,94) 460×20 | 11 px, baixo contraste, colado na barra |
| `Retencao.Fill` | 312×8 dentro de 218×8 | Vaza 66 px para fora da viewport (x=1551) |
| `Anuncio` | (462,~106) 560×68 | Cobre o guia, os chips e a metade inferior da barra de XP |

**Reconstrução:**

1. **Recursos centralizados:** uma única faixa no topo, centralizada, com 5 pílulas 180×54 (Ouro, Gemas, Mochila, Multiplicador, Rebirth) e gap 8; ícone 40 px, valor 22–24 px. Se mantiver a `Lateral`, alinhar as 5 linhas a uma grade de 218 px e remover a duplicação.
2. **Nível/XP:** card compacto `Nv.43` + barra 10 px acima das pílulas ou dentro da `BarraTopo`; não duplicar.
3. **Ações:** 4 quadrados 86×86 (Pets, Loja, Diário, Poções) + Roleta 150×100 no canto inferior direito; Presentes/Códigos/Tempo/Vender/Config/Admin em um menu “Mais” (grid 3×2) ou linha secundária.
4. **Overflow:** `Retencao.Fill` 218×8 ou `Size=UDim2.fromScale(1,1)`; `Botoes` começa em `y=402`; margem de 16 px na borda direita.
5. **Admin:** `BtAdmin.Visible = jogador:GetAttribute("Admin") == true`; nunca para jogador comum.
6. **Alerta:** mover `Anuncio` para `y=150` ou para um toast na parte inferior; fila de mensagens; não cobrir XP/guia.
7. **Guia:** 13–14 px, contraste ≥4.5:1, uma linha; se precisar de duas, aumentar a altura.
8. **Modal:** `Escurecimento` cobre o HUD e a grade de ações; `ZIndex` do modal > HUD; esconder `Vender Agora` atrás do modal.
9. **Responsivo:** 16:9 (1485×706), 1280×720, 1024×768 e 390×844; respeitar PlayerList (`x > 1265, y < 160`) e hotbar (centro inferior).

**Referência:** `ui_01_HUDPrincipal.png` (pílulas grandes, mochila, 4 ações, roleta). **Decisão:** manter a identidade escura/dourada do Aether Forge e adotar a **hierarquia** da ref, não o estilo cartoon. A ref não tem nível/XP, Presentes, Códigos, Tempo, Vender, Config e Admin; esses entram no menu “Mais” ou em uma linha secundária.

### 7.2 Loja

**Estado:** `JanelaLoja` ~1132×532; “GIROS DA SORTE” mostra só pesos `30% 30% 26% 12% 4%`; 11 passes em 2 colunas, todos `ADQUIRIDO` na conta de dev; runas `Nv.1/1` com preço, sem botão; lista cortada no rodapé; “Vender Agora” aparece por baixo.

**Reconstrução (`ui_02_Loja`):**

- Card 3×2 com 6 destaques; tabs **Gamepasses / Poções / Moedas**; “Ver todos” para os 11 passes com scroll.
- Cards 300×220 com ícone, nome, descrição curta, preço e botão verde `COMPRAR`; coroa no topo.
- Runas em tab própria, com `Nv.1/1`, efeito e botão `COMPRAR`/`EQUIPADO`.
- Chips de giros com **nome do prêmio + peso** (ex.: “Ouro 30%”), não só o número.
- Rodapé com saldo e “Fechar”; sem `Vender Agora` por baixo.
- Testar em conta limpa; a conta de dev tem todos os passes e pode mascarar o estado `ADQUIRIDO`.

### 7.3 Diário / Missões

**Estado:** `JanelaMissoes` ~556×430; a aba ativa tem um retângulo amarelo que ultrapassa a aba de 252×30; `Resgatar (5 Gemas)` quebra em duas linhas; capítulo/progresso em fonte minúscula; muito espaço vazio.

**Reconstrução (`ui_04_DiarioIndex`):**

- **Decisão:** a ref é um **índice de coleção** (24/36 descobertos, grid com locks, tabs Pets/Cristais/Raros/Segredos), não um log de missões. Criar duas abas no mesmo window: **Coleção** (ref) e **Missões** (lista atual).
- Coleção: 4×3 cards 120×120, contador 24/36, lock/cinza para não descoberto, detalhe à direita.
- Missões: tabs “Principais”/“Diárias” com fundo dentro dos limites; botão `Resgatar` 160×36 ou texto “Resgatar 5”; 14 px; barra de progresso; footer com “Ver recompensas”.
- Eliminar o marca-texto amarelo; usar pílula escura + filete dourado.

### 7.4 Menu de Pets

**Estado:** `JanelaPets` 1010×480; 33 pets; `ViewportFrame` 72×72 com esfera e dois olhos; nomes longos quebram em 2 linhas; checkbox 20×20 sem check; 3 botões 321×40 no rodapé; vazio grande entre grade e rodapé.

**Reconstrução (`ui_03_MenuPets`):**

- Grid 4×3 à esquerda (cards 120×120) + detalhe 300×420 à direita.
- Detalhe: `ViewportFrame` 260×220 com `petVisual` + `CurrentCamera`; nome, 5 estrelas, raridade, stats, `EQUIPAR MELHORES` verde, `FUSÃO` vermelho.
- Cards: thumbnail 2D (não 33 viewports), nome em 2 linhas com ellipsis, raridade, contagem, checkbox 20×20 com check.
- Tabs Todos/Lendários/Raros/Equipados; filtro por raridade; footer com 3 botões de 160×40 e padding.
- Fallback para os nomes sem modelo dedicado.

### 7.5 Poções

**Estado:** `JanelaPocoes` ~900×462; 6 botões 440×52 com texto 12 px; `SEUS FRASCOS` 893×180 com fundo cinza-claro e uma linha 885×28 sem botão; “Ativos” vazio.

**Reconstrução (`ui_05_Pocoes`):**

- Card roxo, tabs Todas/Sorte/Dano/Ouro/XP, contador 48/100.
- Cards 240×280 com garrafa, nome, efeito, timer e `COMPRAR`/`USAR`; preço com ícone de gema.
- `SEUS FRASCOS`: cards escuros 240×120 com contagem, timer e botão `USAR`; sem fundo cinza-claro.
- `Ativos`: lista de buffs com tempo restante e ícone; não deixar vazio.
- 14 px mínimo; 16–18 px nos botões.

### 7.6 Roleta da Sorte

**Estado:** `AetherRoleta` ~570×600, estilo creme/desenho à mão com contorno preto; 5 fatias pastel; todos os chips “+10%”; botões de compra 12 px; rodapé “R$ 19 · 49 · 149 (em breve)” com botões ativos.

**Reconstrução (`ui_06_RoletaSorte`):**

- Card roxo/dourado, roda de **8 fatias** com nome/ícone, rim dourado, pointer e centro “SORTE”.
- `GIRAR GRÁTIS` verde; timer 24 h; tickets Lendário 1%/Épico 6%; odds reais visíveis.
- Chips com nome do prêmio + probabilidade, não todos “+10%”.
- Remover “em breve” de botão ativo; se a compra não estiver disponível, desabilitar com estado claro.
- Animar a roda com `ReducedMotion` opcional; som e partículas.

### 7.7 Menu Admin

**Estado:** `JanelaAdmin` ~876×495; aba ativa verde; 8 linhas 856×32 com 12 px; ações destrutivas sem cor; nota de dev “A lista é montada do próprio jogo: nada de decorar nomes” visível.

**Reconstrução:**

- Grupos **Jogador / Mundo / Itens**; ícones 24 px; linhas 48 px; 14 px.
- Ações destrutivas (`Resetar cooldowns`, `Esvaziar mochila`) em vermelho, com confirmação; ações seguras em dourado/azul.
- Aba ativa em pílula dourada, não verde.
- Remover a nota de dev; footer com status “Aguardando” e atalho de busca.
- Visível apenas para admin (`BtAdmin` escondido para jogador comum).

### 7.8 Config e Presentes

- **Config:** `JanelaConfig` 380×365, 3 botões roxos 340×42; recoloriar para dourado/azul, 14 px, manter compacto.
- **Presentes:** `JanelaPresentes` 500×400; “Libera em” sem tempo e botão `Resgatar` sem texto; countdown real (`2h 13m`), botão `Resgatar`/`Em 2h`, estado desabilitado, tema escuro.

### 7.9 Prints e aceite

- Prints em `debug_screenshots/auditoria_v2/`: `h1_hud_base.png`, `c1_mesagear.png` … `c9_jazida.png`, `lote2_contato_*.png`.
- As capturas limpas de HUD (Loja, Diário, Pets, Poções, Presentes, Roleta, Admin, Config) foram feitas via MCP e ficaram anexadas no chat da auditoria; se o usuário quiser, repetir com `screen_capture` e salvar a versão limpa.
- Aceite: nenhum texto cortado/quebrado; nenhum elemento fora da viewport; sem sobreposição com PlayerList/hotbar; 14 px mínimo; contraste ≥4.5:1; gamepad `Selectable`; estados hover/press/disabled.

---

## 8. Lote 2 — slots dos novos modelos

As referências `3d_29..3d_38` + `3d_08_SantuarioEter_v2` são o lote 2. As `3d_01/02/03/07` v2 são **substituições** dos v1, não slots novos.

| Slot | Ref | Destino | Tamanho alvo | Tris | Textura | Colisão | Qtd |
|---|---|---|---|---|---|---|---|
| B1 | `3d_29_SalaVIP` | Entrada da Sala VIP em `z=-146,3` | 11×12×5 | 12–15k | 2048 | colunas/escada; vão livre | 1 |
| B2 | `3d_30_CasaFerreiro` | Forja do hub; casa do ferreiro | 18×14×16 | 12–15k | 2048 | paredes/chão; interior | 1 |
| B3 | `3d_31_Observatorio` | Marco da zona 3 (`z≈690`) | 12×24×12 | 12–15k | 2048 | torre/escada | 1 |
| B4 | `3d_32_TemploIlha` | Templo da zona 2 (`z≈300`) | 20×16×20 | 12–15k | 2048 | escada/colunas; interior | 1 |
| B5 | `3d_33_IlhaFlutuante_M1` | Ilha do spawn/hub (opcional) | 40×18×40 | 10–12k | 2048 | topo; borda | 1 |
| B6 | `3d_34_IlhaFlutuante_M2` | Ilha da zona 2 | 40×18×40 | 10–12k | 2048 | topo; borda | 1 |
| B7 | `3d_35_PedraEstilizada` | Pedras da zona 1/2 | 4–6 | 2–3k | 1024 | sim | 12–20 |
| B8 | `3d_36_ConjuntoRochas` | Conjuntos de rocha | 6–8 | 3–4k | 1024 | sim | 8–12 |
| B9 | `3d_37_ArbustoEstilizado` | Arbustos do hub/zonas | 4–6 | 3–4k | 1024 | não | 30–40 |
| B10 | `3d_38_PosteArcano` | Postes de luz dos caminhos | 8–10 | 2–3k | 1024 | sim | 10–14 |
| B11 | `3d_08_SantuarioEter_v2` | Substitui o santuário atual | 18×24×18 | 12–15k | 2048 | piso/colunas | 1 |

**Especificações transversais:**

- **Pivô:** base no chão (`minY=0`), frente para `-Z`; exportar FBX com `apply_transform`.
- **Escala:** 1 unidade = 2 studs; o modelo normalizado tem 2 studs; o slot define o `ScaleTo`.
- **Materiais:** PBR Roblox (`Metallic 0`, `Roughness 0,82`), textura PNG embutida; emissivos separados (`Neon`) para cristais/chamas.
- **Colisão:** `CanCollide=true` só no piso/paredes/colunas; detalhes `CanQuery=false`; `CanTouch=false`.
- **LOD/perf:** 1 MeshPart por asset; props com `CastShadow=false` quando pequenos; ilhas com topo colidível e borda `CanCollide=false`.
- **Integração:** nomear `3d_29_SalaVIP` etc.; tag `Estacao3D`/`Cenario3D`; atributo `Categoria3D`; slot em `MapaFixo.Estacoes`/`MapaFixo.Decoracao`; `Assets3D.aplicar`/`assentar`.
- **Orçamento:** hero 10–15k tris, props 3–6k; total estimado 120–180k tris. O mapa atual tem ~2.980 BaseParts e 404 filhos; o lote 2 + 33 pets + viewports pode estourar mobile. Definir budget e LOD/streaming antes de modelar todos.
- **Pipeline:** mesmo pipeline Hunyuan/Blender do lote 1; validar triângulos, textura, pivô e colisão antes de importar. O `3d_29` é um **gate**, não uma sala; o `3d_33/34` são ilhas e mudam o layout se usadas como spawn.

---

## 9. Etapa A — correções imediatas

| ID | P | Onde | Ação | Aceite |
|---|---|---|---|---|
| A1 | P0 | `EggHatchController` L402-404/L837-839; `PortalController` L30-32/L136-140; `Hud` L932-934/L3421-3423/L3569-3571 | Criar `WorldRefs.estacoes()` e trocar os 6 call sites | Viewport do ovo criado; portal teleporta; HUD de estação funciona |
| A2 | P0 | `ModelFactory.ovoVisual`; `WorldBuilder` L487-502; `Ovo_*` | Ancorar o visual, mover `PontoOvo` para o topo do pedestal, billboard 220×64 com `Adornee` | Ovo parado após 60 s; billboard no ovo; sem queda |
| A3 | P0 | `WorldBuilder.povoarCristais`; `ModelFactory.assentar`; `Config.Extrator` | `Nucleo` como `PrimaryPart`; visual centrado; validação de espaço; prompt 20; anel 8–10 | Distância XZ <1; prompt no mesh; sem sobreposição; 24–27 clusters |
| A4 | P0 | `ModelFactory.ferramenta` L2539-2583; `GameConfig.Gear` | `Tool.Grip` por tier; pivô no cabo/palma; testar 5 ferramentas | Nenhuma arma atravessa o rosto; `3d_14` com a mão dentro |
| A5 | P0 | `GameServer` L1877-1980; `ModelFactory.meteorito` L3840-3854 | `CanQuery=true` após pousar; `PivotTo` no Model; marca/HP | Clique e prompt causam dano; modelo inteiro |
| A6 | P0 | `Estacoes.ArcoPortal_1/2`; `BarreiraPortal_1/2` | Girar `3d_23` -35,7°; remover peças antigas; um `VeioPortal`; um volume de teleporte | Arco perpendicular; sem montantes/paredes; teleporte |
| A7 | P1 | `Estacoes.BarreiraVIP`; `SantuarioVIP` | Trocar a barreira pelo `3d_29` + collider + placa/prompt | Entrada legível; VIP atravessa; compra clara |
| A8 | P1 | `Estacoes.BancadaDecor/ForjaDecor/FusaoDecor` | Substituir v1 por v2; `assentar`; escalas 9,5/10,5/14; colliders | Bases no chão; sem quadrados brancos; altar alcançável |
| A9 | P1 | `MapaFixo`; `WorldBuilder` clássico | Remover `VeioBase`/`Cristal1..4` e `MarcasMeteoro`; criar `Jazidas` naturais; praça sem aro neon | Sem círculos neon; 9 jazidas; spawn natural |
| A10 | P1 | `MapaFixo.Arvore_*`; `3d_28` | Escala 2,4–3,2; 36–40 árvores; yaw/tilt/offset; assentar | Árvores visíveis e variadas; sem árvores no hub |
| A11 | P1 | `Hud.luau`; `JanelaLoja/Missoes/Pocoes/Presentes` | Corrigir `Retencao.Fill`, `Botoes`, `BtAdmin`, `Anuncio`, guia; Loja/Missões/Poções/Presentes | Sem overflow; sem texto vazio; tema coerente |
| A12 | P1 | `Hud.luau` Pets | `petVisual` + `ViewportFrame`; thumbnails 2D; check 20×20 | Pet 3D no detalhe; cards legíveis |
| A13 | P1 | `ClientAnimationController` | Tilt ±8°, shake, pulse; `Eclodindo`/`Aberto` | Ovo inclina e treme; eclosão termina |
| A14 | P2 | `AdminPanel.luau`; `JanelaAdmin`; `JanelaConfig` | Grupos/ícones/perigo; config dourado/azul | Admin legível; config no tema |
| A15 | P1 | QA | Conta limpa (passes/VIP), mobile/console, `selene`/`stylua`/`luau-lsp`/`rojo build`, prints | `[TESTE OK]` e `[HUD OK]` |

**Ordem:** A1 → A2 → A3 → A4 → A5 → A6 (gameplay) → A7–A10 (cena) → A11–A13 (HUD/ovos) → A14–A15 (polimento/QA).

---

## 10. Etapa B — cena e substituições v2

1. **B0 — substituições v2:** `3d_01_MesaGear_v2`, `3d_02_ForjaArcana_v2`, `3d_03_AltarRebirth_v2`, `3d_07_MaquinaFusao_v2`, `3d_08_SantuarioEter_v2` entram no lugar dos v1; assentar, escalar e remover as bases/plints.
2. **B1 — portal:** aplicar A6; tema ciano/magenta; placa “MUNDO 2”.
3. **B2 — estações:** MesaGear 9,5×5,8×6,5; Forja 10,5×11,2×11,2; Fusao 14×10,9×6,1; Santuário 18×24×18; altar com escada.
4. **B3 — jazidas/árvores:** 9 jazidas naturais; 36–40 árvores; remover neon.
5. **B4 — VIP:** gate `3d_29` + collider + placa + interior.
6. **B5 — spawn:** praça 30×30 sem aro neon; `PisoResgate` confiável.
7. **B6 — QA visual:** prints antes/depois, colisão, escala, FPS.

---

## 11. Etapa C — reconstrução dos HUDs

1. **Tokens:** fundo `#0B1026`/`#111936`; card `#5B4BC4`/`#3B2E8F`; ouro `#F5C542`/`#FFE08A`; azul `#3B82F6`/`#7DD3FC`; verde `#35C759`/`#86EFAC`; vermelho `#EF4444`/`#FCA5A5`; rosa `#EC4899`; creme `#F5E6C8`; fonte Fredoka/Baloo/Gotham Black; borda 3–4 px; raio 18–24; `UIStroke` + brilho.
2. **HUD:** ver 7.1; manter escuro/dourado, adotar a hierarquia da `ui_01`.
3. **Loja:** `ui_02` 3×2 + tabs + scroll.
4. **Diário:** `ui_04` coleção + aba Missões.
5. **Pets:** `ui_03` grid + detalhe 3D.
6. **Poções:** `ui_05` cards com timer.
7. **Roleta:** `ui_06` 8 fatias + odds reais.
8. **Admin/Config/Presentes:** tema escuro/dourado, grupos, countdown.
9. **QA:** 1485×706, 1280×720, 1024×768, 390×844; contraste; gamepad; sem corte.

---

## 12. Dúvidas, riscos e decisões pendentes

1. **HUD:** seguir as refs arcade ou manter a paleta escura/dourada? **Recomendo manter a identidade atual e adotar só a hierarquia** (pílulas, ações, detalhe de pet). A ref `ui_01` não tem nível/XP, Presentes, Códigos, Tempo, Vender, Config e Admin.
2. **Diário:** virar índice de coleção (`ui_04`) + aba de missões, ou continuar só missões? **Recomendo coleção + missões no mesmo window.**
3. **Loja:** manter os 11 passes com scroll ou reduzir para 6 destaques (`ui_02`)? **Recomendo 6 destaques + “Ver todos”.**
4. **Spawn:** usar `3d_33_IlhaFlutuante_M1` como praça ou construir uma praça dedicada? **Recomendo praça dedicada; a ilha fica no horizonte.**
5. **VIP:** o `3d_29` é um gate, não uma sala; construir o interior/lounge atrás ou usar só como entrada? **Recomendo gate + sala interna.**
6. **Portal:** remover `Pilar1/2`, `Viga`, `Montante*` e o `VeioPortal` antigo, mantendo um único volume? **Recomendo sim.**
7. **Lote 2:** modelar os 10 slots + `SantuarioEter_v2` de uma vez ou priorizar `3d_29`, `3d_30`, `3d_33/34` e `3d_38`? **Recomendo priorizar esses 5 e medir tris/texturas antes dos demais.**
8. **Árvores:** o lote 2 não tem árvore; usar `3d_28` escalado, restaurar o procedural ou criar uma árvore no lote 3? **Recomendo `3d_28` escalado + procedural como fallback; árvore nova no lote 3.**
9. **Conta de teste:** a auditoria usou a conta de dev (admin, todos os passes). Loja/VIP/quests precisam de conta limpa.
10. **Performance:** 404 filhos, ~2.980 BaseParts, 34 clusters, 52 árvores, 33 pets, 36 assets; o lote 2 + viewports pode estourar mobile. Definir budget/LOD/streaming.
11. **Commit/publish:** as mudanças do mapa continuam não commitadas; a auditoria não alterou o mapa. O próximo passo é aprovar o plano e dividir o commit (assets, código, mapa) antes do publish.

---

## 13. Checklist de verificação

- [ ] `python tools/verificar_recortes.py` → `OK: 15 recortes...`
- [ ] `assets/ref_lote2.zip` → 15 entradas, CRC OK, sem os 36 antigos.
- [ ] `assets/refs-ui/` → 6 PNGs 1344×756.
- [ ] `selene src/` → 0/0.
- [ ] `stylua --check src/` → ok.
- [ ] `luau-lsp analyze` → ≤ baseline.
- [ ] `rojo build` → ok.
- [ ] `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1` → `HANDOFF OK`.
- [ ] Play: portal teleporta; VIP compra/atravessa; ovos não caem; cristais extraem; meteoro clica; pets aparecem; ferramentas no Grip; HUD sem overflow.
- [ ] Prints antes/depois em `debug_screenshots/auditoria_v2/` e `debug_screenshots/mapa_hibrido/`.
- [ ] Nenhum commit/push/publish sem aprovação.

---

## 14. O que não foi feito

- Nenhum script do jogo foi editado.
- Nenhuma instância do `MapaFixo` foi alterada em Edit; o Studio está em Edit.
- Nenhum commit, push ou publish.
- As capturas limpas de HUD via MCP ficaram no chat; os 12 PNGs em `debug_screenshots/auditoria_v2/` são da janela do Studio, com essa ressalva.
