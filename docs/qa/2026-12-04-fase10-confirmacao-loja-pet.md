# Laudo QA — confirmação final fase10 (Loja + Pet)

Data: 2026-12-04 | Agente: 08-revisor-qa | Alvo: cabeçalho da Loja e nome do pet (correções do `07`)

## Fotos

| Arquivo | Resultado | Evidência |
| --- | --- | --- |
| `.opencode/screenshots/tour/fase10_loja5.png` | SHOT_OK | "RUNAS COM GEMAS" inteiro (borda superior laranja visível, sem corte), ✕ dentro da moldura no canto sup. direito, "GAME PASSES" e card "Botas Aladas" abaixo |
| `.opencode/screenshots/tour/fase10_pets5.png` | SHOT_OK | "Golem de Rocha" em 2 linhas sem reticências, `x3` e `⚡ x1.2` legíveis, retrato do pet (ViewportFrame) renderizado |

## Observações (não reprovam)

- Não foi possível recolher Explorer/Properties por API/MCP (painéis são UI nativa do Studio, sem caminho Luau); ambos permaneceram abertos e cobrem a borda direita do viewport. Nenhuma das duas janelas auditadas fica sob eles.
- Na foto da Loja o 3º card ("Iman Etereo") encosta no rodapé do painel — dentro da moldura, apenas justo. Registrado como observação de layout, não como corte de cabeçalho.
- Seed usado: `InventarioPets = { Golem de Rocha = 3 }`, `Nivel = 5`, 3× `pet/Equipar`.

## Veredito

STATUS: APROVADO nas 2 fotos. Nenhum erro visível de texto cortado/truncado nos alvos. Studio devolvido a **Edit**.
