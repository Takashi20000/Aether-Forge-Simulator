# QA — Etapa B final (Altar 3D, Coleção, Rebirth, polimentos)

- Data: 2026-12-19
- Commit: pendente (rodada atual)
- Gates: selene 0/0 · stylua ok · luau-lsp 0/0 · rojo build ok · verify.ps1 5/5 · HANDOFF OK
- Runtime: Play no `build.rbxlx` novo; sem `MessageError` de scripts. Aviso esperado de DataStore em Studio (API Services desligado).
- HUD: Coleção 0/12 coerente no Play novo; 8/12 validado em `diario_8de12.png`; modal Rebirth compacto sem círculo/faixa vazia; Gamepasses com `Ímã Etéreo` e `MELHOR VALOR` com respiro; Santuário com rodapé 13 px.
- 3D: `SantuarioRebirth.Visual_3d_08_SantuarioEter` bottom -6,898 (base visível no piso 3,34); pedestal do cristal top 6,06; `AltarNormV=5`.
- Screenshots: `debug_screenshots/etapa_b/altar_3d_novo.png`, `diario_novo.png`, `rebirth_novo.png`, `bau_novo.png`, `gamepasses_novo.png`, `santuario_novo.png`, `meteoro_novo.png`.
- Veredito: APROVADO
- Pendências: emulação mobile (iPhone 17 Pro) não executada nesta rodada; billboard do meteoro validado por texto no servidor (`METEORO ETÉREO\n3000 / 3000`).
