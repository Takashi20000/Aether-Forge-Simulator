# Pipeline Híbrido Meshy → Blender → Roblox (Aether Forge)

Status em 23/12/2026: `tools/blender_pipeline/limpar_meshy.py` criado e testado de ponta a ponta em Blender 5.3.0 headless (modos `pet` e `criatura --preserve-rig`), com QA JSON, reimportação validada e renders 1280×720 inspecionados. Nenhum asset gerado no Meshy foi importado no jogo nesta rodada, nenhum crédito do Meshy foi gasto e a versão publicada **v263** (`3cce5c0`) segue intocada.

> O `limpar_meshy.py` usa **1 unidade Blender = 1 stud Roblox** (o valor de `--target-height` já é em studs). É uma convenção diferente da usada em `docs/tooling/pipeline-blender.md` (1 unidade = 1 m ≈ 3,57 studs); não misture as duas ao conferir medidas.

## 1. Triagem: qual rota usar

| Rota | Cenário ideal | Exemplos no Aether Forge | Animação | Pontos fortes | Limitações |
| --- | --- | --- | --- | --- | --- |
| **1. 100% Blender script (`bpy`)** | Formas geométricas, low-poly autoral, rig próprio, exigência de orçamento/UV/pivô exatos e reprodução offline | `MinicristalEter`, `CristalEterInstavel` v3.1, `MineradorCorpo` v3/v4 | Takes próprios no rig (`idle`/`minerar`) | Determinístico, versionável, sem créditos, controle total de triângulos/folga geométrica | Modelagem orgânica demorada; exige saber Python/Blender |
| **2. Meshy → `limpar_meshy.py` (GLB/FBX) + animação CFrame/Tween em Lua** | Orgânicos, props, ovos, estátuas, cristais, pets simples sem rig | Ovos temáticos, pets sem membros, decoração, bosses estilizados | Flutuação, giro, pulso, balanço por `CFrame`/`TweenService` no cliente | Visual rico rápido; entrega leve; não depende de novo `AnimationController` | Precisa de limpeza/decimate e Gate 2 visual; animação procedural pode não servir para andar/atacar |
| **3. Meshy Auto-Rig → Blender → `limpar_meshy.py --preserve-rig` → `AnimationController`** | Criaturas/boss/NPCs humanoides ou com membros que precisam de animação esquelética | Bosses, criaturas de evento, mineradores/NPCs | Takes reais exportados/importados com IDs verificados | Rig e animações realistas/esqueléticas; valida ossos, pesos e ações no QA | Maior custo no Meshy, mais etapas de revisão; `ClientAnimationController.client.luau` só muda com animações reais aprovadas e feature flag |

**Atalho de decisão:**

1. A geometria precisa ser exata/reproduzível por script ou é um asset geométrico low-poly? → **Rota 1**.
2. É um orgânico sem membros animados (pet flutuante, ovo, prop, decoração)? → **Rota 2** (animação leve em Lua).
3. É um orgânico com membros e precisa de animação esquelética aprovada? → **Rota 3**.

## 2. Fluxo Meshy → limpeza → Gate 2 → Studio

```text
Referência (própria/licenciada)
  → geração no Meshy (autorização explícita; GLB ou FBX)
  → limpar_meshy.py (escala, pivô, base Z=0, decimate, validação de rig/UV, QA JSON, 5 renders)
  → Gate 2 visual (inspecionar imagens + QA JSON)
  → importação em Studio sandbox (MeshPart/Rig; medir GetBoundingBox)
  → integração no jogo (CFrame/Tween em Lua ou AnimationController com IDs reais)
```

### 2.1 Referência e geração

- Defina antes silhueta, paleta (materiais `Aether_*`), altura-alvo em studs e uso no jogo.
- Use referências próprias ou com licença compatível; guarde o original fora do repositório se for binário/gerado.
- A geração no Meshy consome créditos e só deve ocorrer com pedido explícito do usuário (o MCP `generate_3d` é negado por padrão; ver `AGENTS.md`).
- Exporte de preferência em **GLB** (textura embutida) ou **FBX**; salve o bruto em pasta local ignorada (ex.: `debug_screenshots/teste_meshy/`). Nunca commite o bruto nem os renders pesados.

### 2.2 Limpeza e normalização headless

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' `
  --background --factory-startup --python tools/blender_pipeline/limpar_meshy.py -- `
  --input caminho/bruto.glb `
  --output caminho/limpo.glb `
  --preset pet `
  --target-height 6 `
  --render-dir debug_screenshots/teste_meshy/pet_renders `
  --qa-json debug_screenshots/teste_meshy/pet/qa_pet.json `
  --separate-report
```

- O Blender 5.3.0 fica em `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` (fora do `PATH`).
- Os argumentos do script vêm depois de `--`.
- Para rig: acrescente `--preserve-rig` e use `--input`/`--output` `.fbx` (ou `.glb` quando o rig vier embutido).

### 2.3 Gate 2 visual

Só avance para o Studio se **todos** os itens passarem:

1. Os 5 renders 1280×720 existem: `frontal.png`, `traseiro.png`, `lateral.png`, `superior.png` e `comparativo_cubo5.png` (cubo de referência de 5 studs ao lado do asset).
2. O asset está inteiro, enquadrado, sem placas de fundo, partes soltas, furos ou texturas quebradas.
3. No comparativo, a base está em `Z=0` e a escala faz sentido frente ao cubo de 5 studs.
4. O QA JSON mostra `status_conformidade` conforme, sem erros, `min_z ≈ 0`, centro XY `(0,0)`, triângulos dentro do orçamento e `<= 20.000` por malha.
5. UVs e materiais foram preservados (e, com `--preserve-rig`, armadura, ossos, vertex groups, pesos e ações).
6. Para rig: uma pose de teste parece plausível (sem explosão de vértices, sem acessório flutuando).

Se falhar, ajuste o bruto/parâmetros e rode de novo; não "conserte" no olho dentro do Studio.

### 2.4 Importação em sandbox no Studio

- Importe em **place sandbox**, nunca sobre `build.rbxlx` e nunca publique só por importar.
- Meça `GetBoundingBox()` e compare com o alvo em studs; lembre que o importador pode aplicar fator diferente para GLB/FBX.
- Aplique o checklist da seção 4 e registre o resultado antes de integrar no mapa/jogo.

## 3. Referência do `limpar_meshy.py`

### 3.1 Presets de orçamento

| Preset | Teto de triângulos | Uso típico |
| --- | ---: | --- |
| `prop` | 1.500 | Props pequenos, ferramentas, ovos |
| `pet` | 2.000 | Pets e companheiros |
| `estacao` | 5.000 | Estações, forjas, altares, estruturas |
| `criatura` | 8.000 | Criaturas com rig |
| `boss` | 14.000 | Bosses e centros de evento |
| `custom` | 5.000 (padrão) | Ajustável por `--max-tris` |

- `--max-tris <int>` sobrescreve o preset e aceita no máximo **20.000** (teto rígido do Roblox por objeto `MESH`; `LIMITE_ROBLOX = 20000`).
- O `--max-tris` mínimo é 1; valores inválidos abortam com mensagem clara.

### 3.2 Opções de linha de comando

| Opção | Efeito |
| --- | --- |
| `--input <arquivo>` | Entrada `.glb`, `.gltf` ou `.fbx` (obrigatória) |
| `--output <arquivo>` | Saída `.glb` ou `.fbx` (obrigatória) |
| `--preset <nome>` | Escolhe o orçamento da tabela acima (padrão `custom`) |
| `--max-tris <int>` | Sobrescreve o orçamento do preset (`1..20000`) |
| `--target-height <studs>` | Escala uniformemente para a altura final em studs (1 unidade = 1 stud) |
| `--preserve-rig` | Exige/preserva armadura, ossos, vertex groups, pesos e ações |
| `--separate-report` | Grava também `<stem>_relatorio_qa.json` ao lado da saída |
| `--render-dir <pasta>` | Onde salvar os 5 renders 1280×720 (padrão: `<stem>_renders`) |
| `--qa-json <arquivo>` | Caminho do relatório QA (padrão: `<stem>_qa.json`) |

### 3.3 O que o script faz

1. **Limpeza da malha:** solda vértices a `1e-4` (pulada quando há shape keys), remove geometria degenerada e recalcula normais para fora; merge conservador para não destruir detalhes.
2. **Bbox real e normalização:** mede a caixa envolvendo o mundo (incluindo filhas), aplica escala proporcional a `--target-height`, centraliza X/Y em `(0,0)`, coloca `min Z = 0` e aplica transformações com segurança (incluindo armadura + malhas do rig).
3. **Decimate:** se o total de triângulos passar do orçamento, aplica `Decimate` `COLLAPSE` com razão calculada e itera até caber, protegendo malhas minúsculas; preserva UVs e, com `--preserve-rig`, os pesos; reaplica escala/pivô depois para manter base e centro exatos.
4. **Validação:** total `<=` orçamento, cada objeto `MESH <= 20.000` triângulos, `min_z ≈ 0`, centro XY `≈ (0,0)`, UVs e materiais preservados; com `--preserve-rig`, confere armaduras, ossos, vertex groups/pesos e ações. Falha → `ERRO:` no stderr e código de saída 1.
5. **Exportação:** `.glb` (`export_yup=True`, animações embutidas, sem aplicar modificadores) ou `.fbx` (armature + mesh, `-Z Forward`, `Y Up`, NLA strips, sem leaf bones).
6. **Renders:** exporta antes de adicionar câmera/luz; renderiza 5 PNGs 1280×720 em Cycles CPU com denoise (frontal, traseiro, lateral, superior e comparativo com cubo de 5 studs).
7. **QA JSON:** versão do Blender, parâmetros, limites, estatísticas antes/depois (triângulos/vértices por malha, materiais, UV maps/loops, texturas, rig, bbox/dimensões/`min_z`/centro), limpeza, escala, decimate (razão/iterações), validações, renders com bytes/resolução, erros, status e duração.

### 3.4 Relação com o `tools/processar_glb.py`

O `tools/processar_glb.py` continua sendo o pipeline de **lote** para GLBs texturizados antigos (limpeza por ilhas, textura PBR 1024, `relatorio_glb.csv`). O `limpar_meshy.py` é o fluxo **unitário** novo para assets do Meshy/Hunyuan/Tripo com rig opcional, renders de Gate 2 e QA JSON; os dois coexistem.

## 4. Resultado real dos testes (23/12/2026)

Malha sintética de estresse gerada localmente em `debug_screenshots/teste_meshy/` (temporária, ignorada pelo Git):

- **Entrada pesada:** UV sphere 200×80 com material `Teste_Azul` e UV `UVMap`, **31.600 triângulos / 15.802 vértices**, exportada em `input_heavy.glb` (2.226.084 B). O GLB duplica vértices por split (63.600 na importação); a solda `1e-4` devolveu 15.802.
- **Entrada com rig:** mesma esfera com armadura `RigTeste` de 3 ossos em cadeia (`Base`, `Meio`, `Topo`), vertex groups, pesos e modificador Armature, exportada em `input_rig.fbx` (679.820 B).

### 4.1 Comparativo dos modos testados

| Item | Modo `pet` (sem rig) | Modo `criatura --preserve-rig` |
| --- | --- | --- |
| Entrada | `input_heavy.glb` | `input_rig.fbx` |
| Preset / altura | `pet` / `--target-height 6` | `criatura` / `--target-height 8` |
| Triângulos antes → depois | 31.600 → **1.940** (razão 0,061392; 1 iteração) | 31.600 → **7.760** (razão 0,24557; 1 iteração) |
| Vértices depois | 972 | 3.882 |
| Dimensões finais (studs) | 5,995 × 6,004 × 5,999 | 8,000 × 8,000 × 8,000 |
| `min_z` / pivô XY | 0.0 / (0,0) | 0.0 / (0,0) |
| Material e UV | `Teste_Azul` + `UVMap` preservados | `Teste_Azul` + `UVMap` preservados |
| Rig | não se aplica (0 armaduras) | armadura `RigTeste`, ossos `Base`, `Meio`, `Topo`; vertex groups e pesos em 3.882 vértices; modificador `Armature` presente; ações `[]` |
| Saída | `pet_limpo.glb` (198.576 B) | `criatura_limpa.fbx` (331.532 B) |
| Relatório separado | `pet_limpo_relatorio_qa.json` criado | `criatura_limpa_relatorio_qa.json` criado |
| Status do QA | conforme | conforme |

### 4.2 Reimportação e evidência visual

- **Reimport do GLB `pet_limpo.glb`:** 1.940 triângulos, `UVMap` presente, 0 armaduras.
- **Reimport do FBX `criatura_limpa.fbx`:** 7.760 triângulos, `UVMap` presente, 1 armadura com ossos `Base`/`Meio`/`Topo` e 3.882 vértices com peso.
- **Renders:** 5 imagens por modo (10 no total), todas 1280×720 (~866–917 KB cada), inspecionadas visualmente: esfera azul low-poly centralizada e iluminada, sem cortes; `comparativo_cubo5.png` com a esfera (6 studs no pet / 8 studs na criatura) ao lado do cubo de referência de 5 studs; a versão criatura lê visivelmente mais densa (7.760 tris) que a pet (1.940).
- Os arquivos temporários pesados (GLBs/FBXs de entrada e saída, renders, JSONs e logs em `debug_screenshots/teste_meshy/`) foram removidos após a documentação; os números acima são a evidência registrada.

## 5. Custos, licenças e hardware (fatos documentados)

- **Créditos/custos:** a geração no Meshy é um serviço externo com créditos; o MCP de geração 3D é bloqueado por custo no projeto (`AGENTS.md`). Toda geração precisa de autorização explícita do usuário. **Nenhum crédito foi gasto nesta rodada** (os testes usaram malhas sintéticas locais). Consulte o Meshy para valores vigentes — não há preços registrados neste repositório.
- **Licença:** para um jogo monetizado, use somente plano/licença do Meshy que conceda **uso comercial** e confira os termos antes de gerar. Não há licença de terceiros embutida nos scripts deste repositório.
- **Hardware atual:** a máquina tem uma **GTX 1050 Ti com 4 GB**, que limita malha/textura em processamento local; o upgrade futuro previsto é **16 GB**. Por isso a limpeza/decimate e os renders do pipeline rodam no Blender headless em Cycles CPU com resolução e samples controlados. A geração no Meshy roda na nuvem; a GPU local não é usada para gerá-la.
- **Riscos:** assets gerados por IA podem vir com placas de fundo, topologia suja, escala arbitrária e UVs ruins; o `limpar_meshy.py` e o Gate 2 existem para barrar isso antes do Studio.

## 6. Checklist rápido de importação no Studio (assets atuais)

Para os três assets já gerados localmente (`CristalEterInstavel` v3.1, `MinicristalEter` e `MineradorCorpo` v3/v4), o checklist detalhado de `ScaleUnit`, `Anchored`, `CollisionFidelity`, `Neon`, `PivotOffset` e nomes de malhas/ossos está em `docs/tooling/pipeline-blender.md` (seção 7) e replicado em `docs/vault/40_Arte_3D_e_Audio/Catalogo de Assets 3D.md`. Resumo: importar em sandbox, medir `GetBoundingBox()`, conferir escala esperada, base no chão, materiais/emissivos e rig antes de qualquer integração.

## 7. Erros comuns

- **`ERRO: ...` e saída 1:** leia as validações no JSON/QA e a mensagem no stderr (escala alvo inválida, rig ausente com `--preserve-rig`, orçamento acima de 20.000, perda de UV/material/pesos).
- **Asset gigante ou fora do centro:** confirme `--target-height` (studs, 1:1) e se o arquivo de entrada tem hierarquia/transformações; o script mede o bbox real e reaplica transformações.
- **A escala no Studio não bateu:** o importador pode tratar GLB e FBX de forma distinta; meça no sandbox e corrija com fator explícito.
- **Textura não aparece no Roblox:** prefira GLB com textura embutida ou reimporte o FBX com os arquivos de textura juntos; revise `SurfaceAppearance`/material no Studio.
- **Animação não veio no FBX:** confirme as NLA strips/ações no Blender e o `take` importado; no jogo, animações dependem de IDs reais e de `ClientAnimationController` liberado por feature flag.
