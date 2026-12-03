# Melhorias visuais — modelos, layout e ambiente

> Gerado em 2026-12-03 a partir do tour visual de 15 tomadas (`docs/handoffs/2026-12-03-tour.md`).
> Alvo: o mapa hoje é 100% procedural (`WorldBuilder` + `ModelFactory`), feito de Parts primitivas. A leitura em jogo é de "protótipo": volumes pequenos, tudo alinhado em grade e cenário vazio.

## 1. Diagnóstico do que o tour mostrou

| O que se vê hoje | Problema |
|---|---|
| `MaquinaFusao` = laje 12x2x12 | Estação invisível a 30 studs; sem silhueta, sem altura |
| Bancada coberta por um cristal | Layout sem hierarquia: o cenário tapa a estação |
| Portais pequenos, colados numa casinha | Não comunicam "portal para outra zona" |
| Barreira VIP lida como "dentro" | Falta marco: arco, portão, tapete, faixa |
| Ovos sem rótulo próprio | O jogador precisa chegar perto para entender o que é |
| Placa "R$" cortada na borda | Elemento 3D posicionado sem checar enquadramento |
| Ilhas = plataformas 150x150 com gramado | Sem penhasco, sem camadas, sem silhueta de rocha |
| Pontes = lajes 34x12 | Sem arco, sem guarda-corpo, sem leitura de "ponte" |
| Céu = 40% do quadro vazio na vista aérea | Falta cenário de fundo (ilhas distantes, camadas de nuvem) |
| Sol (esfera amarela) no centro da zona 1 | Quebra a leitura do lobby e ofusca as estações |

## 2. Princípios para todo asset procedural

1. **Silhueta primeiro.** Cada estação tem que ser reconhecível em preto puro a 40 studs. Teste: screenshot com `Lighting.ExposureCompensation = -3`.
2. **Escala de personagem.** Nada de estação com menos de 8 studs de altura; o jogador tem ~5. Forja/bancada/altar devem ter 10–14 studs de altura total.
3. **Composição em camadas.** Base (peso) → volume (função) → detalhe (escala) → emissivo (foco). Hoje quase tudo para na base.
4. **Assimetria controlada.** Quebrar a grade: rotações de 5–15°, peças deslocadas, alturas diferentes. Tudo alinhado em `x = ±30` lê como planilha.
5. **Paleta por zona.** Z1 pedra quente + verde; Z2 esmeralda + ciano; Z3 basalto + roxo. Metal e madeira só como acento.
6. **Emissivo é caro.** No máximo 1 ponto luminoso por estação + 1 `PointLight`, ou o bloom estoura (é a causa do cristal branco no spawn).
7. **Budget.** ≤ 120 parts por estação; ≤ 8.000 triângulos por MeshPart; ≤ 2.500 parts no mapa inteiro.

## 3. Reconstrução das estações

| Estação | Hoje | Proposta | Parts |
|---|---|---|---:|
| **Forja** | laje 14x2x14 + bigorna pequena | Fornalha de pedra 10 studs de altura, chaminé, boca de magma com luz, bigorna grande na frente, carrinho de minério | ~45 |
| **Bancada de Gear** | laje + mesa baixa | Bancada de trabalho com estante de picaretas na parede, suporte de ferramentas, luz de oficina | ~35 |
| **Máquina de Fusão** | laje + 3 discos + esfera | Câmara de vidro central, 4 pilares com runas, anéis orbitais, núcleo flutuante, tubos | ~30 |
| **Altar de Rebirth** | laje 16x2x16 + anel | Escadaria de 3 degraus, obelisco central, 4 tochas, runas no piso, feixe de luz vertical | ~50 |
| **Pedestais de ovos** | 3 pedestais idênticos | Cada ovo com vitrine própria (cúpula + placa de preço + cor do ovo), alturas diferentes | ~30 cada |
| **Sala VIP** | piso dourado + 4 colunas + baú | Portal de entrada com cortina de energia, tapete, trono, vitrines de passe, iluminação dourada | ~70 |
| **Portais** | painel pequeno | Arco monumental de 16 studs, portal de energia animado, placa com nível exigido e destino | ~40 cada |
| **Spawn** | plataforma | Plataforma elevada com escada, placa de boas-vindas, linha de visão direta para a Forja | ~25 |

## 4. Replanejamento do lobby

Layout atual (tudo em `lobby`, `z` fixo):

```
       ovos(-34)   ovos(0)   ovos(34)      z = -12
 forja(-30)                     bancada(30) z = +14
              fusao(0)                       z = +34
               altar(0)                      z = -36
```

Problemas: a fusão fica no eixo de caminhada, os ovos ficam atrás do spawn, a bancada é coberta por cristal da zona 1, e a VIP está a 50 studs na diagonal sem caminho.

Proposta:

1. **Eixo principal** do spawn (z = -60) até a Forja (z = 0), reto e largo — o jogador vê a Forja ao nascer.
2. **Praça central** em volta da Forja: Bancada à direita (x = +26), Fusão à esquerda (x = -26), ambas giradas 20° para a praça.
3. **Altar** ao fundo (z = +40), elevado 3 studs, visível por cima da praça.
4. **Ovos** em semicírculo atrás do spawn (z = -80), com corredor de 6 studs entre eles.
5. **VIP** ligada por caminho de pedra a partir da praça, com arco de entrada visível de longe.
6. **Cristais** só a partir de 40 studs do lobby, nunca entre o spawn e uma estação.

## 5. Ambiente, áreas e arredores

1. **Ilhas.** Trocar a plataforma chapada por: topo com gramado irregular, borda de penhasco (3–5 camadas de rocha com offset), raízes penduradas embaixo. Silhueta deve ser irregular vista de longe.
2. **Pontes.** Arco de pedra com guarda-corpo e lanternas a cada 12 studs. Hoje são lajes rasas sem leitura.
3. **Fundo.** Duas camadas de ilhas distantes (silhueta escura, sem colisão) + mar de nuvens com 3 alturas. Isso resolve o "40% de céu vazio".
4. **Props.** Ruínas, árvores de 3 tamanhos, lanternas, cristais decorativos pequenos, cachoeira em uma ilha. Sem props, qualquer composição parece vazia.
5. **Iluminação.** Reduzir `Brightness` e a quantidade de `PointLight`; usar `Atmosphere` com densidade menor e `ColorCorrection` suave. Corrigir o overbright do spawn/cristais (o cristal da zona 1 vira blob branco).
6. **Sol.** Sair do centro da zona 1: reposicionar para o horizonte ou remover a esfera e deixar só o brilho no céu.
7. **Chão.** Variar material por zona (grama, musgo, basalto) e adicionar manchas de cor — hoje é um tapete verde uniforme.

## 6. Critérios de aceite

- Screenshot antes/depois por estação, no mesmo ângulo do tour.
- Estação reconhecível em silhueta (teste de exposição −3).
- `[HUD OK]` mantido; nenhuma estação a menos de 25 studs do spawn.
- ≤ 2.500 parts no mapa; Play sem erro de módulo; FPS ≥ 30 no mobile.

## 7. Ordem de execução sugerida

| Prioridade | Item | Dono |
|---|---|---|
| P0 | Correção do overbright + sol fora do lobby | 06 |
| P0 | Layout do lobby (eixo spawn → forja) | 06 |
| P1 | Reconstruir Forja, Bancada e Fusão | 06 + 05 |
| P1 | Portal e entrada VIP | 06 + 05 |
| P1 | Ilhas com penhasco e fundo com ilhas distantes | 06 |
| P2 | Ovos em vitrine, altar com escadaria, props de ambiente | 06 + 05 |
| P2 | Substituir Forja/Bancada por `MeshPart` dos FBX já exportados | 05 |

## 8. P0 imediato — iluminação (números medidos)

O maior ganho por menor esforço está em `WorldBuilder` (~linha 191). Valores atuais e o efeito em jogo:

| Propriedade | Hoje | Efeito observado | Sugestão |
|---|---|---|---|
| `Atmosphere.Haze` | `1.6` | tudo além de ~200 studs vira leite azul; ilhas parecem flutuar no nada | `0.4 – 0.6` |
| `Atmosphere.Density` | `0.3` | névoa densa no horizonte, some o relevo | `0.2 – 0.25` |
| `Lighting.Brightness` | `1.25` | grama vira verde-limão com `Material.Grass` | `1.0` + escurecer a cor do gramado |
| `ColorCorrection.Saturation` | `0.08` | somado ao acima, estoura o verde | `0.0` a `-0.05` |
| `Bloom.Intensity` / `Threshold` | `0.18` / `1.35` | cristais e altares viram blobs brancos | `0.10` / `1.6` |
| `ClockTime` | `15.2` | sol alto e duro, sombras curtas | `16.5 – 17.0` (luz rasante) |

Depois de mexer, refazer as tomadas 01, 05, 06 e 09 — são as que mais sofrem.

## 9. O que cada print mostra (`.opencode/screenshots/tour/`)

| Arquivo | O que aparece | Problema principal |
|---|---|---|
| `01_aerea` | as 3 ilhas, passarelas, cristais | ~40% de céu vazio; sombras das ilhas projetadas no vazio; sem cenário de fundo |
| `02_zona1` | Clareira com casas, cristais e estações | estações menores que as casas; tudo alinhado em grade |
| `03_zona2` | Vale com 10 cristais ciano e pilares escuros | ilha é uma lâmina plana; borda sem penhasco |
| `04_zona3` | Núcleo com cristais rosa | idem; nada indica "zona mais difícil" |
| `05_forja` | tábua marrom + 5 tochas + bigorna mínima | a forja é menor que a casa laranja ao lado; placa "R$" cortada na borda |
| `06_bancada` | tábua + objeto laranja; billboard solto | o rótulo flutua sem se ligar ao objeto; cristal no primeiro plano |
| `07_ovos` | 3 blobs pastel na grama, com coroa | não há pedestal nem vitrine; o ovo parece doce caído |
| `08_fusao` | plataforma + 4 pilares + câmara + orbe com anéis | único modelo que lê como máquina (corrigido nesta entrega) |
| `09_altar` | plataforma branca estourada + cubos | overbright apaga o relevo; lê como "laje iluminada" |
| `10_vip_fora` | piso dourado, 4 colunas, baú | colunas são tábuas em pé; barreira é um painel fino |
| `11_vip_dentro` | mesmo conjunto, mais perto | pátio vazio: sem tapete, trono, vitrine ou iluminação própria |
| `12_portais` | retângulo magenta gigante sobre a ponte | portal é um `Part` plano, sem arco, sem moldura, sem animação |
| `13_hud` | barra de nível/XP, painel de recursos, 6 botões | ok |
| `14_hud_pets` | janela de fusão com lista cinza-claro | fundo padrão do `ScrollingFrame`; texto de estado vazio quase ilegível |
| `15_hud_loja` | loja com `Ovo de Pedra · 100 g`, `1.0K g`, `10.0K g` | ok (preço corrigido nesta entrega) |
