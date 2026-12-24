# Performance e Segurança — Fase 8 (v265)

- **Data:** 2026-12-24 (BRT) · Branch `feat/mega-refino-v265` · base F7 `2b9d6a1`.
- **Escopo:** auditoria estática de performance do runtime + implantação do `AnalyticsService` com fila/`pcall`/no-op em Studio/Lune, validadores puros e RateLimit granular por ação. Sem alteração de economia ou de API pública do cliente.
- **Evidência de gates:** `tools/ci/verify.ps1` 5/5 (selene 0/0, stylua OK, luau-lsp 0/0, rojo sourcemap/build OK); `lune run tests/run.luau` **60/60** (19 novos em `tests/analytics-seguranca-v265.spec.luau`).

## 1. Performance

### 1.1 Pontos quentes mapeados (inspeção estática)

| Área | Achado | Situação |
|---|---|---|
| Loops de frame | 9 conexões `RenderStepped` no cliente, sendo 2 em `Effects.luau` (uma única conexão de shake + loop de pooling), 2 em `EggHatchController`, 1 em `EterController`, 1 em `RoletaController`, 2 em `Hud`, 1 no `ClientAnimationController` (intocado) | `Effects.luau` concentra pools e uma única conexão de tremor; demais conexões são de módulos de gameplay pré-existentes. |
| `Heartbeat` | 9 no total (2 `AdminController`, 3 `GameServer`, 4 `WorldBuilder`) | Sem novas conexões por jogador na F8. |
| Timers | 34 `task.wait`, 35 `task.spawn`, 33 `task.delay` | Fila do Analytics roda em UM loop `task.spawn` a cada 5 s com lote de 40 itens (não cresce com jogadores). |
| Instanciação | 747 `Instance.new` | `Hud.luau` destrói/recria painéis sob demanda; `Effects.luau` usa pools desde a F7; `AnalyticsService` não instancia nada. |
| Autosave | Loop de 60 s por servidor; F8 adiciona `RateLimit.Limpar` em O(buckets do jogador) e limpeza no `PlayerRemoving` | Custo desprezível: cada jogador tem no máximo 10 buckets. |

### 1.2 Custo do Analytics

- `AnalyticsCore` é 100% puro (sem `Instance` nem serviços): monta payload sanitizado e enfileira.
- **Fila limitada:** `MAX_FILA = 200` eventos; o excedente é descartado com contador (`Descartados`), nunca cresce sem limite.
- **Cota local:** limite oficial do Roblox é `120 + 20 × CCU` req/min. A cota local usa 1/4 disso, mínimo 30 e teto 600/min (`CotaLocalPorMinuto`), recalculada a cada entrada/saída de jogador via `AtualizarCota`.
- **Dreno:** 1 chamada a cada 5 s de até 40 eventos; `pcall` por evento impede que uma falha de serviço trave a fila (item falho é contado em `Falhas` e descartado).
- **No-op em Studio/Lune:** `Ativo()` verifica `RunService:IsStudio()` dinamicamente e a existência do serviço; em edit/teste nada é enfileirado, então o Playtest não polui métricas nem gasta cota.
- **Monotonicidade:** passos de onboarding e de loja só avançam (`passo > máximo`), evitando rajadas de eventos repetidos pelo mesmo fluxo.
- **Sessão de loja:** `funnelSessionId` vem de `HttpService:GenerateGUID(false)` uma vez por abertura de loja, sem custo por clique.

### 1.3 HUD e cliente

- `Hud.alternar` ganhou dois disparos leves (`LojaAberta` ao abrir a Loja; `LojaAba` ao trocar de aba), ambos dentro de `pcall` e fora do loop de render.
- A filtragem de pets da F7 (ocultar/reordenar cards sem destruir) permanece; nenhuma lógica de UI pesada foi adicionada na F8.
- Nenhuma alteração em `src/client/ClientAnimationController.client.luau`.

### 1.4 O que falta medir (Tier B)

- Perfil real no Studio (MicroProfiler) do tour da F10 para quantificar ms/frame do HUD com 100+ pets e dos `RenderStepped`. A F8 só garante, por inspeção e gates, que não houve regressão estrutural.

## 2. Segurança

### 2.1 Superfície de entrada (remotes do servidor)

| Remote | Quem escuta | Hardening F8 |
|---|---|---|
| `AetherEvent` (`RemoteEvent`) | `GameServer.OnServerEvent` | Filtro global 20 eventos/s + **rate limit granular por ação** (10 buckets) + validadores de tipo/tamanho/faixa antes de qualquer efeito. |
| `MonetizationCmd` (`RemoteEvent`) | `MonetizationServer` | Passou a exigir `acao` string, rate limit por jogador (`Buy`/`Admin`), `Simular` só com tabela `{Chave, Ligado}` e `Comprar` só com chave textual existente. |
| `AetherTeste` (`RemoteFunction`) | `GameServer` | Já era criado apenas dentro de `if RunService:IsStudio()`; ganhou guarda extra `if not RunService:IsStudio() or type(acao) ~= "string"` no `OnServerInvoke`. Em produção a instância não existe. |
| `AetherNotify` / `AetherFx` | apenas servidor → cliente | Não recebem input do cliente. |
| DataStore/Admin | `AdminService` | Whitelist persistida; `PodeAdmin` e `userIdValido` agora usam `Validadores` (id inteiro finito na whitelist). |

### 2.2 Rate limit por jogador e por ação (`src/shared/RateLimit.luau`)

- Estado isolado por `UserId` (`CriarEstado`) e limpo no `PlayerRemoving` e na varredura de 60 s (`Limpar` remove buckets com janela > 30 s e sem pausa ativa).
- 10 buckets: `Mine` 4/s, `Sell` 2/s, `Buy` 6/s, `Hatch` 3/s, `Fuse` 2/s, `Spin` 3/s, `Code` 2/2 s, `Claim` 4/s, `Admin` 6/s, `Teleport` 2/3 s. Após exceder, aplica pausa curta (`Pausa`) antes de liberar.
- Eventos desconhecidos não são mapeados e são descartados no `AetherEvent`; no `MonetizationCmd` caem no bucket `Buy`.
- `MAPA_EVENTOS` cobre todos os literais enviados pelo cliente (`Extrair`, `Vender`, `VenderAgora`, `ComprarOvo`, `Pet`, `Rebirth`, `Fusao`, `Roleta`, `Codigo`, `Presente`, `ResgatarMissao`, `ResgatarMarcoDiario`, `LojaAberta`, `LojaAba`, boosts, runa, upgrade, VIP, admin, teleporte, simulador).
- Cooldowns de jogo continuam autoritativos no servidor (crítico de ritmo, Frenesi, VIP único, Meteoro/Éter); o RateLimit é camada adicional anti-spam, não substitui regra de negócio.

### 2.3 Validadores puros (`src/shared/Validadores.luau`)

- `NumeroFinito` / `Numero` / `Inteiro`: rejeitam `NaN`, `±inf` e tipos errados; `Numero` faz clamp e corrige faixa invertida.
- `Id`: só inteiro positivo (default 1..9e15), rejeita fração/negativo/string.
- `Texto`: trim, remove caracteres de controle (`%c`), mede por `utf8.len`, limites mínimo/máximo (default 64/1).
- `ListaDeTextos`: corta no teto de itens e ignora entradas inválidas.
- `NaWhitelist`: interseção por `Id` com a lista sanitizada de admins.
- Aplicações na F8: `ComprarOvo` (string ou `{Ovo,Count}` com `Count` 1..3), `Pet` (tabela + `Acao` string), `Fusao` (48), `Runa`/`Codigo`/`Upgrade`/poções (32), `Presente` (id 1..20), `ResgatarMissao`/`Marco` (64), `Preferencias.Volume` (0..1), `AdminComando` (32), `Roleta.Giros` (1..100; antes podia vir qualquer valor), `Simular`/`Comprar`, e whitelist de admin.
- Números de economia continuam passando por `Economy.SanitizeNumber`/`Validadores` antes de qualquer crédito/débito.

### 2.4 Privacidade e resiliência do Analytics

- Só eventos de telemetria agregada: nomes de pet/ovo/código/runa já visíveis no jogo, valores numéricos e ids de sessão; nenhum dado pessoal, chave ou token.
- `CamposCustom` aceita no máximo 3 campos com chave `[A-Za-z_][A-Za-z0-9_]*` (até 24) e valor número finito limitado a ±1e12 ou texto até 48 caracteres; nada de tabelas aninhadas.
- `EventoCustom` é whitelist fechada de 21 nomes; economia restrita a moedas `{Ouro, Gemas, Fragmentos}`, fluxos `{Source, Sink}` e tipos de transação oficiais.
- Todas as chamadas ao serviço do Roblox ficam dentro de `pcall`; se o serviço não existir (Lune/Studio), o wrapper vira no-op.

## 3. Testes adicionados (19 novos, total 60/60)

- `Validadores` (5): NaN/inf/faixa; inteiro/id falso; texto/controle; lista/tabela; whitelist/positivo.
- `RateLimit` (3): 10 ações e mapa de eventos; janela fixa/pausa/reset; limpeza preservando recentes.
- `AnalyticsCore` (6): passos de onboarding/loja; whitelists; `CamposCustom`; limite global/cota; fila (cota, teto, janela); `Processar` ordem/falha/lote.
- `AnalyticsService` (5): no-op em Studio; fluxo ativo com argumentos exatos; monotonicidade/GUID/sem sessão; cota/renovação/`AtualizarCota`; falha do serviço capturada por `pcall`.

## 4. Backlog Tier B/C (não bloqueia v265)

- **Tier B:** perfil MicroProfiler do HUD com 100+ pets; `PolicyService` apenas se a Roleta paga por Robux for ativada; `AnalyticsService` fazer flush final no `game:BindToClose` se o volume crescer; revisar last-writer-wins do DataStore (já rastreado da F4/F5).
- **Tier C:** métricas de performance automatizadas no CI (não há runner de engine no pipeline atual); rate limit distribuído entre servidores (hoje é por servidor/jogador, suficiente para anti-spam local).

## 5. Arquivos da F8

- Novos: `src/shared/Validadores.luau`, `src/shared/RateLimit.luau`, `src/shared/AnalyticsCore.luau`, `src/server/AnalyticsService.luau`, `tests/analytics-seguranca-v265.spec.luau`.
- Alterados: `src/server/GameServer.luau`, `src/server/MonetizationServer.luau`, `src/server/core/AdminService.luau`, `src/client/Hud.luau`, `tests/harness.luau`, `tests/run.luau`.
