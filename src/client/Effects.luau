--!strict
-- Efeitos de tela: números flutuantes, eclosão e evolução de gear.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Effects = {}
local gui: ScreenGui
local jogador = Players.LocalPlayer

-- Cria a camada de efeitos acima da interface.
function Effects.iniciar()
	gui = Instance.new("ScreenGui")
	gui.Name = "AetherFx"
	gui.ResetOnSpawn = false
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

-- Texto que sobe e desaparece ao coletar ou vender.
function Effects.flutuante(texto: string)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0, 260, 0, 40)
	label.Position = UDim2.new(0.5, -130, 0.42, 0)
	label.BackgroundTransparency = 1
	label.Text = texto
	label.TextColor3 = Color3.fromRGB(255, 220, 110)
	label.TextSize = 22
	label.Font = Enum.Font.GothamBold
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	local tween = TweenService:Create(label, TweenInfo.new(1.1), {
		Position = UDim2.new(0.5, -130, 0.31, 0),
		TextTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		label:Destroy()
	end)
end

-- Painel curto de eclosão com o nome e a raridade do pet.
function Effects.eclosao(dados: { [string]: any })
	local painel = Instance.new("Frame")
	painel.Size = UDim2.new(0, 380, 0, 120)
	painel.Position = UDim2.new(0.5, -190, 0.38, 0)
	painel.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
	painel.BackgroundTransparency = 0.2
	painel.Parent = gui
	local titulo = Instance.new("TextLabel")
	titulo.Size = UDim2.new(1, -20, 0, 34)
	titulo.Position = UDim2.new(0, 10, 0, 10)
	titulo.BackgroundTransparency = 1
	titulo.Text = "OVO ABERTO!"
	titulo.TextColor3 = Color3.fromRGB(255, 230, 130)
	titulo.TextSize = 24
	titulo.Font = Enum.Font.GothamBold
	titulo.Parent = painel
	local nome = Instance.new("TextLabel")
	nome.Size = UDim2.new(1, -20, 0, 62)
	nome.Position = UDim2.new(0, 10, 0, 48)
	nome.BackgroundTransparency = 1
	nome.Text = dados.Nome .. "\n" .. dados.Raridade
	nome.TextColor3 = Color3.new(1, 1, 1)
	nome.TextSize = 24
	nome.TextScaled = true
	nome.Font = Enum.Font.GothamBold
	nome.Parent = painel
	painel.Size = UDim2.new(0, 20, 0, 20)
	TweenService:Create(painel, TweenInfo.new(0.35), { Size = UDim2.new(0, 380, 0, 120) }):Play()
	task.delay(2, function()
		local saida = TweenService:Create(painel, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
		saida:Play()
		saida.Completed:Connect(function() painel:Destroy() end)
	end)
end

-- Aviso grande ao evoluir o extrator.
function Effects.evolucao(nome: string)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0, 620, 0, 70)
	label.Position = UDim2.new(0.5, -310, 0.28, 0)
	label.BackgroundTransparency = 1
	label.Text = "GEAR EVOLUÍDO: " .. nome
	label.TextColor3 = Color3.fromRGB(160, 240, 255)
	label.TextSize = 28
	label.Font = Enum.Font.GothamBold
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	TweenService:Create(label, TweenInfo.new(1.8), { TextTransparency = 1 }):Play()
	task.delay(1.9, function() label:Destroy() end)
end

return Effects
