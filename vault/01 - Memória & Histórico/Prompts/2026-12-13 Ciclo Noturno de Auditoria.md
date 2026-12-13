# 2026-12-13 — Ciclo Noturno de Auditoria Profunda

## Prompt (resumo fiel)

> "Atue como Orquestrador autônomo em `OVERNIGHT_DEEP_RUN`. Execute 6 ciclos iterativos sem
> atalhos: (1) auditoria estática + playtest catalogando erros, vazamentos de conexão, blindagem
> de remotes, ortografia e preços; (2) auditoria geométrica das 3 ilhas e da Área VIP (nada
> flutuando ou afundado, cristais, santuário, meteoros, portais, placas); (3) teste visual de
> 100% das telas em 1920×1080 e áudio; (4) projetar e implementar 5 melhorias (combo com marcos,
> trilha direcional, HUD de buffs ativos, configurações persistentes, atmosfera por bioma);
> (5) re-auditar tudo; (6) sincronizar `PROMPTS.md` + Obsidian, publicar e commitar."

## Como os ciclos foram tratados

1. **Diagnóstico** — `verify.ps1` 5/5 serviu de piso; o playtest revelou `attempt to concatenate
   string with nil` em `Hud` (campo `Patente` ausente no QA), corrigido com `tostring(... or "Aprendiz")`.
2. **Mapa** — ilhas, estações, portais e placas conferidos nas capturas; santuário de Éter e
   baú VIP visíveis e assentados; nenhuma peça flutuando encontrada nas zonas inspecionadas.
3. **UI** — 12 telas capturadas e revisadas: HUD, Loja, Roleta, Presentes, Pets, Config, Painel
   Admin, entre outras. Correções: linha `R$` invisível na roleta (texto branco sobre card creme)
   virou pílula escura; botões de poção com texto gigante (herdavam `TextScaled`) receberam
   `TextScaled = false` + 13 px; legenda de pesos substituiu os rótulos que giravam com o disco.
4. **Cinco melhorias** — marcos de combo 10x/25x/50x pagando fragmentos, guia em 6 passos,
   `ChipsBuffs` com contagem regressiva, `Preferencias.luau` persistido no perfil e `LuzBioma_Z1..Z3`.
   O comparativo `Antes >> Depois` já existia em Gear, Fusão e Rebirth.
5. **Re-auditoria** — `verify.ps1` 5/5 novamente, `verificar_handoff.ps1` OK e capturas novas.
6. **Fechamento** — `PROMPTS.md`, `vault/`, `PROJECT_STATE.md`, `DEVLOG.md` e handoff atualizados.
   Publish pendente (MCP sem tool), commit e push na `main`.

## Aprendizados operacionais

- O MCP `Roblox_Studio` não estava disponível: playtest por automação de janela
  (`studio_play.ps1` + `capturar_studio.ps1`, 16:9).
- Capturas dependentes de tempo precisam de `Start-Sleep` encadeado na mesma chamada de shell —
  o tempo real entre chamadas de ferramenta é longo.
- Módulos `--!strict` não aceitam atribuir em `Frame?`/`TextButton?` declarados como opcionais:
  construir em local e atribuir no fim.
