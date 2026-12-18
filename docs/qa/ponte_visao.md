# Ponte de Visão (API externa) — QA textual

Ponte 100% textual: captura PNG em arquivo, envia para API de visão, imprime só diagnóstico em texto/JSON.
Sem Ollama, sem localhost, sem Pillow/NumPy, sem libs extras (somente stdlib Python).

## 1) Variáveis de ambiente (PowerShell)

Gemini:
```powershell
$env:VISION_API_KEY = "SUA_CHAVE"
$env:VISION_MODEL = "SEU_MODELO_DE_VISAO"
# opcional:
# $env:VISION_URL = "https://generativelanguage.googleapis.com/v1beta/models/SEU_MODELO:generateContent"
```

OpenAI-compatível:
```powershell
$env:VISION_API_KEY = "SUA_CHAVE"
$env:VISION_MODEL = "SEU_MODELO_DE_VISAO"
$env:VISION_URL = "https://api.openai.com/v1/chat/completions"
```

## 2) Captura/salvamento (regra)

- Salvar PNGs em `debug_screenshots/etapa_b/`.
- Não retornar imagem inline/base64 ao agente.
- O script de captura do projeto salva em `.opencode/screenshots/...`; copie o PNG para `debug_screenshots/etapa_b/` quando for auditar por API.

## 3) Rodar diagnóstico por API

```powershell
python tools/analisar_print.py --imagem debug_screenshots/etapa_b/1280x720.png --foco "HUD PC 1280x720: top bar, mochila, botoes, PlayerList, hotbar" --provedor gemini
python tools/analisar_print.py --imagem debug_screenshots/etapa_b/844x390.png --foco "Mobile 844x390: safe areas topo esquerdo, thumbstick 170x170, pulo 150x150, loja/roleta" --provedor gemini
python tools/analisar_print.py --imagem debug_screenshots/etapa_b/667x375.png --foco "Mobile 667x375: truncamento, sobreposicao, roleta/loja/pets/runas" --provedor gemini
```

Saída: texto/JSON no stdout (sem base64/chave).

## 4) Auditoria textual no Play (Roblox Studio)

Execute `tools/qa/auditar_hud.luau` no Play (Command Bar ou MCP `Roblox_Studio` execute_luau).
Ele imprime JSON entre `[HUD_AUDIT_JSON_BEGIN]` e `[HUD_AUDIT_JSON_END]` com:
- `ViewportSize`, `GuiInset`, `SafeArea`
- `TouchEnabled/KeyboardEnabled/MouseEnabled`
- elementos fora da tela/safe area
- `TextFits == false` (truncados)
- overlaps de elementos interativos
- invasões das zonas mobile (topo esquerdo nativo, inferior esquerdo 170x170, inferior direito 150x150)

## 5) Critério

- Corrigir itens `critico` e `alto` antes de concluir.
- Registrar apenas o que foi realmente validado (sem inventar teste visual).
