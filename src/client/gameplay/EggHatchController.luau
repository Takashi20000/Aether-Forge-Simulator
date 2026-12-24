--!strict
-- Controlador do modal de ovos: monta a UI, anima a eclosão e revela os pets.
-- O cliente só pede; quem cobra e sorteia é o servidor (ComprarOvo).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local UiTheme = require(script.Parent.Parent.UiTheme)
local SfxPlayer = require(script.Parent.Parent.SfxPlayer)
local Preferencias = require(script.Parent.Parent.Preferencias)
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Economy = require(ReplicatedStorage.Shared.Economy)
local ProbabilidadesOvo = require(ReplicatedStorage.Shared.ProbabilidadesOvo)
local AutoHatch = require(script.Parent.AutoHatchController)
local AlertPopupController = require(script.Parent.Parent.ui.AlertPopupController)
local WorldRefs = require(ReplicatedStorage.Shared.world.WorldRefs)

-- Tipos locais: mantêm o strict feliz e documentam o payload esperado.
type OvoPet = {
	Nome: string,
	Raridade: string,
	Chance: number,
	Ouro: number,
	XP: number,
}

type OvoDef = {
	Nome: string,
	Preco: number,
	Cor: Color3,
	Pets: { OvoPet },
}

type PetSorteado = {
	Nome: string,
	Raridade: string,
}

type Rachadura = {
	parte: Part,
	offset: CFrame,
}

type ViewportInfo = {
	viewport: ViewportFrame,
	camera: Camera,
	clone: Model,
	alvo: BasePart,
	base: CFrame,
	cameraBase: CFrame,
	rachaduras: { Rachadura },
}

type ConfigIniciar = {
	Evento: RemoteEvent,
	Notify: RemoteEvent,
	Fx: RemoteEvent,
}

local EggHatch = {}

-- Estado replicado que o modal precisa para habilitar/desabilitar botões.
local estado = {
	Ouro = 0,
	Capacidade = 0,
	Pets = 0,
	Passes = {} :: { [string]: boolean },
}

local ui: any = {}
-- Loop de auto criado no `iniciar`; nil enquanto a interface não montou.
local auto: AutoHatch.Auto? = nil
local Evento: RemoteEvent? = nil
local chaveAtual: string? = nil
-- Billboard 3D do ovo oculto enquanto o modal está aberto (restaura ao fechar).
local etiquetaOculta: BillboardGui? = nil
local etiquetaAntes = true
local animando = false
local revelacao = false
-- Câmera lenta só em Studio (gancho de QA); o padrão nunca afeta o jogador.
local fatorLento = 1
local sessao = 0
local pedido = 1
local fila: { PetSorteado } = {}

-- Acesso tipado ao catálogo de ovos (Config é um literal enorme).
local function obterOvo(chave: string): OvoDef?
	local ovos = (Config :: any).Ovos
	if type(ovos) == "table" then
		return ovos[chave]
	end
	return nil
end

-- Cor do selo por raridade: GameConfig guarda faixas, não cores.
local function corRaridade(raridade: string): Color3
	local mapa: { [string]: Color3 } = {
		Comum = Color3.fromRGB(180, 185, 195),
		Incomum = UiTheme.Verde,
		Raro = UiTheme.Ciano,
		Epico = UiTheme.Roxo,
		Lendario = UiTheme.Dourado,
		Mitico = UiTheme.Vermelho,
	}
	return mapa[raridade] or UiTheme.Texto
end

-- Rótulos exibidos: as chaves do GameConfig continuam sem acento.
local NOME_RARIDADE: { [string]: string } = {
	Comum = "Comum",
	Incomum = "Incomum",
	Raro = "Raro",
	Epico = "Épico",
	Lendario = "Lendário",
	Mitico = "Mítico",
	Cosmico = "Cósmico",
}

type TrocaNome = { de: string, para: string }

local TROCAS_NOME: { TrocaNome } = {
	{ de = "Fenix", para = "Fênix" },
	{ de = "Dragao", para = "Dragão" },
	{ de = "Prismatico", para = "Prismático" },
	{ de = "Tita", para = "Titã" },
	{ de = "Nucleo", para = "Núcleo" },
	{ de = "Pocao", para = "Poção" },
}

local function nomePetExibicao(nome: string): string
	local resultado = nome
	for _, troca in ipairs(TROCAS_NOME) do
		resultado = string.gsub(resultado, troca.de, troca.para)
	end
	return resultado
end

-- Contraste: fundo claro pede texto escuro, fundo escuro pede texto branco.
local function corDoTexto(fundo: Color3): Color3
	local l = 0.2126 * fundo.R + 0.7152 * fundo.G + 0.0722 * fundo.B
	if l > 0.55 then
		return Color3.fromRGB(14, 18, 26)
	end
	return Color3.new(1, 1, 1)
end

local function criarBotao(pai: Instance, texto: string, cor: Color3, tamanho: UDim2?): TextButton
	local botao = UiTheme.botao({
		pai = pai,
		nome = "Botao",
		texto = texto,
		cor = cor,
		tamanho = tamanho or UDim2.fromOffset(250, 54),
		raio = 12,
		tamanhoTexto = 20,
	})
	return botao
end

-- Constrói a interface uma única vez; o estado liga/desliga a visibilidade.
local function criarInterface()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "OvoModal"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 200
	gui.Enabled = false
	gui.Parent = playerGui
	ui.gui = gui

	local fundo = Instance.new("Frame")
	fundo.Name = "Fundo"
	-- Dimmer full-screen: enquadrado na viewport e escondido no repouso.
	fundo.AnchorPoint = Vector2.new(0, 0)
	fundo.Position = UDim2.fromScale(0, 0)
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = Color3.new(0, 0, 0)
	fundo.BackgroundTransparency = 0.35
	fundo.BorderSizePixel = 0
	fundo.Visible = false
	fundo.Parent = gui
	ui.fundo = fundo

	local painel = Instance.new("Frame")
	painel.Name = "Painel"
	-- Compacto: 620×340 cobre título, chances, botões e dica sem vazio inferior.
	painel.Size = UDim2.fromOffset(620, 340)
	painel.AnchorPoint = Vector2.new(0.5, 0.5)
	painel.Position = UDim2.fromScale(0.5, 0.5)
	painel.BackgroundColor3 = UiTheme.Cartao
	painel.BorderSizePixel = 0
	painel.Active = true
	painel.Parent = fundo
	local cantoPainel = Instance.new("UICorner")
	cantoPainel.CornerRadius = UDim.new(0, 18)
	cantoPainel.Parent = painel
	UiTheme.glossy(painel, UiTheme.Ciano)
	ui.painel = painel

	local titulo = Instance.new("TextLabel")
	titulo.Name = "Titulo"
	titulo.Size = UDim2.new(1, -120, 0, 40)
	titulo.Position = UDim2.fromOffset(24, 12)
	titulo.BackgroundTransparency = 1
	titulo.Font = UiTheme.Titulo
	titulo.TextSize = 26
	titulo.TextXAlignment = Enum.TextXAlignment.Left
	titulo.Text = "OVO"
	titulo.TextColor3 = UiTheme.Dourado
	titulo.Parent = painel
	ui.titulo = titulo

	local fechar = Instance.new("TextButton")
	fechar.Name = "Fechar"
	fechar.Size = UDim2.fromOffset(42, 42)
	fechar.Position = UDim2.new(1, -56, 0, 12)
	fechar.BackgroundColor3 = UiTheme.Vermelho
	fechar.BorderSizePixel = 0
	fechar.Text = "X"
	fechar.TextSize = 22
	fechar.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
	fechar.TextStrokeTransparency = 0.3
	fechar.Font = UiTheme.Titulo
	fechar.TextColor3 = Color3.new(1, 1, 1)
	fechar.Parent = painel
	local cantoFechar = Instance.new("UICorner")
	cantoFechar.CornerRadius = UDim.new(0, 10)
	cantoFechar.Parent = fechar
	UiTheme.glossy(fechar, UiTheme.Vermelho)
	ui.fechar = fechar

	local conteudo = Instance.new("Frame")
	conteudo.Name = "Conteudo"
	conteudo.Position = UDim2.fromOffset(24, 58)
	conteudo.Size = UDim2.new(1, -48, 0, 262)
	conteudo.BackgroundTransparency = 1
	conteudo.Parent = painel
	ui.conteudo = conteudo

	local preco = Instance.new("TextLabel")
	preco.Name = "Preco"
	preco.Size = UDim2.new(1, 0, 0, 24)
	preco.BackgroundTransparency = 1
	preco.Font = UiTheme.CorpoBold
	preco.TextSize = 16
	preco.TextXAlignment = Enum.TextXAlignment.Left
	preco.TextColor3 = UiTheme.Dourado
	preco.Text = "Preço unitário"
	preco.Parent = conteudo
	ui.preco = preco

	-- Chances viram chips por pet (nome + % exata), preenchidos em montarChips.
	local chances = Instance.new("Frame")
	chances.Name = "Chances"
	chances.Position = UDim2.fromOffset(0, 28)
	chances.Size = UDim2.new(1, 0, 0, 64)
	chances.BackgroundTransparency = 1
	chances.Parent = conteudo
	local layoutChances = Instance.new("UIGridLayout")
	layoutChances.CellSize = UDim2.new(0.5, -5, 0, 29)
	layoutChances.CellPadding = UDim2.new(0, 10, 0, 6)
	layoutChances.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layoutChances.VerticalAlignment = Enum.VerticalAlignment.Top
	layoutChances.FillDirection = Enum.FillDirection.Horizontal
	layoutChances.FillDirectionMaxCells = 2
	-- LayoutOrder explícito: o padrão (Name) ordenaria fora da raridade.
	layoutChances.SortOrder = Enum.SortOrder.LayoutOrder
	layoutChances.Parent = chances
	ui.chances = chances

	local linha = Instance.new("Frame")
	linha.Name = "LinhaBotoes"
	linha.Position = UDim2.fromOffset(0, 100)
	linha.Size = UDim2.new(1, 0, 0, 54)
	linha.BackgroundTransparency = 1
	linha.Parent = conteudo
	local layoutLinha = Instance.new("UIListLayout")
	layoutLinha.FillDirection = Enum.FillDirection.Horizontal
	layoutLinha.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layoutLinha.Padding = UDim.new(0, 14)
	layoutLinha.Parent = linha

	ui.botao1 = criarBotao(linha, "Abrir 1x", UiTheme.Verde, UDim2.fromOffset(250, 54))
	ui.botao3 = criarBotao(linha, "Abrir 3x", UiTheme.Roxo, UDim2.fromOffset(250, 54))

	-- Auto: botão próprio centralizado abaixo da linha de 1x/3x.
	local botaoAuto = criarBotao(conteudo, "Auto: Desligado", Color3.fromRGB(66, 58, 78), UDim2.fromOffset(250, 44))
	botaoAuto.Name = "Auto"
	botaoAuto.AnchorPoint = Vector2.new(0.5, 0)
	botaoAuto.Position = UDim2.new(0.5, 0, 0, 168)
	ui.botaoAuto = botaoAuto

	local dica = Instance.new("TextLabel")
	dica.Name = "Dica"
	dica.Position = UDim2.fromOffset(0, 216)
	dica.Size = UDim2.new(1, 0, 0, 20)
	dica.BackgroundTransparency = 1
	dica.Font = UiTheme.Corpo
	dica.TextSize = 13
	dica.TextColor3 = Color3.fromRGB(160, 170, 185)
	dica.Text = "O servidor valida saldo, vagas e cooldown a cada abertura."
	dica.Parent = conteudo

	local palco = Instance.new("Frame")
	palco.Name = "Palco"
	palco.Position = UDim2.fromOffset(24, 58)
	palco.Size = UDim2.new(1, -48, 0, 262)
	palco.BackgroundTransparency = 1
	palco.Visible = false
	palco.Parent = painel
	ui.palco = palco

	local resultado = Instance.new("Frame")
	resultado.Name = "Resultado"
	resultado.Position = UDim2.fromOffset(24, 58)
	resultado.Size = UDim2.new(1, -48, 0, 262)
	resultado.BackgroundTransparency = 1
	resultado.Visible = false
	resultado.Parent = painel
	ui.resultado = resultado

	local cards = Instance.new("Frame")
	cards.Name = "Cards"
	cards.Size = UDim2.new(1, 0, 0, 210)
	cards.BackgroundTransparency = 1
	cards.Parent = resultado
	local layoutCards = Instance.new("UIListLayout")
	layoutCards.FillDirection = Enum.FillDirection.Horizontal
	layoutCards.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layoutCards.VerticalAlignment = Enum.VerticalAlignment.Center
	layoutCards.Padding = UDim.new(0, 14)
	layoutCards.Parent = cards
	ui.cards = cards

	local continuar = criarBotao(resultado, "Continuar", UiTheme.Ciano, UDim2.fromOffset(220, 48))
	continuar.AnchorPoint = Vector2.new(0.5, 0)
	continuar.Position = UDim2.new(0.5, 0, 1, -48)
	ui.continuar = continuar
end

-- Ovo aberto: a guia de objetivo some enquanto o modal está na tela.
local function marcarModalOvo(aberto: boolean)
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local hud = pg and pg:FindFirstChild("AetherHud")
	if hud then
		hud:SetAttribute("ModalOvo", aberto)
	end
end

-- Chips de chance: um card por pet com nome acentuado e porcentagem exata.
local function montarChips(ovo: OvoDef)
	local chances = ui.chances
	if not (chances and chances:IsA("Frame")) then
		return
	end
	for _, filho in ipairs(chances:GetChildren()) do
		if not filho:IsA("UIGridLayout") and not filho:IsA("UIListLayout") then
			filho:Destroy()
		end
	end
	for indice, info in ipairs(ProbabilidadesOvo.LinhasChance(ovo)) do
		local cor = corRaridade(info.Raridade)
		local chip = Instance.new("Frame")
		chip.Name = "Chip_" .. info.Nome
		chip.LayoutOrder = indice
		chip.BackgroundColor3 = cor
		chip.BackgroundTransparency = 0.8
		chip.BorderSizePixel = 0
		chip.Parent = chances
		local canto = Instance.new("UICorner")
		canto.CornerRadius = UDim.new(0, 9)
		canto.Parent = chip
		local borda = Instance.new("UIStroke")
		borda.Color = cor
		borda.Thickness = 1.3
		borda.Transparency = 0.25
		borda.Parent = chip
		local nome = Instance.new("TextLabel")
		nome.Name = "Nome"
		nome.Size = UDim2.new(1, -64, 1, 0)
		nome.Position = UDim2.fromOffset(8, 0)
		nome.BackgroundTransparency = 1
		nome.Font = UiTheme.CorpoBold
		nome.TextSize = 12
		nome.TextColor3 = Color3.new(1, 1, 1)
		nome.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
		nome.TextStrokeTransparency = 0.45
		nome.TextXAlignment = Enum.TextXAlignment.Left
		nome.TextTruncate = Enum.TextTruncate.AtEnd
		nome.Text = info.NomeExibicao
		nome.Parent = chip
		local pct = Instance.new("TextLabel")
		pct.Name = "Pct"
		pct.AnchorPoint = Vector2.new(1, 0.5)
		pct.Position = UDim2.new(1, -8, 0.5, 0)
		pct.Size = UDim2.fromOffset(50, 24)
		pct.BackgroundTransparency = 1
		pct.Font = UiTheme.CorpoBlack
		pct.TextSize = 13
		pct.TextColor3 = Color3.new(1, 1, 1)
		pct.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
		pct.TextStrokeTransparency = 0.45
		pct.TextXAlignment = Enum.TextXAlignment.Right
		pct.Text = info.Texto
		pct.Parent = chip
	end
end

local function atualizarBotoes()
	if not ui.botao1 then
		return
	end
	local chave = chaveAtual
	if not chave then
		return
	end
	local ovo = obterOvo(chave)
	if not ovo then
		return
	end
	local travado = animando or revelacao
	local pode1 = (not travado) and estado.Ouro >= ovo.Preco
	local temPass = estado.Passes.TriploOvoAuto == true
	local pode3 = (not travado) and temPass and estado.Ouro >= ovo.Preco * 3

	ui.botao1.Text = "Abrir 1x — " .. UiTheme.numero(ovo.Preco) .. " ouro"
	UiTheme.estadoBotao(ui.botao1, if pode1 then "normal" else "disabled")

	if temPass then
		ui.botao3.Text = "Abrir 3x — " .. UiTheme.numero(ovo.Preco * 3) .. " ouro"
	else
		ui.botao3.Text = "Ovo Triplo & Auto"
	end
	UiTheme.estadoBotao(ui.botao3, if pode3 then "normal" else "disabled")
end

-- Rótulo/cor do botão Auto: trava sem o passe, ciano enquanto ligado.
local function atualizarBotaoAuto()
	local botao = ui.botaoAuto
	if not botao then
		return
	end
	local temPass = estado.Passes.TriploOvoAuto == true
	local ligado = auto ~= nil and auto.Ativo()
	if not temPass then
		botao.Text = "Auto (Ovo Triplo & Auto)"
		UiTheme.estadoBotao(botao, "disabled")
	elseif ligado then
		botao.Text = "Auto: Ligado"
		UiTheme.estadoBotao(botao, "normal", UiTheme.Ciano)
	else
		botao.Text = "Auto: Desligado"
		-- Cinza-azulado médio: lê como botão, mas claramente secundário.
		UiTheme.estadoBotao(botao, "normal", Color3.fromRGB(72, 82, 104))
	end
end

local function limparPalco()
	if not ui.palco then
		return
	end
	for _, filho in ipairs(ui.palco:GetChildren()) do
		if filho:IsA("ViewportFrame") then
			filho:Destroy()
		end
	end
end

local function limparCards()
	if not ui.cards then
		return
	end
	for _, filho in ipairs(ui.cards:GetChildren()) do
		if not filho:IsA("UIListLayout") then
			filho:Destroy()
		end
	end
end

-- Clona o ovo real e posiciona uma câmera própria dentro do ViewportFrame.
local function criarViewport(
	chave: string,
	pos: UDim2,
	tamanho: UDim2,
	rot: number,
	corRachadura: Color3
): ViewportInfo?
	local estacoes = WorldRefs.estacoes()
	local original = estacoes and estacoes:FindFirstChild("Ovo_" .. chave)
	if not original or not original:IsA("Model") then
		return nil
	end

	local viewport = Instance.new("ViewportFrame")
	viewport.Size = tamanho
	viewport.Position = pos
	viewport.Rotation = rot
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(130, 140, 165)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.Parent = ui.palco

	local clone = original:Clone() :: Model
	-- Esconde etiquetas e prompts: só a casca interessa no palco.
	for _, desc in ipairs(clone:GetDescendants()) do
		if desc:IsA("BillboardGui") then
			desc.Enabled = false
		elseif desc:IsA("ProximityPrompt") or desc:IsA("Light") then
			desc:Destroy()
		end
	end
	clone.Parent = viewport

	local cf, bbox = clone:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 38
	camera.CFrame =
		CFrame.lookAt(cf.Position + Vector3.new(bbox.X * 0.45, bbox.Y * 0.25, bbox.Magnitude * 1.45), cf.Position)
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local alvo = clone.PrimaryPart or clone:FindFirstChildWhichIsA("BasePart")
	if not alvo then
		return nil
	end

	-- Trincas neon nascem invisíveis e aparecem em 40/60/80% da animação.
	local rachaduras: { Rachadura } = {}
	local profundidade = alvo.Size.Z * 0.48
	local defs = {
		{ pos = Vector3.new(-0.3, 0.12, profundidade), ang = math.rad(18) },
		{ pos = Vector3.new(0.2, -0.14, profundidade), ang = math.rad(-24) },
		{ pos = Vector3.new(0.45, 0.3, profundidade * 0.9), ang = math.rad(48) },
	}
	for _, def in ipairs(defs) do
		local parte = Instance.new("Part")
		parte.Anchored = true
		parte.CanCollide = false
		parte.Material = Enum.Material.Neon
		parte.Color = corRachadura
		parte.Size = Vector3.new(0.09, alvo.Size.Y * 0.46, 0.09)
		parte.Transparency = 1
		local offset = CFrame.new(def.pos) * CFrame.Angles(0, 0, def.ang)
		parte.CFrame = alvo.CFrame * offset
		parte.Parent = clone
		table.insert(rachaduras, { parte = parte, offset = offset })
	end

	return {
		viewport = viewport,
		camera = camera,
		clone = clone,
		alvo = alvo,
		base = alvo.CFrame,
		cameraBase = camera.CFrame,
		rachaduras = rachaduras,
	}
end

local function montarViewports(chave: string, n: number): { ViewportInfo }
	local infos: { ViewportInfo } = {}
	local ovo = obterOvo(chave)
	local cor = if ovo then ovo.Cor else UiTheme.Ciano
	local corRachadura = cor:Lerp(Color3.new(1, 1, 1), 0.35)

	for i = 1, n do
		local pos: UDim2
		local tamanho: UDim2
		local rot: number
		if n == 1 then
			pos = UDim2.fromScale(0, 0)
			tamanho = UDim2.fromScale(1, 1)
			rot = 0
		else
			tamanho = UDim2.fromScale(0.31, 0.94)
			pos = UDim2.fromScale((i - 1) * 0.345, 0.03)
			rot = (i - 2) * 8
		end
		local info = criarViewport(chave, pos, tamanho, rot, corRachadura)
		if info then
			table.insert(infos, info)
		end
	end
	return infos
end

local function estourarFaiscas(info: ViewportInfo, cor: Color3)
	if not Preferencias.Particulas then
		return
	end
	local centro = info.alvo.CFrame.Position
	for i = 1, 12 do
		local faisca = Instance.new("Part")
		faisca.Shape = Enum.PartType.Ball
		faisca.Material = Enum.Material.Neon
		faisca.Color = cor
		faisca.Size = Vector3.new(0.16, 0.16, 0.16)
		faisca.Anchored = true
		faisca.CanCollide = false
		faisca.CFrame = CFrame.new(centro)
		faisca.Parent = info.viewport
		local ang = (i / 12) * math.pi * 2
		local destino = centro + Vector3.new(math.cos(ang) * 2.4, 1.2 + math.sin(ang * 2) * 1.4, math.sin(ang) * 2.4)
		TweenService:Create(faisca, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(destino),
			Transparency = 1,
			Size = Vector3.new(0.02, 0.02, 0.02),
		}):Play()
		Debris:AddItem(faisca, 0.7)
	end
end

local function tremerCamera(info: ViewportInfo)
	if not Preferencias.Tremor then
		return
	end
	task.spawn(function()
		local baseCam = info.cameraBase
		local fim = os.clock() + 0.15
		while os.clock() < fim do
			if not info.viewport.Parent then
				break
			end
			local dx = (math.random() - 0.5) * 0.5
			local dy = (math.random() - 0.5) * 0.5
			local giro = (math.random() - 0.5) * 0.05
			info.camera.CFrame = baseCam * CFrame.new(dx, dy, 0) * CFrame.Angles(0, 0, giro)
			RunService.RenderStepped:Wait()
		end
		if info.viewport.Parent then
			info.camera.CFrame = baseCam
		end
	end)
end

-- Salto com amplitude crescente + rachaduras + faíscas no fim.
local function animarUm(info: ViewportInfo, duracao: number, id: number, cor: Color3)
	local inicio = os.clock()
	-- Chacoalhada começa junto com a animação do ovo.
	SfxPlayer.tocar("egg_shake")
	local marcos = { 0.4, 0.6, 0.8 }
	while true do
		if sessao ~= id or not info.viewport.Parent then
			break
		end
		local t = math.clamp((os.clock() - inicio) / duracao, 0, 1)
		local altura = info.alvo.Size.Y
		local amplitude = (0.04 + t * t * 0.22) * altura
		local freq = 5 + t * 9
		local salto = math.abs(math.sin(os.clock() * freq)) * amplitude
		local balanco = math.sin(os.clock() * (4 + t * 7)) * math.rad(5 + t * 13)
		info.alvo.CFrame = info.base * CFrame.new(0, salto, 0) * CFrame.Angles(0, 0, balanco)

		for i, rachadura in ipairs(info.rachaduras) do
			rachadura.parte.CFrame = info.alvo.CFrame * rachadura.offset
			if t >= marcos[i] then
				rachadura.parte.Transparency = 0
			end
		end

		if t >= 1 then
			estourarFaiscas(info, cor)
			tremerCamera(info)
			break
		end
		RunService.RenderStepped:Wait()
	end
end

-- 3x: três viewports em leque com 0,15 s de defasagem fixa (sem escalar o atraso).
local function animarConjunto(infos: { ViewportInfo }, id: number, cor: Color3, duracao: number)
	for i, info in ipairs(infos) do
		local atraso = (i - 1) * 0.15
		local restante = duracao - atraso
		task.delay(atraso, function()
			if sessao == id then
				animarUm(info, restante, id, cor)
			end
		end)
	end
end

local function criarCard(pet: PetSorteado, largura: number): Frame
	local cor = corRaridade(pet.Raridade)
	local card = Instance.new("Frame")
	card.Size = UDim2.fromOffset(largura, 210)
	card.BackgroundColor3 = UiTheme.Fundo
	card.BorderSizePixel = 0
	card.Parent = ui.cards
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 14)
	canto.Parent = card
	local borda = Instance.new("UIStroke")
	borda.Color = cor
	borda.Thickness = 3
	borda.Parent = card

	local nome = Instance.new("TextLabel")
	nome.Size = UDim2.new(1, -16, 0, 48)
	nome.Position = UDim2.fromOffset(8, 16)
	nome.BackgroundTransparency = 1
	nome.Font = UiTheme.Titulo
	nome.TextSize = if largura > 200 then 22 else 18
	nome.TextWrapped = true
	nome.TextColor3 = UiTheme.Texto
	nome.Text = nomePetExibicao(pet.Nome)
	nome.Parent = card

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.fromOffset(largura - 32, 30)
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.new(0.5, 0, 0, 70)
	badge.BackgroundColor3 = cor
	badge.BackgroundTransparency = 0.15
	badge.BorderSizePixel = 0
	badge.Font = UiTheme.CorpoBold
	badge.TextSize = 16
	badge.TextColor3 = corDoTexto(cor)
	badge.Text = NOME_RARIDADE[pet.Raridade] or pet.Raridade
	badge.Parent = card
	local cantoBadge = Instance.new("UICorner")
	cantoBadge.CornerRadius = UDim.new(1, 0)
	cantoBadge.Parent = badge

	local def = Economy.Pet(pet.Nome)
	local mult = if def then Economy.MultiplicadorPet(def) * Economy.MultiplicadorEstagio("Normal") else 1
	local multLabel = Instance.new("TextLabel")
	multLabel.Size = UDim2.new(1, -16, 0, 40)
	multLabel.Position = UDim2.new(0, 8, 1, -56)
	multLabel.BackgroundTransparency = 1
	multLabel.Font = UiTheme.Titulo
	multLabel.TextSize = 24
	multLabel.TextColor3 = UiTheme.Dourado
	multLabel.Text = string.format("⚡ x%.2f", mult)
	multLabel.Parent = card

	return card
end

local function mostrarRevelacao(pets: { PetSorteado })
	limparPalco()
	ui.palco.Visible = false
	ui.conteudo.Visible = false
	ui.resultado.Visible = true
	limparCards()

	local largura = if #pets >= 3 then 170 else 230
	for _, pet in ipairs(pets) do
		criarCard(pet, largura)
	end
	revelacao = true
	atualizarBotoes()
end

local function mostrarFalha()
	limparPalco()
	ui.palco.Visible = false
	ui.conteudo.Visible = false
	ui.resultado.Visible = true
	limparCards()

	local aviso = Instance.new("TextLabel")
	aviso.Size = UDim2.new(1, 0, 0, 160)
	aviso.BackgroundTransparency = 1
	aviso.Font = UiTheme.Corpo
	aviso.TextSize = 20
	aviso.TextWrapped = true
	aviso.TextColor3 = UiTheme.Vermelho
	aviso.Text = "Não foi possível abrir — veja o aviso."
	aviso.Parent = ui.cards

	revelacao = true
	atualizarBotoes()
end

local function encerrarRevelacao()
	revelacao = false
	fila = {}
	if ui.resultado then
		ui.resultado.Visible = false
		ui.conteudo.Visible = true
		limparCards()
	end
	atualizarBotoes()
end

local function restaurarEtiquetaOvo()
	if etiquetaOculta and etiquetaOculta.Parent then
		etiquetaOculta.Enabled = etiquetaAntes
	end
	etiquetaOculta = nil
end

-- Esconde a etiqueta 3D do ovo aberto: ela não pode vazar atrás do modal.
local function ocultarEtiquetaOvo(chave: string)
	restaurarEtiquetaOvo()
	local estacoes = WorldRefs.estacoes()
	local estacao = estacoes and estacoes:FindFirstChild("Ovo_" .. chave)
	if not estacao then
		return
	end
	for _, item in ipairs(estacao:GetDescendants()) do
		if item:IsA("BillboardGui") then
			etiquetaOculta = item
			etiquetaAntes = item.Enabled
			item.Enabled = false
			break
		end
	end
end

local function fecharModal()
	sessao += 1
	animando = false
	revelacao = false
	fila = {}
	-- Fechar a janela sempre desliga o auto (sem aviso).
	local api = auto
	if api then
		api.Parar(nil, true)
	end
	chaveAtual = nil
	limparPalco()
	atualizarBotaoAuto()
	-- Repouso: o dimmer some junto com o modal (não conta como HUD).
	if ui.fundo then
		ui.fundo.Visible = false
	end
	if ui.gui then
		ui.gui.Enabled = false
	end
	-- Devolve a etiqueta 3D do ovo ao mundo e a guia à tela.
	restaurarEtiquetaOvo()
	marcarModalOvo(false)
end

local function abrirModal(chave: string)
	local ovo = obterOvo(chave)
	if not ovo then
		return
	end
	sessao += 1
	animando = false
	revelacao = false
	fila = {}
	pedido = 1
	chaveAtual = chave
	limparPalco()
	limparCards()

	-- Sessão ativa: o dimmer aparece e cobre a viewport inteira.
	if ui.fundo then
		ui.fundo.Visible = true
	end
	ocultarEtiquetaOvo(chave)
	marcarModalOvo(true)
	ui.titulo.Text = string.upper(ovo.Nome)
	ui.titulo.TextColor3 = UiTheme.Dourado
	ui.preco.Text = "Preço unitário: " .. UiTheme.numero(ovo.Preco) .. " ouro"
	montarChips(ovo)
	ui.conteudo.Visible = true
	ui.palco.Visible = false
	ui.resultado.Visible = false
	ui.gui.Enabled = true
	atualizarBotoes()

	-- Entrada elástica do painel compacto.
	ui.painel.Size = UDim2.fromOffset(540, 300)
	TweenService:Create(ui.painel, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(620, 340),
	}):Play()
end

local function iniciarAbertura(n: number)
	if animando or revelacao then
		return
	end
	local chave = chaveAtual
	if not chave then
		return
	end
	local ovo = obterOvo(chave)
	if not ovo then
		return
	end
	if n == 3 and estado.Passes.TriploOvoAuto ~= true then
		return
	end
	if estado.Ouro < ovo.Preco * n then
		return
	end

	sessao += 1
	local id = sessao
	animando = true
	revelacao = false
	fila = {}
	pedido = n
	limparCards()
	ui.conteudo.Visible = false
	ui.resultado.Visible = false
	ui.palco.Visible = true
	limparPalco()
	atualizarBotoes()

	local cor = ovo.Cor:Lerp(Color3.new(1, 1, 1), 0.4)
	local infos = montarViewports(chave, n)

	-- O servidor decide; aqui só pedimos o lote.
	local evento = Evento
	if evento then
		evento:FireServer("ComprarOvo", { Ovo = chave, Count = n })
	end

	local inicio = os.clock()
	-- Duração única (com o fator de câmera lenta) usada pela animação e pela espera.
	local duracao = (if n == 3 then 3.0 else 2.4) * fatorLento
	animarConjunto(infos, id, cor, duracao)
	task.wait(duracao)

	-- Espera o Eclosao: sem ele, o servidor recusou. O limite acompanha o modo lento.
	local limite = math.max(3.4, duracao + 0.4)
	while #fila < n and os.clock() - inicio < limite and sessao == id do
		task.wait(0.05)
	end
	if sessao ~= id then
		return
	end

	animando = false
	if #fila < n then
		mostrarFalha()
	else
		mostrarRevelacao(fila)
		-- Auto ligado: a revelação se fecha sozinha para emendar o próximo lote.
		local api = auto
		if api and api.Ativo() then
			task.delay(1.2, encerrarRevelacao)
		end
	end
end

-- Ponto de entrada chamado por init.client.luau.
function EggHatch.iniciar(cfg: ConfigIniciar)
	-- Idempotente: evita duplicar a GUI se outro ponto de entrada também ligar.
	if ui.gui ~= nil then
		return
	end
	Evento = cfg.Evento
	criarInterface()

	-- Auto: estado replicado + distância até o pedestal do ovo aberto.
	auto = AutoHatch.novo({
		estado = function()
			local distancia = 999
			local personagem = Players.LocalPlayer.Character
			local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart")
			local chave = chaveAtual
			if chave and raiz and raiz:IsA("BasePart") then
				local estacoes = WorldRefs.estacoes()
				local estacao = estacoes and estacoes:FindFirstChild("Ovo_" .. chave)
				if estacao and estacao:IsA("Model") then
					local alvo = estacao.PrimaryPart or estacao:FindFirstChild("Pedestal")
					if alvo and alvo:IsA("BasePart") then
						distancia = (raiz.Position - alvo.Position).Magnitude
					end
				end
			end
			return {
				Ouro = estado.Ouro,
				Vagas = estado.Capacidade - estado.Pets,
				Distancia = distancia,
				TemPass = estado.Passes.TriploOvoAuto == true,
				Ocupado = animando or revelacao,
			}
		end,
		aoDisparar = function(n: number)
			iniciarAbertura(n)
		end,
		aoParar = function(motivo: string)
			atualizarBotaoAuto()
			AlertPopupController.mostrar(motivo, "aviso")
		end,
	})

	ui.fechar.MouseButton1Click:Connect(fecharModal)
	-- Exclusividade: se o HUD abrir outro modal, o modal de ovo fecha junto.
	-- WaitForChild em task: o HUD pode ser criado depois do bootstrap do ovo.
	local pgHud = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(function()
		local hudGui = pgHud:WaitForChild("AetherHud", 15)
		if hudGui then
			hudGui:GetAttributeChangedSignal("FecharOvoModal"):Connect(function()
				if ui.gui and ui.gui.Enabled then
					fecharModal()
				end
			end)
		end
	end)
	-- Escape fecha o modal de ovo, como os demais modais do HUD.
	-- Ignora gameProcessed: o Escape abre o menu do Roblox e ainda assim deve fechar o modal.
	UserInputService.InputBegan:Connect(function(input: InputObject, _processado: boolean)
		if input.KeyCode == Enum.KeyCode.Escape and ui.gui and ui.gui.Enabled then
			fecharModal()
		end
	end)
	ui.botao1.MouseButton1Click:Connect(function()
		iniciarAbertura(1)
	end)
	ui.botao3.MouseButton1Click:Connect(function()
		iniciarAbertura(3)
	end)
	ui.botaoAuto.MouseButton1Click:Connect(function()
		if estado.Passes.TriploOvoAuto ~= true then
			AlertPopupController.mostrar("Requer Ovo Triplo & Auto", "erro")
			return
		end
		local api = auto
		local chave = chaveAtual
		local ovo = if chave then obterOvo(chave) else nil
		if not api or not ovo then
			return
		end
		-- Toggle: ligado para no próximo lote; desligado é silencioso.
		if api.Ativo() then
			api.Parar(nil, true)
		else
			api.Ligar(ovo.Preco)
		end
		atualizarBotaoAuto()
	end)
	atualizarBotaoAuto()
	ui.continuar.MouseButton1Click:Connect(encerrarRevelacao)

	-- Gancho de QA (Studio): abre o modal e dispara a animação sem clique real.
	if RunService:IsStudio() then
		local anterior = ReplicatedStorage:FindFirstChild("EggHatchQA")
		if anterior then
			anterior:Destroy()
		end
		local gancho = Instance.new("BindableFunction")
		gancho.Name = "EggHatchQA"
		gancho.Parent = ReplicatedStorage
		gancho.OnInvoke = function(acao: string, valor: any)
			if ui.gui == nil then
				return false
			end
			if acao == "abrir" and type(valor) == "string" then
				abrirModal(valor)
				return ui.gui.Enabled
			elseif acao == "animar" then
				iniciarAbertura(if tonumber(valor) == 3 then 3 else 1)
				return true
			elseif acao == "auto" then
				local chave = chaveAtual
				local ovo = if chave then obterOvo(chave) else nil
				local api = auto
				if not api or not ovo then
					return false
				end
				if valor == true then
					api.Ligar(ovo.Preco)
				else
					api.Parar(nil, true)
				end
				atualizarBotaoAuto()
				return api.Ativo()
			elseif acao == "lento" then
				fatorLento = if valor == true then 4 else 1
				return fatorLento
			elseif acao == "fechar" then
				fecharModal()
				return true
			elseif acao == "estado" then
				return {
					Aberto = ui.gui.Enabled,
					Animando = animando,
					Revelacao = revelacao,
					Auto = auto ~= nil and auto.Ativo(),
					Chave = chaveAtual,
					Ouro = estado.Ouro,
				}
			end
			return false
		end
	end

	-- Estado e abertura vinda do mundo.
	cfg.Notify.OnClientEvent:Connect(function(acao, carga)
		if acao == "Estado" and type(carga) == "table" then
			estado.Ouro = tonumber(carga.Ouro) or estado.Ouro
			estado.Capacidade = tonumber(carga.Capacidade) or estado.Capacidade
			if type(carga.Pets) == "table" then
				local contagem = 0
				for _ in pairs(carga.Pets) do
					contagem += 1
				end
				estado.Pets = contagem
			elseif tonumber(carga.InventarioPets) then
				estado.Pets = tonumber(carga.InventarioPets) or estado.Pets
			end
			atualizarBotoes()
		elseif acao == "AbrirOvo" and type(carga) == "string" then
			abrirModal(carga)
		end
	end)

	-- Resultados chegam via Fx Eclosao (um por pet do lote).
	cfg.Fx.OnClientEvent:Connect(function(acao, carga)
		if acao ~= "Eclosao" or not animando then
			return
		end
		if type(carga) ~= "table" or type(carga.Nome) ~= "string" then
			return
		end
		if #fila >= pedido then
			return
		end
		table.insert(fila, {
			Nome = carga.Nome,
			Raridade = tostring(carga.Raridade or "Comum"),
		})
	end)

	-- Game Passes: habilita o botão 3x apenas com Ovo Triplo & Auto.
	local monet = ReplicatedStorage:WaitForChild("MonetizationEvent") :: RemoteEvent
	monet.OnClientEvent:Connect(function(dados)
		if type(dados) ~= "table" or type(dados.Passes) ~= "table" then
			return
		end
		local novo: { [string]: boolean } = {}
		for _, chave in ipairs(dados.Passes) do
			if type(chave) == "string" then
				novo[chave] = true
			end
		end
		estado.Passes = novo
		atualizarBotoes()
		atualizarBotaoAuto()
	end)
end

return EggHatch
