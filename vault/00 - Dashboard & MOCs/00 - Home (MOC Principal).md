# Aether Forge Simulator — MOC Principal

Simulador incremental de extração de cristais na Roblox (Rojo + Luau `--!strict`).

## Estado atual

**v2.5.5** — README fiel ao código, 72/72 ícones publicados e 33 referências 3D. Gates 5/5, HANDOFF OK, Publish automático via Open Cloud.

| Sistema | Nota |
|---|---|
| Roleta da Sorte | [[Roleta da Sorte & HUD]] |
| HUD e modais | [[Roleta da Sorte & HUD]] |
| Mapa 3D | [[Ilhas, Estações e Portais]] |
| Histórico | [[Linha do Tempo & Devlog]] |
| Roadmap | [[01 - Roadmap & Kanban]] |
| Prompts | [[Índice de Prompts]] |

## Versões

- **v2.4.0** — roleta da sorte, HUD por referência, vitrine `GIROS DA SORTE`, 5 melhorias de retenção.
- **v2.3.1** — texto branco + outline preto, presentes em 3 faixas, sons locais, guia.
- **v2.3.0** — hub de códigos, baú 3D no Hub Central, juice de extração.
- **v2.2.0** — Cristal de Éter instável.

## Regras inegociáveis

1. `--!strict` em todo `.luau`; só `task.wait/spawn/delay`.
2. Texto visível 100% em pt-BR com acentuação (`Pets`, `Rebirth` e `XP` ficam em inglês).
3. Texto branco `#FFFFFF` + `UIStroke` preto em HUD, modais e `BillboardGui`s.
4. Robux sempre inteiro (`%d R$`); números abreviados `K`…`Dc`.
5. Servidor autoritativo: nenhum valor de economia confia no cliente.
