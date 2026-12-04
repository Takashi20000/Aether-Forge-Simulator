# Laudo final — Entrega 9 (2026-12-03)

Revisor: 08-revisor-qa. Veredito **somente leitura** (sem Play, sem gates — `verify.ps1` rodando no 04).
Base: `docs/qa/2026-12-03-fase1-hotfix.md` (APROVADO), gates selene 0/0, stylua ok, luau-lsp 0/0, `Blueprint.Validar()` `[PLANTA OK]` 47 pontos / nenhum par < 18 studs.

## Capturas (`.opencode/screenshots/tour/`)

1. `master_map_blueprint` — Planta 3 zonas (Z1/Z2/Z3) + Ponte/PonteZ2, casas 1–3, PraçaGamePasses, Forja, Bancada, AltarRebirth, ovos e obeliscos; rótulos "AltarRebirth"/"PracaGamePasses" levemente sobrepostos no diagrama — cosmético, fora do jogo. Não bloqueante.
2. `fase5_z1` — Praça Z1 com casas, cristais, altar/pedestal de pedra, HUD completo e legível. Sem defeito bloqueante.
3. `fase5_forja` — Placas "FORJA", "ZONA 1 — Carreira Inicial" e prompt "[E] Extrair Fragmentos" legíveis; jogador no centro. Sem defeito bloqueante.
4. `fase5_vip` — Salão dourado, trono com coroa, tapete com filetes e Cristal do Rei prismático ao norte; sem árvore/pilar interno. Cristal superexposto (branco estourado) = estético, não bloqueia.
5. `fase5_ponte` — Ponte de pedra com corrimãos de madeira e barreira neon rosa translúcida (`CanCollide=false`), passagem livre. Sem defeito bloqueante.
6. `fase5_z3` — Zona roxa com cristais rosa, obelisco e árvores; nenhum bastão flutuante. Sem defeito bloqueante.

## Matriz dos 20 itens

| # | Item | Status | Evidência |
|---|------|--------|-----------|
| 1 | Ouro não zera no upgrade | OK | GameServer 1079–1084 subtrai só o custo do saldo |
| 2 | Cristal some ao coletar | OK | `esconderCristal` 386–416 (Transparency 1, prompt/click off) |
| 3 | Ovo×forja Z2 separados | OK | Blueprint 64/65: (-26,180)×(26,180) = 52 studs |
| 4 | Fusão fora da rota | OK | Fusao (40,−22), fora das pontes; Validar Cristal_Z1_8×Forja ≥18 |
| 5 | Bancada olhando o centro | OK | Blueprint 47 Rot=90; WorldBuilder 403 aplica a rotação |
| 6 | Altar de rebirth fixo | OK | Blueprint 51 (−34,0); WorldBuilder 463–470 monta a partir da planta |
| 7 | Ilhas externas removidas | OK | Planta master só Z1/Z2/Z3 + pontes |
| 8 | Casa×game passes com praça própria | OK | `PracaGamePasses` no Blueprint; OvoPedra×Praça = 24,17 |
| 9 | Telhado sem clipping | OK | Casas 1–3 com telhado limpo em z1/master |
| 10 | Bastões flutuantes Z3 removidos | OK | Nenhuma peça "Bastao" no código; z3 limpo |
| 11 | Disco de pedra com colisão | OK | Peça sólida padrão (sem CanCollide=false); visível em z1 |
| 12 | Pontes com barreira | OK | Barreira neon visível em fase5_ponte, translúcida e não colidível |
| 13 | VIP sem árvore/pilar | OK | Interior limpo; pilares restantes são o portal oeste (funcional) |
| 14 | Cristal do Rei novo | OK | `ModelFactory.cristalRei()` + `CristalReal` visível em fase5_vip |
| 15 | Placa da forja acima da chaminé | OK | `alturaFusao`/etiqueta acima da estrutura (WorldBuilder 450) |
| 16 | Placa da bancada no PrimaryPart | OK | `etiqueta(bancada, …)` na peça BancadaGear (WorldBuilder 405) |
| 17 | Placas dos ovos acima da casca | OK | Casca assentada pela base; etiqueta ancorada ao ovo (WorldBuilder 418) |
| 18 | Pílulas 16–26 | OK | Hud 235–236: `ajustarTexto(l, 16, 26)` |
| 19 | Botões 18–28 e nível 18–30 | OK | Hud 120 `ajustarTexto(b, 18, 28)`; 294–296 `ajustarTexto(nivel, 18, 30)` |
| 20 | Prompt `[E]` 16–22 | OK | CustomPromptController 37–39 (Min 16/Max 22); legível em fase5_forja |

## Veredito

**APROVADO** — 20/20 itens conformes, nenhuma captura com defeito bloqueante e HUD sem sobreposição na PlayerList/Hotbar.
