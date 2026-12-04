# Gate 1 — Confirmação (3 pendências)

Data: 2026-12-04 · Agente: 08-revisor-qa
Ambiente: Studio em Edit → Play (8 s) → Edit. Instrumento: `ReplicatedStorage.AetherTeste` (Cliente) + `require(Shared.Economy)`.
`shot.ps1` não pôde rodar (shell negado nesta sessão); capturei via `screen_capture` (viewport limpo, sem docks/ribbon → **fullscreen**). `fase11_vip2` SHOT_OK.

## Resultados
- `[TESTE OK] C1-vip-mesmo-valor` — `vip` 1ª/2ª chamada devolvem o mesmo `Gemas`.
- `[TESTE OK] C1-vip-pronto-em` — `estado.VipProntoEm` numérico, dentro de `os.time()+[10790,10810]`.
- `[TESTE FALHOU] C1-runas-sem-magnetica :: Runas=[Velocidade,Sorte,Magnetica]`
- `[TESTE OK] C2-fundir-retorno-zero` — `fundir(chave)` devolveu `0` (número).
- `[TESTE OK] C2-fundir-dourado` — `InventarioPets["Golem de Rocha|Dourado"] == 1`.
- `[TESTE OK] C3` — placa do `BauVIP` lida: `⏳ 02:58:37` (formato `⏳ HH:MM:SS`).
- `[TESTE OK] C4` — `[HUD OK]` (38 elementos; sem invasão de PlayerList/Hotbar).

## Erro aberto (reprova)
`C1-runas-sem-magnetica` ainda falha: `estado.Runas` expõe `Magnetica`, removida do `GameConfig` (linha 186) e do HUD/loop. **Causa raiz** em `src/server/DataManager.luau:142-148`: a sanitização de `raw.Runas` copia qualquer chave `== true` **sem validar contra `Config.Runas`**, então saves antigos mantêm `Magnetica`. Correção sugerida: filtrar por `Config.Runas[chave]` (ou sanitizar as runas em `GameServer` após o load).

STATUS: **REPROVADO** (1 de 6 asserções falhou).
