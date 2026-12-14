# PROMPTS — Aether Forge Simulator

Registro dos prompts de trabalho que geraram cada versão. Serve de rastro para repetir,
revisar ou retomar um ciclo.

## README e documentação de release (14/12/2026)

**Pedido (resumo fiel):** atuar como Engenheiro de Documentação e Release sob `KIT_ROBLOX.md`
e `AGENTS.md`, reescrevendo o `README.md` da raiz para refletir fielmente a arquitetura,
os sistemas, os pipelines de assets 2D/3D, a automação Open Cloud e os padrões técnicos
atuais — usando apenas caminhos, comandos e funcionalidades que existem no repositório.
Sincronizar `PROJECT_STATE.md`, `DEVLOG.md`, `PROMPTS.md` e `vault/`, validar com `verify.ps1`
e `verificar_handoff.ps1`, commitar com `docs(readme): atualiza documentacao geral, pipelines
e automacao` e dar push na `main`.

**Resultado:** README com 8 seções e dados conferidos no código (zonas, extratores, ovos,
passes, roleta, eventos, admin); `Config.Versao` alinhado a `2.5.5`; gates 5/5 e HANDOFF OK.
Registrado também o achado dos marcos de combo 25x/50x inalcançáveis.

## Lote da triagem: 21 ícones processados e publicados (13/12/2026)

**Pedido (resumo fiel):** inspecionar `assets/triagem_gemini/`, tratar a sequência de 23 cartões
começando pelo diamante mais a moeda avulsa (`01_Ouro.png`), parear cada imagem com o `arquivo`
do manifesto, processar (flood-fill, trim 6%, `LANCZOS`), enviar à Open Cloud quando houver chave,
atualizar progresso e fila, validar e commitar.

**Como foi executado:** folhas de contato com rótulo numérico para identificação visual; os 21 cartões
válidos foram mapeados para `02_Gemas` … `32_FatiaPet`; três cartões (mochila duplicada, marcador azul
e glifo de upload) e o `01_Ouro.png` inválido foram descartados com registro na entrega. O upload usou
a chave real do `.env` e gerou `IconsConfig.luau` com 29/72 chaves.

**Resultado:** ver `PROJECT_STATE.md` (sessão de 13/12/2026) e `vault/01 - Memória & Histórico/Prompts/2026-12-13 Lote da Triagem.md`.

---

## Fila de ícones só com pendentes (13/12/2026)

**Pedido (resumo fiel):** atualizar `manifesto_icones.json`, `.progresso_icones.json`,
`pipeline_icones_gemini.py` e `gemini_auto_fila.js` para marcar como concluídos os ícones já gerados
ou existentes em `assets/icons/` / `ids_roblox_icones.json` — incluindo os 24 do lote manual
(`01_Ouro` … `65_SacoMoedas`) — mantendo o mapeamento de 72 chaves e fazendo `gerar-js`/`vigiar`
ignorarem concluídos, com `--apenas <chave_ou_id>` para forçar um ícone, regenerando o JS e validando.

**Resultado:** 24 chaves marcadas (`"pendente": false` + `excluidos_ou_gerados`), 23 artes fora da
fila e **31 pendentes**; JS regenerado com 31 prompts, `node --check` OK, `verify.ps1` 5/5 e
`HANDOFF OK`.

## Fila do Gemini corrigida + Publish automático (13/12/2026)

**Pedido (resumo fiel):** atuar como Engenheiro de Ferramentas e Automação e (1) consertar
`tools/gemini_auto_fila.js` + o gerador `--modo gerar-js` para a interface atual do
`gemini.google.com/app` em português — ativar o modo **Imagens**, injetar texto em
`<rich-textarea>` com `execCommand("insertText")` + `InputEvent`, disparar o envio por clique com
fallback de `Enter`, detectar a nova imagem grande e baixar pelo botão nativo com fallback
`fetch`/`canvas.toBlob` no nome exato do manifesto; (2) criar `tools/publicar_roblox.py` com a
permissão de Place Management para publicar o place via
`POST /universes/v1/{universe}/places/{place}/versions?versionType=Published`, atualizando
`.env.example` e `AGENTS.md`; (3) validar com `node --check` e `verify.ps1` e fechar com commit e push.

**Resultado:** fila regenerada (54 prompts), `node --check` OK, `verify.ps1` 5/5, `HANDOFF OK` e
**Publish executado de verdade: versão 174** do place `109182943303424`.

## Pipeline de ícones 2D — Gemini → Open Cloud (13/12/2026)

**Pedido (resumo fiel):** atuar como Engenheiro de Ferramentas e Pipeline de Assets e entregar
cinco componentes: (1) `.env.example` + `.gitignore` protegendo `ROBLOX_OPEN_CLOUD_API_KEY` e
`tools/.progresso_icones.json`; (2) `tools/manifesto_icones.json` com todas as entradas de
`01_Ouro.png` a `72_PlacaCodigos.png`, promps calibrados para o Gemini no estilo *Roblox
Simulator / Pet Simulator 99*, contorno escuro, centralizado, sem texto, sobre branco puro
`#FFFFFF`; (3) `tools/gemini_auto_fila.js` para colar no Console do `gemini.google.com`, com
filtro `INICIO`/`FIM`, envio do prompt, espera da imagem, download automático (fallback
`canvas.toBlob`), pausa por `window.PAUSAR_GEMINI` e progresso `[01/54]`; (4)
`tools/pipeline_icones_gemini.py` com os modos `vigiar` (flood fill das bordas com tolerância de
anti-aliasing, auto-trim 6%, `LANCZOS` na resolução exata, upload Open Cloud com polling e
geração do `IconsConfig`), `upload-pendentes` e `gerar-js`; (5) `IconsConfig.luau` com as 72
chaves e aliases (`FatiaOuro → Ouro`, `PlacaOvoPedra → OvoPedra`), `UiIcons.luau` renderizando
`ImageLabel` quando há `rbxassetid://` e mantendo fallback visual, com `stylua`/`selene`/`verify`
verdes.

**Resultado:** ver `docs/handoffs/2026-12-13-pipeline-icones-gemini.md`. Gates 5/5, `node --check`
no JS e testes funcionais do pipeline (flood fill preservando branco interno, resize 512×512,
vigia E2E e geração do `IconsConfig` com `assetId` real) aprovados.

## v2.5.1 - Lote final de ícones (13/12/2026)

**Pedido (resumo fiel):** "aqui está o zip com as imagens restantes" - processar o lote do Gemini pelo pipeline, publicar na Open Cloud e atualizar o `IconsConfig`.

**Resultado:** 32 imagens tratadas e publicadas; cobertura em **70/72** (faltam `Ouro` e `FatiaOuro`). Fila do Gemini em 1 pendente. Gates 5/5.

---

## v2.5.0 - Painel de Admin reformulado (13/12/2026)

**Pedido (resumo fiel):** reformular o Painel de Admin de ponta a ponta para eliminar a digitação de `1`/`0` e de nomes internos: interruptores ON/OFF, listas selecionáveis de recursos, itens e alvos, ação contextual que reflete o item escolhido, presets de teste, tudo autoritativo no servidor, com `--!strict`, textos brancos com contorno, gates, screenshot 1920x1080, docs, Publish e push.

**Resultado:** ver `docs/handoffs/2026-12-13-painel-admin.md`. Gates 5/5 + HANDOFF OK.

---

## v2.5.4 — Referências 3D v2: 21 itens novos (14/12/2026)

**Pedido (resumo fiel):** substituir as referências 3D correspondentes aos 21 itens listados
(`3d_01_MesaGear` a `3d_21_PetEtereo`), preservando todos os itens fora da lista, sincronizar
manifesto, extrator e fila, validar e subir.

**Resultado:** manifesto com 33 entradas (21 novas + 12 preservadas), `assets/refs-3d/` com 33 PNGs,
fila/extrator regenerados, `node --check` OK, gates 5/5 e HANDOFF OK.

---

## v2.5.3 — Referências 3D para o Blender (14/12/2026)

**Pedido (resumo fiel):** reaproveitar a arquitetura dos ícones 2D para um fluxo isolado de
imagens de referência 3D (ovos, bancadas, cristais, extratores, pets, fênix), com manifesto
próprio, fila no Gemini, extrator via canvas e pasta `assets/refs-3d/`, sem quebrar o pipeline 2D.

**Resultado:** `tools/manifesto_3d.json` (28 itens), `tools/gemini_fila_3d.js`,
`tools/baixar_3d_gemini.js`, `tools/pipeline_refs_3d.py` (`gerar-fila`, `gerar-extrator`,
`organizar`) e ponte `--modo refs-3d`. Gates 5/5, `node --check` OK.

---

## v2.5.2 — Fechamento dos 72 ícones e fim dos emojis (14/12/2026)

**Pedido (resumo fiel):** fechar `01_Ouro.png`, confirmar `IconsConfig.luau` em 72/72,
varrer tudo que ficou fora do HUD (roleta, alertas, modais, ovos, fusão, placas 3D) trocando
emoji por `ImageLabel` do `IconsConfig`, validar gates e playtest 1920×1080, documentar,
publicar e subir na `main`.

**Resultado:** 72/72 chaves; `src/client/ui/IconeTexto.luau` converte emoji em ícone;
`AlertPopupController` usa `ImageLabel`; `GameServer` sem emoji; coroa da Área VIP em
`ImageLabel`. Gates 5/5, console limpo, `assets/screenshots/v251_hud_icones.png`.

---

## v2.4.0 — Roleta da Sorte & HUD de alta dopamina (13/12/2026)

**Pedido (resumo fiel):** atuar como Orquestrador sob `KIT_ROBLOX.md` e executar em sequência
(a) auditoria e fechamento da v2.3.0 com gates estáticos, capturas 1920×1080, sincronização
Obsidian/`PROMPTS.md`, Publish e push; e (b) implementar nativamente em Luau `--!strict` a
**Roleta da Sorte** (giro grátis de 3 h, 1/3/10 giros com Gemas ou Robux inteiros, prêmios
30% Ouro / 30% +15 Gemas / 24% Poção de Ouro / 12% Poção de Dano / 4% Pet Lendário, tudo
sorteado no servidor com persistência `v2_S1`) e o **redesign do HUD** inspirado em
`.opencode/screenshots/ref_hud_roleta.png`: grade 2×2 à esquerda (Loja, Presentes, Diário,
Códigos), banner largo da roleta com selo `GRÁTIS!`, botão `Tempo`, `Configurações` no topo
direito e 3 atalhos à direita sem cobrir o painel de status. Modal da roleta com disco
fatiado, ponteiro fixo, 4–6 voltas com `Quart/Out`, ticks, confetes e card de vitória.
Vitrine `GIROS DA SORTE` no topo da Loja com as porcentagens e `ABRIR ROLETA`, mantendo
`- PASSES -` e `- POÇÕES -` abaixo.

**Restrições aplicadas:** 100% nativo em `src/` via Rojo; pt-BR com acentuação (`Roleta da
Sorte`, `Prêmio`, `Poção`, `Épico`, `Lendário`, `Baú`, `Grátis`), mantendo só `Pets`,
`Rebirth` e `XP` em inglês; texto branco com `UIStroke` preto em todo texto; Robux sempre
inteiro (`%d R$`); atalhos ocultos com modal aberto.

**Resultado:** ver `docs/handoffs/2026-12-13-v240-roleta-hud.md`. Gates 5/5 + HANDOFF OK.

---

## Ciclo noturno — auditoria profunda e 5 melhorias (13/12/2026)

**Pedido (resumo fiel):** rodar 6 ciclos iterativos sem pressa: (1) auditoria estática e
playtest catalogando erros, vazamentos de conexão, blindagem de remotes e ortografia;
(2) auditoria geométrica das 3 ilhas + VIP (nada flutuando/afundado, cristais, santuário,
meteoros, portais, placas); (3) teste visual de todas as telas em 1920×1080 e áudio;
(4) projetar e implementar 5 melhorias (combo com marcos, trilha direcional de progressão,
HUD de buffs ativos com `Antes >> Depois`, configurações persistentes, atmosfera por bioma);
(5) re-auditar tudo; (6) sincronizar `PROMPTS.md` + Obsidian, publicar e commitar.

**Resultado:** as 5 melhorias entraram na v2.4.0 — marcos de combo (10x/25x/50x), guia em
6 passos, `ChipsBuffs`, `JanelaConfig` persistente (`Preferencias.luau` + perfil) e
`LuzBioma_Z1..Z3`. O `Antes >> Depois` já existia em Gear, Fusão e Rebirth.

---

## Auditoria de ícones 2D (13/12/2026)

**Pedido:** varrer `src/` em modo somente leitura e catalogar todo emoji Unicode e toda
forma geométrica improvisada (`Frame` quadrado/losango) que deveria ser ícone 2D, com chave
sugerida, arquivo/linha e descrição do asset ideal.

**Resultado:** 0 `ImageLabel`/`ImageButton` no projeto, 69 emojis em 8 arquivos,
`UiIcons.luau` 100% `Frame`s e catálogo de 72 itens em 5 categorias — base para um futuro
`IconsConfig.luau` com assets `rbxassetid://`.
