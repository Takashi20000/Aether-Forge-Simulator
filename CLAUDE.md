# Instrução para Claude Code

Antes de **qualquer** ação neste repositório, leia `AGENTS.md` e `PROJECT_STATE.md` — eles são a fonte única de verdade. Execute `git status` e `git log -n 3 --oneline` para saber o estado real.

## Contexto sob demanda (nunca leia a vault inteira)

- Comece por `python tools/atualizar_vault.py --resumo-agente` (< 650 tokens) ou pelo Context Router em `docs/vault/00_Home/001 - Context Router (Guia para Agentes).md`; abra só 1–2 notas roteadas e confirme os números nos arquivos de `src/`.
- **Antes de iniciar qualquer tarefa em um domínio, rode `python tools/atualizar_vault.py --licoes <dominio>`** para revisar erros e acertos históricos daquele domínio (`ui, economia, arquitetura, blender, sfx, studio, ci, git, agentes, moderacao`; `all-resumo` para visão geral; < 450 tokens/domínio).
- Depois de editar notas em `docs/vault/`, rode `python tools/atualizar_vault.py` e `python tools/atualizar_vault.py --check` (ou `python tools/validar_vault.py`, que delega). `--dry-run`/`--aprovar-sha256` revisam o plano SHA-256 antes de escrever; `--analise-grafo` é diagnóstico read-only.
- **Crew e challenge pré-mudança:** ao encerrar rodada relevante, registre 1 linha em `tools/crew.py` (`python tools/crew.py --dir docs/vault/50_Memoria_e_Decisoes/Crew add --agent claude --area <area> --did "<resultado>" --where "<commit/evidencia>"`); ao abrir sessão, leia registros recentes de outros agentes com `show --agent claude --new` para evitar colisão de arquivos. Antes de mudanças grandes/arriscadas (publish, economia, DataStore, rig 3D), rode `--licoes <dominio>` e confronte o plano contra ADRs e `ERR-XXX` existentes.
- **Camada raw:** `docs/vault/95_Fontes_Brutas/` é imutável (a IA lê e resume em notas linkadas, nunca edita nem apaga os brutos).
- Referência externa **LihFolk Vault V2** (CC BY 4.0): clone fora do repo em `C:\Projetos\_referencias\lihfolk-v2-vault`; no Claude Code o plugin oficial `lihfolk@lihfolk` v2.5.0 está no escopo de usuário (28 skills; ~1.311 tokens/sessão always-on; skills ~880–6.100 tokens quando invocadas). Para OpenCode, use a ponte externa `C:\Projetos\_referencias\lihfolk-v2-vault\AGENTS.md` + `_tools/vault.py` sob demanda (busca de referência ~575 tokens), sem copiar notas para `docs/vault/`.
- **Blender Skills** (MIT, v1.3.0, 95 skills): clone em `C:\Projetos\_referencias\blender-skills`; 15 core em `.opencode/skills/` (ignorado) e expostas ao Claude via junction `.claude/skills` (ignorada). Créditos e lista: `docs/tooling/blender-skills-core.md`.

## Áudio — ADR-006 (preferência permanente)

- Zero sons irritantes/repetitivos/estridentes. Todo `hit`, `footstep` e `pickup` randomiza `PlaybackSpeed` em **0.92–1.08**; cooldown por evento e limite de 1–2 vozes. O manifesto `assets/sfx/manifesto_sfx.json` registra `audio_policy` e `pitch_range`; áudio baixado em `assets/sfx/` nunca vai para o Git.
- SFXMint: 3 downloads/dia (reset 00:00 UTC / 21:00 BRT), tarefa Windows `AetherForge-SFXMint-Daily` às 21:05 (-03:00) via `tools/sfxmint_daily.ps1`; não duplicar em OpenCode Automations. Detalhes em `docs/vault/50_Memoria_e_Decisoes/ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08).md` e `docs/tooling/pipeline-sfxmint.md`.

## Fechamento

Ao concluir qualquer tarefa: atualize `PROJECT_STATE.md` (mover itens concluídos da Seção 4 para a Seção 2), atualize `DEVLOG.md` se houve mudança funcional/visual, rode `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1`, faça `git add .` + `git commit` semântico + `git push`. Nunca deixe a working tree suja para o próximo agente.
