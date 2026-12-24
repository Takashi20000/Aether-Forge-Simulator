--!strict
-- Efeitos de tela e mundo: números 3D, crítico, tremor, swing e eclosão.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Preferencias = require(script.Parent.Preferencias)

local Effects = {}
local gui: ScreenGui
local jogador = Players.LocalPlayer

function Effects.iniciar()
	gui = Instance.new("ScreenGui")
	gui.Name = "AetherFx"
	gui.ResetOnSpawn = false
	gui.Parent = jogador:WaitForChild("PlayerGui")
	-- Câmera levemente mais aberta, com intro suave de FOV.
	local cam = workspace.CurrentCamera
	if cam then
		cam.FieldOfView = 78
		TweenService
			:Create(cam, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = 72 })
			:Play()
	end
end

-- Explosão de partículas num ponto do mundo (usada na venda da forja).
function Effects.burst(pos: Vector3, cor: Color3)
	if not Preferencias.Particulas then
		return
	end
	local parte = Instance.new("Part")
	parte.Anchored, parte.CanCollide, parte.CanTouch, parte.CanQuery, parte.Transparency, parte.Size =
		true, false, false, false, 1, Vector3.new(0.2, 0.2, 0.2)
	parte.Position = pos
	parte.Parent = workspace
	local p = Instance.new("ParticleEmitter")
	p.Color = ColorSequence.new(cor)
	p.Rate = 0
	p.Lifetime = NumberRange.new(0.4, 0.9)
	p.Speed = NumberRange.new(8, 16)
	p.SpreadAngle = Vector2.new(180, 180)
	p.Size = NumberSequence.new(0.6)
	p.Parent = parte
	p:Emit(40)
	task.delay(1, function()
		parte:Destroy()
	end)
end

-- Texto flutuante na tela (venda, ouro etc.).
function Effects.flutuante(carga: any)
	if not Preferencias.Popups then
		return
	end
	local texto = if type(carga) == "table" then carga.Texto else tostring(carga)
	-- Venda de ouro: faísca dourada no ponto da forja.
	if type(carga) == "table" and typeof(carga.Posicao) == "Vector3" and string.find(texto, "Ouro") then
		Effects.burst(carga.Posicao, Color3.fromRGB(255, 205, 90))
	end
	local l = Instance.new("TextLabel")
	l.Size, l.Position, l.BackgroundTransparency, l.Text, l.TextColor3, l.TextSize, l.Font, l.TextStrokeTransparency, l.Parent =
		UDim2.new(0, 300, 0, 40),
		UDim2.new(0.5, -150, 0.42, 0),
		1,
		texto,
		Color3.fromRGB(255, 220, 110),
		22,
		Enum.Font.GothamBold,
		0.3,
		gui
	local t =
		TweenService:Create(l, TweenInfo.new(1.1), { Position = UDim2.new(0.5, -150, 0.31, 0), TextTransparency = 1 })
	t:Play()
	t.Completed:Connect(function()
		l:Destroy()
	end)
end

-- Pop-up 3D no ponto de impacto: BillboardGui que sobe e desaparece.
function Effects.popup3d(carga: any)
	if not Preferencias.Popups then
		return
	end
	local texto = if type(carga) == "table" then carga.Texto else tostring(carga)
	local pos = type(carga) == "table" and carga.Posicao or jogador.Character.HumanoidRootPart.Position
	local critico = type(carga) == "table" and carga.Combo and carga.Combo > 1 or false
	local parte = Instance.new("Part")
	parte.Shape, parte.Size, parte.Transparency, parte.CanCollide, parte.Anchored, parte.Position, parte.Parent =
		Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2), 1, false, true, pos, workspace
	local bg = Instance.new("BillboardGui")
	bg.Size, bg.StudsOffset, bg.AlwaysOnTop = UDim2.new(0, 300, 0, 70), Vector3.new(0, 3, 0), true
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency, label.Text, label.TextColor3, label.TextSize, label.Font, label.TextStrokeTransparency, label.Parent =
		UDim2.new(1, 0, 1, 0),
		1,
		texto,
		critico and Color3.fromRGB(255, 215, 80) or Color3.new(1, 1, 1),
		26,
		Enum.Font.GothamBold,
		0.4,
		bg
	bg.Parent = parte
	local t = TweenService:Create(bg, TweenInfo.new(0.9), { StudsOffset = Vector3.new(0, 9, 0) })
	t:Play()
	TweenService:Create(label, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
	t.Completed:Connect(function()
		parte:Destroy()
	end)
end

-- Tremor leve de câmera.
function Effects.shake()
	if not Preferencias.Tremor then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local original = cam.CFrame
	local conexao
	conexao = RunService.RenderStepped:Connect(function()
		cam.CFrame = original * CFrame.new(math.random(-3, 3) / 10, math.random(-3, 3) / 10, 0)
	end)
	task.delay(0.16, function()
		conexao:Disconnect()
		cam.CFrame = original
	end)
end

-- Balanço da ferramenta na mão, sem AnimationId externo.
function Effects.swing()
	local personagem = jogador.Character
	if not personagem then
		return
	end
	local tool = personagem:FindFirstChildOfClass("Tool") or jogador.Backpack:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart?
	if not handle then
		return
	end
	local original = handle.CFrame
	local alvo = original * CFrame.Angles(math.rad(-35), math.rad(12), 0)
	TweenService:Create(handle, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = alvo })
		:Play()
	task.delay(0.12, function()
		TweenService:Create(handle, TweenInfo.new(0.16, Enum.EasingStyle.Back), { CFrame = original }):Play()
	end)
end

-- Crítico: pop-up dourado, tremor e destaque do combo.
function Effects.critico(carga: any)
	Effects.popup3d(carga)
	Effects.shake()
	local combo = type(carga) == "table" and carga.Combo or 0
	if combo > 1 and Preferencias.Popups then
		local l = Instance.new("TextLabel")
		l.Size, l.Position, l.BackgroundTransparency, l.Text, l.TextColor3, l.TextSize, l.Font, l.TextStrokeTransparency, l.Parent =
			UDim2.new(0, 300, 0, 50),
			UDim2.new(0.5, -150, 0.24, 0),
			1,
			"COMBO x" .. combo,
			Color3.fromRGB(255, 160, 70),
			26,
			Enum.Font.GothamBold,
			0.4,
			gui
		TweenService:Create(l, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		task.delay(0.9, function()
			l:Destroy()
		end)
	end
end

-- Rótulo auxiliar das janelas de eclosão.
local function rotuloLocal(pai: Instance, texto: string, pos: UDim2, cor: Color3, tamanho: number)
	local l = Instance.new("TextLabel")
	l.Size, l.Position, l.BackgroundTransparency, l.Text, l.TextColor3, l.TextSize, l.Font, l.Parent =
		UDim2.new(1, -20, 0, 34), pos, 1, texto, cor, tamanho, Enum.Font.GothamBold, pai
end

-- Eclosão do ovo com nome e raridade do pet.
function Effects.eclosao(d: { [string]: any })
	local painel = Instance.new("Frame")
	painel.Size, painel.Position, painel.BackgroundColor3, painel.BackgroundTransparency, painel.Parent =
		UDim2.new(0, 380, 0, 120), UDim2.new(0.5, -190, 0.38, 0), Color3.fromRGB(20, 24, 36), 0.2, gui
	rotuloLocal(painel, "OVO ABERTO!", UDim2.new(0, 10, 0, 10), Color3.fromRGB(255, 230, 130), 24)
	rotuloLocal(painel, d.Nome .. " (" .. d.Raridade .. ")", UDim2.new(0, 10, 0, 48), Color3.new(1, 1, 1), 24)
	painel.Size = UDim2.new(0, 20, 0, 20)
	-- Flash quente cobrindo a tela antes do painel abrir (respeita Partículas).
	if Preferencias.Particulas then
		local flash = Instance.new("Frame")
		flash.Size, flash.Position, flash.BackgroundColor3, flash.BackgroundTransparency, flash.BorderSizePixel =
			UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), Color3.fromRGB(255, 240, 180), 0.2, 0
		flash.ZIndex = 50
		flash.Parent = gui
		TweenService:Create(flash, TweenInfo.new(0.5, Enum.EasingStyle.Quart), {
			BackgroundTransparency = 1,
		}):Play()
		task.delay(0.6, function()
			flash:Destroy()
		end)
	end
	TweenService:Create(
		painel,
		TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.new(0, 380, 0, 120) }
	):Play()
	task.delay(2, function()
		local t = TweenService:Create(painel, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
		t:Play()
		t.Completed:Connect(function()
			painel:Destroy()
		end)
	end)
end

-- Aviso de evolução de gear, fusão ou rebirth.
function Effects.evolucao(nome: string)
	local l = Instance.new("TextLabel")
	l.Size, l.Position, l.BackgroundTransparency, l.Text, l.TextColor3, l.TextSize, l.Font, l.TextStrokeTransparency, l.Parent =
		UDim2.new(0, 620, 0, 70),
		UDim2.new(0.5, -310, 0.28, 0),
		1,
		nome,
		Color3.fromRGB(160, 240, 255),
		28,
		Enum.Font.GothamBold,
		0.3,
		gui
	TweenService:Create(l, TweenInfo.new(1.8), { TextTransparency = 1 }):Play()
	task.delay(1.9, function()
		l:Destroy()
	end)
end

return Effects
