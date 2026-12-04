# Tour Visual V2a — palcos 1x e 3x do ovo (2026-12-04)

Operador autorizou 16:9, sem F11. Studio MCP, Play em Edit ao final.

## Passos
- [TESTE OK] Teleporte ao `Pedestal` de `workspace.AetherForge.Estacoes.Ovo_Pedra` (33, 2.28, -57.16) + HRP em Y=5.
- [TESTE FALHOU] Seed `{Ouro=5000,...}` :: não existe RemoteFunction de seed em ReplicatedStorage (varredura de nomes com "qa"/"seed" retornou vazio; `seedOk=false`). Economia veio do save real (Ouro 5000→4800→...→4100, Gemas 500).
- [TESTE OK] `EggHatchQA:Invoke("abrir","Pedra")` + `animar(1)`; `estado.Animando=true` (1ª e 2ª chamadas).
- [TESTE OK] Palco 1x: capturado ovo no pedestal com faíscas douradas e rachaduras brancas na base; nenhum quadro vazio.
- [TESTE FALHOU] Palco 3x: duas tentativas (espera 0,8 s e espera 0) capturaram a **revelação**, não os 3 ovos em leque. `Animando=true` no retorno, mas a revelação aparece em <1,5 s; janela do palco 3x não é observável por captura.
- [TESTE OK] Revelação 3x: 3 cards lado a lado (Golem de Rocha ×2 Comum ×1.20 / Cristalito Raro ×1.90), nome + badge + ⚡ x + botão Continuar visíveis, sem quadros vazios.

## Evidência
- `shot.ps1` negado por permissão de shell (2 tentativas) → capturas via MCP `screen_capture` (inline), **arquivos não gravados** em `.opencode/screenshots/tour/`.
- Output: nenhum erro de módulo. Aviso: `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (6×) — asset de ícone/imagem com tipo errado.

## Veredito
REPROVADO no item 3x (palco não visualizável) e no seed QA inexistente. Revelação 3x e palco 1x aprovados.
