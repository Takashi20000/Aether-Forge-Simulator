---
description: Passa o bastão para o próximo agente com estado, commit e push
---
Revise `git diff` e `git status` da sessão atual. Atualize `PROJECT_STATE.md` com tudo o que foi feito, bugs pendentes e os próximos passos exatos. Atualize `DEVLOG.md` se houve mudança relevante. Rode `powershell -ExecutionPolicy Bypass -File tools/verificar_handoff.ps1`. Execute `git add .`, `git commit -m "chore(handoff): atualiza estado do projeto para proximo agente"` e `git push`. Exiba resumo curto pronto para colar.
