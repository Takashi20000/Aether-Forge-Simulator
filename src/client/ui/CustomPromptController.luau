--!strict
-- Substitui o balão padrão do Roblox por uma pílula dourada própria.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")
local UiTheme = require(script.Parent.Parent.UiTheme)

local UserInputService = game:GetService("UserInputService")

local Controller = {}

local DISTANCIA_ESTACAO = 12
local jogador = Players.LocalPlayer
local ativo: BillboardGui? = nil
local promptAtivo: ProximityPrompt? = nil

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
	-- Piso mais alto: a ação e a tecla mantêm o mesmo tamanho legível.
	local limite = Instance.new("UITextSizeConstraint")
	limite.MinTextSize = 16
	limite.MaxTextSize = 22
	limite.Parent = label
	label.Parent = pai
	return label
end

-- Resolve a peça que serve de adornee: prompts às vezes moram em um Model.
local function parteDe(inst: Instance): BasePart?
	if inst:IsA("BasePart") then
		return inst
	end
	if inst:IsA("Model") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

-- Cria o BillboardGui do prompt: pílula escura, filete dourado, [E] e ação.
local function construir(prompt: ProximityPrompt)
	local alvo = prompt.Parent
	local parte = if alvo then parteDe(alvo) else nil
	if not (alvo and parte) then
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
	-- Adornee precisa de BasePart: um Model deixaria o balão sem posição.
	balao.Adornee = parte
	balao.StudsOffsetWorldSpace = Vector3.new(0, parte.Size.Y * 0.5 + 2, 0)
	-- Offset do BillboardGui é em PIXELS (escala seria em studs):
	-- 4,8 x 1,4 px deixava o balão invisível. 210 x 58 px acomoda a tecla e a
	-- ação agora que o piso tipográfico subiu de 8 para 16.
	balao.Size = UDim2.new(0, 210, 0, 58)
	-- Evita invadir ícones nativos do topo esquerdo (chat/menu Roblox) em câmeras próximas.
	balao.StudsOffsetWorldSpace = Vector3.new(1.2, parte.Size.Y * 0.5 + 3.4, 0)
	-- PlayerGui direto: BillboardGui dentro de Folder/ScreenGui não renderiza.
	balao.Parent = jogador:WaitForChild("PlayerGui")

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

	-- B8 mobile: sem teclado físico, esconde "[E]" e mostra ação em toque amigável.
	local touchSemTeclado = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	tecla.Visible = not touchSemTeclado
	if touchSemTeclado then
		acao.Position = UDim2.new(0.08, 0, 0, 0)
		acao.Size = UDim2.new(0.84, 0, 1, 0)
		acao.TextXAlignment = Enum.TextXAlignment.Center
		acao.Text = (prompt.ActionText ~= "" and prompt.ActionText or "Interagir")
		-- Alvo maior para toque.
		balao.Size = UDim2.new(0, 240, 0, 64)
		pilula.BackgroundTransparency = 0.02
	end

	ativo = balao
	promptAtivo = prompt
end

-- Liga os eventos e aplica o estilo aos prompts existentes e futuros.
function Controller.iniciar()
	-- Camada de balões: nada a criar aqui; cada balão vai direto ao PlayerGui.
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
