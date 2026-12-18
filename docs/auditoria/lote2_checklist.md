# Lote 2 (Etapa C) — checklist de preparo

Status atual: `modelos_lote2_prontos.zip` **não encontrado** em `assets/` (verificação automática).

## Quando o zip chegar

1. Colocar o arquivo em `assets/modelos_lote2_prontos.zip` (ou pasta `assets/lote2/`).
2. Rodar preflight (não sobrescreve `Assets3D.rbxm`):

```powershell
python tools/preparar_lote2.py --zip assets/modelos_lote2_prontos.zip
# ou
python tools/preparar_lote2.py --dir assets/lote2
```

3. Critério: cada asset `<= 9500` triângulos. O script gera `docs/auditoria/lote2_preflight.json`.
4. Só importar no Roblox Studio após validação. Não sobrescrever `assets/Assets3D.rbxm` sem validar visualmente e sem backup.
5. Importação sugerida (manual/Studio):
   - importar lote em container temporário (`ReplicatedStorage.__lote2_import` ou `Workspace.__lote2_import`);
   - conferir escala/pivô/material/colisão;
   - promover para `Assets3D` somente os aprovados;
   - exportar `assets/Assets3D.rbxm` apenas após validação.

## Observações
- `tools/preparar_lote2.py` usa Blender para contagem de triângulos quando disponível.
- Sem Blender no PATH, o script ainda inventaria arquivos, mas marca triângulos como não contados.
