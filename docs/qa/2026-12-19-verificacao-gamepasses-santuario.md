# QA — Verificação Gamepasses/Vender e Santuário de Éter

- Data: 2026-12-19
- Base: `2d56a1b` + correção mínima em `src/client/Hud.luau`
- Gates: `tools/ci/verify.ps1` 5/5 (selene 0/0, stylua OK, luau-lsp 0/0, rojo build OK); `tools/verificar_handoff.ps1` HANDOFF OK
- Play MCP (`build.rbxlx` novo): console sem `MessageError`; apenas avisos esperados de DataStore em place local (`IsStudio=true`, `GameId=0`).

## 1. Gamepasses e botão Vender
- **Cards todos `POSSUI`/`ATIVO`:** no Play local de Studio, `MarketplaceService:UserOwnsGamePassAsync(UserId 186553542, id)` retornou `true` para todos os 11 passes. `MonetizationServer.carregar` → `Monetization.sincronizar` → `MonetizationEvent:FireClient` → `Hud.monetizacao` pinta os cards; não há checagem de ADM. `Nv.1/R0` vem do DataStore indisponível em place local.
- **Causa do botão `Vender 10 R$`:** `BtVenderAgora` fica em `Botoes.Legado`; `piscarVenda` (`Hud.luau`) e `Hud.monetizacao` usavam `FindFirstChild("BtVenderAgora")` sem recursão, então o rótulo nunca era atualizado (e o feedback "Vendendo..." não rodava). Corrigido para busca recursiva + `IconeTexto.aplicarEm`.
- **Testes pelo caminho real do `MonetizationEvent` (client real):**
  - `Passes = {}` → botão `Vender 10 R$`; 6 cards com preço + `COMPRAR`.
  - `Passes = {"MestreForja", "DobroXP"}` → botão `Vender Agora`; `Mestre da Forja` e `Dobro XP` `POSSUI`/`ATIVO`; demais `COMPRAR`.
  - Estado real do Studio (todos os passes) → botão `Vender Agora`; 6 cards `POSSUI`/`ATIVO`.
- **Conclusão:** para jogador comum, cards e botão concordam após a correção; no Studio todos aparecem ativos por comportamento do Marketplace local, não por ADM.

## 2. Santuário de Éter
- **`--:--` no print antigo:** artefato de captura via MCP `execute_luau` (`Hud.alternar("SantuarioEter")` em cópia de módulo sem `montar` só alterou `Visible`; `atualizar()` não rodou e o TextLabel ficou no texto inicial `"Próximo evento em --:--"`).
- **Fluxo normal (`AbrirSantuarioEter` servidor → `init.client` → `SantuarioEterPanel.abrir`):** `atualizar()` roda na abertura e em loop de 0,25 s; observado `"Próximo evento em 00:12"`, `00:16 → 00:14` em 1,1 s e `00:03` na captura nova `santuario_novo.png`.
- **`EterStatus` inicial:** servidor cria a pasta com `Ativo=false`, `Restante=45`, `Vida=1800`, `MaxVida=1800`, `Zona=2` antes dos jogadores; `publicarEter` atualiza a cada 0,5 s (curva `26→15→14` medida no client). `SantuarioEterPanel.atualizar` usa `tonumber(...) or 0` e `or Config.Eter.MaxHP`; nenhum `nil`/erro.

## Evidências
- `debug_screenshots/etapa_b/santuario_novo.png` (timer `MM:SS` + botão `Vender Agora`)
- `debug_screenshots/etapa_b/gamepasses_novo.png` (6 cards `POSSUI`/`ATIVO` + `Vender Agora`)
- `.opencode/screenshots/etapa_b/` (originais das capturas)

## Veredito
APROVADO (com correção do rótulo do Vender). Publicação não executada por instrução explícita.
