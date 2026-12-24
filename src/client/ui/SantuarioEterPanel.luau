--!strict
-- Santuário de Éter: status ao vivo do evento e regras reais do GameConfig.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiTheme = require(script.Parent.Parent.UiTheme)
local SaldoChip = require(script.Parent.SaldoChip)
local Config = require(ReplicatedStorage.Shared.GameConfig)

local SantuarioEterPanel = {}

local _guiRef: ScreenGui? = nil
local eventoRef: RemoteEvent? = nil
local fecharFn: (() -> ())? = nil
local raiz: Frame? = nil
local statusLbl: TextLabel? = nil
local cristalValor: TextLabel? = nil
local cristalDetalhe: TextLabel? = nil
local token = 0

-- Rótulo padrão do painel: sem contorno em texto pequeno (evita borrão).
local function label(
	pai: Instance,
	nome: string,
	texto: string,
	pos: UDim2,
	tam: UDim2,
	cor: Color3,
	tamanho: number
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = nome
	l.Position = pos
	l.Size = tam
	l.BackgroundTransparency = 1
	l.Text = texto
	l.TextColor3 = cor
	l.TextSize = tamanho
	l.Font = Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextStrokeTransparency = 1
	l.ZIndex = 12
	l.Parent = pai
	return l
end

local function cartao(pai: Instance, nome: string, pos: UDim2, tam: UDim2, cor: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = nome
	f.Position = pos
	f.Size = tam
	f.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
	f.BackgroundTransparency = 0
	f.BorderSizePixel = 0
	f.ZIndex = 11
	f.Parent = pai
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = cor
	s.Thickness = 1.4
	s.Transparency = 0.35
	s.Parent = f
	return f
end

local function mmss(segundos: number): string
	local s = math.max(0, math.floor(segundos))
	return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

local function atualizar()
	local f = raiz
	if not (f and f.Visible) then
		return
	end
	local pasta = ReplicatedStorage:FindFirstChild("EterStatus")
	local ativo = pasta and pasta:GetAttribute("Ativo") == true
	local restante = tonumber(pasta and pasta:GetAttribute("Restante")) or 0
	if ativo then
		local vida = tonumber(pasta and pasta:GetAttribute("Vida")) or Config.Eter.MaxHP
		local maxVida = tonumber(pasta and pasta:GetAttribute("MaxVida")) or Config.Eter.MaxHP
		if statusLbl then
			statusLbl.Text = "ATIVO AGORA · Vale Cristalino"
			statusLbl.TextColor3 = Color3.fromRGB(120, 255, 175)
		end
		if cristalValor then
			cristalValor.Text = string.format("HP %d / %d", math.ceil(vida), math.ceil(maxVida))
			cristalValor.TextColor3 = Color3.fromRGB(150, 235, 255)
		end
		if cristalDetalhe then
			cristalDetalhe.Text = "Colapso em " .. mmss(restante)
		end
	else
		if statusLbl then
			statusLbl.Text = "Próximo evento em " .. mmss(restante)
			statusLbl.TextColor3 = Color3.fromRGB(255, 210, 120)
		end
		if cristalValor then
			cristalValor.Text = "AGUARDANDO"
			cristalValor.TextColor3 = Color3.fromRGB(210, 220, 238)
		end
		if cristalDetalhe then
			cristalDetalhe.Text = "Surge no Vale Cristalino (Zona 2)"
		end
	end
end

-- Recupera a janela já montada: robusto mesmo se abrir() rodar antes da hora.
local function vincularRaiz()
	local g = _guiRef
	if not g then
		return
	end
	local existente = g:FindFirstChild("JanelaSantuarioEter")
	if existente and existente:IsA("Frame") then
		raiz = existente
		statusLbl = existente:FindFirstChild("Status") :: TextLabel?
		local cardCristalExistente = existente:FindFirstChild("CardCristal")
		if cardCristalExistente then
			cristalValor = cardCristalExistente:FindFirstChild("Valor") :: TextLabel?
			cristalDetalhe = cardCristalExistente:FindFirstChild("Detalhe") :: TextLabel?
		end
	end
end

function SantuarioEterPanel.montar(gui: ScreenGui, evento: RemoteEvent, aoFechar: () -> ())
	_guiRef = gui
	eventoRef = evento
	fecharFn = aoFechar
	if gui:FindFirstChild("JanelaSantuarioEter") then
		-- Reaproveita a janela existente e restaura as referências dos rótulos.
		vincularRaiz()
		return
	end

	local f = Instance.new("Frame")
	f.Name = "JanelaSantuarioEter"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	-- Compacto: cabe entre a BarraTopo e a faixa da hotbar no desktop/mobile.
	f.Size = UDim2.fromScale(0.62, 0.52)
	f.BackgroundColor3 = UiTheme.Fundo
	f.BackgroundTransparency = 0
	f.BorderSizePixel = 0
	f.Visible = false
	f.ClipsDescendants = false
	f.ZIndex = 10
	f.Parent = gui
	local limite = Instance.new("UISizeConstraint")
	limite.MinSize = Vector2.new(340, 400)
	limite.MaxSize = Vector2.new(640, 440)
	limite.Parent = f
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 14)
	canto.Parent = f
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(110, 220, 210)
	borda.Thickness = 1.6
	borda.Transparency = 0.3
	borda.Parent = f
	local filete = Instance.new("Frame")
	filete.Size = UDim2.new(1, 0, 0, 2)
	filete.BackgroundColor3 = Color3.fromRGB(140, 235, 220)
	filete.BorderSizePixel = 0
	filete.ZIndex = 12
	filete.Parent = f

	local titulo = label(
		f,
		"Titulo",
		"SANTUÁRIO DE ÉTER",
		UDim2.new(0, 18, 0, 12),
		UDim2.new(1, -250, 0, 28),
		Color3.fromRGB(150, 240, 225),
		20
	)
	titulo.Font = Enum.Font.GothamBlack

	-- X vermelho glossy do Design System, sempre acima do conteúdo.
	local fechar = UiTheme.botao({
		pai = f,
		nome = "Fechar",
		texto = "X",
		posicao = UDim2.new(1, -50, 0, 8),
		tamanho = UDim2.fromOffset(40, 40),
		cor = UiTheme.Vermelho,
		raio = 10,
		fonte = UiTheme.Titulo,
		tamanhoTexto = 22,
		minTexto = 18,
		clique = function()
			if fecharFn then
				fecharFn()
			end
		end,
	})
	fechar.ZIndex = 14
	local fundoFechar = fechar:FindFirstChild("Fundo")
	if fundoFechar and fundoFechar:IsA("GuiObject") then
		fundoFechar.ZIndex = 13
	end
	-- Chip de saldo no topo direito, acima dos rótulos (atualizado pelo HUD).
	SaldoChip.garantir(f, UDim2.new(1, -72, 0, 10), 16, 176)

	statusLbl = label(
		f,
		"Status",
		"Próximo evento em --:--",
		UDim2.new(0, 18, 0, 44),
		UDim2.new(1, -36, 0, 24),
		Color3.fromRGB(255, 210, 120),
		15
	)
	local explicacao = label(
		f,
		"Explicacao",
		string.format(
			"O Cristal de Éter surge a cada %ds no Vale Cristalino e dura %ds. Bata para ganhar fragmentos, ouro e buff de dano (requer Extrator Tier %d).",
			Config.Eter.Intervalo,
			Config.Eter.Duracao,
			Config.Eter.RequiredTier
		),
		UDim2.new(0, 18, 0, 72),
		UDim2.new(1, -36, 0, 72),
		Color3.fromRGB(214, 224, 240),
		13
	)
	explicacao.TextWrapped = true
	explicacao.TextYAlignment = Enum.TextYAlignment.Top
	explicacao.Font = Enum.Font.Gotham

	local cardCristal =
		cartao(f, "CardCristal", UDim2.new(0, 16, 0, 152), UDim2.new(1, -32, 0, 74), Color3.fromRGB(100, 220, 255))
	label(
		cardCristal,
		"Titulo",
		"CRISTAL DE ÉTER",
		UDim2.new(0, 12, 0, 6),
		UDim2.new(1, -24, 0, 16),
		Color3.fromRGB(150, 230, 255),
		12
	)
	cristalValor = label(
		cardCristal,
		"Valor",
		"AGUARDANDO",
		UDim2.new(0, 12, 0, 22),
		UDim2.new(1, -24, 0, 24),
		Color3.fromRGB(210, 220, 238),
		17
	)
	cristalDetalhe = label(
		cardCristal,
		"Detalhe",
		"Surge no Vale Cristalino (Zona 2)",
		UDim2.new(0, 12, 0, 46),
		UDim2.new(1, -24, 0, 20),
		Color3.fromRGB(180, 194, 214),
		12
	)
	if cristalDetalhe then
		cristalDetalhe.Font = Enum.Font.Gotham
	end

	local cardRecompensa =
		cartao(f, "CardRecompensa", UDim2.new(0, 16, 0, 236), UDim2.new(0.48, -8, 0, 74), Color3.fromRGB(255, 205, 90))
	label(
		cardRecompensa,
		"Titulo",
		"RECOMPENSA",
		UDim2.new(0, 12, 0, 6),
		UDim2.new(1, -24, 0, 16),
		Color3.fromRGB(255, 220, 130),
		12
	)
	label(
		cardRecompensa,
		"Valor",
		"+" .. tostring(Config.Eter.Recompensa) .. " fragmentos",
		UDim2.new(0, 12, 0, 22),
		UDim2.new(1, -24, 0, 24),
		Color3.fromRGB(255, 225, 140),
		16
	)
	label(
		cardRecompensa,
		"Detalhe",
		"+" .. tostring(Config.Eter.OuroBonus) .. " ouro ao quebrar",
		UDim2.new(0, 12, 0, 46),
		UDim2.new(1, -24, 0, 20),
		Color3.fromRGB(214, 202, 174),
		12
	)

	local cardBuff =
		cartao(f, "CardBuff", UDim2.new(0.52, 0, 0, 236), UDim2.new(0.48, -16, 0, 74), Color3.fromRGB(150, 235, 180))
	label(
		cardBuff,
		"Titulo",
		"BUFF DO ÉTER",
		UDim2.new(0, 12, 0, 6),
		UDim2.new(1, -24, 0, 16),
		Color3.fromRGB(150, 235, 180),
		12
	)
	local buffValor = string.format(
		"x%d,%d dano",
		math.floor(Config.Eter.BuffDano),
		math.floor((Config.Eter.BuffDano % 1) * 10 + 0.5)
	)
	label(
		cardBuff,
		"Valor",
		buffValor,
		UDim2.new(0, 12, 0, 22),
		UDim2.new(1, -24, 0, 24),
		Color3.fromRGB(170, 255, 200),
		16
	)
	label(
		cardBuff,
		"Detalhe",
		"por " .. tostring(Config.Eter.BuffDuracao) .. "s na extração",
		UDim2.new(0, 12, 0, 46),
		UDim2.new(1, -24, 0, 20),
		Color3.fromRGB(190, 214, 198),
		12
	)

	local rodape = label(
		f,
		"Rodape",
		"Evento global: o cristal aparece para todos no servidor.",
		UDim2.new(0, 18, 1, -82),
		UDim2.new(1, -36, 0, 20),
		Color3.fromRGB(214, 226, 242),
		12
	)
	rodape.Font = Enum.Font.Gotham
	rodape.TextXAlignment = Enum.TextXAlignment.Center

	local btIr = Instance.new("TextButton")
	btIr.Name = "BtIrCristal"
	btIr.Position = UDim2.new(0, 16, 1, -54)
	btIr.Size = UDim2.new(0.62, -24, 0, 40)
	btIr.Text = "IR ATÉ O CRISTAL"
	btIr.Font = Enum.Font.GothamBlack
	btIr.TextSize = 14
	btIr.TextColor3 = Color3.fromRGB(24, 18, 6)
	btIr.BackgroundColor3 = Color3.fromRGB(255, 205, 74)
	btIr.BorderSizePixel = 0
	btIr.ZIndex = 13
	btIr.Parent = f
	Instance.new("UICorner", btIr).CornerRadius = UDim.new(0, 10)
	local gradienteIr = Instance.new("UIGradient")
	gradienteIr.Color = ColorSequence.new(Color3.fromRGB(255, 224, 120), Color3.fromRGB(222, 160, 38))
	gradienteIr.Rotation = 90
	gradienteIr.Parent = btIr
	local bordaIr = Instance.new("UIStroke")
	bordaIr.Color = Color3.fromRGB(120, 82, 18)
	bordaIr.Thickness = 1.5
	bordaIr.Parent = btIr
	btIr.MouseButton1Click:Connect(function()
		local ev = eventoRef
		if ev then
			ev:FireServer("IrSantuarioEter")
		end
		if fecharFn then
			fecharFn()
		end
	end)

	-- FECHAR glossy do Design System.
	local btFechar = UiTheme.botao({
		pai = f,
		nome = "BtFechar",
		texto = "FECHAR",
		posicao = UDim2.new(0.64, 8, 1, -54),
		tamanho = UDim2.new(0.36, -24, 0, 40),
		cor = Color3.fromRGB(70, 78, 92),
		raio = 10,
		fonte = UiTheme.CorpoBold,
		tamanhoTexto = 16,
		minTexto = 12,
		clique = function()
			if fecharFn then
				fecharFn()
			end
		end,
	})
	btFechar.ZIndex = 13
	local fundoBtFechar = btFechar:FindFirstChild("Fundo")
	if fundoBtFechar and fundoBtFechar:IsA("GuiObject") then
		fundoBtFechar.ZIndex = 12
	end

	raiz = f
	atualizar()
end

function SantuarioEterPanel.abrir()
	if not raiz then
		vincularRaiz()
	end
	if not raiz then
		return
	end
	raiz.Visible = true
	token += 1
	local meuToken = token
	atualizar()
	task.spawn(function()
		while token == meuToken and raiz and raiz.Visible do
			atualizar()
			task.wait(0.25)
		end
	end)
end

function SantuarioEterPanel.fechar()
	token += 1
	if raiz then
		raiz.Visible = false
	end
end

function SantuarioEterPanel.estaAberto(): boolean
	return raiz ~= nil and raiz.Visible
end

return SantuarioEterPanel
