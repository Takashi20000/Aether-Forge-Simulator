# assets/sfx — kit de audio do Aether Forge (SFXMint, CC0 1.0)

- `manifesto_sfx.json` (versionado): catalogo curado dos 15 eventos de UI e gameplay com slug real, origem SFXMint, URL, duracao, volume sugerido e campos `roblox_asset_id: ""`.
- Audios baixados (`*.mp3`, `*.ogg`, `*.wav`, `*.flac`) sao **locais e ignorados pelo Git** (ver `.gitignore`).
- Nenhum binario foi baixado ainda: a conta exige chave gratuita (`SFXMINT_API_KEY`) e o ambiente atual nao tem a chave configurada.

## Comandos

```powershell
# 1. Configurar a chave gratuita (criar em https://sfxmint.com/dashboard/keys)
[Environment]::SetEnvironmentVariable("SFXMINT_API_KEY", "<sua-chave>", "User")

# 2. Conferir estado e baixar (3 downloads por dia; lote completo leva ~5 dias ou usa creditos)
python tools/sfxmint_fetch.py --estado
python tools/sfxmint_fetch.py --baixar

# 3. Dry-run do upload para o Roblox (nada e enviado sem --confirmar)
python tools/subir_sfx_roblox.py
```

Guia completo, tabela de sons e fluxo de upload: `docs/tooling/pipeline-sfxmint.md`.
