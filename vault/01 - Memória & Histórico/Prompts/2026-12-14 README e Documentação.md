# 14/12/2026 — README fiel ao código e documentação de release

## Prompt (resumo fiel)

> "Atue como Engenheiro de Documentação e Release do Aether Forge Simulator sob `KIT_ROBLOX.md`
> e `AGENTS.md`. Atualize o `README.md` da raiz para refletir fielmente a arquitetura, sistemas,
> pipelines de assets 2D/3D, automação Open Cloud e padrões técnicos atuais do jogo, mantendo
> `PROJECT_STATE.md`, `DEVLOG.md`, `PROMPTS.md` e `vault/` sincronizados e subindo tudo para
> a branch `main`."

## O que mudou

O README anterior era de v2.3 e descrevia um jogo que não existe mais: zonas Nv.1/3/6, oito
passes, estrutura de pastas parcial e nenhuma menção aos pipelines. A nova versão tem oito seções:

1. **Visão geral** — engine, linguagem, persistência, rede, tema visual, ícones, números.
2. **Sistemas & gameplay** — zonas e cristais, extratores, ovos/pets/fusão, progressão, rebirth,
   economia, passes, roleta, eventos, missões/presentes/códigos e painel de admin.
3. **Estrutura do repositório** — árvore real de `src/`, `tools/`, `assets/`, `docs/` e `vault/`.
4. **Setup local** — `rokit install`, `rojo build`, abertura no Studio.
5. **Qualidade e gates** — `format.ps1`, `verify.ps1` (5 gates) e `verificar_handoff.ps1`.
6. **Automação de assets** — comandos dos pipelines 2D e 3D.
7. **Publish automático** — `.env`, permissões da chave e a armadilha do place aberto.
8. **Documentação multi-agente** — onde vive cada tipo de documento.

## Fatos conferidos no código

- Zonas: Clareira Inicial (Nv.1), Vale Esmeralda (Nv.5 + 2.500 de Ouro) e Núcleo Abissal
  (Nv.15 + 50.000 + 1 Rebirth).
- Extratores: 8 / 18 / 42 / 100 / 240 de dano, cooldown de 0,90 s a 0,55 s.
- Ovos: 100 / 1.000 / 10.000 de Ouro, quatro pets cada.
- Fusão: 3 iguais → `Dourado ×1,65` → `Etéreo ×2,50`.
- Rebirth: Nv.10, custo `10.000 × 2,6^n`, `+50%` de Ouro, teto 30.
- Roleta: 30/30/24/12/4%, grátis a cada 3 h, pacotes 25/70/220 Gemas ou 19/49/149 R$.
- Passes: 11, de 2 R$ a 500 R$, com empilhamento de `3,45x` Ouro e `3,0x` XP.

## Correção de versão

`Config.Versao` estava em `2.4.0` e é exibido no modal de Configurações (`Hud.luau:3012`).
Passou para `2.5.5`, alinhando o jogo ao release documentado.

## Achado pendente de decisão

`Config.Combo.Maximo = 10` limita o combo a 10 golpes, mas `MARCOS_COMBO` em
`GameServer.luau:1100` premia 10x, 25x e 50x. Os dois últimos nunca disparam. O README documenta
apenas o marco 10x; corrigir exige decidir entre subir o teto do combo ou remover os marcos mortos.

## Validação

- `tools/ci/format.ps1` + `tools/ci/verify.ps1` → **5/5**.
- `tools/verificar_handoff.ps1` → **HANDOFF OK**.
