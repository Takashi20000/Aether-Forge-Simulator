# Pipeline SFXMint → áudio do Aether Forge

Status 22/12/2026: **chave configurada no ambiente do usuário (`SFXMINT_API_KEY`, nunca impressa/commitada); 3/15 sons baixados** (`ui_click.ogg` 29.032 B, `ui_toggle.ogg` 16.009 B, `ui_notify.ogg` 34.453 B) e **12/15 faltando**; coleta diária automatizada no Windows Task Scheduler. O manifesto versionado `assets/sfx/manifesto_sfx.json` tem os 15 eventos CC0 curados, `audio_policy` (ADR-006), `pitch_range` nos eventos aplicáveis e `roblox_asset_id: ""` (nenhum ID inventado). A v263 segue intacta, sem `.luau` alterado e sem publish nesta rodada.

Fontes oficiais verificadas:
- `https://sfxmint.com`, `https://sfxmint.com/for-ai`
- `https://sfxmint.com/api/docs` e `https://sfxmint.com/api/openapi.json`
- MCP remoto (Streamable HTTP): `https://sfxmint.com/mcp` (servidor `sfxmint` v1.13.0, protocolo MCP `2025-06-18`)
- Chave gratuita: `https://sfxmint.com/dashboard/keys`
- Licença: **CC0 1.0** (sem exigência de atribuição; registramos a origem por rastreabilidade).

Limites oficiais: **3 downloads diferentes/dia** (site + API somados), reset **00:00 UTC / 21:00 BRT**; até **10/mês** via API/MCP e 100 chamadas/dia com chave. Sem chave, a busca semântica funciona (20 lookups/dia por rede), mas não há download. Em **HTTP 429**, respeite o limite (não repetir de outro IP/endereço). O script já faz fallback sem proxy local em caso de `403`.

## 1. MCP e chave

```json
// ~/.config/opencode/opencode.json (mcp.servers.sfxmint)
"sfxmint": {
  "type": "remote",
  "url": "https://sfxmint.com/mcp"
}
```

```powershell
# Claude Code (escopo usuário)
claude mcp add --scope user --transport http sfxmint https://sfxmint.com/mcp

# Chave gratuita no ambiente (ação manual, nunca commitar)
[Environment]::SetEnvironmentVariable("SFXMINT_API_KEY", "<sua-chave>", "User")
```

O MCP fica **keyless** para busca/consulta; downloads são feitos pelo script Python lendo a chave do ambiente. O script também lê o registro de ambiente do usuário no Windows e nunca imprime a chave. Em logs/erros, URLs assinadas `/pay/...` e Bearer são redigidos (`sanitizar_texto`).

## 2. Ferramenta `tools/sfxmint_fetch.py` (stdlib)

| Comando | Para que serve |
|---|---|
| `python tools/sfxmint_fetch.py --estado` | Mostra se a chave existe, se o manifesto existe e quais áudios locais existem |
| `python tools/sfxmint_fetch.py --status` | **Sem rede:** mostra X/15 prontos, faltam Y/15, reset `00:00 UTC / 21:00 BRT` e política de áudio |
| `python tools/sfxmint_fetch.py --status --quiet` | Mesma saída em 1 linha (usada pela automação diária) |
| `python tools/sfxmint_fetch.py --baixar` | Baixa o que falta para `assets/sfx/` (exige chave; 3/dia); idempotente |
| `python tools/sfxmint_fetch.py --baixar --quiet` | Igual, com log por evento suprimido (1 linha de resumo) |
| `python tools/sfxmint_fetch.py --testar-mcp` | Handshake MCP + lista de ferramentas (não consome lookup) |
| `python tools/sfxmint_fetch.py --curar` | Re-consulta os 15 eventos via `batch_search_sounds` (consome lookups) |
| `python tools/sfxmint_fetch.py --manifesto-local` | Regenera o manifesto a partir da curadoria local (sem rede) |
| `python tools/sfxmint_fetch.py --buscar "texto"` | Busca avulsa de candidatos |
| `python tools/sfxmint_fetch.py --forcar` | Sobrescreve arquivos já baixados |

Regras do `--baixar`:
- **Idempotente:** pula arquivo existente com `tamanho > 0` (marca `arquivo_baixado: true` no manifesto, com bytes e pitch); nunca rebaixa o que já está pronto.
- Se todos os 15 já existirem, retorna sucesso **sem exigir chave nem rede**.
- Em **HTTP 429**: para o loop imediatamente, registra o motivo sanitizado e imprime baixados nesta execução + total pronto X/15 + faltando Y/15 + reset `00:00 UTC / 21:00 BRT`. Nunca imprime URL `/pay/...`.
- Formatos: `--formato auto` (padrão; usa o formato do evento, prefere OGG/MP3) ou `ogg`, `wav`, `mp3`.
- Candidatos brutos ficam em `debug_screenshots/tooling/` (ignorados). Para trocar um som: edite `SELECAO` com outro slug real de `--buscar`, rode `--manifesto-local` e depois `--baixar`.

## 3. Política de áudio permanente (ADR-006) no manifesto

Preferência permanente do usuário: **zero sons irritantes/repetitivos/estridentes** no Aether Forge.

- `audio_policy` no manifesto: `no_annoying_sounds: true`, `randomize_pitch_categories: ["hit", "footstep", "pickup"]`, `pitch_range: [0.92, 1.08]`.
- `pitch_range: [0.92, 1.08]` nos eventos aplicáveis: hoje **`mine_hit`** (hit) e **`sell_coins`** (pickup); futuros `footstep`/`pickup` seguem a mesma regra.
- Na integração (futura, fora desta rodada): randomizar `PlaybackSpeed` entre **0.92 e 1.08** em todo `hit`/`footstep`/`pickup` (nunca pitch fixo 1.0 em repetição), respeitar **cooldown por evento** e limite de **1–2 vozes simultâneas**; volumes 0,40–0,65 do manifesto são teto inicial e devem ser ouvidos/ajustados.
- Detalhes e snippet Luau de referência: `docs/vault/50_Memoria_e_Decisoes/ADR-006 - Audio Sem Sons Irritantes (Pitch Aleatorio 0.92-1.08).md` e `AGENTS.md` §8. A memória do projeto (`memory-graph`) guarda a entidade `Politica de Audio (ADR-006)`.

## 4. Automação diária (Task Scheduler + OpenCode Automations)

- **Windows Task Scheduler (primário):** tarefa **`AetherForge-SFXMint-Daily`**, diária às **21:05** no fuso local (`-03:00`, `E. South America Standard Time`; 5 min após o reset 21:00 BRT), com `-StartWhenAvailable` e `ExecutionTimeLimit=PT15M`.
  - Ação: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\Projetos\NOME-DO-JOGO\tools\sfxmint_daily.ps1"`.
  - O script lê `SFXMINT_API_KEY` do ambiente (User) sem imprimir, roda `--status --quiet`; se 15/15, grava `COMPLETO (15/15)` em `assets/sfx/sfxmint_daily.log` e **desregistra a própria tarefa**; senão executa `--baixar --quiet`, grava data/hora + saída no log (ignorado pelo Git) e roda `python tools/atualizar_vault.py` se baixou arquivo novo. **Nunca commita.**
  - Teste seguro sem consumir cota: `powershell -ExecutionPolicy Bypass -File tools/sfxmint_daily.ps1 -DryRun` (imprime `DRYRUN - sem download | SFXMint: X/15 prontos | faltam Y/15 | reset ...`).
  - Conferir sem rodar: `Get-ScheduledTask -TaskName AetherForge-SFXMint-Daily | Format-List State,NextRunTime,TaskName`.
- **OpenCode Automations:** já existe a automação ativa **`Verificação diária de gates (verify.ps1)`** às 09:00 (`America/Sao_Paulo`, cron `0 9 * * *`). **Não duplicar** a coleta SFXMint no Automation: a tarefa do Windows roda sem tokens e com o app fechado.
- **Estado atual:** 3/15 prontos; faltam 12; a próxima execução ocorrerá após o reset (00:00 UTC = 21:00 BRT), às 21:05 BRT. **Não rodar `--baixar` manualmente hoje** (a cota de 3/dia já foi gasta).

## 5. Sons curados (`assets/sfx/manifesto_sfx.json`)

Status de download: ✅ baixado (`arquivo_baixado: true`) · ⏳ pendente (`false`). Todos com `roblox_asset_id: ""` até upload real.

| Evento | Slug SFXMint | Formato | Duração | Volume | Fit | Download |
|---|---|---|---|---:|---|---|
| `ui_click` | `ui-click-57` | ogg | 0,915 s | 0,45 | full/exact | ✅ |
| `ui_toggle` | `ui-toggle-09` | ogg | 0,140 s | 0,50 | closest/exact | ✅ |
| `ui_notify` | `futuristic-ui-button-chime-01` | ogg | 1,045 s | 0,50 | closest/partial | ✅ |
| `ui_success` | `feedback-success-67` | ogg | 0,430 s | 0,55 | closest/partial | ⏳ |
| `ui_error` | `feedback-error-76` | mp3 | 0,344 s | 0,50 | closest/partial | ⏳ |
| `ui_select` | `ui-menu-09` | ogg | 0,925 s | 0,45 | closest/partial | ⏳ |
| `mine_hit` | `rock-crumbling-03` | mp3 | 0,425 s | 0,55 | closest/partial | ⏳ |
| `egg_shake` | `spray-paint-06` | mp3 | 1,490 s | 0,50 | closest/partial (aproximação; ouvir antes) | ⏳ |
| `egg_hatch` | `egg-crack-09` | mp3 | 1,572 s | 0,60 | closest/partial | ⏳ |
| `roulette_tick` | `prize-wheel-spin-11` | mp3 | 0,384 s | 0,40 | full/exact | ⏳ |
| `roulette_win` | `casino-jackpot-chime-04` | mp3 | 2,210 s | 0,60 | closest/partial | ⏳ |
| `fusion_complete` | `magic-buff-01` | mp3 | 1,894 s | 0,60 | closest/partial | ⏳ |
| `rebirth_fanfare` | `feedback-achievement-39` | ogg | 0,910 s | 0,65 | closest/partial | ⏳ |
| `sell_coins` | `office-cash-register-13` | ogg | 1,185 s | 0,50 | closest/partial | ⏳ |
| `potion_use` | `magic-sparkle-21` | mp3 | 1,473 s | 0,50 | closest/partial | ⏳ |

Cada entrada guarda ainda `id_sfxmint` (`sfxmint:<slug>`), `sfxmint_url`, página original, descrição, licença, duração original, formatos disponíveis, `arquivo_local`, `arquivo_baixado` e `pitch_range` (quando aplicável). Ouça os `closest/partial` antes de aprovar; o `egg_shake` é o mais aproximado. Os áudios baixados ficam em `assets/sfx/<evento>.<ext>` e **são ignorados pelo Git**.

## 6. Subir para o Roblox (Open Cloud Assets API)

Roblox official docs: `https://create.roblox.com/docs/cloud/open-cloud/usage-assets`. O script `tools/subir_sfx_roblox.py` usa `assets/v1/assets` (beta) com `x-api-key` lida do `.env`/ambiente (`ROBLOX_OPEN_CLOUD_API_KEY`, `ROBLOX_CREATOR_USER_ID` ou `ROBLOX_CREATOR_GROUP_ID`), envia `request` JSON + `fileContent` (`audio/ogg`, `audio/mpeg`, `audio/wav`, `audio/flac`), consulta a operação e grava `roblox_asset_id` + `roblox_content_id` (`rbxassetid://<id>`) no manifesto.

**Seguro por padrão:** sem `--confirmar` é só dry-run; nada é enviado nem nesta rodada.

```powershell
python tools/subir_sfx_roblox.py                    # mostra o plano, não envia nada
python tools/subir_sfx_roblox.py --confirmar        # envia de verdade (somente com aprovação)
python tools/subir_sfx_roblox.py --evento ui_click --confirmar
python tools/subir_sfx_roblox.py --reenviar --confirmar
```

Regras e limites:
- Upload cria **asset permanente** (não dá para apagar via API; apenas pelo Creator Dashboard).
- Áudio até 7 minutos; `.mp3`, `.ogg`, `.wav`, `.flac`.
- Limite mensal: **100 uploads** em conta verificada por ID; **10 uploads** sem verificação. O kit tem 15 sons.
- O asset entra em moderação/processamento; a operação pode levar alguns instantes.
- A chave Open Cloud precisa das permissões de Assets (Add assets / Read / Write) e o endpoint é beta — confira as docs antes de rodar.
- Enviar só depois de baixar, ouvir e aprovar; nunca inventar `rbxassetid://`.

### Alternativa manual (Asset Manager)

1. Creator Dashboard → `Development Items` / `Assets` → `Audio` → Upload (ou Studio → Asset Manager → Bulk Import).
2. Envie os arquivos baixados de `assets/sfx/`; aguarde moderação.
3. Copie cada ID real e preencha `roblox_asset_id` (e `roblox_content_id`) no `manifesto_sfx.json` ou diretamente na fiação futura.

## 7. Fiação futura no jogo (fora desta entrega)

- Hoje `src/client/Sons.luau` usa apenas `rbxasset://sounds/...` locais, com volumes/velocidades próprios (`Clique`, `Abrir`, `Fechar`, `Impacto`, `Quebra`, `Venda`, `Premio`, `Rebirth`, `Erro`) em 2 canais alternados; 9 eventos do manifesto ainda não estão ligados. Alguns `tocar("...")` usam chaves inexistentes (no-op silencioso) e o pitch dinâmico de combo em `GameServer.luau:586` não tem `SoundId`.
- Só depois de baixar os 12 restantes, ouvir, subir e ter IDs reais: adicionar novos sons/IDs em `Sons.luau` (ex.: `rbxassetid://<id_real>`) mantendo os fallbacks atuais, aplicar a política ADR-006 (pitch 0.92–1.08 em hit/footstep/pickup, cooldown e limite de vozes), rodar `tools/ci/verify.ps1`, Play MCP com `MessageError = 0` e auditar em desktop/mobile.
- Eventos-alvo: UI (`ui_click`, `ui_toggle`, `ui_notify`, `ui_success`, `ui_error`, `ui_select`) e gameplay (`mine_hit`, `egg_shake`, `egg_hatch`, `roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`).
- Nunca commitar IDs fictícios, áudios ou logs nem trocar sons aprovados sem teste auditivo.
