# Contrato — Admin, Whitelist e Hierarquia

> Fonte: `src/shared/config/AdminConfig.luau` e `src/server/core/AdminService.luau`.
> Toda autorização é **verificada no servidor**; o cliente nunca decide quem é admin.

## 1. Hierarquia

| Papel | UserId | Poderes |
|---|---:|---|
| **OP** | `186553542` (Takashi) | todos os comandos **e** adicionar/remover UserIds da whitelist |
| **Admin** | `890676801` (Limaum) · `1855967753` | todos os comandos, **sem** gerenciar a whitelist |
| Comum | — | nenhuma UI, nenhum remote de admin, whitelist nunca enviada |

- `AdminWhitelist_v1` (DataStore separado) guarda a lista; falha de API → fallback em memória com os três
  IDs. O OP é **sempre** reinserido no load e não pode ser removido; os `Admins` fixos também são
  reinseridos se um save antigo não os tiver (sem receber OP).
- Mutação de whitelist exige `EhOP(autor)`; `Adicionar`/`Remover` validam inteiro > 0 e o teto de 20.
- `AdminEstado` só é enviado a quem está na whitelist. `AetherTeste.adminCheck` (Studio) devolve
  `{ Admin, OP, Lista }` apenas para diagnóstico.

## 2. Comandos (`AetherEvent "AdminComando"`)

`FireServer("AdminComando", comando: string, args: table?)` → `AetherNotify "AdminResultado" { ok, mensagem }`.

| Comando | Args | Efeito |
|---|---|---|
| `virar` | `{ Ativo: boolean, Velocidade?: 16..200 }` | atributo `AdminFly`; o cliente aplica WASD + Espaço/Ctrl |
| `noclip` | `{ Ativo: boolean }` | atributo `AdminNoclip`; o cliente desliga `CanCollide` e restaura |
| `velocidade` | `{ Valor: 16..200 }` | `Humanoid.WalkSpeed` clampado |
| `liberarAreas` | — | `UnlockedZones[2]=true` e `[3]=true` (persistente) |
| `teleportar` | `{ Zona: 1..3 }` ou `{ Jogador: string }` | move o HRP para o centro da ilha / alvo |
| `dar` | `{ Campo: "Ouro"\|"Gemas"\|"Fragmentos"\|"Nivel"\|"XP"\|"Rebirths"\|"GearTier", Valor: number }` | aplica com clamp do DataSchema |
| `pet` | `{ Nome, Estagio?: "Normal"\|"Dourado"\|"Etereo", Jogador? }` | cria o pet validando `Config.Pets` |
| `meteoro` | `{ Zona?: 1..3 }` | dispara a chuva/queda na zona |
| `frenesi` | `{ Multiplicador: 2\|5, Minutos: 1..30 }` | buff global de ouro, banner para todos |
| `cristais` | `{ Acao: "Quebrar"\|"Respawnar", Zona? }` | quebra/respawna os cristais da zona |
| `inspecionar` | `{ Jogador: string }` | devolve a tabela pública do alvo |
| `anuncio` | `{ Texto: string }` | `FireAllClients("Anuncio", texto)` |
| `whitelist` | `{ Acao: "Adicionar"\|"Remover"\|"Listar", UserId? }` | **somente OP** |

- `Executar` revalida `PodeAdmin` em toda chamada e devolve `(false, motivo)` em payload inválido.
- `virar`/`velocidade` são exceções de admin ao teto de `WalkSpeed` 44; o valor volta ao normal no respawn.

## 3. UI (cliente)

- Botão discreto `🛡️ Admin` no topo, criado somente quando `AdminEstado.EhAdmin` chega.
- Abas: **Jogador & Recursos** · **Mundo & Eventos** · **Pets & Áreas** · **Gerenciar Whitelist** (só OP).
- A UI envia comandos e exibe `AdminResultado`; nunca altera dados localmente.

## 4. Invariantes

1. Jogador comum não recebe `AdminEstado`, não vê botão e não consegue executar comando (servidor rejeita).
2. Só o OP muda a whitelist; o OP nunca sai da lista.
3. Nenhum comando confia em valor do cliente sem clamp/whitelist de campo.
4. `dar`/`pet` passam pelo `DataManager` e persistem como qualquer progresso normal.
5. Falha do DataStore não derruba o servidor: fallback mantém OP + Admins fixos.
