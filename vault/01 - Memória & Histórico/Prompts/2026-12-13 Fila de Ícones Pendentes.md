# 2026-12-13 — Fila de ícones só com pendentes

## Prompt (resumo fiel)

> "Atualize a automação de ícones (`manifesto_icones.json`, `.progresso_icones.json`,
> `pipeline_icones_gemini.py` e `gemini_auto_fila.js`) para excluir/marcar como concluídos os ícones
> já gerados ou já existentes em `assets/icons/` / `ids_roblox_icones.json`, garantindo que a fila do
> Gemini gere apenas o que falta. Considere prontos os 24 ícones produzidos antes do limite da conta,
> registre-os no progresso e mantenha o mapeamento completo de 72 chaves. Faça `gerar-js` e `vigiar`
> ignorarem concluídos, com `--apenas <chave_ou_id>` para forçar, regenere o JS e valide."

## O que foi feito

- **Manifesto:** 24 chaves receberam `"pendente": false` + `"origem": "grade_manual (...)"` +
  `"geradoEm"`. Os nomes do catálogo antigo foram resolvidos por sinônimo
  (`FatiaPetDragao → FatiaPet`, `ConfeteEstrela → Confete`, `SacoMoedas → Loja`). Nenhum alias ou
  arte foi removido: o mapeamento de 72 chaves (54 artes + 18 aliases) continua completo.
- **Progresso:** `tools/.progresso_icones.json` ganhou `excluidos_ou_gerados` com os 24 registros
  (estado local; o arquivo é gitignored). O manifesto é a fonte versionada.
- **Pipeline:** `motivos_conclusao` reúne quatro fontes — marcação no manifesto, progresso,
  `assetId` publicado e PNG com assinatura válida em `assets/icons/`. `artes_pendentes` alimenta
  `gerar-js` e `vigiar`; `--apenas` força uma arte por id, chave ou arquivo.
- **Validação de assinatura:** SVG baixado como `.png` deixa de contar como ícone pronto
  (`imagem_valida` confere PNG/JPEG/WebP/GIF/BMP).

## Resultado

| Item | Antes | Depois |
|---|---|---|
| Prompts na fila do Gemini | 54 | **31** |
| Artes concluídas | 0 | **23** |
| Chaves marcadas | — | 24 (23 artes + 1 sinônimo) |

## Achado importante

`assets/icons/01_Ouro.png` é um **SVG de 1,6 MB** (`<svg width="1000">` com um PNG embutido em
base64) salvo com extensão `.png`. O pipeline agora rejeita o arquivo na validação de assinatura, mas
o ícone precisa ser extraído/tratado antes de subir. `assets/triagem-gemini/` guarda 23 PNGs
1024×1024 válidos + esse SVG — material de triagem do usuário, não commitado.
