--!strict
-- Substitui o balão padrão do Roblox por uma pílula dourada própria.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")
local UiTheme = require(script.Parent.Parent.UiTheme)

local Controller = {}

local DISTANCIA_ESTACAO = 12
local jogador = Players.LocalPlayer
local camada: ScreenGui? = nil
local ativo: BillboardGui? = nil
local promptAtivo: ProximityPrompt? = nil

-- Garante a camada (ScreenGui) que hospeda os balões dos prompts.
local function garantirCamada(): ScreenGui
	if camada and camada.Parent then
		return camada
	end
	local nova = Instance.new("ScreenGui")
	nova.Name = "AetherPromptGui"
	nova.ResetOnSpawn = false
	nova.IgnoreGuiInset = true
	nova.DisplayOrder = 50
	nova.Parent = jogador:WaitForChild("PlayerGui")
	camada = nova
	return nova
end

-- Ajusta o prompt: estilo próprio e distância curta, exceto cristais (Extrator).
local function configurar(prompt: ProximityPrompt)
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.RequiresLineOfSight = false
	-- Cristais precisam de 24 studs para o Extrator Etéreo; só reduz o resto.
	local pai = prompt.Parent
	local ehCristal = pai ~= nil and string.sub(pai.Name, 1, 7) == "Cristal"
	if not ehCristal then
		prompt.MaxActivationDistance = math.min(prompt.MaxActivationDistance, DISTANCIA_ESTACAO)
	end
end

-- TextLabel padronizado com texto escalável e limite de tamanho.
local function texto(pai: Instance, nome: string, cor: Color3, fonte: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = nome
	label.BackgroundTransparency = 1
	label.TextColor3 = cor
	label.Font = fonte
	label.TextScaled = true
	label.TextWrapped = false
	local limite = Instance.new("UITextSizeConstraint")
	limite.MinTextSize = 8
	limite.MaxTextSize = 26
	limite.Parent = label
	label.Parent = pai
	return label
end

-- Cria o BillboardGui do prompt: pílula escura, filete dourado, [E] e ação.
local function construir(prompt: ProximityPrompt)
	local alvo = prompt.Parent
	if not alvo then
		return
	end

	if ativo then
		ativo:Destroy()
		ativo = nil
	end
	promptAtivo = nil

	local balao = Instance.new("BillboardGui")
	balao.Name = "AetherPrompt"
	balao.AlwaysOnTop = true
	balao.MaxDistance = 42
	balao.LightInfluence = 0
	balao.Adornee = alvo
	balao.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	balao.Size = UDim2.new(0, 4.8, 0, 1.4)
	balao.Parent = garantirCamada()

	local pilula = Instance.new("Frame")
	pilula.Name = "Pilula"
	pilula.Size = UDim2.new(1, 0, 1, 0)
	pilula.BackgroundColor3 = UiTheme.Fundo
	pilula.BackgroundTransparency = 0.08
	pilula.BorderSizePixel = 0
	pilula.Parent = balao

	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(1, 0)
	canto.Parent = pilula

	-- Filete dourado que delimita a pílula.
	local filete = Instance.new("UIStroke")
	filete.Color = UiTheme.Dourado
	filete.Thickness = 2
	filete.Transparency = 0.1
	filete.Parent = pilula

	local tecla = Instance.new("Frame")
	tecla.Name = "Tecla"
	tecla.Size = UDim2.new(0.24, 0, 0.64, 0)
	tecla.Position = UDim2.new(0.04, 0, 0.18, 0)
	tecla.BackgroundColor3 = UiTheme.Cartao
	tecla.BorderSizePixel = 0
	tecla.Parent = pilula

	local cantoTecla = Instance.new("UICorner")
	cantoTecla.CornerRadius = UDim.new(1, 0)
	cantoTecla.Parent = tecla

	local tracoTecla = Instance.new("UIStroke")
	tracoTecla.Color = UiTheme.Dourado
	tracoTecla.Thickness = 1.5
	tracoTecla.Parent = tecla

	local letra = texto(tecla, "Letra", UiTheme.Dourado, UiTheme.Titulo)
	letra.Text = "[E]"
	letra.Size = UDim2.new(1, 0, 1, 0)

	local acao = texto(pilula, "Acao", UiTheme.Texto, UiTheme.Corpo)
	acao.Text = prompt.ActionText
	acao.TextXAlignment = Enum.TextXAlignment.Left
	acao.Size = UDim2.new(0.64, 0, 1, 0)
	acao.Position = UDim2.new(0.3, 0, 0, 0)

	ativo = balao
	promptAtivo = prompt
end

-- Liga os eventos e aplica o estilo aos prompts existentes e futuros.
function Controller.iniciar()
	garantirCamada()

	for _, item in Workspace:GetDescendants() do
		if item:IsA("ProximityPrompt") then
			configurar(item)
		end
	end

	Workspace.DescendantAdded:Connect(function(item)
		if item:IsA("ProximityPrompt") then
			configurar(item)
		end
	end)

	ProximityPromptService.PromptShown:Connect(function(prompt)
		construir(prompt)
	end)

	ProximityPromptService.PromptHidden:Connect(function(prompt)
		-- Só destrói o balão do próprio prompt (evita apagar o de outro).
		if promptAtivo == prompt then
			if ativo then
				ativo:Destroy()
				ativo = nil
			end
			promptAtivo = nil
		end
	end)
end

return Controller
