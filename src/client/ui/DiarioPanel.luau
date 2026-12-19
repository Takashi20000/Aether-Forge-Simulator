--!strict
-- Diario (B4): colecao real de pets + missoes, sem vazar atributos nao descobertos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiTheme = require(script.Parent.Parent.UiTheme)
local _Economy = require(ReplicatedStorage.Shared.Economy)
local DiarioConfig = require(ReplicatedStorage.Shared.config.DiarioConfig)
local BoostConfig = require(ReplicatedStorage.Shared.config.BoostConfig)

type Estado = { [string]: any }

local DiarioPanel = {}

local guiRef: ScreenGui? = nil
local eventoRef: RemoteEvent? = nil
local fecharFn: (() -> ())? = nil
local abaAtual = "Colecao"

local CORES: { [string]: Color3 } = {
	Comum = Color3.fromRGB(180, 186, 196),
	Incomum = Color3.fromRGB(90, 210, 120),
	Raro = Color3.fromRGB(90, 170, 255),
	Epico = Color3.fromRGB(185, 120, 255),
	Lendario = Color3.fromRGB(255, 196, 80),
	Mitico = Color3.fromRGB(255, 120, 210),
}

local ESTRELAS: { [string]: number } = {
	Comum = 1,
	Incomum = 2,
	Raro = 3,
	Epico = 4,
	Lendario = 5,
	Mitico = 5,
}

local function corRaridade(nome: string): Color3
	return CORES[nome] or CORES.Comum
end

local function textoEstrelas(raridade: string): string
	return string.rep("*", ESTRELAS[raridade] or 1)
end

-- Nome amigável de poção (ex.: vel_15 -> "Poção Velocidade +25% (15min)").
local function nomePocao(chave: string): string
	local item = (BoostConfig.Itens :: any)[chave]
	if type(item) ~= "table" then
		return "Poção"
	end
	local idx = string.find(chave, "_", 1, true)
	local minutos = tonumber(string.sub(chave, (idx or 0) + 1)) or 0
	return string.format(
		"Poção %s +%d%% (%dmin)",
		tostring(item.Tipo),
		math.floor((tonumber(item.Bonus) or 0) * 100),
		minutos
	)
end

-- Texto de recompensa objetivo e curto para missões e diárias.
local function textoRecompensa(m: any): string
	local partes: { string } = {}
	if type(m) ~= "table" then
		return ""
	end
	if type(m.Pocao) == "string" and m.Pocao ~= "" then
		table.insert(partes, nomePocao(m.Pocao))
	end
	local ouro = tonumber(m.Ouro) or 0
	if ouro > 0 then
		table.insert(partes, "+" .. UiTheme.numero(ouro) .. " Ouro")
	end
	local gemas = tonumber(m.Gemas) or 0
	if gemas > 0 then
		table.insert(partes, "+" .. tostring(gemas) .. " Gemas")
	end
	if #partes == 0 then
		return "Recompensa"
	end
	return table.concat(partes, " · ")
end

local function textoRecompensaMarco(marco: any): string
	if type(marco) ~= "table" then
		return ""
	end
	local tipo = tostring(marco.RecompensaTipo or "")
	if tipo == "Ouro" then
		return "+" .. UiTheme.numero(tonumber(marco.Valor) or 0) .. " Ouro"
	elseif tipo == "Gemas" then
		return "+" .. tostring(tonumber(marco.Valor) or 0) .. " Gemas"
	elseif tipo == "Pocao" then
		return nomePocao(tostring(marco.RecompensaId or ""))
	end
	return ""
end

local function estilizarBotao(b: TextButton, texto: string, cor: Color3?)
	b.Text = texto
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = UiTheme.Corpo
	b.TextSize = 13
	b.AutoButtonColor = true
	b.BackgroundColor3 = cor or UiTheme.Cartao
	b.BorderSizePixel = 0
	local canto = b:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	local corner = canto :: UICorner
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = b
	local borda = b:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	local stroke = borda :: UIStroke
	stroke.Color = Color3.fromRGB(20, 24, 34)
	stroke.Thickness = 1.5
	stroke.Parent = b
end

local function mkLabel(
	pai: Instance,
	nome: string,
	texto: string,
	pos: UDim2,
	tam: UDim2,
	cor: Color3?,
	size: number?
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = nome
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = tam
	l.Text = texto
	l.TextColor3 = cor or UiTheme.Texto
	l.Font = UiTheme.Corpo
	l.TextSize = size or 14
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Parent = pai
	return l
end

local function obterJanela(): Frame?
	local g = guiRef
	if not g then
		return nil
	end
	local j = g:FindFirstChild("JanelaDiario")
	if j and j:IsA("Frame") then
		return j
	end
	return nil
end

local function mostrarAba(nome: string)
	abaAtual = nome
	local janela = obterJanela()
	if not janela then
		return
	end
	local conteudo = janela:FindFirstChild("Conteudo")
	if not conteudo then
		return
	end
	local colecao = conteudo:FindFirstChild("Colecao")
	local missoes = conteudo:FindFirstChild("Missoes")
	if colecao and colecao:IsA("GuiObject") then
		colecao.Visible = nome == "Colecao"
	end
	if missoes and missoes:IsA("GuiObject") then
		missoes.Visible = nome == "Missoes"
	end
	for _, id in ipairs({ "AbaColecao", "AbaMissoes" }) do
		local bt = janela:FindFirstChild(id)
		if bt and bt:IsA("TextButton") then
			local ativo = (id == "AbaColecao" and nome == "Colecao") or (id == "AbaMissoes" and nome == "Missoes")
			-- Aba inativa legível: cinza-azulado mais claro que o fundo do modal.
			bt.BackgroundColor3 = if ativo then UiTheme.Dourado else Color3.fromRGB(104, 116, 138)
			bt.TextColor3 = if ativo then Color3.fromRGB(24, 20, 8) else Color3.fromRGB(240, 244, 252)
			local bordaAba = bt:FindFirstChildOfClass("UIStroke")
			if bordaAba then
				bordaAba.Transparency = if ativo then 1 else 0.35
			end
		end
	end
end

local function criarLinhaMissao(pai: Instance, nome: string, ordem: number): Frame
	local linha = Instance.new("Frame")
	linha.Name = nome
	linha.BackgroundColor3 = Color3.fromRGB(28, 34, 48)
	linha.BorderSizePixel = 0
	linha.LayoutOrder = ordem
	linha.Size = UDim2.new(1, -8, 0, 74)
	linha.Parent = pai
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 8)
	canto.Parent = linha
	local txt = mkLabel(linha, "Texto", "...", UDim2.new(0, 10, 0, 5), UDim2.new(1, -150, 0, 20), UiTheme.Texto, 13)
	txt.Font = Enum.Font.GothamBold
	txt.TextTruncate = Enum.TextTruncate.AtEnd
	mkLabel(linha, "Progresso", "0/1", UDim2.new(0, 10, 0, 27), UDim2.new(0, 120, 0, 16), UiTheme.Ciano, 12)
	local recompensa = mkLabel(
		linha,
		"Recompensa",
		"",
		UDim2.new(1, -150, 0, 27),
		UDim2.new(0, 140, 0, 16),
		Color3.fromRGB(255, 214, 120),
		11
	)
	recompensa.TextXAlignment = Enum.TextXAlignment.Right
	recompensa.TextTruncate = Enum.TextTruncate.AtEnd
	local barraFundo = Instance.new("Frame")
	barraFundo.Name = "BarraFundo"
	barraFundo.Position = UDim2.new(0, 10, 0, 58)
	barraFundo.Size = UDim2.new(1, -160, 0, 8)
	barraFundo.BackgroundColor3 = Color3.fromRGB(45, 52, 70)
	barraFundo.BorderSizePixel = 0
	barraFundo.Parent = linha
	local c1 = Instance.new("UICorner")
	c1.CornerRadius = UDim.new(1, 0)
	c1.Parent = barraFundo
	local barra = Instance.new("Frame")
	barra.Name = "Barra"
	barra.Size = UDim2.new(0, 0, 1, 0)
	barra.BackgroundColor3 = UiTheme.Ciano
	barra.BorderSizePixel = 0
	barra.Parent = barraFundo
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(1, 0)
	c2.Parent = barra
	local bt = Instance.new("TextButton")
	bt.Name = "Resgatar"
	bt.AnchorPoint = Vector2.new(1, 0.5)
	bt.Position = UDim2.new(1, -10, 0.5, 0)
	bt.Size = UDim2.new(0, 132, 0, 36)
	bt.Parent = linha
	estilizarBotao(bt, "RESGATAR", Color3.fromRGB(70, 78, 92))
	bt.TextSize = 12
	bt.Font = Enum.Font.GothamBold
	return linha
end

local function preencherMissao(linha: Instance?, m: any, liberada: boolean)
	if not (linha and linha:IsA("Frame")) then
		return
	end
	local txt = linha:FindFirstChild("Texto")
	local prog = linha:FindFirstChild("Progresso")
	local rec = linha:FindFirstChild("Recompensa")
	local barraFundo = linha:FindFirstChild("BarraFundo")
	local barra = barraFundo and barraFundo:FindFirstChild("Barra")
	local bt = linha:FindFirstChild("Resgatar")
	if type(m) ~= "table" then
		if txt and txt:IsA("TextLabel") then
			txt.Text = "-"
		end
		if prog and prog:IsA("TextLabel") then
			prog.Text = ""
		end
		if rec and rec:IsA("TextLabel") then
			rec.Text = ""
		end
		if barra and barra:IsA("Frame") then
			barra.Size = UDim2.new(0, 0, 1, 0)
		end
		if bt and bt:IsA("TextButton") then
			bt.Visible = false
		end
		linha:SetAttribute("MissaoId", nil)
		return
	end
	local meta = math.max(tonumber(m.Quantidade) or 1, 1)
	local atual = math.clamp(tonumber(m.Progresso) or 0, 0, meta)
	local pronto = liberada and atual >= meta and m.Resgatada ~= true
	local texto = tostring(m.Texto or "Missão")
	if not liberada then
		texto = "BLOQUEADO - " .. texto
	end
	if txt and txt:IsA("TextLabel") then
		txt.Text = texto
		txt.TextColor3 = if liberada then UiTheme.Texto else Color3.fromRGB(150, 158, 172)
	end
	if prog and prog:IsA("TextLabel") then
		prog.Text = tostring(atual) .. "/" .. tostring(meta)
	end
	if rec and rec:IsA("TextLabel") then
		rec.Text = textoRecompensa(m)
	end
	if barra and barra:IsA("Frame") then
		barra.Size = UDim2.new(atual / meta, 0, 1, 0)
		barra.BackgroundColor3 = if atual >= meta then UiTheme.Verde else UiTheme.Ciano
	end
	linha:SetAttribute("MissaoId", tostring(m.Id or ""))
	if bt and bt:IsA("TextButton") then
		bt.Visible = true
		bt.Active = pronto
		bt.AutoButtonColor = pronto
		if m.Resgatada == true then
			estilizarBotao(bt, "RESGATADO", Color3.fromRGB(70, 78, 92))
			bt.Active = false
			bt.AutoButtonColor = false
		elseif not liberada then
			estilizarBotao(bt, "BLOQUEADO", Color3.fromRGB(70, 78, 92))
		elseif pronto then
			estilizarBotao(bt, "RESGATAR", UiTheme.Verde)
		else
			estilizarBotao(bt, "EM PROGRESSO", Color3.fromRGB(70, 78, 92))
		end
		bt.TextSize = 12
		bt.Font = Enum.Font.GothamBold
	end
end

local function garantirJanela(): Frame?
	local existente = obterJanela()
	if existente then
		return existente
	end
	if not guiRef then
		-- HUD ainda não montou o painel; ignora silenciosamente (sem quebrar menus).
		return nil
	end

	local janela = Instance.new("Frame")
	janela.Name = "JanelaDiario"
	janela.AnchorPoint = Vector2.new(0.5, 0.5)
	janela.Position = UDim2.fromScale(0.5, 0.5)
	janela.Size = UDim2.fromScale(0.72, 0.76)
	janela.BackgroundColor3 = UiTheme.Fundo
	janela.BackgroundTransparency = 0
	janela.BorderSizePixel = 0
	janela.Visible = false
	-- Impede que a lista longa vaze para fora da borda arredondada do modal.
	janela.ClipsDescendants = true
	janela.ZIndex = 10
	janela.Parent = guiRef
	-- B8: limita modal à área segura e evita estouro em mobile pequeno.
	local existenteLimite = janela:FindFirstChildOfClass("UISizeConstraint")
	local limiteJanela: UISizeConstraint
	if existenteLimite and existenteLimite:IsA("UISizeConstraint") then
		limiteJanela = existenteLimite
	else
		local novo = Instance.new("UISizeConstraint")
		novo.Parent = janela
		limiteJanela = novo
	end
	limiteJanela.MinSize = Vector2.new(320, 260)
	limiteJanela.MaxSize = Vector2.new(980, 700)
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 14)
	canto.Parent = janela
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(70, 88, 120)
	borda.Thickness = 2
	borda.Parent = janela
	local filete = Instance.new("Frame")
	filete.Name = "Filete"
	filete.Size = UDim2.new(1, 0, 0, 2)
	filete.BackgroundColor3 = UiTheme.Dourado
	filete.BorderSizePixel = 0
	filete.Parent = janela

	local titulo =
		mkLabel(janela, "Titulo", "DIÁRIO", UDim2.new(0, 16, 0, 10), UDim2.new(1, -70, 0, 28), UiTheme.Dourado, 22)
	titulo.Font = Enum.Font.GothamBold

	local fechar = Instance.new("TextButton")
	fechar.Name = "Fechar"
	fechar.AnchorPoint = Vector2.new(1, 0)
	fechar.Position = UDim2.new(1, -10, 0, 8)
	fechar.Size = UDim2.new(0, 34, 0, 34)
	fechar.Parent = janela
	estilizarBotao(fechar, "X", Color3.fromRGB(196, 62, 74))
	fechar.MouseButton1Click:Connect(function()
		if fecharFn then
			fecharFn()
		else
			janela.Visible = false
		end
	end)

	local abaColecao = Instance.new("TextButton")
	abaColecao.Name = "AbaColecao"
	abaColecao.Position = UDim2.new(0, 16, 0, 44)
	abaColecao.Size = UDim2.new(0.5, -22, 0, 32)
	abaColecao.Parent = janela
	estilizarBotao(abaColecao, "Coleção", UiTheme.Dourado)
	abaColecao.TextColor3 = Color3.fromRGB(24, 20, 8)
	abaColecao.MouseButton1Click:Connect(function()
		mostrarAba("Colecao")
	end)

	local abaMissoes = Instance.new("TextButton")
	abaMissoes.Name = "AbaMissoes"
	abaMissoes.Position = UDim2.new(0.5, 6, 0, 44)
	abaMissoes.Size = UDim2.new(0.5, -22, 0, 32)
	abaMissoes.Parent = janela
	estilizarBotao(abaMissoes, "Missões", Color3.fromRGB(104, 116, 138))
	abaMissoes.TextColor3 = Color3.fromRGB(240, 244, 252)
	abaMissoes.MouseButton1Click:Connect(function()
		mostrarAba("Missoes")
	end)

	local conteudo = Instance.new("Frame")
	conteudo.Name = "Conteudo"
	conteudo.BackgroundTransparency = 1
	conteudo.Position = UDim2.new(0, 12, 0, 86)
	conteudo.Size = UDim2.new(1, -24, 1, -104)
	conteudo.Parent = janela

	local colecao = Instance.new("Frame")
	colecao.Name = "Colecao"
	colecao.BackgroundTransparency = 1
	colecao.Size = UDim2.fromScale(1, 1)
	colecao.Parent = conteudo

	local resumo = mkLabel(
		colecao,
		"Resumo",
		"Coleção: 0/" .. tostring(DiarioConfig.Total) .. " descobertos",
		UDim2.new(0, 4, 0, 0),
		UDim2.new(1, -8, 0, 20),
		UiTheme.Texto,
		15
	)
	resumo.Font = Enum.Font.GothamBold
	local barraFundo = Instance.new("Frame")
	barraFundo.Name = "BarraFundo"
	barraFundo.Position = UDim2.new(0, 4, 0, 24)
	barraFundo.Size = UDim2.new(1, -8, 0, 12)
	barraFundo.BackgroundColor3 = Color3.fromRGB(42, 48, 64)
	barraFundo.BorderSizePixel = 0
	barraFundo.Parent = colecao
	local cBarra = Instance.new("UICorner")
	cBarra.CornerRadius = UDim.new(1, 0)
	cBarra.Parent = barraFundo
	local barra = Instance.new("Frame")
	barra.Name = "Barra"
	barra.Size = UDim2.new(0, 0, 1, 0)
	barra.BackgroundColor3 = UiTheme.Verde
	barra.BorderSizePixel = 0
	barra.Parent = barraFundo
	local cBarra2 = Instance.new("UICorner")
	cBarra2.CornerRadius = UDim.new(1, 0)
	cBarra2.Parent = barra

	-- Marcos em rolagem horizontal para caber os 5 com fonte legível em qualquer tela.
	local marcos = Instance.new("ScrollingFrame")
	marcos.Name = "Marcos"
	marcos.BackgroundTransparency = 1
	marcos.BorderSizePixel = 0
	marcos.Position = UDim2.new(0, 0, 0, 44)
	marcos.Size = UDim2.new(1, -8, 0, 78)
	marcos.CanvasSize = UDim2.new(0, #DiarioConfig.Marcos * 178, 0, 0)
	marcos.AutomaticCanvasSize = Enum.AutomaticSize.X
	marcos.ScrollingDirection = Enum.ScrollingDirection.X
	marcos.ScrollBarThickness = 5
	marcos.ScrollBarImageColor3 = UiTheme.Dourado
	marcos.Parent = colecao
	local layoutMarcos = Instance.new("UIListLayout")
	layoutMarcos.FillDirection = Enum.FillDirection.Horizontal
	layoutMarcos.Padding = UDim.new(0, 8)
	layoutMarcos.SortOrder = Enum.SortOrder.LayoutOrder
	layoutMarcos.Parent = marcos
	local padMarcos = Instance.new("UIPadding")
	padMarcos.PaddingBottom = UDim.new(0, 8)
	padMarcos.Parent = marcos
	for i, marcoAny in ipairs(DiarioConfig.Marcos) do
		local marco = marcoAny :: any
		local bt = Instance.new("TextButton")
		bt.Name = "Marco_" .. marco.Id
		bt.Size = UDim2.new(0, 170, 0, 68)
		bt.LayoutOrder = i
		bt.Parent = marcos
		estilizarBotao(bt, tostring(marco.Quantidade) .. " pets\n" .. tostring(marco.Texto), Color3.fromRGB(70, 78, 92))
		bt.TextSize = 12
		bt.TextWrapped = true
		bt.Font = Enum.Font.GothamBold
		bt.MouseButton1Click:Connect(function()
			if eventoRef then
				eventoRef:FireServer("ResgatarMarcoDiario", marco.Id)
			end
		end)
	end

	local lista = Instance.new("ScrollingFrame")
	lista.Name = "Lista"
	lista.Position = UDim2.new(0, 0, 0, 128)
	lista.Size = UDim2.new(1, -10, 1, -128)
	lista.BackgroundTransparency = 1
	lista.BorderSizePixel = 0
	lista.ScrollBarThickness = 6
	lista.CanvasSize = UDim2.new(0, 0, 0, 0)
	lista.AutomaticCanvasSize = Enum.AutomaticSize.Y
	lista.ScrollingDirection = Enum.ScrollingDirection.Y
	lista.Parent = colecao
	local grade = Instance.new("UIGridLayout")
	grade.CellPadding = UDim2.new(0, 10, 0, 10)
	grade.CellSize = UDim2.new(0, 150, 0, 106)
	grade.SortOrder = Enum.SortOrder.LayoutOrder
	grade.Parent = lista
	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = lista

	for i, entryAny in ipairs(DiarioConfig.Catalogo) do
		local entry = entryAny :: any
		local nomePet = tostring(entry.Nome)
		local raridade = tostring(entry.Raridade or "Comum")
		local card = Instance.new("Frame")
		card.Name = "Pet_" .. nomePet
		card.BackgroundColor3 = Color3.fromRGB(30, 36, 50)
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.Parent = lista
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0, 10)
		cc.Parent = card
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(80, 88, 104)
		stroke.Thickness = 1.5
		stroke.Parent = card
		local silhueta = mkLabel(
			card,
			"Silhueta",
			"?",
			UDim2.new(0, 0, 0, 28),
			UDim2.new(1, 0, 0, 46),
			Color3.fromRGB(74, 82, 100),
			42
		)
		silhueta.Font = Enum.Font.GothamBold
		silhueta.TextXAlignment = Enum.TextXAlignment.Center
		mkLabel(card, "Nome", "???", UDim2.new(0, 10, 0, 6), UDim2.new(1, -20, 0, 18), UiTheme.Texto, 13).Font =
			Enum.Font.GothamBold
		mkLabel(
			card,
			"Raridade",
			textoEstrelas(raridade),
			UDim2.new(0, 10, 0, 26),
			UDim2.new(1, -20, 0, 15),
			corRaridade(raridade),
			11
		)
		mkLabel(
			card,
			"Status",
			"Bloqueado",
			UDim2.new(0, 10, 0, 82),
			UDim2.new(1, -20, 0, 18),
			Color3.fromRGB(170, 176, 190),
			11
		).TextXAlignment =
			Enum.TextXAlignment.Center
	end

	local missoes = Instance.new("Frame")
	missoes.Name = "Missoes"
	missoes.BackgroundTransparency = 1
	missoes.Size = UDim2.fromScale(1, 1)
	missoes.Visible = false
	missoes.Parent = conteudo

	local cap =
		mkLabel(missoes, "Capitulo", "CAPÍTULO 1", UDim2.new(0, 4, 0, 0), UDim2.new(1, -8, 0, 20), UiTheme.Dourado, 14)
	cap.Font = Enum.Font.GothamBold

	local listaMissoes = Instance.new("ScrollingFrame")
	listaMissoes.Name = "Lista"
	listaMissoes.Position = UDim2.new(0, 0, 0, 28)
	listaMissoes.Size = UDim2.new(1, -10, 1, -28)
	listaMissoes.BackgroundTransparency = 1
	listaMissoes.BorderSizePixel = 0
	listaMissoes.ScrollBarThickness = 6
	listaMissoes.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaMissoes.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaMissoes.Parent = missoes
	local padMissoes = Instance.new("UIPadding")
	padMissoes.PaddingBottom = UDim.new(0, 12)
	padMissoes.PaddingRight = UDim.new(0, 8)
	padMissoes.Parent = listaMissoes
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = listaMissoes

	for i = 1, 5 do
		local linha = criarLinhaMissao(listaMissoes, "Principal" .. i, i)
		local bt = linha:FindFirstChild("Resgatar")
		if bt and bt:IsA("TextButton") then
			bt.MouseButton1Click:Connect(function()
				local id = linha:GetAttribute("MissaoId")
				if eventoRef and type(id) == "string" and id ~= "" then
					eventoRef:FireServer("ResgatarMissao", id)
				end
			end)
		end
	end

	local sep =
		mkLabel(listaMissoes, "Separador", "DIÁRIAS", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 22), UiTheme.Ciano, 13)
	sep.LayoutOrder = 100
	sep.Font = Enum.Font.GothamBold
	for i = 1, 4 do
		local linha = criarLinhaMissao(listaMissoes, "Diaria" .. i, 100 + i)
		local bt = linha:FindFirstChild("Resgatar")
		if bt and bt:IsA("TextButton") then
			bt.MouseButton1Click:Connect(function()
				local id = linha:GetAttribute("MissaoId")
				if eventoRef and type(id) == "string" and id ~= "" then
					eventoRef:FireServer("ResgatarMissao", id)
				end
			end)
		end
	end

	-- Sobe todo o conteúdo acima do fundo do modal (ZIndexBehavior Global).
	for _, d in ipairs(janela:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = math.max(d.ZIndex + 10, 11)
		end
	end
	mostrarAba("Colecao")
	return janela
end

function DiarioPanel.montar(gui: ScreenGui, evento: RemoteEvent, aoFechar: (() -> ())?)
	guiRef = gui
	eventoRef = evento
	fecharFn = aoFechar
	garantirJanela()
end

function DiarioPanel.abrir()
	local janela = garantirJanela()
	if not janela then
		return
	end
	janela.Visible = true
	mostrarAba(abaAtual)
end

function DiarioPanel.fechar()
	local janela = obterJanela()
	if janela then
		janela.Visible = false
	end
end

function DiarioPanel.estaAberto(): boolean
	local janela = obterJanela()
	return janela ~= nil and janela.Visible
end

function DiarioPanel.alternar()
	local janela = garantirJanela()
	if not janela then
		return
	end
	janela.Visible = not janela.Visible
	if janela.Visible then
		mostrarAba(abaAtual)
	end
end

function DiarioPanel.atualizar(estado: Estado)
	local janela = obterJanela()
	if not janela then
		return
	end
	local descobertos = estado.PetsDescobertos
	if type(descobertos) ~= "table" then
		descobertos = {}
	end
	local total: number = DiarioConfig.Total
	-- MESMA regra dos cards ("Descoberto") para cabeçalho, percentual e marcos.
	local qtd = DiarioConfig.ContarDescobertos(descobertos)
	local conteudo = janela:FindFirstChild("Conteudo")
	local colecao = conteudo and conteudo:FindFirstChild("Colecao")
	if colecao then
		local resumo = colecao:FindFirstChild("Resumo")
		if resumo and resumo:IsA("TextLabel") then
			local pct = if total > 0 then math.floor(qtd / total * 100 + 0.5) else 0
			resumo.Text = "Coleção: " .. tostring(qtd) .. "/" .. tostring(total) .. " descobertos (" .. pct .. "%)"
			resumo.TextColor3 = if qtd >= total then UiTheme.Verde else UiTheme.Texto
		end
		local barraFundo = colecao:FindFirstChild("BarraFundo")
		local barra = barraFundo and barraFundo:FindFirstChild("Barra")
		if barra and barra:IsA("Frame") then
			barra.Size = UDim2.new(if total > 0 then qtd / total else 0, 0, 1, 0)
		end
		local marcos = colecao:FindFirstChild("Marcos")
		local resgatados = estado.DiarioMarcosResgatados
		if type(resgatados) ~= "table" then
			resgatados = {}
		end
		if marcos then
			for _, marcoAny in ipairs(DiarioConfig.Marcos) do
				local marco = marcoAny :: any
				local bt = marcos:FindFirstChild("Marco_" .. marco.Id)
				if bt and bt:IsA("TextButton") then
					local ja = (resgatados :: any)[marco.Id] == true
					local pronto = qtd >= marco.Quantidade and not ja
					local rec = textoRecompensaMarco(marco)
					local alvo = tostring(marco.Texto or (tostring(marco.Quantidade) .. " pets"))
					if ja then
						estilizarBotao(bt, alvo .. "\nRESGATADO", Color3.fromRGB(70, 78, 92))
						bt.Active = false
						bt.AutoButtonColor = false
					elseif pronto then
						estilizarBotao(bt, alvo .. "\nPEGAR " .. rec, UiTheme.Verde)
						bt.Active = true
						bt.AutoButtonColor = true
					else
						estilizarBotao(
							bt,
							alvo .. " (" .. tostring(qtd) .. "/" .. tostring(marco.Quantidade) .. ")\n" .. rec,
							Color3.fromRGB(70, 78, 92)
						)
						bt.Active = false
						bt.AutoButtonColor = false
					end
					bt.TextSize = 12
					bt.TextWrapped = true
					bt.Font = Enum.Font.GothamBold
					bt.TextColor3 = if ja then Color3.fromRGB(206, 214, 228) else Color3.new(1, 1, 1)
				end
			end
		end
		local lista = colecao:FindFirstChild("Lista")
		if lista then
			for _, entryAny in ipairs(DiarioConfig.Catalogo) do
				local entry = entryAny :: any
				local nomePet = tostring(entry.Nome)
				local raridade = tostring(entry.Raridade or "Comum")
				local card = lista:FindFirstChild("Pet_" .. nomePet)
				if card and card:IsA("Frame") then
					local descoberto = (descobertos :: any)[nomePet] == true
					local nomeLbl = card:FindFirstChild("Nome")
					local statusLbl = card:FindFirstChild("Status")
					local rarLbl = card:FindFirstChild("Raridade")
					local silhueta = card:FindFirstChild("Silhueta")
					local stroke = card:FindFirstChildOfClass("UIStroke")
					if nomeLbl and nomeLbl:IsA("TextLabel") then
						nomeLbl.Text = if descoberto then nomePet else "???"
					end
					if rarLbl and rarLbl:IsA("TextLabel") then
						-- Descoberto mostra raridade; bloqueado fica em silhueta.
						rarLbl.Text = if descoberto then textoEstrelas(raridade) .. " " .. raridade else "??? Bloqueado"
						rarLbl.TextColor3 = if descoberto then corRaridade(raridade) else Color3.fromRGB(120, 126, 140)
					end
					if silhueta and silhueta:IsA("TextLabel") then
						silhueta.Visible = not descoberto
					end
					if statusLbl and statusLbl:IsA("TextLabel") then
						statusLbl.Text = if descoberto then "Descoberto" else "Abra ovos para revelar"
						statusLbl.TextColor3 = if descoberto then UiTheme.Verde else Color3.fromRGB(150, 156, 170)
					end
					if stroke then
						stroke.Color = if descoberto then corRaridade(raridade) else Color3.fromRGB(80, 88, 104)
						stroke.Thickness = if descoberto then 2 else 1.2
					end
					card.BackgroundColor3 = if descoberto
						then Color3.fromRGB(36, 48, 62)
						else Color3.fromRGB(24, 28, 38)
				end
			end
		end
	end

	local missoes = conteudo and conteudo:FindFirstChild("Missoes")
	local estadoMissoes = estado.Missoes
	if missoes and type(estadoMissoes) == "table" then
		local cap = missoes:FindFirstChild("Capitulo")
		local capitulos = (estadoMissoes :: any).Capitulos
		local atual =
			math.clamp(tonumber((estadoMissoes :: any).CapituloAtual) or 1, 1, math.max(#(capitulos or {}), 1))
		local capAtual = if type(capitulos) == "table" then (capitulos :: any)[atual] else nil
		if cap and cap:IsA("TextLabel") then
			local titulo = ""
			if type(capAtual) == "table" and type((capAtual :: any).Titulo) == "string" then
				titulo = " - " .. (capAtual :: any).Titulo
			end
			cap.Text = "CAPÍTULO " .. tostring(atual) .. titulo
		end
		local listaMissoes = missoes:FindFirstChild("Lista")
		if listaMissoes then
			local missoesCap = if type(capAtual) == "table" then (capAtual :: any).Missoes else {}
			local liberado = type(capAtual) == "table" and (capAtual :: any).Liberado == true
			for i = 1, 5 do
				local m = if type(missoesCap) == "table" then (missoesCap :: any)[i] else nil
				preencherMissao(listaMissoes:FindFirstChild("Principal" .. i), m, liberado)
			end
			local diarias = if type((estadoMissoes :: any).Diarias) == "table"
				then (estadoMissoes :: any).Diarias.Missoes
				else {}
			local sep = listaMissoes:FindFirstChild("Separador")
			if sep and sep:IsA("TextLabel") then
				sep.Text = "DIÁRIAS DE HOJE - recompensas resgatáveis"
			end
			for i = 1, 4 do
				local m = if type(diarias) == "table" then (diarias :: any)[i] else nil
				local linha = listaMissoes:FindFirstChild("Diaria" .. i)
				preencherMissao(linha, m, true)
				if type(m) == "table" then
					local txt = linha and linha:FindFirstChild("Texto")
					if txt and txt:IsA("TextLabel") then
						txt.Text = "Diária: " .. tostring((m :: any).Texto or "Missão diária")
					end
				end
			end
		end
	end
end

return DiarioPanel
