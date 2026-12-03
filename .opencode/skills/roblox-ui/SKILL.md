---
name: Roblox UI Responsiva
description: HUD legível e responsiva para PC, console e mobile, com auditoria matemática de colisão
---

# HUD & UI responsiva

Use este skill ao criar, mover ou redimensionar qualquer elemento de interface.

## Base de layout

| Necessidade | Solução |
|---|---|
| Escalar em telas diferentes | `UIScale` + `UIAspectRatioConstraint` |
| Texto legível | `TextScaled` + `UITextSizeConstraint` (Min/Max) |
| Safe area / notch | `GuiService:GetGuiInset()`; `ScreenGui.IgnoreGuiInset` só quando necessário |
| Inventário | `UIGridLayout` + `ScrollingFrame.AutomaticCanvasSize` |
| Espaçamento consistente | `UIListLayout` + `UIPadding` |
| Bordas | `UICorner` + `UIStroke` |
| Agrupar transparência | `CanvasGroup` com moderação |

## Zonas proibidas

- **PlayerList nativa:** canto superior direito (`X > ViewportSize.X - 220` e `Y < 160`).
- **Hotbar:** faixa inferior (`Y + Altura > ViewportSize.Y - 90`).
- Botões de ação vão para o canto inferior direito, acima da hotbar.
- Nada de painel cortado em 1280×720, 1920×1080 e 2340×1080 (mobile).

## Performance

- Contadores a ~10 Hz (`task.wait(0.1)` ou acumulador), nunca em `RenderStepped`.
- Não anime dezenas de `TextLabel`; agrupe em `CanvasGroup` ou atualize só o que mudou.
- Evite transparência profunda (custo de overdraw no mobile).
- Faça pool de cards de pet em vez de criar/destruir a cada atualização.
- `ViewportFrame` sempre com `CurrentCamera` própria; enquadre por `GetBoundingBox()`.

## Enquadramento de ViewportFrame

```lua
local cf, size = model:GetBoundingBox()
local cam = Instance.new("Camera")
cam.CFrame = CFrame.lookAt(
    cf.Position + Vector3.new(size.X * 0.45, size.Y * 0.25, size.Magnitude * 1.45),
    cf.Position
)
viewport.CurrentCamera = cam
```

## Auditoria matemática (obrigatória)

No Play, via `execute_luau`:

```lua
local vp = workspace.CurrentCamera.ViewportSize
for _, obj in ipairs(player.PlayerGui:GetDescendants()) do
    if obj:IsA("GuiObject") and obj.Visible and obj.AbsoluteSize.Magnitude > 0 then
        local x, y = obj.AbsolutePosition.X, obj.AbsolutePosition.Y
        local w, h = obj.AbsoluteSize.X, obj.AbsoluteSize.Y
        if x + w > vp.X - 220 and y < 160 then
            print("[HUD ERRO] PlayerList :: " .. obj:GetFullName())
        end
        if y + h > vp.Y - 90 then
            print("[HUD ERRO] Hotbar :: " .. obj:GetFullName())
        end
    end
end
print("[HUD OK]")
```

## Checklist visual

1. Nenhum texto cortado ou sobreposto.
2. Todos os botões têm alvo de toque ≥ 44 px.
3. Cores vêm de `UiTheme`; ícones de `UiIcons`.
4. Fechar/abrir janelas não deixa estado preso.
5. Screenshot antes/depois anexado ao laudo do QA.
