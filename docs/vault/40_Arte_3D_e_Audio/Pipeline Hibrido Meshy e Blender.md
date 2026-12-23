---
id: pipeline-hibrido-meshy
tipo: guia
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/blender_pipeline/limpar_meshy.py, docs/tooling/pipeline-hibrido-meshy.md, docs/tooling/pipeline-blender.md, tools/blender_pipeline/gerar_artefatos.py]
tags: [arte3d, referencia]
aliases: ["Pipeline Híbrido Meshy e Blender", "Pipeline Híbrido Meshy"]
---

# Pipeline Híbrido Meshy e Blender

Guia complementar ao [[Pipeline Blender e Skills]] para levar malhas orgânicas geradas no **Meshy** até o Roblox com limpeza, orçamento de triângulos e evidência visual. Guia completo em `docs/tooling/pipeline-hibrido-meshy.md`; ferramenta em `tools/blender_pipeline/limpar_meshy.py` (criada e testada em 23/12/2026, Blender 5.3.0 headless).

> **Convenção diferente:** o `limpar_meshy.py` usa **1 unidade Blender = 1 stud Roblox** (`--target-height` já em studs). O pipeline autoral do [[Catalogo de Assets 3D]] usa **1 unidade = 1 m ≈ 3,57 studs**. Nunca misture as duas convenções ao conferir `GetBoundingBox()`.

## 1. Matriz de triagem (3 rotas)

| Rota | Quando usar | Exemplos | Animação |
| --- | --- | --- | --- |
| **1. 100% Blender script (`bpy`)** | Geometria exata, low-poly autoral, rig próprio, orçamento/UV/pivô determinísticos | `MinicristalEter`, `CristalEterInstavel` v3.1, `MineradorCorpo` v4 | Takes próprios no rig (`idle`/`minerar`) |
| **2. Meshy → `limpar_meshy.py`** | Orgânicos/props sem membros animados (pets flutuantes, ovos, decoração, estátuas) | Ovos temáticos, pets simples, bosses estilizados | `CFrame`/`TweenService` em Lua no cliente |
| **3. Meshy Auto-Rig → `limpar_meshy.py --preserve-rig`** | Criaturas/NPCs com membros que precisam de animação esquelética | Bosses, criaturas de evento, NPCs | Takes reais + `AnimationController` somente com IDs verificados e aprovação ([[ADR-003 - Trava em ClientAnimationController]]) |

## 2. Fluxo e CLI

```text
Referência própria/licenciada -> Meshy (só com pedido explícito) -> limpar_meshy.py
  -> Gate 2 visual (5 renders + QA JSON) -> Studio sandbox -> integração no jogo
```

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' `
  --background --factory-startup --python tools/blender_pipeline/limpar_meshy.py -- `
  --input caminho/bruto.glb --output caminho/limpo.glb `
  --preset pet --target-height 6 `
  --render-dir debug_screenshots/teste_meshy/pet_renders `
  --qa-json debug_screenshots/teste_meshy/pet/qa_pet.json --separate-report
```

- Presets de orçamento e teto de **20.000 triângulos por malha**; `--preserve-rig` mantém armadura, ossos, grupos de peso, UVs e ações (use `.fbx`).
- O script normaliza escala/pivô/base Z=0, decima, valida UV/rig, exporta QA JSON e 5 renders 1280×720 (`frontal`, `traseiro`, `lateral`, `superior`, `comparativo_cubo5`).
- **Gate 2:** inspecionar os 5 renders e o QA JSON antes de qualquer importação; se falhar, ajustar o bruto/parâmetros e repetir — não corrigir no olho dentro do Studio.
- Importação em sandbox: `ScaleUnit = Stud` para saídas do `limpar_meshy.py`; `Anchored`, `CollisionFidelity`, materiais `Neon` e `PivotOffset` conforme a seção 7 do `docs/tooling/pipeline-blender.md`. Nunca salvar sobre `build.rbxlx` nem publicar a partir do sandbox.

## 3. Resultados reais dos testes (23/12/2026)

- **Pet (`--preset pet`):** 31.600 → **1.940 triângulos**; `pet_limpo.glb` com 198.576 B; 5 renders e QA JSON conferidos.
- **Criatura (`--preserve-rig`):** 31.600 → **7.760 triângulos**; `criatura_limpa.fbx` com 331.532 B; **3 ossos**, pesos, UVs e ações preservados.
- Temporários pesados de `debug_screenshots/teste_meshy/` foram removidos após a validação; os renders/resumos ficam apenas como evidência local (ignorados no Git).
- Nenhum crédito do Meshy foi gasto e nenhum asset gerado foi importado no jogo nesta rodada; **v263** (`3cce5c0`) segue intacta.

## 4. Regras e armadilhas

- Geração no Meshy consome créditos: só com autorização explícita do usuário; guarde o bruto fora do repositório.
- Nunca commite binários brutos/renders pesados nem `roblox_asset_id`/`rbxassetid://` inventados.
- `limpar_meshy.py` não substitui o pipeline autoral quando a geometria precisa ser reproduzível por script; escolha a rota pela matriz.

## Ligações

- [[MOC - Arte 3D e Audio]] · [[Catalogo de Assets 3D]] · [[Pipeline Blender e Skills]] · [[docs/tooling/pipeline-hibrido-meshy|Guia completo do pipeline híbrido]] · [[WIN-013 - limpar_meshy.py com presets e --preserve-rig validados headless]]
