--!strict
-- Modal da Roleta da Sorte: 8 fatias, giro com desaceleracao e resultado vindo do servidor.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Sons = require(script.Parent.Parent.Sons)
local IconeTexto = require(script.Parent.Parent.ui.IconeTexto)
local RoletaConfig = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("config"):WaitForChild("RoletaConfig")
)

local RoletaController = {}

local jogador = Players.LocalPlayer
local evento: RemoteEvent? = nil
local aoFechar: (() -> ())? = nil

local gui: ScreenGui? = nil
local montando = false
local disco: Frame? = nil
local status: TextLabel? = nil
local botaoGratis: TextButton? = nil
local botaoRobux: TextButton? = nil
local premioCard: Frame? = nil
local premioIcone: TextLabel? = nil
local premioTexto: TextLabel? = nil
local botoesCompra: { [number]: TextButton } = {}

local girando = false
local gratisEm = 0
local bonusSpins = 0

local ESCURO = Color3.fromRGB(15, 15, 20)

local function contorno(alvo: GuiObject, espessura: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = ESCURO
	stroke.Thickness = espessura or 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = alvo
end

local function texto(pai: Instance, nome: string, valor: string, tamanho: number, cor: Color3?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = nome
	label.BackgroundTransparency = 1
	label.Text = valor
	label.TextColor3 = cor or Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = tamanho
	label.TextStrokeColor3 = ESCURO
	label.TextStrokeTransparency = 0.3
	label.Parent = pai
	contorno(label, math.clamp(tamanho * 0.08, 1.5, 2.5))
	return label
end

local function formatarTempo(segundos: number): string
	local s = math.max(0, math.floor(segundos))
	return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60)
end

local function fatiaAngulo(): number
	local total = math.max(1, #RoletaConfig.Fatias)
	return 360 / total
end

local function atualizarBotoes()
	if not botaoGratis then
		return
	end
	local livre = os.time() >= gratisEm or bonusSpins > 0
	local rotulo = botaoGratis:FindFirstChild("Rotulo") :: TextLabel?
	if rotulo then
		if bonusSpins > 0 then
			rotulo.Text = "GIRAR GRÁTIS (" .. bonusSpins .. ")"
		elseif livre then
			rotulo.Text = "GIRAR GRÁTIS"
		else
			rotulo.Text = "⏳ " .. formatarTempo(gratisEm - os.time())
		end
	end
	botaoGratis.BackgroundColor3 = if livre then Color3.fromRGB(64, 214, 122) else Color3.fromRGB(90, 96, 112)
	botaoGratis.AutoButtonColor = (livre and not girando)
	botaoGratis.Active = not girando
	if botaoRobux then
		botaoRobux.Text = string.format(
			"Robux: %d/%d/%d (em breve)",
			RoletaConfig.Precos[1].Robux,
			RoletaConfig.Precos[2].Robux,
			RoletaConfig.Precos[3].Robux
		)
	end
	for _, preco in ipairs(RoletaConfig.Precos) do
		local bt = botoesCompra[preco.Giros]
		if bt then
			bt.Text = string.format("Comprar %dx (%d Gemas)", preco.Giros, preco.Gemas)
			bt.AutoButtonColor = not girando
			bt.Active = not girando
		end
	end
end

local function montarDisco(pai: Frame)
	local d = Instance.new("Frame")
	d.Name = "Disco"
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.new(0.5, 0, 0.5, 0)
	d.Size = UDim2.new(0, 320, 0, 320)
	d.BackgroundColor3 = Color3.fromRGB(32, 38, 54)
	d.BorderSizePixel = 0
	d.ZIndex = 6
	d.Parent = pai

	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(1, 0)
	canto.Parent = d
	contorno(d, 4)

	local centro = Instance.new("Frame")
	centro.Name = "Centro"
	centro.AnchorPoint = Vector2.new(0.5, 0.5)
	centro.Position = UDim2.new(0.5, 0, 0.5, 0)
	centro.Size = UDim2.new(0, 82, 0, 82)
	centro.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
	centro.BorderSizePixel = 0
	centro.ZIndex = 9
	centro.Parent = d
	local cantoCentro = Instance.new("UICorner")
	cantoCentro.CornerRadius = UDim.new(1, 0)
	cantoCentro.Parent = centro
	contorno(centro, 3)

	local marca = texto(pai, "Marca", "SORTE", 17, Color3.fromRGB(255, 255, 255))
	marca.AnchorPoint = Vector2.new(0.5, 0.5)
	marca.Position = UDim2.new(0.5, 0, 0.5, 0)
	marca.Size = UDim2.new(0, 96, 0, 96)
	marca.ZIndex = 11
	marca.TextXAlignment = Enum.TextXAlignment.Center

	local fatias = RoletaConfig.Fatias
	local ang = fatiaAngulo()
	local porFatia = 6
	for i, fatia in ipairs(fatias) do
		for j = 1, porFatia do
			local angulo = math.rad((i - 1) * ang + (j - 1) * (ang / porFatia))
			local raio = 108
			local bloco = Instance.new("Frame")
			bloco.Name = "Fatia" .. i .. "_" .. j
			bloco.AnchorPoint = Vector2.new(0.5, 0.5)
			bloco.Size = UDim2.new(0, 56, 0, 42)
			bloco.Position = UDim2.new(0.5, math.cos(angulo) * raio, 0.5, math.sin(angulo) * raio)
			bloco.Rotation = math.deg(angulo) + 90
			bloco.BackgroundColor3 = fatia.Cor
			bloco.BorderSizePixel = 0
			bloco.ZIndex = 7
			bloco.Parent = d
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 5)
			c.Parent = bloco
		end
		-- divisor luminoso
		local anguloLuz = math.rad((i - 1) * ang + (ang / 2))
		local luz = Instance.new("Frame")
		luz.Name = "Luz" .. i
		luz.AnchorPoint = Vector2.new(0.5, 0.5)
		luz.Size = UDim2.new(0, 10, 0, 10)
		luz.Position = UDim2.new(0.5, math.cos(anguloLuz) * 118, 0.5, math.sin(anguloLuz) * 118)
		luz.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		luz.BorderSizePixel = 0
		luz.ZIndex = 8
		luz.Parent = d
		local cantoLuz = Instance.new("UICorner")
		cantoLuz.CornerRadius = UDim.new(1, 0)
		cantoLuz.Parent = luz

		-- rotulo curto da fatia
		local anguloTexto = math.rad((i - 1) * ang)
		local lbl = Instance.new("TextLabel")
		lbl.Name = "Rotulo" .. i
		lbl.AnchorPoint = Vector2.new(0.5, 0.5)
		lbl.Size = UDim2.new(0, 72, 0, 28)
		lbl.Position = UDim2.new(0.5, math.cos(anguloTexto) * 74, 0.5, math.sin(anguloTexto) * 74)
		lbl.Rotation = math.deg(anguloTexto) + 90
		lbl.BackgroundTransparency = 1
		lbl.Text = fatia.Nome
		lbl.TextColor3 = Color3.fromRGB(20, 20, 28)
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextScaled = true
		lbl.ZIndex = 9
		lbl.Parent = d
		local lim = Instance.new("UITextSizeConstraint")
		lim.MinTextSize = 8
		lim.MaxTextSize = 12
		lim.Parent = lbl
	end
	return d
end

local function montarLegenda(pai: Frame)
	local frame = Instance.new("Frame")
	frame.Name = "Legenda"
	frame.BackgroundTransparency = 1
	frame.Position = UDim2.new(0, 24, 0, 424)
	frame.Size = UDim2.new(1, -48, 0, 96)
	frame.ZIndex = 6
	frame.Parent = pai
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -6, 0, 20)
	layout.CellPadding = UDim2.new(0, 8, 0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	for i, fatia in ipairs(RoletaConfig.Fatias) do
		local item = Instance.new("TextLabel")
		item.Name = "Item" .. i
		item.LayoutOrder = i
		item.BackgroundTransparency = 1
		item.Text = string.format("%s %s", fatia.Icone or "•", fatia.Nome)
		item.TextColor3 = Color3.fromRGB(40, 44, 58)
		item.Font = Enum.Font.GothamBold
		item.TextScaled = true
		item.TextXAlignment = Enum.TextXAlignment.Left
		item.ZIndex = 7
		item.Parent = frame
		local lim = Instance.new("UITextSizeConstraint")
		lim.MinTextSize = 9
		lim.MaxTextSize = 13
		lim.Parent = item
	end
end

local function mostrarPremio(indice: number, textoPremio: string)
	local fatia = RoletaConfig.Fatias[indice]
	if not premioCard or not premioIcone or not premioTexto then
		return
	end
	premioCard.Visible = true
	premioCard.BackgroundColor3 = (fatia and fatia.Cor) or Color3.fromRGB(24, 28, 42)
	premioIcone.Text = (fatia and fatia.Icone) or "🎁"
	premioTexto.Text = textoPremio ~= "" and textoPremio or ((fatia and fatia.Nome) or "Prêmio")
end

local function girar(indice: number, textoPremio: string)
	if girando or not disco then
		return
	end
	girando = true
	atualizarBotoes()
	if status then
		status.Text = "Girando..."
		status.TextColor3 = Color3.fromRGB(120, 124, 138)
	end
	local ang = fatiaAngulo()
	local alvo = -90 - (indice - 1) * ang
	local voltas = 360 * 5
	local atual = disco.Rotation % 360
	local destino = atual + voltas + ((alvo - atual) % 360)
	local tween = TweenService:Create(disco, TweenInfo.new(3.8, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
		Rotation = destino,
	})
	tween:Play()
	tween.Completed:Wait()
	girando = false
	atualizarBotoes()
	mostrarPremio(indice, textoPremio)
	Sons.tocar("OvoLendario")
	if status then
		status.Text = "Prêmio recebido!"
		status.TextColor3 = Color3.fromRGB(40, 160, 90)
	end
end

local function enviar(modo: string, giros: number?)
	if girando or not evento then
		return
	end
	evento:FireServer("Roleta", { Modo = modo, Giros = giros or 1 })
end

local function fecharRoleta(notificarHud: boolean?)
	if gui then
		gui.Enabled = false
	end
	-- Notifica o HUD apenas quando o fechamento partiu da própria UI da roleta.
	-- Evita recursão: Hud.alternar() já chama RoletaController.fechar().
	if notificarHud and aoFechar then
		aoFechar()
	end
end

local function montar()
	if gui or montando then
		return
	end
	montando = true
	local playerGui = jogador:WaitForChild("PlayerGui")
	-- Evita duplicata (ResetOnSpawn=false + chamadas concorrentes no boot).
	for _, filho in ipairs(playerGui:GetChildren()) do
		if filho:IsA("ScreenGui") and filho.Name == "RoletaGui" then
			filho:Destroy()
		end
	end
	-- Outro caminho pode ter montado enquanto esperávamos o PlayerGui.
	if gui then
		montando = false
		return
	end
	local tela = Instance.new("ScreenGui")
	tela.Name = "RoletaGui"
	tela.ResetOnSpawn = false
	tela.DisplayOrder = 90
	tela.Enabled = false
	tela.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	-- B8: safe area real (mobile notch/ilha); IgnoreGuiInset false + CoreUISafeInsets.
	tela.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	tela.IgnoreGuiInset = false
	tela.Parent = playerGui
	gui = tela

	local fundo = Instance.new("Frame")
	fundo.Name = "Fundo"
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = Color3.new(0, 0, 0)
	fundo.BackgroundTransparency = 0.35
	fundo.BorderSizePixel = 0
	fundo.ZIndex = 1
	fundo.Parent = tela

	local janela = Instance.new("Frame")
	janela.Name = "Janela"
	janela.AnchorPoint = Vector2.new(0.5, 0.5)
	janela.Position = UDim2.new(0.5, 0, 0.5, 0)
	janela.Size = UDim2.new(0, 620, 0, 660)
	janela.BackgroundColor3 = Color3.fromRGB(248, 245, 236)
	janela.BorderSizePixel = 0
	janela.ZIndex = 4
	janela.Parent = tela
	-- B8: modal dentro da área segura em mobile pequeno (667x375 / 844x390).
	local limiteJanela = Instance.new("UISizeConstraint")
	limiteJanela.MaxSize = Vector2.new(760, 700)
	limiteJanela.MinSize = Vector2.new(260, 240)
	limiteJanela.Parent = janela
	local escalaJanela = Instance.new("UIScale")
	escalaJanela.Scale = 1
	escalaJanela.Parent = janela
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 26)
	canto.Parent = janela
	contorno(janela, 4)

	local sombra = Instance.new("Frame")
	sombra.Name = "Sombra"
	sombra.AnchorPoint = Vector2.new(0.5, 0.5)
	sombra.Position = UDim2.new(0.5, 8, 0.5, 10)
	sombra.Size = UDim2.fromScale(1, 1)
	sombra.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	sombra.BackgroundTransparency = 0.35
	sombra.BorderSizePixel = 0
	sombra.ZIndex = 3
	sombra.Parent = tela
	local cantoSombra = Instance.new("UICorner")
	cantoSombra.CornerRadius = UDim.new(0, 26)
	cantoSombra.Parent = sombra

	local titulo = texto(janela, "Titulo", "ROLETA DA SORTE", 30)
	titulo.Size = UDim2.new(1, -180, 0, 44)
	titulo.Position = UDim2.new(0, 24, 0, 10)
	titulo.TextXAlignment = Enum.TextXAlignment.Left
	titulo.ZIndex = 6

	local sub = texto(janela, "Sub", "8 prêmios • servidor sincronizado • desaceleração suave", 14)
	sub.Size = UDim2.new(1, -180, 0, 20)
	sub.Position = UDim2.new(0, 24, 0, 52)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextColor3 = Color3.fromRGB(70, 74, 88)
	sub.ZIndex = 6

	local fechar = Instance.new("TextButton")
	fechar.Name = "Fechar"
	fechar.AnchorPoint = Vector2.new(1, 0)
	fechar.Position = UDim2.new(1, -16, 0, 14)
	fechar.Size = UDim2.new(0, 42, 0, 42)
	fechar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	fechar.Text = "X"
	fechar.Font = Enum.Font.GothamBlack
	fechar.TextSize = 22
	fechar.TextColor3 = ESCURO
	fechar.ZIndex = 8
	fechar.Parent = janela
	local cantoFechar = Instance.new("UICorner")
	cantoFechar.CornerRadius = UDim.new(0, 12)
	cantoFechar.Parent = fechar
	contorno(fechar, 2)
	fechar.MouseButton1Click:Connect(function()
		fecharRoleta(true)
	end)

	-- ponteiro superior
	local ponteiro = Instance.new("Frame")
	ponteiro.Name = "Ponteiro"
	ponteiro.AnchorPoint = Vector2.new(0.5, 0)
	ponteiro.Position = UDim2.new(0.5, 0, 0, 92)
	ponteiro.Size = UDim2.new(0, 26, 0, 28)
	ponteiro.BackgroundColor3 = Color3.fromRGB(245, 66, 86)
	ponteiro.BorderSizePixel = 0
	ponteiro.Rotation = 180
	ponteiro.ZIndex = 20
	ponteiro.Parent = janela
	local cantoP = Instance.new("UICorner")
	cantoP.CornerRadius = UDim.new(0, 4)
	cantoP.Parent = ponteiro
	contorno(ponteiro, 2)

	local areaDisco = Instance.new("Frame")
	areaDisco.Name = "AreaDisco"
	areaDisco.AnchorPoint = Vector2.new(0.5, 0)
	areaDisco.Position = UDim2.new(0.5, -120, 0, 96)
	areaDisco.Size = UDim2.new(0, 340, 0, 340)
	areaDisco.BackgroundTransparency = 1
	areaDisco.ZIndex = 5
	areaDisco.Parent = janela
	disco = montarDisco(areaDisco)

	local painel = Instance.new("Frame")
	painel.Name = "Painel"
	painel.Position = UDim2.new(0, 390, 0, 110)
	painel.Size = UDim2.new(0, 200, 0, 280)
	painel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	painel.BackgroundTransparency = 0.15
	painel.BorderSizePixel = 0
	painel.ZIndex = 5
	painel.Parent = janela
	local cantoPainel = Instance.new("UICorner")
	cantoPainel.CornerRadius = UDim.new(0, 14)
	cantoPainel.Parent = painel
	contorno(painel, 2)

	local lblStatus = texto(painel, "Status", "Pronto para girar", 14, Color3.fromRGB(60, 64, 78))
	lblStatus.Position = UDim2.new(0, 10, 0, 8)
	lblStatus.Size = UDim2.new(1, -20, 0, 42)
	lblStatus.TextWrapped = true
	lblStatus.TextXAlignment = Enum.TextXAlignment.Left
	lblStatus.ZIndex = 6
	status = lblStatus

	local gratis = Instance.new("TextButton")
	gratis.Name = "Gratis"
	gratis.Position = UDim2.new(0, 10, 0, 58)
	gratis.Size = UDim2.new(1, -20, 0, 42)
	gratis.BackgroundColor3 = Color3.fromRGB(64, 214, 122)
	gratis.Text = ""
	gratis.AutoButtonColor = true
	gratis.ZIndex = 7
	gratis.Parent = painel
	local cantoGratis = Instance.new("UICorner")
	cantoGratis.CornerRadius = UDim.new(0, 10)
	cantoGratis.Parent = gratis
	contorno(gratis, 2)
	local rotuloGratis = texto(gratis, "Rotulo", "GIRAR GRÁTIS", 16, Color3.new(1, 1, 1))
	rotuloGratis.Size = UDim2.fromScale(1, 1)
	rotuloGratis.TextXAlignment = Enum.TextXAlignment.Center
	rotuloGratis.ZIndex = 8
	botaoGratis = gratis
	gratis.MouseButton1Click:Connect(function()
		if not girando then
			enviar("Gratis", 1)
		end
	end)

	local y = 110
	for _, preco in ipairs(RoletaConfig.Precos) do
		local bt = Instance.new("TextButton")
		bt.Name = "Comprar" .. preco.Giros
		bt.Position = UDim2.new(0, 10, 0, y)
		bt.Size = UDim2.new(1, -20, 0, 34)
		bt.BackgroundColor3 = Color3.fromRGB(96, 226, 255)
		bt.Text = string.format("Comprar %dx (%d Gemas)", preco.Giros, preco.Gemas)
		bt.Font = Enum.Font.GothamBlack
		bt.TextSize = 13
		bt.TextColor3 = Color3.fromRGB(15, 20, 30)
		bt.ZIndex = 7
		bt.Parent = painel
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 10)
		c.Parent = bt
		contorno(bt, 2)
		bt.MouseButton1Click:Connect(function()
			if not girando then
				enviar("Gemas", preco.Giros)
			end
		end)
		botoesCompra[preco.Giros] = bt
		y += 40
	end

	local brRobux = Instance.new("TextButton")
	brRobux.Name = "Robux"
	brRobux.Position = UDim2.new(0, 10, 0, 236)
	brRobux.Size = UDim2.new(1, -20, 0, 28)
	brRobux.BackgroundColor3 = Color3.fromRGB(34, 38, 54)
	brRobux.BackgroundTransparency = 0
	brRobux.Text = "Robux: em breve"
	brRobux.Font = Enum.Font.GothamBold
	brRobux.TextSize = 12
	brRobux.TextColor3 = Color3.new(1, 1, 1)
	brRobux.ZIndex = 7
	brRobux.Parent = painel
	local cRobux = Instance.new("UICorner")
	cRobux.CornerRadius = UDim.new(0, 8)
	cRobux.Parent = brRobux
	contorno(brRobux, 1)
	botaoRobux = brRobux
	brRobux.MouseButton1Click:Connect(function()
		if not girando then
			enviar("Robux", 1)
		end
	end)

	montarLegenda(janela)

	local pParticulas = Instance.new("Frame")
	pParticulas.Name = "Particulas"
	pParticulas.Size = UDim2.fromScale(1, 1)
	pParticulas.BackgroundTransparency = 1
	pParticulas.ZIndex = 20
	pParticulas.Parent = janela

	local pPremio = Instance.new("Frame")
	pPremio.Name = "Premio"
	pPremio.AnchorPoint = Vector2.new(0.5, 0.5)
	pPremio.Position = UDim2.new(0.5, 0, 0, 560)
	pPremio.Size = UDim2.new(0, 460, 0, 48)
	pPremio.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
	pPremio.BorderSizePixel = 0
	pPremio.Visible = false
	pPremio.ZIndex = 25
	pPremio.Parent = janela
	premioCard = pPremio
	local cantoPremio = Instance.new("UICorner")
	cantoPremio.CornerRadius = UDim.new(0, 18)
	cantoPremio.Parent = pPremio
	contorno(pPremio, 3)

	local iconePremio = texto(pPremio, "Icone", "🎁", 30)
	iconePremio.Size = UDim2.new(0, 52, 1, 0)
	iconePremio.Position = UDim2.new(0, 10, 0, 0)
	iconePremio.ZIndex = 26
	premioIcone = iconePremio

	local textoPremio = texto(pPremio, "Texto", "", 20)
	textoPremio.Size = UDim2.new(1, -78, 1, 0)
	textoPremio.Position = UDim2.new(0, 66, 0, 0)
	textoPremio.TextXAlignment = Enum.TextXAlignment.Left
	textoPremio.ZIndex = 26
	premioTexto = textoPremio

	atualizarBotoes()
	IconeTexto.aplicar(tela)

	-- B8: escala da janela para caber em mobile pequeno (area segura).
	local function aplicarEscalaRoleta()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local vp = cam.ViewportSize
		local escala = math.clamp(math.min((vp.X - 24) / 620, (vp.Y - 24) / 660), 0.55, 1)
		local sc = janela:FindFirstChildOfClass("UIScale")
		if sc then
			sc.Scale = escala
		end
	end
	aplicarEscalaRoleta()
	local conexaoCamera: RBXScriptConnection? = nil
	local function conectarCameraRoleta(cam: Camera?)
		if conexaoCamera then
			conexaoCamera:Disconnect()
			conexaoCamera = nil
		end
		if cam then
			conexaoCamera = cam:GetPropertyChangedSignal("ViewportSize"):Connect(aplicarEscalaRoleta)
		end
	end
	conectarCameraRoleta(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		task.defer(function()
			conectarCameraRoleta(workspace.CurrentCamera)
			aplicarEscalaRoleta()
		end)
	end)
	montando = false
end

task.spawn(function()
	montar()
	while true do
		task.wait(1)
		if gui and gui.Enabled then
			atualizarBotoes()
		end
	end
end)

function RoletaController.abrir()
	montar()
	-- Se outra chamada ja estava montando, espera o GUI ficar pronto.
	local t0 = os.clock()
	while not gui and montando and (os.clock() - t0) < 2 do
		task.wait(0.05)
	end
	local g = gui
	if not g then
		return
	end
	-- Defesa: remove duplicatas antigas (evita 2 modais com mesmo nome).
	local playerGui = jogador:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		for _, filho in ipairs(playerGui:GetChildren()) do
			if filho:IsA("ScreenGui") and filho.Name == "RoletaGui" and filho ~= g then
				filho:Destroy()
			end
		end
	end
	g.Enabled = true
end

function RoletaController.fechar()
	fecharRoleta(false)
end

function RoletaController.estaAberto(): boolean
	return gui ~= nil and gui.Enabled
end

function RoletaController.estado(d: any)
	if type(d) ~= "table" then
		return
	end
	gratisEm = tonumber(d.RoletaGratisEm) or gratisEm
	bonusSpins = tonumber(d.BonusSpins) or bonusSpins
	atualizarBotoes()
end

function RoletaController.erro(motivo: any)
	local chave = if type(motivo) == "table" then motivo.Motivo else motivo
	local msg = "Não foi possível girar agora."
	if chave == "espera" then
		msg = "O giro grátis ainda está em cooldown."
	elseif chave == "gemas" then
		msg = "Gemas insuficientes para esse pacote."
	elseif chave == "robux" then
		msg = "Compra por Robux ainda não configurada."
	elseif chave == "pets" then
		msg = "Inventário de pets cheio."
	end
	if status then
		status.Text = msg
		status.TextColor3 = Color3.fromRGB(200, 70, 70)
	end
	Sons.tocar("Erro")
end

function RoletaController.resultado(carga: any)
	if type(carga) ~= "table" then
		return
	end
	gratisEm = tonumber(carga.GratisEm) or gratisEm
	bonusSpins = tonumber(carga.BonusSpins) or bonusSpins
	atualizarBotoes()
	local resultados = carga.Resultados
	if type(resultados) == "table" and #resultados > 0 then
		local ultimo: any = resultados[#resultados]
		local indice = tonumber(ultimo.Indice) or 1
		local textoPremio = tostring(ultimo.Texto or "Prêmio")
		girar(indice, textoPremio)
		if #resultados > 1 and status then
			status.Text = "Último prêmio: " .. textoPremio .. " (+" .. tostring(#resultados - 1) .. " giros)"
		end
		return
	end
	local indice = tonumber(carga.Indice) or 1
	local textoPremio = tostring(carga.Texto or "Prêmio")
	girar(indice, textoPremio)
end

function RoletaController.iniciar(remoto: RemoteEvent, callbackFechar: (() -> ())?)
	evento = remoto
	aoFechar = callbackFechar
	montar()
end

-- Compat: nome alternativo.
function RoletaController.conectar(remoto: RemoteEvent, callbackFechar: (() -> ())?)
	RoletaController.iniciar(remoto, callbackFechar)
end

return RoletaController
