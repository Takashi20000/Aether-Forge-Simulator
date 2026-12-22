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

## Identificação

- **Nome ASCII (chave):** | **Nome exibido (`UiTheme.nomePet`):**
- **Ovo:** Pedra / Cristalino / Cósmico
- **Raridade:** Comum / Incomum / Raro / Épico / Lendário / Mítico
- **Chance no ovo:** (soma das chances do ovo = 1,00)

## Economia

| Campo | Valor |
|---|---:|
| Multiplicador de ouro | |
| Multiplicador de XP | |
| Faixa permitida da raridade (Economy) | |
| Multiplicadores de estágio | x1,0 / x1,65 / x2,5 |

## Integração

- [ ] Entrada em `GameConfig.Ovos` (e `Pets` se exclusivo)
- [ ] `DiarioConfig`/coleção (12 atuais) atualizado se entrar no catálogo
- [ ] Ícone real em `IconsConfig` (sem ID fictício)
- [ ] Validação de inventario/slots e fusão (`Nome|Estagio`)
- [ ] Teste em Studio + `verify.ps1` + prints 16:9

## Ligações

- [[Pets e Raridades]] · [[Ovos e Probabilidades]] · [[Fusao de Pets]] · [[MOC - Sistemas de Gameplay]]
