---
id: ERR-027
tipo: erro
dominio: studio
gravidade: media
data: 2026-12-24
commit: 1707908
status: resolvido
versao_ref: v264
atualizado_em: 2026-12-24
arquivos_fonte: [tools/capturar_studio.ps1, docs/auditoria/mega-refino-v265-log.md, src/client/Hud.luau]
tags: [bug, studio, mobile, qa]
---

# ERR-027 - Cliques MCP inertes no Device Simulator e encaixe mobile so previsto

- **Domínio:** studio · **Gravidade:** media · **Status:** resolvido
- **Data:** 2026-12-24 · **Commit de referência:** `1707908` (Fase 10)
- **Versão de referência:** v264 (branch `feat/mega-refino-v265`)

## Sintoma

Com `StudioDeviceSimulatorService` ativo no Play, `user_mouse_input` do MCP retornava `Success`, mas os cliques em botões do HUD mobile não abriam modais (cursor lógico travado em `859,178`); a F7 declarou o encaixe do detalhe de Pets no 667×375 como "previsto" sem captura real e o bloqueante de sobreposição só apareceu no tour da F10.

## Causa raiz

O device simulado é exibido em letterbox dentro da janela do Studio (844×390 → x0=83, largura 921; 667×375 → x0=164, largura 755; topo y0=211, altura 425), e o mouse do MCP não traduz coordenadas para a tela simulada; além disso, validação só no desktop não cobre a altura de design reduzida do modal no mobile.

## Correção aplicada

- Cliques reais no mobile feitos por helper OS temporário (`SetCursorPos` + `mouse_event` LEFTDOWN/UP) com mapeamento empírico da tela do device: `image_x = x0 + hud_x * (largura/deviceW)`, `image_y = 211 + (hud_y + 78) * (425/deviceH)`.
- Tour mobile completo com capturas 844×390 e 667×375 (HUD, Loja, Poções, Pets, Diário, Coleção) e correção do layout de Pets no mesmo dia; devices temporários removidos (`StopSimulationAsync` + `RemoveDeviceAsync`), default restaurado, Play encerrado em Edit.
- Vereditos registrados em `docs/auditoria/mega-refino-v265-log.md` (Fase 10).

## Regra preventiva

Nunca aceite "encaixe previsto" como evidência: em device simulado, use clique OS real com mapeamento da tela e recapture o modal afetado em 667×375 e 844×390 antes de fechar a fase.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Auditoria Mega Refino v265]] · [[ERR-024 - Pocoes truncadas e detalhe de Pets sobreposto no mobile]] · [[Checklist Pre-Publish e Smoke Test]]
