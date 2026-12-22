# Pipeline SFXMint → áudio do Aether Forge

Status desta rodada: **MCP remoto sem chave configurado e busca real validada**; 15 sons curados (UI + gameplay) gravados em `assets/sfx/manifesto_sfx.json`. **Nenhum arquivo de áudio foi baixado**: download exige chave gratuita (`SFXMINT_API_KEY`), que não está configurada neste ambiente. Nenhum `rbxassetid://` falso foi gerado, nenhum código do jogo foi alterado e a v263 segue intacta.

Fontes oficiais verificadas:
- `https://sfxmint.com` e `https://sfxmint.com/for-ai`
- `https://sfxmint.com/api/docs` e `https://sfxmint.com/api/openapi.json`
- MCP remoto (Streamable HTTP): `https://sfxmint.com/mcp` (servidor `sfxmint` v1.13.0, protocolo MCP `2025-06-18`)
- Chave gratuita: `https://sfxmint.com/dashboard/keys`
- Licença: **CC0 1.0** (sem exigência de atribuição; registramos a origem por rastreabilidade).

Limites oficiais: sem chave, busca semântica funciona (20 lookups/dia por rede) mas **não há download**. Com chave gratuita: 100 chamadas/dia, **3 downloads diferentes/dia** (site + API somados), até 10/mês via API/MCP. `429` deve ser respeitado (não repetir de outro IP). O script já faz fallback sem proxy local em caso de `403`.

## 1. MCP configurado

### OpenCode (`~/.config/opencode/opencode.json`)

```json
"sfxmint": {
  "type": "remote",
  "url": "https://sfxmint.com/mcp"
}
```

### Claude Code

```powershell
claude mcp add --scope user --transport http sfxmint https://sfxmint.com/mcp
```

O MCP fica **keyless** para busca/consulta; downloads são feitos pelo script Python lendo a chave do ambiente. Se quiser usar ferramentas de download pelo MCP no futuro, configure o header via variável de ambiente no seu cliente em vez de gravar segredo em JSON versionado.

## 2. Configurar a chave (ação manual)

1. Crie a chave gratuita em `https://sfxmint.com/dashboard/keys` (sem cartão).
2. No PowerShell (variável de usuário, fica disponível em novos terminais):

```powershell
[Environment]::SetEnvironmentVariable("SFXMINT_API_KEY", "<sua-chave>", "User")
```

Ou apenas na sessão atual:

```powershell
$env:SFXMINT_API_KEY = "<sua-chave>"
```

O script `tools/sfxmint_fetch.py` também lê o registro de ambiente do usuário no Windows e nunca imprime a chave.

## 3. Ferramenta `tools/sfxmint_fetch.py` (stdlib)

| Comando | Para que serve |
|---|---|
| `python tools/sfxmint_fetch.py --estado` | Mostra se a chave existe, se o manifesto existe e quais áudios locais existem |
| `python tools/sfxmint_fetch.py --testar-mcp` | Faz o handshake MCP e lista ferramentas (não consome lookup) |
| `python tools/sfxmint_fetch.py --curar` | Re-consulta os 15 eventos via `batch_search_sounds` (consome lookups; lote 1: 8 eventos, lote 2: 7) |
| `python tools/sfxmint_fetch.py --manifesto-local` | Regera o manifesto a partir da curadoria local (não consome rede) |
| `python tools/sfxmint_fetch.py --buscar "texto"` | Busca avulsa de candidatos |
| `python tools/sfxmint_fetch.py --baixar` | Baixa os arquivos do manifesto para `assets/sfx/` (exige chave; 3/dia) |
| `python tools/sfxmint_fetch.py --forcar` | Sobrescreve arquivos já baixados |

Formatos: `--formato auto` (padrão; usa o formato escolhido por evento, prefere OGG/MP3 disponível) ou `ogg`, `wav`, `mp3`.

Os candidatos brutos ficam em `debug_screenshots/tooling/` (ignorados pelo Git). Para trocar um som: edite o dicionário `SELECAO` em `tools/sfxmint_fetch.py` com outro slug real retornado por `--buscar`, rode `--manifesto-local` e depois `--baixar`.

## 4. Sons curados (`assets/sfx/manifesto_sfx.json`)

Todos com `arquivo_baixado: false` e `roblox_asset_id: ""` até haver chave + upload real.

| Evento | Slug SFXMint | Formato | Duração | Volume | Fit |
|---|---|---|---|---:|---|
| `ui_click` | `ui-click-57` | ogg | 0,915 s | 0,45 | full/exact |
| `ui_toggle` | `ui-toggle-09` | ogg | 0,140 s | 0,50 | closest/exact |
| `ui_notify` | `futuristic-ui-button-chime-01` | ogg | 1,045 s | 0,50 | closest/partial |
| `ui_success` | `feedback-success-67` | ogg | 0,430 s | 0,55 | closest/partial |
| `ui_error` | `feedback-error-76` | mp3 | 0,344 s | 0,50 | closest/partial |
| `ui_select` | `ui-menu-09` | ogg | 0,925 s | 0,45 | closest/partial |
| `mine_hit` | `rock-crumbling-03` | mp3 | 0,425 s | 0,55 | closest/partial |
| `egg_shake` | `spray-paint-06` | mp3 | 1,490 s | 0,50 | closest/partial (aproximação; ouvir antes) |
| `egg_hatch` | `egg-crack-09` | mp3 | 1,572 s | 0,60 | closest/partial |
| `roulette_tick` | `prize-wheel-spin-11` | mp3 | 0,384 s | 0,40 | full/exact |
| `roulette_win` | `casino-jackpot-chime-04` | mp3 | 2,210 s | 0,60 | closest/partial |
| `fusion_complete` | `magic-buff-01` | mp3 | 1,894 s | 0,60 | closest/partial |
| `rebirth_fanfare` | `feedback-achievement-39` | ogg | 0,910 s | 0,65 | closest/partial |
| `sell_coins` | `office-cash-register-13` | ogg | 1,185 s | 0,50 | closest/partial |
| `potion_use` | `magic-sparkle-21` | mp3 | 1,473 s | 0,50 | closest/partial |

Cada entrada guarda ainda `id_sfxmint` (`sfxmint:<slug>`), `sfxmint_url`, página original, descrição, licença, duração original e formatos disponíveis. Ouça os `closest/partial` antes de aprovar; o `egg_shake` é o mais aproximado.

## 5. Baixar os arquivos

```powershell
python tools/sfxmint_fetch.py --estado
python tools/sfxmint_fetch.py --baixar
```

- Com a chave configurada, o script baixa até o limite diário e marca `arquivo_baixado: true` em cada entrada concluída.
- O lote tem 15 sons; com 3 downloads/dia, são ~5 dias (ou créditos de download). O script pode ser reexecutado com segurança: pula o que já está baixado.
- Os áudios ficam em `assets/sfx/<evento>.<ext>` e são ignorados pelo Git; o manifesto versionado registra o caminho local.

## 6. Subir para o Roblox (Open Cloud Assets API)

Roblox official docs: `https://create.roblox.com/docs/cloud/open-cloud/usage-assets`. O script `tools/subir_sfx_roblox.py` usa `assets/v1/assets` (beta) com `x-api-key` lida do `.env`/ambiente (`ROBLOX_OPEN_CLOUD_API_KEY`, `ROBLOX_CREATOR_USER_ID` ou `ROBLOX_CREATOR_GROUP_ID`), envia `request` JSON + `fileContent` (`audio/ogg`, `audio/mpeg`, `audio/wav`, `audio/flac`), consulta a operação e grava `roblox_asset_id` + `roblox_content_id` (`rbxassetid://<id>`) no manifesto.

**Seguro por padrão:** sem `--confirmar` é só dry-run.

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
- Nada disso é executado nesta entrega de tooling.

### Alternativa manual (Asset Manager)

1. Creator Dashboard → `Development Items` / `Assets` → `Audio` → Upload (ou Studio → Asset Manager → Bulk Import).
2. Envie os arquivos baixados de `assets/sfx/`; aguarde moderação.
3. Copie cada ID real e preencha `roblox_asset_id` (e `roblox_content_id`) no `manifesto_sfx.json` ou diretamente na fiação futura.

## 7. Fiação futura no jogo (fora desta entrega)

- Hoje `src/client/Sons.luau` usa apenas `rbxasset://sounds/...` locais, com volumes/velocidades próprios (`Clique`, `Abrir`, `Fechar`, `Impacto`, `Quebra`, `Venda`, `Premio`, `Rebirth`, `Erro`) — a produção não quebra por falta de asset.
- Só depois de baixar, ouvir, subir e ter IDs reais: adicionar novos sons/IDs em `Sons.luau` (ex.: `rbxassetid://<id_real>`) mantendo os fallbacks atuais, rodar `verify.ps1`, Play MCP com `MessageError = 0` e auditar em desktop/mobile.
- Eventos-alvo desta rodada: UI (`ui_click`, `ui_toggle`, `ui_notify`, `ui_success`, `ui_error`, `ui_select`) e gameplay (`mine_hit`, `egg_shake`, `egg_hatch`, `roulette_tick`, `roulette_win`, `fusion_complete`, `rebirth_fanfare`, `sell_coins`, `potion_use`).
- Nunca commitar IDs fictícios nem trocar sons aprovados sem teste auditivo.
