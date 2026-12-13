# Handoff — Publish automático na Roblox + fila do Gemini corrigida

**Data:** 2026-12-13 · **Agente:** 01-orquestrador · **Branch:** `main`
**Versão do jogo:** `2.4.0` · **Publish:** **versão 174** (place `109182943303424`, universe `10780483876`)

## 1. Objetivo

1. Fazer a fila de ícones funcionar na interface atual do `gemini.google.com/app` em português.
2. Automatizar o **Publish** do place no fim de cada sessão usando a Open Cloud (Place Management),
   eliminando a pendência manual que vinha desde a v2.3.0.

## 2. Arquivos

| Arquivo | Mudança |
|---|---|
| `tools/gemini_auto_fila.js` | Regenerado: modo **Imagens**, prefixo `Generate a 2D image: `, injeção via `execCommand("insertText")` + `InputEvent`, envio por clique com fallback `Enter`, contagem de imagens grandes, download nativo com fallback `fetch`/`canvas` |
| `tools/pipeline_icones_gemini.py` | `MODELO_JS` substituído (fonte do JS); `--modo gerar-js` inalterado em assinatura |
| `tools/publicar_roblox.py` | **Novo.** `rojo build -o build.rbxl` + `POST /universes/v1/{universe}/places/{place}/versions?versionType=Published` |
| `.env.example` | `ROBLOX_UNIVERSE_ID`, `ROBLOX_PLACE_ID` e nota dos escopos (`asset:write` e Place Management) |
| `.gitignore` | `/build.rbxl` explícito (já coberto por `*.rbxl`) |
| `AGENTS.md` | Regra 5: `git commit` → `python tools/publicar_roblox.py` → `git push` |

## 3. Fila do Gemini — pontos que estavam quebrados

| Problema | Correção |
|---|---|
| O Gemini respondia em texto em vez de gerar imagem | `ativarModoImagem()` clica em **Imagens** na barra lateral ou em `+` → **Criar imagem**; cada prompt sai com `Generate a 2D image: ` |
| O botão de envio não aparecia (ficava o microfone) | Injeção por `execCommand("insertText")` + `dispatchEvent(new InputEvent("input", …))` |
| Campo de prompt não encontrado | Seletores em cascata: `div[contenteditable="true"][role="textbox"]`, `rich-textarea [contenteditable="true"]`, `[aria-label*="Peça ao Gemini"]`, `.ql-editor`, `div[contenteditable]` |
| Envio por Enter não funcionava | Clique no botão (`aria-label` Enviar/Send, `.send-button`, `button > mat-icon[fonticon="send"]`) com fallback `KeyboardEvent("keydown", {key:"Enter", keyCode:13, bubbles:true})` |
| Confundia imagem antiga com a nova | Conta imagens grandes antes do envio (`naturalWidth >= 256 || altura >= 200`, sem avatares) e espera o total aumentar |
| Download sem nome previsível | Botão nativo primeiro; fallback `data:` → `fetch` → `canvas.toBlob` com `<a download="01_Ouro.png">` |

## 4. Publicação

```
[env] universeId descoberto pelo place 109182943303424: 10780483876
[build] OK build.rbxl (285.5 KB)
[cloud] POST https://apis.roblox.com/universes/v1/10780483876/places/109182943303424/versions?versionType=Published
[cloud] HTTP 200
PUBLICADO: versao 174
```

- `ROBLOX_PLACE_ID` é o único campo obrigatório no `.env`; o `universeId` é resolvido pelo endpoint
  público `GET /universes/v1/places/{placeId}/universe`.
- Códigos de saída: `0` publicado, `1` falha de build/rede/API, `2` configuração incompleta.
- Flags: `--sem-build`, `--arquivo <caminho>` e `--seco` (valida e mostra a URL sem publicar).

## 5. Verificação

| Teste | Resultado |
|---|---|
| `node --check tools/gemini_auto_fila.js` | OK (exit 0) |
| Entradas na fila gerada | 54 |
| `python tools/publicar_roblox.py` sem place id | exit 2 + instruções |
| `python tools/publicar_roblox.py --seco` | build + URL, sem enviar |
| `python tools/publicar_roblox.py` | **HTTP 200, versão 174** |
| `verify.ps1` | **5/5** (selene 0/0, stylua, luau-lsp 0/0, sourcemap, rojo build) |
| `verificar_handoff.ps1` | HANDOFF OK |
| `git check-ignore build.rbxl` | ignorado |

## 6. Pendências

1. Rodar a fila do Gemini (54 artes) e `--modo upload-pendentes` para preencher o `IconsConfig`.
2. Trocar os emojis/`Frame`s restantes da auditoria de 72 itens por `ImageLabel` do `IconsConfig`.
