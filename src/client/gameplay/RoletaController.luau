--!strict
-- Modal da Roleta da Sorte: disco animado, prêmios e giros.
-- O servidor sorteia; aqui só giramos até o índice recebido.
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
local card: Frame? = nil
local disco: Frame? = nil
local status: TextLabel? = nil
local botaoGratis: TextButton? = nil
local botaoRobux: TextButton? = nil
local premioCard: Frame? = nil
local premioIcone: TextLabel? = nil
local premioTexto: TextLabel? = nil
local particulas: Frame? = nil

local girando = false
local gratisEm = 0
local bonusSpins = 0

local ESCURO = Color3.fromRGB(15, 15, 20)
local CIANO = Color3.fromRGB(96, 226, 255)
local VERMELHO = Color3.fromRGB(245, 66, 86)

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

local function atualizarBotoes()
	if not botaoGratis or not botaoRobux then
		return
	end
	local livre = os.time() >= gratisEm
	local rotulo = botaoGratis:FindFirstChild("Rotulo") :: TextLabel?
	if rotulo then
		rotulo.Text = if livre then "GIRO GRÁTIS!" else "⏳ " .. formatarTempo(gratisEm - os.time())
	end
	botaoGratis.BackgroundColor3 = if livre then Color3.fromRGB(64, 214, 122) else Color3.fromRGB(90, 96, 112)
	botaoGratis.AutoButtonColor = livre
	botaoRobux.Text = string.format(
		"R$ %d · %d · %d (em breve)",
		RoletaConfig.Precos[1].Robux,
		RoletaConfig.Precos[2].Robux,
		RoletaConfig.Precos[3].Robux
	)
end

-- Disco: 5 fatias de 8 blocos cada; gira inteiro até o índice sorteado.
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
	-- "SORTE" mora no container, não no disco: o texto não gira com as fatias.
	local marca = texto(pai, "Marca", "SORTE", 17, Color3.fromRGB(255, 255, 255))
	marca.AnchorPoint = Vector2.new(0.5, 0.5)
	marca.Position = UDim2.new(0.5, 0, 0.5, 0)
	marca.Size = UDim2.new(0, 96, 0, 96)
	marca.ZIndex = 11
	marca.TextXAlignment = Enum.TextXAlignment.Center

	local fatias = RoletaConfig.Fatias
	local porFatia = 8
	for i, fatia in ipairs(fatias) do
		for j = 1, porFatia do
			local angulo = math.rad((i - 1) * 72 + (j - 1) * (72 / porFatia))
			local raio = 108
			local bloco = Instance.new("Frame")
			bloco.Name = "Fatia" .. i .. "_" .. j
			bloco.AnchorPoint = Vector2.new(0.5, 0.5)
			bloco.Size = UDim2.new(0, 64, 0, 46)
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
		-- Pino de luz no fim da fatia: marca a divisão sem texto girando.
		local anguloLuz = math.rad((i - 1) * 72 + 36)
		local luz = Instance.new("Frame")
		luz.Name = "Luz" .. i
		luz.AnchorPoint = Vector2.new(0.5, 0.5)
		luz.Size = UDim2.new(0, 12, 0, 12)
		luz.Position = UDim2.new(0.5, math.cos(anguloLuz) * 118, 0.5, math.sin(anguloLuz) * 118)
		luz.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		luz.BorderSizePixel = 0
		luz.ZIndex = 8
		luz.Parent = d
		local cantoLuz = Instance.new("UICorner")
		cantoLuz.CornerRadius = UDim.new(1, 0)
		cantoLuz.Parent = luz
		local brilhoLuz = Instance.new("UIStroke")
		brilhoLuz.Color = Color3.fromRGB(15, 15, 20)
		brilhoLuz.Thickness = 2
		brilhoLuz.Parent = luz
	end

	disco = d
end

local function explodirParticulas()
	if not particulas then
		return
	end
	for indice = 1, 22 do
		local simbolo = if indice % 3 == 0 then "✦" elseif indice % 3 == 1 then "★" else "🪙"
		local p = Instance.new("TextLabel")
		p.Name = "Faisca"
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Size = UDim2.new(0, 28, 0, 28)
		p.BackgroundTransparency = 1
		p.Text = simbolo
		p.TextSize = 24
		p.Font = Enum.Font.GothamBlack
		p.TextColor3 = Color3.fromRGB(255, 226, 120)
		p.TextStrokeColor3 = ESCURO
		p.TextStrokeTransparency = 0.2
		p.Position = UDim2.new(0.5, 0, 0.5, 0)
		p.ZIndex = 30
		p.Parent = particulas
		local angulo = math.rad((indice / 22) * 360)
		local destino =
			UDim2.new(0.5, math.cos(angulo) * math.random(120, 210), 0.5, math.sin(angulo) * math.random(90, 170))
		TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = destino,
			Rotation = math.random(-180, 180),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
		task.delay(0.8, function()
			p:Destroy()
		end)
	end
end

local function mostrarPremio(indice: number, textoPremio: string)
	local fatia = RoletaConfig.Fatias[indice]
	if not (premioCard and premioIcone and premioTexto) then
		return
	end
	premioCard.Visible = true
	premioIcone.Text = if fatia then fatia.Icone else "🎁"
	premioTexto.Text = textoPremio
	premioTexto.TextColor3 = if fatia then fatia.Cor else Color3.new(1, 1, 1)
	-- Enquanto o prêmio aparece, a legenda de chances sai de cena.
	local legendaAtual = premioCard.Parent and premioCard.Parent:FindFirstChild("Legenda")
	if legendaAtual and legendaAtual:IsA("GuiObject") then
		legendaAtual.Visible = false
	end
	premioCard.Size = UDim2.new(0, 320, 0, 40)
	TweenService:Create(premioCard, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 420, 0, 48),
	}):Play()
	explodirParticulas()
	Sons.tocar("Premio")
end

local function girar(indice: number, textoPremio: string)
	if girando or not disco then
		return
	end
	girando = true
	local alvo = -90 - (indice - 1) * 72
	local final = alvo - 360 * 5
	local tween = TweenService:Create(
		disco,
		TweenInfo.new(4.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Rotation = final }
	)
	tween:Play()
	-- Ticks com espaçamento crescente: o disco "desacelera" no som também.
	for passo = 1, 10 do
		local atraso = 0.12 * passo + 0.05 * passo * passo
		task.delay(atraso, function()
			if girando then
				Sons.tocar("Clique")
			end
		end)
	end
	tween.Completed:Once(function()
		girando = false
		mostrarPremio(indice, textoPremio)
	end)
end

local function enviar(modo: string, giros: number)
	if girando or not evento then
		return
	end
	girando = true
	if status then
		status.Text = "Girando..."
		status.TextColor3 = Color3.fromRGB(214, 218, 228)
	end
	evento:FireServer("Roleta", { Modo = modo, Giros = giros })
	-- Trava de segurança: se o servidor não responder, libera a UI em 6 s.
	task.delay(6, function()
		girando = false
	end)
end

function RoletaController.iniciar(remoto: RemoteEvent, fecharCallback: () -> ())
	evento = remoto
	aoFechar = fecharCallback
end

function RoletaController.estado(dados: any)
	if type(dados) ~= "table" then
		return
	end
	gratisEm = tonumber(dados.RoletaGratisEm) or gratisEm
	bonusSpins = tonumber(dados.BonusSpins) or bonusSpins
	if card and card.Visible then
		atualizarBotoes()
	end
end

function RoletaController.erro(motivo: string)
	local mapa: { [string]: string } = {
		espera = "Aguarde o giro grátis ficar disponível.",
		gemas = "Gemas insuficientes para esse pacote.",
		pets = "Inventário de Pets cheio: funda ou libere espaço primeiro.",
		robux = "Compras em R$ chegam na próxima atualização.",
		invalido = "Pacote de giros inválido.",
	}
	girando = false
	if status then
		status.Text = mapa[motivo] or "Não foi possível girar agora."
		status.TextColor3 = VERMELHO
	end
	Sons.tocar("Erro")
end

function RoletaController.resultado(carga: any)
	girando = false
	if type(carga) ~= "table" or type(carga.Resultados) ~= "table" then
		return
	end
	gratisEm = tonumber(carga.GratisEm) or gratisEm
	atualizarBotoes()
	local resultados = carga.Resultados
	local primeiro = resultados[1]
	if not primeiro then
		return
	end
	local resumo = tostring(primeiro.Texto)
	if #resultados > 1 then
		resumo = "+" .. (#resultados - 1) .. " prêmios além de " .. resumo
	end
	if status then
		status.Text = "Sorte grande!"
		status.TextColor3 = Color3.fromRGB(126, 226, 120)
	end
	girar(tonumber(primeiro.Indice) or 1, resumo)
end

function RoletaController.abrir()
	if not gui then
		return
	end
	gui.Enabled = true
	atualizarBotoes()
end

function RoletaController.fechar()
	if gui then
		gui.Enabled = false
	end
	if premioCard then
		premioCard.Visible = false
	end
end

function RoletaController.estaAberto(): boolean
	return gui ~= nil and gui.Enabled
end

-- Gancho de QA: abre o modal e anima uma vitória sem depender do servidor.
function RoletaController.demo()
	RoletaController.abrir()
	task.delay(0.5, function()
		girar(3, "+15 Gemas")
	end)
end

local function montar()
	local playerGui = jogador:WaitForChild("PlayerGui")
	local tela = Instance.new("ScreenGui")
	tela.Name = "AetherRoleta"
	tela.ResetOnSpawn = false
	tela.DisplayOrder = 100
	tela.Enabled = false
	tela.Parent = playerGui
	gui = tela

	local fundo = Instance.new("TextButton")
	fundo.Name = "Fundo"
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = Color3.new(0, 0, 0)
	fundo.BackgroundTransparency = 0.45
	fundo.Text = ""
	fundo.AutoButtonColor = false
	fundo.ZIndex = 1
	fundo.Parent = tela
	fundo.MouseButton1Click:Connect(function()
		if aoFechar then
			aoFechar()
		else
			RoletaController.fechar()
		end
	end)

	local janela = Instance.new("Frame")
	janela.Name = "Card"
	janela.AnchorPoint = Vector2.new(0.5, 0.5)
	janela.Position = UDim2.new(0.5, 0, 0.5, 0)
	janela.Size = UDim2.new(0, 580, 0, 620)
	janela.BackgroundColor3 = Color3.fromRGB(248, 245, 236)
	janela.BorderSizePixel = 0
	janela.ZIndex = 4
	janela.Parent = tela
	card = janela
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

	local sub = texto(janela, "Sub", "Um giro grátis a cada 3 horas · prêmios instantâneos", 14)
	sub.Size = UDim2.new(1, -180, 0, 20)
	sub.Position = UDim2.new(0, 20, 0, 55)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.BackgroundColor3 = Color3.fromRGB(34, 38, 54)
	sub.BackgroundTransparency = 0.12
	sub.ZIndex = 6
	local cantoSub = Instance.new("UICorner")
	cantoSub.CornerRadius = UDim.new(1, 0)
	cantoSub.Parent = sub
	local padSub = Instance.new("UIPadding")
	padSub.PaddingLeft = UDim.new(0, 8)
	padSub.PaddingRight = UDim.new(0, 8)
	padSub.Parent = sub

	local fechar = Instance.new("TextButton")
	fechar.Name = "Fechar"
	fechar.AnchorPoint = Vector2.new(1, 0)
	fechar.Position = UDim2.new(1, -120, 0, 12)
	fechar.Size = UDim2.new(0, 46, 0, 46)
	fechar.BackgroundColor3 = VERMELHO
	fechar.Text = "X"
	fechar.Font = Enum.Font.GothamBlack
	fechar.TextSize = 22
	fechar.TextColor3 = Color3.new(1, 1, 1)
	fechar.ZIndex = 8
	fechar.Parent = janela
	local cantoFechar = Instance.new("UICorner")
	cantoFechar.CornerRadius = UDim.new(0, 10)
	cantoFechar.Parent = fechar
	contorno(fechar, 3)
	fechar.MouseButton1Click:Connect(function()
		if aoFechar then
			aoFechar()
		else
			RoletaController.fechar()
		end
	end)

	local area = Instance.new("Frame")
	area.Name = "Area"
	area.Position = UDim2.new(0, 0, 0, 82)
	area.Size = UDim2.new(1, 0, 0, 320)
	area.BackgroundTransparency = 1
	area.ZIndex = 4
	area.Parent = janela
	montarDisco(area)

	-- Ponteiro: losango branco preso no topo do disco.
	local seta = Instance.new("Frame")
	seta.Name = "Ponteiro"
	seta.AnchorPoint = Vector2.new(0.5, 0.5)
	seta.Position = UDim2.new(0.5, 0, 0.5, -148)
	seta.Size = UDim2.new(0, 26, 0, 26)
	seta.Rotation = 45
	seta.BackgroundColor3 = Color3.new(1, 1, 1)
	seta.BorderSizePixel = 0
	seta.ZIndex = 10
	seta.Parent = area
	local cantoSeta = Instance.new("UICorner")
	cantoSeta.CornerRadius = UDim.new(0, 5)
	cantoSeta.Parent = seta
	contorno(seta, 3)

	-- Legenda estática das chances: fora do disco, nunca gira com ele.
	local legenda = Instance.new("Frame")
	legenda.Name = "Legenda"
	legenda.Position = UDim2.new(0, 24, 0, 404)
	legenda.Size = UDim2.new(1, -48, 0, 30)
	legenda.BackgroundTransparency = 1
	legenda.ZIndex = 5
	legenda.Parent = janela
	local linhaLegenda = Instance.new("UIListLayout")
	linhaLegenda.FillDirection = Enum.FillDirection.Horizontal
	linhaLegenda.HorizontalAlignment = Enum.HorizontalAlignment.Center
	linhaLegenda.Padding = UDim.new(0, 8)
	linhaLegenda.Parent = legenda
	-- Rótulo curto por fatia: o nome completo não cabe em 100 px com 5 chips.
	local rotuloCurto: { [string]: string } = {
		ouro = "Ouro",
		gemas = "+15 Gemas",
		pocao_ouro = "Poção Ouro",
		pocao_dano = "Poção Dano",
		pet_lendario = "Pet Lendário",
	}
	for indice, fatia in ipairs(RoletaConfig.Fatias) do
		local chip = Instance.new("TextLabel")
		chip.Name = "Chance" .. indice
		chip.LayoutOrder = indice
		chip.Size = UDim2.new(0, 100, 0, 28)
		chip.BackgroundColor3 = fatia.Cor
		chip.Text = (rotuloCurto[fatia.Id] or fatia.Nome) .. " · " .. fatia.Peso .. "%"
		chip.Font = Enum.Font.GothamBold
		chip.TextScaled = true
		chip.ZIndex = 6
		chip.Parent = legenda
		local limiteChip = Instance.new("UITextSizeConstraint")
		limiteChip.MaxTextSize = 11
		limiteChip.MinTextSize = 8
		limiteChip.Parent = chip
		local cantoChip = Instance.new("UICorner")
		cantoChip.CornerRadius = UDim.new(1, 0)
		cantoChip.Parent = chip
		local bordaChip = Instance.new("UIStroke")
		bordaChip.Color = ESCURO
		bordaChip.Thickness = 2
		bordaChip.Parent = chip
	end

	local pParticulas = Instance.new("Frame")
	pParticulas.Name = "Particulas"
	pParticulas.Size = UDim2.fromScale(1, 1)
	pParticulas.BackgroundTransparency = 1
	pParticulas.ZIndex = 20
	pParticulas.Parent = janela
	particulas = pParticulas

	local pPremio = Instance.new("Frame")
	pPremio.Name = "Premio"
	pPremio.AnchorPoint = Vector2.new(0.5, 0.5)
	pPremio.Position = UDim2.new(0.5, 0, 0, 404)
	pPremio.Size = UDim2.new(0, 420, 0, 48)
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

	local base = Instance.new("Frame")
	base.Name = "Acoes"
	base.Position = UDim2.new(0, 0, 1, -168)
	base.Size = UDim2.new(1, 0, 0, 156)
	base.BackgroundTransparency = 1
	base.ZIndex = 4
	base.Parent = janela

	local stStatus = texto(base, "Status", "Boa sorte!", 14, Color3.new(1, 1, 1))
	stStatus.Position = UDim2.new(0.5, -150, 0, 0)
	stStatus.Size = UDim2.new(0, 300, 0, 22)
	stStatus.BackgroundColor3 = Color3.fromRGB(34, 38, 54)
	stStatus.BackgroundTransparency = 0.12
	stStatus.TextXAlignment = Enum.TextXAlignment.Center
	stStatus.ZIndex = 5
	local cantoStatus = Instance.new("UICorner")
	cantoStatus.CornerRadius = UDim.new(1, 0)
	cantoStatus.Parent = stStatus
	status = stStatus

	local bgGratis = Instance.new("TextButton")
	bgGratis.Name = "Gratis"
	bgGratis.AnchorPoint = Vector2.new(0.5, 0)
	bgGratis.Position = UDim2.new(0.5, 0, 0, 24)
	bgGratis.Size = UDim2.new(0, 260, 0, 50)
	bgGratis.BackgroundColor3 = Color3.fromRGB(64, 214, 122)
	bgGratis.Text = ""
	bgGratis.AutoButtonColor = true
	bgGratis.ZIndex = 5
	bgGratis.Parent = base
	botaoGratis = bgGratis
	local cantoGratis = Instance.new("UICorner")
	cantoGratis.CornerRadius = UDim.new(0, 14)
	cantoGratis.Parent = bgGratis
	contorno(bgGratis, 3)
	local rotuloGratis = texto(bgGratis, "Rotulo", "GIRO GRÁTIS!", 18)
	rotuloGratis.Size = UDim2.fromScale(1, 1)
	rotuloGratis.TextXAlignment = Enum.TextXAlignment.Center
	rotuloGratis.ZIndex = 6
	bgGratis.MouseButton1Click:Connect(function()
		if not girando then
			enviar("Gratis", 1)
		end
	end)

	local linha = Instance.new("Frame")
	linha.Name = "Pacotes"
	linha.Position = UDim2.new(0, 24, 0, 84)
	linha.Size = UDim2.new(1, -48, 0, 42)
	linha.BackgroundTransparency = 1
	linha.ZIndex = 4
	linha.Parent = base
	local grade = Instance.new("UIListLayout")
	grade.FillDirection = Enum.FillDirection.Horizontal
	grade.Padding = UDim.new(0, 8)
	grade.SortOrder = Enum.SortOrder.LayoutOrder
	grade.Parent = linha

	for _, preco in ipairs(RoletaConfig.Precos) do
		local pacote = Instance.new("TextButton")
		pacote.Name = "Giro" .. preco.Giros
		pacote.LayoutOrder = preco.Giros
		pacote.Size = UDim2.new(0, 158, 0, 42)
		pacote.BackgroundColor3 = CIANO
		pacote.Text = preco.Giros
			.. " Giro"
			.. (if preco.Giros > 1 then "s" else "")
			.. " · "
			.. preco.Gemas
			.. " Gemas"
		pacote.Font = Enum.Font.GothamBold
		pacote.TextSize = 14
		pacote.TextYAlignment = Enum.TextYAlignment.Center
		pacote.TextColor3 = Color3.new(1, 1, 1)
		pacote.ZIndex = 5
		pacote.Parent = linha
		local cantoPacote = Instance.new("UICorner")
		cantoPacote.CornerRadius = UDim.new(0, 12)
		cantoPacote.Parent = pacote
		contorno(pacote, 2)
		pacote.MouseButton1Click:Connect(function()
			if not girando then
				enviar("Gemas", preco.Giros)
			end
		end)
	end

	local brRobux = Instance.new("TextButton")
	brRobux.Name = "Robux"
	brRobux.Position = UDim2.new(0, 24, 0, 132)
	brRobux.Size = UDim2.new(1, -48, 0, 18)
	-- Pílula escura: texto branco em card creme precisa de fundo.
	brRobux.BackgroundColor3 = Color3.fromRGB(34, 38, 54)
	brRobux.BackgroundTransparency = 0
	brRobux.Text = "R$ 19 · 49 · 149 (em breve)"
	brRobux.Font = Enum.Font.GothamBold
	brRobux.TextSize = 12
	brRobux.TextColor3 = Color3.new(1, 1, 1)
	brRobux.ZIndex = 5
	brRobux.Parent = base
	botaoRobux = brRobux
	brRobux.MouseButton1Click:Connect(function()
		if not girando then
			enviar("Robux", 1)
		end
	end)

	atualizarBotoes()
	-- Símbolos do disco e do prêmio viram ImageLabel do IconsConfig.
	IconeTexto.aplicar(tela)
end

task.spawn(function()
	montar()
	-- Enquanto o modal está aberto, o cronômetro do giro grátis corre na tela.
	while true do
		task.wait(1)
		if gui and gui.Enabled then
			atualizarBotoes()
		end
	end
end)

return RoletaController
