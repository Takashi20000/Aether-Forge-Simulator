# Handoff — v2.5.0: Painel de Admin com listas, interruptores e ações contextuais

**Data:** 2026-12-13 · **Agente:** 01-orquestrador · **Branch:** `main`

## 1. Objetivo

Eliminar a digitação de `1`/`0` e de nomes internos do Painel de Admin: interruptores
ON/OFF, listas montadas das configurações reais do jogo e uma barra de ação que reflete
o item selecionado. Tudo continua validado no servidor.

## 2. Arquivos

| Arquivo | Mudança |
|---|---|
| `src/shared/config/AdminConfig.luau` | **Reescrito.** Remove `Comandos`/`TipoArgumento`; exporta `Abas` (5), `Interruptores` (Voo, Noclip), `Presets` (6), `Recursos` (7), `Quantidades` (6 chips), `Estagios`, `Pontos` (20 do Blueprint) e `NomesPontos` |
| `src/server/core/AdminService.luau` | `booleano()` normaliza legado; `pontoDoMapa()`; comandos `toggle`, `recurso` (Somar/Definir/Multiplicar), `pocao` e `teleportar` por `Ponto` |
| `src/client/gameplay/AdminPanel.luau` | **Novo.** Monta as 5 páginas, a `BarraAcao` com chips e o botão contextual; `montar`, `mostrarAba`, `atualizar` |
| `src/client/Hud.luau` | Bloco de cartões com `TextBox` substituído por `AdminPanel.montar`; abas em `0.2` de largura; `mostrarAbaAdmin` delega ao painel e força texto branco |
| `src/server/GameServer.luau` | `RegistrarAcao("preset", ...)` com EncherMochila, EsvaziarMochila, ResetarCooldowns, Curar, LiberarZonas e Inspecionar |
| `assets/screenshots/v250_admin_alvos.png` | Aba **Alvos**: 20 destinos com nome amigável (1920×1080) |
| `assets/screenshots/v250_admin_recursos.png` | Aba **Recursos**: Ouro, Gemas, Fragmentos, XP, Nível, Rebirths, Tier do Gear (1920×1080) |

## 3. Como o painel funciona

- **Aba Ações:** dois interruptores (`Voo admin`, `Noclip`) que mostram `LIGADO`/`DESLIGADO`
  e seis presets. O botão primário vira `Ligar` ou `Desligar` conforme o estado.
- **Aba Recursos:** sete linhas; a barra oferece `+1K`, `+10K`, `+100K`, `+1M`, `+1B` e `x10`,
  e o botão fica `Conceder +1M` (por exemplo) antes de enviar.
- **Aba Itens:** pets agrupados por ovo (nome amigável + ovo), seis poções com bônus e chave, e os
  cinco tiers de Gear. Chips trocam o estágio do pet, a quantidade de frascos ou o tier.
- **Aba Alvos:** vinte pontos do `Blueprint` com rótulo legível (`Forja · Zona 2`,
  `Sala VIP`...) mais os jogadores online. O botão teleporta na hora.
- **Aba Whitelist (OP):** adiciona jogador online em um clique e remove ids existentes; o OP
  nunca pode ser removido.

## 4. Segurança

- Toda ação passa por `AdminService.Executar`: permissão → tipo → faixa → alvo → efeito.
- `teleportar` só aceita pontos presentes em `Blueprint.Pontos`.
- `recurso` usa lista fechada de campos; `pocao` valida a chave em `BoostConfig.Itens`.
- O painel nasce invisível e `atualizarAdmin` fecha na hora se o jogador perder a permissão.

## 5. CI e evidências

- `tools/ci/verify.ps1` → **5/5** (selene 0/0, stylua OK, luau-lsp 0/0, sourcemap, rojo build).
- `tools/verificar_handoff.ps1` → **HANDOFF OK**.
- Playtest no Studio: painel abriu, 20 destinos renderizados na aba Alvos, 7 recursos na aba
  Recursos e 23 botões na aba Itens (conferido por `execute_luau`). Console sem erros de Luau.
- Publish Open Cloud concluído (ver `versionNumber` no log da sessão).

## 6. Pendências

1. A pintura da aba ativa durante a troca feita por script de QA não repinta; no fluxo real a
   aba chama `Hud.mostrarAbaAdmin`, que pinta corretamente.
2. Próximo passo sugerido: mover `AdminPanel` para `src/client/ui/` quando a pasta existir.
