--!strict
-- Tema visual glossy RPG: cores, gradientes e animações reutilizáveis da UI.
local TweenService = game:GetService("TweenService")
local Preferencias = require(script.Parent.Preferencias)

-- Efeitos reduzidos: sem Partículas ou sem Feedback, pulsos/hover animados param.
local tweensToque: { [GuiObject]: Tween } = {}
local tweensPulso: { [GuiObject]: Tween } = {}
local tweensPulsoUnico: { [GuiObject]: Tween } = {}

local function animacoesAtivas(): boolean
	return Preferencias.Particulas ~= false and Preferencias.Feedback ~= false
end

local UiTheme = {
	-- Paleta escura única: todo painel nasce destas três bases.
	Fundo = Color3.fromRGB(18, 22, 32),
	Cartao = Color3.fromRGB(28, 34, 48),
	CartaoClaro = Color3.fromRGB(36, 44, 62),
	Borda = Color3.fromRGB(70, 88, 120),
	Dourado = Color3.fromRGB(255, 205, 90),
	Ciano = Color3.fromRGB(100, 225, 255),
	Roxo = Color3.fromRGB(190, 120, 255),
	Verde = Color3.fromRGB(110, 230, 150),
	Vermelho = Color3.fromRGB(255, 100, 100),
	Texto = Color3.new(1, 1, 1),
	TextoSuave = Color3.fromRGB(210, 218, 230),
	TextoEscuro = Color3.fromRGB(14, 18, 26),
	Titulo = Enum.Font.FredokaOne,
	Corpo = Enum.Font.Gotham,
	CorpoBold = Enum.Font.GothamBold,
	CorpoBlack = Enum.Font.GothamBlack,
}

-- Semântica de cor: os botões novos pedem a intenção, não um RGB solto.
UiTheme.animacoesAtivas = animacoesAtivas
UiTheme.sucesso = Color3.fromRGB(46, 186, 108)
UiTheme.acao = Color3.fromRGB(52, 152, 235)
UiTheme.aviso = Color3.fromRGB(255, 196, 64)
UiTheme.perigo = Color3.fromRGB(214, 72, 86)
UiTheme.info = Color3.fromRGB(120, 180, 255)
UiTheme.premium = Color3.fromRGB(156, 96, 235)

-- Raios, espaçamentos e escala tipográfica: nada abaixo de 12 px.
UiTheme.raio = { pequeno = 6, medio = 10, grande = 16, pilula = 999 }
UiTheme.espaco = { xs = 4, sm = 8, md = 12, lg = 16, xl = 24 }
UiTheme.fonte = { mini = 12, pequena = 14, corpo = 16, titulo = 20, destaque = 28 }

-- Gradiente vertical de fundo: topo iluminado, base sombreada.
local function gradienteGlossy(objeto: GuiObject, cor: Color3)
	local existente = objeto:FindFirstChild("Brilho")
	local brilho: UIGradient
	if existente and existente:IsA("UIGradient") then
		brilho = existente
	else
		local novo = Instance.new("UIGradient")
		novo.Name = "Brilho"
		novo.Rotation = 90
		novo.Parent = objeto
		brilho = novo
	end
	brilho.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, cor:Lerp(Color3.new(1, 1, 1), 0.26)),
		ColorSequenceKeypoint.new(0.55, cor),
		ColorSequenceKeypoint.new(1, cor:Lerp(Color3.new(0, 0, 0), 0.2)),
	})
end

-- Aplica profundidade e borda sem criar nenhum Frame sobre o texto.
-- Em botões o gradiente vive num Fundo atrás (ZIndex menor); em painéis ele
-- fica no próprio objeto, pois não há texto para tingir.
function UiTheme.glossy(objeto: GuiObject, cor: Color3): UIStroke
	local borda: UIStroke
	if objeto:IsA("GuiButton") then
		objeto.BackgroundTransparency = 1
		-- O botão precisa vencer o painel: o fundo brilha uma camada atrás.
		if objeto.ZIndex < 2 then
			objeto.ZIndex = 2
		end
		local existenteFundo = objeto:FindFirstChild("BrilhoFundo")
		local quadro: Frame
		if existenteFundo and existenteFundo:IsA("Frame") then
			quadro = existenteFundo
		else
			local novo = Instance.new("Frame")
			novo.Name = "BrilhoFundo"
			novo.Size = UDim2.fromScale(1, 1)
			novo.Position = UDim2.fromScale(0, 0)
			novo.BorderSizePixel = 0
			novo.Parent = objeto
			local canto = Instance.new("UICorner")
			canto.CornerRadius = UDim.new(0, 10)
			canto.Parent = novo
			quadro = novo
		end
		quadro.ZIndex = math.max(0, objeto.ZIndex - 1)
		quadro.BackgroundColor3 = cor
		-- Copia o raio do botão quando ele já declarou o próprio canto.
		local cantoPai = objeto:FindFirstChildOfClass("UICorner")
		local cantoFundo = quadro:FindFirstChildOfClass("UICorner")
		if cantoPai and cantoFundo then
			cantoFundo.CornerRadius = cantoPai.CornerRadius
		end
		gradienteGlossy(quadro, cor)
		local existenteBorda = quadro:FindFirstChildOfClass("UIStroke")
		if existenteBorda then
			borda = existenteBorda :: UIStroke
		else
			local nova = Instance.new("UIStroke")
			nova.Parent = quadro
			borda = nova
		end
		borda.Color = cor:Lerp(Color3.new(0, 0, 0), 0.55)
		borda.Thickness = 2
		borda.Transparency = 0.15
		borda.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	else
		if objeto.BackgroundTransparency >= 1 then
			objeto.BackgroundColor3 = cor
		end
		gradienteGlossy(objeto, cor)
		local existenteBorda = objeto:FindFirstChildOfClass("UIStroke")
		if existenteBorda then
			borda = existenteBorda :: UIStroke
		else
			local nova = Instance.new("UIStroke")
			nova.Parent = objeto
			borda = nova
		end
		borda.Color = cor:Lerp(Color3.new(0, 0, 0), 0.4)
		borda.Thickness = 1.5
		borda.Transparency = 0.2
		borda.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	return borda
end

-- Estado visual de um botão criado por UiTheme.botao (ou compatível com Fundo).
local function aplicarVisual(botao: TextButton, estado: string, cor: Color3?)
	local fundo = botao:FindFirstChild("Fundo")
	if not (fundo and fundo:IsA("Frame")) then
		return
	end
	local base = cor or (botao:GetAttribute("CorBase") :: Color3?) or UiTheme.acao
	if estado ~= "disabled" then
		botao:SetAttribute("CorBase", base)
	end
	local desabilitado = estado == "disabled"
	local corFundo = if desabilitado
		then Color3.fromRGB(52, 58, 74)
		elseif estado == "hover" then base:Lerp(Color3.new(1, 1, 1), 0.14)
		else base
	fundo.BackgroundColor3 = corFundo
	gradienteGlossy(fundo, corFundo)
	if desabilitado then
		botao.TextColor3 = UiTheme.TextoSuave
		botao.TextStrokeTransparency = 0.7
	else
		botao.TextColor3 = UiTheme.Texto
		botao.TextStrokeTransparency = 0.35
	end
	botao.Active = not desabilitado
	botao.Selectable = not desabilitado
	botao:SetAttribute("Desabilitado", desabilitado)
end

export type OpcoesBotao = {
	pai: Instance,
	nome: string?,
	texto: string?,
	posicao: UDim2?,
	tamanho: UDim2?,
	cor: Color3?,
	desabilitado: boolean?,
	clique: (() -> ())?,
	raio: number?,
	fonte: Enum.Font?,
	tamanhoTexto: number?,
	minTexto: number?,
}

-- Fábrica única de botão: fundo atrás do texto, um contorno escuro e hover.
function UiTheme.botao(opcoes: OpcoesBotao): TextButton
	local cor = opcoes.cor or UiTheme.acao
	local botao = Instance.new("TextButton")
	botao.Name = opcoes.nome or "Botao"
	botao.Size = opcoes.tamanho or UDim2.fromOffset(220, 48)
	botao.Position = opcoes.posicao or UDim2.fromOffset(0, 0)
	botao.BackgroundTransparency = 1
	botao.BorderSizePixel = 0
	botao.AutoButtonColor = false
	botao.Text = opcoes.texto or ""
	botao.TextColor3 = UiTheme.Texto
	botao.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
	botao.TextStrokeTransparency = 0.35
	botao.Font = opcoes.fonte or Enum.Font.GothamBold
	botao.TextScaled = true
	botao.TextWrapped = false
	botao.ZIndex = 2
	local limite = Instance.new("UITextSizeConstraint")
	limite.MinTextSize = opcoes.minTexto or 12
	limite.MaxTextSize = opcoes.tamanhoTexto or 20
	limite.Parent = botao
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, opcoes.raio or 10)
	canto.Parent = botao

	local fundo = Instance.new("Frame")
	fundo.Name = "Fundo"
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = cor
	fundo.BorderSizePixel = 0
	fundo.ZIndex = 1
	fundo.Parent = botao
	local cantoFundo = Instance.new("UICorner")
	cantoFundo.CornerRadius = UDim.new(0, opcoes.raio or 10)
	cantoFundo.Parent = fundo
	gradienteGlossy(fundo, cor)
	local borda = Instance.new("UIStroke")
	borda.Name = "Borda"
	borda.Color = Color3.fromRGB(12, 15, 22)
	borda.Thickness = 2
	borda.Transparency = 0.25
	borda.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borda.Parent = fundo
	botao:SetAttribute("CorBase", cor)

	botao.MouseEnter:Connect(function()
		if botao:GetAttribute("Desabilitado") ~= true then
			aplicarVisual(botao, "hover")
		end
	end)
	botao.MouseLeave:Connect(function()
		if botao:GetAttribute("Desabilitado") ~= true then
			aplicarVisual(botao, "normal")
		end
	end)
	if opcoes.clique then
		botao.MouseButton1Click:Connect(opcoes.clique)
	end
	-- Feedback tátil leve: encolhe 4% ao pressionar e volta com mola (reutilizável).
	local escalaToque = Instance.new("UIScale")
	escalaToque.Name = "EscalaToque"
	escalaToque.Parent = botao
	local function pulsar(alvo: number)
		if botao:GetAttribute("Desabilitado") == true or botao:GetAttribute("PulsoAtivo") == true then
			return
		end
		local anterior = tweensToque[botao]
		if anterior then
			anterior:Cancel()
		end
		if not animacoesAtivas() then
			escalaToque.Scale = 1
			return
		end
		local t =
			TweenService:Create(escalaToque, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Scale = alvo,
			})
		tweensToque[botao] = t
		t:Play()
	end
	botao.MouseButton1Down:Connect(function()
		pulsar(0.96)
	end)
	botao.MouseButton1Up:Connect(function()
		pulsar(1)
	end)
	botao.MouseLeave:Connect(function()
		pulsar(1)
	end)
	botao.Parent = opcoes.pai
	aplicarVisual(botao, if opcoes.desabilitado then "disabled" else "normal")
	return botao
end

-- Atualiza estado/cor de um botão já criado (normal, hover ou disabled).
function UiTheme.estadoBotao(botao: TextButton, estado: string, cor: Color3?)
	aplicarVisual(botao, estado, cor)
end

-- Anima hover e clique do botão (cancela o tween anterior e respeita efeitos reduzidos).
function UiTheme.animar(botao: GuiButton)
	local original = botao.Size
	local ativo: Tween? = nil
	local function animarPara(novo: UDim2, info: TweenInfo)
		if not animacoesAtivas() then
			botao.Size = novo
			return
		end
		if ativo then
			ativo:Cancel()
		end
		ativo = TweenService:Create(botao, info, { Size = novo })
		if ativo then
			ativo:Play()
		end
	end
	botao.MouseEnter:Connect(function()
		-- Back/Out: o botão "salta" um pouco ao entrar, dando peso de botão físico.
		animarPara(
			UDim2.new(
				original.X.Scale * 1.06,
				original.X.Offset * 1.06,
				original.Y.Scale * 1.06,
				original.Y.Offset * 1.06
			),
			TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		)
	end)
	botao.MouseLeave:Connect(function()
		-- Quart/Out: volta rápida e sem quique, para não parecer travada.
		animarPara(original, TweenInfo.new(0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
	end)
end

-- Devolve a UIScale ativa do objeto (reaproveita EscalaToque; cria "Pulso" se faltar).
-- O Roblox só aplica uma UIScale por GuiObject; compartilhar evita pulso invisível.
local function garantirPulso(objeto: GuiObject): UIScale
	local existente = objeto:FindFirstChild("Pulso") or objeto:FindFirstChild("EscalaToque")
	if existente and existente:IsA("UIScale") then
		return existente
	end
	local nova = Instance.new("UIScale")
	nova.Name = "Pulso"
	nova.Scale = 1
	nova.Parent = objeto
	return nova
end

-- Pulso contínuo para CTAs acionáveis (badge GRÁTIS, RESGATAR, mochila cheia).
function UiTheme.pulsar(objeto: GuiObject, ativo: boolean, pico: number?)
	local permitido = animacoesAtivas()
	local ativoAtual = objeto:GetAttribute("PulsoAtivo") == true
	if ativo and permitido and ativoAtual and tweensPulso[objeto] then
		return
	end
	if not ativo and not ativoAtual and not tweensPulso[objeto] then
		return
	end
	local escala = garantirPulso(objeto)
	local anterior = tweensPulso[objeto]
	if anterior then
		anterior:Cancel()
		tweensPulso[objeto] = nil
	end
	local toque = tweensToque[objeto]
	if toque then
		toque:Cancel()
		tweensToque[objeto] = nil
	end
	escala.Scale = 1
	objeto:SetAttribute("PulsoAtivo", ativo and permitido)
	if not ativo or not permitido then
		return
	end
	local alvo = pico or 1.06
	local tween = TweenService:Create(
		escala,
		TweenInfo.new(0.62, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = alvo }
	)
	tweensPulso[objeto] = tween
	tween:Play()
end

-- Pulso único (ganho de XP, subir de nível): cancela o anterior antes de tocar.
function UiTheme.pulsoUnico(objeto: GuiObject, pico: number?, duracao: number?)
	local escala = garantirPulso(objeto)
	local anterior = tweensPulsoUnico[objeto]
	if anterior then
		anterior:Cancel()
		tweensPulsoUnico[objeto] = nil
	end
	local alvo = pico or 1.12
	if not animacoesAtivas() then
		escala.Scale = 1
		return
	end
	escala.Scale = alvo
	local tween = TweenService:Create(
		escala,
		TweenInfo.new(duracao or 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	)
	tweensPulsoUnico[objeto] = tween
	tween:Play()
end

-- Micro-interação para botões legados: brilho no hover e toque com mola.
function UiTheme.microInteracao(botao: GuiButton, corNormal: Color3)
	local escalaExistente = botao:FindFirstChild("EscalaToque")
	local escala: UIScale
	if escalaExistente and escalaExistente:IsA("UIScale") then
		escala = escalaExistente
	else
		escala = Instance.new("UIScale")
		escala.Name = "EscalaToque"
		escala.Parent = botao
	end
	local function toque(alvo: number)
		if botao:GetAttribute("PulsoAtivo") == true then
			return
		end
		local anterior = tweensToque[botao]
		if anterior then
			anterior:Cancel()
		end
		if not animacoesAtivas() then
			escala.Scale = 1
			return
		end
		local t = TweenService:Create(escala, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = alvo,
		})
		tweensToque[botao] = t
		t:Play()
	end
	botao.MouseEnter:Connect(function()
		botao.BackgroundColor3 = corNormal:Lerp(Color3.new(1, 1, 1), 0.14)
	end)
	botao.MouseLeave:Connect(function()
		botao.BackgroundColor3 = corNormal
		toque(1)
	end)
	botao.MouseButton1Down:Connect(function()
		toque(0.95)
	end)
	botao.MouseButton1Up:Connect(function()
		toque(1)
	end)
end

-- Formata números grandes como 12.5K / 1.4M / 2.4T (até ~2 decimais).
local SUFIXOS = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

function UiTheme.numero(valor: number): string
	if valor ~= valor then
		return "0"
	end
	if valor == math.huge then
		return "∞"
	end
	local sinal = if valor < 0 then "-" else ""
	local n = math.abs(valor)
	local i = 0
	-- Cada degrau divide por 1000 até caber em 3 dígitos ou esgotar os sufixos.
	while n >= 1000 and i < #SUFIXOS - 1 do
		n /= 1000
		i += 1
	end
	if i == 0 then
		return sinal .. tostring(math.floor(n))
	end
	-- 2 decimais quando < 10, 1 quando < 100: mantém a pílula curta.
	local casas = if n < 10 then 2 elseif n < 100 then 1 else 0
	local texto = string.format("%." .. casas .. "f", n)
	-- Remove zeros à direita ("1.50" vira "1.5", "12.0" vira "12").
	if casas > 0 then
		texto = string.gsub(texto, "0+$", "")
		texto = string.gsub(texto, "%.$", "")
	end
	return sinal .. texto .. SUFIXOS[i + 1]
end

-- Nomes de exibição com acentuação correta; a chave interna continua ASCII.
local NOMES_PET_BONITOS: { [string]: string } = {
	["Dragao Prismatico"] = "Dragão Prismático",
	["Fenix de Quartzo"] = "Fênix de Quartzo",
	["Tita Ancestral"] = "Titã Ancestral",
}

function UiTheme.nomePet(nome: string): string
	return NOMES_PET_BONITOS[nome] or nome
end

return UiTheme
