# QA — Reconstrói 5 Fases · auditoria mecânica Fases 3 e 4

- **Data:** 2026-12-03 · **Agente:** `08-revisor-qa` · **Studio:** placeId 109182943303424
- **Veredito:** **BLOQUEADO** — a sessão de Play auditada roda código **anterior à Fase 3**.
  Estúdio ficou em **Edit** no fim; nenhum arquivo do jogo foi alterado.

## Evidência de Play obsoleto

| Prova | Leitura |
|---|---|
| `MeteoroColossal` após `DispararMeteoro` | existe em **`(0, 45, 30)`** — é a `Config.Meteoro.Posicao` legada |
| Queda | nunca ocorre: sem tween, `Y` continua 45 após 5 s |
| `AlertaMeteoro` | **ausente** (a Fase 3 o cria imediatamente) |
| `ProximityPrompt` no meteoro | **ausente**; `ClickDetector` presente (código antigo) |
| `HP` | 3000 (inalterado, sem etiqueta de prioridade) |
| Boot log | só `[PORTAO2 ...]` e `[PLANTA ...]` (Fase 2), nenhum log de Fase 3 |

O Play foi iniciado em rodada anterior e nunca reiniciado, então o servidor não
recarregou `GameServer.luau`/`CustomPromptController.luau` do commit atual.

## Gates (via `tools/ci/lint.ps1`)

```text
=== selene ===      0 errors, 0 warnings, 0 parse errors   [OK]
=== stylua --check ===  TOTAL: 0                            [OK]
luau-lsp / rojo build  -> NAO EXECUTADOS: "permission.rejected: shell" ao subagente
```

`types.ps1` e `rojo build` foram negados pelo sandbox do subagente (allowlist), logo
o gate de tipos/build **não foi verificado nesta rodada** — precisa ser rodado pelo orquestrador.

## Testes mecânicos (todos invalidados pela sessão obsoleta)

Impresso no Output:

```text
[TESTE FALHOU] extrator-raio :: cristais=0   (caminho real: Workspace.AetherForge.Cristais, 25 filhos)
[TESTE FALHOU] frenesi       :: aviso=nil recarga=nil base=0 frenesi=0
[TESTE FALHOU] meteoro-spawn :: alerta=false rocha=true y=45 pp=false cd=true
[TESTE FALHOU] prompt-custom  :: custom=0
```

- `Cristais` achado em `Workspace.AetherForge.Cristais` (25 filhos) só na 2ª passada; a 1ª
  procurou em `Workspace.Cristais`. Contagem de 25 confere com a nota da matriz.
- `Backpack` do jogador **vazio**: nenhuma Tool (`Extrator Etéreo`) entregue neste Play.
  Pode ser sintoma do build antigo ou de `darFerramenta` não rodar no respawn — reavaliar à limpo.
- `AetherTeste("estado")` responde e tem as chaves esperadas (Ouro, Nivel, Fragmentos, ...).

## HUD — não certificável nesta sessão

```text
[INFO] viewport=960x675
[HUD ERRO] PlayerList/Hotbar  Players.Tugossauro.PlayerGui.MapaBlueprint.Frame  pos=0,0 / -214,-88
[HUD ERRO] Hotbar            AetherHud.Botoes  pos=588,355 size=360x250 bg=1
```

- `MapaBlueprint` é **resíduo de auditoria** (ScreenGui desenhado pela Fase 1 no mesmo Play),
  não vem de `src/` — contamina qualquer matriz de colisão.
- `AetherHud.Botoes` tem `BackgroundTransparency = 1` (container); o único filho opaco
  `BtVenderAgora` (588,551) é painel do canto inferior direito, **isento** pela regra da matriz.
- `JanelaPets.Lista.*` (x≈22，y 553+) só apareceu por meu laço não subir a hierarquia `Visible`.

**Conclusão HUD:** nenhuma violação real comprovada; auditoria precisa de Play limpo e viewport ≥1280×720.

## Avisos esperados (não reprovam)

- `ContentId: rbxassetid://203785492 failed ...` (asset do place) ×6.
- `Assistant plugin version changed ...` (plugin, reiniciar Studio).

## Próximos passos (para o orquestrador)

1. `start_stop_play` → Edit → **Play novo** para carregar o código da Fase 3/4.
2. Rodar `tools/ci/types.ps1` e `rojo build` (o subagente não tem shell liberado).
3. Repetir os 5 testes com `Workspace.AetherForge.Cristais` e verificar entrega da Tool.
4. Só então executar a bateria das 4 capturas.
