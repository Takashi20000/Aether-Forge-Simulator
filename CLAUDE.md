# Instrução para Claude Code

Antes de **qualquer** ação neste repositório, leia `AGENTS.md` e `PROJECT_STATE.md` — eles são a fonte única de verdade. Execute `git status` e `git log -n 3 --oneline` para saber o estado real.

Ao concluir qualquer tarefa: atualize `PROJECT_STATE.md` (mover itens concluídos da Seção 4 para a Seção 2), atualize `DEVLOG.md` se houve mudança funcional/visual, rode `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1`, faça `git add .` + `git commit` semântico + `git push`. Nunca deixe a working tree suja para o próximo agente.
