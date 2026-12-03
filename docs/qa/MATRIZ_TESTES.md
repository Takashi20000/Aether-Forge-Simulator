# Matriz de Testes — Aether Forge Simulator

Todo teste imprime no Output `[TESTE OK] <id> <nome>` ou `[TESTE FALHOU] <id> <nome> :: <motivo>`.

| ID | Teste | Como executar | Esperado |
|---|---|---|---|
| T1 | Extração por clique | clicar em cristal da zona 1 | carga sobe, cristal regenera |
| T2 | Extração por prompt | `ProximityPrompt` do cristal | mesmo resultado de T1 |
| T3 | Venda na forja | prompt da forja com carga > 0 | ouro sobe, carga zera, XP aplicado |
| T4 | Compra de gear | `EvoluirGear` com ouro suficiente | tier +1, poder/cooldown mudam |
| T4B | Upgrades | comprar Mochila e Velocidade | capacidade +100, WalkSpeed +4 |
| T5 | Ovos | comprar 1 ovo de cada tipo | pet entra no inventário, ouro debita |
| T6 | Fusão | 3 pets iguais → fundir | 3 viram 1 do próximo estágio |
| T7 | Rebirth | nível 8 + 25k | rebirth +1, bônus aplicado, reset correto |
| T8 | Código | resgatar `FORJA2026` duas vezes | primeira credita, segunda recusa |
| T9 | Meteoro | aguardar 180 s ou disparar | anúncio, recompensa única |
| T10 | Game Pass | `MestreForja` ativo | "Vender Agora" funciona |
| T11 | Portais | tocar portal com nível baixo | teleporta de volta + aviso |
| T12 | HUD | Play em 1280×720 e 1920×1080 | `[HUD OK]` |
| T13 | Persistência | sair e voltar (com API Services) | dados restaurados |
| T14 | Dupe | duas compras no mesmo instante | apenas uma aplicada |

## Como rodar os testes com estado determinístico

`execute_luau` roda em uma VM isolada: `require(DataManager)` ali instancia uma segunda cópia e **não** altera o servidor vivo. Por isso o servidor expõe, **somente no Studio**, a `RemoteFunction` `ReplicatedStorage.AetherTeste`:

```lua
local teste = game:GetService("ReplicatedStorage"):WaitForChild("AetherTeste")
teste:InvokeServer("seed", { Ouro = 25000, Nivel = 8, Upgrades = { Mochila = 0, Velocidade = 0 },
    InventarioPets = { ["Golem de Rocha|Normal"] = 3 } })
local estado = teste:InvokeServer("estado")   -- Ouro, Nivel, Upgrades, InventarioPets, WalkSpeed...
```

Em produção o remote não é criado (`RunService:IsStudio()`). Testes que exigem seed: T4B, T6, T7.

## Critério de HUD (auditoria matemática)

Com `vp = workspace.CurrentCamera.ViewportSize`, reprova quem, visível e com área > 0, invadir:

1. **PlayerList**: `x + w > vp.X - 220` **e** `y < 160`, ignorando `TextLabel` com `BackgroundTransparency == 1` (não há fundo para cobrir) e janelas modais (`janela(...)` nasce `Visible = false`).
2. **Hotbar**: faixa central inferior — `|x + w/2 - vp.X/2| < 340` **e** `y + h > vp.Y - 90`. O hotbar do Roblox é central; painéis no canto inferior direito não colidem com ele.

## Gates automáticos

```powershell
selene src/
stylua --check src/
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json src/
rojo build default.project.json -o build.rbxlx
```

## Critérios de reprovação

- Erro de módulo ou `attempt to index nil` no Output.
- `[TESTE FALHOU]` em qualquer ID obrigatório.
- `[HUD ERRO]`.
- `selene` > 0, `stylua --check` com diff, `luau-lsp` > 0, build falhando.

## Avisos que não reprovam

- `StudioAccessToApisNotAllowed` (DataStore em memória).
- `GamePassId = 0` (passes ainda não publicados).
- Renderização preta por Studio minimizado — restaurar a janela e capturar de novo.
- **25 cristais na pasta `Cristais`** não é duplicata: são 6 + 8 + 10 das zonas (24) mais o `CristalReal` exclusivo do `WorldBuilder` (linha ~465). O teste de idempotência deve contar 25, não 24.
