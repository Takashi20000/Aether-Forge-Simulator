--!strict
-- Substitui o balão padrão do Roblox por uma pílula dourada própria.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiTheme = require(script.Parent.Parent.UiTheme)
local HudLayout = require(ReplicatedStorage.Shared.HudLayout)

local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local Controller = {}

local DISTANCIA_ESTACAO = 12
local jogador = Players.LocalPlayer
local ativo: BillboardGui? = nil
local promptAtivo: ProximityPrompt? = nil
local conexaoAjuste: RBXScriptConnection? = nil

-- Desliga o laço de ajuste do balão anterior antes de criar outro.
local function pararAjuste()
	if conexaoAjuste then
		conexaoAjuste:Disconnect()
		conexaoAjuste = nil
	end
end

-- Marca no HUD que um ovo está em foco: a guia some para não cobrir o billboard.
local function marcarOvo(ativoOvo: boolean)
	local playerGui = jogador:FindFirstChild("PlayerGui")
	local hud = playerGui and playerGui:FindFirstChild("AetherHud")
	if hud then
		hud:SetAttribute("PromptOvo", ativoOvo)
	end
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
	label.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	label.TextStrokeTransparency = 0.25
	label:SetAttribute("Contorno", true)
	-- Piso mais alto: a ação e a tecla mantêm o mesmo tamanho legível.
	local limite = Instance.new("UITextSizeConstraint")
	limite.MinTextSize = 12
	limite.MaxTextSize = 20
	limite.Parent = label
	label.Parent = pai
	return label
end

-- Largura real do texto na fonte final: a cápsula abraça o conteúdo sem vazio.
local function larguraTexto(conteudo: string, tamanho: number, fonte: Enum.Font): number
	return TextService:GetTextSize(conteudo, tamanho, fonte, Vector2.new(1000, 100)).X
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

	pararAjuste()
	if ativo then
		ativo:Destroy()
		ativo = nil
	end
	promptAtivo = nil

	-- B8 mobile: sem teclado físico, esconde "[E]" e mantém só a ação em toque.
	local touchSemTeclado = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local acaoTxt = if prompt.ActionText ~= "" then prompt.ActionText else "Interagir"
	marcarOvo(acaoTxt == "Abrir Ovo")
	local fonteAcao = if touchSemTeclado then 13 else 15
	local alturaBalao = if touchSemTeclado then 32 else 36
	local teclaW = 26
	local padEsq = if touchSemTeclado then 12 else 8
	local gapTecla = if touchSemTeclado then 0 else 6
	local larguraAcao = math.ceil(larguraTexto(acaoTxt, fonteAcao, Enum.Font.GothamBold))
	-- Soma apenas tecla + respiros: nunca sobra faixa vazia à direita.
	local larguraBalao =
		math.clamp(padEsq + (if touchSemTeclado then 0 else teclaW + gapTecla) + larguraAcao + 12, 84, 250)

	local balao = Instance.new("BillboardGui")
	balao.Name = "AetherPrompt"
	-- Sempre na frente; MaxDistance amplo evita sumir por distância da câmera
	-- (a ativação já é limitada por MaxActivationDistance do próprio prompt).
	balao.AlwaysOnTop = true
	balao.MaxDistance = 40
	balao.LightInfluence = 0
	-- Adornee precisa de BasePart: um Model deixaria o balão sem posição.
	balao.Adornee = parte
	balao.Size = UDim2.fromOffset(larguraBalao, alturaBalao)
	-- O HUD lê estes atributos para reservar a faixa exata do balão na pilha do topo.
	balao:SetAttribute("LarguraBalao", larguraBalao)
	balao:SetAttribute("AlturaBalao", alturaBalao)
	-- Peças grandes (Forja/Altar/Meteoro) não podem jogar o balão para o céu.
	local baseAltura = if touchSemTeclado
		then math.min(parte.Size.Y * 0.5, 2.0) + 1.6
		else math.min(parte.Size.Y * 0.5, 2.6) + 2.2
	-- Ovo: o billboard 3D tem 280 px fixos; a pílula desce um pouco e sai para
	-- o lado (X negativo = direita na vista frontal) para não cobrir as chances.
	local eOvo = acaoTxt == "Abrir Ovo"
	local alturaOffset = if eOvo then baseAltura - (if touchSemTeclado then 0.6 else 1.0) else baseAltura
	local deslocX = if eOvo then (if touchSemTeclado then -3.6 else -4.4) else (if touchSemTeclado then 0.6 else 0.8)
	balao.StudsOffsetWorldSpace = Vector3.new(deslocX, alturaOffset, 0)
	-- PlayerGui direto: BillboardGui dentro de Folder/ScreenGui não renderiza.
	balao.Parent = jogador:WaitForChild("PlayerGui")

	local pilula = Instance.new("Frame")
	pilula.Name = "Pilula"
	pilula.Size = UDim2.new(1, 0, 1, 0)
	pilula.BackgroundColor3 = UiTheme.Fundo
	pilula.BackgroundTransparency = 0.04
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
	tecla.AnchorPoint = Vector2.new(0, 0.5)
	tecla.Size = UDim2.fromOffset(teclaW, alturaBalao - 10)
	tecla.Position = UDim2.new(0, padEsq, 0.5, 0)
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
	acao.Text = acaoTxt
	acao.TextXAlignment = Enum.TextXAlignment.Left
	acao.Position = UDim2.new(0, padEsq + teclaW + gapTecla, 0, 0)
	acao.Size = UDim2.new(1, -(padEsq + teclaW + gapTecla + 12), 1, 0)
	local limiteAcao = acao:FindFirstChildOfClass("UITextSizeConstraint")
	if limiteAcao then
		limiteAcao.MinTextSize = 12
		limiteAcao.MaxTextSize = fonteAcao
	end

	tecla.Visible = not touchSemTeclado
	if touchSemTeclado then
		acao.Position = UDim2.new(0, padEsq, 0, 0)
		acao.Size = UDim2.new(1, -(padEsq + 12), 1, 0)
		acao.TextXAlignment = Enum.TextXAlignment.Center
		-- Alvo de toque compacto: offset já calculado acima (inclui o desvio do ovo).
		pilula.BackgroundTransparency = 0.02
	end

	ativo = balao
	promptAtivo = prompt

	-- Em telas baixas (844x390/667x375) o balão 3D pode cair sobre a BarraTopo.
	-- O ajuste desce só o necessário, em studs, para o topo do balão ficar abaixo da barra.
	local nudgeAplicado = 0
	local acumulado = 0
	local function ajustarContraTopo()
		if ativo ~= balao or not balao.Parent or not parte.Parent then
			return
		end
		local cam = Workspace.CurrentCamera
		local playerGui = jogador:FindFirstChild("PlayerGui")
		local hud = playerGui and playerGui:FindFirstChild("AetherHud")
		local topo = hud and hud:FindFirstChild("BarraTopo")
		if not (cam and topo and topo:IsA("GuiObject") and topo.Visible) then
			return
		end
		local larg = tonumber(balao:GetAttribute("LarguraBalao")) or larguraBalao
		local alt = tonumber(balao:GetAttribute("AlturaBalao")) or alturaBalao
		local inset = GuiService:GetGuiInset()
		local topoPos = topo.AbsolutePosition
		local topoTam = topo.AbsoluteSize
		local topoRect = HudLayout.retangulo(topoPos.X, topoPos.Y, topoTam.X, topoTam.Y)
		local base = cam:WorldToViewportPoint(parte.Position + Vector3.new(deslocX, alturaOffset, 0))
		local umStudAbaixo = cam:WorldToViewportPoint(parte.Position + Vector3.new(deslocX, alturaOffset - 1, 0))
		-- Abaixo no mundo é MAIOR Y na tela: a diferença precisa ser positiva.
		local pixelsPorStud = umStudAbaixo.Y - base.Y
		if pixelsPorStud <= 0.5 then
			return
		end
		local function retanguloEm(nudge: number): HudLayout.Retangulo
			local ponto = if nudge == 0
				then base
				else cam:WorldToViewportPoint(parte.Position + Vector3.new(deslocX, alturaOffset - nudge, 0))
			local x = ponto.X - inset.X - larg / 2
			local y = ponto.Y - inset.Y - alt / 2
			return HudLayout.retangulo(x, y, larg, alt)
		end
		local maxNudge = alturaOffset + 0.3
		local minNudge = if eOvo then 0 else -14
		local nudgeAlvo = 0
		for _ = 1, 2 do
			local necessario = HudLayout.deslocamentoPrompt(retanguloEm(nudgeAlvo), topoRect, pixelsPorStud, 4)
			if necessario <= 0 then
				break
			end
			nudgeAlvo = math.min(maxNudge, nudgeAlvo + necessario)
		end
		-- Faixa inferior (guia/mochila): sobe o balão só o necessário para não cobrir o rodapé.
		if not eOvo then
			local obstaculos: { HudLayout.Retangulo } = {}
			for _, nome in ipairs({ "GuiaObjetivo", "BarraMochilaHUD" }) do
				local obj = hud:FindFirstChild(nome, true)
				if obj and obj:IsA("GuiObject") and obj.AbsoluteSize.Y > 1 then
					local visivel = true
					local atual: Instance? = obj
					while atual and atual ~= hud do
						if atual:IsA("GuiObject") and not atual.Visible then
							visivel = false
							break
						end
						atual = atual.Parent
					end
					if visivel then
						local pos, tam = obj.AbsolutePosition, obj.AbsoluteSize
						table.insert(obstaculos, HudLayout.retangulo(pos.X, pos.Y, tam.X, tam.Y))
					end
				end
			end
			if #obstaculos > 0 then
				for _ = 1, 2 do
					local subida =
						HudLayout.deslocamentoPromptBaixo(retanguloEm(nudgeAlvo), obstaculos, pixelsPorStud, 6)
					if subida <= 0 then
						break
					end
					nudgeAlvo = math.max(minNudge, nudgeAlvo - subida)
					local devolta = HudLayout.deslocamentoPrompt(retanguloEm(nudgeAlvo), topoRect, pixelsPorStud, 4)
					if devolta > 0 then
						nudgeAlvo = math.min(maxNudge, nudgeAlvo + devolta)
					end
				end
			end
		end
		if math.abs(nudgeAlvo - nudgeAplicado) > 0.03 then
			nudgeAplicado = nudgeAlvo
			balao.StudsOffsetWorldSpace = Vector3.new(deslocX, alturaOffset - nudgeAlvo, 0)
		end
	end
	conexaoAjuste = RunService.RenderStepped:Connect(function(dt)
		acumulado += dt
		if acumulado < 0.1 then
			return
		end
		acumulado = 0
		ajustarContraTopo()
	end)
	ajustarContraTopo()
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
			pararAjuste()
			if ativo then
				ativo:Destroy()
				ativo = nil
			end
			promptAtivo = nil
			marcarOvo(false)
		end
	end)
end

return Controller
