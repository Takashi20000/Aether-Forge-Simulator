# Aether Forge Simulator

Simulador incremental de extração de cristais para **Roblox**, escrito 100% em **Luau `--!strict`** e sincronizado com o Studio via **Rojo**. O servidor é a única fonte de verdade da economia: o cliente desenha, anima e pede; nunca decide recompensa.

**Estado atual — v2.5.5:** 72/72 chaves de ícones 2D publicadas na Roblox Open Cloud, 33 referências 3D para modelagem, pipeline de assets automatizado e Publish via Open Cloud.

---

## Sumário

- [Visão geral](#visão-geral)
- [Sistemas & gameplay](#sistemas--gameplay)
- [Estrutura do repositório](#estrutura-do-repositório)
- [Setup local](#setup-local)
- [Qualidade e gates](#qualidade-e-gates)
- [Automação de assets](#automação-de-assets)
- [Publish automático](#publish-automático)
- [Documentação multi-agente](#documentação-multi-agente)

---

## Visão geral

| Item | Valor |
|---|---|
| Engine | Roblox (Rojo → `build.rbxlx`) |
| Linguagem | Luau com `--!strict` em todos os módulos |
| Persistência | DataStore `AetherForge_v2`, schema `v2_S1`, fallback em memória no Studio |
| Rede | `RemoteEvent` `AetherEvent` (pedidos) e `AetherNotify` (respostas) em `ReplicatedStorage` |
| UI | Tema escuro com cantos arredondados, texto branco `#FFFFFF` + `UIStroke` preto |
| Ícones | 72 chaves em `IconsConfig.luau`, renderizadas como `ImageLabel` |
| Números | Abreviação `K`, `M`, `B`, `T`, `Qu`, `Qn`, `Sx`, `Sp`, `Oc`, `N`, `Dc` |
| Moeda premium | Robux sempre inteiro (`%d R$`), nunca com centavos |

**Idioma:** 100% português do Brasil acentuado. Permanecem em inglês apenas `Pets`, `Rebirth` e `XP`.

---

## Sistemas & gameplay

### Zonas, cristais e extração

| Zona | Nome | Requisito de entrada | HP base do cristal |
|---|---|---|---|
| 1 | Clareira Inicial | inicial | 90 |
| 2 | Vale Esmeralda | Nv. 5 + 2.500 de Ouro | 300 |
| 3 | Núcleo Abissal | Nv. 15 + 50.000 de Ouro + 1 Rebirth | 1.400 |

- Cristais têm raridade (Comum, Raro, Épico, Lendário), HP, escala e **tier mínimo de extrator** (`RequiredTier`) — um extrator fraco não causa dano.
- Cada golpe pode ser **crítico** (20% de chance, ×3 de dano).
- **Combo de extração:** até 10 golpes seguidos (janela de 3 s) reduzem o cooldown em 5% por golpe, com teto de 15%. O marco de 10x paga fragmentos extras, escalados pela zona.
- Cristais respawnam após 12 s e encolhem até 25% do tamanho original antes de quebrar.

### Extratores (Gear)

| Tier | Extrator | Dano | Cooldown | Nível | Custo |
|---:|---|---:|---:|---:|---:|
| 1 | Extrator Enferrujado | 8 | 0,90 s | 1 | inicial |
| 2 | Broca de Quartzo | 18 | 0,80 s | 3 | 400 |
| 3 | Lança de Plasma | 42 | 0,70 s | 5 | 3.000 |
| 4 | Manopla Estelar | 100 | 0,62 s | 10 | 12.000 |
| 5 | Núcleo Singularidade | 240 | 0,55 s | 15 | 50.000 |

Além do Gear, existe o **Extrator Etéreo** de uso temporário (raio 13, bônus de fragmentos e crítico na Zona 2).

### Ovos, Pets e Fusão

| Ovo | Preço | Pets |
|---|---:|---|
| Ovo de Pedra | 100 | Golem de Rocha, Cristalito, Guardião de Magma, Titã Ancestral |
| Ovo Cristalino | 1.000 | Sprite Azul, Prisma Vivo, Fênix de Quartzo, Dragão Prismático |
| Ovo Cósmico | 10.000 | Orbe Astral, Cometa, Nebulosa, Entidade Celestial |

- Raridades e chances por ovo: Comum 55–65%, Raro 25–30%, Épico 8–12%, Lendário 2–3%.
- Slots equipados: 3 base, teto 6 (8 com o passe *Mais Slots de Pet* + VIP). Inventário: 25 base, até 100 (200 com passe).
- **Fusão:** 3 pets iguais geram o próximo estágio — `Normal → Dourado (×1,65) → Etéreo (×2,50)`.

### Progressão

- XP necessário por nível: `100 × nível^1,5`; cada fragmento rende 2 de XP, com bônus ao vender na Forja.
- Patentes: Aprendiz (1), Minerador (3), Forjador (6), Mestre Etéreo (10).
- Upgrades permanentes: Mochila, Espaço do Inventário, Velocidade de Movimento e +1 Slot de Pet.
- Runas de compra única: Sorte (pets raros) e Velocidade (+25%).

### Rebirth

- Requisito: Nv. 10; custo em Ouro `10.000 × 2,6^n`; recompensa de 10 Gemas.
- Cada Rebirth concede **+50% de Ouro** permanente; teto de 30 Rebirths.

### Economia

- Recursos: **Ouro**, **Gemas**, **Fragmentos** e **XP**.
- Teto global de `1.000.000` por operação (barreira anti-`inf`/`NaN`).
- Exibição sempre abreviada: `1.234` → `1,2K`, até o sufixo `Dc`.

### Loja, Game Passes e VIP

| Passe | Preço | Benefício |
|---|---:|---|
| Botas Aladas | 2 R$ | +30% de velocidade e rastro |
| Mochila Dupla | 5 R$ | Capacidade de Fragmentos ×2 |
| Íman Etéreo | 8 R$ | Atrai drops em 35 studs e +10% de Fragmentos |
| Mestre da Forja | 10 R$ | Botão *Vender Agora* no HUD e +15% de Ouro |
| Dobro XP | 25 R$ | XP ×2 |
| Dobro Ouro | 45 R$ | Ouro ×2 |
| Mais Slots de Pet | 65 R$ | +2 slots de pet |
| Sorte Divina | 95 R$ | Chance de pets raros ×2 |
| Ovo Triplo e Auto | 180 R$ | Abrir 3× e Auto-Chocar |
| Poder Titânico | 300 R$ | Poder ×2 e +15% de crítico |
| Imperador VIP | 500 R$ | Tag VIP, aura, +50% de Ouro/XP, +1 slot e Sala VIP |

**Empilhamento:** `MultOuro = 2 × 1,15 × 1,5 = 3,45x`; `MultXP = 2 × 1,5 = 3,0x`; capacidade ×2 com Mochila Dupla; slots `3 + upgrade + 2 + 1` (teto 8).

Os IDs dos passes vivem em `src/shared/MonetizationConfig.luau`. Enquanto estiverem em `0`, use o comando de monetização no Studio para simular.

### Roleta da Sorte

| Fatia | Chance | Prêmio |
|---|---:|---|
| Pacote de Ouro | 30% | Ouro escalado por zona (`750 × 2^(zona−1)`) |
| +15 Gemas | 30% | 15 Gemas |
| Poção de Ouro | 24% | +50% de Ouro por 15 min |
| Poção de Dano | 12% | +50% de Dano por 15 min |
| Dragão Prismático | 4% | Pet Lendário exclusivo |

- Giro grátis a cada **3 horas** (`IntervaloGratis = 10800`).
- Pacotes: 1 giro (25 Gemas / 19 R$), 3 giros (70 / 49) e 10 giros (220 / 149).
- Sorteio e entrega acontecem no servidor (`RoletaService`); o cliente apenas anima o índice recebido.

### Eventos de mundo

- **Meteoro:** a cada 180 s, com aviso de 3 s; concede Ouro, Gemas e buff temporário, com chance de pet.
- **Cristal de Éter Instável:** Santuário na Zona 2, 1.800 de HP, recompensa fragmentos + buff de dano de 45 s.
- **Baú VIP:** 15 Gemas a cada 3 h na Sala VIP.
- **Baú de Códigos:** no Hub Central, com `ProximityPrompt`.

### Missões, presentes e códigos

- **Missões:** 3 capítulos lineares com 5 missões cada + pool de diárias, recompensadas em Gemas e poções.
- **Presentes:** 6 faixas por tempo de sessão (1 a 20 min), de 100 a 2.000 de Ouro.
- **Códigos:** `FORJA2026`, `GEMAS5` e `LANCAMENTO`, resgatáveis no modal de Códigos.

### Painel de Admin

- Whitelist: OP `186553542` (acesso total, inclusive whitelist) e admins `890676801` / `1855967753`.
- Cinco abas: **Ações**, **Recursos**, **Itens**, **Alvos** e **Whitelist**.
- Interruptores `ON/OFF` para Voo e Noclip, presets (encher/esvaziar mochila, resetar cooldowns, curar, liberar zonas) e listas selecionáveis de recursos, pets, poções, gears e pontos do mapa — sem digitar nomes internos.
- Toda ação é validada em `AdminService`; jogadores fora da whitelist nunca recebem o botão.

---

## Estrutura do repositório

```text
src/
  shared/            Config, Economy, ModelFactory, MonetizationConfig
    config/          AdminConfig, BoostConfig, IconsConfig, QuestConfig, RoletaConfig, PlayerStats
    math/            BigNum (abreviação numérica)
    types/           Tipos compartilhados
    world/           Blueprint (pontos e medidas do mapa)
  server/            DataManager, GameServer, WorldBuilder, MonetizationServer
    core/            AdminService, BoostService, QuestService, RebirthService, RoletaService
  client/            Hud, Effects, Sons, Preferencias, UiTheme, UiIcons
    gameplay/        AdminPanel, RoletaController, EggHatch, Eter, Portal, AutoHatch
    ui/              IconeTexto, AlertPopupController, CustomPromptController
tools/               Pipelines, gates e scripts de captura
  ci/               format.ps1, verify.ps1, lint.ps1, rojo_resync.ps1
  blender/          Scripts de modelagem e render
  manifesto_icones.json / manifesto_3d.json
  pipeline_icones_gemini.py / pipeline_refs_3d.py
  publicar_roblox.py
assets/
  icons/             54 PNGs (72 chaves com aliases)
  refs-3d/           33 referências 1024×1024
  models/            FBX + previews
  marketing/         Ícone e thumbnail
  screenshots/       Evidências 1920×1080
docs/                GDD, balance, contracts, handoffs, qa
vault/               Obsidian: MOC, roadmap, linha do tempo e prompts
```

> **Convenção Rojo:** apenas `*.server.luau` e `*.client.luau` viram `Script`/`LocalScript`. Todos os outros arquivos são `ModuleScript`.

---

## Setup local

Pré-requisitos: [Rokit](https://github.com/rojo-rbx/rokit) (instala Rojo, Selene, StyLua e Luau LSP) e Python 3.10+ para as ferramentas.

```powershell
# 1) Instalar as ferramentas declaradas no rokit.toml
rokit install

# 2) Gerar o place a partir da árvore Rojo
rojo build default.project.json -o build.rbxlx

# 3) Abrir build.rbxlx no Studio e iniciar o playtest
```

Para persistência real, publique o place e ative **Game Settings → Security → Enable Studio Access to API Services**.

---

## Qualidade e gates

```powershell
powershell -ExecutionPolicy Bypass -File tools/ci/format.ps1   # StyLua em src/
powershell -ExecutionPolicy Bypass -File tools/ci/verify.ps1   # 5 gates
powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1
```

`verify.ps1` roda, em ordem:

| Gate | Verifica |
|---|---|
| `rojo sourcemap` | Árvore do projeto e sourcemap para o LSP |
| `selene` | 0 erros / 0 warnings |
| `stylua --check` | Formatação |
| `luau-lsp analyze` | Tipos (baseline 0) |
| `rojo build` | Build final do place |

Captura de tela do Studio em 16:9 para evidências:

```powershell
powershell -ExecutionPolicy Bypass -File tools/capturar_studio.ps1 -Nome hud -Pasta diagnostico
```

---

## Automação de assets

### Ícones 2D

`tools/manifesto_icones.json` mapeia **72 chaves** (54 artes originais + 18 aliases). O pipeline trata o fundo branco, recorta, redimensiona e envia para a Open Cloud.

```powershell
# Processar o ZIP exportado da conversa do Gemini
python tools/pipeline_icones_gemini.py --modo zip

# OU vigiar a pasta Downloads em tempo real
python tools/pipeline_icones_gemini.py --modo vigiar

# Reenviar PNGs que ainda não têm assetId
python tools/pipeline_icones_gemini.py --modo upload-pendentes

# Regenerar a fila do Gemini (só entram as artes ainda pendentes)
python tools/pipeline_icones_gemini.py --modo gerar-js

# Forçar uma arte específica por id, chave ou arquivo
python tools/pipeline_icones_gemini.py --modo vigiar --apenas 18
```

- `tools/gemini_auto_fila.js` — cola no Console do Gemini e envia os prompts em fila, com bloqueio de upload de arquivos.
- `tools/baixar_conversa_gemini.js` — extrai as imagens prontas da conversa em um único `.zip`.
- Saída: `assets/icons/<arquivo>.png`, `tools/ids_roblox_icones.json` e `src/shared/config/IconsConfig.luau` regenerado.
- No jogo, `IconeTexto.luau` troca emojis por `ImageLabel` usando as mesmas chaves.

### Referências 3D

`tools/manifesto_3d.json` contém **33 referências** (ovos, estações, cristais, extratores, pets e cenários) para modelagem no Blender.

```powershell
python tools/pipeline_refs_3d.py --modo gerar-fila --inicio 1 --fim 33
python tools/pipeline_refs_3d.py --modo gerar-extrator

# Organizar os PNGs baixados do Gemini (pasta ou ZIP)
python tools/pipeline_refs_3d.py --modo organizar --pasta "C:\Users\<voce>\Downloads"
```

- `tools/gemini_fila_3d.js` e `tools/baixar_3d_gemini.js` são gerados pelo pipeline.
- Saída: `assets/refs-3d/3d_XX_Nome.png` em 1024×1024, sobre fundo neutro.

---

## Publish automático

Crie o `.env` a partir de `.env.example` (ele é ignorado pelo Git):

```env
ROBLOX_OPEN_CLOUD_API_KEY=...
ROBLOX_PLACE_ID=109182943303424
```

A chave precisa das permissões **Assets: Write** (ícones) e **Place Management: Write** (publish). O `universeId` é descoberto automaticamente a partir do place.

```powershell
python tools/publicar_roblox.py            # rojo build + upload
python tools/publicar_roblox.py --seco     # valida tudo sem publicar
python tools/publicar_roblox.py --sem-build --arquivo build.rbxlx
```

> Se a API responder **HTTP 400 "Server is busy"**, feche o place aberto no Studio (`close_place`) e repita — o publish não roda com o lugar aberto.

---

## Documentação multi-agente

`AGENTS.md` e `PROJECT_STATE.md` são a fonte única de verdade. `DEVLOG.md` guarda o histórico, `PROMPTS.md` registra os pedidos e `vault/` espelha tudo em Obsidian.

- Contratos e regras: `docs/contracts/`
- Design: `docs/gdd/`, `docs/balance/`
- Entregas e QA: `docs/handoffs/`, `docs/qa/`
- Roadmap: `docs/ROADMAP.md` e `vault/00 - Dashboard & MOCs/01 - Roadmap & Kanban.md`

Pontes para outros agentes: `CLAUDE.md`, `GEMINI.md`, `.agent/rules/continuidade.md`, `.github/copilot-instructions.md` e `.cursorrules`.
