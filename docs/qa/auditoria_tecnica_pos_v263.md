# Auditoria Técnica Pós-v263 — Servidor, Economia, DataStore e Rede

Data: 2026-12-23
Escopo: `src/server/`, `src/shared/`, `tests/`, `tools/auditar_projeto.py`, pontos de rede em `src/client/`.
Referência publicada e intocada: `v263` (`3cce5c0`). `src/client/ClientAnimationController.client.luau` não foi alterado (ADR-003).
Script `tools/publicar_roblox.py` não foi executado nesta auditoria.

## Método

- Leitura linha a linha de `GameServer.luau`, `DataManager.luau`, `AdminService.luau`, `BoostService.luau`, `RoletaService.luau`, `Economy.luau` e `MonetizationConfig.luau`.
- Auditoria independente dos handlers remotos e da economia com validação de tipo, finitude (`NaN`/`±inf`), negativos/zero, limites, cooldown, propriedade, distância/permissão e ordem débito→recompensa.
- Testes Luau reais executados com `lune 0.8.9` em `tests/`.
- Varredura determinística somente leitura com `python tools/auditar_projeto.py` (stdlib).

## Achados e correções

| Severidade | Módulo | Achado | Ação | Evidência |
|---|---|---|---|---|
| Crítico | `src/server/GameServer.luau` (`Extrair` / `extrair`) | Combo e marcos de fragmentos eram creditados antes do gate de cooldown e da trava de raridade, permitindo spam de fragmentos durante o cooldown. | Incremento do combo e pagamento do marco movidos para depois de `agoraCooldown` e `Economy.PodeQuebrar`; desconto de cooldown calculado de forma prospectiva sem persistir o combo. | `tests/economia.spec.luau` (fusão/economia pura) + revisão do diff; `verify.ps1` 5/5. |
| Crítico | `src/server/GameServer.luau` (`AetherEvent` → `Extrair`) | Cliente podia enviar `extra == true` e converter o golpe em crítico garantido (`x3` dano/fragmentos). | Ação remota `Extrair` chama `extrair(jogador, carga, false)`; flag do cliente deixou de influenciar o crítico. | Diff de `GameServer.luau`; `verify.ps1` 5/5. |
| Crítico | `src/server/DataManager.luau` + `BindToClose` | Falha de `SetAsync` ligava `modoMemoria` permanente (todo o servidor parava de salvar); `BindToClose` salvava em série. | `salvar` usa `UpdateAsync` com 3 tentativas/backoff e bloqueio apenas do usuário afetado; autosave com throttle de 45 s; `descarregar` no `PlayerRemoving`; `BindToClose` dispara saves paralelos com contador e espera limitada (25 s). | Diff de `DataManager.luau`/`GameServer.luau`; `verify.ps1` 5/5. |
| Crítico | `src/server/core/AdminService.luau` (`persistir`) | Whitelist usava `SetAsync` não atômico e travava em memória após uma falha transitória. | `UpdateAsync` com 3 tentativas/backoff; falha não liga mais `emMemoria`; leitura continua com fallback explícito documentado. | Diff de `AdminService.luau`; `verify.ps1` 5/5. |
| Alto | `src/server/GameServer.luau` (`danificarMeteoro`) | Sem cooldown por jogador, sem checagem de distância e prompt com `HoldDuration = 0`, permitindo dano remoto/spam. | Exigido `HumanoidRootPart` e distância `<= 24` studs do meteoro; cooldown de 0.3 s por jogador (`cooldownMeteoro`). | Diff de `GameServer.luau`; `verify.ps1` 5/5. |
| Alto | `src/server/GameServer.luau` (`IrSantuarioEter`) | Teleporte para a Zona 2 sem checar nível, portal liberado ou cooldown. | Exigidos `d.Nivel >= Config.Zonas[Config.Eter.Zona].Nivel`, `DataManager.zonaLiberada(jogador, Config.Eter.Zona)` e cooldown de 2 s (`cooldownSantuario`). | Diff de `GameServer.luau`; `verify.ps1` 5/5. |
| Alto | `src/server/GameServer.luau` (`VIPComprado` / `atualizarVIP`) | Cada chamada criava `task.spawn` sem limite, consultando Game Pass repetidamente. | Single-flight (`vipEmAndamento`) + throttle de 3 s (`vipUltimo`) com reexecução agendada única (`vipAgendado`); consulta envolvida em `pcall`. | Diff de `GameServer.luau`; `verify.ps1` 5/5. |
| Alto | `src/server/GameServer.luau` (`girarRoleta`) | Checagem única de capacidade permitia estourar o teto de pets em giros múltiplos. | Recheca `contarPetsPerfil < capacidadePets` a cada fatia `Pet`; sem vaga, converte em ouro padrão da zona via `RoletaService.OuroDaZona` (`RoletaConfig.Fatias[1].OuroBase or 750`) com texto de inventário cheio. | Diff de `GameServer.luau`; `tests/economia.spec.luau` cobre `OuroDaZona`. |
| Alto | `src/server/GameServer.luau` (`PlayerRemoving`) | Tabelas por usuário (`cooldowns`, sessão, buffs, frenesi, abertura, portais etc.) permaneciam após saída. | Limpeza explícita de todas as tabelas por `UserId` ao remover o jogador. | Diff de `GameServer.luau`; `verify.ps1` 5/5. |
| Alto | `src/server/core/BoostService.luau` (`Comprar`) | Compra no teto de 99 frascos podia debitar gemas antes de recusar. | Checagem `atual >= 99` antes do débito, retornando `"Limite de frascos atingido (99)"`. | `tests/economia.spec.luau`: compra no teto não debita gemas. |
| Médio | `src/server/GameServer.luau` (`AetherTeste`, Studio-only) | `seed` sem sanitização de NaN/negativos/infinito; loop ilimitado em `InventarioPets`; pets/estágios sem validação; `irPara` aceitava coordenadas não finitas; ações admin com NaN. | `Setores` usam `Economy.SanitizeNumber` e clamps; loops/tabelas limitados por `MAX_PET_INVENTORY_COM_PASS`; validação `Economy.Pet`/`Economy.EstagioValido`; `irPara` exige finitude e limita X/Z ±700 e Y ±500; `meteoro`/`frenesi`/`cristais` tratam NaN/inf. | Diff de `GameServer.luau`; `tests/economia.spec.luau` (SanitizeNumber/EstagioValido). |
| Médio | `src/server/GameServer.luau` (`AetherEvent`) | Nenhum rate limit global por jogador para eventos remotos. | Janela deslizante de 20 eventos/s por jogador (`janelaEventos`); excedentes são ignorados. | Diff de `GameServer.luau`; `verify.ps1` 5/5. |
| Médio | `src/server/GameServer.luau` (`AdminComando`) | `AdminService.Executar` era chamado sem `pcall` (erro em comando podia derrubar o handler). | Chamada protegida por `pcall`, com fallback `false, "Erro interno no comando"`. | Diff de `GameServer.luau`; `verify.ps1` 5/5. |
| Médio | `src/server/GameServer.luau` (Heartbeat) | `RaycastParams.new()` por jogador por frame e `FindFirstChild` dos 3 núcleos a cada frame. | Núcleos em cache (`nucleosFusao`) e um `RaycastParams` por jogador/character em cache (`filtrosPet`), invalidado quando o personagem muda. | Diff de `GameServer.luau`; `verify.ps1` 5/5 (luau-lsp 0/0). |
| Médio | `src/server/DataManager.luau` | Sanitização parcial de números e risco de sobrescrever save com default após falha de `GetAsync`. | Normalização com `inteiroLimitado` (teto inteiro seguro), `lerPetsNovos`/`migrarPetsLegado` validando `Economy.Pet` e `Economy.EstagioValido`, leitura com até 3 tentativas/backoff e bloqueio por usuário em falha (não sobrescreve com default). | Diff de `DataManager.luau`; `tests/economia.spec.luau`; `verify.ps1` 5/5. |
| Médio | `src/shared/Economy.luau`, `src/shared/MonetizationConfig.luau` | Fórmulas podiam receber tipos inválidos, NaN/infinito, negativos e pesos inválidos; formatação de Robux usava `R$` ambíguo. | `SanitizeNumber` rejeita não-número/NaN/±inf/negativo; `FormatarRobux` retorna `"N Robux"`; `calcularOuroPacote` valida pacote/base/rebirths e limita a 0..30; `RolarPet`/`RolarEscala` ignoram pesos inválidos; custos/capacidades sanitizados; `EstagioValido` com whitelist. | `tests/economia.spec.luau`: 10 testes, `OK: 10 testes passaram`; `verify.ps1` 5/5 (luau-lsp 0/0). |
| Médio | `src/client/Hud.luau` e `src/server/GameServer.luau` (textos) | Exibição de preços como `"R$"` ambíguo (validado na lição ERR-015). | Textos alterados para `"Robux"` explícito (`Vender %d Robux`, `Mestre da Forja — %d Robux`, `Requer Mestre Forja (10 Robux)`). | Diff de `Hud.luau`/`GameServer.luau`; `verify.ps1` 5/5. |
| Baixo | `src/server/GameServer.luau` (`estilhacos`) | Pitch de som crescia com o combo até ~2.2, fora da política ADR-006 (0.92–1.08). | Pitch aleatório `0.92 + math.random() * 0.16`; sem `SoundId` inventado (permanece no-op). | Diff de `GameServer.luau`; política conferida por `tools/auditar_projeto.py` no manifesto. |
| Baixo | `src/server/GameServer.luau` (`extrair`) | `Cristal*` de qualquer pasta podia ser alvo via remote. | Exigido `parte:IsDescendantOf(cristaisFolder)`. | Diff de `GameServer.luau`; `verify.ps1` 5/5. |
| Baixo | `src/client/gameplay/PortalController.luau` | Dois `print("[QA] ...")` de depuração no cliente. | Prints removidos, mantendo os marcadores/atributos de QA (`portaisAnunciados`, `QA_VIPPrompt`). | `tools/auditar_projeto.py`: `0 achados` em `src/`. |
| Baixo | `src/server/core/RoletaService.luau` (`OuroDaZona`) | Base/zona sem sanitização de NaN/infinito/negativo. | Base inválida → 0; zona não finita/`< 1` → 1, limitada a 3; piso via `math.floor`. | `tests/economia.spec.luau`: bordas de `OuroDaZona`. |
| Informativo / N/A | `assets/blender_src/**/*.json` | Nenhum JSON de QA versionado nessa pasta no momento da auditoria. | Verificação registrada como informativa (`0 JSONs de QA encontrados`); o script passa a validar sintaxe quando existirem. | Saída de `tools/auditar_projeto.py`. |

### Itens revisados sem achado (handlers de `AetherEvent`)

`Vender`, `EvoluirGear`, `ComprarOvo`, `Pet` (após rate limit), `Fusao`, `Rebirth` (delegado a `RebirthService`), `Runa`, `Codigo`, `Presente`, `Roleta` (preço/timer; capacidade corrigida acima), `Preferencias`, `ResgatarMissao`, `ResgatarMarcoDiario`, `Upgrade`, `DispararMeteoro`, `Frenesi`, `BuyBoostPotion`, `ActivateBoostPotion` e `AdminComando`: validações de tipo/config/permissão e ordem de débito antes da recompensa confirmadas; nenhuma corrida síncrona entre validação e crédito.

## Testes Luau reais (`lune 0.8.9`)

Arquivos: `tests/harness.luau`, `tests/economia.spec.luau`, `tests/run.luau`.
Comando: `& "$env:USERPROFILE\.rokit\bin\lune.exe" run tests/run.luau`

Saída real (exit 0):

```text
=== Testes puros pós-v263 ===
  [OK] calcularOuroPacote: bordas e teto de Rebirth
  [OK] catálogo: 6 pacotes EM BREVE, 11 Game Passes e destaques
  [OK] Economy.SanitizeNumber e formatos seguros
  [OK] Economy: XP, patente, fusão e sanitização de estágios
  [OK] Economy: custos, capacidade, slots e multiplicadores finitos
  [OK] Economy: ovos somam 100% e sorteio devolve pet do ovo
  [OK] Roleta: pesos somam 100 e ouro por zona é sanitizado
  [OK] RebirthService: requisitos, reset e preservação
  [OK] BoostService: compra no teto não debita gemas e ativação consome frasco
  [OK] Economy.IdsValidos e ContarPorChave
OK: 10 testes passaram
```

Cobertura destacada: `calcularOuroPacote` para `-1, 0, 1.9, 2, 5, 10, 30, 31, NaN, nil, ±inf, string`, pacote/base inválidos, piso, sem empilhamento; catálogo com 6 pacotes `EM BREVE` (IDs `developerProductId=0`, `ativo=false`, destaques `MELHOR VALOR`/`POPULAR`) e 11 Game Passes (incluindo `PassoVeloz`); somas de chance dos ovos = 100%; pesos da roleta = 100%; requisitos/recompensas de Rebirth; fusão (`EstagioValido`, `MultiplicadorEstagio`, `ProximoEstagio`); sanitização e `IdsValidos`.

## Auditoria determinística (`tools/auditar_projeto.py`)

Comando: `python tools/auditar_projeto.py` (exit 0). Saída real:

```text
=== Auditoria Técnica Aether Forge (somente leitura) ===
[OK] UI tipografia >=12px: 0 literais <12 em src/client
[OK] Remotes declarados x referenciados: 6 declarados; AetherEvent (3 arquivo(s)); AetherFx (4 arquivo(s)); AetherNotify (5 arquivo(s)); AetherTeste (Studio-only QA); MonetizationCmd (1 arquivo(s)); MonetizationEvent (2 arquivo(s))
[OK] Remotes sem declaração no servidor: 0 esperas órfãs
[OK] Segredos/URLs pagas em rastreados: 0 achados
[OK] PacotesMoeda (EM BREVE): 6 pacotes, IDs 0, ativo=false, MELHOR VALOR/POPULAR
[OK] Manifesto SFX (6/15): 6/15 baixados com bytes > 0, sem URL assinada
[OK] Sem TODO/FIXME/HACK/print em src: 0 achados
[OK] JSONs de QA em assets/blender_src: 0 JSONs de QA encontrados (nenhum arquivo .json)
RESULTADO: OK (8 verificações)
```

## Gates

- `python -m py_compile tools/auditar_projeto.py` → exit 0.
- `powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1` → 5/5 verdes (`rojo sourcemap`, `selene` 0 erros/0 avisos, `stylua`, `luau-lsp` 0/0, `rojo build`).
- `v263` (`3cce5c0`) permanece publicada e intocada; `ClientAnimationController.client.luau` não modificado.
