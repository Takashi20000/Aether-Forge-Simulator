# Laudo QA — Entrega Final (Fase 4, verificação final) — 2026-12-04

- **Agente:** `08-revisor-qa` · **Veredito:** **APROVADO (com ressalvas)** — gates 5/5, `[HUD OK]`, nenhum `[TESTE FALHOU]`.
- **Fotos:** 4 de 6 nesta rodada (`vip`, `missoes`, `admin`, `portal_altar`); `ovos` e `forja_bancada` pendentes.
- **Pendência externa:** Publish manual do place `109182943303424`.
- **Ambiente:** Play em janela 16:9 (1687×949 na captura `shot.ps1`); Studio deixado em **Edit**. 15 ações.

## 1. Gates — 5/5 OK

`format.ps1` + `verify.ps1`: rojo sourcemap OK · selene 0/0 · stylua OK · luau-lsp 0/0 · rojo build OK.

## 2. Sync dos `Source` (Edit)

| Item | Status |
|---|---|
| `Hud` → `task.defer` + `escurecimento.Visible = false` no `criar` | **OK** |
| `WorldBuilder` → `PortalLintel` | **OK** (literal `13.8` não encontrado por busca — dimensão provavelmente por variável) |

## 3. HUD — `[HUD OK]`

```
[ESC repouso] vis=false bgT=0.45
[HUD OK] HUD (503 GuiObjects, vp 1351x694)
```

`Escurecimento` agora nasce **`Visible = false`** (correção do `07` confirmada) e a auditoria em repouso
não acha **nenhum infrator** de PlayerList/Hotbar (respeitando `ScreenGui.Enabled` e `Visible` de ancestrais).

**Ressalva:** ao abrir `JanelaMissoes`/`JanelaAdmin` **por código** (`Visible = true` direto), o scrim permaneceu
`false`. A abertura real passa por `Hud.alternar`, que não foi exercitada sem clique — **não foi possível confirmar**
que o scrim liga/desliga pelo fluxo de UI; visualmente os modais abrem sem escurecer o fundo.

## 4. Fotos

1. **`fase4_vip`** (16:9, `shot.ps1`) — santuário VIP com porta amarela 0,45 e a placa **`👑 ÁREA VIP`** no alto,
   com a linha "Disponível: baú e regeneração". **Defeitos:** a placa é pequena e o subtítulo é ilegível a essa
   distância; HUD (painel People + timer de boost `02:24:15`) reapareceu sobre a cena apesar do `Enabled = false`.
2. **`fase4_missoes`** — modal 540×458, aba **"Missões Principais"** em dourado/bold, Cap.3, **5ª linha
   ("Faça 3 rebirths 3/3") e `RESGATADO` totalmente visíveis**, sem scrim. **Defeito:** a barra de progresso da
   5ª linha continua passando por baixo do texto `RESGATADO`.
3. **`fase4_admin`** — "PAINEL DE ADMIN", 4 abas com a ativa em verde/bold, scrollbar com `VerticalScrollBarInset`
   (thumb não encosta nos "Executar"), comandos virar/noclip/velocidade/dar/inspecionar visíveis. **Defeito:**
   o modal cobre a coluna de Rebirth à direita; o último comando depende de scroll.
4. **`fase4_portal_altar`** — arco do portal com **véu ciano até o lintel** (o vão superior foi fechado pelo
   `PortalLintel`), ponte de pedra, placa `PORTAL / Vale Esmeralda / ÁREA LIBERADA`; altar (argolas brancas)
   à direita. **Defeito:** o véu mostra **faixas verticais escuras** entre os segmentos (fresta vertical residual);
   o `>>` do altar não entra no enquadramento.
5. `fase4_ovos` — **não obtida**: os 3 ovos existem e estão assentados (`Ovo_Pedra` X=-34, `Ovo_Cristalino` X=0,
   `Ovo_Cosmico` X=34, Y=4,32, Z=-12, bbox 7×5,85×7), mas o `screen_capture` com `camera_position` voltou a
   repor a câmera em terceira pessoa e os ovos não apareceram no quadro.
6. `fase4_forja_bancada` — **não capturada** (orçamento). Instâncias: `ForjaDecor` @ (-85,9; 4,05; 30,9),
   `BancadaDecor` @ (-88,9; 1,95; -23,8).

## 5. Publish

**Não executado.** O MCP `Roblox_Studio` desta sessão não expõe ferramenta de publish (apenas `execute_luau`,
`console`, `tree`, `play`, `screenshot`). O place **`109182943303424` exige `File → Publish to Roblox`** manual.

## 6. Backlog

1. `[P1]` Barra de progresso da 5ª missão sob o texto `RESGATADO`.
2. `[P1]` Frestas verticais entre segmentos do véu do portal.
3. `[P1]` Enquadrar/capturar `fase4_ovos` e `fase4_forja_bancada`; placa VIP com fonte maior.
4. `[P2]` Confirmar que o scrim liga/desliga pelo fluxo real (`Hud.alternar`) — teste por clique.
5. `[P0]` Publicar manualmente e conferir o Output publicado.
