# Roleta da Sorte & HUD

Sistema da v2.4.0. Substitui o antigo painel de botões por uma grade de cards "alta dopamina" e
adiciona a roleta como principal laço de recompensa diário.

## Fatias e pesos

| Fatia | Peso | Prêmio | Observação |
|---|---|---|---|
| Pacote de Ouro | 30% | `750 × 2^(zona−1)` | Escala com a zona mais alta liberada |
| +15 Gemas | 30% | 15 Gemas | Crédito imediato |
| Poção de Ouro | 24% | `ouro_15` | +50% de ouro por 15 min, vai para `BoostInventory` |
| Poção de Dano | 12% | `dano_15` | +50% de dano por 15 min |
| Pet Lendário | 4% | Dragão Prismático | Entra no inventário por `InstanceId` (GUID) |

## Preços

| Pacote | Gemas | Robux |
|---|---|---|
| 1 giro | 25 | 19 R$ |
| 3 giros | 70 | 49 R$ |
| 10 giros | 220 | 149 R$ |

Giro grátis a cada **3 horas** (`IntervaloGratis = 10800`). O servidor grava `LastFreeSpinTime`
antes do sorteio e devolve `RoletaGratisEm` no estado; o cliente só desenha o cronômetro.

## Autoridade

`GameServer.girarRoleta` valida modo, pacote, saldo e espaço no inventário **antes** de cobrar,
sorteia com pesos, aplica o prêmio no perfil e devolve `RoletaResultado` com `Indice`, texto,
ícone e cor de cada giro. O cliente anima o disco até o índice recebido — nunca escolhe o prêmio.
Modo Robux responde `RoletaErro { Motivo = "robux" }` enquanto não houver Developer Product.

## HUD

- **Grade 2×2:** Loja (amarelo), Presentes (verde), Diário (rosa), Códigos (azul).
- **Banner:** `ROLETA DA SORTE` com `UIGradient` arco-íris e selo `GRÁTIS!` pulsante (`UIScale`).
- **Tempo:** abre os presentes e mostra `Tempo · MM:SS` do próximo slot não coletado.
- **Direita:** atalhos compactos Pets, Poções e Configurações, sem cobrir o painel de status.
- **Buffs:** `ChipsBuffs` sob a barra superior com `Tipo +% · MM:SS` por boost ativo.
- **Guia:** 6 passos derivados do estado (mochila → vender → ovo → extrator → Rebirth → zona).

## Preferências (perfil)

`Som`, `Popups` e `Guia` são salvos em `Dados.Preferencias` e aplicados na entrada; o botão
`Configurações` alterna e envia `AetherEvent ("Preferencias", snapshot)`.
