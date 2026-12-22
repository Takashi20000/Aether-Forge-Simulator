---
id: template-novo-pet
tipo: template
dominio: gameplay
status: template
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: []
tags: [template, sistema]
---

# Template - Novo Pet

> Use ao planejar pet novo. Fontes: `GameConfig.Ovos`, `Economy.MultiplicadorPet`, `DiarioConfig`, `IconsConfig`. Depois de implementar, atualize [[Pets e Raridades]] e [[Ovos e Probabilidades]].

## Identificacao

- **Nome ASCII (chave):** | **Nome exibido (`UiTheme.nomePet`):**
- **Ovo:** Pedra / Cristalino / Cosmico
- **Raridade:** Comum / Incomum / Raro / Epico / Lendario / Mitico
- **Chance no ovo:** (soma das chances do ovo = 1,00)

## Economia

| Campo | Valor |
|---|---:|
| Multiplicador de ouro | |
| Multiplicador de XP | |
| Faixa permitida da raridade (Economy) | |
| Multiplicadores de estagio | x1,0 / x1,65 / x2,5 |

## Integracao

- [ ] Entrada em `GameConfig.Ovos` (e `Pets` se exclusivo)
- [ ] `DiarioConfig`/colecao (12 atuais) atualizado se entrar no catalogo
- [ ] Icone real em `IconsConfig` (sem ID ficticio)
- [ ] Validação de inventario/slots e fusao (`Nome|Estagio`)
- [ ] Teste em Studio + `verify.ps1` + prints 16:9

## Ligacoes

- [[Pets e Raridades]] · [[Ovos e Probabilidades]] · [[Fusao de Pets]] · [[MOC - Sistemas de Gameplay]]
