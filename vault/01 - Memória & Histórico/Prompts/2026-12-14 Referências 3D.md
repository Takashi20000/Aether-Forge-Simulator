# 2026-12-14 — Referências 3D para o Blender

## Prompt (resumo fiel)

> "Reaproveite a arquitetura dos ícones 2D e crie um fluxo paralelo e isolado de geração e
> download de imagens de referência para modelos 3D (ovos, bancadas, cristais, extratores,
> pets, fênix), salvando em uma pasta dedicada para uso no Blender."

## Estrutura

| Arquivo | Papel |
|---|---|
| `tools/manifesto_3d.json` | 28 referências: 3 ovos, 6 estações, 4 cristais, 3 extratores, 6 pets e 6 cenários |
| `tools/pipeline_refs_3d.py` | Gera a fila e o extrator; organiza as imagens em `assets/refs-3d/` |
| `tools/gemini_fila_3d.js` | Fila no Console do Gemini (gerado) |
| `tools/baixar_3d_gemini.js` | Extrator da conversa (gerado) |
| `assets/refs-3d/` | Destino versionado, 1024×1024 |
| `assets/triagem-3d/` | Rascunho bruto, no `.gitignore` |

## Decisões

- **Prompts em inglês** com sufixo fixo: objeto único, vista três quartos, fundo cinza sólido
  `#C8C8C8`, sem sombra no chão, sem texto. O fundo neutro serve ao Blender como contraste e
  não atrapalha o recorte manual.
- **Sem remoção de fundo** nas referências: diferente dos ícones, aqui o PNG é referência de
  forma, não asset de UI. O organizador apenas recorta o objeto e centraliza em 1024×1024.
- **Canvas em vez de `fetch`**: o Gemini serve a imagem por `blob:`, e `fetch` ali esbarra na
  CSP. `canvas.toBlob("image/png")` baixa o bitmap já renderizado, sem rede.
- **`PULAR_INDICES`** no extrator evita rebaixar o que já está em `assets/refs-3d/`.
- **Nada vai para a Open Cloud**: referências 3D não são assets do jogo.

## Comandos

```powershell
# 1) gerar/regenerar a fila (opcionalmente fatiada)
python tools/pipeline_refs_3d.py --modo gerar-fila --inicio 1 --fim 28

# 2) colar tools/gemini_fila_3d.js no Console do Gemini

# 3) organizar o que caiu em Downloads ou em assets/triagem-3d
python tools/pipeline_refs_3d.py --modo organizar
```

A ponte `python tools/pipeline_icones_gemini.py --modo refs-3d ...` chama o script 3D sem
tocar no fluxo dos ícones.

## Validação

- `node --check` nos dois scripts: OK.
- `verify.ps1` 5/5 e `verificar_handoff.ps1` HANDOFF OK.
- Teste do organizador com PNG sintético 1400×1000 → `assets/refs-3d/3d_01_OvoPedra.png`
  1024×1024 (artefato de teste removido em seguida).
