# 2026-12-13 — Publish Automático e Fila do Gemini Corrigida

## Prompt (resumo fiel)

> "Atue como Engenheiro de Ferramentas e Automação: (1) corrija `tools/gemini_auto_fila.js` e o
> gerador em `tools/pipeline_icones_gemini.py` para a interface atual do Gemini em português —
> ativar modo Imagens, injetar em `<rich-textarea>` com `execCommand('insertText')` + `InputEvent`,
> enviar por clique com fallback `Enter`, detectar a imagem nova e baixar pelo botão nativo com
> fallback `fetch`/`canvas.toBlob`; (2) crie `tools/publicar_roblox.py` com Place Management para
> publicar via `POST /universes/v1/{universe}/places/{place}/versions?versionType=Published`,
> atualizando `.env.example` e `AGENTS.md`; (3) valide com `node --check` e `verify.ps1` e feche
> com commit e push."

## Antes / depois

| Item | Antes | Depois |
|---|---|---|
| Modo | prompt no chat padrão (texto) | clica em **Imagens** / `+` → **Criar imagem** e prefixa `Generate a 2D image: ` |
| Injeção | `textContent` + `InputEvent` | `execCommand("insertText")` **e** `InputEvent` (faz aparecer o botão Enviar) |
| Envio | só clique | clique em `aria-label`/`.send-button`/`mat-icon[fonticon="send"]`, fallback `Enter` |
| Detecção | `<img>` qualquer na última resposta | conta imagens grandes antes e espera aumentar + botão de parar sumir |
| Download | botão nativo e `fetch` | nativo → `data:` → `fetch` → `canvas.toBlob`, sempre com o nome do manifesto no fallback |
| Publish | manual no Studio | `python tools/publicar_roblox.py` (Open Cloud) |

## Resultado

- Fila regenerada com 54 prompts e `node --check` OK.
- **Publish real: versão 174** no place `109182943303424` (universe `10780483876`), HTTP 200.
- `verify.ps1` 5/5 e `HANDOFF OK`.
- `AGENTS.md` passou a exigir `git commit` → `python tools/publicar_roblox.py` → `git push`.

## Detalhes que valem lembrar

- O `universeId` é descoberto por `GET /universes/v1/places/{placeId}/universe` — o `.env` só
  precisa do `ROBLOX_PLACE_ID`.
- A chave precisa do escopo de **Place Management** (`universe-places:write`); só `asset:write`
  publica ícones, não o place.
- O botão nativo do Gemini baixa com nome próprio do serviço; o vigia Python casa o PNG com a
  próxima arte pendente, então a fila nunca perde o vínculo.
