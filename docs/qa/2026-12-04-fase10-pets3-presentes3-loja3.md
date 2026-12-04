# QA — Fase 10: re-captura final (pets / presentes / loja)

- Data: 2026-12-04 · Revisor QA (08) · Studio em Play → devolvido em Edit
- Gates estáticos: não re-executados nesta rodada (tarefa restrita a captura visual).
- Seed: `AetherTeste:InvokeServer("seed", {InventarioPets={["Golem de Rocha|Normal"]=3}, Nivel=5})` + 3× Equipar → OK (retorno 6/7/6, Equipados 6/8).

## SHOT_OK
| Shot | Arquivo | Resultado |
|---|---|---|
| fase10_pets3 | .opencode/screenshots/tour/fase10_pets3.png | SHOT_OK — janela escura, 1 card ×3, `x1.2`; pet ILEGÍVEL |
| fase10_presentes3 | .../fase10_presentes3.png | SHOT_OK — 6 cards, 1 ícone por card, `Libera em 08:53` coerente |
| fase10_loja3 | .../fase10_loja3.png | SHOT_OK — cards de passe com `R$ 2,00` e `ADQUIRIDO` separados |
| fase10_hud3 | .../fase10_hud3.png | SHOT_OK — HUD padrão + toast `Extrator Etéreo` |

## Reprovações (devolver ao 07)
1. **Pet não reconhecível** (`JanelaPets` → `Lista.Pet_*` → `ViewportFrame` "Icone", 54×54, `CurrentCamera` ok): aparece como esfera cinza
   sem olhos e um retângulo preto cobrindo metade do quadro. Falta iluminação/material colorido e o enquadramento ainda corta o modelo.
2. **Loja sem Ovo**: `JanelaLoja.GradePasses` só contém 11 passes (`Pass_PassoVeloz` primeiro, em 310,297.5 → "Botas Aladas").
   Não existe card `Ovo Inicial` (nem seção de ovos). Critério "primeiro card inteiro" não pode ser avaliado/atendido.
3. **Botões de runa da Loja estourados**: `Runa_Magnetica/Runa_Sorte/Runa_Velocidade` renderizam texto em fonte gigante
   colada nas bordas ("Comprar Magnetica" ocupa 100% da largura) — falta `TextScaled`/`UITextSizeConstraint`.
4. **`JanelaPresentes.Lista` com fundo claro**: `BackgroundColor3 = 0.639,0.635,0.647`, `Transparency = 0.05`, cards com 300 px em lista de 479 px
   → faixa cinza-clara vertical à direita dos cards (parece "buraco"). Lista deve usar o fundo escuro do tema.
5. `JanelaLoja` (360×450, z=10) não sobrepõe `Lateral` (x=698) — requisito "acima do painel" não é exercitado; z=10 > Lateral z=2 está correto.

## Colisão de HUD
`[HUD OK]` — 31 elementos checados, viewport 960×675, sem invasão de PlayerList/Hotbar (scan com filtro de ancestral invisível).
Risco registrado: `Aviso` (toast) fica em y≈740–820 no centro (faixa da Hotbar) quando visível — some rápido, não foi pego no scan.

## Erros de código
Nenhum erro Luau no Output. Aviso esperado: `ContentId: rbxassetid://203785492 failed` (asset de áudio/ícone) e `Assistant plugin version changed`.
