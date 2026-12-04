# Laudo QA — Tour Visual V1 · Fase 2 (modal do ovo + animação 1x)

Data: 2026-12-04 · Revisor: 08-revisor-qa · Place: 109182943303424 (UPDATE 1)
Modo: Playtest Studio, captura em janela 16:9 (autorizada pelo operador, sem F11).

## Veredito: REPROVADO

## Passos
| # | Passo | Resultado |
|---|-------|-----------|
| 1 | Play + 2 s | [TESTE OK] play iniciou, sem erro de módulo |
| 2 | Teleporte ao Pedestal + seed 5000/500 + `EggHatchQA:Invoke("abrir","Pedra")` | [TESTE OK] `abrir -> true` |
| 3 | Modal `fase2_modal` | [TESTE OK] título, preço, chances, 1x/3x/Auto presentes · **[HUD ERRO] botão Fechar** |
| 4 | `animar 1` + 1,25 s | [TESTE OK] `Animando=true Revelacao=false Ouro=4900` |
| 5 | Captura `fase2_anim1x` | [TESTE FALHOU] palco do ovo não capturado — PNG saiu já na revelação |
| 6 | +2 s | [TESTE OK] `Revelacao=true Ouro=4900` (caiu 100) |
| 7 | Captura `fase2_revelacao1x` | [TESTE OK] card com nome, badge, ⚡ x1.20 e Continuar |

## HUD
- [HUD OK] sem sobreposição: modal em `pos 360,43 size 640x500` (viewport 1351x694) → não invade PlayerList (`X>1131`) nem faixa da Hotbar (`bottom 543 < 604`).
- [HUD ERRO] botão **Fechar**: `Text='✕'` (U+2715), `TextColor3=1,1,1`, bg vermelho `1,0.392,0.392`, 46x46 — na tela aparece como **quadrado vermelho vazio**, o glifo não renderiza. Trocar por `X` (ASCII, como os outros botões do jogo) ou por ImageLabel.
- [HUD AVISO] contraste baixo: "Continuar" (texto cinza-escuro sobre teal) e "Abrir 3x — 300 ouro" (texto escuro sobre roxo) parecem desabilitados.
- [HUD AVISO] modal 640x500 no estado "aberto" tem ~1/3 inferior vazio (conteúdo termina em y≈430 de 500).

## Capturas
- `.opencode/screenshots/tour/fase2_modal.png` — painel central "Ovo de Pedra", "Preço unitário: 100 ouro", "Chances: Comum 65% · Raro 25% · Épico 8% · Lendário 2%", botões verde "Abrir 1x — 100 ouro", roxo "Abrir 3x — 300 ouro", "Auto: OFF" e rodapé "O servidor valida saldo…". Sem corte nem sobreposição com HUD; Fechar = quadrado vermelho sem ✕.
- `.opencode/screenshots/tour/fase2_anim1x.png` — **não** mostra a animação: saiu com o card de revelação ("Golem de Rocha", Comum, ⚡ x1.20, Continuar). A janela de animação é mais curta que a latência do `shot.ps1` (~4 s). Evidência do palco/rachaduras: **ausente**.
- `.opencode/screenshots/tour/fase2_revelacao1x.png` — card de pet centralizado: nome "Golem de Rocha", badge cinza "Comum", "⚡ x1.20" em dourado, botão "Continuar" visível e dentro do painel (pos 546,445 260x58), texto de baixo contraste.

## Erros
- 6× `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (asset de conteúdo com tipo errado).
- Avisos de harness (não reprovam): `AetherTeste` é **RemoteFunction** (`:InvokeServer`), `EggHatchQA` é **BindableFunction** (`:Invoke`) — a instrução do handoff dizia `:Invoke` para os dois.

## Pendências para o orquestrador
1. Corrigir o glifo do botão Fechar do modal (usar "X" ASCII).
2. Revisar contraste de "Continuar" e "Abrir 3x".
3. Prover um gancho de pausa (ex. `qa:Invoke("pausarAnimacao", true)`) ou alongar a animação para permitir captura do palco.
4. Investigar o asset `203785492` com tipo incompatível.
