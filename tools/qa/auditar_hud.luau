--!strict
-- Auditoria textual de HUD/mobile para rodar no Play do Roblox Studio (Command Bar/MCP execute_luau).
-- Nao altera estado do jogo; apenas imprime JSON no Output.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
if not player then
	error("[HUD AUDIT] Sem LocalPlayer (rode em Play).")
end

local playerGui = player:FindFirstChildOfClass("PlayerGui")
if not playerGui then
	error("[HUD AUDIT] Sem PlayerGui.")
end

local camera = workspace.CurrentCamera
if not camera then
	error("[HUD AUDIT] Sem CurrentCamera.")
end

local vp = camera.ViewportSize
-- Fallback MCP/boot: Camera.ViewportSize pode vir 1x1; usa tamanho real do HUD.
if vp.X < 200 or vp.Y < 200 then
	local hud = playerGui:FindFirstChild("AetherHud")
	if hud and hud:IsA("ScreenGui") and hud.AbsoluteSize.X >= 200 and hud.AbsoluteSize.Y >= 200 then
		vp = hud.AbsoluteSize
	end
end
local inset = GuiService:GetGuiInset()
local safe = Rect.new(inset, vp - inset)
local safeW = math.max(0, safe.Max.X - safe.Min.X)
local safeH = math.max(0, safe.Max.Y - safe.Min.Y)

local zonas = {
	TopoEsquerdoNativo = { x = 0, y = 0, w = 180, h = 96 },
	ThumbstickInferiorEsquerdo = { x = 0, y = math.max(0, vp.Y - 170), w = 170, h = 170 },
	PuloInferiorDireito = { x = math.max(0, vp.X - 150), y = math.max(0, vp.Y - 150), w = 150, h = 150 },
}

local function overlap(a: { [string]: number }, b: { [string]: number }): boolean
	return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y
end

local function rectGui(obj: GuiObject): { [string]: number }
	local p = obj.AbsolutePosition
	local s = obj.AbsoluteSize
	return { x = p.X, y = p.Y, w = s.X, h = s.Y }
end

local foraTela = {}
local truncados = {}
local invasoes = {}
local interativos = {}
local totalVisiveis = 0

local function nomeCompleto(inst: Instance): string
	local ok, full = pcall(function()
		return inst:GetFullName()
	end)
	return if ok then full else inst.Name
end

local function ehInterativo(obj: GuiObject): boolean
	if obj:IsA("TextButton") or obj:IsA("ImageButton") then
		return true
	end
	-- pills/botoes customizados sem classe de botao
	if (obj:IsA("Frame") or obj:IsA("TextLabel")) and (obj.Active or obj:FindFirstChildOfClass("TextButton") ~= nil) then
		return true
	end
	return false
end

local function visivelDeFato(obj: GuiObject): boolean
	if not obj.Visible or obj.AbsoluteSize.Magnitude <= 0 then
		return false
	end
	local cur: Instance? = obj
	while cur do
		if cur:IsA("GuiObject") and not (cur :: GuiObject).Visible then
			return false
		end
		if cur:IsA("ScreenGui") and not (cur :: ScreenGui).Enabled then
			return false
		end
		if cur:IsA("BillboardGui") and not (cur :: BillboardGui).Enabled then
			return false
		end
		cur = cur.Parent
	end
	return true
end

for _, inst in ipairs(playerGui:GetDescendants()) do
	if not inst:IsA("GuiObject") then
		continue
	end
	local obj = inst :: GuiObject
	if not visivelDeFato(obj) then
		continue
	end
	-- ignora contornos invisiveis
	if obj:IsA("Frame") and obj.BackgroundTransparency >= 1 and #obj:GetChildren() == 0 then
		continue
	end

	totalVisiveis += 1
	local r = rectGui(obj)
	local nome = nomeCompleto(obj)
	local classe = obj.ClassName

	-- fora da safe area / fora da tela
	local margem = 2
	if r.x < safe.Min.X - margem
		or r.y < safe.Min.Y - margem
		or (r.x + r.w) > safe.Max.X + margem
		or (r.y + r.h) > safe.Max.Y + margem
	then
		table.insert(foraTela, {
			nome = nome,
			classe = classe,
			x = math.floor(r.x),
			y = math.floor(r.y),
			w = math.floor(r.w),
			h = math.floor(r.h),
		})
	end

	-- texto truncado/estouro
	if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
		local txt = obj :: TextLabel
		if txt.Text ~= "" and txt.TextFits == false then
			table.insert(truncados, {
				nome = nome,
				classe = classe,
				texto = string.sub(txt.Text, 1, 60),
				textBounds = { w = math.floor(txt.TextBounds.X), h = math.floor(txt.TextBounds.Y) },
				abs = { w = math.floor(r.w), h = math.floor(r.h) },
			})
		end
	end

	-- invasao de zonas mobile
	for zonaNome, z in pairs(zonas) do
		if overlap(r, z) then
			-- Heuristica: ignora barras de fundo fullscreen
			local fullscreen = r.w >= vp.X - 20 and r.h >= vp.Y - 20
			if not fullscreen then
				table.insert(invasoes, {
					zona = zonaNome,
					nome = nome,
					classe = classe,
					x = math.floor(r.x),
					y = math.floor(r.y),
					w = math.floor(r.w),
					h = math.floor(r.h),
				})
			end
		end
	end

	if ehInterativo(obj) and r.w >= 20 and r.h >= 16 then
		table.insert(interativos, {
			nome = nome,
			classe = classe,
			x = r.x,
			y = r.y,
			w = r.w,
			h = r.h,
			zindex = obj.ZIndex,
			screenGui = obj:FindFirstAncestorWhichIsA("ScreenGui") and obj:FindFirstAncestorWhichIsA("ScreenGui").Name or "",
		})
	end
end

local overlaps = {}
for i = 1, #interativos do
	for j = i + 1, #interativos do
		local a = interativos[i]
		local b = interativos[j]
		if a.screenGui == b.screenGui and overlap(a, b) then
			-- evita pares pai/filho obvios por nome
			if not string.find(b.nome, a.nome, 1, true) and not string.find(a.nome, b.nome, 1, true) then
				local interX = math.max(0, math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x))
				local interY = math.max(0, math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y))
				local area = interX * interY
				if area >= 36 then
					table.insert(overlaps, {
						a = a.nome,
						b = b.nome,
						area = math.floor(area),
						screenGui = a.screenGui,
					})
				end
			end
		end
	end
end

local relatorio = {
	ViewportSize = { X = vp.X, Y = vp.Y },
	GuiInset = { X = inset.X, Y = inset.Y },
	SafeArea = { W = math.floor(safeW), H = math.floor(safeH) },
	Input = {
		TouchEnabled = UserInputService.TouchEnabled,
		KeyboardEnabled = UserInputService.KeyboardEnabled,
		MouseEnabled = UserInputService.MouseEnabled,
	},
	TotalVisiveis = totalVisiveis,
	ForaDaTelaOuSafeArea = foraTela,
	TextosTruncados = truncados,
	InvasoesZonasMobile = invasoes,
	OverlapsInterativos = overlaps,
}

print("[HUD_AUDIT_JSON_BEGIN]")
print(HttpService:JSONEncode(relatorio))
print("[HUD_AUDIT_JSON_END]")
return relatorio
