# Linha do Tempo & Devlog

## 14/12/2026 — README fiel ao código (v2.5.5)

- `README.md` reescrito em 8 seções: visão geral, sistemas, estrutura, setup com `rokit`, gates,
  automação de assets 2D/3D, publish via Open Cloud e documentação multi-agente.
- Dados conferidos no código: zonas Nv.1 / Nv.5 / Nv.15 + Rebirth, 5 extratores, 3 ovos com 4 pets,
  fusão `Normal → Dourado ×1,65 → Etéreo ×2,50`, rebirth `+50%`, roleta 30/30/24/12/4% e 11 passes.
- `Config.Versao` passou de `2.4.0` para `2.5.5` (valor exibido no modal de Configurações).
- Achado registrado: `Config.Combo.Maximo = 10` torna os marcos 25x/50x inalcançáveis.

## 13/12/2026 — Fila de ícones só com pendentes

24 ícones do lote manual marcados como prontos (`"pendente": false` no manifesto +
`excluidos_ou_gerados` em `tools/.progresso_icones.json`): **23 artes** saem da fila e **31 seguem
pendentes** de 54. `--modo gerar-js` e `--modo vigiar` filtram por manifesto, progresso, `assetId` e
PNG válido em `assets/icons/`; `--apenas` força uma arte. `gemini_auto_fila.js` caiu de 54 para 31
prompts. Achado: `assets/icons/01_Ouro.png` é um SVG com PNG embutido, não um PNG.

## 13/12/2026 — Extrator da conversa do Gemini e pipeline .zip

- `tools/baixar_conversa_gemini.js` rola o chat, casa imagem x prompt do manifesto e monta um ZIP
  STORE em JS puro (`aether_icones_gemini.zip`), sem CDN.
- Pipeline ganhou `--modo gerar-extrator-js` e `--modo zip`; o vigia passou a processar `.zip`.

## 13/12/2026 — Fila do Gemini: detecção por src novo (fim do travamento)

- `acharParar()` só considera botão realmente renderizado; o botão escondido no DOM não bloqueia mais.
- Resposta detectada por conjunto de `src` anteriores + `complete` + 256 px, com 1200 ms de folga e
  log `Imagem detetada, a transferir...` antes do download.
- Download revela o botão nativo por hover no card e cai para `fetch`/`<canvas crossOrigin>`.

## 13/12/2026 — Fila do Gemini: input file bloqueado e seta azul por geometria

- `input[type="file"]` bloqueado por listener em captura + `HTMLInputElement.prototype.click`
  enquanto `window.__AETHER_FILA_ATIVA` for `true` (restaurado ao pausar/abortar/concluir).
- `acharEnviar(editor)` compara geometria: só `button` na metade direita da caixa de texto, rótulos de
  anexo/arquivo/microfone descartados e o de maior `right` vence (a seta de envio).

## 13/12/2026 — Fila do Gemini: botão de envio sem seletor de arquivos

- O clique no menu `+` (anexo) abria o seletor de arquivos do Windows; foi removido.
- Chip `Imagens` apenas pela barra lateral (`a, button` com texto exato) e envio exclusivo no botão
  azul, com lista de rótulos proibidos (`Adicionar`, `Add`, `Upload`, `Arquivo`, `File`, `Mic`, `Mais`).
- Download por `data-test-id="download-generated-image-button"` / `aria-label`, com fallback
  `fetch(..., { credentials: "include" })` → `<a download="01_Ouro.png">`.

## 13/12/2026 — Publish automático e fila do Gemini na interface atual

- **Publish:** `tools/publicar_roblox.py` (`rojo build` + Open Cloud Place Management) —
  **versão 174** publicada no place `109182943303424` (universe `10780483876`).
- **Fila do Gemini:** modo Imagens, prefixo `Generate a 2D image: `, injeção com `insertText` +
  `InputEvent`, envio por clique/`Enter`, contagem de imagens grandes e download nativo com fallback
  `fetch`/`canvas`.
- **`AGENTS.md`:** `git commit` → `python tools/publicar_roblox.py` → `git push`.

## 13/12/2026 — Pipeline de ícones 2D (Gemini → Open Cloud)

**Ferramentaria**

- `tools/manifesto_icones.json`: 72 chaves, 54 artes originais e 18 aliases, prompts no estilo
  *Pet Simulator 99* com fundo branco puro e sem texto.
- `tools/gemini_auto_fila.js`: fila no Console do Gemini, download com o nome oficial, pausa e
  parada por `window.PAUSAR_GEMINI` / `window.PARAR_GEMINI`.
- `tools/pipeline_icones_gemini.py`: `vigiar` (flood fill das bordas, auto-trim 6%, `LANCZOS`,
  upload Open Cloud com polling), `upload-pendentes` e `gerar-js`.
- `src/shared/config/IconsConfig.luau` gerado + `src/client/UiIcons.luau` com `ImageLabel` e
  fallback em `Frame`.

**Segurança:** `.env` e `tools/.progresso_icones.json` fora do Git.

## 13/12/2026 — Ícones 2D: 21 artes da triagem na nuvem

`assets/triagem-gemini/` tinha 23 cartões úteis e três inválidos. Depois da inspeção visual, 21 artes
viraram PNG RGBA em `assets/icons/` e subiram para a Open Cloud. `IconsConfig.luau` ficou com 29/72
chaves publicadas e a fila do Gemini com 33 artes pendentes. Aliases agora herdam o `assetId` da arte
dona, e a moeda (`01_Ouro`) voltou para a fila porque o download recebido era o glifo de upload.

## 13/12/2026 — v2.5.1: lote final de ícones

- `.zip` com 32 PNGs processado pelo pipeline: flood-fill, trim 6%, `LANCZOS`, upload Open Cloud.
- `IconsConfig` em **70/72**; restam `Ouro` e `FatiaOuro` (a moeda não veio no lote).
- Fila do Gemini regenerada com **1 pendente**.
- Prova visual: `assets/screenshots/v250_icones_hud.png`.

## 13/12/2026 — v2.5.0: Painel de Admin com listas e interruptores

- **Interruptores ON/OFF** para Voo admin e Noclip; servidor normaliza `1`/`0`/`sim`/`não`.
- **Listas** de recursos (7), itens (pets por ovo, 6 poções, 5 tiers de Gear), alvos (20 pontos do
  Blueprint + jogadores) e whitelist (apenas OP).
- **Barra de ação contextual** com chips de quantidade, estágio de pet e tier de Gear.
- **Presets** de teste: encher/esvaziar mochila, resetar cooldowns, curar, liberar zonas e
  inspecionar.
- **Evidências:** `assets/screenshots/v250_admin_alvos.png`, `v250_admin_recursos.png`.

## 14/12/2026 — v2.5.4: referências 3D v2

- 21 novas referências (`3d_01_MesaGear` … `3d_21_PetEtereo`) substituem os equivalentes antigos.
- 12 itens fora da lista preservados (fusão, santuário, baú VIP, pets antigos, portal, placas, cenário).
- `assets/refs-3d/` com 33 PNGs em 1024×1024; fila e extrator 3D regenerados.

## 14/12/2026 — v2.5.3: referências 3D para o Blender

- `tools/manifesto_3d.json` com 28 referências (ovos, estações, cristais, extratores, pets, cenário).
- `tools/gemini_fila_3d.js` e `tools/baixar_3d_gemini.js` gerados por `tools/pipeline_refs_3d.py`.
- Extrator usa `<canvas>.toBlob` e respeita `PULAR_INDICES`.
- `assets/refs-3d/` recebe as imagens normalizadas em 1024×1024; `assets/triagem-3d/` é rascunho ignorado.

## 14/12/2026 — v2.5.2: 72/72 ícones e emojis zerados

- Último PNG (`01_Ouro.png`) processado e publicado na Open Cloud; `Ouro` e `FatiaOuro` preenchidos, **72/72** chaves.
- `IconeTexto.luau` troca emoji por `ImageLabel` no HUD, roleta, ovos, Éter, alertas e placa VIP.
- `GameServer` não envia mais emoji; `AlertPopupController` usa `ImageLabel` por tipo.
- Evidência `assets/screenshots/v251_hud_icones.png`, gates 5/5.

## 13/12/2026 — v2.4.0: Roleta da Sorte, HUD de referência e 5 melhorias

**Backend**
- `src/shared/config/RoletaConfig.luau`: 5 fatias (Ouro 30%, +15 Gemas 30%, Poção de Ouro 24%,
  Poção de Dano 12%, Pet Lendário 4%), preços 1/3/10 giros = 25/70/220 Gemas e 19/49/149 R$,
  `IntervaloGratis = 10800`.
- `src/server/core/RoletaService.luau`: sorteio por peso, ouro escalado por zona (×2 por zona),
  preço por quantidade de giros.
- `GameServer.girarRoleta`: cobra, sorteia e entrega no servidor; recusa inventário cheio antes de
  cobrar; modo Robux recusa até existir produto.
- `DataManager`: `LastFreeSpinTime`, `BonusSpins` e `Preferencias` no perfil `v2_S1`.

**Cliente**
- `RoletaController.luau`: modal 580×620, disco de 5 fatias com pinos de luz, legenda de pesos,
  ponteiro fixo, `SORTE` fora do disco, tween 4,2 s (Quart/Out, 5 voltas) com ticks, confetes e
  card de vitória.
- `Hud.luau`: grade 2×2 (Loja, Presentes, Diário, Códigos), banner arco-íris com `GRÁTIS!`
  pulsante, `Tempo` com contagem, `Vender Agora`, atalhos Pets/Poções/Config.
- Loja: vitrine `GIROS DA SORTE` com chips de porcentagem, `- POÇÕES -` e `- PASSES -`.
- 5 melhorias: marcos de combo, guia em 6 passos, `ChipsBuffs`, `JanelaConfig` persistente,
  `LuzBioma_Z1..Z3`.

**Evidências:** `assets/screenshots/v240_{hud,roleta,loja_giros,config}.png` (1920×1080).

## 13/12/2026 — v2.3.1: polimento visual global

Texto branco + outline preto em 100% da UI e das placas 3D, modais ocultando os atalhos da
direita, presentes em três faixas com selo `RESGATAR!`, sons locais `rbxasset://sounds` e guia
de objetivo na HUD.

## 12/12/2026 — v2.3.0: hub de códigos e baú 3D

Modal cartoon de códigos (mola, partículas, shake no erro), baú 3D no Hub Central `(6, 1, 10)`
e retenção na HUD (barra de Rebirth + alerta de mochila em 90%).

## 12/12/2026 — v2.2.0: Cristal de Éter instável

Cristal com buff `x1,5` temporário, santuário na Zona 2 e pop-up de extração com buff.
