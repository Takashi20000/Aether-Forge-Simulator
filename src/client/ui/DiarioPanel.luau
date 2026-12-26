--!strict
-- Diario (B4): colecao real de pets + missoes, sem vazar atributos nao descobertos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiTheme = require(script.Parent.Parent.UiTheme)
local SfxPlayer = require(script.Parent.Parent.SfxPlayer)
local SaldoChip = require(script.Parent.SaldoChip)
local _Economy = require(ReplicatedStorage.Shared.Economy)
local DiarioConfig = require(ReplicatedStorage.Shared.config.DiarioConfig)
local Retencao = require(ReplicatedStorage.Shared.Retencao)
local BoostConfig = require(ReplicatedStorage.Shared.config.BoostConfig)
local IconsConfig = require(ReplicatedStorage.Shared.config.IconsConfig)
local ModelFactory = require(ReplicatedStorage.Shared.ModelFactory)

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
	local n = math.clamp(ESTRELAS[raridade] or 1, 1, 5)
	-- 5 estrelas reais: cheias coloridas + vazias discretas.
	return string.rep("★", n) .. string.rep("☆", 5 - n)
end

-- Miniatura real da espécie para o card da Coleção: ViewportFrame estático.
local function criarMiniaturaPet(preview: Frame, nomePet: string): ViewportFrame?
	local modelo = ModelFactory.petVisual(nomePet)
	if not modelo then
		return nil
	end
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			if p.Material == Enum.Material.Neon then
				p.Material = Enum.Material.SmoothPlastic
			end
		elseif p:IsA("BillboardGui") or p:IsA("ParticleEmitter") or p:IsA("Trail") or p:IsA("Beam") then
			p:Destroy()
		end
	end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Miniatura"
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = UDim2.fromScale(0.5, 0.5)
	vp.Size = UDim2.fromOffset(36, 36)
	vp.BackgroundTransparency = 1
	vp.ZIndex = 4
	vp.Parent = preview
	local world = Instance.new("WorldModel")
	world.Parent = vp
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = vp
	vp.CurrentCamera = camera
	modelo.Parent = world
	local ok, cf, size = pcall(function()
		return modelo:GetBoundingBox()
	end)
	if ok and size.Magnitude > 0 then
		local centro = cf.Position
		local dist = math.max(size.X, size.Y, size.Z, 1) * 1.85
		camera.CFrame = CFrame.lookAt(centro + Vector3.new(0, size.Y * 0.2, -dist), centro)
	else
		modelo:Destroy()
		vp:Destroy()
		return nil
	end
	return vp
end

-- Nome amigável de poção (ex.: vel_15 -> "Poção Velocidade +25% (15min)").
local function nomePocao(chave: string): string
	local item = (BoostConfig.Itens :: any)[chave]
	if type(item) ~= "table" then
		return "Poção"
	end
	-- Padroniza o tipo com inicial maiuscula (ex.: "sorte" -> "Sorte").
	local tipo = tostring(item.Tipo or "")
	if tipo ~= "" then
		tipo = string.upper(string.sub(tipo, 1, 1)) .. string.sub(tipo, 2)
	end
	local idx = string.find(chave, "_", 1, true)
	local minutos = tonumber(string.sub(chave, (idx or 0) + 1)) or 0
	return string.format("Poção %s +%d%% (%dmin)", tipo, math.floor((tonumber(item.Bonus) or 0) * 100), minutos)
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
	-- Texto branco com um contorno escuro para manter leitura sobre qualquer cor.
	b.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
	b.TextStrokeTransparency = 0.2
end

-- Marco do Diário: 4 blocos separados (título em até 2 linhas, progresso, recompensa e status).
local function montarMarco(bt: TextButton, alvo: string, progresso: string, rec: string)
	bt.Text = ""
	local function linha(nome: string, y: number, h: number, size: number, cor: Color3)
		local l = Instance.new("TextLabel")
		l.Name = nome
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(8, y)
		l.Size = UDim2.new(1, -16, 0, h)
		l.TextColor3 = cor
		l.Font = Enum.Font.GothamBold
		l.TextSize = size
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.TextYAlignment = Enum.TextYAlignment.Center
		l.TextWrapped = false
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.TextStrokeTransparency = 1
		l.ZIndex = 8
		l.Parent = bt
		return l
	end
	local titulo = bt:FindFirstChild("Titulo")
	if not (titulo and titulo:IsA("TextLabel")) then
		titulo = linha("Titulo", 2, 30, 13, Color3.new(1, 1, 1))
		linha("Progresso", 32, 15, 13, Color3.fromRGB(214, 224, 240))
		linha("Recompensa", 46, 15, 13, Color3.fromRGB(255, 224, 140))
		local status = linha("Status", 60, 21, 12, Color3.new(1, 1, 1))
		status.BackgroundTransparency = 0
		local canto = Instance.new("UICorner")
		canto.CornerRadius = UDim.new(0, 6)
		canto.Parent = status
	end
	-- Título completo em até duas linhas, sem reticências: 13 px legíveis em 182 px.
	local tituloLabel = titulo :: TextLabel
	tituloLabel.TextWrapped = true
	tituloLabel.TextTruncate = Enum.TextTruncate.None
	tituloLabel.TextYAlignment = Enum.TextYAlignment.Center
	tituloLabel.Text = alvo
	local prog = bt:FindFirstChild("Progresso")
	if prog and prog:IsA("TextLabel") then
		prog.Text = progresso
	end
	local recLbl = bt:FindFirstChild("Recompensa")
	if recLbl and recLbl:IsA("TextLabel") then
		recLbl.Text = rec
	end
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
			-- Aba inativa em azul-escuro com texto quase branco em negrito: contraste alto.
			bt.BackgroundColor3 = if ativo then UiTheme.Dourado else Color3.fromRGB(42, 52, 74)
			bt.TextColor3 = if ativo then Color3.fromRGB(24, 20, 8) else Color3.fromRGB(242, 247, 255)
			bt.Font = Enum.Font.GothamBold
			bt.TextSize = 14
			bt.TextStrokeTransparency = 1
			local bordaAba = bt:FindFirstChildOfClass("UIStroke")
			if bordaAba then
				bordaAba.Color = if ativo then Color3.fromRGB(120, 86, 20) else Color3.fromRGB(118, 140, 176)
				bordaAba.Transparency = if ativo then 1 else 0.15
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
	linha.Size = UDim2.new(1, 0, 0, 74)
	linha.Parent = pai
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 8)
	canto.Parent = linha
	local txt = mkLabel(linha, "Texto", "", UDim2.new(0, 10, 0, 5), UDim2.new(1, -164, 0, 20), UiTheme.Texto, 13)
	txt.Font = Enum.Font.GothamBold
	txt.TextTruncate = Enum.TextTruncate.AtEnd
	mkLabel(linha, "Progresso", "0/1", UDim2.new(0, 10, 0, 27), UDim2.new(0, 100, 0, 16), UiTheme.Ciano, 12)
	-- Recompensa fica à esquerda do botão de resgate, sem sobreposição.
	local recompensa = mkLabel(
		linha,
		"Recompensa",
		"",
		UDim2.new(0, 116, 0, 27),
		UDim2.new(1, -292, 0, 16),
		Color3.fromRGB(255, 214, 120),
		12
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
	fechar.AnchorPoint = Vector2.new(0, 0)
	fechar.Position = UDim2.new(1, -50, 0, 8)
	fechar.Size = UDim2.new(0, 40, 0, 40)
	fechar.Parent = janela
	estilizarBotao(fechar, "X", UiTheme.Vermelho)
	fechar.Font = Enum.Font.GothamBlack
	fechar.TextSize = 22
	fechar.TextStrokeTransparency = 0.35
	local cantoFechar = fechar:FindFirstChildOfClass("UICorner")
	if cantoFechar then
		cantoFechar.CornerRadius = UDim.new(0, 10)
	end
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
	abaColecao.Font = Enum.Font.GothamBold
	abaColecao.TextSize = 14
	abaColecao.MouseButton1Click:Connect(function()
		SfxPlayer.tocar("ui_select")
		mostrarAba("Colecao")
	end)

	local abaMissoes = Instance.new("TextButton")
	abaMissoes.Name = "AbaMissoes"
	abaMissoes.Position = UDim2.new(0.5, 6, 0, 44)
	abaMissoes.Size = UDim2.new(0.5, -22, 0, 32)
	abaMissoes.Parent = janela
	estilizarBotao(abaMissoes, "Missões", Color3.fromRGB(42, 52, 74))
	abaMissoes.TextColor3 = Color3.fromRGB(242, 247, 255)
	abaMissoes.Font = Enum.Font.GothamBold
	abaMissoes.TextSize = 14
	abaMissoes.TextStrokeTransparency = 1
	local bordaMissoes = abaMissoes:FindFirstChildOfClass("UIStroke")
	if bordaMissoes then
		bordaMissoes.Color = Color3.fromRGB(118, 140, 176)
		bordaMissoes.Transparency = 0.15
	end
	abaMissoes.MouseButton1Click:Connect(function()
		SfxPlayer.tocar("ui_select")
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
	barraFundo.Size = UDim2.new(1, -8, 0, 14)
	barraFundo.BackgroundColor3 = Color3.fromRGB(42, 48, 64)
	barraFundo.BorderSizePixel = 0
	barraFundo.ClipsDescendants = true
	barraFundo.Parent = colecao
	local cBarra = Instance.new("UICorner")
	cBarra.CornerRadius = UDim.new(1, 0)
	cBarra.Parent = barraFundo
	-- Borda discreta: a barra continua visível mesmo com 0/12 (trilho vazio).
	local bordaBarra = Instance.new("UIStroke")
	bordaBarra.Color = Color3.fromRGB(92, 108, 142)
	bordaBarra.Thickness = 1
	bordaBarra.Transparency = 0.3
	bordaBarra.Parent = barraFundo
	local barra = Instance.new("Frame")
	barra.Name = "Barra"
	barra.Size = UDim2.new(0, 0, 1, 0)
	barra.BackgroundColor3 = UiTheme.Verde
	barra.BorderSizePixel = 0
	barra.Parent = barraFundo
	local cBarra2 = Instance.new("UICorner")
	cBarra2.CornerRadius = UDim.new(1, 0)
	cBarra2.Parent = barra

	-- Marcos com respiro: 5 botões de 182x84 cabem lado a lado no desktop.
	local marcos = Instance.new("ScrollingFrame")
	marcos.Name = "Marcos"
	marcos.BackgroundTransparency = 1
	marcos.BorderSizePixel = 0
	marcos.Position = UDim2.new(0, 0, 0, 46)
	marcos.Size = UDim2.new(1, -6, 0, 104)
	marcos.CanvasSize = UDim2.new(0, 0, 0, 0)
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
	padMarcos.PaddingTop = UDim.new(0, 4)
	padMarcos.PaddingBottom = UDim.new(0, 12)
	padMarcos.PaddingLeft = UDim.new(0, 4)
	padMarcos.PaddingRight = UDim.new(0, 4)
	padMarcos.Parent = marcos
	-- Marcos: 4 linhas separadas (título, progresso, recompensa e status) sem stroke.
	for i, marcoAny in ipairs(DiarioConfig.Marcos) do
		local marco = marcoAny :: any
		local bt = Instance.new("TextButton")
		bt.Name = "Marco_" .. marco.Id
		bt.Size = UDim2.new(0, 182, 0, 84)
		bt.LayoutOrder = i
		bt.BackgroundColor3 = Color3.fromRGB(70, 78, 92)
		bt.BorderSizePixel = 0
		bt.AutoButtonColor = true
		bt.Parent = marcos
		local cantoMarco = Instance.new("UICorner")
		cantoMarco.CornerRadius = UDim.new(0, 10)
		cantoMarco.Parent = bt
		local bordaMarco = Instance.new("UIStroke")
		bordaMarco.Color = Color3.fromRGB(24, 28, 40)
		bordaMarco.Thickness = 1.5
		bordaMarco.Parent = bt
		montarMarco(bt, tostring(marco.Texto or ""), "0/" .. tostring(marco.Quantidade), textoRecompensaMarco(marco))
		bt.MouseButton1Click:Connect(function()
			if eventoRef then
				eventoRef:FireServer("ResgatarMarcoDiario", marco.Id)
			end
		end)
	end

	local lista = Instance.new("ScrollingFrame")
	lista.Name = "Lista"
	lista.Position = UDim2.new(0, 0, 0, 154)
	lista.Size = UDim2.new(1, -6, 1, -154)
	lista.BackgroundTransparency = 1
	lista.BorderSizePixel = 0
	lista.ScrollBarThickness = 6
	lista.ScrollBarImageColor3 = UiTheme.Dourado
	lista.CanvasSize = UDim2.new(0, 0, 0, 0)
	lista.AutomaticCanvasSize = Enum.AutomaticSize.Y
	lista.ScrollingDirection = Enum.ScrollingDirection.Y
	lista.Parent = colecao
	-- 4 colunas x 3 linhas: os 12 cards cabem inteiros, com cards mais largos.
	local grade = Instance.new("UIGridLayout")
	grade.CellPadding = UDim2.new(0, 8, 0, 8)
	grade.CellSize = UDim2.new(0.25, -12, 0, 104)
	grade.SortOrder = Enum.SortOrder.LayoutOrder
	grade.Parent = lista
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = lista

	local urlPetIcone = IconsConfig.url("BtnPets")
	local urlCadeado = IconsConfig.url("Cadeado")
	for i, entryAny in ipairs(DiarioConfig.Catalogo) do
		local entry = entryAny :: any
		local nomePet = tostring(entry.Nome)
		local card = Instance.new("Frame")
		card.Name = "Pet_" .. nomePet
		card.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.Parent = lista
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0, 12)
		cc.Parent = card
		local stroke = Instance.new("UIStroke")
		stroke.Name = "Borda"
		stroke.Color = Color3.fromRGB(80, 88, 104)
		stroke.Thickness = 1.2
		stroke.Parent = card

		-- Prévia: '?' + cadeado quando bloqueado; ícone + check quando descoberto.
		local preview = Instance.new("Frame")
		preview.Name = "Preview"
		preview.AnchorPoint = Vector2.new(0.5, 0)
		preview.Position = UDim2.new(0.5, 0, 0, 3)
		preview.Size = UDim2.fromOffset(44, 44)
		preview.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
		preview.BorderSizePixel = 0
		preview.ZIndex = 3
		preview.Parent = card
		local cantoPreview = Instance.new("UICorner")
		cantoPreview.CornerRadius = UDim.new(0, 14)
		cantoPreview.Parent = preview
		local bordaPreview = Instance.new("UIStroke")
		bordaPreview.Color = Color3.fromRGB(80, 88, 104)
		bordaPreview.Thickness = 1.2
		bordaPreview.Parent = preview

		local silhueta = mkLabel(
			preview,
			"Silhueta",
			"?",
			UDim2.fromScale(0, 0),
			UDim2.fromScale(1, 1),
			Color3.fromRGB(100, 110, 130),
			30
		)
		silhueta.Font = Enum.Font.GothamBold
		silhueta.TextXAlignment = Enum.TextXAlignment.Center
		silhueta.TextYAlignment = Enum.TextYAlignment.Center
		silhueta.TextWrapped = false
		silhueta.ZIndex = 4

		local icone = Instance.new("ImageLabel")
		icone.Name = "Icone"
		icone.AnchorPoint = Vector2.new(0.5, 0.5)
		icone.Position = UDim2.fromScale(0.5, 0.5)
		icone.Size = UDim2.fromOffset(30, 30)
		icone.BackgroundTransparency = 1
		icone.Image = urlPetIcone
		icone.ScaleType = Enum.ScaleType.Fit
		icone.Visible = false
		icone.ZIndex = 4
		icone.Parent = preview

		local iconeLetra = mkLabel(
			preview,
			"IconeLetra",
			string.sub(nomePet, 1, 1),
			UDim2.fromScale(0, 0),
			UDim2.fromScale(1, 1),
			UiTheme.Dourado,
			24
		)
		iconeLetra.Font = Enum.Font.GothamBlack
		iconeLetra.TextXAlignment = Enum.TextXAlignment.Center
		iconeLetra.TextYAlignment = Enum.TextYAlignment.Center
		iconeLetra.TextWrapped = false
		iconeLetra.Visible = false
		iconeLetra.ZIndex = 4

		-- Miniatura 3D real da espécie; a pata fica só como fallback.
		local miniaturaPet = criarMiniaturaPet(preview, nomePet)
		if miniaturaPet then
			miniaturaPet.Visible = false
		end

		local check = Instance.new("Frame")
		check.Name = "Check"
		check.AnchorPoint = Vector2.new(1, 1)
		check.Position = UDim2.new(1, 2, 1, 2)
		check.Size = UDim2.fromOffset(20, 20)
		check.BackgroundColor3 = UiTheme.sucesso
		check.BorderSizePixel = 0
		check.Visible = false
		check.ZIndex = 6
		check.Parent = preview
		local cantoCheck = Instance.new("UICorner")
		cantoCheck.CornerRadius = UDim.new(1, 0)
		cantoCheck.Parent = check
		local bordaCheck = Instance.new("UIStroke")
		bordaCheck.Color = Color3.fromRGB(12, 26, 18)
		bordaCheck.Thickness = 1.5
		bordaCheck.Parent = check
		local checkTxt =
			mkLabel(check, "Texto", "✓", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 12)
		checkTxt.Font = Enum.Font.GothamBold
		checkTxt.TextXAlignment = Enum.TextXAlignment.Center
		checkTxt.TextYAlignment = Enum.TextYAlignment.Center
		checkTxt.TextWrapped = false
		checkTxt.ZIndex = 7

		local cadeado = Instance.new("Frame")
		cadeado.Name = "Cadeado"
		cadeado.AnchorPoint = Vector2.new(1, 1)
		cadeado.Position = UDim2.new(1, 2, 1, 2)
		cadeado.Size = UDim2.fromOffset(20, 20)
		cadeado.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
		cadeado.BorderSizePixel = 0
		cadeado.ZIndex = 6
		cadeado.Parent = preview
		local cantoCadeado = Instance.new("UICorner")
		cantoCadeado.CornerRadius = UDim.new(1, 0)
		cantoCadeado.Parent = cadeado
		local bordaCadeado = Instance.new("UIStroke")
		bordaCadeado.Color = Color3.fromRGB(104, 114, 138)
		bordaCadeado.Thickness = 1.2
		bordaCadeado.Parent = cadeado
		if urlCadeado ~= "" then
			local imgCad = Instance.new("ImageLabel")
			imgCad.Name = "Icone"
			imgCad.AnchorPoint = Vector2.new(0.5, 0.5)
			imgCad.Position = UDim2.fromScale(0.5, 0.5)
			imgCad.Size = UDim2.fromOffset(14, 14)
			imgCad.BackgroundTransparency = 1
			imgCad.Image = urlCadeado
			imgCad.ScaleType = Enum.ScaleType.Fit
			imgCad.ZIndex = 7
			imgCad.Parent = cadeado
		else
			local cadLetra = mkLabel(
				cadeado,
				"Icone",
				"C",
				UDim2.fromScale(0, 0),
				UDim2.fromScale(1, 1),
				Color3.fromRGB(190, 198, 214),
				12
			)
			cadLetra.Font = Enum.Font.GothamBold
			cadLetra.TextXAlignment = Enum.TextXAlignment.Center
			cadLetra.TextYAlignment = Enum.TextYAlignment.Center
			cadLetra.TextWrapped = false
			cadLetra.ZIndex = 7
		end

		local nomeLbl =
			mkLabel(card, "Nome", "???", UDim2.fromOffset(8, 48), UDim2.new(1, -16, 0, 16), UiTheme.Texto, 14)
		nomeLbl.Font = Enum.Font.GothamBold
		nomeLbl.TextXAlignment = Enum.TextXAlignment.Center
		nomeLbl.TextWrapped = false
		nomeLbl.TextTruncate = Enum.TextTruncate.AtEnd

		local rarLbl = mkLabel(
			card,
			"Raridade",
			"??? Bloqueado",
			UDim2.fromOffset(6, 65),
			UDim2.new(1, -12, 0, 15),
			Color3.fromRGB(220, 228, 242),
			12
		)
		rarLbl.Font = Enum.Font.GothamBold
		rarLbl.TextXAlignment = Enum.TextXAlignment.Center
		rarLbl.TextWrapped = false
		rarLbl.TextTruncate = Enum.TextTruncate.AtEnd

		local statusLbl = mkLabel(
			card,
			"Status",
			"Abra ovos para revelar",
			UDim2.fromOffset(6, 81),
			UDim2.new(1, -12, 0, 18),
			Color3.fromRGB(200, 210, 226),
			12
		)
		statusLbl.TextXAlignment = Enum.TextXAlignment.Center
		statusLbl.TextWrapped = false
		statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
		statusLbl.TextYAlignment = Enum.TextYAlignment.Top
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
	-- Largura reduzida + padding direito: a scrollbar fica afastada do conteúdo.
	listaMissoes.Size = UDim2.new(1, -6, 1, -28)
	listaMissoes.BackgroundTransparency = 1
	listaMissoes.BorderSizePixel = 0
	listaMissoes.ScrollBarThickness = 6
	listaMissoes.ScrollBarImageColor3 = UiTheme.Dourado
	listaMissoes.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaMissoes.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaMissoes.ScrollingDirection = Enum.ScrollingDirection.Y
	listaMissoes.Parent = missoes
	local padMissoes = Instance.new("UIPadding")
	padMissoes.PaddingTop = UDim.new(0, 2)
	padMissoes.PaddingBottom = UDim.new(0, 20)
	padMissoes.PaddingLeft = UDim.new(0, 2)
	padMissoes.PaddingRight = UDim.new(0, 14)
	padMissoes.Parent = listaMissoes
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = listaMissoes
	-- Estado vazio: aparece quando não há missão principal nem diária para mostrar.
	local vazioMissoes = mkLabel(
		listaMissoes,
		"VazioMissoes",
		"Nenhuma missão ativa neste capítulo — continue minerando para desbloquear.",
		UDim2.new(0, 0, 0, 0),
		UDim2.new(1, 0, 0, 44),
		UiTheme.TextoSuave,
		14
	)
	vazioMissoes.LayoutOrder = -1
	vazioMissoes.TextWrapped = true
	vazioMissoes.TextYAlignment = Enum.TextYAlignment.Center
	vazioMissoes.Visible = false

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
		mkLabel(listaMissoes, "Separador", "DIÁRIAS", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 30), UiTheme.Ciano, 13)
	sep.LayoutOrder = 100
	sep.Font = Enum.Font.GothamBold
	sep.TextWrapped = true
	sep.TextYAlignment = Enum.TextYAlignment.Center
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
	-- Chip de saldo depois do deslocamento: mantém a camada própria acima do conteúdo.
	SaldoChip.garantir(janela)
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
	SaldoChip.atualizarTodos(estado)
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
			-- Retenção (F7): bônus de coleção (+0,5% por pet único) e sequência diária.
			local bonus = Retencao.BonusColecao(qtd)
			local bonusPct = math.floor(bonus * 1000 + 0.5) / 10
			local bonusTexto = if bonusPct % 1 == 0
				then tostring(math.floor(bonusPct))
				else string.gsub(string.format("%.1f", bonusPct), "%.", ",")
			local streakAtual = math.clamp(math.floor(tonumber(estado.StreakDias) or 0), 0, 7)
			resumo.Text = string.format(
				"Coleção: %d/%d (%d%%) · Sequência: %d/7 · Bônus +%s%%",
				qtd,
				total,
				pct,
				streakAtual,
				bonusTexto
			)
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
					montarMarco(bt, alvo, tostring(qtd) .. "/" .. tostring(marco.Quantidade), rec)
					local status = bt:FindFirstChild("Status")
					local corFundo: Color3
					local textoStatus: string
					local corStatusText: Color3
					local corStatusBg: Color3
					local corBorda: Color3
					local espessuraBorda: number
					local corTitulo: Color3
					local corProgresso: Color3
					local corRecompensa: Color3
					if ja then
						-- Marco já resgatado: esmeralda escuro discreto, sem competir com o resgatável.
						corFundo = Color3.fromRGB(24, 52, 44)
						textoStatus = "RESGATADO"
						corStatusText = Color3.fromRGB(204, 230, 214)
						corStatusBg = Color3.fromRGB(16, 38, 32)
						corBorda = Color3.fromRGB(46, 132, 92)
						espessuraBorda = 1.4
						corTitulo = Color3.fromRGB(226, 244, 232)
						corProgresso = Color3.fromRGB(190, 214, 200)
						corRecompensa = Color3.fromRGB(232, 216, 164)
						bt.Active = false
						bt.AutoButtonColor = false
					elseif pronto then
						-- Marco liberado: esmeralda escuro + borda vibrante e texto branco limpo.
						corFundo = Color3.fromRGB(16, 78, 52)
						textoStatus = "RESGATAR"
						corStatusText = Color3.new(1, 1, 1)
						corStatusBg = Color3.fromRGB(8, 52, 34)
						corBorda = Color3.fromRGB(64, 224, 130)
						espessuraBorda = 2
						corTitulo = Color3.new(1, 1, 1)
						corProgresso = Color3.new(1, 1, 1)
						corRecompensa = Color3.fromRGB(255, 232, 150)
						bt.Active = true
						bt.AutoButtonColor = false
					else
						corFundo = Color3.fromRGB(44, 52, 68)
						textoStatus = "BLOQUEADO"
						corStatusText = Color3.fromRGB(204, 212, 226)
						corStatusBg = Color3.fromRGB(30, 36, 50)
						corBorda = Color3.fromRGB(26, 32, 46)
						espessuraBorda = 1.5
						corTitulo = Color3.fromRGB(232, 238, 248)
						corProgresso = Color3.fromRGB(196, 208, 226)
						corRecompensa = Color3.fromRGB(238, 214, 150)
						bt.Active = false
						bt.AutoButtonColor = false
					end
					bt.BackgroundColor3 = corFundo
					local bordaMarco = bt:FindFirstChildOfClass("UIStroke")
					if bordaMarco then
						bordaMarco.Color = corBorda
						bordaMarco.Thickness = espessuraBorda
					end
					if status and status:IsA("TextLabel") then
						status.Text = textoStatus
						status.TextColor3 = corStatusText
						status.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
						status.TextStrokeTransparency = 0.25
						status.BackgroundColor3 = corStatusBg
						-- Pulso discreto só no CTA acionável (RESGATAR).
						UiTheme.pulsar(status, pronto, 1.06)
					end
					local tituloLbl = bt:FindFirstChild("Titulo")
					if tituloLbl and tituloLbl:IsA("TextLabel") then
						tituloLbl.TextColor3 = corTitulo
					end
					local progLbl = bt:FindFirstChild("Progresso")
					if progLbl and progLbl:IsA("TextLabel") then
						progLbl.TextColor3 = corProgresso
					end
					local recLbl = bt:FindFirstChild("Recompensa")
					if recLbl and recLbl:IsA("TextLabel") then
						recLbl.TextColor3 = corRecompensa
					end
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
					local preview = card:FindFirstChild("Preview")
					local stroke = card:FindFirstChildOfClass("UIStroke")
					local cor = corRaridade(raridade)
					if nomeLbl and nomeLbl:IsA("TextLabel") then
						nomeLbl.Text = if descoberto then UiTheme.nomePet(nomePet) else "???"
					end
					if rarLbl and rarLbl:IsA("TextLabel") then
						-- Descoberto mostra raridade; bloqueado fica em silhueta.
						rarLbl.Text = if descoberto then textoEstrelas(raridade) .. " " .. raridade else "??? Bloqueado"
						rarLbl.TextColor3 = if descoberto
							then cor:Lerp(Color3.new(1, 1, 1), 0.45)
							else Color3.fromRGB(220, 228, 242)
					end
					if statusLbl and statusLbl:IsA("TextLabel") then
						statusLbl.Text = if descoberto then "Descoberto" else "Abra ovos para revelar"
						statusLbl.TextColor3 = if descoberto
							then Color3.fromRGB(130, 245, 170)
							else Color3.fromRGB(200, 210, 226)
					end
					if preview and preview:IsA("Frame") then
						preview.BackgroundColor3 = if descoberto
							then cor:Lerp(Color3.fromRGB(12, 16, 26), 0.6)
							else Color3.fromRGB(22, 26, 38)
						local bordaPreview = preview:FindFirstChildOfClass("UIStroke")
						if bordaPreview then
							bordaPreview.Color = if descoberto then cor else Color3.fromRGB(80, 88, 104)
							bordaPreview.Thickness = if descoberto then 1.8 else 1.2
						end
						local silhueta = preview:FindFirstChild("Silhueta")
						if silhueta and silhueta:IsA("TextLabel") then
							silhueta.Visible = not descoberto
						end
						local miniatura = preview:FindFirstChild("Miniatura")
						local temMiniatura = miniatura ~= nil
						if miniatura and miniatura:IsA("ViewportFrame") then
							miniatura.Visible = descoberto
						end
						local icone = preview:FindFirstChild("Icone")
						if icone and icone:IsA("ImageLabel") then
							icone.Visible = descoberto and not temMiniatura and icone.Image ~= ""
							-- Tinge a pata com a cor da raridade: preview colorido por pet.
							icone.ImageColor3 = cor
						end
						local iconeLetra = preview:FindFirstChild("IconeLetra")
						if iconeLetra and iconeLetra:IsA("TextLabel") then
							local semUrl = not (icone and icone:IsA("ImageLabel") and icone.Image ~= "")
							iconeLetra.Visible = descoberto and not temMiniatura and semUrl
							iconeLetra.TextColor3 = cor
						end
						local check = preview:FindFirstChild("Check")
						if check and check:IsA("Frame") then
							check.Visible = descoberto
						end
						local cadeado = preview:FindFirstChild("Cadeado")
						if cadeado and cadeado:IsA("Frame") then
							cadeado.Visible = not descoberto
						end
					end
					if stroke then
						stroke.Color = if descoberto then cor else Color3.fromRGB(80, 88, 104)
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
			local temPrincipal = false
			if type(missoesCap) == "table" then
				for i = 1, 5 do
					if type((missoesCap :: any)[i]) == "table" then
						temPrincipal = true
						break
					end
				end
			end
			local temDiaria = false
			if type(diarias) == "table" then
				for i = 1, 4 do
					if type((diarias :: any)[i]) == "table" then
						temDiaria = true
						break
					end
				end
			end
			local vazioMis = listaMissoes:FindFirstChild("VazioMissoes")
			if vazioMis and vazioMis:IsA("TextLabel") then
				vazioMis.Visible = not temPrincipal and not temDiaria
			end
			local sep = listaMissoes:FindFirstChild("Separador")
			if sep and sep:IsA("TextLabel") then
				sep.Text = "DIÁRIAS DE HOJE · recompensas resgatáveis"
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
