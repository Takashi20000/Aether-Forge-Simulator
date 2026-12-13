# PROMPTS — Aether Forge Simulator

Registro dos prompts de trabalho que geraram cada versão. Serve de rastro para repetir,
revisar ou retomar um ciclo.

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
