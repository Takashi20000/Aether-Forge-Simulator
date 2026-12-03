# Contrato — MCP e isolamento de ferramentas

## Objetivo

Manter os servidores MCP configurados, mas **negar todas as ferramentas por padrão**. Cada agente recebe apenas o que precisa. Isso reduz contexto, evita ações acidentais e protege créditos de geração.

## Configuração global

`~/.config/opencode/opencode.json`:

```jsonc
{
  "mcp": {
    "servers": {
      "Roblox_Studio": { "type": "local", "command": ["cmd.exe", "/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"], "codemode": true },
      "blender": { "type": "local", "command": ["uvx", "blender-mcp"], "environment": { "BLENDER_HOST": "localhost", "BLENDER_PORT": "9876" }, "codemode": true }
    }
  },
  "permissions": [
    { "action": "Roblox_Studio_*", "resource": "*", "effect": "deny" },
    { "action": "blender_*", "resource": "*", "effect": "deny" },
    { "action": "generate_image", "resource": "*", "effect": "deny" },
    { "action": "generate_video", "resource": "*", "effect": "deny" }
  ]
}
```

Regras de agente são avaliadas **depois** das globais; por isso o `allow` no frontmatter do agente vence o `deny` global.

## Allowlist por agente

| Agente | MCP liberado |
|---|---|
| `01-orquestrador` | nenhum |
| `02-game-designer` | nenhum |
| `03-scripter-core` | nenhum |
| `04-scripter-gameplay` | nenhum |
| `05-modelador-blender` | `blender_get_addon_status`, `get_scene_info`, `execute_blender_code`, `look`, `search_assets`, `import_asset`, `disable_telemetry` |
| `06-builder-ambiente` | Studio: `list_roblox_studios`, `get_studio_state`, `inspect_instance`, `search_game_tree`, `execute_luau`, `screen_capture`, `start_stop_play`, `get_console_output`, `script_read`, `script_grep`, `script_search`, `wait_job_finished` |
| `07-designer-hud` | mesmas do 06 |
| `08-revisor-qa` | mesmas do 06, **sem** `save_place`, `multi_edit`, `insert_asset` |

## Negado em todos os agentes

`save_place`, `multi_edit`, `insert_asset`, `generate_mesh`, `generate_3d`, `generate_image`, `generate_video`, `generate_texture`, `generate_material`, `generate_scene`, `generate_avatar`, `generate_animation`, `upload_image`, `open_cloud_invoke`.

Geração de asset consome crédito e nunca deve acontecer sem pedido explícito do usuário.

## Como liberar algo temporariamente

1. Prefira dar a tarefa ao agente dono da ferramenta.
2. Se precisar no chat principal, adicione um `allow` no agente desejado em `.opencode/agents/*.md` e reinicie a sessão.
3. Nunca remova o `deny` global: ele é a rede de segurança.

## Sintomas e correções

| Sintoma | Causa | Correção |
|---|---|---|
| Ferramenta some do chat | `deny` global | usar o agente especialista ou liberar no frontmatter |
| `needs authentication` | OAuth pendente | `/mcps` → autenticar |
| Blender não conecta | addon parado | Blender → `N` → MCP for Blender → Start Server |
| Studio não lista | `mcp.bat` ausente | verificar `%LOCALAPPDATA%\Roblox\mcp.bat` |
