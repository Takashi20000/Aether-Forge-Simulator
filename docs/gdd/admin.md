# Painel de Admin — Hierarquia, Comandos e UI

> Ferramenta **interna de operação**, não conteúdo de jogo. Toda decisão é tomada no servidor:
> o cliente envia `(comando, argumentos)` e o servidor revalida hierarquia, tipos, faixas e alvos.
> Um jogador comum **não recebe a UI** e **não consegue chamar** o remoto (rejeitado sem resposta útil).

## 1. Hierarquia e identidade

| Nível | Nome | UserId | Pode | Não pode |
|---|---|---:|---|---|
| **OP** | Takashi | `186553542` | tudo do Admin **+** `whitelist add/remove` | remover a si mesmo do OP |
| **Admin** | Limaum | `890676801` | todos os comandos de jogo, mundo, pets e inspeção | gerenciar a whitelist |
| Jogador | — | — | nada | receber UI, receber sync de admin ou chamar remotos |

**Por que só dois níveis:** o jogo tem 1 operador e 1 administrador. Três níveis (OP/Admin/Mod) só
se pagam quando existe equipe; hoje criariam uma matriz de permissões sem uso. O que importa é a
**separação de risco**: só o OP mexe em quem tem poder, e o OP não pode se auto-remover (evita
trancar o painel para fora).

### 1.1 Bootstrap e fallback permanente

```text
AdminWhitelist_v1 = { OP = { 186553542 }, Admin = { 890676801 } }   -- valor de fábrica
```

1. `DataStoreService:GetDataStore("AdminWhitelist_v1")`, chave `"global"`.
2. No boot: `GetAsync` com `pcall`. **Sucesso** → a lista do DataStore manda; se ela vier vazia,
   corrompida (`NaN`, tabela ausente, ids que não são número) ou sem **nenhum** OP, usa a de fábrica.
3. **Falha de API / `StudioAccessToApisNotAllowed`** → `modoMemoria = true` **com os dois IDs de
   fábrica ativos**. Nunca existe um estado em que o painel fique inacessível por erro de DataStore.
4. Os dois IDs de fábrica são **sempre** re-inseridos na leitura (`union`), mesmo que alguém os
   remova no DataStore. Remover o Takashi exige editar o código — é a âncora de recuperação.
5. A lista é lida **uma vez por servidor** (cache em memória). `whitelist` grava no DataStore e
   atualiza o cache do servidor que executou; os demais pegam na próxima reinicialização
   (aceitável: não há necessidade de propagação instantânea para 2 pessoas).
6. Teto: **20** entradas por nível. Acima disso, `whitelist add` devolve `LIMITE`.

### 1.2 Pipeline de validação (todo comando passa por aqui, nesta ordem)

1. `jogador.UserId` está no cache da whitelist? Não → `NAO_AUTORIZADO` e registra a tentativa.
2. O comando existe na tabela do §2? Não → `COMANDO_INVALIDO`.
3. O nível do jogador permite o comando? (`whitelist` = OP only) → senão `SEM_PERMISSAO`.
4. Argumentos: tipo, faixa e alvo existem? (`Nivel 1–1000`, `Rebirths 0–30`, `GearTier 1–5`,
   `qtd` inteiro `>= 0` e `<= 1e9`, `UserId` numérico) → senão `ARGUMENTO_INVALIDO` com a faixa.
5. **Rate limit:** 1 comando por 250 ms por jogador; excedeu → `AGUARDE` (descarta, não enfileira).
6. Executa, aplica `SanitizeNumber`, persiste pelo `DataManager` e escreve no log de auditoria.

**Regra dura:** comando de admin **não** é atalho para burlar invariante. `dar Ouro` credita valor
sanitizado e nunca deixa saldo negativo; `pet` respeita a capacidade de inventário; `velocidade`
respeita o teto de 200 do próprio comando e é revertida no respawn.

## 2. Comandos

### 2.1 Jogador & Recursos

| Comando | Args | Efeito (servidor) | Validação / teto |
|---|---|---|---|
| `virar` | `[on/off]` | liga o voo livre do **executor**: WASD move na horizontal, `Espaço` sobe, `Ctrl` desce; `Humanoid.PlatformStand` + `BodyVelocity`/`AlignPosition` no servidor | velocidade de voo no **slider 16–200**; desliga sozinho no respawn e no `off` |
| `noclip` | `[on/off]` | `CanCollide = false` em todas as partes do personagem | reaplica colisão no respawn; não afeta outros jogadores |
| `velocidade` | `<16–200> [jogador]` | sobrescreve `WalkSpeed` do alvo | `clamp(16, 200)`; **exceção documentada** ao teto de 44 (§6); volta ao valor normal no respawn |
| `dar` | `<Ouro\|Gemas\|Fragmentos\|Nivel\|XP\|Rebirths\|GearTier> <qtd> [jogador]` | soma (ou define, para `Nivel`/`GearTier`) | `Nivel ≤ 1000` · `Rebirths ≤ 30` · `GearTier ≤ 5` · saldos `≥ 0` · `qtd ≤ 1e9` |
| `inspecionar` | `<jogador>` | abre um relatório **somente leitura**: dados, multiplicadores ativos, boosts com `ExpiresAt`, 8 primeiros pets, missões | não altera nada; alvo precisa estar no servidor |
| `anuncio` | `<texto>` | banner global no topo da tela por 6 s, com o nome de quem enviou | texto ≤ **200** caracteres, sem `<`/`>` (evita rich text), cooldown de **30 s** |

- `dar Nivel 30` **define** o nível (e zera o XP do nível) em vez de somar — é o uso real ("põe o
  jogador no nível da Zona 3 para testar"). `dar XP` soma.
- `dar Rebirths 3` só **grava** o número; não aplica o reset de nível/ouro (rebirth é transação, não
  um campo). Quem quiser o estado completo usa `dar Nivel` + `dar Ouro` depois.
- `virar` é por executor e **não** é persistido: fechar o servidor ou respawnar encerra o voo.

### 2.2 Mundo & Eventos

| Comando | Args | Efeito | Validação |
|---|---|---|---|
| `meteoro` | `[1\|2\|3]` | dispara **agora** o evento de meteoro na zona indicada (padrão: sorteia), com o mesmo alerta de 3 s e o mesmo loot do evento normal | ignora o cooldown de 180 s; **não** duplica se já houver meteoro ativo naquela zona |
| `frenesi` | `<2\|5> [minutos=5]` | aplica buff **global** ×2 ou ×5 pelo tempo dado e mostra banner global "FRENESI ×N — N min" | `minutos` clampado em **1–30**; mesmo tipo usa o **maior** multiplicador (×5 não é estendido por ×2) |
| `cristais` | `<quebrar\|respawnar> [1\|2\|3]` | quebra (sem pagar recompensa) ou respawna todos os cristais da zona | quebrar **não** credita fragmentos, XP nem missão; respawn aplica nova `Escala`/HP |
| `liberarAreas` | `[1\|2\|3\|all] [jogador]` | libera as barreiras de portal para o alvo **nesta sessão** | **não** grava `Stats.ZonasLiberadas` e **não** conta missão `ZonaLiberada`; volta ao normal no rejoin |

- `frenesi` ×5 por 5 min empilha com o buff do meteoro (`×2 por 60 s`) e com poções — o teto de
  bônus de `boosts.md` (§4, `2.50`) **não** se aplica a evento global, que é multiplicador de
  recompensa, não bônus de eixo. Registrado como decisão consciente: é ferramenta de evento ao vivo.
- `cristais quebrar` existe para **limpar** uma jazida travada (cristal preso em `HP = 1` com mochila
  cheia), não para gerar loot.

### 2.3 Pets & Áreas

| Comando | Args | Efeito | Validação |
|---|---|---|---|
| `pet` | `<nome> <Normal\|Dourado\|Etereo> [jogador]` | cria 1 pet no inventário do alvo com `InstanceId` gerado **no servidor** | `nome` precisa existir em `Config.Pets`; respeita `capacidade(jogador)`; recusa se `totalPets >= capacidade` |
| `teleportar` | `<ilha> <1\|2\|3\|vip>` **ou** `<jogador> <nome/UserId>` | move o executor (ou o alvo) para `Centro + (16,4,0)` da ilha / para 6 studs à frente do jogador | alvo precisa estar no servidor; cooldown de **2 s**; nunca teleporta para dentro de geometria |
| `whitelist` | `<add\|remove> <UserId> [OP\|Admin]` | adiciona/remove da whitelist e persiste em `AdminWhitelist_v1` | **só OP**; `UserId` numérico e existente; não pode remover a si mesmo; não pode remover os 2 de fábrica; `≤ 20` por nível |

- `pet` com estágio `Etereo` é o caminho de teste do multiplicador `2,50` de `GameLoop.md` §Fusão.
- `teleportar` para ilha **não** substitui a liberação de zona: o jogador pode chegar, mas a barreira
  de volta continua valendo — e ele pode ficar preso se não tiver requisito. Por isso o par natural
  é `teleportar` + `liberarAreas`.

### 2.4 Gerenciar Whitelist (aba visível só para OP)

| Comando | Args | Efeito |
|---|---|---|
| `whitelist add` | `<UserId> [OP\|Admin]` | insere no nível (padrão `Admin`) e grava no DataStore |
| `whitelist remove` | `<UserId>` | remove do nível; recusa os 2 ids de fábrica e o próprio OP |
| `whitelist listar` | — | imprime `Nível · UserId · Nome` (nome via `Players:GetNameFromUserIdAsync` com `pcall`) |

- Toda alteração gera uma linha de auditoria com **quem** mudou, **quem** foi mudado e o horário.
- Se o DataStore falhar no `SetAsync`, a mudança **não** é aplicada em memória (evita divergência
  entre servidores) e o comando devolve `FALHA_PERSISTENCIA`.

## 3. UI — 4 abas

| Aba | Conteúdo | Visível para |
|---|---|---|
| **Jogador & Recursos** | `virar` + slider de voo (16–200) · `noclip` · `velocidade` · `dar` (dropdown de recurso + campo) · `inspecionar` · `anuncio` | OP e Admin |
| **Mundo & Eventos** | `meteoro` (zona) · `frenesi` (×2/×5 + minutos) · `cristais` (quebrar/respawnar + zona) · `liberarAreas` | OP e Admin |
| **Pets & Áreas** | `pet` (nome + estágio) · `teleportar` (ilha ou jogador) | OP e Admin |
| **Gerenciar Whitelist** | lista + `add`/`remove` | **só OP** (a aba nem é criada para Admin) |

**Regras de UI:**
1. O botão de comando fica **desabilitado** enquanto o servidor não responder ao anterior (sem fila).
2. Erro do servidor aparece em vermelho por 3 s com o **código** (`SEM_PERMISSAO`, `ARGUMENTO_INVALIDO`…),
   nunca um texto genérico.
3. A UI é criada **depois** do `AdminSync` do servidor; sem esse evento, nenhum `ScreenGui` é montado.
   Fechar a UI não desliga o voo — `virar off` ou respawn desliga.
4. O painel fica no canto **inferior esquerdo** e não pode invadir a Hotbar central nem a PlayerList
   (mesma checagem matemática de `AGENTS.md` §6). Em mobile, abre como folha inferior.

## 4. Auditoria

- `Output` sempre: `[ADMIN] <Nome>(<UserId>) <comando> <args> -> <resultado>`.
- Buffer em memória das **200** últimas linhas por servidor, exposto em `inspecionar` (útil para
  reproduzir bug relatado por jogador).
- Persistência opcional `AdminAudit_v1` (chave = `dia`): só comandos que **alteram** estado
  (`dar`, `pet`, `whitelist`, `frenesi`, `meteoro`). Leitura (`inspecionar`) não é persistida.

## 5. Critérios de aceite (verificáveis)

- [ ] Jogador comum **não** recebe `ScreenGui` de admin e o remoto devolve `NAO_AUTORIZADO` sem
      efeito colateral (saldo, pets e posição inalterados).
- [ ] Admin (`890676801`) executa `dar`, `pet`, `meteoro`, `frenesi`, `cristais`, `teleportar`,
      `liberarAreas`, `anuncio`, `inspecionar`, `virar`, `noclip`, `velocidade` — e **não** vê a aba
      de whitelist nem consegue executar `whitelist`.
- [ ] OP (`186553542`) vê as 4 abas; `whitelist remove 186553542` é recusado.
- [ ] Com DataStore indisponível, os dois IDs de fábrica continuam com acesso total.
- [ ] `virar` desliga no respawn; `velocidade 200` volta ao normal no respawn; `WalkSpeed` nunca
      passa de 200 nem fica negativo.
- [ ] `frenesi 2` com `frenesi 5` ativo **não** reduz o multiplicador nem estende o tempo do ×5.
- [ ] `cristais quebrar` não aumenta `Fragmentos`, `XP` nem `Stats.CristaisQuebrados`.
- [ ] 5 cliques rápidos em um botão resultam em **1** execução (rate limit de 250 ms).

## 6. Exceções a invariantes (registradas para o contrato)

1. **`WalkSpeed > 44`** — `AGENTS.md` e `GameLoop.md` §Invariantes 9 exigem `≤ 44`. O comando
   `velocidade` e o `virar` são a **única** exceção, limitada a 200 e revertida no respawn. Se o
   orquestrador preferir, o teto do comando cai para 44 e o voo passa a usar `AlignPosition`
   (posição, não `WalkSpeed`) — decisão dele, não do cliente.
2. **`liberarAreas`** cria acesso a zona sem cumprir nível/ouro/rebirth, mas **não** grava progresso
   nem missão. É acesso temporário de teste, não conquista.
3. **`frenesi`** ignora o teto de bônus `2.50` de `boosts.md` porque multiplica a **recompensa**,
   não o eixo de bônus.

## 7. Como testar (QA — 3 verificações)

1. **Isolamento:** entrar com conta comum e tentar `FireServer("dar","Gemas",9999)` → `Gemas`
   inalterado, `NAO_AUTORIZADO` no Output e nenhuma UI montada. (`[TESTE OK]`)
2. **Hierarquia:** com Limaum, `whitelist add 123 Admin` → `SEM_PERMISSAO`; com Takashi, mesmo
   comando → `OK` e `AdminWhitelist_v1` atualizado; `whitelist remove 186553542` → recusado.
3. **Fallback:** desligar `HttpService`/API (ou rodar em Studio) → reiniciar o servidor → os dois IDs
   de fábrica ainda executam `dar` e o painel abre normalmente.
