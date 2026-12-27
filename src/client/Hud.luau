--!strict
-- Interface do Aether Forge: HUD, janelas, fusão, runas e progressão.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local UiTheme = require(script.Parent.UiTheme)
local UiIcons = require(script.Parent.UiIcons)
local Sons = require(script.Parent.Sons)
local SfxPlayer = require(script.Parent.SfxPlayer)
local Preferencias = require(script.Parent.Preferencias)
local AlertPopupController = require(script.Parent.ui.AlertPopupController)
local IconeTexto = require(script.Parent.ui.IconeTexto)
local SaldoChip = require(script.Parent.ui.SaldoChip)
local MonetizationConfig = require(ReplicatedStorage.Shared.MonetizationConfig)
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Economy = require(ReplicatedStorage.Shared.Economy)
local BigNum = require(ReplicatedStorage.Shared.math.BigNum)
local BoostConfig = require(ReplicatedStorage.Shared.config.BoostConfig)
local IconsConfig = require(ReplicatedStorage.Shared.config.IconsConfig)
local _RoletaConfig = require(ReplicatedStorage.Shared.config.RoletaConfig)
local AdminConfig = require(ReplicatedStorage.Shared.config.AdminConfig)
local DiarioConfig = require(ReplicatedStorage.Shared.config.DiarioConfig)
local Retencao = require(ReplicatedStorage.Shared.Retencao)
local HudLayout = require(ReplicatedStorage.Shared.HudLayout)
-- Estado do admin chega pelo AetherNotify; o controller só lê e aplica no cliente.
local AdminController = require(script.Parent.gameplay.AdminController)
local AdminPanel = require(script.Parent.gameplay.AdminPanel)
local RoletaController = require(script.Parent.gameplay.RoletaController)
local WorldRefs = require(ReplicatedStorage.Shared.world.WorldRefs)
local monetCmd = ReplicatedStorage:WaitForChild("MonetizationCmd")

-- B4: janela propria do diario (colecao + missoes).
local DiarioPanel = require(script.Parent.ui.DiarioPanel)
local SantuarioEterPanel = require(script.Parent.ui.SantuarioEterPanel)
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local ModelFactory = require(ReplicatedStorage.Shared.ModelFactory)

local Hud = {}
local passesOwned: { [string]: boolean } = {}

-- Gamepasses: tema, ícone e bullets objetivos por passe (cards reutilizados).
local PASS_TEMAS: { [string]: Color3 } = {
	PassoVeloz = Color3.fromRGB(76, 196, 255),
	MochilaDupla = Color3.fromRGB(188, 132, 255),
	ImaEtereo = Color3.fromRGB(90, 224, 230),
	MestreForja = Color3.fromRGB(255, 156, 74),
	DobroXP = Color3.fromRGB(122, 232, 130),
	DobroOuro = Color3.fromRGB(255, 205, 74),
	MaisSlotsPet = Color3.fromRGB(255, 132, 190),
	SorteDivina = Color3.fromRGB(196, 132, 255),
	TriploOvoAuto = Color3.fromRGB(255, 160, 90),
	PoderTitanico = Color3.fromRGB(255, 104, 104),
	ImperadorVIP = Color3.fromRGB(255, 196, 64),
}
-- Chaves reais do IconsConfig: o card usa o PNG oficial quando disponível.
local PASS_ICONES: { [string]: string } = {
	PassoVeloz = "PocaoVelocidade",
	MochilaDupla = "Mochila",
	ImaEtereo = "CristalEter",
	MestreForja = "PlacaForja",
	DobroXP = "XP",
	DobroOuro = "Ouro",
	MaisSlotsPet = "FatiaPet",
	SorteDivina = "BtnRoleta",
	TriploOvoAuto = "OvoPedra",
	PoderTitanico = "Frenesi",
	ImperadorVIP = "PasseVIP",
}
local PASS_BULLETS: { [string]: string } = {
	PassoVeloz = "• +30% WalkSpeed\n• Rastro nos pés",
	MochilaDupla = "• Capacidade de fragmentos x2\n• Mais tempo minerando",
	ImaEtereo = "• Atrai drops em 35 studs\n• +10% fragmentos",
	MestreForja = "• Vender Agora no HUD\n• +15% Ouro",
	DobroXP = "• Todo XP ganho em dobro",
	DobroOuro = "• Todo Ouro ganho em dobro",
	MaisSlotsPet = "• +2 pets equipados",
	SorteDivina = "• Raros e lendários x2",
	TriploOvoAuto = "• Abrir ovos 3x\n• Auto-Chocar",
	PoderTitanico = "• Extração x2\n• +15% de crítico",
	ImperadorVIP = "• +50% Ouro e XP\n• VIP, +1 slot e Sala VIP",
}
local function passCor(pass: any): Color3
	return PASS_TEMAS[tostring(pass.Chave)] or Color3.fromRGB(120, 170, 255)
end
local function aplicarCardPass(card: Frame, pass: any, dono: boolean): ()
	local cor = passCor(pass)
	local id = tonumber(pass.GamePassId) or 0
	local destaque = pass.Destaque == true or id <= 0
	local grad = card:FindFirstChild("Gradiente")
	if grad and grad:IsA("UIGradient") then
		grad.Color = if dono
			then ColorSequence.new(Color3.fromRGB(20, 46, 36), Color3.fromRGB(12, 22, 20))
			else ColorSequence.new(
				(cor :: Color3):Lerp(Color3.fromRGB(18, 22, 34), 0.72),
				Color3.fromRGB(14, 18, 28)
			)
	end
	card.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
	local borda = card:FindFirstChildOfClass("UIStroke")
	if borda then
		borda.Color = if dono
			then Color3.fromRGB(64, 214, 122)
			else (if destaque then Color3.fromRGB(255, 206, 84) else cor)
		borda.Thickness = if dono or destaque then 2.4 else 1.2
		borda.Transparency = if dono or destaque then 0 else 0.25
	end
	local badgeIcone = card:FindFirstChild("IconeBadge")
	if badgeIcone and badgeIcone:IsA("Frame") then
		badgeIcone.BackgroundColor3 = if dono
			then Color3.fromRGB(30, 116, 72)
			else cor:Lerp(Color3.fromRGB(12, 16, 26), 0.35)
		local tracoIcone = badgeIcone:FindFirstChildOfClass("UIStroke")
		if tracoIcone then
			tracoIcone.Color = if dono then Color3.fromRGB(120, 240, 170) else cor
			tracoIcone.Transparency = if dono then 0.15 else 0.35
		end
	end
	-- Um único estado por card: dono ("POSSUI") ou preço + "COMPRAR"; nunca os dois repetidos.
	local status = card:FindFirstChild("Status")
	if status and status:IsA("TextLabel") then
		status.Visible = not dono and id > 0
		if status.Visible then
			status.Text = Economy.FormatarRobux(tonumber(pass.Preco) or 0)
			status.BackgroundColor3 = Color3.fromRGB(58, 46, 22)
			status.TextColor3 = Color3.fromRGB(255, 226, 138)
		end
	end
	local bt = card:FindFirstChild("Comprar")
	if bt and bt:IsA("TextButton") then
		if id <= 0 then
			bt.Text = "EM BREVE"
			UiTheme.estadoBotao(bt, "disabled")
			bt.Interactable, bt.Active, bt.Selectable, bt.AutoButtonColor = false, false, false, false
		elseif dono then
			bt.Text = "POSSUI"
			-- Verde de conquista, mas travado: o passe já está ativo.
			UiTheme.estadoBotao(bt, "normal", UiTheme.sucesso)
			bt.Interactable, bt.Active, bt.Selectable, bt.AutoButtonColor = false, false, false, false
		else
			bt.Text = "COMPRAR"
			UiTheme.estadoBotao(bt, "normal", if destaque then UiTheme.aviso else cor)
			bt.Interactable = true
		end
	end
end
local jogador = Players.LocalPlayer
local evento: RemoteEvent
local gui: ScreenGui
local janelaAtual = ""
-- Refs/estado das melhorias de UI: destaque de venda, avisos de mochila e confirmação de exclusão.
local botaoVenderAgora: TextButton? = nil
local hubDica: TextLabel? = nil
local nivelAvisoMochila = 0
local confirmarExclusaoAte = 0
local confirmarExclusaoNomes: { string } = {}
local confirmarExclusaoToken = 0

-- Recupera referência do HUD se o upvalue foi perdido (defensivo).
local function resolverGui(): ScreenGui?
	if gui and gui.Parent then
		return gui
	end
	local pg = jogador:FindFirstChildOfClass("PlayerGui")
	local achado = pg and pg:FindFirstChild("AetherHud")
	if achado and achado:IsA("ScreenGui") then
		gui = achado
		return gui
	end
	return nil
end
-- X de todos os modais: alvo confortável no touch (56 design ≈ 38 px físicos a 0.68).
local function ajustarFecharModais()
	local g = if gui and gui.Parent then gui else resolverGui()
	if not g then
		return
	end
	local cam = workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local vpValido = vp.X > 2 and vp.Y > 2
	local pequeno = vpValido and (vp.X < 900 or vp.Y < 540)
	local grande = UserInputService.TouchEnabled or pequeno
	for _, filho in ipairs(g:GetChildren()) do
		if filho:IsA("Frame") and string.sub(filho.Name, 1, 6) == "Janela" then
			local fechar = filho:FindFirstChild("Fechar")
			if fechar and fechar:IsA("TextButton") then
				if grande then
					fechar.Size = UDim2.fromOffset(56, 56)
					fechar.Position = UDim2.new(1, -64, 0, 6)
				else
					fechar.Size = UDim2.fromOffset(40, 40)
					fechar.Position = UDim2.new(1, -50, 0, 8)
				end
			end
		end
	end
end
-- Backpack nativa some enquanto qualquer modal estiver aberto.
local ultimaBackpackOculta: boolean? = nil
local function algumModalAberto(): boolean
	if janelaAtual ~= "" then
		return true
	end
	if gui and gui.Parent then
		for _, filho in ipairs(gui:GetChildren()) do
			if filho:IsA("Frame") and string.sub(filho.Name, 1, 6) == "Janela" and filho.Visible then
				return true
			end
		end
		if gui:GetAttribute("ModalOvo") == true then
			return true
		end
	end
	return DiarioPanel.estaAberto() or RoletaController.estaAberto() or SantuarioEterPanel.estaAberto()
end
local function atualizarBackpackModal()
	local ocultar = algumModalAberto()
	-- A pílula de recursos sai junto com os modais para não ficar meio coberta.
	local barraTopo = gui and gui:FindFirstChild("BarraTopo")
	if barraTopo and barraTopo:IsA("Frame") then
		barraTopo.Visible = not ocultar
	end
	if ultimaBackpackOculta == ocultar then
		return
	end
	-- pcall: SetCoreGuiEnabled pode falhar antes do PlayerGui ficar pronto.
	local ok = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not ocultar)
	end)
	if ok then
		ultimaBackpackOculta = ocultar
	end
end
-- B1: detalhe do pet selecionado (1 ViewportFrame unico).
local petDetalheChave: string? = nil
local petDetalheConn: RBXScriptConnection? = nil
local petDetalheAngulo = 0
local petDetalheModelo: Model? = nil
local petQtdCache: { [string]: number } = {}
local petEqCache: { [string]: number } = {}
-- F7: filtro de pets (raridade ou equipados) e FTUE de 60 s no guia.
local FILTROS_PET = { "Todos", "Comum", "Incomum", "Raro", "Epico", "Lendario", "Equipados" }
local filtroPetAtual = "Todos"
local ftueFim = 0
local ftuePasso = ""

local function textoFiltroPet(): string
	return "Filtro: " .. (if filtroPetAtual == "Equipados" then "Equip." else filtroPetAtual)
end

-- Regra do filtro: Todos, raridade do pet ou somente os que têm cópia equipada.
local function petPassaFiltro(chave: string, equipadas: number): boolean
	if filtroPetAtual == "Todos" then
		return true
	end
	if filtroPetAtual == "Equipados" then
		return equipadas > 0
	end
	local nome = Economy.SepararChave(chave)
	local def = Economy.Pet(nome)
	return def ~= nil and def.Raridade == filtroPetAtual
end
-- Versao do banner: um fechamento antigo nao pode apagar um marco mais novo.
local anuncioVersao = 0
-- Guia da forja: evita empilhar feixes quando a mochila continua cheia.
local guiaForjaAtiva = false
-- Tweens do banner: guardados para cancelar um marco anterior no meio da animação.
local anuncioEntrada: Tween? = nil
local anuncioSaida: Tween? = nil

-- Hub de Códigos (v2.3.0): referências para animar sem recriar a UI.
local hubCodigos: Frame? = nil
local hubCampo: TextBox? = nil
local hubStatus: TextLabel? = nil
local hubProgresso: TextLabel? = nil
local hubBarra: Frame? = nil
local hubEscala: UIScale? = nil
local hubOcupado = false
-- Retenção (v2.3.0): progresso de rebirth e alerta de mochila.
local retencaoBarra: Frame? = nil
local retencaoTexto: TextLabel? = nil
local retencaoTitulo: TextLabel? = nil
local alertaMochila: TextLabel? = nil
local badgePresentes: TextLabel? = nil
-- Pilha do topo: guia some perto de ovos para não cobrir o billboard 3D.
local promptOvoAtivo = false
local compactoAtual = false
local posicionarTopoHook: (() -> ())? = nil
local ultimoAlertaY: number? = nil
local ultimoXpRatio: number? = nil
local ultimoNivel = 0
local tweenXp: Tween? = nil

-- Gradiente vertical do fundo: topo iluminado, base sombreada (efeito glossy).
local function sequenciaBrilho(cor: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, cor:Lerp(Color3.new(1, 1, 1), 0.22)),
		ColorSequenceKeypoint.new(1, cor:Lerp(Color3.new(0, 0, 0), 0.18)),
	})
end

-- Cria ou refaz o gradiente do fundo: um único lugar define a receita do brilho.
local function gradiente(fundo: Frame, cor: Color3)
	local brilho = fundo:FindFirstChild("Brilho")
	if brilho and brilho:IsA("UIGradient") then
		brilho.Color = sequenciaBrilho(cor)
		return
	end
	local novo = Instance.new("UIGradient")
	novo.Name = "Brilho"
	novo.Rotation = 90
	novo.Color = sequenciaBrilho(cor)
	novo.Parent = fundo
end

-- Aplica o visual padrão em botões de texto (TextColor3/Font só existem em TextButton).
local function estilizar(b: TextButton, cor: Color3?)
	-- O gradiente não pode morar no próprio botão: no Roblox ele tinge também as
	-- letras. Por isso o fundo é um Frame separado e o botão só carrega o texto.
	local base = cor or UiTheme.Cartao
	-- Camada herdada do pai: o botão do modal fica acima do painel dele e a barra
	-- de ações (pai em ZIndex 0) continua sendo coberta pela janela aberta.
	local pai = b.Parent
	local camada = if pai and pai:IsA("GuiObject") then pai.ZIndex else 1
	b.BackgroundTransparency = 1
	b.ZIndex = camada + 1
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = UiTheme.CorpoBold
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	-- Um único contorno escuro no texto; nada de UIStroke contextual duplicando.
	b.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
	b.TextStrokeTransparency = 0.45
	local fundo = Instance.new("Frame")
	fundo.Name = "Fundo"
	fundo.Size = UDim2.new(1, 0, 1, 0)
	fundo.BackgroundColor3 = base
	fundo.BorderSizePixel = 0
	fundo.ZIndex = camada
	fundo.Parent = b
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 8)
	canto.Parent = fundo
	gradiente(fundo, base)
	-- O contorno do texto é o TextStroke acima: um UIStroke contextual aqui
	-- desenharia uma segunda linha borrada em volta das letras.
	UiTheme.animar(b)
end

-- Escala o texto ao espaço disponível, com piso e teto de legibilidade.
-- Fica antes de botao/janela/linhaRecurso: local só vale após a declaração.
local function ajustarTexto(alvo: TextLabel | TextButton, minimo: number, maximo: number)
	-- União não aceita escrita de propriedade: estreita para TextLabel (o
	-- TextScaled/constraint são os mesmos nos dois ramos).
	local label: TextLabel = alvo :: TextLabel
	label.TextScaled = true
	local antigo = label:FindFirstChildOfClass("UITextSizeConstraint")
	if antigo then
		antigo:Destroy()
	end
	local limite = Instance.new("UITextSizeConstraint")
	limite.MinTextSize = minimo
	limite.MaxTextSize = maximo
	limite.Parent = label
end

-- Texto de uma linha que encolhe para caber: mede a largura real e fixa o TextSize.
-- No Roblox atual, TextScaled com TextWrapped quebra em duas linhas em vez de encolher.
local function ajustarLinhaUnica(
	alvo: TextLabel | TextButton,
	texto: string,
	fonte: Enum.Font,
	largura: number,
	maximo: number,
	minimo: number
)
	-- União não aceita escrita de propriedade: estreita para TextLabel.
	local label: TextLabel = alvo :: TextLabel
	label.Font = fonte
	label.TextScaled = false
	label.TextWrapped = false
	local antigo = label:FindFirstChildOfClass("UITextSizeConstraint")
	if antigo then
		antigo:Destroy()
	end
	local tamanho = maximo
	if texto ~= "" and largura > 0 then
		local medida = TextService:GetTextSize(texto, maximo, fonte, Vector2.new(10000, 100))
		if medida.X > largura then
			tamanho = math.floor(maximo * largura / medida.X)
		end
	end
	label.TextSize = math.clamp(tamanho, minimo, maximo)
end

-- Reajusta os rótulos da BarraTopo para a largura atual do painel (desktop/mobile).
local function reajustarTextosTopo(topo: Frame)
	local largura = topo.Size.X.Offset
	if largura <= 0 then
		return
	end
	local fonte = UiTheme.CorpoBold
	for _, nome in ipairs({ "OuroTop", "GemasTop", "MultTop", "RebirthTop" }) do
		local l = topo:FindFirstChild(nome, true)
		if l and l:IsA("TextLabel") then
			ajustarLinhaUnica(l, l.Text, fonte, math.max(30, 0.24 * largura - 16), 14, 9)
		end
	end
	local nivel = topo:FindFirstChild("Nivel")
	if nivel and nivel:IsA("TextLabel") then
		ajustarLinhaUnica(nivel, nivel.Text, fonte, math.max(60, 0.56 * largura - 20), 20, 12)
	end
	local xp = topo:FindFirstChild("XpTexto")
	if xp and xp:IsA("TextLabel") then
		ajustarLinhaUnica(xp, xp.Text, fonte, math.max(50, 0.46 * largura - 20), 15, 11)
	end
	local combo = topo:FindFirstChild("Combo")
	if combo and combo:IsA("TextLabel") then
		ajustarLinhaUnica(combo, combo.Text, fonte, 168, 15, 11)
	end
end

-- Preço inteiro do Mestre da Forja: o rótulo nunca exibe decimais.
local function precoMestreForja(): number
	local pass = MonetizationConfig.PorChave.MestreForja
	return math.floor(if pass then pass.Preco else 10)
end

-- Rótulo oficial do botão de venda: flash e status leem a mesma fonte.
local function rotuloVenda(): string
	if passesOwned.MestreForja then
		return "Vender Agora"
	end
	return string.format("🔒 Vender %d Robux", precoMestreForja())
end

-- Feedback curto: troca o texto por "Vendendo..." e restaura em 0,6 s.
local function piscarVenda()
	local botoes = gui and gui:FindFirstChild("Botoes")
	-- O botão fica dentro de Botoes.Legado: busca recursiva acha o alvo real.
	local b = botoes and botoes:FindFirstChild("BtVenderAgora", true)
	if not (b and b:IsA("TextButton")) then
		return
	end
	b.Text = "Vendendo..."
	ajustarLinhaUnica(b, b.Text, Enum.Font.GothamBlack, 104, 16, 11)
	b.TextColor3 = UiTheme.Dourado
	task.delay(0.6, function()
		if b.Parent then
			b.Text = rotuloVenda()
			ajustarLinhaUnica(b, b.Text, Enum.Font.GothamBlack, 104, 16, 11)
			-- Remove o cadeado textual sem duplicar ícone (botão é centrado).
			IconeTexto.aplicarEm(b)
			b.TextColor3 = Color3.new(1, 1, 1)
		end
	end)
end

local function botao(
	pai: Instance,
	nome: string,
	texto: string,
	pos: UDim2,
	clique: () -> (),
	tam: UDim2?,
	cor: Color3?
): TextButton
	local b = Instance.new("TextButton")
	b.Name = nome
	b.Size = tam or UDim2.new(1, -16, 0, 34)
	b.Position = pos
	b.Text = texto
	b.Parent = pai
	ajustarTexto(b, 18, 28)
	estilizar(b, cor)
	b.MouseButton1Click:Connect(clique)
	return b
end

local function rotulo(pai: Instance, nome: string, texto: string, pos: UDim2, cor: Color3?, tamanho: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = nome
	l.Size = UDim2.new(1, -16, 0, 26)
	l.Position = pos
	l.BackgroundTransparency = 1
	l.Text = texto
	l.TextColor3 = cor or Color3.fromRGB(235, 240, 250)
	l.TextSize = tamanho or 14
	l.Font = UiTheme.Corpo
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = pai
	return l
end

local function painel(nome: string, tam: UDim2, pos: UDim2, transparencia: number?): Frame
	local f = Instance.new("Frame")
	f.Name = nome
	f.Size = tam
	f.Position = pos
	f.BackgroundColor3 = UiTheme.Fundo
	f.BackgroundTransparency = transparencia or 0.08
	f.Parent = gui
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 12)
	canto.Parent = f
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(70, 88, 120)
	borda.Thickness = 1.5
	borda.Transparency = 0.35
	borda.Parent = f
	-- Filé dourado no topo: assinatura visual arcana dos painéis.
	local filete = Instance.new("Frame")
	filete.Name = "FileteDourado"
	filete.Size = UDim2.new(1, 0, 0, 2)
	filete.BackgroundColor3 = UiTheme.Dourado
	filete.BorderSizePixel = 0
	filete.ZIndex = f.ZIndex + 1
	filete.Parent = f
	return f
end

-- Cria um modal já com botão X: toda janela precisa de saída visível.
-- Todo modal nasce centrado no viewport: o tamanho é decidido por quem chama.
local function janela(nome: string, tamanho: UDim2): Frame
	-- Transparência 0: nada do HUD de trás vaza para dentro da janela.
	local f = painel(nome, tamanho, UDim2.new(0.5, 0, 0.5, 0), 0)
	-- Âncora no centro: cresce para os dois lados em qualquer resolução.
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Visible = false
	-- Nenhum recorte: título e ✕ ficam inteiros mesmo colados no topo.
	f.ClipsDescendants = false
	local limite = Instance.new("UISizeConstraint")
	-- B8: modais limitados à área segura (~90%x86%) sem estourar mobile.
	limite.MinSize = Vector2.new(320, 260)
	limite.MaxSize = Vector2.new(940, 620)
	limite.Parent = f
	-- X vermelho glossy do Design System: mesmo padrão em todos os modais.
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
			-- Fecha pelo estado central: o escurecimento sai de cena junto.
			Hud.alternar("")
		end,
	})
	fechar.ZIndex = 12
	local fundoFechar = fechar:FindFirstChild("Fundo")
	if fundoFechar and fundoFechar:IsA("GuiObject") then
		fundoFechar.ZIndex = 11
	end
	-- Chip de saldo sempre visível dentro do modal (atualizado pelo Hud.atualizar).
	SaldoChip.garantir(f)
	return f
end

-- Cada recurso vira uma pílula: ícone e texto dentro do mesmo fundo arredondado.
local function linhaRecurso(
	pai: Instance,
	nome: string,
	texto: string,
	y: number,
	cor: Color3,
	icone: (Instance, number, number) -> GuiObject
)
	local pilha = Instance.new("Frame")
	pilha.Name = "Pilha" .. nome
	pilha.Size = UDim2.new(1, -12, 0, 26)
	pilha.Position = UDim2.new(0, 6, 0, y - 2)
	pilha.BackgroundColor3 = Color3.fromRGB(20, 26, 38)
	pilha.BackgroundTransparency = 0.25
	pilha.BorderSizePixel = 0
	pilha.Parent = pai
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 13)
	canto.Parent = pilha
	local borda = Instance.new("UIStroke")
	borda.Color = cor
	borda.Thickness = 1
	borda.Transparency = 0.55
	borda.Parent = pilha
	icone(pilha, 10, 2)
	local l = Instance.new("TextLabel")
	l.Name = nome
	l.Size = UDim2.new(1, -52, 1, 0)
	l.Position = UDim2.new(0, 44, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = texto
	l.TextColor3 = cor
	l.TextSize = 14
	l.Font = UiTheme.Corpo
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	-- Números enormes (ex.: 224Qa) não podem vazar a pílula.
	l.TextWrapped = false
	l.TextTruncate = Enum.TextTruncate.AtEnd
	-- Pílulas de status: crescem até 26 e encolhem até 16 antes de truncar.
	ajustarTexto(l, 16, 26)
	l.Parent = pilha
	return l
end

-- O rótulo do recurso mora dentro da pílula: busca em dois níveis.
local function textoRecurso(lateral: Instance, nome: string, texto: string)
	local pilha = lateral:FindFirstChild("Pilha" .. nome)
	local alvo = pilha and pilha:FindFirstChild(nome)
	if alvo and alvo:IsA("TextLabel") then
		alvo.Text = texto
	end
end

-- Política de contorno: nunca troca a cor autoral nem cria UIStroke no texto.
-- Só textos claros e grandes recebem UM TextStroke escuro; textos pequenos
-- (<= 13 px), coloridos (status/raridade) ou marcados com SemContorno ficam
-- limpos. Isso remove o contorno duplo de Roleta, Códigos, Admin e Rebirth.
local function aplicarContornos(raiz: Instance)
	local function corClara(c: Color3): boolean
		local r, g, b = c.R, c.G, c.B
		local maior = math.max(r, g, b)
		local menor = math.min(r, g, b)
		return menor >= 0.78 and (maior - menor) <= 0.2
	end
	local function em(inst: Instance)
		if not (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) then
			return
		end
		local alvo: any = inst
		if inst:IsA("TextBox") then
			inst.PlaceholderColor3 = Color3.fromRGB(214, 218, 228)
		end
		local optIn = inst:GetAttribute("Contorno") == true
		local optOut = inst:GetAttribute("SemContorno") == true
		local pequeno = alvo.TextSize <= 13
		local claro = corClara(alvo.TextColor3)
		if optIn or (not optOut and not pequeno and claro) then
			alvo.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
			alvo.TextStrokeTransparency = if optIn then 0.15 else 0.35
		end
		-- Som de clique: liga uma vez por botão, inclusive nos criados depois.
		if inst:IsA("GuiButton") and inst:GetAttribute("SomClique") ~= true then
			inst:SetAttribute("SomClique", true)
			inst.MouseButton1Click:Connect(function()
				if not SfxPlayer.tocar("ui_click") then
					Sons.tocar("Clique")
				end
			end)
		end
	end
	for _, d in ipairs(raiz:GetDescendants()) do
		em(d)
	end
	-- Textos criados depois (lista de pets, avisos) seguem a mesma política.
	raiz.DescendantAdded:Connect(em)
end

-- Pill GUIA: um único lugar decide a visibilidade (preferência, texto e prompt de ovo).
-- Em telas de toque o toast pode invadir a faixa do guia; nesse caso ele é ocultado temporariamente.
local guiaSuprimida = false
-- Em 667x375 (toque) o toast empurrado por banner + chips pode invadir a mochila; os chips cedem a vez.
local chipsSuprimido = false
local function atualizarGuiaVisivel()
	local guia = gui and gui:FindFirstChild("GuiaObjetivo")
	if not (guia and guia:IsA("TextLabel")) then
		return
	end
	local antes = guia.Visible
	guia.Visible = Preferencias.Guia and guia.Text ~= "" and not promptOvoAtivo and not guiaSuprimida
	if antes ~= guia.Visible and posicionarTopoHook then
		posicionarTopoHook()
	end
end

-- Retângulo do prompt [E] ativo em unidades da GUI (para desviar banner/toast).
local function retanguloPromptAtivo(escalaGui: number, alturaGui: number): HudLayout.Retangulo?
	local pg = jogador and jogador:FindFirstChild("PlayerGui")
	local bbg = pg and pg:FindFirstChild("AetherPrompt")
	if not (bbg and bbg:IsA("BillboardGui") and bbg.Enabled) then
		return nil
	end
	local adornee = bbg.Adornee
	local cam = workspace.CurrentCamera
	if not (adornee and adornee:IsA("BasePart") and cam) then
		return nil
	end
	local sp, visivel = cam:WorldToViewportPoint(adornee.Position + bbg.StudsOffsetWorldSpace)
	if not visivel or sp.Z <= 0 then
		return nil
	end
	local larguraPx = (bbg:GetAttribute("LarguraBalao") :: number?) or bbg.Size.X.Offset
	local alturaPx = (bbg:GetAttribute("AlturaBalao") :: number?) or bbg.Size.Y.Offset
	if larguraPx <= 0 then
		larguraPx = 150
	end
	if alturaPx <= 0 then
		alturaPx = 36
	end
	local inset = GuiService:GetGuiInset()
	local guiAbs = if gui then gui.AbsolutePosition else Vector2.zero
	-- O ponto projetado (Adornee + StudsOffsetWorldSpace) é o centro do balão;
	-- padding pequeno cobre contorno/brilho sem empurrar alertas para longe demais.
	local w = (larguraPx + 12) / escalaGui
	local h = (alturaPx + 12) / escalaGui
	local x = (sp.X - inset.X - guiAbs.X) / escalaGui - w / 2
	local y = (sp.Y - inset.Y - guiAbs.Y) / escalaGui - h / 2
	if y + h < 0 or y > alturaGui then
		return nil
	end
	return HudLayout.retangulo(x, y, w, h)
end

-- Pilha vertical única do topo usando o helper puro: BarraTopo -> Anuncio -> Guia -> Chips -> Alerta.
-- O banner desvia do prompt [E] ativo; guia/chips/alerta nunca colidem entre si.
local function posicionarPilhaTopo()
	if not (gui and gui.Parent) then
		return
	end
	local topoFrame = gui:FindFirstChild("BarraTopo")
	local anuncioFrame = gui:FindFirstChild("Anuncio")
	local guiaFrame = gui:FindFirstChild("GuiaObjetivo")
	local chipsFrame = gui:FindFirstChild("ChipsBuffs")
	if not (topoFrame and anuncioFrame and guiaFrame and chipsFrame) then
		return
	end
	local topoGui = topoFrame :: GuiObject
	local banner = anuncioFrame :: Frame
	local guiaLabel = guiaFrame :: TextLabel
	local chipsGui = chipsFrame :: GuiObject
	local escalaGui = 1
	local escalaObj = gui:FindFirstChild("EscalaGlobal")
	if escalaObj and escalaObj:IsA("UIScale") then
		escalaGui = math.max(0.1, escalaObj.Scale)
	end
	local larguraGui = math.max(320, gui.AbsoluteSize.X / escalaGui)
	local alturaGui = math.max(240, gui.AbsoluteSize.Y / escalaGui)
	-- Alturas em unidades da GUI, sem depender de AbsoluteSize (que pode estar defasado).
	local escalaTopo = 1
	local escalaTopoObj = topoGui:FindFirstChildOfClass("UIScale")
	if escalaTopoObj and escalaTopoObj:IsA("UIScale") then
		escalaTopo = escalaTopoObj.Scale
	end
	local topoFundo = topoGui.Position.Y.Offset + topoGui.Size.Y.Offset * escalaTopo
	local guiaEmBaixo = compactoAtual or UserInputService.TouchEnabled
	local larguraBanner = if banner.Visible then math.max(240, banner.AbsoluteSize.X / escalaGui) else 420
	local alturaBanner = if banner.Visible then math.max(42, banner.AbsoluteSize.Y / escalaGui) else 42
	local larguraChips = math.max(220, if chipsGui.Size.X.Offset > 0 then chipsGui.Size.X.Offset else 520)
	local alertaFrame = gui:FindFirstChild("AlertaPopup")
	local alertaVisivel = alertaFrame ~= nil and alertaFrame:IsA("Frame") and alertaFrame.Visible
	local larguraGuia = if guiaLabel.Size.X.Offset > 0 then guiaLabel.Size.X.Offset else 420
	-- Chips de buff só ocupam faixa quando existe algum buff ativo de verdade.
	local function chipsTemConteudo(): boolean
		for _, filho in ipairs(chipsGui:GetChildren()) do
			if filho:IsA("TextLabel") and filho.Visible and filho.Text ~= "" then
				return true
			end
		end
		return false
	end
	local chipsConteudo = chipsTemConteudo()
	-- Faixa da mochila em unidades de design: limite para o toast não invadir o rodapé.
	local mochila = gui:FindFirstChild("BarraMochilaHUD")
	local alturaMochila = 24
	local larguraMochila = 300
	if mochila and mochila:IsA("GuiObject") then
		alturaMochila = mochila.Size.Y.Offset
		larguraMochila = mochila.Size.X.Offset
	end
	local margemBaixo = if UserInputService.TouchEnabled then 104 else 92
	local mochilaY = alturaGui - margemBaixo - alturaMochila
	local function montarTopo(chipsVisivel: boolean): HudLayout.ResultadoTopo
		return HudLayout.distribuirTopo({
			topoFundo = topoFundo,
			larguraTela = larguraGui,
			prompt = retanguloPromptAtivo(escalaGui, alturaGui),
			banner = { visivel = banner.Visible, largura = larguraBanner, altura = alturaBanner },
			guia = {
				visivel = guiaLabel.Visible and not guiaEmBaixo,
				largura = larguraGuia,
				altura = 28,
			},
			guiaEmBaixo = guiaEmBaixo,
			chips = { visivel = chipsVisivel, largura = larguraChips, altura = 24 },
			alerta = { visivel = alertaVisivel, largura = 380, altura = 46 },
		})
	end
	local resultado = montarTopo(chipsConteudo)
	-- Telas de toque: se o toast encostar na mochila, os chips de buff cedem a faixa.
	chipsSuprimido = guiaEmBaixo
		and alertaVisivel
		and chipsConteudo
		and (resultado.alertaRect.y + resultado.alertaRect.h > mochilaY - 4)
	if chipsSuprimido then
		resultado = montarTopo(false)
	end
	chipsGui.Visible = chipsConteudo and not chipsSuprimido
	if banner.Visible and resultado.bannerY then
		banner.Position = UDim2.new(0.5, 0, 0, resultado.bannerY)
	end
	if not guiaEmBaixo and guiaLabel.Visible and resultado.guiaY then
		guiaLabel.AnchorPoint = Vector2.new(0.5, 0)
		guiaLabel.Position = UDim2.new(0.5, 0, 0, resultado.guiaY)
	end
	chipsGui.Position = UDim2.new(0.5, 0, 0, resultado.chipsY)
	if ultimoAlertaY == nil or math.abs(resultado.alertaY - (ultimoAlertaY :: number)) > 0.5 then
		ultimoAlertaY = resultado.alertaY
		AlertPopupController.definirY(resultado.alertaY)
	end

	-- Faixa inferior única: mochila -> guia (quando embaixo) -> aviso de extrator.
	local aviso = gui:FindFirstChild("AvisoExtrator")
	local rodape = HudLayout.distribuirRodape({
		alturaTela = alturaGui,
		larguraTela = larguraGui,
		margemBaixo = margemBaixo,
		mochila = { largura = larguraMochila, altura = alturaMochila },
		guia = {
			visivel = guiaLabel.Visible and guiaEmBaixo,
			emBaixo = guiaEmBaixo,
			largura = larguraGuia,
			altura = 28,
		},
		aviso = { visivel = aviso ~= nil, largura = 300, altura = 48 },
	})
	if guiaEmBaixo and guiaLabel.Visible then
		guiaLabel.AnchorPoint = Vector2.new(0.5, 1)
		guiaLabel.Position = UDim2.new(0.5, 0, 1, -rodape.guiaOffsetBaixo)
	end
	-- Telas de toque: se o toast (empurrado pelo banner) invadir a faixa do GUIA, oculta o guia.
	if guiaEmBaixo then
		local guiaRect = HudLayout.guiaAcimaDaMochila(rodape.mochilaRect, larguraGui, larguraGuia, 28)
		local invadiu = alertaVisivel and HudLayout.colide(resultado.alertaRect, guiaRect, 4)
		if invadiu and not guiaSuprimida then
			guiaSuprimida = true
			guiaLabel.Visible = false
		elseif not invadiu and guiaSuprimida then
			guiaSuprimida = false
			atualizarGuiaVisivel()
		end
	end
	if aviso and aviso:IsA("GuiObject") and rodape.avisoOffsetBaixo then
		-- O bloco reserva 48 de altura (26 do texto + 22 da seta); a âncora fica na base do texto.
		aviso.AnchorPoint = Vector2.new(0.5, 1)
		aviso.Position = UDim2.new(0.5, 0, 1, -(rodape.avisoOffsetBaixo + 22))
	end
end
posicionarTopoHook = posicionarPilhaTopo

-- ---------------------------------------------------------------------------
-- Estado compartilhado das janelas de Pets e Presentes.
-- ---------------------------------------------------------------------------

-- Último estado recebido: o cronômetro dos presentes lê daqui a cada segundo.
local estadoAtual: { [string]: any } = {}
-- Checkboxes de exclusão do menu de pets: chave do inventário -> marcado.
local selecionado: { [string]: boolean } = {}
-- Relógio local da sessão: estimativa quando o servidor não manda TempoSessao.
local inicioSessao = os.clock()

-- Cores por raridade: mesma paleta no selo, na borda e na esfera do card.
local CORES_RARIDADE: { [string]: Color3 } = {
	Comum = Color3.fromRGB(170, 178, 190),
	Incomum = Color3.fromRGB(110, 220, 140),
	Raro = Color3.fromRGB(90, 160, 255),
	Epico = Color3.fromRGB(190, 120, 255),
	Lendario = Color3.fromRGB(255, 205, 90),
	Mitico = Color3.fromRGB(255, 120, 200),
	Cosmico = Color3.fromRGB(255, 245, 210),
}

-- Estrelas por raridade: 5 estrelas reais (Comum..Lendário), nunca "*----".
local ESTRELAS_RARIDADE: { [string]: number } = {
	Comum = 1,
	Incomum = 2,
	Raro = 3,
	Epico = 4,
	Lendario = 5,
	Mitico = 5,
	Cosmico = 5,
}

-- Nomes exibidos com acento: as chaves do Economy continuam sem acento.
local NOME_RARIDADE: { [string]: string } = {
	Comum = "Comum",
	Incomum = "Incomum",
	Raro = "Raro",
	Epico = "Épico",
	Lendario = "Lendário",
	Mitico = "Mítico",
	Cosmico = "Cósmico",
	Etereo = "Etéreo",
}
local NOME_ESTAGIO: { [string]: string } = {
	Normal = "Normal",
	Dourado = "Dourado",
	Etereo = "Etéreo",
}

local function nomeRaridade(chave: string): string
	return NOME_RARIDADE[chave] or chave
end

local function nomeEstagio(chave: string): string
	return NOME_ESTAGIO[chave] or chave
end

local function corDaRaridade(raridade: string): Color3
	return CORES_RARIDADE[raridade] or CORES_RARIDADE.Comum
end

-- Cronômetro mm:ss: 90 s vira "01:30"; acima de uma hora o minuto cresce.
local function formatarTempo(segundos: number): string
	local total = math.max(0, math.floor(segundos))
	return string.format("%02d:%02d", math.floor(total / 60), total % 60)
end

-- Recompensa exata do presente: omite o recurso que vale zero.
local function textoRecompensa(info: { Tempo: number, Ouro: number, Gemas: number }): string
	local partes: { string } = {}
	if info.Gemas > 0 then
		partes[#partes + 1] = UiTheme.numero(info.Gemas) .. (if info.Gemas > 1 then " Gemas" else " Gema")
	end
	if info.Ouro > 0 then
		partes[#partes + 1] = UiTheme.numero(info.Ouro) .. " Ouro"
	end
	return "+" .. table.concat(partes, " + ")
end

-- Ícone do card: moeda, gema ou baú quando o prêmio é misto.
local function emojiRecompensa(info: { Tempo: number, Ouro: number, Gemas: number }): string
	if info.Gemas > 0 and info.Ouro > 0 then
		return "🎁"
	end
	if info.Gemas > 0 then
		return "💎"
	end
	return "💰"
end

-- Enquadramento do retrato: câmera própria, de frente para os olhos do pet.
-- Roda no frame seguinte ao Parent: modelo recém-inserido ainda mede (0,0,0)
-- e a câmera acabaria dentro da peça (é o que pinta o quadro de branco).
local function _enquadrarEsfera(quadro: ViewportFrame, alvo: Instance)
	local camera = quadro.CurrentCamera
	if not camera then
		return
	end
	task.defer(function()
		if not alvo.Parent then
			return
		end
		local centro: Vector3
		local tamanho: Vector3
		if alvo:IsA("Model") then
			local cf, size = alvo:GetBoundingBox()
			centro, tamanho = cf.Position, size
		elseif alvo:IsA("BasePart") then
			centro, tamanho = alvo.CFrame.Position, alvo.Size
		else
			return
		end
		-- Diagonal da peça: distância estável para corpos redondos.
		local m = tamanho.Magnitude
		if m <= 0 then
			return
		end
		-- Frente: os olhos ficam em z = -0,95 do Corpo, então a câmera vem daí.
		camera.FieldOfView = 30
		camera.CFrame = CFrame.lookAt(centro + Vector3.new(0, tamanho.Y * 0.2, -m * 1.35), centro)
	end)
end

-- F10: painel de detalhe dos pets cabe em qualquer altura do modal.
-- No desktop mantém o layout original; em telas baixas (667x375/844x390) compacta
-- o preview e os rótulos para Status/Dica/BtFusão nunca se sobreporem.
local LARGURA_DETALHE_PETS = 280
local function ajustarLayoutDetalhePet(detalhe: Frame)
	local abs = detalhe.AbsoluteSize
	if abs.X <= 0 or abs.Y <= 0 then
		return
	end
	-- Converte a altura física para unidades de design (a largura fixa é 280).
	local h = LARGURA_DETALHE_PETS * (abs.Y / abs.X)
	local vp = detalhe:FindFirstChild("Viewport")
	local nomeLbl = detalhe:FindFirstChild("Nome")
	local rarLbl = detalhe:FindFirstChild("Raridade")
	local multLbl = detalhe:FindFirstChild("Multiplicador")
	local statusLbl = detalhe:FindFirstChild("Status")
	local dicaLbl = detalhe:FindFirstChild("Dica")
	local btFusao = detalhe:FindFirstChild("BtFusao")
	local fallback = detalhe:FindFirstChild("Fallback")
	local temFallback = fallback ~= nil

	if h >= 286 then
		-- Layout completo: preview encolhe de forma proporcional para abrir espaço à Dica.
		local alturaVp = math.clamp(math.floor(h) - 186, 100, 132)
		local larguraVp = math.floor(alturaVp * 232 / 132)
		local xVp = math.floor((LARGURA_DETALHE_PETS - larguraVp) / 2)
		if vp and vp:IsA("ViewportFrame") then
			vp.Size = UDim2.fromOffset(larguraVp, alturaVp)
			vp.Position = UDim2.new(0, xVp, 0, 6)
			vp.Visible = not temFallback
		end
		if fallback and fallback:IsA("Frame") then
			fallback.Size = UDim2.fromOffset(larguraVp, alturaVp)
			fallback.Position = UDim2.new(0, xVp, 0, 6)
			fallback.Visible = true
		end
		local yRot = 6 + alturaVp + 2
		local function rotuloCompleto(lbl: Instance?, y: number, altura: number, texto: number)
			if lbl and lbl:IsA("TextLabel") then
				lbl.TextScaled = false
				lbl.TextSize = texto
				lbl.Size = UDim2.new(1, -24, 0, altura)
				lbl.Position = UDim2.new(0, 12, 0, y)
				local limite = lbl:FindFirstChildOfClass("UITextSizeConstraint")
				if limite then
					limite:Destroy()
				end
			end
		end
		rotuloCompleto(nomeLbl, yRot, 22, 18)
		rotuloCompleto(rarLbl, yRot + 23, 15, 13)
		rotuloCompleto(multLbl, yRot + 39, 16, 14)
		rotuloCompleto(statusLbl, yRot + 56, 15, 13)
		if dicaLbl and dicaLbl:IsA("TextLabel") then
			dicaLbl.Visible = true
			dicaLbl.Position = UDim2.new(0, 12, 1, -42)
			-- Dica com 18 (12,2 px físicos em 844x390) e 60 de altura para 3 linhas.
			dicaLbl.Size = UDim2.new(1, -24, 0, 60)
			dicaLbl.TextSize = 18
			dicaLbl.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
			dicaLbl.TextStrokeTransparency = 0.25
			dicaLbl:SetAttribute("Contorno", true)
		end
		if btFusao and btFusao:IsA("TextButton") then
			btFusao.Position = UDim2.new(0, 12, 1, -8)
			btFusao.Size = UDim2.new(1, -24, 0, 30)
		end
		return
	end

	-- Compacto: botão no rodapé, preview proporcional e rótulos logo abaixo.
	local topo = 6
	local rodape = 38
	local alturaConteudo = math.max(40, h - rodape - topo - 4)
	local nomeH, rarH, multH, statusH, vao, maxNome, maxRar, maxMult, maxStatus
	if alturaConteudo >= 205 then
		nomeH, rarH, multH, statusH, vao = 22, 15, 16, 15, 3
		maxNome, maxRar, maxMult, maxStatus = 18, 13, 14, 13
	elseif alturaConteudo >= 155 then
		nomeH, rarH, multH, statusH, vao = 19, 14, 15, 14, 2
		maxNome, maxRar, maxMult, maxStatus = 16, 13, 14, 13
	else
		nomeH, rarH, multH, statusH, vao = 16, 13, 14, 13, 1
		maxNome, maxRar, maxMult, maxStatus = 15, 12, 13, 12
	end
	local alturaRotulos = nomeH + rarH + multH + statusH + vao * 3
	local alturaVp = math.clamp(alturaConteudo - alturaRotulos - 4, 0, 132)
	local mostrarVp = alturaVp >= 44
	local larguraVp = if mostrarVp then math.floor(alturaVp * 232 / 132) else 0
	local xVp = math.floor((LARGURA_DETALHE_PETS - larguraVp) / 2)
	if vp and vp:IsA("ViewportFrame") then
		vp.Size = UDim2.fromOffset(larguraVp, alturaVp)
		vp.Position = UDim2.new(0, xVp, 0, topo)
		-- Em telas muito baixas o preview some; com fallback quem aparece é ele.
		vp.Visible = mostrarVp and not temFallback
	end
	if fallback and fallback:IsA("Frame") then
		fallback.Size = UDim2.fromOffset(larguraVp, alturaVp)
		fallback.Position = UDim2.new(0, xVp, 0, topo)
		fallback.Visible = mostrarVp
	end
	local y = topo + (if mostrarVp then alturaVp + 4 else math.max(0, (alturaConteudo - alturaRotulos) / 2))
	local function rotuloCompacto(lbl: Instance?, altura: number, maxTexto: number)
		if lbl and lbl:IsA("TextLabel") then
			lbl.Position = UDim2.new(0, 12, 0, y)
			lbl.Size = UDim2.new(1, -24, 0, altura)
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			ajustarTexto(lbl, 12, math.max(12, maxTexto))
			lbl.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
			lbl.TextStrokeTransparency = 0.25
			y += altura + vao
		end
	end
	rotuloCompacto(nomeLbl, nomeH, maxNome)
	rotuloCompacto(rarLbl, rarH, maxRar)
	rotuloCompacto(multLbl, multH, maxMult)
	rotuloCompacto(statusLbl, statusH, maxStatus)
	if dicaLbl and dicaLbl:IsA("TextLabel") then
		-- Dica longa fica oculta no compacto: o rodapé já traz as ações.
		dicaLbl.Visible = false
	end
	if btFusao and btFusao:IsA("TextButton") then
		btFusao.AnchorPoint = Vector2.new(0, 1)
		btFusao.Position = UDim2.new(0, 8, 1, -8)
		btFusao.Size = UDim2.new(1, -16, 0, 30)
	end
end

-- Prepara o clone do pet: remove enfeites que não renderizam no quadro e troca
-- Neon por plástico liso (Neon vira clarão branco dentro do ViewportFrame).
local function _prepararModeloPet(modelo: Model)
	for _, d in ipairs(modelo:GetDescendants()) do
		if d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then
			d:Destroy()
		elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Name ~= "Olho" then
			-- Olho neon é a única exceção: é o brilho do rosto.
			d.Material = Enum.Material.SmoothPlastic
		end
	end
end

-- Retrato do pet: esfera + dois olhos + piso escuro, montado dentro do quadro.
-- B1: UI de pets leve (sem ViewportFrame por card) + detalhe unico 3D rotativo.
local function estrelasRaridade(raridade: string): string
	local n = math.clamp(ESTRELAS_RARIDADE[raridade] or 1, 1, 5)
	return string.rep("★", n) .. string.rep("☆", 5 - n)
end

local function limparDetalhePet()
	if petDetalheConn then
		petDetalheConn:Disconnect()
		petDetalheConn = nil
	end
	if petDetalheModelo then
		petDetalheModelo:Destroy()
		petDetalheModelo = nil
	end
	local pJanela = gui and gui:FindFirstChild("JanelaPets")
	local detalhe = pJanela and pJanela:FindFirstChild("Detalhe")
	local fallback = detalhe and detalhe:FindFirstChild("Fallback")
	if fallback then
		fallback:Destroy()
	end
end

local function montarDetalhePet(chave: string?)
	local pJanela = gui and gui:FindFirstChild("JanelaPets")
	local detalhe = pJanela and pJanela:FindFirstChild("Detalhe")
	if not (detalhe and detalhe:IsA("Frame")) then
		petDetalheChave = chave
		return
	end
	local nomeLbl = detalhe:FindFirstChild("Nome")
	local rarLbl = detalhe:FindFirstChild("Raridade")
	local multLbl = detalhe:FindFirstChild("Multiplicador")
	local statusLbl = detalhe:FindFirstChild("Status")
	local vp = detalhe:FindFirstChild("Viewport")

	petDetalheChave = chave
	limparDetalhePet()

	if not chave or chave == "" then
		if vp and vp:IsA("ViewportFrame") then
			vp.Visible = true
		end
		if nomeLbl and nomeLbl:IsA("TextLabel") then
			nomeLbl.Text = "Selecione um pet"
			nomeLbl.TextColor3 = UiTheme.Texto
		end
		if rarLbl and rarLbl:IsA("TextLabel") then
			rarLbl.Text = "Detalhes aparecem aqui"
			rarLbl.TextColor3 = UiTheme.Dourado
		end
		if multLbl and multLbl:IsA("TextLabel") then
			multLbl.Text = ""
		end
		if statusLbl and statusLbl:IsA("TextLabel") then
			statusLbl.Text = ""
		end
		if vp and vp:IsA("ViewportFrame") then
			vp:ClearAllChildren()
		end
		-- Sem seleção o preview continua vazio, mas o layout compacto é reaplicado.
		ajustarLayoutDetalhePet(detalhe)
		return
	end

	local nomePet, estagio = Economy.SepararChave(chave)
	local def = Economy.Pet(nomePet)
	local raridade = if def then def.Raridade else "Comum"
	local cor = corDaRaridade(raridade)
	local mult = if def then Economy.MultiplicadorPet(def) * Economy.MultiplicadorEstagio(estagio) else 1
	local qtd = petQtdCache[chave] or 0
	local eq = petEqCache[chave] or 0
	local status = if eq > 0
		then string.format("Equipado %d/%d", math.min(eq, math.max(qtd, 1)), math.max(qtd, 1))
		elseif qtd > 0 then "No inventário · não equipado"
		else "Sem exemplares"

	if nomeLbl and nomeLbl:IsA("TextLabel") then
		nomeLbl.Text = UiTheme.nomePet(nomePet)
		nomeLbl.TextColor3 = cor
	end
	if rarLbl and rarLbl:IsA("TextLabel") then
		local sufixo = if estagio ~= "Normal" then ("  |  " .. nomeEstagio(estagio)) else ""
		rarLbl.Text = nomeRaridade(raridade) .. "  " .. estrelasRaridade(raridade) .. sufixo
		rarLbl.TextColor3 = cor
	end
	if multLbl and multLbl:IsA("TextLabel") then
		multLbl.Text = "Multiplicador: x" .. UiTheme.numero(mult)
		multLbl.TextColor3 = UiTheme.Dourado
	end
	if statusLbl and statusLbl:IsA("TextLabel") then
		statusLbl.Text = status
		statusLbl.TextColor3 = if eq > 0 then UiTheme.Verde else Color3.fromRGB(220, 200, 140)
	end

	if not (vp and vp:IsA("ViewportFrame")) then
		return
	end
	vp:ClearAllChildren()
	vp.Visible = true
	local world = Instance.new("WorldModel")
	world.Name = "World"
	world.Parent = vp
	local camera = Instance.new("Camera")
	camera.Parent = vp
	vp.CurrentCamera = camera

	local modelo = ModelFactory.petVisual(nomePet)
	if not modelo then
		-- Fallback de ícone: sem modelo 3D o detalhe mostra medalhão com a pata
		-- (ou a inicial do pet) em vez de um quadro vazio.
		vp.Visible = false
		local fallback = Instance.new("Frame")
		fallback.Name = "Fallback"
		fallback.Size = UDim2.fromOffset(232, 132)
		fallback.Position = UDim2.new(0.5, -116, 0, 6)
		fallback.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
		fallback.BorderSizePixel = 0
		fallback.ZIndex = 4
		fallback.Parent = detalhe
		local cantoFb = Instance.new("UICorner")
		cantoFb.CornerRadius = UDim.new(0, 10)
		cantoFb.Parent = fallback
		local bordaFb = Instance.new("UIStroke")
		bordaFb.Color = cor
		bordaFb.Thickness = 1.5
		bordaFb.Transparency = 0.25
		bordaFb.Parent = fallback
		local medalha = Instance.new("Frame")
		medalha.Name = "Medalha"
		medalha.AnchorPoint = Vector2.new(0.5, 0.5)
		medalha.Position = UDim2.new(0.5, 0, 0.5, -8)
		medalha.Size = UDim2.fromOffset(84, 84)
		medalha.BackgroundColor3 = cor:Lerp(Color3.fromRGB(16, 20, 32), 0.72)
		medalha.BorderSizePixel = 0
		medalha.ZIndex = 5
		medalha.Parent = fallback
		local cantoMed = Instance.new("UICorner")
		cantoMed.CornerRadius = UDim.new(1, 0)
		cantoMed.Parent = medalha
		local bordaMed = Instance.new("UIStroke")
		bordaMed.Color = cor
		bordaMed.Thickness = 2
		bordaMed.Transparency = 0.1
		bordaMed.Parent = medalha
		local urlPet = IconsConfig.url("BtnPets")
		if urlPet ~= "" then
			local img = Instance.new("ImageLabel")
			img.Name = "IconeFallback"
			img.Size = UDim2.fromOffset(56, 56)
			img.Position = UDim2.new(0.5, -28, 0.5, -28)
			img.BackgroundTransparency = 1
			img.Image = urlPet
			img.ScaleType = Enum.ScaleType.Fit
			img.ZIndex = 6
			img.Parent = medalha
		else
			local letra = Instance.new("TextLabel")
			letra.Name = "IconeFallback"
			letra.Size = UDim2.fromScale(1, 1)
			letra.BackgroundTransparency = 1
			letra.Text = string.upper(string.sub(nomePet, 1, 1))
			letra.TextColor3 = cor
			letra.Font = Enum.Font.GothamBlack
			letra.TextScaled = true
			letra.ZIndex = 6
			letra.Parent = medalha
			local limLetra = Instance.new("UITextSizeConstraint")
			limLetra.MinTextSize = 20
			limLetra.MaxTextSize = 38
			limLetra.Parent = letra
		end
		local aviso = Instance.new("TextLabel")
		aviso.Name = "AvisoFallback"
		aviso.AnchorPoint = Vector2.new(0.5, 1)
		aviso.Position = UDim2.new(0.5, 0, 1, -6)
		aviso.Size = UDim2.fromOffset(220, 18)
		aviso.BackgroundTransparency = 1
		aviso.Text = "Sem modelo 3D"
		aviso.TextColor3 = Color3.fromRGB(170, 180, 196)
		aviso.Font = UiTheme.Corpo
		aviso.TextSize = 12
		aviso.ZIndex = 6
		aviso.Parent = fallback
		-- Fallback também segue o layout compacto (mesmo retângulo do preview).
		ajustarLayoutDetalhePet(detalhe)
		return
	end
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
	end
	modelo.Parent = world
	petDetalheModelo = modelo
	local cf, size = modelo:GetBoundingBox()
	local centro = cf.Position
	local raio = math.max(size.X, size.Y, size.Z, 1)
	local dist = raio * 1.9
	petDetalheAngulo = 0
	local function aplicarCamera()
		local ang = petDetalheAngulo
		local offset = Vector3.new(math.cos(ang) * dist, raio * 0.25, math.sin(ang) * dist)
		camera.CFrame = CFrame.lookAt(centro + offset, centro)
	end
	aplicarCamera()
	petDetalheConn = RunService.RenderStepped:Connect(function(dt)
		if not (vp.Parent and modelo.Parent) then
			return
		end
		-- Não gasta CPU quando a janela de pets está fechada.
		local pJanelaAtual = gui and gui:FindFirstChild("JanelaPets")
		if not (pJanelaAtual and pJanelaAtual:IsA("Frame") and pJanelaAtual.Visible) then
			return
		end
		petDetalheAngulo += (dt or 0) * 0.8
		aplicarCamera()
	end)
	-- O Viewport acabou de ficar visível: reaplica o layout vigente (compacto ou não).
	ajustarLayoutDetalhePet(detalhe)
end

local atualizarCartaoPet: (Frame, string, number, number, boolean) -> ()

-- Cria o cartao leve de pet (sem ViewportFrame por item).
local function criarCartaoPet(pai: Instance, chave: string): Frame
	local cartao = Instance.new("Frame")
	cartao.Name = "Pet_" .. chave
	cartao.Size = UDim2.new(0, 188, 0, 108)
	cartao.BackgroundColor3 = Color3.fromRGB(30, 36, 50)
	cartao.BorderSizePixel = 0
	cartao.ZIndex = 2
	cartao.Parent = pai
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 10)
	canto.Parent = cartao
	local borda = Instance.new("UIStroke")
	borda.Color = CORES_RARIDADE.Comum
	borda.Thickness = 1.5
	borda.Parent = cartao

	-- Ícone colorido por raridade: leitura imediata sem ViewportFrame por card.
	local icone = Instance.new("Frame")
	icone.Name = "Icone"
	icone.Size = UDim2.fromOffset(44, 44)
	icone.Position = UDim2.fromOffset(8, 8)
	icone.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
	icone.BorderSizePixel = 0
	icone.ZIndex = 3
	icone.Parent = cartao
	local cantoIcone = Instance.new("UICorner")
	cantoIcone.CornerRadius = UDim.new(0, 10)
	cantoIcone.Parent = icone
	local bordaIcone = Instance.new("UIStroke")
	bordaIcone.Color = CORES_RARIDADE.Comum
	bordaIcone.Thickness = 1.5
	bordaIcone.Parent = icone
	local inicial = Instance.new("TextLabel")
	inicial.Name = "Inicial"
	inicial.Size = UDim2.fromScale(1, 1)
	inicial.BackgroundTransparency = 1
	inicial.Text = "?"
	inicial.TextColor3 = Color3.new(1, 1, 1)
	inicial.Font = Enum.Font.GothamBlack
	inicial.TextScaled = true
	inicial.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
	inicial.TextStrokeTransparency = 0.35
	inicial.ZIndex = 4
	inicial.Parent = icone
	local limInicial = Instance.new("UITextSizeConstraint")
	limInicial.MinTextSize = 12
	limInicial.MaxTextSize = 22
	limInicial.Parent = inicial

	local nomePet = Instance.new("TextLabel")
	nomePet.Name = "Nome"
	nomePet.Size = UDim2.new(1, -62, 0, 22)
	nomePet.Position = UDim2.new(0, 56, 0, 5)
	nomePet.BackgroundTransparency = 1
	nomePet.Text = ""
	nomePet.TextColor3 = UiTheme.Texto
	nomePet.Font = Enum.Font.GothamBold
	nomePet.TextXAlignment = Enum.TextXAlignment.Left
	nomePet.TextTruncate = Enum.TextTruncate.None
	nomePet.ZIndex = 3
	nomePet.Parent = cartao
	nomePet.TextScaled = false
	nomePet.TextWrapped = false
	nomePet.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	nomePet.TextStrokeTransparency = 0.2

	local selo = Instance.new("TextLabel")
	selo.Name = "Raridade"
	selo.Size = UDim2.new(1, -62, 0, 18)
	selo.Position = UDim2.new(0, 56, 0, 26)
	selo.BackgroundTransparency = 1
	selo.Text = ""
	selo.TextColor3 = UiTheme.Dourado
	selo.Font = Enum.Font.GothamBold
	selo.TextXAlignment = Enum.TextXAlignment.Left
	selo.TextTruncate = Enum.TextTruncate.AtEnd
	selo.ZIndex = 3
	selo:SetAttribute("SemIconeTexto", true)
	selo.Parent = cartao
	selo.TextScaled = false
	selo.TextWrapped = false

	local multLabel = Instance.new("TextLabel")
	multLabel.Name = "Multiplicador"
	multLabel.Size = UDim2.new(1, -66, 0, 18)
	multLabel.Position = UDim2.new(0, 58, 0, 44)
	multLabel.BackgroundTransparency = 1
	multLabel.Text = ""
	multLabel.TextColor3 = UiTheme.Dourado
	multLabel.Font = Enum.Font.GothamBold
	multLabel.TextXAlignment = Enum.TextXAlignment.Left
	multLabel.ZIndex = 3
	multLabel.Parent = cartao
	multLabel.TextScaled = false
	multLabel.TextWrapped = false

	local qtdLabel = Instance.new("TextLabel")
	qtdLabel.Name = "Quantidade"
	qtdLabel.Size = UDim2.new(1, -50, 0, 18)
	qtdLabel.Position = UDim2.new(0, 8, 0, 80)
	qtdLabel.BackgroundTransparency = 1
	qtdLabel.Text = ""
	qtdLabel.TextColor3 = Color3.fromRGB(170, 180, 196)
	qtdLabel.Font = UiTheme.Corpo
	qtdLabel.TextXAlignment = Enum.TextXAlignment.Left
	qtdLabel.TextTruncate = Enum.TextTruncate.AtEnd
	qtdLabel.ZIndex = 3
	qtdLabel.Parent = cartao
	qtdLabel.TextScaled = false
	qtdLabel.TextWrapped = false

	-- Check de seleção para exclusão em lote: 28x28, claro e legível.
	local marca = Instance.new("TextButton")
	marca.Name = "Marca"
	marca.Size = UDim2.fromOffset(28, 28)
	marca.Position = UDim2.new(1, -36, 1, -34)
	marca.BackgroundColor3 = Color3.fromRGB(52, 62, 84)
	marca.Text = ""
	marca.TextColor3 = Color3.new(1, 1, 1)
	marca.Font = Enum.Font.GothamBold
	marca.TextSize = 17
	marca.AutoButtonColor = false
	marca.ZIndex = 5
	marca.Parent = cartao
	local cantoMarca = Instance.new("UICorner")
	cantoMarca.CornerRadius = UDim.new(0, 7)
	cantoMarca.Parent = marca
	local bordaMarca = Instance.new("UIStroke")
	bordaMarca.Color = Color3.fromRGB(150, 164, 190)
	bordaMarca.Thickness = 1.5
	bordaMarca.Parent = marca

	local clique = Instance.new("TextButton")
	clique.Name = "Clique"
	clique.Size = UDim2.new(1, -40, 1, 0)
	clique.Position = UDim2.new(0, 0, 0, 0)
	clique.BackgroundTransparency = 1
	clique.Text = ""
	clique.AutoButtonColor = false
	clique.ZIndex = 4
	clique.Parent = cartao

	clique.Activated:Connect(function()
		montarDetalhePet(chave)
		evento:FireServer("Pet", { Acao = "Equipar", Nome = chave })
	end)
	marca.Activated:Connect(function()
		selecionado[chave] = not selecionado[chave]
		atualizarCartaoPet(cartao, chave, petQtdCache[chave] or 0, petEqCache[chave] or 0, selecionado[chave] == true)
		montarDetalhePet(chave)
	end)

	return cartao
end

-- Miniatura 3D real no card (fallback: inicial quando o modelo não existe).
local function montarMiniaturaCartaoPet(cartao: Frame, nomePet: string, cor: Color3)
	local icone = cartao:FindFirstChild("Icone")
	if not (icone and icone:IsA("Frame")) then
		return
	end
	if icone:FindFirstChild("Modelo") then
		return
	end
	local modelo = ModelFactory.petVisual(nomePet)
	if not modelo then
		return
	end
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
	end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Modelo"
	vp.Size = UDim2.fromScale(1, 1)
	vp.BackgroundTransparency = 1
	vp.ZIndex = 5
	vp.Parent = icone
	local world = Instance.new("WorldModel")
	world.Parent = vp
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = vp
	vp.CurrentCamera = camera
	modelo.Parent = world
	local cf, size = modelo:GetBoundingBox()
	local maior = math.max(size.X, size.Y, size.Z)
	if maior < 0.05 then
		vp:Destroy()
		return
	end
	local centro = cf.Position
	local dist = maior * 1.9
	camera.CFrame = CFrame.lookAt(centro + Vector3.new(dist * 0.35, size.Y * 0.22, -dist), centro)
	local inicial = icone:FindFirstChild("Inicial")
	if inicial then
		inicial:Destroy()
	end
	local bordaIcone = icone:FindFirstChildOfClass("UIStroke")
	if bordaIcone then
		bordaIcone.Color = cor
	end
end

-- Atualiza um cartao leve existente sem recriar.
atualizarCartaoPet = function(cartao: Frame, chave: string, qtd: number, equipadas: number, marcado: boolean)
	local nome, estagio = Economy.SepararChave(chave)
	local def = Economy.Pet(nome)
	local raridade = if def then def.Raridade else "Comum"
	local cor = corDaRaridade(raridade)
	local mult = if def then Economy.MultiplicadorPet(def) * Economy.MultiplicadorEstagio(estagio) else 1
	local completo = qtd > 0 and equipadas >= qtd

	local borda = cartao:FindFirstChildOfClass("UIStroke")
	if borda then
		borda.Color = if completo then UiTheme.Verde else cor
		borda.Thickness = if completo then 2 else 1.5
	end
	local icone = cartao:FindFirstChild("Icone")
	if icone and icone:IsA("Frame") then
		icone.BackgroundColor3 = cor:Lerp(Color3.fromRGB(18, 22, 34), 0.74)
		local bordaIcone = icone:FindFirstChildOfClass("UIStroke")
		if bordaIcone then
			bordaIcone.Color = if completo then UiTheme.Verde else cor
		end
	end
	local iconeFrame = cartao:FindFirstChild("Icone")
	if qtd > 0 and iconeFrame and iconeFrame:IsA("Frame") then
		montarMiniaturaCartaoPet(cartao, nome, cor)
	end
	local inicial = iconeFrame and iconeFrame:FindFirstChild("Inicial")
	if inicial and inicial:IsA("TextLabel") then
		inicial.Text = string.upper(string.sub(nome, 1, 1))
		inicial.TextColor3 = cor:Lerp(Color3.new(1, 1, 1), 0.25)
	end
	local nomePet = cartao:FindFirstChild("Nome")
	if nomePet and nomePet:IsA("TextLabel") then
		nomePet.Text = UiTheme.nomePet(nome)
		ajustarLinhaUnica(nomePet, nomePet.Text, Enum.Font.GothamBold, 122, 13, 7)
	end
	local selo = cartao:FindFirstChild("Raridade")
	if selo and selo:IsA("TextLabel") then
		selo.Text = nomeRaridade(raridade) .. "  " .. estrelasRaridade(raridade)
		ajustarLinhaUnica(selo, selo.Text, Enum.Font.GothamBold, 122, 12, 7)
		selo.TextColor3 = cor
	end
	local multLabel = cartao:FindFirstChild("Multiplicador")
	if multLabel and multLabel:IsA("TextLabel") then
		local estagioTxt = if estagio ~= "Normal" then (" · " .. nomeEstagio(estagio)) else ""
		multLabel.Text = "x" .. UiTheme.numero(mult) .. estagioTxt
		ajustarLinhaUnica(multLabel, multLabel.Text, Enum.Font.GothamBold, 118, 14, 7)
		multLabel.TextColor3 = UiTheme.Dourado
	end
	local qtdLabel = cartao:FindFirstChild("Quantidade")
	if qtdLabel and qtdLabel:IsA("TextLabel") then
		qtdLabel.Text = if qtd > 1
			then ("Qtd: " .. qtd .. "  Eq: " .. equipadas)
			else (if completo then "Equipado" else "No inventário")
		ajustarLinhaUnica(qtdLabel, qtdLabel.Text, UiTheme.Corpo, 134, 12, 7)
	end
	local marca = cartao:FindFirstChild("Marca")
	if marca and marca:IsA("TextButton") then
		marca.Text = if marcado then "✓" else ""
		marca.TextColor3 = Color3.new(1, 1, 1)
		marca.BackgroundColor3 = if marcado then Color3.fromRGB(46, 164, 96) else Color3.fromRGB(52, 62, 84)
		local bordaMarca = marca:FindFirstChildOfClass("UIStroke")
		if bordaMarca then
			bordaMarca.Color = if marcado then Color3.fromRGB(150, 246, 184) else Color3.fromRGB(150, 164, 190)
		end
	end
end

local function atualizarBadgePresentes()
	local atalhos = gui and gui:FindFirstChild("Botoes")
	local bt = atalhos and atalhos:FindFirstChild("BtPresentes")
	if not (bt and bt:IsA("GuiButton")) then
		return
	end
	local tempo: number = estadoAtual.TempoSessao
	if type(tempo) ~= "number" then
		tempo = os.clock() - inicioSessao
	end
	local coletados: { [number]: boolean } = estadoAtual.GiftsColetados or {}
	local prontos = 0
	for i, info in ipairs(Config.Presentes) do
		if tempo >= info.Tempo and not coletados[i] then
			prontos += 1
		end
	end
	local regra = HudLayout.regraBadge("presentes", { prontos = prontos })
	if not regra.visivel then
		if badgePresentes then
			badgePresentes.Visible = false
			UiTheme.pulsar(badgePresentes, false, 1.14)
		end
		return
	end
	local selo: TextLabel
	if badgePresentes then
		selo = badgePresentes
	else
		local novo = Instance.new("TextLabel")
		novo.Name = "BadgePresentes"
		novo.AnchorPoint = Vector2.new(0.5, 1)
		novo.Position = UDim2.new(0.5, 0, 0, -2)
		novo.Size = UDim2.fromOffset(88, 18)
		novo.BackgroundColor3 = Color3.fromRGB(220, 56, 72)
		novo.Text = "RESGATAR!"
		novo.Font = Enum.Font.GothamBlack
		novo.TextSize = 12
		novo.TextColor3 = Color3.new(1, 1, 1)
		novo.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
		novo.TextStrokeTransparency = 0.15
		novo.ZIndex = 20
		novo.Parent = bt
		local canto = Instance.new("UICorner")
		canto.CornerRadius = UDim.new(1, 0)
		canto.Parent = novo
		local borda = Instance.new("UIStroke")
		borda.Color = Color3.fromRGB(15, 15, 20)
		borda.Thickness = 2
		borda.Parent = novo
		badgePresentes = novo
		selo = novo
	end
	selo.Visible = true
	selo.Text = regra.texto or "RESGATAR!"
	UiTheme.pulsar(selo, regra.pulsar, 1.14)
end

-- Redesenha os rótulos dos presentes; só age com a janela aberta.
local function atualizarPresentes()
	local janelaPresentes = gui and gui:FindFirstChild("JanelaPresentes")
	local lista = janelaPresentes and janelaPresentes:FindFirstChild("Lista")
	if not (janelaPresentes and janelaPresentes:IsA("Frame") and janelaPresentes.Visible and lista) then
		return
	end
	-- Tempo de sessão: o servidor manda quando puder; senão o relógio local estima.
	local tempo: number = estadoAtual.TempoSessao
	if type(tempo) ~= "number" then
		tempo = os.clock() - inicioSessao
	end
	local coletados: { [number]: boolean } = estadoAtual.GiftsColetados or {}
	for i, info in ipairs(Config.Presentes) do
		local cartao = lista:FindFirstChild("Presente" .. i)
		if cartao and cartao:IsA("Frame") then
			local coletado = coletados[i] == true
			local restante = math.max(0, info.Tempo - tempo)
			-- Uma única derivação de estado: cronômetro e botão nunca divergem.
			local pronto = restante <= 0 and not coletado
			local cronometro = cartao:FindFirstChild("Cronometro")
			local libera = cartao:FindFirstChild("Libera")
			local resgatar = cartao:FindFirstChild("Resgatar")
			local barraFundo = cartao:FindFirstChild("BarraFundo")
			local barra = barraFundo and barraFundo:FindFirstChild("Barra")

			-- Borda e fundo do card mudam por estado (PRONTO vibra em verde).
			local borda = cartao:FindFirstChildOfClass("UIStroke")
			if borda then
				if pronto then
					borda.Color = Color3.fromRGB(110, 240, 160)
					borda.Thickness = 2.4
					borda.Transparency = 0
				elseif coletado then
					borda.Color = Color3.fromRGB(66, 118, 96)
					borda.Thickness = 1.4
					borda.Transparency = 0.25
				else
					borda.Color = UiTheme.Dourado
					borda.Thickness = 1.5
					borda.Transparency = 0.35
				end
			end
			cartao.BackgroundColor3 = if pronto
				then Color3.fromRGB(32, 62, 52)
				elseif coletado then Color3.fromRGB(24, 30, 44)
				else Color3.fromRGB(32, 38, 52)
			if barraFundo and barraFundo:IsA("Frame") then
				barraFundo.BackgroundColor3 = if pronto or coletado
					then Color3.fromRGB(30, 78, 58)
					else Color3.fromRGB(48, 56, 80)
			end
			if barra and barra:IsA("Frame") then
				local progresso = if info.Tempo > 0 then math.clamp(tempo / info.Tempo, 0, 1) else 1
				barra.Size = UDim2.fromScale(progresso, 1)
				barra.BackgroundColor3 = if pronto
					then Color3.fromRGB(130, 250, 176)
					elseif coletado then Color3.fromRGB(92, 160, 126)
					else UiTheme.Ciano
			end

			if cronometro and cronometro:IsA("TextLabel") then
				local texto = if coletado then "RESGATADO" elseif pronto then "PRONTO!" else formatarTempo(restante)
				cronometro.Text = texto
				cronometro.TextColor3 = if pronto
					then Color3.fromRGB(150, 255, 190)
					elseif coletado then Color3.fromRGB(150, 196, 172)
					else UiTheme.Dourado
			end
			if libera and libera:IsA("TextLabel") then
				libera.Visible = not (coletado or pronto)
			end
			if resgatar and resgatar:IsA("TextButton") then
				resgatar.Visible = true
				if pronto then
					resgatar.Text = "RESGATAR!"
					UiTheme.estadoBotao(resgatar, "normal", UiTheme.sucesso)
				elseif coletado then
					resgatar.Text = "RESGATADO"
					UiTheme.estadoBotao(resgatar, "normal", Color3.fromRGB(46, 108, 82))
					resgatar.Active = false
					resgatar.Interactable = false
					resgatar:SetAttribute("Desabilitado", true)
					resgatar.TextColor3 = Color3.fromRGB(176, 232, 202)
				else
					resgatar.Text = "AGUARDANDO"
					UiTheme.estadoBotao(resgatar, "disabled")
				end
			end
		end
	end
	-- Estado vazio: todos os presentes do dia já foram coletados.
	local lblTudo = janelaPresentes:FindFirstChild("TudoResgatado")
	if lblTudo and lblTudo:IsA("TextLabel") then
		local todosColetados = #Config.Presentes > 0
		for i = 1, #Config.Presentes do
			if coletados[i] ~= true then
				todosColetados = false
				break
			end
		end
		lblTudo.Visible = todosColetados
	end
end

-- Constrói o card de um presente: recompensa, barra de tempo, cronômetro e resgate.
local function criarCartaoPresente(pai: Instance, indice: number, info: { Tempo: number, Ouro: number, Gemas: number })
	local cartao = Instance.new("Frame")
	cartao.Name = "Presente" .. indice
	-- 112 px: recompensa, tempo, barra de progresso e botão sem colisão.
	cartao.Size = UDim2.new(0, 300, 0, 112)
	cartao.BackgroundColor3 = Color3.fromRGB(32, 38, 52)
	cartao.BorderSizePixel = 0
	cartao.LayoutOrder = indice
	cartao.ZIndex = 2
	cartao.Parent = pai
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 10)
	canto.Parent = cartao
	local borda = Instance.new("UIStroke")
	borda.Color = UiTheme.Dourado
	borda.Thickness = 1.5
	borda.Transparency = 0.35
	borda.Parent = cartao

	local icone = Instance.new("TextLabel")
	icone.Name = "Icone"
	icone.Size = UDim2.new(0, 42, 0, 42)
	icone.Position = UDim2.new(0, 10, 0, 8)
	icone.BackgroundTransparency = 1
	icone.Text = emojiRecompensa(info)
	icone.TextColor3 = UiTheme.Dourado
	icone.Font = UiTheme.Corpo
	icone.ZIndex = 4
	icone.Parent = cartao
	ajustarTexto(icone, 18, 26)

	local recompensa = Instance.new("TextLabel")
	recompensa.Name = "Recompensa"
	recompensa.Size = UDim2.new(1, -72, 0, 22)
	recompensa.Position = UDim2.new(0, 60, 0, 5)
	recompensa.BackgroundTransparency = 1
	recompensa.Text = textoRecompensa(info)
	recompensa.TextColor3 = Color3.fromRGB(244, 248, 255)
	recompensa.Font = UiTheme.CorpoBlack
	recompensa.TextXAlignment = Enum.TextXAlignment.Left
	recompensa.ZIndex = 4
	recompensa.Parent = cartao
	ajustarTexto(recompensa, 12, 16)

	-- Tempo: rótulo e cronômetro na mesma faixa, ambos >= 12 px.
	local libera = Instance.new("TextLabel")
	libera.Name = "Libera"
	libera.Size = UDim2.new(0, 64, 0, 18)
	libera.Position = UDim2.new(0, 60, 0, 29)
	libera.BackgroundTransparency = 1
	libera.Text = "Libera em"
	libera.TextColor3 = Color3.fromRGB(196, 206, 224)
	libera.Font = UiTheme.Corpo
	libera.TextXAlignment = Enum.TextXAlignment.Left
	libera.ZIndex = 4
	libera.Parent = cartao
	ajustarTexto(libera, 12, 13)

	local cronometro = Instance.new("TextLabel")
	cronometro.Name = "Cronometro"
	cronometro.Size = UDim2.new(1, -134, 0, 18)
	cronometro.Position = UDim2.new(0, 124, 0, 29)
	cronometro.BackgroundTransparency = 1
	-- Vazio até a primeira atualização: quem escreve é a função de estado única.
	cronometro.Text = ""
	cronometro.TextColor3 = UiTheme.Dourado
	cronometro.Font = UiTheme.CorpoBold
	cronometro.TextXAlignment = Enum.TextXAlignment.Left
	cronometro.ZIndex = 4
	cronometro.Parent = cartao
	ajustarTexto(cronometro, 12, 15)

	-- Barra de progresso do tempo de sessão.
	local barraFundo = Instance.new("Frame")
	barraFundo.Name = "BarraFundo"
	barraFundo.Size = UDim2.new(1, -20, 0, 8)
	barraFundo.Position = UDim2.new(0, 10, 0, 50)
	barraFundo.BackgroundColor3 = Color3.fromRGB(48, 56, 80)
	barraFundo.BorderSizePixel = 0
	barraFundo.ClipsDescendants = true
	barraFundo.ZIndex = 4
	barraFundo.Parent = cartao
	local cantoBarra = Instance.new("UICorner")
	cantoBarra.CornerRadius = UDim.new(1, 0)
	cantoBarra.Parent = barraFundo
	local barra = Instance.new("Frame")
	barra.Name = "Barra"
	barra.Size = UDim2.fromScale(0, 1)
	barra.BackgroundColor3 = UiTheme.Ciano
	barra.BorderSizePixel = 0
	barra.ZIndex = 5
	barra.Parent = barraFundo
	local cantoFill = Instance.new("UICorner")
	cantoFill.CornerRadius = UDim.new(1, 0)
	cantoFill.Parent = barra

	local resgatar = UiTheme.botao({
		pai = cartao,
		nome = "Resgatar",
		texto = "",
		posicao = UDim2.new(0, 10, 0, 68),
		tamanho = UDim2.new(1, -20, 0, 36),
		cor = UiTheme.sucesso,
		raio = 9,
		fonte = UiTheme.CorpoBlack,
		tamanhoTexto = 16,
		minTexto = 12,
		clique = function()
			evento:FireServer("Presente", indice)
		end,
	})
	resgatar.ZIndex = 6
	local fundoResgatar = resgatar:FindFirstChild("Fundo")
	if fundoResgatar and fundoResgatar:IsA("GuiObject") then
		fundoResgatar.ZIndex = 5
	end

	return cartao
end

-- Baú VIP: quadro local acima da estação, com contagem própria de 1 Hz.
local function atualizarBauVip()
	local estacoes = WorldRefs.estacoes()
	local bau: Instance? = estacoes and estacoes:FindFirstChild("BauVIP")
	if not bau then
		bau = workspace:FindFirstChild("BauVIP", true)
	end
	if not (bau and bau:IsA("BasePart")) then
		return
	end
	local quadro: BillboardGui
	local existente = bau:FindFirstChild("StatusVIP")
	if existente and existente:IsA("BillboardGui") then
		quadro = existente
	else
		-- Anti-duplicata: limpa resíduos pelo nome antes de criar o único quadro.
		for _, filho in ipairs(bau:GetChildren()) do
			if filho.Name == "StatusVIP" then
				filho:Destroy()
			end
		end
		quadro = Instance.new("BillboardGui")
		quadro.Name = "StatusVIP"
		quadro.Adornee = bau
		quadro.Size = UDim2.fromOffset(150, 36)
		quadro.StudsOffset = Vector3.new(0, 5.2, 0)
		quadro.MaxDistance = 80
		-- Sempre visível sobre a peça, mas nunca atravessa paredes do mapa.
		quadro.AlwaysOnTop = false
		quadro.LightInfluence = 0
		local textoInicial = Instance.new("TextLabel")
		textoInicial.Name = "Texto"
		textoInicial.Size = UDim2.fromScale(1, 1)
		textoInicial.BackgroundTransparency = 1
		textoInicial.Text = ""
		textoInicial.TextColor3 = UiTheme.Dourado
		textoInicial.Font = Enum.Font.GothamBold
		textoInicial.TextScaled = true
		textoInicial.TextStrokeTransparency = 0.2
		local limite = Instance.new("UITextSizeConstraint")
		limite.MinTextSize = 14
		limite.MaxTextSize = 24
		limite.Parent = textoInicial
		textoInicial.Parent = quadro
		quadro.Parent = bau
	end
	local texto = quadro:FindFirstChild("Texto")
	if not (texto and texto:IsA("TextLabel")) then
		return
	end
	local prontoEm = estadoAtual.VipProntoEm
	local agora = os.time()
	if type(prontoEm) == "number" and prontoEm <= agora then
		texto.Text = "PRONTO +" .. Config.VIP.GEMAS
		texto.TextColor3 = UiTheme.Verde
	elseif type(prontoEm) == "number" then
		-- Contagem HH:MM:SS; o estado chega sem VipProntoEm ate o servidor enviar.
		local restante = math.max(0, math.floor(prontoEm - agora))
		texto.Text = string.format(
			"%02d:%02d:%02d",
			math.floor(restante / 3600),
			math.floor((restante % 3600) / 60),
			restante % 60
		)
		texto.TextColor3 = UiTheme.Dourado
	else
		texto.Text = "--:--:--"
		texto.TextColor3 = UiTheme.Dourado
	end
end

-- Placa do altar: espelha requisitos/recompensa do Rebirth em TODOS os altares.
-- O WorldBuilder cria uma PlacaRebirth por zona (Z1/Z2/Z3): varre o mapa inteiro.
local function atualizarPlacaRebirth(d: any)
	if type(d.Rebirths) ~= "number" then
		return
	end
	local reqRebirth = Economy.RequisitosRebirth(d.Rebirths)
	local novo = Economy.RecompensasRebirth(d.Rebirths).Mult
	local atual = 1 + d.Rebirths * Config.Rebirth.BonusPorRebirth
	-- Mesma regra da janela Rebirth: decimal com vírgula, milhar pelo numero().
	local multAtual = (string.format("%.2f", atual):gsub("%.", ","))
	local multNovo = (string.format("%.2f", novo):gsub("%.", ","))
	local liberado = d.Nivel >= reqRebirth.Nivel and d.Ouro >= reqRebirth.Ouro
	local cor = if liberado then UiTheme.Verde else Color3.fromRGB(255, 120, 120)
	local subtitulo = string.format(
		"Nível %d / %d · %s ouro\nx%s >> x%s",
		d.Nivel,
		reqRebirth.Nivel,
		UiTheme.numero(reqRebirth.Ouro),
		multAtual,
		multNovo
	)
	-- Sem placas no mapa (boot antecipado): sai em silêncio.
	for _, inst in ipairs(workspace:GetDescendants()) do
		if inst:IsA("BillboardGui") and inst.Name == "PlacaRebirth" then
			local titulo = inst:FindFirstChild("Titulo")
			if titulo and titulo:IsA("TextLabel") then
				titulo.Text = "ALTAR DE REBIRTH"
				titulo.TextColor3 = cor
			end
			local sub = inst:FindFirstChild("Subtitulo")
			if sub and sub:IsA("TextLabel") then
				sub.Text = subtitulo
				sub.TextColor3 = cor
			end
		end
	end
end

-- Cores dos estágios de fusão: mesmo tom no slot, na borda e no resultado.
local CORES_ESTAGIO: { [string]: Color3 } = {
	Normal = Color3.fromRGB(170, 178, 190),
	Dourado = Color3.fromRGB(255, 205, 90),
	Etereo = Color3.fromRGB(120, 220, 255),
}

-- Slot único da receita: quadrado escuro com o diamante na cor do estágio.
local COR_FUSAO = Color3.fromRGB(232, 124, 50)
local function slotFusao(pai: Instance, x: number, y: number, estagio: string, tamanho: number?): TextLabel
	local tam = tamanho or 26
	local cor = CORES_ESTAGIO[estagio] or CORES_ESTAGIO.Normal
	local slot = Instance.new("TextLabel")
	slot.Name = "Slot" .. estagio .. x
	slot.Size = UDim2.fromOffset(tam, tam)
	slot.Position = UDim2.fromOffset(x, y)
	slot.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
	slot.Text = "◆"
	slot.TextColor3 = cor
	slot.Font = Enum.Font.GothamBold
	slot.TextScaled = true
	slot.ZIndex = 13
	slot.Parent = pai
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 6)
	canto.Parent = slot
	local borda = Instance.new("UIStroke")
	borda.Color = cor
	borda.Thickness = 1.8
	borda.Transparency = 0.1
	borda.Parent = slot
	return slot
end

-- Linha da receita: 3 slots de entrada -> seta -> resultado, com multiplicadores.
local function linhaReceita(pai: Instance, y: number, de: string, para: string, multDe: number, multPara: number)
	local tamSlot = 26
	local xSlots = 12
	for s = 1, Config.Fusao.Necessario do
		slotFusao(pai, xSlots + (s - 1) * (tamSlot + 4), y + 2, de, tamSlot)
	end
	local xSeta = xSlots + Config.Fusao.Necessario * (tamSlot + 4) + 1
	local seta = Instance.new("TextLabel")
	seta.Name = "Seta"
	seta.Size = UDim2.fromOffset(24, 28)
	seta.Position = UDim2.fromOffset(xSeta, y + 1)
	seta.BackgroundTransparency = 1
	seta.Text = "→"
	seta.TextColor3 = Color3.fromRGB(235, 240, 250)
	seta.Font = Enum.Font.GothamBold
	seta.TextSize = 20
	seta.TextXAlignment = Enum.TextXAlignment.Center
	seta.TextYAlignment = Enum.TextYAlignment.Center
	seta.ZIndex = 13
	seta.Parent = pai
	slotFusao(pai, xSeta + 30, y + 1, para, 28)
	local texto = Instance.new("TextLabel")
	texto.Name = "Info"
	texto.Size = UDim2.new(1, -184, 0, 16)
	texto.Position = UDim2.fromOffset(170, y)
	texto.BackgroundTransparency = 1
	texto.Text = string.format("3x %s  →  1x %s", nomeEstagio(de), nomeEstagio(para))
	texto.TextColor3 = Color3.new(1, 1, 1)
	texto.Font = Enum.Font.GothamBold
	texto.TextSize = 13
	texto.TextXAlignment = Enum.TextXAlignment.Left
	texto.TextTruncate = Enum.TextTruncate.AtEnd
	texto.ZIndex = 13
	texto.Parent = pai
	local mult = Instance.new("TextLabel")
	mult.Name = "Multi"
	mult.Size = UDim2.new(1, -184, 0, 14)
	mult.Position = UDim2.fromOffset(170, y + 16)
	mult.BackgroundTransparency = 1
	mult.Text = string.format("Multiplicador: x%.2f  →  x%.2f", multDe, multPara)
	mult.TextColor3 = UiTheme.Dourado
	mult.Font = UiTheme.Corpo
	mult.TextSize = 12
	mult.TextXAlignment = Enum.TextXAlignment.Left
	mult.TextTruncate = Enum.TextTruncate.AtEnd
	mult.ZIndex = 13
	mult.Parent = pai
end

-- Linha reutilizável da lista de fusão: ícone, receita, multiplicadores e FUNDIR.
-- A criação acontece uma vez por chave; o sync só atualiza os textos.
local function criarLinhaFusao(pai: Instance, chave: string): Frame
	local linha = Instance.new("Frame")
	linha.Name = "Fusao_" .. chave
	linha.Size = UDim2.new(1, 0, 0, 70)
	linha.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
	linha.BorderSizePixel = 0
	linha.ZIndex = 12
	linha.Parent = pai
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 12)
	canto.Parent = linha
	local borda = Instance.new("UIStroke")
	borda.Name = "Borda"
	borda.Color = Color3.fromRGB(80, 90, 120)
	borda.Thickness = 1.2
	borda.Parent = linha

	-- Ícone do card: preview 3D real do pet; o diamante fica de fallback.
	local icone = Instance.new("Frame")
	icone.Name = "Icone"
	icone.Size = UDim2.fromOffset(46, 46)
	icone.Position = UDim2.fromOffset(8, 12)
	icone.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
	icone.BorderSizePixel = 0
	icone.ZIndex = 13
	icone.Parent = linha
	local cantoIcone = Instance.new("UICorner")
	cantoIcone.CornerRadius = UDim.new(0, 10)
	cantoIcone.Parent = icone
	local bordaIcone = Instance.new("UIStroke")
	bordaIcone.Name = "Borda"
	bordaIcone.Color = CORES_ESTAGIO.Normal
	bordaIcone.Thickness = 1.6
	bordaIcone.Parent = icone
	local simbolo = Instance.new("TextLabel")
	simbolo.Name = "Simbolo"
	simbolo.Size = UDim2.fromScale(1, 1)
	simbolo.BackgroundTransparency = 1
	simbolo.Text = "◆"
	simbolo.TextColor3 = CORES_ESTAGIO.Normal
	simbolo.Font = Enum.Font.GothamBold
	simbolo.TextScaled = true
	simbolo.ZIndex = 14
	simbolo.Parent = icone
	local nomePetChave = Economy.SepararChave(chave)
	local modeloIcone = ModelFactory.petVisual(nomePetChave)
	if modeloIcone then
		for _, p in ipairs(modeloIcone:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
			end
		end
		local preview = Instance.new("ViewportFrame")
		preview.Name = "Preview"
		preview.Size = UDim2.fromScale(1, 1)
		preview.BackgroundTransparency = 1
		preview.ZIndex = 15
		preview.Parent = icone
		local world = Instance.new("WorldModel")
		world.Parent = preview
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		cam.Parent = preview
		preview.CurrentCamera = cam
		modeloIcone.Parent = world
		local cf, size = modeloIcone:GetBoundingBox()
		local maior = math.max(size.X, size.Y, size.Z)
		if maior >= 0.05 then
			local centro = cf.Position
			local dist = maior * 1.9
			cam.CFrame = CFrame.lookAt(centro + Vector3.new(dist * 0.35, size.Y * 0.22, -dist), centro)
			simbolo.Visible = false
		else
			preview:Destroy()
		end
	end

	local nome = Instance.new("TextLabel")
	nome.Name = "Nome"
	nome.Size = UDim2.new(1, -156, 0, 19)
	nome.Position = UDim2.fromOffset(60, 5)
	nome.BackgroundTransparency = 1
	nome.TextColor3 = Color3.new(1, 1, 1)
	nome.Font = Enum.Font.GothamBold
	nome.TextSize = 15
	nome.TextXAlignment = Enum.TextXAlignment.Left
	nome.TextTruncate = Enum.TextTruncate.AtEnd
	nome.ZIndex = 13
	nome.Parent = linha

	local receita = Instance.new("TextLabel")
	receita.Name = "Receita"
	receita.Size = UDim2.new(1, -156, 0, 17)
	receita.Position = UDim2.fromOffset(60, 24)
	receita.BackgroundTransparency = 1
	receita.TextColor3 = Color3.fromRGB(210, 218, 232)
	receita.Font = Enum.Font.GothamBold
	receita.TextSize = 12
	receita.TextXAlignment = Enum.TextXAlignment.Left
	receita.TextTruncate = Enum.TextTruncate.AtEnd
	receita.ZIndex = 13
	receita.Parent = linha

	local multi = Instance.new("TextLabel")
	multi.Name = "Multi"
	multi.Size = UDim2.new(1, -156, 0, 18)
	multi.Position = UDim2.fromOffset(60, 44)
	multi.BackgroundTransparency = 1
	multi.TextColor3 = UiTheme.Dourado
	multi.Font = UiTheme.Corpo
	multi.TextSize = 13
	multi.TextXAlignment = Enum.TextXAlignment.Left
	multi.TextTruncate = Enum.TextTruncate.AtEnd
	multi.ZIndex = 13
	multi.Parent = linha

	local fundir = UiTheme.botao({
		pai = linha,
		nome = "Fundir",
		texto = "FUNDIR",
		posicao = UDim2.new(1, -8, 0.5, 0),
		tamanho = UDim2.fromOffset(86, 36),
		cor = COR_FUSAO,
		clique = function()
			-- O servidor valida o trio; a UI apenas pede a fusão daquela chave.
			evento:FireServer("Fusao", chave)
		end,
		raio = 9,
		fonte = Enum.Font.GothamBold,
		tamanhoTexto = 14,
		minTexto = 12,
	})
	fundir.AnchorPoint = Vector2.new(1, 0.5)
	fundir.Position = UDim2.new(1, -8, 0.5, 0)
	fundir.ZIndex = 14
	local fundoFundir = fundir:FindFirstChild("Fundo")
	if fundoFundir and fundoFundir:IsA("GuiObject") then
		fundoFundir.ZIndex = 13
	end
	return linha
end

-- Cronômetro da virada diária: o servidor conta dias por os.time() // 86400.
local function atualizarViraEm()
	local janelaMissoes = gui and gui:FindFirstChild("JanelaMissoes")
	local vira = janelaMissoes and janelaMissoes:FindFirstChild("ViraEm")
	if not (vira and vira:IsA("TextLabel")) then
		return
	end
	local agora = os.time()
	local resta = ((agora // 86400) + 1) * 86400 - agora
	vira.Text = string.format("Vira em %02d:%02d:%02d", resta // 3600, (resta % 3600) // 60, resta % 60)
end

-- Pinta a aba: ativa em dourado/esmeralda e negrito, inativa apagada.
-- O UIGradient do "Fundo" cobre o BackgroundColor3, então ele é desligado no
-- estado ativo (sem isso o dourado desaparece dentro do gradiente).
local function pintarAba(bt: TextButton, ativo: boolean, corAtiva: Color3)
	local fundo = bt:FindFirstChild("Fundo")
	if fundo and fundo:IsA("Frame") then
		local grad = fundo:FindFirstChildOfClass("UIGradient")
		if grad and grad:IsA("UIGradient") then
			grad.Enabled = not ativo
		end
		fundo.BackgroundColor3 = if ativo then corAtiva else Color3.fromRGB(46, 52, 66)
	end
	bt.TextColor3 = if ativo then Color3.fromRGB(20, 24, 34) else Color3.fromRGB(148, 156, 170)
	bt.Font = if ativo then Enum.Font.GothamBold else UiTheme.Corpo
end

-- Alterna as abas de missões: uma lista visível por vez e aba ativa em dourado.
function Hud.mostrarAbaMissoes(aba: string)
	local janelaMissoes = gui and gui:FindFirstChild("JanelaMissoes")
	if not (janelaMissoes and janelaMissoes:IsA("Frame")) then
		return
	end
	local principais = janelaMissoes:FindFirstChild("ListaPrincipais")
	local diarias = janelaMissoes:FindFirstChild("ListaDiarias")
	-- Guarda de tipo: FindFirstChild devolve Instance, então confirmamos Frame.
	if principais and principais:IsA("Frame") then
		principais.Visible = aba == "Principais"
	end
	if diarias and diarias:IsA("Frame") then
		diarias.Visible = aba == "Diarias"
	end
	local cap = janelaMissoes:FindFirstChild("Capitulo")
	if cap and cap:IsA("TextLabel") then
		cap.Visible = aba == "Principais"
	end
	local vira = janelaMissoes:FindFirstChild("ViraEm")
	if vira and vira:IsA("TextLabel") then
		vira.Visible = aba == "Diarias"
	end
	for _, nome in ipairs({ "AbaPrincipais", "AbaDiarias" }) do
		local bt = janelaMissoes:FindFirstChild(nome)
		if bt and bt:IsA("TextButton") then
			local ativo = (nome == "AbaPrincipais") == (aba == "Principais")
			pintarAba(bt, ativo, UiTheme.Dourado)
		end
	end
end

-- Alterna as abas do painel admin (4 páginas roláveis, uma visível).
function Hud.mostrarAbaAdmin(id: string)
	local janelaAdmin = gui and gui:FindFirstChild("JanelaAdmin")
	if not (janelaAdmin and janelaAdmin:IsA("Frame")) then
		return
	end
	local abasAdmin = janelaAdmin:FindFirstChild("AbasAdmin") or janelaAdmin
	for _, aba in ipairs(AdminConfig.Abas) do
		local bt = abasAdmin:FindFirstChild("Aba_" .. aba.Id) or janelaAdmin:FindFirstChild("Aba_" .. aba.Id, true)
		if bt and bt:IsA("TextButton") then
			local ativo = aba.Id == id
			UiTheme.estadoBotao(bt, "normal", if ativo then UiTheme.acao else Color3.fromRGB(38, 45, 62))
			bt.TextColor3 = if ativo then Color3.new(1, 1, 1) else Color3.fromRGB(215, 224, 240)
			bt.Font = if ativo then UiTheme.CorpoBold else UiTheme.Corpo
			bt.TextStrokeTransparency = if ativo then 0.78 else 0.9
			bt:SetAttribute("SemContorno", true)
			local fundo = bt:FindFirstChild("Fundo")
			if fundo and fundo:IsA("GuiObject") then
				local borda = fundo:FindFirstChild("Borda")
				if borda and borda:IsA("UIStroke") then
					borda.Color = if ativo then Color3.fromRGB(150, 210, 255) else Color3.fromRGB(18, 22, 32)
					borda.Thickness = if ativo then 1.4 else 1.0
					borda.Transparency = if ativo then 0.15 else 0.5
				end
			end
		end
	end
	AdminPanel.mostrarAba(id)
end

-- Badges dos 5 botões principais: só alertas reais (nunca nome do botão).
local function atualizarBadgesMenu(d: { [string]: any }?)
	if not (gui and gui.Parent) then
		if not resolverGui() then
			return
		end
	end
	local botoes = gui:FindFirstChild("Botoes")
	if not botoes then
		return
	end
	local dados = d or estadoAtual

	local function setBadge(nomeBotao: string, texto: string?, cor: Color3?, pulsar: boolean?)
		local bt = botoes:FindFirstChild(nomeBotao)
		if not (bt and bt:IsA("GuiButton")) then
			return
		end
		local badge = bt:FindFirstChild("Badge")
		if not (badge and badge:IsA("TextLabel")) then
			return
		end
		-- Zero/vazio nunca vira badge: só alertas reais aparecem.
		if texto and texto ~= "" and texto ~= "0" then
			badge.Text = texto
			badge.BackgroundColor3 = cor or Color3.fromRGB(64, 214, 122)
			badge.Visible = true
			UiTheme.pulsar(badge, pulsar == true, 1.1)
		else
			badge.Text = ""
			badge.Visible = false
			UiTheme.pulsar(badge, false, 1.1)
		end
	end

	-- Pets/Loja: sem alerta real por padrão.
	setBadge("BtPets", nil, nil)
	setBadge("BtLoja", nil, nil)

	-- Diário: marcos resgatáveis (descobertos suficientes e não resgatados).
	local claimDiario = 0
	local descobertos = 0
	if type(dados) == "table" then
		descobertos = DiarioConfig.ContarDescobertos((dados :: any).PetsDescobertos)
		local resgatados: any = (dados :: any).DiarioMarcosResgatados or {}
		for _, marco in ipairs(DiarioConfig.Marcos) do
			if descobertos >= marco.Quantidade and resgatados[marco.Id] ~= true then
				claimDiario += 1
			end
		end
		-- Missões (capítulo/diárias) com progresso completo e não resgatadas.
		local missoes: any = (dados :: any).Missoes
		if type(missoes) == "table" then
			local capitulos: any = missoes.Capitulos
			if type(capitulos) == "table" then
				for _, cap in ipairs(capitulos) do
					local lista: any = (cap :: any).Missoes
					if type(lista) == "table" then
						for _, m in ipairs(lista) do
							if
								(m :: any).Resgatada ~= true
								and tonumber((m :: any).Progresso) ~= nil
								and tonumber((m :: any).Quantidade) ~= nil
							then
								if (m :: any).Progresso >= (m :: any).Quantidade then
									claimDiario += 1
								end
							end
						end
					end
				end
			end
			local diarias: any = missoes.Diarias
			local listaD: any = if type(diarias) == "table" then diarias.Missoes else nil
			if type(listaD) == "table" then
				for _, m in ipairs(listaD) do
					if
						(m :: any).Resgatada ~= true
						and tonumber((m :: any).Progresso) ~= nil
						and tonumber((m :: any).Quantidade) ~= nil
					then
						if (m :: any).Progresso >= (m :: any).Quantidade then
							claimDiario += 1
						end
					end
				end
			end
		end
	end
	local regraDiario = HudLayout.regraBadge("diario", { qtd = claimDiario })
	if regraDiario.visivel then
		setBadge("BtMissoes", regraDiario.texto, Color3.fromRGB(220, 56, 72), regraDiario.pulsar)
	else
		setBadge("BtMissoes", nil, nil)
	end

	-- Poções: mostra quantidade no inventário (alerta real de "tem poção para usar").
	local qtdPocoes = 0
	if type(dados) == "table" then
		local inv: any = (dados :: any).BoostInventory
		if type(inv) == "table" then
			for _, q in pairs(inv) do
				if type(q) == "number" and q > 0 then
					qtdPocoes += math.floor(q)
				end
			end
		end
	end
	local regraPocoes = HudLayout.regraBadge("pocoes", { qtd = qtdPocoes })
	if regraPocoes.visivel then
		setBadge("BtPocoes", regraPocoes.texto, Color3.fromRGB(120, 180, 255), regraPocoes.pulsar)
	else
		setBadge("BtPocoes", nil, nil)
	end

	-- Roleta: alerta real via selo "GRÁTIS!" (separado). Badge do card fica oculto para não duplicar.
	setBadge("BtRoleta", nil, nil)
end

-- Botão e painel admin: só aparecem com EhAdmin; Whitelist só com EhOP.
local aplicarLayoutResponsivo: () -> ()

local function atualizarAdmin()
	if not (gui and gui.Parent) then
		if not resolverGui() then
			return
		end
	end
	local st = AdminController.estado()
	local bt = gui:FindFirstChild("BtAdmin")
	local mudouVis = false
	if bt and bt:IsA("TextButton") then
		local novoVis = st.Admin == true
		mudouVis = bt.Visible ~= novoVis
		bt.Visible = novoVis
	end
	if mudouVis and aplicarLayoutResponsivo then
		aplicarLayoutResponsivo()
	end
	local janelaAdmin = gui:FindFirstChild("JanelaAdmin")
	if not (janelaAdmin and janelaAdmin:IsA("Frame")) then
		return
	end
	-- B7: perdeu permissao com painel aberto -> fecha na hora (sem flash para nao-admin).
	if st.Admin ~= true then
		if janelaAdmin.Visible then
			Hud.alternar("")
		end
		return
	end
	AdminPanel.atualizar()
	local res = AdminController.resultado()
	local label = janelaAdmin:FindFirstChild("Resultado")
	if label and label:IsA("TextLabel") and type(res) == "table" then
		label.Text = tostring(res.mensagem or "")
		label.TextColor3 = if res.ok == true then UiTheme.Verde else UiTheme.Vermelho
	end
end

-- Aba da Loja: ativa em dourado; inativa em azul-escuro com texto quase branco em negrito.
local function pintarAbaLoja(bt: TextButton, ativo: boolean)
	bt.BackgroundColor3 = if ativo then UiTheme.Dourado else Color3.fromRGB(44, 54, 76)
	bt.TextColor3 = if ativo then Color3.fromRGB(24, 20, 8) else Color3.fromRGB(242, 247, 255)
	bt.Font = Enum.Font.GothamBold
	bt.TextSize = 14
	bt.TextStrokeTransparency = 1
	local st = bt:FindFirstChildOfClass("UIStroke")
	if st and st:IsA("UIStroke") then
		st.Color = if ativo then Color3.fromRGB(120, 86, 20) else Color3.fromRGB(118, 140, 176)
		st.Thickness = if ativo then 2 else 1.2
		st.Transparency = if ativo then 0 else 0.15
	end
end

-- Cores e ícones dos frascos por tipo de boost (fonte única para a Loja).
local CORES_POCAO: { [string]: Color3 } = {
	Dano = Color3.fromRGB(255, 104, 104),
	Ouro = Color3.fromRGB(255, 205, 90),
	Velocidade = Color3.fromRGB(100, 225, 255),
	Sorte = Color3.fromRGB(190, 120, 255),
	XP = Color3.fromRGB(110, 230, 150),
}
local ICONES_POCAO: { [string]: string } = {
	Dano = "PocaoDano",
	Ouro = "PocaoOuro",
	Velocidade = "PocaoVelocidade",
	Sorte = "FatiaPocaoOuro",
	XP = "BtnPocoes",
}

-- Atualiza os cards de poção da Loja (inventário, boost ativo e botões).
local function atualizarPocoesLoja(estado: { [string]: any })
	if not (gui and gui.Parent) then
		return
	end
	local loja = gui:FindFirstChild("JanelaLoja")
	local conteudo = loja and loja:FindFirstChild("Conteudo")
	local pagina = conteudo and conteudo:FindFirstChild("Pagina_Pocoes")
	if not (pagina and pagina:IsA("ScrollingFrame")) then
		return
	end
	local agora = os.time()
	local ativos: any = estado.ActiveBoosts or {}
	local inv: any = estado.BoostInventory or {}
	for _, filho in ipairs(pagina:GetChildren()) do
		if filho:IsA("Frame") and string.sub(filho.Name, 1, 6) == "Pocao_" then
			local chave = string.sub(filho.Name, 7)
			local item: any = (BoostConfig.Itens :: any)[chave]
			if type(item) == "table" then
				local qtd = tonumber(inv[chave]) or 0
				local tipo = tostring(item.Tipo or "")
				local ativo: any = (ativos :: any)[tipo]
				local resta = 0
				if type(ativo) == "table" and type(ativo.ExpiresAt) == "number" then
					resta = math.max(0, math.floor(ativo.ExpiresAt - agora))
				end
				local qtdLbl = filho:FindFirstChild("Qtd")
				if qtdLbl and qtdLbl:IsA("TextLabel") then
					qtdLbl.Text = "No inventário: " .. tostring(qtd)
					qtdLbl.TextColor3 = Color3.fromRGB(214, 224, 240)
					qtdLbl.TextSize = 13
				end
				local ativoLbl = filho:FindFirstChild("Ativo")
				if ativoLbl and ativoLbl:IsA("TextLabel") then
					if resta > 0 then
						ativoLbl.Text = string.format("Ativo: %dm %02ds", math.floor(resta / 60), resta % 60)
						ativoLbl.TextColor3 = UiTheme.Verde
					else
						ativoLbl.Text = ""
					end
				end
				local badge = filho:FindFirstChild("BadgeQtd")
				if badge and badge:IsA("TextLabel") then
					badge.Text = "x" .. tostring(qtd)
					badge.BackgroundColor3 = if qtd > 0 then UiTheme.sucesso else Color3.fromRGB(70, 78, 92)
				end
				local btAtivar = filho:FindFirstChild("Ativar")
				if btAtivar and btAtivar:IsA("TextButton") then
					if qtd > 0 then
						btAtivar.Text = "USAR"
						UiTheme.estadoBotao(btAtivar, "normal", UiTheme.sucesso)
						btAtivar.Interactable, btAtivar.Active, btAtivar.Selectable = true, true, true
						btAtivar.AutoButtonColor = false
					else
						btAtivar.Text = "ESGOTADO"
						UiTheme.estadoBotao(btAtivar, "disabled")
						btAtivar.Interactable, btAtivar.Active, btAtivar.Selectable = false, false, false
						btAtivar.AutoButtonColor = false
					end
					-- Mantém TextScaled do UiTheme para o rótulo caber em qualquer largura.
					btAtivar.TextStrokeTransparency = 0.85
				end
				local btComprar = filho:FindFirstChild("Comprar")
				if btComprar and btComprar:IsA("TextButton") then
					local preco = tonumber(item.PrecoGemas or item.Preco or item.Gemas) or 0
					btComprar.Text = "COMPRAR " .. tostring(preco) .. "G"
					UiTheme.estadoBotao(btComprar, "normal", UiTheme.Roxo)
					btComprar.Interactable = true
					-- Preço maior (ex.: COMPRAR 20G) encolhe até 11 px em vez de truncar.
					btComprar.TextStrokeTransparency = 0.85
				end
			end
		end
	end
end

function Hud.criar(eventoRemoto: RemoteEvent)
	evento = eventoRemoto
	local pg = jogador:WaitForChild("PlayerGui")
	-- Evita duplicata se criar() rodar de novo (respawn/recarga): reutiliza instância viva.
	local existente = pg:FindFirstChild("AetherHud")
	if existente and existente:IsA("ScreenGui") then
		existente:Destroy()
	end
	gui = Instance.new("ScreenGui")
	gui.Name = "AetherHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	-- Global: garante que o texto do botao (ZIndex 2) fique acima do Frame Fundo (1).
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	gui.Parent = pg

	-- B8: escala global para mobile/PC (safe area simples, sem invadir hotbar/playerlist).
	local escalaGlobal = Instance.new("UIScale")
	escalaGlobal.Name = "EscalaGlobal"
	escalaGlobal.Scale = 1
	escalaGlobal.Parent = gui
	local function viewportValido(): Vector2?
		local cam = workspace.CurrentCamera
		if cam then
			local vp = cam.ViewportSize
			if vp.X >= 200 and vp.Y >= 200 then
				return vp
			end
		end
		-- Fallback para contexto MCP/boot onde Camera.ViewportSize vem 1x1.
		if gui and gui.Parent then
			local abs = gui.AbsoluteSize
			if abs.X >= 200 and abs.Y >= 200 then
				return abs
			end
		end
		return nil
	end

	local function aplicarEscalaGlobal()
		if not escalaGlobal then
			return
		end
		local vp = viewportValido()
		if not vp then
			return
		end
		local inset = GuiService:GetGuiInset()
		local escala = HudLayout.escalaGlobal(
			vp.X,
			vp.Y,
			UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
			inset.Y
		)
		escalaGlobal.Scale = escala
	end

	aplicarLayoutResponsivo = function()
		if not (gui and gui.Parent) then
			if not resolverGui() then
				return
			end
		end
		local vp = viewportValido()
		if not vp then
			task.delay(0.25, function()
				if gui and gui.Parent then
					aplicarLayoutResponsivo()
				end
			end)
			return
		end
		local touch = UserInputService.TouchEnabled
		local pequeno = vp.X < 900 or vp.Y < 540
		local muitoPequeno = vp.X <= 700 or vp.Y <= 420
		compactoAtual = pequeno

		-- Escala global: posicoes em UDim sao multiplicadas por ela; contas fisicas usam /escalaGui.
		local escalaGui = if escalaGlobal then math.max(0.1, escalaGlobal.Scale) else 1
		local topo = gui:FindFirstChild("BarraTopo")
		local topoBottom = 104
		local topoDireitaFisico = 0
		if topo and topo:IsA("Frame") then
			local estreito = vp.X <= 700
			local geometria = HudLayout.geometriaTopo(vp.X, vp.Y)
			local larguraTopo = geometria.largura
			local escalaTopoObj = topo:FindFirstChildOfClass("UIScale")
			local escalaTopo: UIScale
			if escalaTopoObj and escalaTopoObj:IsA("UIScale") then
				escalaTopo = escalaTopoObj
			else
				local novo = Instance.new("UIScale")
				novo.Parent = topo
				escalaTopo = novo
			end
			escalaTopo.Scale = geometria.escala
			local alturaTopo = geometria.altura
			-- Largura fisica real da barra: larguraTopo * escala do topo * escala global.
			local meiaFisica = (larguraTopo * escalaTopo.Scale * escalaGui) / 2
			local leftSafe = 12
			local rightSafe = vp.X - 8
			-- PlayerList nativa ocupa ~220 px a direita; so desloca se houver colisao real.
			local zonaPlayerListX = vp.X - 220
			-- Em telas estreitas (667x375) a folga extra evita encostar na PlayerList nativa.
			local folgaPlayerList = if estreito then 18 else 8
			if vp.X / 2 + meiaFisica > zonaPlayerListX - folgaPlayerList then
				rightSafe = zonaPlayerListX - folgaPlayerList
			end
			local centroFisico =
				math.clamp(vp.X / 2, leftSafe + meiaFisica, math.max(leftSafe + meiaFisica, rightSafe - meiaFisica))
			topo.AnchorPoint = Vector2.new(0.5, 0)
			topo.Size = UDim2.new(0, math.floor(larguraTopo), 0, alturaTopo)
			topo.Position = UDim2.new(0, math.floor(centroFisico / escalaGui), 0, 8)
			reajustarTextosTopo(topo :: Frame)
			topoBottom = 8 + alturaTopo * escalaTopo.Scale
			topoDireitaFisico = centroFisico + meiaFisica
		end

		local guia = gui:FindFirstChild("GuiaObjetivo")
		if guia and guia:IsA("TextLabel") then
			-- Largura em unidades da GUI (converte a margem fisica pela escala global).
			local larguraGuia = math.clamp((vp.X - (if touch then 160 else 460)) / escalaGui, 220, 600)
			guia.Size = UDim2.new(0, larguraGuia, 0, 28)
			if touch or pequeno then
				-- Mobile: acima da BarraMochilaHUD, fora da área do prompt do baú.
				guia.AnchorPoint = Vector2.new(0.5, 1)
				guia.Position = UDim2.new(0.5, 0, 1, -138)
			else
				guia.AnchorPoint = Vector2.new(0.5, 0)
				guia.Position = UDim2.new(0.5, 0, 0, topoBottom + 6)
			end
			atualizarGuiaVisivel()
		end

		local chips = gui:FindFirstChild("ChipsBuffs")
		if chips and chips:IsA("Frame") then
			local guiaVisivel = false
			local guiaObj = gui:FindFirstChild("GuiaObjetivo")
			if guiaObj and guiaObj:IsA("TextLabel") then
				guiaVisivel = guiaObj.Visible
			end
			local yChips = topoBottom + (if guiaVisivel and not touch and not pequeno then 34 else 6)
			chips.Size = UDim2.new(0, math.clamp(vp.X - 520, 220, 520), 0, 24)
			chips.Position = UDim2.new(0.5, 0, 0, yChips)
		end

		local mochila = gui:FindFirstChild("BarraMochilaHUD")
		if mochila and mochila:IsA("Frame") then
			local larguraMochila = if muitoPequeno then 240 else 300
			mochila.Size = UDim2.new(0, larguraMochila, 0, 24)
			-- Acima da hotbar nativa, centralizada; nunca toca a zona de pulo (canto direito).
			mochila.Position = UDim2.new(0.5, 0, 1, if touch then -104 else -92)
			mochila.Visible = true
		end

		local fatorBotoes = 1
		local botoesFrame = gui:FindFirstChild("Botoes")
		if botoesFrame and botoesFrame:IsA("Frame") then
			-- Zona nativa de pulo no canto inferior direito: 150x150 fisicos + 12 de respiro.
			-- Margens sao calculadas em pixels fisicos e convertidas para unidades da GUI.
			local margemDireita = (if touch then 12 else 16) / escalaGui
			local margemBaixo = (if touch then 162 else 10 * escalaGui) / escalaGui
			local s: number
			if touch then
				-- Touch: botoes maiores (alvos de toque) cabem acima da zona do pulo.
				s = if muitoPequeno or pequeno then 1 else 0.9
			else
				s = if muitoPequeno then 0.78 elseif pequeno then 0.9 else 1
			end
			botoesFrame.AnchorPoint = Vector2.new(1, 1)
			botoesFrame.Position = UDim2.new(1, -margemDireita, 1, -margemBaixo)
			local escalaObj = botoesFrame:FindFirstChildOfClass("UIScale")
			local escala: UIScale
			if escalaObj and escalaObj:IsA("UIScale") then
				escala = escalaObj
			else
				local novoEscala = Instance.new("UIScale")
				novoEscala.Parent = botoesFrame
				escala = novoEscala
			end
			-- Nunca vaza a borda nem invade a BarraTopo: limita pela largura/altura uteis.
			local larguraBase = 354
			local alturaBase = 182
			local larguraDisponivel = vp.X / escalaGui - margemDireita - 8 / escalaGui
			local alturaDisponivel = vp.Y / escalaGui - margemBaixo - (topoBottom + 6)
			s = math.min(s, larguraDisponivel / larguraBase, alturaDisponivel / alturaBase)
			-- Em telas touch baixas (ex.: 667x375) a altura util da ScreenGui e menor que a
			-- viewport por causa do topbar nativo: se as faixas verticais cruzarem a BarraTopo,
			-- reduz o conjunto para caber a direita dela. O inset e lido direto do GuiService
			-- porque AbsoluteSize pode estar defasado no instante do sinal de ViewportSize.
			local alturaGuiUtil = (vp.Y - GuiService:GetGuiInset().Y) / escalaGui
			local topoBotoesGui = alturaGuiUtil - margemBaixo - alturaBase * s
			if topoDireitaFisico > 0 and topoBotoesGui < topoBottom + 4 then
				local larguraLivreGui = vp.X / escalaGui - margemDireita - (topoDireitaFisico + 6) / escalaGui
				s = math.min(s, larguraLivreGui / larguraBase)
			end
			fatorBotoes = math.clamp(s, 0.5, 1)
			escala.Scale = fatorBotoes
		end

		local btAdm = gui:FindFirstChild("BtAdmin")
		local adminVisivel = btAdm ~= nil and btAdm:IsA("GuiObject") and btAdm.Visible
		local compactoAdmin = vp.X <= 700 and vp.Y <= 400
		local yAdmin = topoBottom + (if compactoAdmin then 4 elseif muitoPequeno then 6 else 8)
		if btAdm and btAdm:IsA("TextButton") then
			-- Canto superior esquerdo seguro, abaixo da BarraTopo. Oculto por padrão (sem ocupar espaço).
			btAdm.AnchorPoint = Vector2.new(0, 0)
			btAdm.Position = UDim2.new(0, 12, 0, yAdmin)
			-- Em 667x375 o selo encolhe para liberar o thumbstick esquerdo.
			btAdm.Size = if compactoAdmin then UDim2.fromOffset(58, 22) else UDim2.fromOffset(72, 28)
		end

		local lateral = gui:FindFirstChild("Lateral")
		if lateral and lateral:IsA("Frame") then
			-- Mantém painel lateral compacto e fora da zona inferior esquerda (~170x170 no touch).
			local escalaLateralObj = lateral:FindFirstChildOfClass("UIScale")
			local escalaLateral: UIScale
			if escalaLateralObj and escalaLateralObj:IsA("UIScale") then
				escalaLateral = escalaLateralObj
			else
				local novoEscalaLateral = Instance.new("UIScale")
				novoEscalaLateral.Parent = lateral
				escalaLateral = novoEscalaLateral
			end
			local escalaLat = if muitoPequeno then 0.9 elseif pequeno then 0.95 else 1
			escalaLateral.Scale = escalaLat
			-- Quando admin visível, desloca Lateral para baixo do BtAdmin (evita colisão ADM x Lateral).
			local yLateral = topoBottom + 10
			if adminVisivel then
				local hAdmin = if compactoAdmin then 22 else 28
				if btAdm and btAdm:IsA("GuiObject") then
					local absH = btAdm.AbsoluteSize.Y
					if absH > 0 then
						-- AbsoluteSize vem em pixels fisicos; converte para unidades da GUI.
						hAdmin = math.max(20, math.floor(absH / escalaGui + 0.5))
					end
				end
				-- Compacto: menos respiro abaixo do ADM para ganhar folga do thumbstick.
				yLateral = yAdmin + hAdmin + (if compactoAdmin then 14 else 24)
			end
			if touch and not adminVisivel then
				yLateral = math.max(yLateral, topoBottom + 8)
			end
			lateral.Position = UDim2.new(0, 12, 0, yLateral)
		end

		local btnVenderLateral = gui:FindFirstChild("BotaoVender")
		if btnVenderLateral and btnVenderLateral:IsA("GuiObject") then
			-- Evita encostar no thumbstick (zona inferior esquerda).
			btnVenderLateral.Position = UDim2.new(0, 14, 1, if touch then -196 else -116)
		end
		-- F10: em telas pequenas o modal de pets ganha altura para o detalhe compacto
		-- e a lista mostra um card inteiro; no desktop mantém 0.76 x 0.80.
		local janelaPetsLayout = gui:FindFirstChild("JanelaPets")
		if janelaPetsLayout and janelaPetsLayout:IsA("Frame") then
			if pequeno then
				janelaPetsLayout.Size = UDim2.fromScale(0.78, 0.92)
			else
				janelaPetsLayout.Size = UDim2.fromScale(0.76, 0.80)
			end
			local detalhePetsLayout = janelaPetsLayout:FindFirstChild("Detalhe")
			if detalhePetsLayout and detalhePetsLayout:IsA("Frame") then
				ajustarLayoutDetalhePet(detalhePetsLayout)
			end
		end
		-- Banner de evento: em telas estreitas (667x375) encurta para nao entrar por baixo
		-- dos clusters laterais; a quebra de linha real mantem o texto inteiro legivel.
		local bannerFrame = gui:FindFirstChild("Anuncio")
		if bannerFrame and bannerFrame:IsA("Frame") then
			local escalaBanner = 1
			local limiteBannerObj = bannerFrame:FindFirstChildOfClass("UIScale")
			if limiteBannerObj and limiteBannerObj:IsA("UIScale") then
				escalaBanner = limiteBannerObj.Scale
			end
			local larguraBannerFis = 420 * escalaBanner * escalaGui
			local centroFis = vp.X / 2
			local escalaLatB = if muitoPequeno then 0.9 elseif pequeno then 0.95 else 1
			local dirLateralFis = (12 + 252 * escalaLatB) * escalaGui
			local margemDirFis = if touch then 12 else 16
			local esqBotoesFis = vp.X - margemDirFis - 354 * fatorBotoes * escalaGui
			larguraBannerFis = HudLayout.larguraBanner(centroFis, dirLateralFis, esqBotoesFis, larguraBannerFis, 10)
			local larguraDesign = math.clamp(math.floor(larguraBannerFis / escalaGui), 220, 420)
			bannerFrame.Size = UDim2.new(0, larguraDesign, 0, 0)
		end
		ajustarFecharModais()
		posicionarPilhaTopo()
	end

	local function aplicarLayoutHud()
		aplicarEscalaGlobal()
		aplicarLayoutResponsivo()
	end

	aplicarLayoutHud()
	local cameraConexao: RBXScriptConnection? = nil
	local function conectarViewportCamera(cam: Camera?)
		if cameraConexao then
			cameraConexao:Disconnect()
			cameraConexao = nil
		end
		if cam then
			cameraConexao = cam:GetPropertyChangedSignal("ViewportSize"):Connect(aplicarLayoutHud)
		end
	end
	conectarViewportCamera(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		task.defer(function()
			conectarViewportCamera(workspace.CurrentCamera)
			aplicarLayoutHud()
		end)
	end)
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(aplicarLayoutHud)
	-- Escurecimento atrás das janelas: sem ele o HUD de trás atravessa o painel.
	local escurecimento = Instance.new("Frame")
	escurecimento.Name = "Escurecimento"
	escurecimento.Size = UDim2.fromScale(1, 1)
	escurecimento.BackgroundColor3 = Color3.new(0, 0, 0)
	escurecimento.BackgroundTransparency = 0.3
	escurecimento.BorderSizePixel = 0
	escurecimento.ZIndex = 5
	escurecimento.Visible = false
	-- Absorve cliques quando visível; escondido não captura input.
	escurecimento.Active = false
	escurecimento.Parent = gui
	-- Boot limpo: nenhuma "Janela*" e nenhum scrim nascem visíveis.
	-- task.defer roda depois do criar() inteiro, quando todas as janelas existem.
	task.defer(function()
		if not gui or not gui.Parent then
			return
		end
		for _, filho in ipairs(gui:GetChildren()) do
			if filho:IsA("Frame") and string.sub(filho.Name, 1, 6) == "Janela" then
				filho.Visible = false
			end
		end
		escurecimento.Visible = false
	end)

	-- Barra superior (B2): pílulas centralizadas Ouro/Gemas/Multiplicador/Rebirth + XP.
	-- Centralizada de verdade; largura limitada para não invadir ícones nativos / PlayerList.
	local topo = painel("BarraTopo", UDim2.new(0, 620, 0, 108), UDim2.new(0.5, 0, 0, 8))
	topo.AnchorPoint = Vector2.new(0.5, 0)
	topo.Position = UDim2.new(0.5, 0, 0, 8)
	local limiteTopo = Instance.new("UISizeConstraint")
	limiteTopo.MaxSize = Vector2.new(700, 122)
	limiteTopo.MinSize = Vector2.new(300, 88)
	limiteTopo.Parent = topo

	local function pilulaTopo(nome: string, textoInicial: string, ordem: number, cor: Color3): TextLabel
		local p = Instance.new("Frame")
		p.Name = "PilhaTop" .. nome
		p.Size = UDim2.new(0.24, -6, 0, 30)
		p.Position = UDim2.new((ordem - 1) * 0.25, 6, 0, 8)
		p.BackgroundColor3 = Color3.fromRGB(22, 29, 44)
		p.BackgroundTransparency = 0.04
		p.BorderSizePixel = 0
		p.Parent = topo
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 14)
		c.Parent = p
		local brilho = Instance.new("UIGradient")
		brilho.Rotation = 90
		brilho.Color = ColorSequence.new(Color3.fromRGB(46, 58, 84), Color3.fromRGB(18, 24, 38))
		brilho.Parent = p
		local s = Instance.new("UIStroke")
		s.Color = cor
		s.Thickness = 2
		s.Transparency = 0.1
		s.Parent = p
		local l = Instance.new("TextLabel")
		l.Name = nome
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, -10, 1, 0)
		l.Position = UDim2.new(0, 5, 0, 0)
		l.Font = UiTheme.CorpoBold
		l.TextSize = 13
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
		l.TextStrokeTransparency = 0.15
		l:SetAttribute("Contorno", true)
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.TextTruncate = Enum.TextTruncate.None
		l.Text = textoInicial
		l.ZIndex = 6
		l.Parent = p
		ajustarLinhaUnica(l, textoInicial, UiTheme.CorpoBold, 130, 14, 9)
		return l
	end

	local _topOuro = pilulaTopo("OuroTop", "Ouro: 0", 1, UiTheme.Dourado)
	local _topGemas = pilulaTopo("GemasTop", "Gemas: 0", 2, UiTheme.Ciano)
	local _topMult = pilulaTopo("MultTop", "x1.00", 3, Color3.fromRGB(140, 235, 170))
	local _topRebirth = pilulaTopo("RebirthTop", "Rebirth 0", 4, Color3.fromRGB(200, 150, 255))

	local nivel = rotulo(topo, "Nivel", "Nv.1 - Aprendiz", UDim2.new(0, 14, 0, 40), Color3.fromRGB(255, 244, 210), 18)
	nivel.Size = UDim2.new(0.56, -20, 0, 22)
	nivel.Font = UiTheme.CorpoBold
	nivel.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	nivel.TextStrokeTransparency = 0.15
	nivel:SetAttribute("Contorno", true)
	ajustarLinhaUnica(nivel, nivel.Text, UiTheme.CorpoBold, 320, 20, 12)
	local fundoXp = Instance.new("Frame")
	fundoXp.Name, fundoXp.Size, fundoXp.Position, fundoXp.BackgroundColor3, fundoXp.Parent =
		"XpFundo", UDim2.new(1, -28, 0, 12), UDim2.new(0, 14, 0, 64), Color3.fromRGB(38, 44, 62), topo
	fundoXp.ClipsDescendants = true
	local cantoXp = Instance.new("UICorner")
	cantoXp.CornerRadius = UDim.new(1, 0)
	cantoXp.Parent = fundoXp
	local bordaXp = Instance.new("UIStroke")
	bordaXp.Color = Color3.fromRGB(10, 14, 22)
	bordaXp.Thickness = 1.5
	bordaXp.Transparency = 0.25
	bordaXp.Parent = fundoXp
	local barraXp = Instance.new("Frame")
	barraXp.Name, barraXp.Size, barraXp.BackgroundColor3, barraXp.Parent =
		"XpBarra", UDim2.new(0, 0, 1, 0), UiTheme.Verde, fundoXp
	local cantoBarra = Instance.new("UICorner")
	cantoBarra.CornerRadius = UDim.new(1, 0)
	cantoBarra.Parent = barraXp
	local xpTexto = rotulo(topo, "XpTexto", "XP 0 / 100", UDim2.new(0, 14, 0, 80), Color3.fromRGB(238, 244, 255), 13)
	xpTexto.Size = UDim2.new(0.46, -20, 0, 18)
	xpTexto.Font = UiTheme.CorpoBold
	xpTexto.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	xpTexto.TextStrokeTransparency = 0.15
	xpTexto:SetAttribute("Contorno", true)
	ajustarLinhaUnica(xpTexto, xpTexto.Text, UiTheme.CorpoBold, 260, 15, 11)
	local combo = rotulo(topo, "Combo", "", UDim2.new(1, -184, 0, 42), Color3.fromRGB(255, 176, 90), 15)
	combo.Size = UDim2.new(0, 170, 0, 20)
	combo.Font = UiTheme.CorpoBold
	combo.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	combo.TextStrokeTransparency = 0.15
	combo:SetAttribute("Contorno", true)
	combo.TextXAlignment = Enum.TextXAlignment.Right
	ajustarLinhaUnica(combo, combo.Text, UiTheme.CorpoBold, 168, 15, 11)
	do
		local escXp = Instance.new("UIScale")
		escXp.Name = "EscalaXp"
		escXp.Parent = xpTexto
	end

	-- Painel lateral: compacto e sem repetir BarraTopo/BarraMochilaHUD.
	-- Mantém Mult + Próximo Rebirth; linhas redundantes ficam ocultas (refs do atualizar preservadas).
	local lateral = painel("Lateral", UDim2.new(0, 252, 0, 132), UDim2.new(0, 12, 0, 120))
	linhaRecurso(lateral, "Ouro", "Ouro  0", 8, UiTheme.Dourado, UiIcons.ouro)
	linhaRecurso(lateral, "Gemas", "Gemas  0", 38, UiTheme.Ciano, UiIcons.gemas)
	linhaRecurso(lateral, "Mochila", "Mochila  0 / 100", 68, Color3.fromRGB(200, 170, 255), UiIcons.fragmentos)
	linhaRecurso(lateral, "Mult", "x1,00 ouro  x1,00 XP", 6, Color3.fromRGB(200, 220, 240), UiIcons.xp)
	linhaRecurso(lateral, "Prestigio", "Rebirth 0", 132, Color3.fromRGB(200, 150, 255), UiIcons.rebirth)
	-- Mult legivel: sem TextScaled (o piso 16 herdado truncava); 2 linhas no touch.
	local multDuasLinhas = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	lateral:SetAttribute("MultDuasLinhas", multDuasLinhas)
	local pilhaMult = lateral:FindFirstChild("PilhaMult")
	if pilhaMult and pilhaMult:IsA("Frame") then
		local alturaMult = if multDuasLinhas then 40 else 28
		pilhaMult.Size = UDim2.new(1, -16, 0, alturaMult)
		pilhaMult.Position = UDim2.new(0, 10, 0, 8)
		local lbl = pilhaMult:FindFirstChild("Mult")
		if lbl and lbl:IsA("TextLabel") then
			lbl.TextScaled = false
			local limiteMult = lbl:FindFirstChildOfClass("UITextSizeConstraint")
			if limiteMult then
				limiteMult.MinTextSize = 12
				limiteMult.MaxTextSize = 13
			end
			lbl.TextWrapped = multDuasLinhas
			lbl.TextYAlignment = Enum.TextYAlignment.Center
			lbl.Size = UDim2.new(1, -44, 1, 0)
			lbl.Position = UDim2.new(0, 40, 0, 0)
			lbl.TextSize = 12
			lbl.TextTruncate = if multDuasLinhas then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
			lbl.TextXAlignment = Enum.TextXAlignment.Left
		end
	end
	local deslocamentoMult = if multDuasLinhas then 12 else 0
	local proxTitulo = lateral:FindFirstChild("ProxRebirth")
	if proxTitulo and proxTitulo:IsA("TextLabel") then
		proxTitulo.Position = UDim2.new(0, 10, 0, 50 + deslocamentoMult)
	end
	local proxTexto = lateral:FindFirstChild("ProxTexto")
	if proxTexto and proxTexto:IsA("TextLabel") then
		proxTexto.Position = UDim2.new(0, 10, 0, 68 + deslocamentoMult)
	end
	local proxFundo = lateral:FindFirstChild("ProxFundo")
	if proxFundo and proxFundo:IsA("Frame") then
		proxFundo.Position = UDim2.new(0, 10, 0, 88 + deslocamentoMult)
	end
	-- Oculta redundantes (Ouro/Gemas/Mochila/Rebirth já aparecem no topo).
	for _, nomeOculto in ipairs({ "PilhaOuro", "PilhaGemas", "PilhaMochila", "PilhaPrestigio" }) do
		local item = lateral:FindFirstChild(nomeOculto)
		if item and item:IsA("GuiObject") then
			item.Visible = false
		end
	end

	-- Retenção: caminho curto para o próximo Rebirth, sempre visível (painel lateral compacto).
	local retencao = Instance.new("Frame")
	retencao.Name = "Retencao"
	retencao.Size = UDim2.new(1, -12, 0, 68)
	retencao.Position = UDim2.new(0, 6, 0, 52)
	retencao.BackgroundColor3 = Color3.fromRGB(24, 28, 44)
	retencao.BackgroundTransparency = 0.04
	retencao.BorderSizePixel = 0
	retencao.Parent = lateral
	local brilhoRet = Instance.new("UIGradient")
	brilhoRet.Rotation = 90
	brilhoRet.Color = ColorSequence.new(Color3.fromRGB(56, 46, 94), Color3.fromRGB(20, 24, 40))
	brilhoRet.Parent = retencao

	local cantoRet = Instance.new("UICorner")
	cantoRet.CornerRadius = UDim.new(0, 12)
	cantoRet.Parent = retencao
	local bordaRet = Instance.new("UIStroke")
	bordaRet.Color = Color3.fromRGB(164, 130, 224)
	bordaRet.Thickness = 1.8
	bordaRet.Transparency = 0.1
	bordaRet.Parent = retencao
	local tituloRet = Instance.new("TextLabel")
	tituloRet.Name = "Titulo"
	tituloRet.Size = UDim2.new(1, -20, 0, 18)
	tituloRet.Position = UDim2.new(0, 10, 0, 5)
	tituloRet.BackgroundTransparency = 1
	tituloRet.Text = "PRÓXIMO REBIRTH"
	tituloRet.TextColor3 = Color3.fromRGB(224, 198, 255)
	tituloRet.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	tituloRet.TextStrokeTransparency = 0.2
	tituloRet.Font = Enum.Font.GothamBold
	tituloRet.TextSize = 16
	tituloRet.TextXAlignment = Enum.TextXAlignment.Left
	tituloRet:SetAttribute("Contorno", true)
	tituloRet.ZIndex = 6
	tituloRet.Parent = retencao
	local textoRet = Instance.new("TextLabel")
	textoRet.Name = "Texto"
	textoRet.Size = UDim2.new(1, -20, 0, 18)
	textoRet.Position = UDim2.new(0, 10, 0, 24)
	textoRet.BackgroundTransparency = 1
	textoRet.Text = "Nv. 1/10 · 0/10K"
	textoRet.TextColor3 = Color3.fromRGB(240, 244, 255)
	textoRet.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	textoRet.TextStrokeTransparency = 0.2
	textoRet.Font = Enum.Font.GothamBold
	textoRet.TextSize = 14
	textoRet.TextXAlignment = Enum.TextXAlignment.Left
	textoRet:SetAttribute("Contorno", true)
	textoRet.ZIndex = 6
	textoRet.Parent = retencao
	local fundoRet = Instance.new("Frame")
	fundoRet.Size = UDim2.new(1, -20, 0, 8)
	fundoRet.Position = UDim2.new(0, 10, 0, 50)
	fundoRet.BackgroundColor3 = Color3.fromRGB(32, 30, 46)
	fundoRet.BorderSizePixel = 0
	fundoRet.ClipsDescendants = true
	fundoRet.Parent = retencao
	local cantoFundoRet = Instance.new("UICorner")
	cantoFundoRet.CornerRadius = UDim.new(1, 0)
	cantoFundoRet.Parent = fundoRet
	local barraRet = Instance.new("Frame")
	barraRet.Name = "Fill"
	barraRet.Size = UDim2.fromScale(0, 1)
	barraRet.BackgroundColor3 = Color3.fromRGB(190, 120, 255)
	barraRet.BorderSizePixel = 0
	barraRet.Parent = fundoRet
	local cantoBarraRet = Instance.new("UICorner")
	cantoBarraRet.CornerRadius = UDim.new(1, 0)
	cantoBarraRet.Parent = barraRet
	retencaoTitulo = tituloRet
	retencaoTexto = textoRet
	retencaoBarra = barraRet

	-- Alerta de mochila: entra no lugar do ícone quando passa de 90%.
	local pilhaMochila = lateral:FindFirstChild("PilhaMochila")
	if pilhaMochila and pilhaMochila:IsA("Frame") then
		local alerta = Instance.new("TextLabel")
		alerta.Name = "Alerta"
		alerta.AnchorPoint = Vector2.new(1, 0.5)
		alerta.Position = UDim2.new(1, -8, 0.5, 0)
		alerta.Size = UDim2.new(0, 26, 0, 20)
		alerta.BackgroundTransparency = 1
		alerta.Text = "⚠"
		alerta.TextColor3 = Color3.fromRGB(255, 110, 110)
		alerta.Font = Enum.Font.GothamBlack
		alerta.TextSize = 12
		alerta.TextXAlignment = Enum.TextXAlignment.Right
		alerta.Visible = false
		alerta.Parent = pilhaMochila
		alertaMochila = alerta
	end

	-- Banner de marco: frame escuro com filete dourado, logo abaixo da barra superior.
	local banner = Instance.new("Frame")
	banner.Name = "Anuncio"
	-- Altura automática + quebra de linha: nunca trunca nem encosta na Guia.
	banner.Size = UDim2.new(0, 420, 0, 0)
	banner.AutomaticSize = Enum.AutomaticSize.Y
	banner.Position = UDim2.new(0.5, 0, 0, 112)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.BackgroundColor3 = UiTheme.Fundo
	banner.BackgroundTransparency = 0.08
	banner.BorderSizePixel = 0
	banner.Visible = false
	banner.Parent = gui
	-- Largura limitada: em telas largas encolhe e nunca invade a PlayerList.
	local limiteBanner = Instance.new("UISizeConstraint")
	limiteBanner.MaxSize = Vector2.new(420, 84)
	limiteBanner.MinSize = Vector2.new(220, 34)
	limiteBanner.Parent = banner
	local cantoBanner = Instance.new("UICorner")
	cantoBanner.CornerRadius = UDim.new(0, 10)
	cantoBanner.Parent = banner
	local bordaBanner = Instance.new("UIStroke")
	bordaBanner.Color = UiTheme.Dourado
	bordaBanner.Thickness = 2
	bordaBanner.Transparency = 0.2
	bordaBanner.Parent = banner
	local fileteBanner = Instance.new("Frame")
	fileteBanner.Name = "FileteDourado"
	fileteBanner.Size = UDim2.new(1, 0, 0, 2)
	fileteBanner.Position = UDim2.new(0, 0, 1, -2)
	fileteBanner.BackgroundColor3 = UiTheme.Dourado
	fileteBanner.BorderSizePixel = 0
	fileteBanner.Parent = banner
	-- Texto com quebra real: o banner cresce em linhas completas, sem reticências.
	local textoBanner = Instance.new("TextLabel")
	textoBanner.Name = "Texto"
	textoBanner.Size = UDim2.new(1, -24, 0, 0)
	textoBanner.AutomaticSize = Enum.AutomaticSize.Y
	textoBanner.Position = UDim2.new(0, 12, 0, 6)
	textoBanner.BackgroundTransparency = 1
	textoBanner.Text = ""
	textoBanner.TextColor3 = UiTheme.Dourado
	textoBanner.TextWrapped = true
	textoBanner.TextScaled = false
	textoBanner.TextSize = 15
	textoBanner.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	textoBanner.TextStrokeTransparency = 0.25
	textoBanner:SetAttribute("Contorno", true)
	textoBanner.TextXAlignment = Enum.TextXAlignment.Center
	textoBanner.TextYAlignment = Enum.TextYAlignment.Center
	textoBanner.Font = Enum.Font.GothamBold
	textoBanner.Parent = banner

	-- Alerta único do topo-centro: todos os bloqueios passam por aqui.
	AlertPopupController.criar(gui)

	-- B2/B8: exatamente 5 botões principais (badges reais) + atalhos legados compactos.
	-- Zonas livres mobile: inferior esquerdo ~170x170 e inferior direito ~150x150 (jump).
	local botoes = Instance.new("Frame")
	botoes.Name = "Botoes"
	botoes.BackgroundTransparency = 1
	botoes.AnchorPoint = Vector2.new(1, 1)
	-- Largura real: 3*114 + 2*6 = 354. Altura: 50 + 4 + 50 + 6 + (32*2 + 6) = 182.
	botoes.Size = UDim2.new(0, 354, 0, 182)
	-- Posição base segura; aplicarLayoutResponsivo() recalcula por viewport/touch.
	botoes.Position = UDim2.new(1, -16, 1, -10)
	botoes.ZIndex = 2
	botoes.Parent = gui
	local limiteBotoes = Instance.new("UISizeConstraint")
	limiteBotoes.MaxSize = Vector2.new(360, 200)
	limiteBotoes.MinSize = Vector2.new(260, 150)
	limiteBotoes.Parent = botoes
	local escalaBotoes = Instance.new("UIScale")
	escalaBotoes.Scale = 1
	escalaBotoes.Parent = botoes

	local function cardAcao(
		nome: string,
		texto: string,
		pos: UDim2,
		tamanho: UDim2,
		cor: Color3,
		clique: () -> ()
	): TextButton
		local b = Instance.new("TextButton")
		b.Name = nome
		b.Size = tamanho
		b.Position = pos
		b.BackgroundColor3 = cor
		b.Text = ""
		b.AutoButtonColor = true
		b.ZIndex = 3
		b.Parent = botoes
		local canto = Instance.new("UICorner")
		canto.CornerRadius = UDim.new(0, 12)
		canto.Parent = b
		local borda = Instance.new("UIStroke")
		borda.Color = Color3.fromRGB(12, 14, 20)
		borda.Thickness = 2.4
		borda.Transparency = 0.1
		borda.Parent = b
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(cor:Lerp(Color3.new(1, 1, 1), 0.22), cor)
		grad.Rotation = 90
		grad.Parent = b
		local tx = Instance.new("TextLabel")
		tx.Name = "Rotulo"
		tx.BackgroundTransparency = 1
		tx.AnchorPoint = Vector2.new(0, 0.5)
		tx.Position = UDim2.new(0, 8, 0.5, 0)
		tx.Size = UDim2.new(1, -16, 0, 30)
		tx.Text = texto
		tx.Font = Enum.Font.GothamBlack
		ajustarLinhaUnica(tx, texto, Enum.Font.GothamBlack, math.max(40, tamanho.X.Offset - 20), 19, 11)
		tx.TextColor3 = Color3.new(1, 1, 1)
		tx.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
		tx.TextStrokeTransparency = 0.15
		tx:SetAttribute("Contorno", true)
		tx.TextXAlignment = Enum.TextXAlignment.Center
		tx.TextTruncate = Enum.TextTruncate.None
		tx.ZIndex = 4
		tx.Parent = b
		-- Badge: invisível por padrão; só aparece com alerta real (nunca nome do botão).
		local badge = Instance.new("TextLabel")
		badge.Name = "Badge"
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, -6, 0, 4)
		badge.AutomaticSize = Enum.AutomaticSize.X
		badge.Size = UDim2.new(0, 0, 0, 19)
		badge.BackgroundColor3 = Color3.fromRGB(220, 56, 72)
		badge.BackgroundTransparency = 0
		badge.Text = ""
		badge.TextColor3 = Color3.new(1, 1, 1)
		badge.TextSize = 12
		badge.Font = Enum.Font.GothamBlack
		badge.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
		badge.TextStrokeTransparency = 0.2
		badge.TextYAlignment = Enum.TextYAlignment.Center
		badge.Visible = false
		badge.ZIndex = 5
		badge.Parent = b
		local cBadge = Instance.new("UICorner")
		cBadge.CornerRadius = UDim.new(1, 0)
		cBadge.Parent = badge
		local pBadge = Instance.new("UIPadding")
		pBadge.PaddingLeft = UDim.new(0, 6)
		pBadge.PaddingRight = UDim.new(0, 6)
		pBadge.Parent = badge
		local stBadge = Instance.new("UIStroke")
		stBadge.Color = Color3.fromRGB(15, 15, 20)
		stBadge.Thickness = 1
		stBadge.Parent = badge
		b.MouseButton1Click:Connect(clique)
		return b
	end

	-- 5 botoes principais: Pets / Loja / Diario / Pocoes / Roleta da Sorte.
	-- Linha 1: 114 + 6 + 114 + 6 + 114 = 354. Linha 2: 114 + 6 + 234 = 354 (mesma largura total).
	cardAcao("BtPets", "Pets", UDim2.new(0, 0, 0, 0), UDim2.new(0, 114, 0, 54), Color3.fromRGB(72, 188, 112), function()
		Hud.alternar("Pets")
	end)
	cardAcao(
		"BtLoja",
		"Loja",
		UDim2.new(0, 120, 0, 0),
		UDim2.new(0, 114, 0, 54),
		Color3.fromRGB(232, 166, 42),
		function()
			Hud.alternar("Loja")
		end
	)
	cardAcao(
		"BtMissoes",
		"Diário",
		UDim2.new(0, 240, 0, 0),
		UDim2.new(0, 114, 0, 54),
		Color3.fromRGB(226, 92, 128),
		function()
			Hud.alternar("Diario")
		end
	)
	cardAcao(
		"BtPocoes",
		"Poções",
		UDim2.new(0, 0, 0, 54),
		UDim2.new(0, 114, 0, 54),
		Color3.fromRGB(74, 142, 226),
		function()
			-- Fluxo unico: abre Loja na aba Pocoes.
			Hud.alternar("Pocoes")
		end
	)
	local btRoleta = cardAcao(
		"BtRoleta",
		"Roleta da Sorte",
		UDim2.new(0, 120, 0, 54),
		UDim2.new(0, 234, 0, 54),
		Color3.fromRGB(255, 170, 90),
		function()
			Hud.alternar("Roleta")
		end
	)
	local gradRoleta = btRoleta:FindFirstChildOfClass("UIGradient")
	if gradRoleta then
		gradRoleta.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 120)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 196, 64)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 180, 255)),
		})
	end
	-- Título alinhado à esquerda: o selo ocupa o canto superior direito sem espremer.
	local rotuloRoleta = btRoleta:FindFirstChild("Rotulo")
	if rotuloRoleta and rotuloRoleta:IsA("TextLabel") then
		rotuloRoleta.AnchorPoint = Vector2.new(0, 0.5)
		rotuloRoleta.Position = UDim2.new(0, 12, 0.5, 0)
		rotuloRoleta.Size = UDim2.new(1, -80, 0, 30)
		rotuloRoleta.TextXAlignment = Enum.TextXAlignment.Left
		ajustarLinhaUnica(rotuloRoleta, rotuloRoleta.Text, Enum.Font.GothamBlack, 144, 16, 11)
	end
	-- Selo "GRÁTIS!" no canto superior direito, dentro do botão e longe do título.
	local seloGratis = Instance.new("TextLabel")
	seloGratis.Name = "Gratis"
	seloGratis.AnchorPoint = Vector2.new(1, 0)
	seloGratis.Position = UDim2.new(1, -6, 0, 3)
	seloGratis.AutomaticSize = Enum.AutomaticSize.X
	seloGratis.Size = UDim2.new(0, 0, 0, 18)
	seloGratis.BackgroundColor3 = Color3.fromRGB(34, 160, 88)
	seloGratis.Text = "GRÁTIS!"
	seloGratis.TextSize = 12
	seloGratis.Font = Enum.Font.GothamBold
	seloGratis.TextColor3 = Color3.new(1, 1, 1)
	seloGratis.TextStrokeColor3 = Color3.fromRGB(8, 40, 20)
	seloGratis.TextStrokeTransparency = 0.5
	seloGratis.Visible = false
	seloGratis.ZIndex = 5
	seloGratis.Parent = btRoleta
	local cantoBadgeRoleta = Instance.new("UICorner")
	cantoBadgeRoleta.CornerRadius = UDim.new(1, 0)
	cantoBadgeRoleta.Parent = seloGratis
	local padSelo = Instance.new("UIPadding")
	padSelo.PaddingLeft = UDim.new(0, 5)
	padSelo.PaddingRight = UDim.new(0, 5)
	padSelo.Parent = seloGratis
	local bordaSelo = Instance.new("UIStroke")
	bordaSelo.Color = Color3.fromRGB(12, 60, 30)
	bordaSelo.Thickness = 1.5
	bordaSelo.Parent = seloGratis
	-- Pulso só nasce quando o selo fica visível e acionável (Hud.atualizar/relógio).
	UiTheme.pulsar(seloGratis, false, 1.08)

	-- Atalhos legados compactos (mantidos funcionais; fora da contagem dos 5 principais).
	local linhaLegado = Instance.new("Frame")
	linhaLegado.Name = "Legado"
	linhaLegado.BackgroundTransparency = 1
	linhaLegado.Position = UDim2.new(0, 0, 0, 110)
	linhaLegado.Size = UDim2.new(1, 0, 0, 72)
	linhaLegado.Parent = botoes
	local layoutLegado = Instance.new("UIGridLayout")
	-- 3 colunas x 2 linhas = 6 botões, alinhado à largura dos 3 cards superiores (114*3 + 6*2 = 354).
	layoutLegado.CellSize = UDim2.new(0, 114, 0, 32)
	layoutLegado.CellPadding = UDim2.new(0, 6, 0, 6)
	layoutLegado.SortOrder = Enum.SortOrder.LayoutOrder
	layoutLegado.FillDirectionMaxCells = 3
	layoutLegado.Parent = linhaLegado

	-- 5 botões menores: 14 px branco puro com contorno escuro simétrico (sem borrar).
	local function botaoLegado(nome: string, texto: string, ordem: number, cor: Color3, acao: () -> ())
		local b = Instance.new("TextButton")
		b.Name = nome
		b.LayoutOrder = ordem
		b.BackgroundColor3 = cor
		b.Text = texto
		b.TextSize = 16
		b.Font = Enum.Font.GothamBold
		b.TextColor3 = Color3.new(1, 1, 1)
		b.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
		b.TextStrokeTransparency = 0.12
		b.AutoButtonColor = false
		-- Linha única medida: mini-botões cabem inteiros no desktop e no mobile.
		ajustarLinhaUnica(b, texto, Enum.Font.GothamBold, 104, 18, 11)
		b.TextTruncate = Enum.TextTruncate.None
		b.ZIndex = 3
		b.Parent = linhaLegado
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = b
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(8, 10, 16)
		st.Thickness = 2
		st.Transparency = 0.05
		st.Parent = b
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 3)
		pad.PaddingRight = UDim.new(0, 3)
		pad.Parent = b
		b.MouseButton1Click:Connect(acao)
		UiTheme.microInteracao(b, cor)
		return b
	end

	botaoLegado("BtPresentes", "Presentes", 1, Color3.fromRGB(48, 162, 102), function()
		Hud.alternar("Presentes")
	end)
	botaoLegado("BtCodigos", "Códigos", 2, Color3.fromRGB(58, 118, 214), function()
		Hud.alternar("CodigosHub")
	end)
	local _btTempo = botaoLegado("BtTempo", "Tempo", 3, Color3.fromRGB(72, 106, 166), function()
		Hud.alternar("Presentes")
	end)
	botaoLegado("BtConfig", "Config", 4, Color3.fromRGB(104, 116, 146), function()
		Hud.alternar("Config")
	end)

	botaoLegado("BtRunas", "Runas", 6, Color3.fromRGB(132, 92, 224), function()
		Hud.alternar("Runas")
	end)

	local btVender = botaoLegado("BtVenderAgora", rotuloVenda(), 5, Color3.fromRGB(26, 148, 84), function()
		if passesOwned.MestreForja then
			monetCmd:FireServer("VenderAgora")
			piscarVenda()
		else
			pcall(function()
				MarketplaceService:PromptGamePassPurchase(
					Players.LocalPlayer,
					MonetizationConfig.PorChave.MestreForja.GamePassId
				)
			end)
			Hud.aviso(string.format("Mestre da Forja - %d Robux", precoMestreForja()))
		end
	end)
	btVender.TextColor3 = Color3.new(1, 1, 1)
	btVender.TextStrokeColor3 = Color3.fromRGB(8, 22, 12)
	btVender.TextStrokeTransparency = 0.15
	btVender.BackgroundColor3 = Color3.fromRGB(26, 148, 84)
	ajustarLinhaUnica(btVender, btVender.Text, Enum.Font.GothamBlack, 104, 16, 11)
	local padVender = btVender:FindFirstChildOfClass("UIPadding")
	if padVender then
		padVender.PaddingLeft = UDim.new(0, 4)
		padVender.PaddingRight = UDim.new(0, 4)
	end
	botaoVenderAgora = btVender

	-- Admin: botão no canto superior esquerdo, longe da PlayerList e da Hotbar.
	local btAdmin = botao(gui, "BtAdmin", "ADM", UDim2.new(0, 12, 0, 118), function()
		Hud.alternar("Admin")
	end, UDim2.new(0, 88, 0, 32), UiTheme.Roxo)
	-- B8: canto seguro, oculto por padrão (sem flash para não-admin).
	btAdmin.Visible = false
	btAdmin.AnchorPoint = Vector2.new(0, 0)
	btAdmin.Position = UDim2.new(0, 12, 0, 118)
	btAdmin.Size = UDim2.new(0, 72, 0, 28)
	btAdmin.ZIndex = 4
	local limiteAdminBtn = btAdmin:FindFirstChildOfClass("UITextSizeConstraint")
	if limiteAdminBtn then
		limiteAdminBtn.MinTextSize = 12
		limiteAdminBtn.MaxTextSize = 22
	end

	-- Pets: grade de cards com retrato, raridade e multiplicador.
	local pets = janela("JanelaPets", UDim2.fromScale(0.76, 0.80))

	local cabecalho = Instance.new("Frame")
	cabecalho.Name = "Cabecalho"
	cabecalho.Size = UDim2.new(1, 0, 0, 60)
	cabecalho.Position = UDim2.new(0, 0, 0, 0)
	cabecalho.BackgroundTransparency = 1
	cabecalho.ZIndex = 3
	cabecalho.Parent = pets
	local tituloPets = Instance.new("TextLabel")
	tituloPets.Name = "TituloPets"
	tituloPets.Size = UDim2.new(0, 240, 0, 28)
	tituloPets.Position = UDim2.new(0, 16, 0, 4)
	tituloPets.BackgroundTransparency = 1
	tituloPets.Text = "SEUS PETS"
	tituloPets.TextColor3 = UiTheme.Texto
	tituloPets.Font = Enum.Font.GothamBold
	tituloPets.TextXAlignment = Enum.TextXAlignment.Left
	tituloPets.ZIndex = 3
	tituloPets.Parent = cabecalho
	ajustarTexto(tituloPets, 16, 24)
	local equipadosPets = Instance.new("TextLabel")
	equipadosPets.Name = "Equipados"
	equipadosPets.Size = UDim2.new(0, 170, 0, 20)
	equipadosPets.Position = UDim2.new(0, 16, 0, 34)
	equipadosPets.BackgroundTransparency = 1
	equipadosPets.Text = "Equipados: 0 / 0"
	equipadosPets.TextColor3 = UiTheme.Dourado
	equipadosPets.Font = UiTheme.Corpo
	equipadosPets.TextXAlignment = Enum.TextXAlignment.Left
	equipadosPets.ZIndex = 3
	equipadosPets.Parent = cabecalho
	ajustarTexto(equipadosPets, 12, 15)
	local inventarioPets = Instance.new("TextLabel")
	inventarioPets.Name = "Inventario"
	inventarioPets.Size = UDim2.new(0, 170, 0, 20)
	inventarioPets.Position = UDim2.new(0, 192, 0, 34)
	inventarioPets.BackgroundTransparency = 1
	inventarioPets.Text = "Inventário: 0 pets"
	inventarioPets.TextColor3 = Color3.fromRGB(170, 180, 196)
	inventarioPets.Font = UiTheme.Corpo
	inventarioPets.TextXAlignment = Enum.TextXAlignment.Left
	inventarioPets.ZIndex = 3
	inventarioPets.Parent = cabecalho
	ajustarTexto(inventarioPets, 12, 15)

	-- Filtro de pets (F7): ciclo Todos -> raridades -> Equipados, sem ocupar o rodapé.
	local btFiltroPets = Instance.new("TextButton")
	btFiltroPets.Name = "BtFiltroPets"
	-- Linha do título, à esquerda do ChipSaldo: não colide no modal estreito (667x375).
	btFiltroPets.Position = UDim2.new(0, 268, 0, 6)
	-- Largura maior + piso 12 px: "Filtro: Lendario" e "Filtro: Equip." cabem inteiros.
	btFiltroPets.Size = UDim2.new(0, 150, 0, 24)
	btFiltroPets.BackgroundColor3 = Color3.fromRGB(46, 64, 96)
	btFiltroPets.BorderSizePixel = 0
	btFiltroPets.Text = textoFiltroPet()
	btFiltroPets.TextColor3 = Color3.new(1, 1, 1)
	btFiltroPets.TextTruncate = Enum.TextTruncate.None
	ajustarLinhaUnica(btFiltroPets, btFiltroPets.Text, Enum.Font.GothamBold, 138, 14, 10)
	btFiltroPets.AutoButtonColor = true
	btFiltroPets.ZIndex = 4
	btFiltroPets.Parent = cabecalho
	local cantoFiltro = Instance.new("UICorner")
	cantoFiltro.CornerRadius = UDim.new(0, 6)
	cantoFiltro.Parent = btFiltroPets
	local bordaFiltro = Instance.new("UIStroke")
	bordaFiltro.Color = Color3.fromRGB(120, 170, 240)
	bordaFiltro.Thickness = 1
	bordaFiltro.Transparency = 0.25
	bordaFiltro.Parent = btFiltroPets
	btFiltroPets.MouseButton1Click:Connect(function()
		local proximo = "Todos"
		for i, opcao in ipairs(FILTROS_PET) do
			if opcao == filtroPetAtual then
				proximo = FILTROS_PET[(i % #FILTROS_PET) + 1]
				break
			end
		end
		filtroPetAtual = proximo
		btFiltroPets.Text = textoFiltroPet()
		ajustarLinhaUnica(btFiltroPets, btFiltroPets.Text, Enum.Font.GothamBold, 138, 14, 10)
		SfxPlayer.tocar("ui_click")
		-- Atualiza a grade na hora, sem esperar o próximo Estado do servidor.
		if estadoAtual.Ouro ~= nil then
			task.defer(function()
				pcall(Hud.atualizar, estadoAtual)
			end)
		end
	end)

	-- Painel detalhe unico (B1): 1 ViewportFrame 3D rotativo (260x220).
	local detalhe = Instance.new("Frame")
	detalhe.Name = "Detalhe"
	detalhe.AnchorPoint = Vector2.new(1, 0)
	detalhe.Position = UDim2.new(1, -12, 0, 60)
	detalhe.Size = UDim2.new(0, 280, 1, -132)
	detalhe.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
	detalhe.BorderSizePixel = 0
	detalhe.ZIndex = 2
	detalhe.Parent = pets
	local cantoDetalhe = Instance.new("UICorner")
	cantoDetalhe.CornerRadius = UDim.new(0, 10)
	cantoDetalhe.Parent = detalhe
	local bordaDetalhe = Instance.new("UIStroke")
	bordaDetalhe.Color = UiTheme.Dourado
	bordaDetalhe.Thickness = 1
	bordaDetalhe.Parent = detalhe

	local vpDetalhe = Instance.new("ViewportFrame")
	vpDetalhe.Name = "Viewport"
	vpDetalhe.Size = UDim2.fromOffset(232, 132)
	vpDetalhe.Position = UDim2.new(0.5, -116, 0, 6)
	vpDetalhe.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	vpDetalhe.BorderSizePixel = 0
	vpDetalhe.ZIndex = 3
	vpDetalhe.Parent = detalhe
	local cantoVp = Instance.new("UICorner")
	cantoVp.CornerRadius = UDim.new(0, 8)
	cantoVp.Parent = vpDetalhe

	local nomeDetalhe = rotulo(detalhe, "Nome", "Selecione um pet", UDim2.new(0, 12, 0, 140), UiTheme.Texto, 18)
	nomeDetalhe.Size = UDim2.new(1, -24, 0, 22)
	nomeDetalhe.Font = Enum.Font.GothamBold
	nomeDetalhe.TextTruncate = Enum.TextTruncate.AtEnd
	nomeDetalhe.ZIndex = 3
	local rarDetalhe =
		rotulo(detalhe, "Raridade", "Detalhes aparecem aqui", UDim2.new(0, 12, 0, 163), UiTheme.Dourado, 13)
	rarDetalhe.Size = UDim2.new(1, -24, 0, 15)
	rarDetalhe.Font = Enum.Font.GothamBold
	rarDetalhe.TextTruncate = Enum.TextTruncate.AtEnd
	rarDetalhe.ZIndex = 3
	rarDetalhe:SetAttribute("SemIconeTexto", true)
	local multDetalhe = rotulo(detalhe, "Multiplicador", "", UDim2.new(0, 12, 0, 179), UiTheme.Dourado, 14)
	multDetalhe.Size = UDim2.new(1, -24, 0, 16)
	multDetalhe.Font = Enum.Font.GothamBold
	multDetalhe.ZIndex = 3
	local statusDetalhe = rotulo(detalhe, "Status", "", UDim2.new(0, 12, 0, 196), Color3.fromRGB(200, 208, 224), 13)
	statusDetalhe.Size = UDim2.new(1, -24, 0, 15)
	statusDetalhe.ZIndex = 3
	local dicaDetalhe = rotulo(
		detalhe,
		"Dica",
		"Clique no card para equipar ou desequipar. O quadrado seleciona vários.",
		UDim2.new(0, 12, 1, -42),
		Color3.fromRGB(200, 208, 224),
		12
	)
	dicaDetalhe.AnchorPoint = Vector2.new(0, 1)
	dicaDetalhe.Position = UDim2.new(0, 12, 1, -42)
	dicaDetalhe.Size = UDim2.new(1, -24, 0, 32)
	dicaDetalhe.TextSize = 13
	dicaDetalhe.TextWrapped = true
	dicaDetalhe.TextYAlignment = Enum.TextYAlignment.Top
	dicaDetalhe.ZIndex = 4

	-- Atalho direto para a Fusão no espaço abaixo do preview 3D.
	local btFusaoDetalhe = UiTheme.botao({
		pai = detalhe,
		nome = "BtFusao",
		texto = "ABRIR FUSÃO",
		posicao = UDim2.new(0, 12, 1, -8),
		tamanho = UDim2.new(1, -24, 0, 30),
		cor = Color3.fromRGB(255, 150, 60),
		clique = function()
			Hud.alternar("Fusao")
		end,
		raio = 8,
		fonte = Enum.Font.GothamBold,
		tamanhoTexto = 13,
		minTexto = 12,
	})
	btFusaoDetalhe.AnchorPoint = Vector2.new(0, 1)
	btFusaoDetalhe.Position = UDim2.new(0, 12, 1, -8)
	btFusaoDetalhe.ZIndex = 5
	-- F10: o detalhe reflui sozinho quando o modal muda de tamanho (mobile/desktop).
	detalhe:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		ajustarLayoutDetalhePet(detalhe)
	end)
	ajustarLayoutDetalhePet(detalhe)

	-- Grade rolavel de cards leves (sem ViewportFrame por item).
	local lista = Instance.new("ScrollingFrame")
	lista.Name = "Lista"
	lista.Size = UDim2.new(1, -316, 1, -142)
	lista.Position = UDim2.new(0, 12, 0, 60)
	lista.ScrollBarThickness = 6
	lista.ScrollBarImageColor3 = UiTheme.Dourado
	lista.BackgroundColor3 = UiTheme.Cartao
	lista.BackgroundTransparency = 0.15
	lista.BorderSizePixel = 0
	lista.ZIndex = 1
	lista.CanvasSize = UDim2.new(0, 0, 0, 0)
	lista.AutomaticCanvasSize = Enum.AutomaticSize.Y
	lista.ScrollingDirection = Enum.ScrollingDirection.Y
	lista.Parent = pets
	local gradePets = Instance.new("UIGridLayout")
	gradePets.Name = "Grade"
	gradePets.CellSize = UDim2.new(0, 188, 0, 108)
	gradePets.CellPadding = UDim2.new(0, 12, 0, 12)
	gradePets.SortOrder = Enum.SortOrder.LayoutOrder
	gradePets.Parent = lista

	-- Estado vazio do modal: ocupa a área da lista e dá o próximo passo ao jogador.
	local vazioPets = Instance.new("Frame")
	vazioPets.Name = "Vazio"
	-- Sem pets a coluna de detalhe fica oculta: o vazio usa a largura toda do modal.
	vazioPets.Size = UDim2.new(1, -24, 1, -142)
	vazioPets.Position = UDim2.new(0, 12, 0, 60)
	vazioPets.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
	vazioPets.BackgroundTransparency = 0.1
	vazioPets.BorderSizePixel = 0
	vazioPets.Visible = false
	vazioPets.ZIndex = 6
	vazioPets.Parent = pets
	local cantoVazioPets = Instance.new("UICorner")
	cantoVazioPets.CornerRadius = UDim.new(0, 12)
	cantoVazioPets.Parent = vazioPets
	local bordaVazioPets = Instance.new("UIStroke")
	bordaVazioPets.Color = Color3.fromRGB(70, 88, 120)
	bordaVazioPets.Thickness = 1.2
	bordaVazioPets.Transparency = 0.35
	bordaVazioPets.Parent = vazioPets
	local medalhaoVazio = Instance.new("Frame")
	medalhaoVazio.Name = "Medalhao"
	medalhaoVazio.AnchorPoint = Vector2.new(0.5, 0)
	-- Conteúdo centralizado verticalmente no painel vazio (altura ~423 px).
	medalhaoVazio.Position = UDim2.new(0.5, 0, 0, 90)
	medalhaoVazio.Size = UDim2.fromOffset(92, 92)
	medalhaoVazio.BackgroundColor3 = Color3.fromRGB(34, 44, 68)
	medalhaoVazio.BorderSizePixel = 0
	medalhaoVazio.ZIndex = 7
	medalhaoVazio.Parent = vazioPets
	local cantoMedalhao = Instance.new("UICorner")
	cantoMedalhao.CornerRadius = UDim.new(1, 0)
	cantoMedalhao.Parent = medalhaoVazio
	local bordaMedalhao = Instance.new("UIStroke")
	bordaMedalhao.Color = UiTheme.Dourado
	bordaMedalhao.Thickness = 2
	bordaMedalhao.Parent = medalhaoVazio
	local urlPet = IconsConfig.url("BtnPets")
	if urlPet ~= "" then
		local imgPet = Instance.new("ImageLabel")
		imgPet.Name = "Icone"
		imgPet.AnchorPoint = Vector2.new(0.5, 0.5)
		imgPet.Position = UDim2.fromScale(0.5, 0.5)
		imgPet.Size = UDim2.fromOffset(64, 64)
		imgPet.BackgroundTransparency = 1
		imgPet.Image = urlPet
		imgPet.ImageColor3 = Color3.new(1, 1, 1)
		imgPet.ZIndex = 8
		imgPet.Parent = medalhaoVazio
	else
		local letraPet = Instance.new("TextLabel")
		letraPet.Name = "Icone"
		letraPet.Size = UDim2.fromScale(1, 1)
		letraPet.BackgroundTransparency = 1
		letraPet.Text = "P"
		letraPet.TextColor3 = UiTheme.Dourado
		letraPet.Font = Enum.Font.GothamBlack
		letraPet.TextScaled = true
		letraPet.ZIndex = 8
		letraPet.Parent = medalhaoVazio
		local limLetra = Instance.new("UITextSizeConstraint")
		limLetra.MinTextSize = 18
		limLetra.MaxTextSize = 44
		limLetra.Parent = letraPet
	end
	local tituloVazioPets = Instance.new("TextLabel")
	tituloVazioPets.Name = "Titulo"
	tituloVazioPets.Size = UDim2.new(1, -32, 0, 28)
	tituloVazioPets.Position = UDim2.new(0, 16, 0, 198)
	tituloVazioPets.BackgroundTransparency = 1
	tituloVazioPets.Text = "Nenhum pet por aqui ainda"
	tituloVazioPets.TextColor3 = Color3.new(1, 1, 1)
	tituloVazioPets.Font = Enum.Font.GothamBold
	tituloVazioPets.TextSize = 20
	tituloVazioPets.ZIndex = 7
	tituloVazioPets.Parent = vazioPets
	local textoVazioPets = Instance.new("TextLabel")
	textoVazioPets.Name = "Texto"
	textoVazioPets.Size = UDim2.new(1, -48, 0, 46)
	textoVazioPets.Position = UDim2.new(0, 24, 0, 230)
	textoVazioPets.BackgroundTransparency = 1
	textoVazioPets.Text =
		"Abra um ovo no mapa para conseguir seu primeiro pet.\nDepois equipe-o e junte trios na fusão."
	textoVazioPets.TextColor3 = Color3.fromRGB(200, 210, 226)
	textoVazioPets.Font = UiTheme.Corpo
	textoVazioPets.TextSize = 14
	textoVazioPets.TextWrapped = true
	textoVazioPets.ZIndex = 7
	textoVazioPets.Parent = vazioPets
	local ctaVazioPets = UiTheme.botao({
		pai = vazioPets,
		nome = "Cta",
		texto = "ONDE ABRIR OVOS?",
		posicao = UDim2.new(0.5, 0, 0, 292),
		tamanho = UDim2.fromOffset(230, 42),
		cor = UiTheme.acao,
		clique = function()
			Hud.alternar("Nada")
			Hud.aviso("Siga a placa de ovos no mapa e interaja com o Ovo de Pedra.")
		end,
		raio = 10,
		fonte = Enum.Font.GothamBold,
		tamanhoTexto = 15,
		minTexto = 12,
	})
	ctaVazioPets.AnchorPoint = Vector2.new(0.5, 0)
	ctaVazioPets.Position = UDim2.new(0.5, 0, 0, 292)
	ctaVazioPets.ZIndex = 8
	local fundoCtaVazio = ctaVazioPets:FindFirstChild("Fundo")
	if fundoCtaVazio and fundoCtaVazio:IsA("GuiObject") then
		fundoCtaVazio.ZIndex = 7
	end

	-- Rodapé ancorado embaixo: três ações lado a lado, dentro da moldura.
	local rodape = Instance.new("Frame")
	rodape.Name = "Rodape"
	rodape.Size = UDim2.new(1, -24, 0, 54)
	rodape.Position = UDim2.new(0, 12, 1, -66)
	rodape.BackgroundTransparency = 1
	rodape.ZIndex = 3
	rodape.Parent = pets
	local btMelhores = botao(rodape, "Melhores", "Equipar Melhores", UDim2.new(0, 0, 0, 6), function()
		evento:FireServer("Pet", { Acao = "Melhores" })
	end, UDim2.new(0.3333, -8, 0, 42), UiTheme.Dourado)
	local btDesequipar = botao(rodape, "DesequiparTodos", "Desequipar Todos", UDim2.new(0.3333, 4, 0, 6), function()
		evento:FireServer("Pet", { Acao = "DesequiparTodos" })
	end, UDim2.new(0.3333, -8, 0, 42))
	local btExcluir: TextButton
	btExcluir = botao(rodape, "ExcluirSelecionados", "Excluir Selecionados", UDim2.new(0.6666, 8, 0, 6), function()
		local nomes: { string } = {}
		for chave, marcado in pairs(selecionado) do
			if marcado then
				nomes[#nomes + 1] = chave
			end
		end
		if #nomes == 0 then
			Hud.aviso("Selecione um pet")
			return
		end
		table.sort(nomes)
		local assinatura = table.concat(nomes, "|")
		local confirmado = os.clock() <= confirmarExclusaoAte
			and assinatura == table.concat(confirmarExclusaoNomes, "|")
		if not confirmado then
			-- Confirmação dupla: primeiro clique arma por 4 s, segundo exclui.
			confirmarExclusaoNomes = nomes
			confirmarExclusaoAte = os.clock() + 4
			confirmarExclusaoToken += 1
			local meuToken = confirmarExclusaoToken
			btExcluir.Text = "Confirmar exclusão (" .. #nomes .. ")?"
			Hud.aviso("Clique novamente para confirmar a exclusão.")
			task.delay(4, function()
				if meuToken == confirmarExclusaoToken and btExcluir.Parent then
					btExcluir.Text = "Excluir Selecionados"
					confirmarExclusaoNomes = {}
					confirmarExclusaoAte = 0
				end
			end)
			return
		end
		confirmarExclusaoToken += 1
		confirmarExclusaoNomes = {}
		confirmarExclusaoAte = 0
		btExcluir.Text = "Excluir Selecionados"
		-- Limpa a seleção local: o servidor confirma a exclusão e reenvia o estado.
		selecionado = {}
		evento:FireServer("Pet", { Acao = "ExcluirSelecionados", Nomes = nomes })
	end, UDim2.new(0.3333, -8, 0, 42), Color3.fromRGB(196, 62, 74))
	-- Teto 20 px: os três rótulos longos cabem com folga lateral no rodapé.
	for _, btRodape in ipairs({ btMelhores, btDesequipar, btExcluir }) do
		local limRodape = btRodape:FindFirstChildOfClass("UITextSizeConstraint")
		if limRodape then
			limRodape.MinTextSize = 12
			limRodape.MaxTextSize = 20
		end
	end

	-- Máquina de Fusão: janela própria, alimentada pelo mesmo inventário.
	local fusao = janela("JanelaFusao", UDim2.new(0, 420, 0, 430))
	local tituloFusao = rotulo(fusao, "Titulo", "FUSÃO", UDim2.new(0, 14, 0, 8), UiTheme.Dourado, 18)
	tituloFusao.Size = UDim2.new(1, -56, 0, 26)
	tituloFusao.Font = Enum.Font.GothamBold
	tituloFusao.TextXAlignment = Enum.TextXAlignment.Left
	-- Receita explícita: três slots de entrada, seta, resultado e multiplicadores.
	local receita = Instance.new("Frame")
	receita.Name = "Receita"
	receita.Size = UDim2.new(1, -20, 0, 96)
	receita.Position = UDim2.new(0, 10, 0, 44)
	receita.BackgroundColor3 = Color3.fromRGB(22, 18, 44)
	receita.BorderSizePixel = 0
	receita.ZIndex = 2
	receita.Parent = fusao
	local cantoReceita = Instance.new("UICorner")
	cantoReceita.CornerRadius = UDim.new(0, 12)
	cantoReceita.Parent = receita
	local bordaReceita = Instance.new("UIStroke")
	bordaReceita.Color = Color3.fromRGB(96, 68, 178)
	bordaReceita.Thickness = 1.4
	bordaReceita.Parent = receita
	linhaReceita(
		receita,
		14,
		"Normal",
		"Dourado",
		Config.Fusao.Multiplicadores.Normal,
		Config.Fusao.Multiplicadores.Dourado
	)
	linhaReceita(
		receita,
		54,
		"Dourado",
		"Etereo",
		Config.Fusao.Multiplicadores.Dourado,
		Config.Fusao.Multiplicadores.Etereo
	)
	local listaFusao = Instance.new("ScrollingFrame")
	listaFusao.Name = "Lista"
	listaFusao.Size = UDim2.new(1, -20, 1, -230)
	listaFusao.Position = UDim2.new(0, 10, 0, 150)
	listaFusao.ScrollBarThickness = 5
	listaFusao.ScrollBarImageColor3 = UiTheme.Dourado
	listaFusao.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
	listaFusao.BackgroundTransparency = 0.1
	listaFusao.BorderSizePixel = 0
	listaFusao.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaFusao.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaFusao.ScrollingDirection = Enum.ScrollingDirection.Y
	listaFusao.ZIndex = 2
	listaFusao.Parent = fusao
	local cantoListaFusao = Instance.new("UICorner")
	cantoListaFusao.CornerRadius = UDim.new(0, 10)
	cantoListaFusao.Parent = listaFusao
	local bordaListaFusao = Instance.new("UIStroke")
	bordaListaFusao.Color = Color3.fromRGB(70, 88, 120)
	bordaListaFusao.Thickness = 1
	bordaListaFusao.Transparency = 0.45
	bordaListaFusao.Parent = listaFusao
	local padListaFusao = Instance.new("UIPadding")
	padListaFusao.PaddingTop = UDim.new(0, 10)
	padListaFusao.PaddingBottom = UDim.new(0, 10)
	padListaFusao.PaddingLeft = UDim.new(0, 10)
	padListaFusao.PaddingRight = UDim.new(0, 10)
	padListaFusao.Parent = listaFusao
	local layoutListaFusao = Instance.new("UIListLayout")
	layoutListaFusao.Name = "Layout"
	layoutListaFusao.FillDirection = Enum.FillDirection.Vertical
	layoutListaFusao.SortOrder = Enum.SortOrder.LayoutOrder
	layoutListaFusao.Padding = UDim.new(0, 8)
	layoutListaFusao.Parent = listaFusao

	-- Overlay de vazio: fica por cima da lista quando nenhum trio está pronto.
	local vazioFusao = Instance.new("Frame")
	vazioFusao.Name = "Vazio"
	vazioFusao.Size = UDim2.new(1, -20, 1, -230)
	vazioFusao.Position = UDim2.new(0, 10, 0, 150)
	vazioFusao.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
	vazioFusao.BackgroundTransparency = 0.05
	vazioFusao.BorderSizePixel = 0
	vazioFusao.Visible = false
	vazioFusao.ZIndex = 6
	vazioFusao.Parent = fusao
	local cantoVazioFusao = Instance.new("UICorner")
	cantoVazioFusao.CornerRadius = UDim.new(0, 10)
	cantoVazioFusao.Parent = vazioFusao
	local bordaVazioFusao = Instance.new("UIStroke")
	bordaVazioFusao.Color = Color3.fromRGB(70, 88, 120)
	bordaVazioFusao.Thickness = 1
	bordaVazioFusao.Transparency = 0.45
	bordaVazioFusao.Parent = vazioFusao
	local medalhaoFusao = Instance.new("Frame")
	medalhaoFusao.Name = "Medalhao"
	medalhaoFusao.AnchorPoint = Vector2.new(0.5, 0)
	medalhaoFusao.Position = UDim2.new(0.5, 0, 0, 20)
	medalhaoFusao.Size = UDim2.fromOffset(72, 72)
	medalhaoFusao.BackgroundColor3 = Color3.fromRGB(34, 26, 66)
	medalhaoFusao.BorderSizePixel = 0
	medalhaoFusao.ZIndex = 7
	medalhaoFusao.Parent = vazioFusao
	local cantoMedalhaoFusao = Instance.new("UICorner")
	cantoMedalhaoFusao.CornerRadius = UDim.new(1, 0)
	cantoMedalhaoFusao.Parent = medalhaoFusao
	local bordaMedalhaoFusao = Instance.new("UIStroke")
	bordaMedalhaoFusao.Color = UiTheme.Dourado
	bordaMedalhaoFusao.Thickness = 1.6
	bordaMedalhaoFusao.Parent = medalhaoFusao
	local iconeVazioFusao = Instance.new("TextLabel")
	iconeVazioFusao.Name = "Icone"
	iconeVazioFusao.Size = UDim2.fromScale(1, 1)
	iconeVazioFusao.BackgroundTransparency = 1
	iconeVazioFusao.Text = "◆"
	iconeVazioFusao.TextColor3 = UiTheme.Dourado
	iconeVazioFusao.Font = Enum.Font.GothamBold
	iconeVazioFusao.TextScaled = true
	iconeVazioFusao.ZIndex = 8
	iconeVazioFusao.Parent = medalhaoFusao
	local limIconeVazio = Instance.new("UITextSizeConstraint")
	limIconeVazio.MinTextSize = 18
	limIconeVazio.MaxTextSize = 38
	limIconeVazio.Parent = iconeVazioFusao
	local tituloVazioFusao = Instance.new("TextLabel")
	tituloVazioFusao.Name = "Titulo"
	tituloVazioFusao.Size = UDim2.new(1, -32, 0, 24)
	tituloVazioFusao.Position = UDim2.new(0, 16, 0, 100)
	tituloVazioFusao.BackgroundTransparency = 1
	tituloVazioFusao.Text = "Nenhum trio pronto ainda"
	tituloVazioFusao.TextColor3 = Color3.new(1, 1, 1)
	tituloVazioFusao.Font = Enum.Font.GothamBold
	tituloVazioFusao.TextSize = 17
	tituloVazioFusao.ZIndex = 7
	tituloVazioFusao.Parent = vazioFusao
	local textoVazioFusao = Instance.new("TextLabel")
	textoVazioFusao.Name = "Texto"
	textoVazioFusao.Size = UDim2.new(1, -40, 0, 44)
	textoVazioFusao.Position = UDim2.new(0, 20, 0, 128)
	textoVazioFusao.BackgroundTransparency = 1
	textoVazioFusao.Text = "Abra mais ovos ou junte 3 pets iguais\npara liberar uma fusão."
	textoVazioFusao.TextColor3 = Color3.fromRGB(200, 210, 226)
	textoVazioFusao.Font = UiTheme.Corpo
	textoVazioFusao.TextSize = 13
	textoVazioFusao.TextWrapped = true
	textoVazioFusao.ZIndex = 7
	textoVazioFusao.Parent = vazioFusao

	-- Rodapé fixo: explica a regra sem ocupar espaço da lista rolável.
	local dicaFusao = rotulo(
		fusao,
		"Dica",
		"Junte 3 pets iguais no mesmo estágio: o resultado sobe para Dourado e depois Etéreo.",
		UDim2.new(0, 12, 1, -62),
		nil,
		13
	)
	dicaFusao.Size = UDim2.new(1, -24, 0, 48)
	dicaFusao.Font = Enum.Font.GothamBold
	dicaFusao.TextWrapped = true
	dicaFusao.TextYAlignment = Enum.TextYAlignment.Top
	dicaFusao.TextXAlignment = Enum.TextXAlignment.Center

	-- Gear: só é acessível pela Bancada de Gear no mapa (AbrirBancada).
	-- 68% x 72%: lista de tiers à esquerda e melhorias na coluna da direita.
	local gear = janela("JanelaGear", UDim2.fromScale(0.68, 0.72))
	local tituloGear = rotulo(gear, "Titulo", "BANCADA DE GEAR", UDim2.new(0, 14, 0, 10), UiTheme.Dourado, 20)
	tituloGear.Size = UDim2.new(1, -74, 0, 26)
	tituloGear.Font = UiTheme.Titulo
	tituloGear.TextStrokeTransparency = 1
	local atualGear = rotulo(gear, "Atual", "Extrator atual: —", UDim2.new(0, 14, 0, 37), UiTheme.Ciano, 14)
	atualGear.Size = UDim2.new(1, -28, 0, 20)
	atualGear.Font = UiTheme.CorpoBold
	local danoGear = rotulo(gear, "Dano", "Dano — · Recarga —s", UDim2.new(0, 14, 0, 57), UiTheme.TextoSuave, 13)
	danoGear.Size = UDim2.new(1, -28, 0, 18)

	-- Lista dos 5 tiers: 58% da largura à esquerda; rola se o painel for baixo.
	local tiers = Instance.new("ScrollingFrame")
	tiers.Name = "Tiers"
	tiers.Size = UDim2.new(0.58, -14, 1, -138)
	tiers.Position = UDim2.new(0, 14, 0, 80)
	tiers.BackgroundTransparency = 1
	tiers.BorderSizePixel = 0
	tiers.ScrollBarThickness = 6
	tiers.ScrollBarImageColor3 = UiTheme.Dourado
	tiers.CanvasSize = UDim2.new(0, 0, 0, 0)
	tiers.AutomaticCanvasSize = Enum.AutomaticSize.Y
	tiers.ScrollingDirection = Enum.ScrollingDirection.Y
	tiers.Parent = gear
	local GEAR_ICONES = { "GearNormal", "GearNormal", "GearDourado", "GearDourado", "GearEtereo" }
	for i, info in ipairs(Config.Gear) do
		local linha = Instance.new("Frame")
		linha.Name = "Tier" .. i
		linha.Size = UDim2.new(1, 0, 0, 44)
		linha.Position = UDim2.new(0, 0, 0, (i - 1) * 46)
		linha.BackgroundColor3 = UiTheme.Cartao
		linha.BorderSizePixel = 0
		linha.ZIndex = 2
		linha.Parent = tiers
		local cantoLinha = Instance.new("UICorner")
		cantoLinha.CornerRadius = UDim.new(0, 9)
		cantoLinha.Parent = linha
		local bordaLinha = Instance.new("UIStroke")
		bordaLinha.Color = Color3.fromRGB(150, 158, 172)
		bordaLinha.Thickness = 1
		bordaLinha.Transparency = 0.55
		bordaLinha.Parent = linha
		-- Ícone do extrator daquele tier.
		local iconeTier = Instance.new("Frame")
		iconeTier.Name = "Icone"
		iconeTier.Position = UDim2.new(0, 6, 0, 7)
		iconeTier.Size = UDim2.fromOffset(30, 30)
		iconeTier.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
		iconeTier.BorderSizePixel = 0
		iconeTier.ZIndex = 3
		iconeTier.Parent = linha
		local cantoIc = Instance.new("UICorner")
		cantoIc.CornerRadius = UDim.new(0, 8)
		cantoIc.Parent = iconeTier
		local imgTier = Instance.new("ImageLabel")
		imgTier.Name = "Imagem"
		imgTier.AnchorPoint = Vector2.new(0.5, 0.5)
		imgTier.Position = UDim2.fromScale(0.5, 0.5)
		imgTier.Size = UDim2.fromScale(0.78, 0.78)
		imgTier.BackgroundTransparency = 1
		imgTier.Image = IconsConfig.url(GEAR_ICONES[i] or "GearNormal")
		imgTier.ZIndex = 4
		imgTier.Parent = iconeTier

		-- Nome em cima e números embaixo: 44 px deixam tudo legível.
		local nomeTier = Instance.new("TextLabel")
		nomeTier.Name = "Nome"
		nomeTier.Size = UDim2.new(1, -108, 0, 20)
		nomeTier.Position = UDim2.new(0, 42, 0, 3)
		nomeTier.BackgroundTransparency = 1
		nomeTier.Text = info.Tier .. ". " .. info.Nome
		nomeTier.TextColor3 = Color3.fromRGB(166, 174, 190)
		nomeTier.Font = UiTheme.CorpoBold
		nomeTier.TextXAlignment = Enum.TextXAlignment.Left
		nomeTier.ZIndex = 3
		nomeTier.Parent = linha
		ajustarTexto(nomeTier, 12, 14)
		local detalheTier = Instance.new("TextLabel")
		detalheTier.Name = "Detalhe"
		detalheTier.Size = UDim2.new(1, -108, 0, 16)
		detalheTier.Position = UDim2.new(0, 42, 0, 23)
		detalheTier.BackgroundTransparency = 1
		detalheTier.Text = string.format(
			"%s dano · Nv. %d · %s ouro",
			UiTheme.numero(info.Dano),
			info.Nivel,
			UiTheme.numero(info.Custo)
		)
		detalheTier.TextColor3 = Color3.fromRGB(176, 184, 200)
		detalheTier.Font = UiTheme.Corpo
		detalheTier.TextXAlignment = Enum.TextXAlignment.Left
		detalheTier.ZIndex = 3
		detalheTier.Parent = linha
		ajustarTexto(detalheTier, 12, 12)
		-- Selo à direita: ATUAL no tier aberto, ✓ nos já superados, vazio nos futuros.
		local seloTier = Instance.new("TextLabel")
		seloTier.Name = "Selo"
		seloTier.Size = UDim2.new(0, 60, 0, 20)
		seloTier.Position = UDim2.new(1, -66, 0, 12)
		seloTier.BackgroundTransparency = 1
		seloTier.Text = ""
		seloTier.TextColor3 = UiTheme.Ciano
		seloTier.Font = UiTheme.CorpoBlack
		seloTier.TextXAlignment = Enum.TextXAlignment.Right
		seloTier.ZIndex = 3
		seloTier.Parent = linha
		ajustarTexto(seloTier, 12, 13)
	end

	-- Botão compacto de evolução: texto e estado derivam de d.GearTier em atualizar.
	local btEvoluir = UiTheme.botao({
		pai = gear,
		nome = "Evoluir",
		texto = "EVOLUIR",
		posicao = UDim2.new(0, 14, 1, -54),
		tamanho = UDim2.fromOffset(260, 40),
		cor = UiTheme.sucesso,
		raio = 10,
		fonte = UiTheme.CorpoBlack,
		tamanhoTexto = 16,
		minTexto = 12,
		clique = function()
			evento:FireServer("EvoluirGear")
		end,
	})
	btEvoluir.ZIndex = 6
	local fundoEvoluir = btEvoluir:FindFirstChild("Fundo")
	if fundoEvoluir and fundoEvoluir:IsA("GuiObject") then
		fundoEvoluir.ZIndex = 5
	end

	-- Upgrades rolam à parte: cada botão mostra nível/teto e preço em atualizar.
	local tituloUps = rotulo(gear, "TituloUpgrades", "MELHORIAS", UDim2.new(0.58, 6, 0, 82), UiTheme.Dourado, 15)
	tituloUps.Size = UDim2.new(0.42, -16, 0, 20)
	tituloUps.Font = UiTheme.CorpoBold
	local listaUps = Instance.new("ScrollingFrame")
	listaUps.Name = "Upgrades"
	listaUps.Size = UDim2.new(0.42, -16, 1, -164)
	listaUps.Position = UDim2.new(0.58, 6, 0, 106)
	listaUps.BackgroundTransparency = 1
	listaUps.BorderSizePixel = 0
	listaUps.ScrollBarThickness = 5
	listaUps.ScrollBarImageColor3 = UiTheme.Dourado
	listaUps.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaUps.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaUps.ScrollingDirection = Enum.ScrollingDirection.Y
	listaUps.Parent = gear
	local pilhaUps = Instance.new("UIListLayout")
	pilhaUps.Padding = UDim.new(0, 6)
	pilhaUps.SortOrder = Enum.SortOrder.LayoutOrder
	pilhaUps.Parent = listaUps
	local ROTULO_UPGRADE: { [string]: string } = {
		Mochila = "Mochila",
		Inventario = "Inventário",
		Velocidade = "Velocidade",
		SlotPet = "Slot Pet",
	}
	for i, chave in ipairs({ "Mochila", "Inventario", "Velocidade", "SlotPet" }) do
		local b = UiTheme.botao({
			pai = listaUps,
			nome = "Up_" .. chave,
			texto = "Upgrade " .. (ROTULO_UPGRADE[chave] or chave),
			posicao = UDim2.new(0, 0, 0, 0),
			tamanho = UDim2.new(1, 0, 0, 38),
			cor = Color3.fromRGB(24, 128, 198),
			raio = 9,
			fonte = UiTheme.CorpoBold,
			tamanhoTexto = 13,
			minTexto = 12,
			clique = function()
				evento:FireServer("Upgrade", chave)
			end,
		})
		b.LayoutOrder = i
		b.ZIndex = 4
		b.TextStrokeTransparency = 0.86
		b:SetAttribute("SemContorno", true)
		local fundoUp = b:FindFirstChild("Fundo")
		if fundoUp and fundoUp:IsA("GuiObject") then
			fundoUp.ZIndex = 3
			local bordaUp = fundoUp:FindFirstChild("Borda")
			if bordaUp and bordaUp:IsA("UIStroke") then
				bordaUp.Thickness = 1
				bordaUp.Transparency = 0.55
			end
		end
	end

	-- Runas: bônus permanentes comprados com Gemas (AetherEvent("Runa", chave)).
	local runasJanela = janela("JanelaRunas", UDim2.new(0, 560, 0, 390))
	local tituloRunas = rotulo(runasJanela, "TituloRunas", "RUNAS", UDim2.new(0, 18, 0, 12), UiTheme.Dourado, 22)
	tituloRunas.Size = UDim2.new(1, -72, 0, 28)
	tituloRunas.Font = UiTheme.Titulo
	tituloRunas.TextStrokeTransparency = 1
	local subtituloRunas = rotulo(
		runasJanela,
		"SubtituloRunas",
		"Bônus permanentes que valem em todas as sessões",
		UDim2.new(0, 18, 0, 42),
		UiTheme.TextoSuave,
		13
	)
	subtituloRunas.Size = UDim2.new(1, -36, 0, 18)
	subtituloRunas.TextColor3 = Color3.fromRGB(200, 212, 230)
	subtituloRunas.TextStrokeTransparency = 1
	subtituloRunas:SetAttribute("SemContorno", true)
	local listaRunas = Instance.new("ScrollingFrame")
	listaRunas.Name = "Lista"
	listaRunas.Position = UDim2.new(0, 14, 0, 70)
	listaRunas.Size = UDim2.new(1, -28, 1, -108)
	listaRunas.BackgroundTransparency = 1
	listaRunas.BorderSizePixel = 0
	listaRunas.ScrollBarThickness = 6
	listaRunas.ScrollBarImageColor3 = UiTheme.Dourado
	listaRunas.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaRunas.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaRunas.Parent = runasJanela
	local layoutRunas = Instance.new("UIListLayout")
	layoutRunas.Padding = UDim.new(0, 10)
	layoutRunas.SortOrder = Enum.SortOrder.LayoutOrder
	layoutRunas.Parent = listaRunas

	local RUNAS_INFO: { [string]: { Desc: string?, Icone: string, Cor: Color3 } } = {
		Sorte = {
			Desc = "+10% de chance de pets raros e lendários nos ovos.",
			Icone = "CristalEter",
			Cor = Color3.fromRGB(190, 120, 255),
		},
		Velocidade = {
			Icone = "PocaoVelocidade",
			Cor = Color3.fromRGB(100, 225, 255),
		},
	}
	for i, chave in ipairs({ "Sorte", "Velocidade" }) do
		local runa: any = (Config.Runas :: any)[chave]
		if runa then
			local info: { Desc: string?, Icone: string, Cor: Color3 } = RUNAS_INFO[chave]
				or {
					Desc = "Bônus permanente de progressão.",
					Icone = "CristalEter",
					Cor = UiTheme.Roxo,
				}
			-- Velocidade reduz o cooldown de mineracao; percentual lido direto da config.
			local descTexto = info.Desc or "Bônus permanente de progressão."
			if chave == "Velocidade" then
				local bonus = tonumber(runa.Bonus) or 0
				descTexto = string.format(
					"Reduz em %d%% o cooldown de mineração (cristais, Éter e Meteoro).",
					math.floor(bonus * 100 + 0.5)
				)
			end
			local card = Instance.new("Frame")
			card.Name = "Runa_" .. chave
			card.Size = UDim2.new(1, -8, 0, 124)
			card.BackgroundColor3 = UiTheme.Cartao
			card.BorderSizePixel = 0
			card.LayoutOrder = i
			card.ZIndex = 2
			card.Parent = listaRunas
			local cantoCard = Instance.new("UICorner")
			cantoCard.CornerRadius = UDim.new(0, 12)
			cantoCard.Parent = card
			local st = Instance.new("UIStroke")
			st.Color = info.Cor
			st.Thickness = 1.6
			st.Transparency = 0.35
			st.Parent = card

			-- Emblema com ícone real do Design System.
			local emblema = Instance.new("Frame")
			emblema.Name = "Emblema"
			emblema.Position = UDim2.new(0, 12, 0, 14)
			emblema.Size = UDim2.fromOffset(58, 58)
			emblema.BackgroundColor3 = Color3.fromRGB(26, 30, 48)
			emblema.BorderSizePixel = 0
			emblema.ZIndex = 3
			emblema.Parent = card
			local cantoEmb = Instance.new("UICorner")
			cantoEmb.CornerRadius = UDim.new(1, 0)
			cantoEmb.Parent = emblema
			local bordaEmb = Instance.new("UIStroke")
			bordaEmb.Color = info.Cor
			bordaEmb.Thickness = 2
			bordaEmb.Transparency = 0.2
			bordaEmb.Parent = emblema
			local imgRuna = Instance.new("ImageLabel")
			imgRuna.Name = "Icone"
			imgRuna.AnchorPoint = Vector2.new(0.5, 0.5)
			imgRuna.Position = UDim2.fromScale(0.5, 0.5)
			imgRuna.Size = UDim2.fromScale(0.72, 0.72)
			imgRuna.BackgroundTransparency = 1
			imgRuna.Image = IconsConfig.url(info.Icone)
			imgRuna.ZIndex = 4
			imgRuna.Parent = emblema

			local nome = rotulo(card, "Nome", tostring(runa.Nome), UDim2.new(0, 82, 0, 10), UiTheme.Dourado, 17)
			nome.Size = UDim2.new(1, -196, 0, 22)
			nome.Font = UiTheme.CorpoBold
			nome.ZIndex = 4
			local desc = rotulo(card, "Desc", descTexto, UDim2.new(0, 82, 0, 35), UiTheme.TextoSuave, 13)
			desc.Size = UDim2.new(1, -100, 0, 36)
			desc.TextWrapped = true
			desc.TextYAlignment = Enum.TextYAlignment.Top
			desc.TextColor3 = Color3.fromRGB(200, 212, 230)
			desc.TextStrokeTransparency = 1
			desc:SetAttribute("SemContorno", true)
			desc.ZIndex = 4

			local bt = UiTheme.botao({
				pai = card,
				nome = "Comprar",
				texto = "Comprar",
				posicao = UDim2.new(0, 82, 0, 78),
				tamanho = UDim2.fromOffset(180, 36),
				cor = UiTheme.Roxo,
				raio = 9,
				fonte = UiTheme.CorpoBold,
				tamanhoTexto = 15,
				minTexto = 12,
				clique = function()
					evento:FireServer("Runa", chave)
				end,
			})
			bt.ZIndex = 6
			local fundoBt = bt:FindFirstChild("Fundo")
			if fundoBt and fundoBt:IsA("GuiObject") then
				fundoBt.ZIndex = 5
			end
			local preco = rotulo(
				card,
				"Preco",
				"Preço: " .. tostring(runa.Preco) .. " gemas",
				UDim2.new(0, 276, 0, 87),
				UiTheme.Dourado,
				14
			)
			preco.Size = UDim2.new(1, -288, 0, 20)
			preco.Font = UiTheme.CorpoBold
			preco.ZIndex = 4
		end
	end
	local dicaRunas = rotulo(
		runasJanela,
		"DicaRunas",
		"Compra única: a runa fica ativa no perfil para sempre.",
		UDim2.new(0, 18, 1, -30),
		UiTheme.TextoSuave,
		12
	)
	dicaRunas.Size = UDim2.new(1, -36, 0, 18)
	dicaRunas.TextColor3 = Color3.fromRGB(200, 212, 230)
	dicaRunas.TextStrokeTransparency = 1
	dicaRunas:SetAttribute("SemContorno", true)

	-- Loja: runas e Game Passes. Ovos e Rebirth vivem nas estações do mapa.
	-- B3: Loja com abas Gamepasses / Pocoes / Moedas (sem refs antigas quebradas).
	-- 0.88 de altura: as 5 linhas de poções cabem sem cortar a última.
	local loja = janela("JanelaLoja", UDim2.fromScale(0.78, 0.88))
	local tituloLoja = rotulo(loja, "TituloLoja", "LOJA", UDim2.new(0, 14, 0, 10), UiTheme.Dourado, 20)
	tituloLoja.Size = UDim2.new(1, -64, 0, 26)
	tituloLoja.Font = Enum.Font.GothamBold

	local abaLojaAtualLocal = "Gamepasses"
	local mostrarTodosPassesLocal = false

	local function criarAbaLoja(nome: string, texto: string, ordem: number): TextButton
		local b = Instance.new("TextButton")
		b.Name = "Aba_" .. nome
		b.Position = UDim2.new(0, 14 + (ordem - 1) * 150, 0, 42)
		b.Size = UDim2.new(0, 140, 0, 32)
		b.Text = texto
		b.Font = UiTheme.CorpoBold
		b.TextSize = 14
		b.TextColor3 = Color3.new(1, 1, 1)
		b.BackgroundColor3 = Color3.fromRGB(44, 54, 76)
		b.BorderSizePixel = 0
		b.ZIndex = 4
		b.Parent = loja
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = b
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(20, 24, 34)
		st.Thickness = 1.5
		st.Parent = b
		pintarAbaLoja(b, false)
		return b
	end

	local btnAbaPasses = criarAbaLoja("Gamepasses", "Gamepasses", 1)
	local btnAbaPocoes = criarAbaLoja("Poções", "Poções", 2)
	local btnAbaMoedas = criarAbaLoja("Moedas", "Moedas", 3)

	local conteudoLoja = Instance.new("Frame")
	conteudoLoja.Name = "Conteudo"
	conteudoLoja.BackgroundTransparency = 1
	conteudoLoja.Position = UDim2.new(0, 12, 0, 84)
	conteudoLoja.Size = UDim2.new(1, -24, 1, -96)
	conteudoLoja.Parent = loja

	local paginaPasses = Instance.new("Frame")
	paginaPasses.Name = "Pagina_Gamepasses"
	paginaPasses.BackgroundTransparency = 1
	paginaPasses.Size = UDim2.fromScale(1, 1)
	paginaPasses.Parent = conteudoLoja

	local paginaPocoes = Instance.new("ScrollingFrame")
	paginaPocoes.Name = "Pagina_Pocoes"
	paginaPocoes.BackgroundTransparency = 1
	paginaPocoes.BorderSizePixel = 0
	paginaPocoes.ScrollBarThickness = 6
	paginaPocoes.ScrollBarImageColor3 = UiTheme.Dourado
	paginaPocoes.Size = UDim2.fromScale(1, 1)
	paginaPocoes.CanvasSize = UDim2.new(0, 0, 0, 0)
	paginaPocoes.AutomaticCanvasSize = Enum.AutomaticSize.Y
	paginaPocoes.ScrollingDirection = Enum.ScrollingDirection.Y
	paginaPocoes.Visible = false
	paginaPocoes.Parent = conteudoLoja
	local layoutPocoes = Instance.new("UIGridLayout")
	layoutPocoes.Name = "Grade"
	layoutPocoes.CellSize = UDim2.new(0.5, -14, 0, 92)
	layoutPocoes.CellPadding = UDim2.new(0, 10, 0, 10)
	layoutPocoes.FillDirection = Enum.FillDirection.Horizontal
	layoutPocoes.FillDirectionMaxCells = 2
	layoutPocoes.SortOrder = Enum.SortOrder.LayoutOrder
	layoutPocoes.Parent = paginaPocoes
	local padPocoes = Instance.new("UIPadding")
	padPocoes.PaddingTop = UDim.new(0, 8)
	padPocoes.PaddingBottom = UDim.new(0, 8)
	padPocoes.PaddingLeft = UDim.new(0, 8)
	padPocoes.PaddingRight = UDim.new(0, 8)
	padPocoes.Parent = paginaPocoes

	local paginaMoedas = Instance.new("Frame")
	paginaMoedas.Name = "Pagina_Moedas"
	paginaMoedas.BackgroundTransparency = 1
	paginaMoedas.Size = UDim2.fromScale(1, 1)
	paginaMoedas.Visible = false
	paginaMoedas.Parent = conteudoLoja
	local avisoMoedas = rotulo(
		paginaMoedas,
		"Aviso",
		"Pacotes de moedas com Robux chegam em breve — compras ainda indisponíveis.",
		UDim2.new(0, 8, 0, 2),
		Color3.fromRGB(210, 218, 232),
		14
	)
	avisoMoedas.Size = UDim2.new(1, -16, 0, 26)
	avisoMoedas.TextWrapped = true
	avisoMoedas.TextXAlignment = Enum.TextXAlignment.Center

	local gradeMoedas = Instance.new("ScrollingFrame")
	gradeMoedas.Name = "Grade"
	gradeMoedas.BackgroundTransparency = 1
	gradeMoedas.BorderSizePixel = 0
	gradeMoedas.ScrollBarThickness = 6
	gradeMoedas.ScrollBarImageColor3 = UiTheme.Dourado
	gradeMoedas.Position = UDim2.new(0, 0, 0, 34)
	gradeMoedas.Size = UDim2.new(1, 0, 1, -40)
	gradeMoedas.CanvasSize = UDim2.new(0, 0, 0, 0)
	gradeMoedas.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gradeMoedas.ScrollingDirection = Enum.ScrollingDirection.Y
	gradeMoedas.Parent = paginaMoedas
	local cantoGradeMoedas = Instance.new("UICorner")
	cantoGradeMoedas.CornerRadius = UDim.new(0, 12)
	cantoGradeMoedas.Parent = gradeMoedas
	local gridMoedas = Instance.new("UIGridLayout")
	gridMoedas.Name = "Grade"
	gridMoedas.CellSize = UDim2.new(0.333, -8, 0, 166)
	gridMoedas.CellPadding = UDim2.new(0, 10, 0, 8)
	gridMoedas.SortOrder = Enum.SortOrder.LayoutOrder
	gridMoedas.FillDirectionMaxCells = 3
	gridMoedas.Parent = gradeMoedas
	local padMoedas = Instance.new("UIPadding")
	padMoedas.PaddingTop = UDim.new(0, 6)
	padMoedas.PaddingBottom = UDim.new(0, 6)
	padMoedas.PaddingLeft = UDim.new(0, 8)
	padMoedas.PaddingRight = UDim.new(0, 8)
	padMoedas.Parent = gradeMoedas

	-- Pacotes de moedas centralizados em MonetizationConfig; sem ID real permanece "EM BREVE".
	local pacotesMoeda = MonetizationConfig.PacotesMoeda
	local rebirthsIniciais = tonumber(estadoAtual.Rebirths) or 0
	for i, pacote in ipairs(pacotesMoeda) do
		local podeComprar = pacote.ativo == true and (tonumber(pacote.developerProductId) or 0) > 0
		local corPacote = pacote.Cor :: Color3
		local cartao = Instance.new("Frame")
		cartao.Name = "Pacote_" .. i
		cartao.LayoutOrder = i
		cartao.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
		cartao.BorderSizePixel = 0
		cartao.Parent = gradeMoedas
		local cantoCartao = Instance.new("UICorner")
		cantoCartao.CornerRadius = UDim.new(0, 12)
		cantoCartao.Parent = cartao
		local gradCartao = Instance.new("UIGradient")
		gradCartao.Rotation = 90
		gradCartao.Color =
			ColorSequence.new(corPacote:Lerp(Color3.fromRGB(18, 22, 34), 0.74), Color3.fromRGB(14, 18, 28))
		gradCartao.Parent = cartao
		local bordaCartao = Instance.new("UIStroke")
		bordaCartao.Color = corPacote
		bordaCartao.Thickness = 1.4
		bordaCartao.Transparency = 0.25
		bordaCartao.Parent = cartao

		local medalhao = Instance.new("Frame")
		medalhao.Name = "Medalhao"
		medalhao.Size = UDim2.fromOffset(46, 46)
		medalhao.Position = UDim2.fromOffset(10, 8)
		medalhao.BackgroundColor3 = corPacote:Lerp(Color3.fromRGB(12, 16, 26), 0.55)
		medalhao.BorderSizePixel = 0
		medalhao.ZIndex = 4
		medalhao.Parent = cartao
		local cantoMedalhaoMoeda = Instance.new("UICorner")
		cantoMedalhaoMoeda.CornerRadius = UDim.new(0, 12)
		cantoMedalhaoMoeda.Parent = medalhao
		local bordaMedalhaoMoeda = Instance.new("UIStroke")
		bordaMedalhaoMoeda.Color = corPacote
		bordaMedalhaoMoeda.Thickness = 1.5
		bordaMedalhaoMoeda.Transparency = 0.2
		bordaMedalhaoMoeda.Parent = medalhao
		local urlMoeda = IconsConfig.url(pacote.ChaveIcone)
		if urlMoeda ~= "" then
			local imgMoeda = Instance.new("ImageLabel")
			imgMoeda.Name = "Icone"
			imgMoeda.AnchorPoint = Vector2.new(0.5, 0.5)
			imgMoeda.Position = UDim2.fromScale(0.5, 0.5)
			imgMoeda.Size = UDim2.fromOffset(34, 34)
			imgMoeda.BackgroundTransparency = 1
			imgMoeda.Image = urlMoeda
			imgMoeda.ZIndex = 5
			imgMoeda.Parent = medalhao
		else
			local letraMoeda = Instance.new("TextLabel")
			letraMoeda.Name = "Icone"
			letraMoeda.Size = UDim2.fromScale(1, 1)
			letraMoeda.BackgroundTransparency = 1
			letraMoeda.Text = "G"
			letraMoeda.TextColor3 = corPacote
			letraMoeda.Font = Enum.Font.GothamBlack
			letraMoeda.TextScaled = true
			letraMoeda.ZIndex = 5
			letraMoeda.Parent = medalhao
			local limMoeda = Instance.new("UITextSizeConstraint")
			limMoeda.MinTextSize = 12
			limMoeda.MaxTextSize = 24
			limMoeda.Parent = letraMoeda
		end

		-- Nome e tipo no topo; fonte adapta ao nome longo sem cair abaixo de 12 px.
		local nomeMoeda = rotulo(cartao, "Nome", pacote.nome, UDim2.fromOffset(68, 8), Color3.new(1, 1, 1), 16)
		nomeMoeda.Size = UDim2.new(1, -78, 0, 20)
		nomeMoeda.Font = Enum.Font.GothamBold
		nomeMoeda.ZIndex = 4
		ajustarTexto(nomeMoeda, 12, 16)
		local tipoMoeda =
			rotulo(cartao, "Tipo", "Pacote de moedas", UDim2.fromOffset(68, 28), Color3.fromRGB(190, 200, 215), 12)
		tipoMoeda.Size = UDim2.new(1, -78, 0, 15)
		tipoMoeda.ZIndex = 4

		-- Selo de destaque (POPULAR / MELHOR VALOR) divide a linha do ouro com contraste alto.
		local larguraDestaque = 0
		if type(pacote.destaque) == "string" and pacote.destaque ~= "" then
			-- Largura fixa com folga: "MELHOR VALOR" inteiro em 12 px, sem TextScaled cortando.
			larguraDestaque = if pacote.destaque == "MELHOR VALOR" then 136 else 88
			local selo = Instance.new("TextLabel")
			selo.Name = "Destaque"
			selo.AnchorPoint = Vector2.new(1, 0)
			selo.Position = UDim2.new(1, -10, 0, 57)
			selo.Size = UDim2.fromOffset(larguraDestaque, 18)
			selo.BackgroundColor3 = if pacote.destaque == "MELHOR VALOR" then UiTheme.Dourado else corPacote
			selo.BorderSizePixel = 0
			selo.Text = pacote.destaque
			selo.TextColor3 = UiTheme.TextoEscuro
			selo.Font = Enum.Font.GothamBold
			selo.TextSize = 12
			selo.TextScaled = false
			selo.TextWrapped = false
			selo.TextTruncate = Enum.TextTruncate.None
			selo.ZIndex = 5
			selo.Parent = cartao
			local cantoSelo = Instance.new("UICorner")
			cantoSelo.CornerRadius = UDim.new(0, 6)
			cantoSelo.Parent = selo
		end

		-- Ouro efetivo com o multiplicador real de Rebirth do jogador (sem Game Passes/poções).
		local ouroMoeda = rotulo(
			cartao,
			"Ouro",
			Economy.Formatar(MonetizationConfig.calcularOuroPacote(pacote, rebirthsIniciais)) .. " Ouro",
			UDim2.fromOffset(12, 56),
			UiTheme.Dourado,
			17
		)
		ouroMoeda.Size = UDim2.new(1, -(24 + (if larguraDestaque > 0 then larguraDestaque + 6 else 0)), 0, 22)
		ouroMoeda.Font = Enum.Font.GothamBold
		ouroMoeda.ZIndex = 4
		ajustarTexto(ouroMoeda, 12, 17)

		local descMoeda = rotulo(
			cartao,
			"Desc",
			"Ouro na hora para upgrades, extração e rebirth.",
			UDim2.fromOffset(12, 80),
			Color3.fromRGB(228, 236, 248),
			13
		)
		descMoeda.Size = UDim2.new(1, -24, 0, 30)
		descMoeda.Font = Enum.Font.GothamMedium
		descMoeda.TextWrapped = true
		descMoeda.TextYAlignment = Enum.TextYAlignment.Top
		descMoeda.ZIndex = 4

		-- Inativo mostra a referência em Robux; ativo consulta o preço oficial (Managed/Regional Pricing).
		local precoMoeda = rotulo(cartao, "Preco", "", UDim2.fromOffset(12, 110), UiTheme.Dourado, 12)
		precoMoeda.Size = UDim2.new(1, -24, 0, 16)
		precoMoeda.Font = Enum.Font.GothamBold
		precoMoeda.ZIndex = 4
		if podeComprar then
			precoMoeda.Text = "Consultando preço..."
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(pacote.developerProductId, Enum.InfoType.Product)
				end)
				if not precoMoeda.Parent then
					return
				end
				local precoAtual: number? = nil
				if ok and type(info) == "table" then
					local valor = tonumber((info :: any).PriceInRobux)
					if valor and valor > 0 then
						precoAtual = valor
					end
				end
				precoMoeda.Text = if precoAtual
					then BigNum.FormatarInteiro(precoAtual) .. " Robux"
					else "Preço no Roblox"
			end)
		else
			precoMoeda.Text = "Ref. " .. BigNum.FormatarInteiro(pacote.robuxRef) .. " Robux"
		end

		local btMoeda = UiTheme.botao({
			pai = cartao,
			nome = if podeComprar then "Comprar" else "EmBreve",
			texto = if podeComprar then "Comprar" else "EM BREVE",
			posicao = UDim2.new(0, 10, 0, 132),
			tamanho = UDim2.new(1, -20, 0, 28),
			cor = if podeComprar then UiTheme.Verde else Color3.fromRGB(92, 86, 140),
			desabilitado = not podeComprar,
			raio = 9,
			fonte = Enum.Font.GothamBold,
			tamanhoTexto = 13,
			minTexto = 12,
		})
		btMoeda.Interactable = podeComprar
		btMoeda.ZIndex = 5
	end

	local gradePasses = Instance.new("ScrollingFrame")
	gradePasses.Name = "Grade"
	gradePasses.BackgroundTransparency = 1
	gradePasses.BorderSizePixel = 0
	gradePasses.ScrollBarThickness = 6
	gradePasses.ScrollBarImageColor3 = UiTheme.Dourado
	gradePasses.Position = UDim2.new(0, 0, 0, 0)
	-- Reserva a faixa do botao "Ver todos" abaixo das 2 linhas de cards.
	gradePasses.Size = UDim2.new(1, 0, 1, -60)
	gradePasses.CanvasSize = UDim2.new(0, 0, 0, 0)
	gradePasses.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gradePasses.Parent = paginaPasses
	local cantoGrade = Instance.new("UICorner")
	cantoGrade.CornerRadius = UDim.new(0, 12)
	cantoGrade.Parent = gradePasses
	local gridPasses = Instance.new("UIGridLayout")
	-- B3/B8: grade real 3x2 (3 colunas x 2 linhas visíveis = 6 passes).
	gridPasses.CellSize = UDim2.new(0.333, -8, 0, 164)
	gridPasses.CellPadding = UDim2.new(0, 10, 0, 8)
	gridPasses.SortOrder = Enum.SortOrder.LayoutOrder
	gridPasses.FillDirectionMaxCells = 3
	gridPasses.Parent = gradePasses
	local padPasses = Instance.new("UIPadding")
	padPasses.PaddingTop = UDim.new(0, 6)
	padPasses.PaddingBottom = UDim.new(0, 6)
	padPasses.PaddingLeft = UDim.new(0, 8)
	padPasses.PaddingRight = UDim.new(0, 8)
	padPasses.Parent = gradePasses

	local btnVerTodos = UiTheme.botao({
		pai = paginaPasses,
		nome = "VerTodos",
		texto = "Ver todos os passes",
		posicao = UDim2.new(0.5, 0, 1, -8),
		tamanho = UDim2.fromOffset(300, 38),
		cor = Color3.fromRGB(92, 86, 140),
		raio = 10,
		fonte = Enum.Font.GothamBold,
		tamanhoTexto = 15,
		minTexto = 12,
	})
	btnVerTodos.AnchorPoint = Vector2.new(0.5, 1)
	btnVerTodos.Position = UDim2.new(0.5, 0, 1, -8)

	local function aplicarAbaLoja(nome: string)
		abaLojaAtualLocal = nome
		paginaPasses.Visible = nome == "Gamepasses"
		paginaPocoes.Visible = nome == "Poções"
		paginaMoedas.Visible = nome == "Moedas"
		pintarAbaLoja(btnAbaPasses, nome == "Gamepasses")
		pintarAbaLoja(btnAbaPocoes, nome == "Poções")
		pintarAbaLoja(btnAbaMoedas, nome == "Moedas")
	end

	-- Conexoes de aba feitas apos marcadores (fonte unica).

	local function criarCardPass(pass: any, ordem: number): Frame
		local cartao = Instance.new("Frame")
		cartao.Name = "Pass_" .. tostring(pass.Chave)
		cartao.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
		cartao.BorderSizePixel = 0
		cartao.LayoutOrder = ordem
		cartao.Parent = gradePasses
		local canto = Instance.new("UICorner")
		canto.CornerRadius = UDim.new(0, 12)
		canto.Parent = cartao
		local grad = Instance.new("UIGradient")
		grad.Name = "Gradiente"
		grad.Rotation = 90
		grad.Color = ColorSequence.new(Color3.fromRGB(38, 44, 62), Color3.fromRGB(16, 20, 30))
		grad.Parent = cartao
		local borda = Instance.new("UIStroke")
		borda.Color = passCor(pass)
		borda.Thickness = 1.2
		borda.Transparency = 0.25
		borda.Parent = cartao

		-- Ícone real do IconsConfig dentro de um medalhão na cor do passe.
		local badgeIcone = Instance.new("Frame")
		badgeIcone.Name = "IconeBadge"
		badgeIcone.Size = UDim2.fromOffset(44, 44)
		badgeIcone.Position = UDim2.fromOffset(9, 8)
		badgeIcone.BackgroundColor3 = passCor(pass)
		badgeIcone.BorderSizePixel = 0
		badgeIcone.ZIndex = 4
		badgeIcone.Parent = cartao
		local cantoIcone = Instance.new("UICorner")
		cantoIcone.CornerRadius = UDim.new(0, 12)
		cantoIcone.Parent = badgeIcone
		local tracoIcone = Instance.new("UIStroke")
		tracoIcone.Color = passCor(pass)
		tracoIcone.Thickness = 1.5
		tracoIcone.Transparency = 0.35
		tracoIcone.Parent = badgeIcone
		local chaveIcone = PASS_ICONES[tostring(pass.Chave)] or ""
		local urlIcone = if chaveIcone ~= "" then IconsConfig.url(chaveIcone) else ""
		if urlIcone ~= "" then
			local icone = Instance.new("ImageLabel")
			icone.Name = "Icone"
			icone.AnchorPoint = Vector2.new(0.5, 0.5)
			icone.Position = UDim2.fromScale(0.5, 0.5)
			icone.Size = UDim2.fromOffset(34, 34)
			icone.BackgroundTransparency = 1
			icone.Image = urlIcone
			icone.ImageColor3 = Color3.new(1, 1, 1)
			icone.ScaleType = Enum.ScaleType.Fit
			icone.ZIndex = 5
			icone.Parent = badgeIcone
		else
			local icone = Instance.new("TextLabel")
			icone.Name = "Icone"
			icone.Size = UDim2.fromScale(1, 1)
			icone.BackgroundTransparency = 1
			icone.Text = "★"
			icone.TextColor3 = Color3.new(1, 1, 1)
			icone.Font = Enum.Font.GothamBlack
			icone.TextScaled = true
			icone.ZIndex = 5
			icone.Parent = badgeIcone
			local limIcone = Instance.new("UITextSizeConstraint")
			limIcone.MinTextSize = 12
			limIcone.MaxTextSize = 26
			limIcone.Parent = icone
		end

		local temSelo = pass.Badge ~= nil or pass.Destaque == true
		local nome =
			rotulo(cartao, "Nome", tostring(pass.Nome), UDim2.new(0, 60, 0, 6), Color3.fromRGB(245, 248, 255), 16)
		nome.Size = UDim2.new(1, -68, 0, 18)
		nome.Font = Enum.Font.GothamBold
		ajustarTexto(nome, 12, 16)
		nome.TextTruncate = Enum.TextTruncate.AtEnd
		nome.ZIndex = 4
		if temSelo then
			local textoBadge = tostring(pass.Badge or "")
			local seloTexto = if pass.Destaque == true and pass.Chave == "ImperadorVIP"
				then "MAIS POPULAR"
				elseif textoBadge ~= "" then "MELHOR VALOR"
				else "DESTAQUE"
			-- Selo na segunda linha à direita: o nome usa a largura inteira sem esmagar.
			local selo = rotulo(cartao, "Selo", seloTexto, UDim2.new(1, -8, 0, 25), Color3.fromRGB(255, 230, 140), 12)
			selo.AnchorPoint = Vector2.new(1, 0)
			selo.Size = UDim2.fromOffset(if seloTexto == "DESTAQUE" then 88 else 124, 17)
			selo.BackgroundColor3 = Color3.fromRGB(48, 36, 12)
			selo.BackgroundTransparency = 0.05
			selo.Font = Enum.Font.GothamBold
			selo.TextXAlignment = Enum.TextXAlignment.Center
			selo.TextTruncate = Enum.TextTruncate.None
			selo.ZIndex = 5
			local cantoSelo = Instance.new("UICorner")
			cantoSelo.CornerRadius = UDim.new(1, 0)
			cantoSelo.Parent = selo
			local tracoSelo = Instance.new("UIStroke")
			tracoSelo.Color = Color3.fromRGB(255, 206, 84)
			tracoSelo.Thickness = 1
			tracoSelo.Transparency = 0.35
			tracoSelo.Parent = selo
		end
		local desc = rotulo(
			cartao,
			"Desc",
			PASS_BULLETS[tostring(pass.Chave)] or ("• " .. tostring(pass.Descricao)),
			UDim2.fromOffset(10, 54),
			Color3.fromRGB(220, 228, 240),
			12
		)
		desc.Size = UDim2.new(1, -20, 0, 34)
		desc.Font = Enum.Font.GothamMedium
		desc.TextWrapped = true
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextYAlignment = Enum.TextYAlignment.Top
		desc.ZIndex = 4

		local status = Instance.new("TextLabel")
		status.Name = "Status"
		status.Position = UDim2.fromOffset(10, 91)
		status.Size = UDim2.fromOffset(112, 18)
		status.BackgroundTransparency = 0
		status.BackgroundColor3 = Color3.fromRGB(58, 46, 22)
		status.Text = ""
		status.TextColor3 = Color3.fromRGB(255, 226, 138)
		status.Font = Enum.Font.GothamBold
		status.TextSize = 13
		status.ZIndex = 4
		status.Parent = cartao
		Instance.new("UICorner", status).CornerRadius = UDim.new(1, 0)

		local bt = UiTheme.botao({
			pai = cartao,
			nome = "Comprar",
			texto = "COMPRAR",
			posicao = UDim2.new(1, -9, 0, 117),
			tamanho = UDim2.fromOffset(140, 32),
			cor = passCor(pass),
			clique = function()
				local id = tonumber(pass.GamePassId) or 0
				if id <= 0 or passesOwned[pass.Chave] == true then
					return
				end
				monetCmd:FireServer("Comprar", pass.Chave)
			end,
			raio = 9,
			fonte = Enum.Font.GothamBold,
			tamanhoTexto = 14,
			minTexto = 12,
		})
		bt.AnchorPoint = Vector2.new(1, 0)
		bt.Position = UDim2.new(1, -9, 0, 117)
		bt.ZIndex = 5
		local fundoBt = bt:FindFirstChild("Fundo")
		if fundoBt and fundoBt:IsA("GuiObject") then
			fundoBt.ZIndex = 4
		end
		aplicarCardPass(cartao, pass, passesOwned[pass.Chave] == true)
		return cartao
	end

	local function renderPasses()
		local limite = if mostrarTodosPassesLocal
			then #MonetizationConfig.GamePasses
			else math.min(6, #MonetizationConfig.GamePasses)
		local visiveis: { [string]: boolean } = {}
		for i = 1, limite do
			local pass = MonetizationConfig.GamePasses[i]
			if pass then
				local nomeCard = "Pass_" .. tostring(pass.Chave)
				visiveis[nomeCard] = true
				local cardExistente = gradePasses:FindFirstChild(nomeCard)
				local cartao: Frame
				if cardExistente and cardExistente:IsA("Frame") then
					cartao = cardExistente
				else
					cartao = criarCardPass(pass, i)
					cartao.Name = nomeCard
				end
				cartao.LayoutOrder = i
				cartao.Visible = true
				local dono = passesOwned[pass.Chave] == true
				aplicarCardPass(cartao, pass, dono)
			end
		end
		for _, filho in ipairs(gradePasses:GetChildren()) do
			if filho:IsA("Frame") then
				filho.Visible = visiveis[filho.Name] == true
			end
		end
		btnVerTodos.Text = if mostrarTodosPassesLocal then "Mostrar menos" else "Ver todos os passes"
		btnVerTodos.Visible = #MonetizationConfig.GamePasses > 6
	end

	-- Pocoes: fonte unica (BoostConfig + BuyBoostPotion/ActivateBoostPotion).
	local function criarCardPocao(chave: string, ordem: number)
		local item: any = (BoostConfig.Itens :: any)[chave]
		if type(item) ~= "table" then
			return
		end
		local tipo = tostring(item.Tipo or "")
		local corTipo = CORES_POCAO[tipo] or Color3.fromRGB(160, 170, 190)
		local cartao = Instance.new("Frame")
		cartao.Name = "Pocao_" .. chave
		cartao.Size = UDim2.fromOffset(400, 92)
		cartao.BackgroundColor3 = Color3.fromRGB(30, 38, 54)
		cartao.BorderSizePixel = 0
		cartao.LayoutOrder = ordem
		cartao.Parent = paginaPocoes
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 12)
		c.Parent = cartao
		local s = Instance.new("UIStroke")
		s.Color = corTipo:Lerp(Color3.fromRGB(90, 100, 120), 0.45)
		s.Thickness = 1.3
		s.Transparency = 0.15
		s.Parent = cartao

		-- Frasco: medalhão na cor do tipo com ícone real do IconsConfig.
		local frasco = Instance.new("Frame")
		frasco.Name = "Frasco"
		frasco.Size = UDim2.fromOffset(52, 52)
		frasco.Position = UDim2.fromOffset(10, 20)
		frasco.BackgroundColor3 = corTipo:Lerp(Color3.fromRGB(12, 16, 26), 0.58)
		frasco.BorderSizePixel = 0
		frasco.ZIndex = 4
		frasco.Parent = cartao
		local cantoFrasco = Instance.new("UICorner")
		cantoFrasco.CornerRadius = UDim.new(0, 13)
		cantoFrasco.Parent = frasco
		local bordaFrasco = Instance.new("UIStroke")
		bordaFrasco.Color = corTipo
		bordaFrasco.Thickness = 1.5
		bordaFrasco.Transparency = 0.2
		bordaFrasco.Parent = frasco
		local chaveIcone = ICONES_POCAO[tipo] or "BtnPocoes"
		local urlIcone = IconsConfig.url(chaveIcone)
		if urlIcone ~= "" then
			local img = Instance.new("ImageLabel")
			img.Name = "Icone"
			img.AnchorPoint = Vector2.new(0.5, 0.5)
			img.Position = UDim2.fromScale(0.5, 0.5)
			img.Size = UDim2.fromOffset(40, 40)
			img.BackgroundTransparency = 1
			img.Image = urlIcone
			img.ScaleType = Enum.ScaleType.Fit
			img.ZIndex = 5
			img.Parent = frasco
		else
			local letra = Instance.new("TextLabel")
			letra.Name = "Icone"
			letra.Size = UDim2.fromScale(1, 1)
			letra.BackgroundTransparency = 1
			letra.Text = "P"
			letra.TextColor3 = corTipo
			letra.Font = Enum.Font.GothamBlack
			letra.TextScaled = true
			letra.ZIndex = 5
			letra.Parent = frasco
			local lim = Instance.new("UITextSizeConstraint")
			lim.MinTextSize = 12
			lim.MaxTextSize = 26
			lim.Parent = letra
		end

		-- Badge de quantidade sobreposto ao canto do frasco.
		local badgeQtd = Instance.new("TextLabel")
		badgeQtd.Name = "BadgeQtd"
		badgeQtd.Size = UDim2.fromOffset(52, 18)
		badgeQtd.Position = UDim2.fromOffset(6, 4)
		badgeQtd.BackgroundColor3 = Color3.fromRGB(70, 78, 92)
		badgeQtd.BorderSizePixel = 0
		badgeQtd.Text = "x0"
		badgeQtd.TextColor3 = Color3.new(1, 1, 1)
		badgeQtd.Font = Enum.Font.GothamBold
		badgeQtd.TextSize = 12
		badgeQtd.ZIndex = 5
		badgeQtd.Parent = cartao
		local cantoBadge = Instance.new("UICorner")
		cantoBadge.CornerRadius = UDim.new(1, 0)
		cantoBadge.Parent = badgeQtd
		local bordaBadge = Instance.new("UIStroke")
		bordaBadge.Color = Color3.fromRGB(12, 16, 26)
		bordaBadge.Thickness = 1.2
		bordaBadge.Parent = badgeQtd

		local nome = rotulo(
			cartao,
			"Nome",
			string.format("Poção de %s +%d%%", tipo, math.floor((tonumber(item.Bonus) or 0) * 100)),
			UDim2.fromOffset(72, 7),
			UiTheme.Texto,
			14
		)
		nome.Size = UDim2.new(1, -208, 0, 20)
		nome.Font = Enum.Font.GothamBold
		nome.TextTruncate = Enum.TextTruncate.AtEnd
		nome.ZIndex = 4
		local duracao = rotulo(
			cartao,
			"Duracao",
			string.format("Duração: %d min", math.floor((tonumber(item.Duracao) or 0) / 60)),
			UDim2.fromOffset(72, 26),
			Color3.fromRGB(214, 224, 240),
			13
		)
		duracao.Size = UDim2.new(1, -208, 0, 15)
		duracao.TextTruncate = Enum.TextTruncate.AtEnd
		duracao.ZIndex = 4
		local qtd =
			rotulo(cartao, "Qtd", "No inventário: 0", UDim2.fromOffset(72, 43), Color3.fromRGB(214, 224, 240), 13)
		qtd.Size = UDim2.new(1, -208, 0, 14)
		qtd.TextTruncate = Enum.TextTruncate.AtEnd
		qtd.ZIndex = 4
		local ativoLbl = rotulo(cartao, "Ativo", "", UDim2.fromOffset(72, 58), UiTheme.Verde, 12)
		ativoLbl.Size = UDim2.new(1, -208, 0, 14)
		ativoLbl.TextTruncate = Enum.TextTruncate.AtEnd
		ativoLbl.ZIndex = 4

		local precoGemas = tonumber(item.PrecoGemas or item.Preco or item.Gemas) or 0
		-- Botões empilhados à direita: COMPRAR e USAR ficam largos e legíveis.
		local btComprar = UiTheme.botao({
			pai = cartao,
			nome = "Comprar",
			texto = "COMPRAR " .. tostring(precoGemas) .. "G",
			posicao = UDim2.new(1, -10, 0, 8),
			tamanho = UDim2.fromOffset(128, 30),
			cor = UiTheme.Roxo,
			clique = function()
				evento:FireServer("BuyBoostPotion", chave)
			end,
			raio = 8,
			fonte = Enum.Font.GothamBold,
			tamanhoTexto = 13,
			minTexto = 12,
		})
		btComprar.AnchorPoint = Vector2.new(1, 0)
		btComprar.Position = UDim2.new(1, -10, 0, 8)
		-- Sem travar TextScaled: o botão reduz a fonte até caber o preço inteiro.
		btComprar.TextStrokeTransparency = 0.8
		btComprar.ZIndex = 5

		local btAtivar = UiTheme.botao({
			pai = cartao,
			nome = "Ativar",
			texto = "ESGOTADO",
			posicao = UDim2.new(1, -10, 0, 46),
			tamanho = UDim2.fromOffset(128, 30),
			cor = UiTheme.sucesso,
			desabilitado = true,
			clique = function()
				SfxPlayer.tocar("potion_use")
				evento:FireServer("ActivateBoostPotion", chave)
			end,
			raio = 8,
			fonte = Enum.Font.GothamBold,
			tamanhoTexto = 13,
			minTexto = 12,
		})
		btAtivar.AnchorPoint = Vector2.new(1, 0)
		btAtivar.Position = UDim2.new(1, -10, 0, 46)
		-- Sem travar TextScaled: "ESGOTADO" e "USAR" também cabem no card.
		btAtivar.TextStrokeTransparency = 0.8
		btAtivar.Interactable = false
		btAtivar.ZIndex = 5
	end

	-- Fonte única dinâmica (BoostConfig.Ordem/Itens): sem lista hardcoded por tipo.
	local ordemPocoes: { string } = {}
	local vistos: { [string]: boolean } = {}
	local function addPocao(chave: any)
		if type(chave) ~= "string" or vistos[chave] then
			return
		end
		if (BoostConfig.Itens :: any)[chave] == nil then
			return
		end
		vistos[chave] = true
		table.insert(ordemPocoes, chave)
	end
	-- Ordem preferencial por tipo (BoostConfig.Ordem) e sufixos comuns.
	for _, tipo in ipairs(BoostConfig.Ordem or {}) do
		local prefixo = string.lower(tostring(tipo))
		for _, sufixo in ipairs({ "_15", "_30" }) do
			addPocao(prefixo .. sufixo)
		end
	end
	-- Fallback: pega qualquer item restante do mapa Itens (ordem alfabética estável).
	local extras: { string } = {}
	for chave in pairs(BoostConfig.Itens :: any) do
		if type(chave) == "string" and not vistos[chave] then
			table.insert(extras, chave)
		end
	end
	table.sort(extras)
	for _, chave in ipairs(extras) do
		addPocao(chave)
	end
	for i, chave in ipairs(ordemPocoes) do
		criarCardPocao(chave, i)
	end
	atualizarPocoesLoja(estadoAtual)

	-- Mantem render e atualizacao de loja no ciclo de Hud.atualizar via atributos/nomes.
	loja:SetAttribute("AbaLoja", abaLojaAtualLocal)
	loja:SetAttribute("MostrarTodosPasses", mostrarTodosPassesLocal)
	-- Guarda funcoes locais por binding leve no closure via nomes no objeto.
	local marcadorAba = Instance.new("StringValue")
	marcadorAba.Name = "AbaAtual"
	marcadorAba.Value = abaLojaAtualLocal
	marcadorAba.Parent = loja
	local marcadorTodos = Instance.new("BoolValue")
	marcadorTodos.Name = "MostrarTodos"
	marcadorTodos.Value = mostrarTodosPassesLocal
	marcadorTodos.Parent = loja

	-- Reaplica aba/render quando usuario troca.
	marcadorAba.Changed:Connect(function(v)
		abaLojaAtualLocal = v
		aplicarAbaLoja(v)
		-- F8: funil da Loja (passo 2) avisa a aba escolhida com whitelist no servidor.
		if evento and (v == "Gamepasses" or v == "Poções" or v == "Moedas") then
			local chaveAba = if v == "Poções" then "Pocoes" else v
			pcall(function()
				evento:FireServer("LojaAba", { Aba = chaveAba })
			end)
		end
	end)
	marcadorTodos.Changed:Connect(function(v)
		mostrarTodosPassesLocal = v
		renderPasses()
	end)
	-- Troca via botoes atualiza marcadores (fonte unica local).
	btnAbaPasses.MouseButton1Click:Connect(function()
		SfxPlayer.tocar("ui_select")
		marcadorAba.Value = "Gamepasses"
	end)
	btnAbaPocoes.MouseButton1Click:Connect(function()
		SfxPlayer.tocar("ui_select")
		marcadorAba.Value = "Poções"
	end)
	btnAbaMoedas.MouseButton1Click:Connect(function()
		SfxPlayer.tocar("ui_select")
		marcadorAba.Value = "Moedas"
	end)
	btnVerTodos.MouseButton1Click:Connect(function()
		SfxPlayer.tocar("ui_toggle")
		marcadorTodos.Value = not marcadorTodos.Value
	end)

	renderPasses()
	aplicarAbaLoja("Gamepasses")

	-- Altar de Rebirth: duas colunas + rodapé; verde/dourado preservados.
	local rebirth = janela("JanelaRebirth", UDim2.fromScale(0.68, 0.42))
	local limiteRebirth = rebirth:FindFirstChildOfClass("UISizeConstraint")
	if limiteRebirth then
		limiteRebirth.MaxSize = Vector2.new(880, 320)
		limiteRebirth.MinSize = Vector2.new(320, 312)
	end
	local tituloRebirth =
		rotulo(rebirth, "Titulo", "ALTAR DE REBIRTH · R0", UDim2.new(0, 16, 0, 10), UiTheme.Dourado, 20)
	tituloRebirth.Size = UDim2.new(1, -64, 0, 28)
	tituloRebirth.Font = UiTheme.Titulo
	tituloRebirth.TextStrokeTransparency = 1

	local function cartaoRebirth(nome: string, pos: UDim2, tam: UDim2, cor: Color3): Frame
		local f = Instance.new("Frame")
		f.Name = nome
		f.Position = pos
		f.Size = tam
		f.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
		f.BackgroundTransparency = 0.05
		f.BorderSizePixel = 0
		f.ZIndex = 1
		f.Parent = rebirth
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
	cartaoRebirth("CartaoProgresso", UDim2.new(0, 14, 0, 44), UDim2.new(0.47, -10, 0, 136), UiTheme.Ciano)
	cartaoRebirth("CartaoResultado", UDim2.new(0.51, 0, 0, 44), UDim2.new(0.47, -8, 0, 136), UiTheme.Dourado)
	-- Faixa própria do rodapé: falta, botão e nota, com padding real.
	local rodapeRebirth = Instance.new("Frame")
	rodapeRebirth.Name = "RodapeRebirth"
	rodapeRebirth.Position = UDim2.new(0, 14, 0, 184)
	rodapeRebirth.Size = UDim2.new(1, -28, 1, -196)
	rodapeRebirth.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
	rodapeRebirth.BackgroundTransparency = 0.02
	rodapeRebirth.BorderSizePixel = 0
	rodapeRebirth.ZIndex = 1
	rodapeRebirth.Parent = rebirth
	local cantoRodape = Instance.new("UICorner")
	cantoRodape.CornerRadius = UDim.new(0, 12)
	cantoRodape.Parent = rodapeRebirth
	local bordaRodape = Instance.new("UIStroke")
	bordaRodape.Color = UiTheme.Roxo
	bordaRodape.Thickness = 1
	bordaRodape.Transparency = 0.5
	bordaRodape.Parent = rodapeRebirth

	local cabEsq = rotulo(rebirth, "CabecalhoProgresso", "SEU PROGRESSO", UDim2.new(0, 28, 0, 51), UiTheme.Ciano, 13)
	cabEsq.Size = UDim2.new(0.44, -24, 0, 16)
	cabEsq.Font = UiTheme.CorpoBold
	local reqNivel = rotulo(rebirth, "ReqNivel", "Nível: 0 / 10", UDim2.new(0, 28, 0, 71), nil, 15)
	reqNivel.Size = UDim2.new(0.44, -24, 0, 22)
	reqNivel.Font = UiTheme.CorpoBold
	local function barraRebirth(nome: string, y: UDim2, cor: Color3): Frame
		local fundo = Instance.new("Frame")
		fundo.Name = nome .. "Fundo"
		fundo.Position = y
		fundo.Size = UDim2.new(0.44, -24, 0, 14)
		-- Trilho visivel mesmo em 0%: mais claro que o cartao e com contorno.
		fundo.BackgroundColor3 = Color3.fromRGB(58, 68, 92)
		fundo.BorderSizePixel = 0
		fundo.ZIndex = 2
		fundo.Parent = rebirth
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = fundo
		local contorno = Instance.new("UIStroke")
		contorno.Color = Color3.fromRGB(120, 136, 168)
		contorno.Thickness = 1
		contorno.Transparency = 0.35
		contorno.Parent = fundo
		local preenche = Instance.new("Frame")
		preenche.Name = nome .. "Fill"
		preenche.Size = UDim2.fromScale(0, 1)
		preenche.BackgroundColor3 = cor
		preenche.BorderSizePixel = 0
		preenche.ZIndex = 3
		preenche.Parent = fundo
		local cp = Instance.new("UICorner")
		cp.CornerRadius = UDim.new(1, 0)
		cp.Parent = preenche
		return preenche
	end
	barraRebirth("BarraNivel", UDim2.new(0, 28, 0, 97), UiTheme.Verde)
	local reqOuro = rotulo(rebirth, "ReqOuro", "Ouro: 0 / 10.000", UDim2.new(0, 28, 0, 117), nil, 15)
	reqOuro.Size = UDim2.new(0.44, -24, 0, 22)
	reqOuro.Font = UiTheme.CorpoBold
	barraRebirth("BarraOuro", UDim2.new(0, 28, 0, 143), UiTheme.Dourado)

	local cabDir =
		rotulo(rebirth, "CabecalhoResultado", "APÓS REBIRTH", UDim2.new(0.53, 0, 0, 51), UiTheme.Dourado, 13)
	cabDir.Size = UDim2.new(0.42, -8, 0, 16)
	cabDir.Font = UiTheme.CorpoBold
	local comparacao = rotulo(
		rebirth,
		"Comparacao",
		"Atual x1,00 → Após x1,50",
		UDim2.new(0.53, 0, 0, 70),
		Color3.fromRGB(132, 232, 255),
		22
	)
	comparacao.Size = UDim2.new(0.43, -10, 0, 30)
	comparacao.Font = UiTheme.CorpoBlack
	ajustarTexto(comparacao, 14, 22)
	local bonus = rotulo(
		rebirth,
		"Bonus",
		"+10 Gemas · +0,50x permanente",
		UDim2.new(0.53, 0, 0, 103),
		Color3.fromRGB(138, 246, 166),
		17
	)
	bonus.Size = UDim2.new(0.43, -10, 0, 24)
	bonus.Font = UiTheme.CorpoBold
	bonus.TextWrapped = true
	local resumo = rotulo(
		rebirth,
		"ResumoRebirth",
		"Zera: nível, ouro e XP. Mantém pets, runas, gemas, rebirths e passes.",
		UDim2.new(0.53, 0, 0, 130),
		Color3.fromRGB(236, 242, 252),
		15
	)
	resumo.Size = UDim2.new(0.43, -10, 0, 40)
	resumo.TextWrapped = true
	resumo.TextYAlignment = Enum.TextYAlignment.Top

	-- Linha de bloqueio com padding interno: nunca cola na borda do rodapé.
	local faltaRebirth = rotulo(rebirth, "Falta", "", UDim2.new(0, 16, 0, 190), Color3.fromRGB(255, 150, 150), 15)
	faltaRebirth.Size = UDim2.new(1, -32, 0, 22)
	faltaRebirth.Font = UiTheme.CorpoBold
	faltaRebirth.TextXAlignment = Enum.TextXAlignment.Center
	faltaRebirth.ZIndex = 3
	local btRebirth = UiTheme.botao({
		pai = rebirth,
		nome = "BtRebirth",
		texto = "REALIZAR REBIRTH",
		posicao = UDim2.new(0.5, -140, 0, 216),
		tamanho = UDim2.fromOffset(280, 44),
		cor = UiTheme.sucesso,
		raio = 11,
		fonte = UiTheme.CorpoBlack,
		tamanhoTexto = 18,
		minTexto = 12,
		clique = function()
			evento:FireServer("Rebirth")
		end,
	})
	btRebirth.ZIndex = 4
	local fundoRebirth = btRebirth:FindFirstChild("Fundo")
	if fundoRebirth and fundoRebirth:IsA("GuiObject") then
		fundoRebirth.ZIndex = 3
	end
	local avisoRebirth = rotulo(
		rebirth,
		"AvisoRebirth",
		"O servidor confere nível e ouro em tempo real.",
		UDim2.new(0, 20, 1, -36),
		Color3.fromRGB(216, 226, 242),
		13
	)
	avisoRebirth.Size = UDim2.new(1, -40, 0, 18)
	avisoRebirth.TextWrapped = true
	avisoRebirth.Font = UiTheme.Corpo
	avisoRebirth.TextXAlignment = Enum.TextXAlignment.Center
	avisoRebirth.ZIndex = 3

	-- Missões: duas abas no topo (Principais / Diárias) com barras de progresso.
	-- Escala relativa + teto: as 5 missões (e as 4 diárias) cabem sem corte.
	local missoes = janela("JanelaMissoes", UDim2.fromScale(0.56, 0.72))
	local limiteMissoes = Instance.new("UISizeConstraint")
	-- Teto 470: em 1351×694 a base fica ~600 px, acima da faixa da Hotbar (604).
	limiteMissoes.MaxSize = Vector2.new(540, 470)
	limiteMissoes.MinSize = Vector2.new(380, 320)
	limiteMissoes.Parent = missoes
	local tituloMissoes = rotulo(missoes, "TituloMissoes", "MISSÕES", UDim2.new(0, 12, 0, 6), UiTheme.Dourado, 16)
	tituloMissoes.Size = UDim2.new(1, -56, 0, 24)
	local abaPrincipais = botao(missoes, "AbaPrincipais", "Missões Principais", UDim2.new(0, 12, 0, 32), function()
		Hud.mostrarAbaMissoes("Principais")
	end, UDim2.new(0.5, -18, 0, 30), UiTheme.Dourado)
	abaPrincipais.TextColor3 = Color3.fromRGB(20, 24, 34)
	botao(missoes, "AbaDiarias", "Missões Diárias", UDim2.new(0.5, 6, 0, 32), function()
		Hud.mostrarAbaMissoes("Diarias")
	end, UDim2.new(0.5, -18, 0, 30), Color3.fromRGB(70, 78, 92))
	local capituloLabel = rotulo(missoes, "Capitulo", "CAPÍTULO 1", UDim2.new(0, 12, 0, 68), UiTheme.Dourado, 13)
	capituloLabel.Size = UDim2.new(1, -64, 0, 18)
	local viraEm = rotulo(missoes, "ViraEm", "", UDim2.new(0, 12, 0, 68), Color3.fromRGB(170, 180, 196), 12)
	viraEm.Size = UDim2.new(1, -64, 0, 18)
	viraEm.Visible = false

	-- Cria uma linha de missão: texto, barra e botão de resgate individual.
	local function criarLinhaMissao(pai: Instance, prefixo: string, indice: number): Frame
		local linha = Instance.new("Frame")
		linha.Name = prefixo .. indice
		linha.BackgroundTransparency = 1
		linha.BorderSizePixel = 0
		linha.LayoutOrder = indice
		linha.Parent = pai
		local txt = rotulo(linha, "Txt" .. indice, "—", UDim2.new(0, 6, 0, 2), nil, 13)
		txt.Size = UDim2.new(1, -156, 0, 20)
		ajustarTexto(txt, 12, 15)
		-- Barra de progresso: fundo escuro e preenchimento verde/ciano.
		local barraFundo = Instance.new("Frame")
		barraFundo.Name = "BarraFundo"
		barraFundo.Size = UDim2.new(1, -156, 0, 8)
		barraFundo.Position = UDim2.new(0, 6, 0, 26)
		barraFundo.BackgroundColor3 = Color3.fromRGB(44, 50, 68)
		barraFundo.BorderSizePixel = 0
		barraFundo.Parent = linha
		local cantoBarraInterno = Instance.new("UICorner")
		cantoBarraInterno.CornerRadius = UDim.new(1, 0)
		cantoBarraInterno.Parent = barraFundo
		local barra = Instance.new("Frame")
		barra.Name = "Barra"
		barra.Size = UDim2.new(0, 0, 1, 0)
		barra.BackgroundColor3 = UiTheme.Verde
		barra.BorderSizePixel = 0
		barra.Parent = barraFundo
		local cantoFill = Instance.new("UICorner")
		cantoFill.CornerRadius = UDim.new(1, 0)
		cantoFill.Parent = barra
		local prog = rotulo(linha, "Prog" .. indice, "0/0", UDim2.new(0, 6, 0, 38), Color3.fromRGB(190, 200, 216), 12)
		prog.Size = UDim2.new(1, -156, 0, 14)
		local bt = botao(linha, "Bt" .. indice, "RESGATAR", UDim2.new(1, -144, 0, 10), function()
			local id = linha:GetAttribute("MissaoId")
			if typeof(id) == "string" and id ~= "" then
				evento:FireServer("ResgatarMissao", id)
			end
		end, UDim2.new(0, 138, 0, 36), UiTheme.Verde)
		bt.Visible = false
		return linha
	end

	-- Lista principal: 5 missões do capítulo atual.
	local listaPrincipais = Instance.new("ScrollingFrame")
	listaPrincipais.Name = "ListaPrincipais"
	listaPrincipais.Size = UDim2.new(1, -20, 1, -96)
	listaPrincipais.Position = UDim2.new(0, 10, 0, 90)
	listaPrincipais.BackgroundTransparency = 1
	listaPrincipais.BorderSizePixel = 0
	listaPrincipais.ScrollBarThickness = 6
	listaPrincipais.ScrollBarImageColor3 = UiTheme.Dourado
	listaPrincipais.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaPrincipais.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaPrincipais.ScrollingDirection = Enum.ScrollingDirection.Y
	listaPrincipais.Parent = missoes
	-- Respiro na base: o botão da 5ª missão nunca cola na borda.
	local padPrincipais = Instance.new("UIPadding")
	padPrincipais.PaddingRight = UDim.new(0, 8)
	padPrincipais.PaddingBottom = UDim.new(0, 6)
	padPrincipais.Parent = listaPrincipais
	local gradePrincipais = Instance.new("UIGridLayout")
	gradePrincipais.CellSize = UDim2.new(1, -4, 0, 58)
	gradePrincipais.CellPadding = UDim2.new(0, 0, 0, 6)
	gradePrincipais.SortOrder = Enum.SortOrder.LayoutOrder
	gradePrincipais.Parent = listaPrincipais
	for i = 1, 5 do
		criarLinhaMissao(listaPrincipais, "Principal", i)
	end

	-- Lista diária: 4 missões do dia com recompensa e resgate individual.
	local listaDiarias = Instance.new("ScrollingFrame")
	listaDiarias.Name = "ListaDiarias"
	listaDiarias.Size = UDim2.new(1, -20, 1, -96)
	listaDiarias.Position = UDim2.new(0, 10, 0, 90)
	listaDiarias.BackgroundTransparency = 1
	listaDiarias.BorderSizePixel = 0
	listaDiarias.ScrollBarThickness = 6
	listaDiarias.ScrollBarImageColor3 = UiTheme.Dourado
	listaDiarias.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaDiarias.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaDiarias.ScrollingDirection = Enum.ScrollingDirection.Y
	listaDiarias.Visible = false
	listaDiarias.Parent = missoes
	local padDiarias = Instance.new("UIPadding")
	padDiarias.PaddingRight = UDim.new(0, 8)
	padDiarias.PaddingBottom = UDim.new(0, 6)
	padDiarias.Parent = listaDiarias
	local gradeDiarias = Instance.new("UIGridLayout")
	gradeDiarias.CellSize = UDim2.new(1, -4, 0, 58)
	gradeDiarias.CellPadding = UDim2.new(0, 0, 0, 6)
	gradeDiarias.SortOrder = Enum.SortOrder.LayoutOrder
	gradeDiarias.Parent = listaDiarias
	for i = 1, 4 do
		criarLinhaMissao(listaDiarias, "Diaria", i)
	end
	-- Aba inicial já pintada: a ativa nasce dourada e em negrito.
	Hud.mostrarAbaMissoes("Principais")

	-- Admin (B7): 4 grupos; acesso so para quem o servidor autoriza.
	local admin = janela("JanelaAdmin", UDim2.fromScale(0.74, 0.80))
	local limiteAdmin = Instance.new("UISizeConstraint")
	limiteAdmin.MaxSize = Vector2.new(900, 560)
	limiteAdmin.MinSize = Vector2.new(420, 300)
	limiteAdmin.Parent = admin
	local tituloAdmin = rotulo(admin, "TituloAdmin", "PAINEL ADM", UDim2.new(0, 18, 0, 8), UiTheme.Dourado, 24)
	tituloAdmin.Size = UDim2.new(1, -72, 0, 30)
	tituloAdmin.Font = UiTheme.Titulo
	tituloAdmin.TextXAlignment = Enum.TextXAlignment.Left
	tituloAdmin.TextStrokeTransparency = 1
	tituloAdmin:SetAttribute("SemContorno", true)
	local abasAdmin = Instance.new("Frame")
	abasAdmin.Name = "AbasAdmin"
	abasAdmin.Position = UDim2.new(0, 14, 0, 42)
	abasAdmin.Size = UDim2.new(1, -28, 0, 36)
	abasAdmin.BackgroundTransparency = 1
	abasAdmin.Parent = admin
	local filaAbas = Instance.new("UIListLayout")
	filaAbas.FillDirection = Enum.FillDirection.Horizontal
	filaAbas.Padding = UDim.new(0, 8)
	filaAbas.SortOrder = Enum.SortOrder.LayoutOrder
	filaAbas.Parent = abasAdmin
	for i, aba in ipairs(AdminConfig.Abas) do
		local btAba = UiTheme.botao({
			pai = abasAdmin,
			nome = "Aba_" .. aba.Id,
			texto = aba.Titulo,
			tamanho = UDim2.new(0.25, -6, 1, 0),
			cor = Color3.fromRGB(38, 45, 62),
			fonte = UiTheme.CorpoBold,
			tamanhoTexto = 14,
			minTexto = 12,
			raio = 9,
			clique = function()
				Hud.mostrarAbaAdmin(aba.Id)
			end,
		})
		btAba.LayoutOrder = i
		btAba.TextColor3 = Color3.fromRGB(215, 224, 240)
		btAba.TextStrokeTransparency = 0.9
		btAba:SetAttribute("SemContorno", true)
		local fundoAba = btAba:FindFirstChild("Fundo")
		if fundoAba and fundoAba:IsA("GuiObject") then
			local bordaAba = fundoAba:FindFirstChild("Borda")
			if bordaAba and bordaAba:IsA("UIStroke") then
				bordaAba.Thickness = 1
				bordaAba.Transparency = 0.5
			end
		end
	end
	local conteudoAdmin = Instance.new("Frame")
	conteudoAdmin.Name = "Conteudo"
	conteudoAdmin.Size = UDim2.new(1, -28, 1, -222)
	conteudoAdmin.Position = UDim2.new(0, 14, 0, 86)
	conteudoAdmin.BackgroundTransparency = 1
	conteudoAdmin.Parent = admin
	AdminPanel.montar(admin, evento, Hud.aviso)
	Hud.mostrarAbaAdmin(AdminConfig.Abas[1].Id)
	local resultadoAdmin = rotulo(admin, "Resultado", "", UDim2.new(0, 18, 1, -24), UiTheme.Verde, 13)
	resultadoAdmin.Size = UDim2.new(1, -36, 0, 20)
	resultadoAdmin.Font = Enum.Font.GothamBold
	resultadoAdmin.TextXAlignment = Enum.TextXAlignment.Left
	resultadoAdmin.TextStrokeTransparency = 1

	-- Presentes por tempo online: cards com recompensa exata e cronômetro vivo.
	-- PRESENTES de Sessão: cards com barra de tempo e estados claros.
	local presentes = janela("JanelaPresentes", UDim2.new(0, 520, 0, 438))
	local tituloPresentes =
		rotulo(presentes, "TituloPresentes", "PRESENTES", UDim2.new(0, 16, 0, 10), UiTheme.Dourado, 20)
	tituloPresentes.Size = UDim2.new(1, -72, 0, 26)
	tituloPresentes.Font = UiTheme.Titulo
	tituloPresentes.TextStrokeTransparency = 1
	-- Estado vazio: aparece quando os seis presentes do dia já foram coletados.
	local presentesTudo = rotulo(
		presentes,
		"TudoResgatado",
		"Todos os presentes de hoje já foram resgatados — volte amanhã!",
		UDim2.new(0, 16, 0, 36),
		UiTheme.Verde,
		12
	)
	presentesTudo.Size = UDim2.new(1, -32, 0, 14)
	presentesTudo.Font = UiTheme.CorpoBold
	presentesTudo.TextXAlignment = Enum.TextXAlignment.Left
	presentesTudo.Visible = false
	local listaPresentes = Instance.new("ScrollingFrame")
	listaPresentes.Name = "Lista"
	listaPresentes.Size = UDim2.new(1, -20, 1, -64)
	listaPresentes.Position = UDim2.new(0, 10, 0, 52)
	listaPresentes.BackgroundTransparency = 1
	listaPresentes.BorderSizePixel = 0
	listaPresentes.ScrollBarThickness = 4
	listaPresentes.ScrollBarImageColor3 = UiTheme.Dourado
	-- Canvas automático: a grade 2×3 cresce sozinha.
	listaPresentes.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaPresentes.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaPresentes.ScrollingDirection = Enum.ScrollingDirection.Y
	listaPresentes.Parent = presentes
	local gradePresentes = Instance.new("UIGridLayout")
	gradePresentes.CellSize = UDim2.new(0.5, -6, 0, 112)
	gradePresentes.CellPadding = UDim2.new(0, 8, 0, 8)
	gradePresentes.SortOrder = Enum.SortOrder.LayoutOrder
	gradePresentes.Parent = listaPresentes
	for i, info in ipairs(Config.Presentes) do
		criarCartaoPresente(listaPresentes, i, info)
	end

	-- Códigos promocionais: título, dica e campo estilizado.
	local codigos = janela("JanelaCodigosLegacy", UDim2.new(0, 380, 0, 196))
	local tituloCodigos =
		rotulo(codigos, "TituloCodigos", "CÓDIGOS PROMOCIONAIS", UDim2.new(0, 14, 0, 10), UiTheme.Dourado, 16)
	tituloCodigos.Size = UDim2.new(1, -64, 0, 24)
	local dicaCodigos = rotulo(
		codigos,
		"DicaCodigos",
		"Digite o código exatamente como recebeu.",
		UDim2.new(0, 14, 0, 34),
		Color3.fromRGB(170, 180, 196),
		12
	)
	dicaCodigos.Size = UDim2.new(1, -28, 0, 18)
	local caixa = Instance.new("TextBox")
	caixa.Name = "Campo"
	caixa.Size = UDim2.new(1, -28, 0, 36)
	caixa.Position = UDim2.new(0, 14, 0, 60)
	caixa.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
	caixa.Text = ""
	caixa.PlaceholderText = "Ex.: AETHER2025"
	caixa.PlaceholderColor3 = Color3.fromRGB(140, 150, 166)
	caixa.TextColor3 = Color3.new(1, 1, 1)
	caixa.TextSize = 16
	caixa.Font = Enum.Font.GothamBold
	caixa.ClearTextOnFocus = false
	caixa.Parent = codigos
	local cantoCaixa = Instance.new("UICorner")
	cantoCaixa.CornerRadius = UDim.new(0, 8)
	cantoCaixa.Parent = caixa
	local bordaCaixa = Instance.new("UIStroke")
	bordaCaixa.Color = UiTheme.Dourado
	bordaCaixa.Thickness = 1.5
	bordaCaixa.Transparency = 0.35
	bordaCaixa.Parent = caixa
	local padCaixa = Instance.new("UIPadding")
	padCaixa.PaddingLeft = UDim.new(0, 10)
	padCaixa.PaddingRight = UDim.new(0, 10)
	padCaixa.Parent = caixa
	botao(codigos, "BtCodigo", "RESGATAR CÓDIGO", UDim2.new(0, 14, 0, 108), function()
		if caixa.Text ~= "" then
			evento:FireServer("Codigo", caixa.Text)
		end
	end, UDim2.new(1, -28, 0, 40), UiTheme.Dourado)
	local rodapeCodigos = rotulo(
		codigos,
		"RodapeCodigos",
		"Cada código vale uma vez por conta.",
		UDim2.new(0, 14, 0, 156),
		Color3.fromRGB(200, 212, 230),
		12
	)
	rodapeCodigos.Size = UDim2.new(1, -28, 0, 16)
	rodapeCodigos.TextStrokeTransparency = 1
	rodapeCodigos:SetAttribute("SemContorno", true)

	-- ===== Hub de Códigos (tema escuro do Design System) =====
	-- Painel compacto: campo, CTA, faixa fixa de feedback e progresso.
	local hub = Instance.new("Frame")
	hub.Name = "JanelaCodigosHub"
	hub.AnchorPoint = Vector2.new(0.5, 0.5)
	hub.Position = UDim2.fromScale(0.5, 0.5)
	hub.Size = UDim2.fromOffset(460, 392)
	hub.BackgroundColor3 = UiTheme.Fundo
	hub.BorderSizePixel = 0
	hub.Visible = false
	hub.ZIndex = 10
	hub.Parent = gui

	local cantoHub = Instance.new("UICorner")
	cantoHub.CornerRadius = UDim.new(0, 20)
	cantoHub.Parent = hub
	local bordaHub = Instance.new("UIStroke")
	bordaHub.Color = Color3.fromRGB(96, 120, 170)
	bordaHub.Thickness = 2
	bordaHub.Transparency = 0.15
	bordaHub.Parent = hub
	local gradienteHub = Instance.new("UIGradient")
	gradienteHub.Rotation = 90
	gradienteHub.Color = ColorSequence.new(Color3.fromRGB(30, 36, 56), Color3.fromRGB(18, 22, 34))
	gradienteHub.Parent = hub

	-- Sombra suave atrás do card.
	local sombraHub = Instance.new("Frame")
	sombraHub.Name = "Sombra"
	sombraHub.Size = UDim2.new(1, 0, 1, 0)
	sombraHub.Position = UDim2.new(0, 8, 0, 10)
	sombraHub.BackgroundColor3 = Color3.fromRGB(6, 8, 14)
	sombraHub.BackgroundTransparency = 0.45
	sombraHub.BorderSizePixel = 0
	sombraHub.ZIndex = 9
	sombraHub.Parent = hub
	local cantoSombra = Instance.new("UICorner")
	cantoSombra.CornerRadius = UDim.new(0, 20)
	cantoSombra.Parent = sombraHub

	local tituloHub = Instance.new("TextLabel")
	tituloHub.Name = "Titulo"
	tituloHub.Position = UDim2.new(0, 22, 0, 16)
	tituloHub.Size = UDim2.new(1, -92, 0, 34)
	tituloHub.BackgroundTransparency = 1
	tituloHub.Text = "CÓDIGOS"
	tituloHub.TextColor3 = UiTheme.Dourado
	tituloHub.Font = UiTheme.Titulo
	tituloHub.TextSize = 28
	tituloHub.TextXAlignment = Enum.TextXAlignment.Left
	tituloHub.TextStrokeTransparency = 1
	tituloHub.ZIndex = 12
	tituloHub.Parent = hub
	local subtituloHub = Instance.new("TextLabel")
	subtituloHub.Name = "Subtitulo"
	subtituloHub.Position = UDim2.new(0, 22, 0, 52)
	subtituloHub.Size = UDim2.new(1, -44, 0, 18)
	subtituloHub.BackgroundTransparency = 1
	subtituloHub.Text = "Prêmios de lançamento e bônus da comunidade"
	subtituloHub.TextColor3 = Color3.fromRGB(200, 212, 230)
	subtituloHub.Font = UiTheme.Corpo
	subtituloHub.TextSize = 13
	subtituloHub.TextStrokeTransparency = 1
	subtituloHub.TextXAlignment = Enum.TextXAlignment.Left
	subtituloHub:SetAttribute("SemContorno", true)
	subtituloHub.ZIndex = 12
	subtituloHub.Parent = hub

	-- X vermelho glossy via Design System.
	local fecharHub = UiTheme.botao({
		pai = hub,
		nome = "Fechar",
		texto = "X",
		posicao = UDim2.new(1, -62, 0, 14),
		tamanho = UDim2.fromOffset(44, 44),
		cor = UiTheme.Vermelho,
		clique = function()
			Hud.alternar("")
		end,
		raio = 12,
		fonte = UiTheme.Titulo,
		tamanhoTexto = 22,
		minTexto = 18,
	})
	fecharHub.ZIndex = 13
	local fundoFecharHub = fecharHub:FindFirstChild("Fundo")
	if fundoFecharHub and fundoFecharHub:IsA("GuiObject") then
		fundoFecharHub.ZIndex = 12
	end

	-- Campo de alto contraste: fundo escuro azulado e texto branco.
	local campo = Instance.new("TextBox")
	campo.Name = "Campo"
	campo.Position = UDim2.new(0, 22, 0, 84)
	campo.Size = UDim2.new(1, -44, 0, 50)
	campo.BackgroundColor3 = Color3.fromRGB(32, 38, 56)
	campo.Text = ""
	campo.PlaceholderText = "Digite seu código..."
	campo.PlaceholderColor3 = Color3.fromRGB(162, 174, 196)
	campo.TextColor3 = Color3.new(1, 1, 1)
	campo.TextSize = 20
	campo.Font = UiTheme.CorpoBold
	campo.ClearTextOnFocus = false
	campo.ZIndex = 12
	campo.Parent = hub
	local cantoCampo = Instance.new("UICorner")
	cantoCampo.CornerRadius = UDim.new(0, 12)
	cantoCampo.Parent = campo
	local bordaCampo = Instance.new("UIStroke")
	bordaCampo.Name = "Borda"
	bordaCampo.Color = Color3.fromRGB(90, 110, 152)
	bordaCampo.Thickness = 2
	bordaCampo.Parent = campo
	local padCampo = Instance.new("UIPadding")
	padCampo.PaddingLeft = UDim.new(0, 16)
	padCampo.PaddingRight = UDim.new(0, 16)
	padCampo.Parent = campo

	-- CTA verde via Design System.
	local btHub = UiTheme.botao({
		pai = hub,
		nome = "Resgatar",
		texto = "RESGATAR",
		posicao = UDim2.new(0, 22, 0, 146),
		tamanho = UDim2.new(1, -44, 0, 48),
		cor = UiTheme.sucesso,
		raio = 12,
		fonte = UiTheme.CorpoBlack,
		tamanhoTexto = 20,
		minTexto = 14,
	})
	btHub.ZIndex = 13
	local fundoBtHub = btHub:FindFirstChild("Fundo")
	if fundoBtHub and fundoBtHub:IsA("GuiObject") then
		fundoBtHub.ZIndex = 12
	end

	-- Faixa fixa de feedback: nunca sobrepõe outros textos.
	local statusFundo = Instance.new("Frame")
	statusFundo.Name = "StatusFundo"
	statusFundo.Position = UDim2.new(0, 22, 0, 204)
	statusFundo.Size = UDim2.new(1, -44, 0, 38)
	statusFundo.BackgroundColor3 = Color3.fromRGB(28, 34, 50)
	statusFundo.BorderSizePixel = 0
	statusFundo.ZIndex = 11
	statusFundo.Parent = hub
	local cantoStatus = Instance.new("UICorner")
	cantoStatus.CornerRadius = UDim.new(0, 10)
	cantoStatus.Parent = statusFundo
	local bordaStatus = Instance.new("UIStroke")
	bordaStatus.Color = Color3.fromRGB(70, 88, 120)
	bordaStatus.Thickness = 1.2
	bordaStatus.Transparency = 0.3
	bordaStatus.Parent = statusFundo
	local statusHub = Instance.new("TextLabel")
	statusHub.Name = "Status"
	statusHub.Size = UDim2.new(1, -16, 1, 0)
	statusHub.Position = UDim2.new(0, 8, 0, 0)
	statusHub.BackgroundTransparency = 1
	statusHub.Text = "Cada código vale uma vez por conta."
	statusHub.TextColor3 = Color3.fromRGB(200, 212, 230)
	statusHub.Font = UiTheme.CorpoBold
	statusHub.TextSize = 13
	statusHub.TextStrokeTransparency = 1
	statusHub:SetAttribute("SemContorno", true)
	statusHub.TextWrapped = true
	statusHub.ZIndex = 13
	statusHub.Parent = statusFundo

	-- Progresso: códigos resgatados na conta com contador e barra.
	local painelProgresso = Instance.new("Frame")
	painelProgresso.Name = "Progresso"
	painelProgresso.Position = UDim2.new(0, 22, 0, 252)
	painelProgresso.Size = UDim2.new(1, -44, 0, 78)
	painelProgresso.BackgroundColor3 = Color3.fromRGB(28, 34, 50)
	painelProgresso.BorderSizePixel = 0
	painelProgresso.ZIndex = 11
	painelProgresso.Parent = hub
	local cantoProg = Instance.new("UICorner")
	cantoProg.CornerRadius = UDim.new(0, 14)
	cantoProg.Parent = painelProgresso
	local bordaProg = Instance.new("UIStroke")
	bordaProg.Color = Color3.fromRGB(70, 88, 120)
	bordaProg.Thickness = 1.4
	bordaProg.Transparency = 0.25
	bordaProg.Parent = painelProgresso
	local rotuloProg = Instance.new("TextLabel")
	rotuloProg.Name = "Rotulo"
	rotuloProg.Size = UDim2.new(1, -28, 0, 18)
	rotuloProg.Position = UDim2.new(0, 14, 0, 12)
	rotuloProg.BackgroundTransparency = 1
	rotuloProg.Text = "CÓDIGOS RESGATADOS"
	rotuloProg.TextColor3 = Color3.fromRGB(200, 212, 230)
	rotuloProg.Font = UiTheme.CorpoBold
	rotuloProg.TextSize = 13
	rotuloProg.TextStrokeTransparency = 1
	rotuloProg.TextXAlignment = Enum.TextXAlignment.Left
	rotuloProg:SetAttribute("SemContorno", true)
	rotuloProg.ZIndex = 13
	rotuloProg.Parent = painelProgresso
	local contagemProg = Instance.new("TextLabel")
	contagemProg.Name = "Contagem"
	contagemProg.Size = UDim2.new(1, -28, 0, 18)
	contagemProg.Position = UDim2.new(0, 14, 0, 12)
	contagemProg.BackgroundTransparency = 1
	contagemProg.Text = "0 / 0"
	contagemProg.TextColor3 = UiTheme.Ciano
	contagemProg.Font = UiTheme.CorpoBlack
	contagemProg.TextSize = 14
	contagemProg.TextXAlignment = Enum.TextXAlignment.Right
	contagemProg.ZIndex = 13
	contagemProg.Parent = painelProgresso
	local fundoBarraCod = Instance.new("Frame")
	fundoBarraCod.Name = "BarraFundo"
	fundoBarraCod.Size = UDim2.new(1, -28, 0, 12)
	fundoBarraCod.Position = UDim2.new(0, 14, 0, 44)
	fundoBarraCod.BackgroundColor3 = Color3.fromRGB(48, 56, 78)
	fundoBarraCod.BorderSizePixel = 0
	fundoBarraCod.ClipsDescendants = true
	fundoBarraCod.ZIndex = 13
	fundoBarraCod.Parent = painelProgresso
	local cantoBarraCod = Instance.new("UICorner")
	cantoBarraCod.CornerRadius = UDim.new(1, 0)
	cantoBarraCod.Parent = fundoBarraCod
	local barraCod = Instance.new("Frame")
	barraCod.Name = "Fill"
	barraCod.Size = UDim2.fromScale(0, 1)
	barraCod.BackgroundColor3 = UiTheme.Ciano
	barraCod.BorderSizePixel = 0
	barraCod.ZIndex = 14
	barraCod.Parent = fundoBarraCod
	local cantoFillCod = Instance.new("UICorner")
	cantoFillCod.CornerRadius = UDim.new(1, 0)
	cantoFillCod.Parent = barraCod

	local dicaHub = Instance.new("TextLabel")
	dicaHub.Name = "Dica"
	dicaHub.Position = UDim2.new(0, 22, 0, 344)
	dicaHub.Size = UDim2.new(1, -44, 0, 20)
	dicaHub.BackgroundTransparency = 1
	dicaHub.Text = "Siga @AetherForge nas redes para novos códigos"
	dicaHub.TextColor3 = Color3.fromRGB(200, 212, 230)
	dicaHub.Font = UiTheme.Corpo
	dicaHub.TextSize = 12
	dicaHub.TextStrokeTransparency = 1
	dicaHub:SetAttribute("SemContorno", true)
	dicaHub.ZIndex = 12
	dicaHub.Parent = hub

	-- Escala usada pela mola de sucesso (UIScale não mexe no layout).
	local escalaHub = Instance.new("UIScale")
	escalaHub.Scale = 1
	escalaHub.Parent = hub

	-- Camada de partículas: por cima do card, sem recortar.
	local particulasHub = Instance.new("Frame")
	particulasHub.Name = "Particulas"
	particulasHub.Size = UDim2.fromScale(1, 1)
	particulasHub.BackgroundTransparency = 1
	particulasHub.ZIndex = 20
	particulasHub.Parent = hub

	hubCodigos = hub
	hubCampo = campo
	hubStatus = statusHub
	hubProgresso = contagemProg
	hubBarra = barraCod
	hubEscala = escalaHub
	hubDica = dicaHub
	-- Chip de saldo compacto no topo do hub (acima do conteúdo, ao lado do X).
	SaldoChip.garantir(hub, UDim2.new(1, -72, 0, 10), 30)

	btHub.MouseButton1Click:Connect(function()
		if hubOcupado then
			return
		end
		local texto = string.upper((string.gsub(campo.Text, "%s+", "")))
		if texto == "" then
			Hud.codigoErro("vazio")
			return
		end
		hubOcupado = true
		statusHub.Text = "Verificando..."
		statusHub.TextColor3 = UiTheme.Ciano
		-- Afunda 4 px e volta: peso físico do botão.
		TweenService:Create(btHub, TweenInfo.new(0.08), { Position = UDim2.new(0, 22, 0, 150) }):Play()
		task.delay(0.1, function()
			if btHub.Parent then
				TweenService:Create(btHub, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Position = UDim2.new(0, 22, 0, 146),
				}):Play()
			end
		end)
		task.delay(4, function()
			hubOcupado = false
		end)
		evento:FireServer("Codigo", texto)
	end)

	-- Poções: frascos comprados com Gemas e ativados na hora.
	local pocoes = janela("JanelaPocoes", UDim2.fromScale(0.62, 0.66))
	local tituloPocoes = rotulo(pocoes, "TituloPocoes", "POÇÕES DE BOOST", UDim2.new(0, 14, 0, 10), UiTheme.Roxo, 16)
	tituloPocoes.Size = UDim2.new(1, -64, 0, 24)

	-- Selos de boost ativo: um por tipo, com o tempo restante em m:ss.
	local ativosPocoes = Instance.new("Frame")
	ativosPocoes.Name = "Ativos"
	ativosPocoes.Size = UDim2.new(1, -28, 0, 24)
	ativosPocoes.Position = UDim2.new(0, 14, 0, 36)
	ativosPocoes.BackgroundTransparency = 1
	ativosPocoes.Parent = pocoes
	local CORES_POCOES: { [string]: Color3 } = {
		Dano = UiTheme.Ciano,
		Ouro = UiTheme.Dourado,
		Velocidade = UiTheme.Verde,
	}
	for i, tipo in ipairs(BoostConfig.Ordem) do
		local selo = Instance.new("TextLabel")
		selo.Name = "Selo" .. tipo
		-- Três colunas iguais: nenhum selo empurra o vizinho.
		selo.Size = UDim2.new(0.333, -6, 0, 24)
		selo.Position = UDim2.new(0.333 * (i - 1), 0, 0, 0)
		selo.BackgroundColor3 = UiTheme.Cartao
		selo.BorderSizePixel = 0
		selo.Text = ""
		selo.TextColor3 = CORES_POCOES[tipo] or UiTheme.Texto
		selo.TextSize = 12
		selo.Font = Enum.Font.GothamBold
		selo.TextTruncate = Enum.TextTruncate.AtEnd
		selo.Visible = false
		selo.ZIndex = 3
		selo.Parent = ativosPocoes
		local cantoSelo = Instance.new("UICorner")
		cantoSelo.CornerRadius = UDim.new(0, 6)
		cantoSelo.Parent = selo
	end

	-- Seis frascos: duas colunas (15 e 30 min) por tipo.
	local IDS_POCOES = { "dano_15", "dano_30", "ouro_15", "ouro_30", "vel_15", "vel_30" }
	for i, id in ipairs(IDS_POCOES) do
		local item = BoostConfig.Itens[id]
		if item then
			local texto = string.format(
				"%s +%d%%\n%d min · 💎 %d",
				item.Tipo,
				math.floor(item.Bonus * 100),
				item.Duracao // 60,
				item.Gemas
			)
			local coluna = (i - 1) % 2
			local fila = (i - 1) // 2
			local pos = if coluna == 0
				then UDim2.new(0, 14, 0, 68 + fila * 60)
				else UDim2.new(0.5, 6, 0, 68 + fila * 60)
			local comprar = botao(pocoes, "Comprar_" .. id, texto, pos, function()
				evento:FireServer("BuyBoostPotion", id)
			end, UDim2.new(0.5, -20, 0, 52), CORES_POCOES[item.Tipo])
			-- Duas linhas fixas: efeito em cima, preço embaixo.
			comprar.TextScaled = false
			comprar.TextWrapped = true
			comprar.TextSize = 13
			local limite = comprar:FindFirstChildOfClass("UITextSizeConstraint")
			if limite then
				limite:Destroy()
			end
		end
	end

	-- Inventário rolável: só aparece o frasco que o jogador possui.
	rotulo(pocoes, "TituloFrascos", "SEUS FRASCOS", UDim2.new(0, 14, 0, 252), UiTheme.Ciano, 14)
	local frascos = Instance.new("ScrollingFrame")
	frascos.Name = "Frascos"
	frascos.Size = UDim2.new(1, -28, 1, -286)
	frascos.Position = UDim2.new(0, 14, 0, 272)
	frascos.BackgroundTransparency = 1
	frascos.BorderSizePixel = 0
	frascos.ScrollBarThickness = 4
	frascos.ScrollBarImageColor3 = UiTheme.Dourado
	frascos.CanvasSize = UDim2.new(0, 0, 0, 0)
	frascos.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frascos.ScrollingDirection = Enum.ScrollingDirection.Y
	frascos.Parent = pocoes
	local pilhaFrascos = Instance.new("UIListLayout")
	pilhaFrascos.Padding = UDim.new(0, 4)
	pilhaFrascos.SortOrder = Enum.SortOrder.LayoutOrder
	pilhaFrascos.Parent = frascos
	for i, id in ipairs(IDS_POCOES) do
		local item = BoostConfig.Itens[id]
		if item then
			local usar = Instance.new("TextButton")
			usar.Name = "Frasco_" .. id
			usar.Size = UDim2.new(1, -8, 0, 28)
			usar.BackgroundColor3 = UiTheme.Cartao
			usar.BorderSizePixel = 0
			usar.Text = ""
			usar.TextColor3 = UiTheme.Texto
			usar.TextSize = 13
			usar.Font = UiTheme.Corpo
			usar.TextXAlignment = Enum.TextXAlignment.Left
			usar.LayoutOrder = i
			usar.Visible = false
			usar.ZIndex = 3
			usar.Parent = frascos
			local canto = Instance.new("UICorner")
			canto.CornerRadius = UDim.new(0, 6)
			canto.Parent = usar
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 10)
			pad.Parent = usar
			usar.MouseButton1Click:Connect(function()
				SfxPlayer.tocar("potion_use")
				evento:FireServer("ActivateBoostPotion", id)
			end)
		end
	end

	-- Estado central -> selos e frascos; relogio proprio de 1 Hz (so texto/visibilidade).
	local function atualizarPocoes()
		local ativos: { [string]: any } = estadoAtual.ActiveBoosts or {}
		local inv: { [string]: number } = estadoAtual.BoostInventory or {}
		local agora = os.time()
		for _, tipo in ipairs(BoostConfig.Ordem) do
			local selo = ativosPocoes:FindFirstChild("Selo" .. tipo)
			if selo and selo:IsA("TextLabel") then
				local b = ativos[tipo]
				local resta = if b and type(b.ExpiresAt) == "number" then math.floor(b.ExpiresAt - agora) else 0
				selo.Visible = resta > 0
				if resta > 0 then
					local mult = if type(b.Multiplier) == "number" then b.Multiplier else 1
					selo.Text =
						string.format("%s +%d%% - %d:%02d", tipo, math.floor((mult - 1) * 100), resta // 60, resta % 60)
				end
			end
		end
		for _, id in ipairs(IDS_POCOES) do
			local usar = frascos:FindFirstChild("Frasco_" .. id)
			local item = BoostConfig.Itens[id]
			if usar and usar:IsA("TextButton") and item then
				local qtd = inv[id] or 0
				usar.Visible = qtd > 0
				if qtd > 0 then
					usar.Text = string.format(
						"Usar - %s +%d%% - %d min   (x%d)",
						item.Tipo,
						math.floor(item.Bonus * 100),
						item.Duracao // 60,
						qtd
					)
				end
			end
		end
	end
	atualizarPocoes()
	task.spawn(function()
		while pocoes.Parent and gui and gui.Parent do
			task.wait(1)
			-- Atualiza apenas quando o painel lateral de pocoes esta visivel.
			if pocoes.Visible then
				atualizarPocoes()
			end
		end
	end)

	-- ESC fecha qualquer modal aberto e limpa o estado atual.
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape then
			-- Estado central: esconde janelas e o escurecimento de uma vez.
			Hud.alternar("")
		end
	end)

	-- Timer dos boosts na Loja: usa a mesma fonte unica dos cards de pocao.
	task.spawn(function()
		while gui and gui.Parent do
			task.wait(1)
			local g = gui
			if not (g and g.Parent) then
				break
			end
			local jl = g:FindFirstChild("JanelaLoja")
			if jl and jl:IsA("Frame") and jl.Visible then
				local conteudo = jl:FindFirstChild("Conteudo")
				local pagina = conteudo and conteudo:FindFirstChild("Pagina_Pocoes")
				if pagina and pagina:IsA("GuiObject") and pagina.Visible then
					atualizarPocoesLoja(estadoAtual)
				end
			end
		end
	end)

	-- Camadas explicitas (ZIndexBehavior Global): HUD (2) < escurecimento (5)
	-- < janela (10) < conteudo (11+). O X e o ultimo a receber clique.
	local function subirConteudo(d: Instance)
		if d.Name == "ChipSaldo" or d:FindFirstAncestor("ChipSaldo") then
			return
		end
		if d:IsA("ScrollingFrame") and d.BackgroundTransparency > 0.05 then
			-- Listas/rolagens ganham painel escuro translúcido (nunca o cinza padrão).
			d.BackgroundColor3 = Color3.fromRGB(12, 16, 26)
			d.BackgroundTransparency = 0.15
		end
		if d:IsA("GuiObject") and d.ZIndex < 11 then
			d.ZIndex = 11
		end
	end
	-- Estático: +10 preserva a ordem relativa (texto acima do Fundo do botão).
	local function deslocarConteudo(d: Instance)
		-- O chip de saldo tem camada própria (30) e não entra no deslocamento.
		if d.Name == "ChipSaldo" or d:FindFirstAncestor("ChipSaldo") then
			return
		end
		if d:IsA("ScrollingFrame") and d.BackgroundTransparency > 0.05 then
			d.BackgroundColor3 = Color3.fromRGB(12, 16, 26)
			d.BackgroundTransparency = 0.15
		end
		if d:IsA("GuiObject") then
			d.ZIndex = math.max(11, d.ZIndex + 10)
		end
	end
	-- Configurações: tema escuro, toggles PT-BR via Design System e versão do jogo.
	local config = janela("JanelaConfig", UDim2.new(0, 560, 0, 420))
	local tituloConfig = Instance.new("TextLabel")
	tituloConfig.Name = "TituloConfig"
	tituloConfig.BackgroundTransparency = 1
	tituloConfig.Position = UDim2.new(0, 20, 0, 14)
	tituloConfig.Size = UDim2.new(1, -284, 0, 30)
	tituloConfig.Text = "CONFIGURAÇÕES"
	tituloConfig.Font = UiTheme.Titulo
	tituloConfig.TextSize = 22
	tituloConfig.TextColor3 = UiTheme.Dourado
	tituloConfig.TextStrokeTransparency = 1
	tituloConfig.TextXAlignment = Enum.TextXAlignment.Left
	tituloConfig.ZIndex = 12
	tituloConfig.Parent = config
	local subtituloConfig = Instance.new("TextLabel")
	subtituloConfig.Name = "Subtitulo"
	subtituloConfig.BackgroundTransparency = 1
	subtituloConfig.Position = UDim2.new(0, 20, 0, 45)
	subtituloConfig.Size = UDim2.new(1, -40, 0, 18)
	subtituloConfig.Text = "Ajuste o HUD e o feedback do jogo"
	subtituloConfig.Font = UiTheme.Corpo
	subtituloConfig.TextSize = 13
	subtituloConfig.TextColor3 = UiTheme.TextoSuave
	subtituloConfig.TextXAlignment = Enum.TextXAlignment.Left
	subtituloConfig.ZIndex = 12
	subtituloConfig.Parent = config

	-- Estilo único dos toggles: verde quando ligado, cinza quando desligado.
	local function estilizarToggle(b: TextButton, ligado: boolean)
		UiTheme.estadoBotao(b, if ligado then "normal" else "disabled", if ligado then UiTheme.sucesso else nil)
		if not ligado then
			b.TextColor3 = Color3.fromRGB(206, 214, 228)
		end
		b.ZIndex = 13
		local fundo = b:FindFirstChild("Fundo")
		if fundo and fundo:IsA("GuiObject") then
			fundo.ZIndex = 12
		end
	end

	-- Um toggle por preferência: alterna local, avisa o servidor e salva no perfil.
	local function botaoPreferencia(
		chave: string,
		rotuloLigado: string,
		rotuloDesligado: string,
		posX: number,
		posY: number,
		largura: number
	): TextButton
		local ligado = Preferencias[chave] == true
		local b: TextButton = UiTheme.botao({
			pai = config,
			nome = "Bt" .. chave,
			texto = if ligado then rotuloLigado else rotuloDesligado,
			posicao = UDim2.new(0, posX, 0, posY),
			tamanho = UDim2.new(0, largura, 0, 50),
			cor = if ligado then UiTheme.sucesso else Color3.fromRGB(70, 78, 92),
			raio = 12,
			fonte = UiTheme.CorpoBold,
			tamanhoTexto = 15,
			minTexto = 12,
		})
		estilizarToggle(b, ligado)
		b.MouseButton1Click:Connect(function()
			local ligadoAgora = Preferencias.alternar(chave) == true
			SfxPlayer.tocar("ui_toggle")
			b.Text = if ligadoAgora then rotuloLigado else rotuloDesligado
			estilizarToggle(b, ligadoAgora)
			evento:FireServer("Preferencias", Preferencias.snapshot())
		end)
		return b
	end
	local col1 = 20
	local col2 = 285
	local larguraCol = 255
	botaoPreferencia("Som", "Som da interface: Ativado", "Som da interface: Desativado", col1, 74, larguraCol)

	-- Volume dos sons: alterna 100% → 75% → 50% → 25% → 0%.
	local btVolume: TextButton = UiTheme.botao({
		pai = config,
		nome = "BtVolume",
		texto = "",
		posicao = UDim2.new(0, col2, 0, 74),
		tamanho = UDim2.new(0, larguraCol, 0, 50),
		cor = UiTheme.sucesso,
		raio = 12,
		fonte = UiTheme.CorpoBold,
		tamanhoTexto = 15,
		minTexto = 12,
	})
	local function atualizarTextoVolume()
		local pct = math.floor(Preferencias.Volume * 100 + 0.5)
		btVolume.Text = "Volume dos sons: " .. pct .. "%"
		estilizarToggle(btVolume, Preferencias.Volume > 0)
	end
	atualizarTextoVolume()
	btVolume.MouseButton1Click:Connect(function()
		Preferencias.alternarVolume()
		SfxPlayer.tocar("ui_toggle")
		atualizarTextoVolume()
		evento:FireServer("Preferencias", Preferencias.snapshot())
	end)

	botaoPreferencia("Popups", "Números de dano: Ativados", "Números de dano: Desativados", col1, 132, larguraCol)
	botaoPreferencia("Tremor", "Tremor de tela: Ativado", "Tremor de tela: Desativado", col2, 132, larguraCol)
	botaoPreferencia(
		"Particulas",
		"Partículas e efeitos: Ativados",
		"Partículas e efeitos: Reduzidos",
		col1,
		190,
		larguraCol
	)
	botaoPreferencia("Feedback", "Auto-feedback: Ativado", "Auto-feedback: Desativado", col2, 190, larguraCol)
	botaoPreferencia("Guia", "Guia no HUD: Ativado", "Guia no HUD: Desativado", col1, 248, larguraCol)
	local versaoConfig = Instance.new("TextLabel")
	versaoConfig.Name = "Versao"
	versaoConfig.BackgroundTransparency = 1
	versaoConfig.Position = UDim2.new(0, 20, 0, 312)
	versaoConfig.Size = UDim2.new(1, -40, 0, 20)
	versaoConfig.Text = Config.VersaoExibicao
	versaoConfig.Font = UiTheme.CorpoBold
	versaoConfig.TextSize = 14
	versaoConfig.TextColor3 = UiTheme.Dourado
	versaoConfig.TextXAlignment = Enum.TextXAlignment.Left
	versaoConfig.ZIndex = 12
	versaoConfig.Parent = config
	local dicaConfig = Instance.new("TextLabel")
	dicaConfig.Name = "Dica"
	dicaConfig.BackgroundTransparency = 1
	dicaConfig.Position = UDim2.new(0, 20, 0, 338)
	dicaConfig.Size = UDim2.new(1, -40, 0, 44)
	dicaConfig.Text = "Preferências salvas no seu perfil: valem em qualquer servidor."
	dicaConfig.Font = UiTheme.Corpo
	dicaConfig.TextSize = 13
	dicaConfig.TextColor3 = UiTheme.TextoSuave
	dicaConfig.TextWrapped = true
	dicaConfig.TextYAlignment = Enum.TextYAlignment.Top
	dicaConfig.TextXAlignment = Enum.TextXAlignment.Left
	dicaConfig.ZIndex = 12
	dicaConfig.Parent = config

	-- HUD (topo, lateral e barra de ações) fica em 2: sob o escurecimento (5).
	for _, nomePainel in ipairs({ "BarraTopo", "Lateral", "Botoes" }) do
		local p = gui:FindFirstChild(nomePainel)
		if p and p:IsA("Frame") then
			p.ZIndex = 2
			for _, d in ipairs(p:GetDescendants()) do
				if d:IsA("GuiObject") then
					-- Clamp 2..4: filho acima do painel, nunca acima do escurecimento.
					d.ZIndex = math.clamp(d.ZIndex, 2, 4)
				end
			end
		end
	end
	for _, nomeJanela in ipairs({
		"JanelaPets",
		"JanelaFusao",
		"JanelaGear",
		"JanelaRebirth",
		"JanelaLoja",
		"JanelaMissoes",
		"JanelaPresentes",
		"JanelaCodigos",
		"JanelaPocoes",
		"JanelaAdmin",
		"JanelaRunas",
		"JanelaConfig",
	}) do
		local j = gui:FindFirstChild(nomeJanela)
		if j and j:IsA("Frame") then
			-- Janela opaca: o HUD de trás não atravessa mais o painel.
			j.ZIndex = 10
			j.BackgroundTransparency = 0
			j.BackgroundColor3 = UiTheme.Fundo
			for _, d in ipairs(j:GetDescendants()) do
				deslocarConteudo(d)
			end
			-- Conteúdo criado depois (cards de pets, presentes) sobe junto.
			j.DescendantAdded:Connect(subirConteudo)
			local fechar = j:FindFirstChild("Fechar")
			if fechar and fechar:IsA("GuiObject") then
				-- X sempre acima do conteudo; o Fundo do botao fica um degrau abaixo.
				fechar.ZIndex = 40
				local fundoFechar = fechar:FindFirstChild("Fundo")
				if fundoFechar and fundoFechar:IsA("GuiObject") then
					fundoFechar.ZIndex = 39
				end
			end
		end
	end

	-- Último passo: nenhum texto fica sem contorno.
	aplicarContornos(gui)
	-- Guia objetivo: pílula escura semitransparente (legível contra grama/céu).
	local guiaObjetivo = rotulo(gui, "GuiaObjetivo", "", UDim2.new(0.5, 0, 0, 112), Color3.new(1, 1, 1), 16)
	guiaObjetivo.AnchorPoint = Vector2.new(0.5, 0)
	guiaObjetivo.Size = UDim2.new(0, 420, 0, 28)
	guiaObjetivo.BackgroundColor3 = Color3.fromRGB(12, 16, 28)
	guiaObjetivo.BackgroundTransparency = 0.1
	guiaObjetivo.BorderSizePixel = 0
	guiaObjetivo.Font = Enum.Font.GothamBold
	guiaObjetivo.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	guiaObjetivo.TextStrokeTransparency = 0.15
	guiaObjetivo:SetAttribute("Contorno", true)
	guiaObjetivo.TextXAlignment = Enum.TextXAlignment.Center
	guiaObjetivo.TextTruncate = Enum.TextTruncate.AtEnd
	guiaObjetivo.ZIndex = 4
	local cantoGuia = Instance.new("UICorner")
	cantoGuia.CornerRadius = UDim.new(0, 12)
	cantoGuia.Parent = guiaObjetivo
	local padGuia = Instance.new("UIPadding")
	padGuia.PaddingLeft = UDim.new(0, 14)
	padGuia.PaddingRight = UDim.new(0, 14)
	padGuia.PaddingTop = UDim.new(0, 3)
	padGuia.PaddingBottom = UDim.new(0, 3)
	padGuia.Parent = guiaObjetivo
	local strokeGuia = Instance.new("UIStroke")
	strokeGuia.Color = Color3.fromRGB(0, 0, 0)
	strokeGuia.Thickness = 2
	strokeGuia.Transparency = 0.15
	strokeGuia.Parent = guiaObjetivo

	-- Buffs ativos fora do modal: o jogador vê o que está valendo na hora.
	local chipsBuffs = Instance.new("Frame")
	chipsBuffs.Name = "ChipsBuffs"
	chipsBuffs.AnchorPoint = Vector2.new(0.5, 0)
	chipsBuffs.Position = UDim2.new(0.5, 0, 0, 146)
	chipsBuffs.Size = UDim2.new(0, 520, 0, 24)
	chipsBuffs.BackgroundTransparency = 1
	chipsBuffs.ZIndex = 4
	chipsBuffs.Parent = gui

	-- Pilha vertical única do topo: BarraTopo -> Anuncio -> Guia -> Chips -> Alerta.
	-- Perto de um ovo, a guia some para não cobrir o billboard 3D nem o prompt.
	gui:SetAttribute("PromptOvo", false)
	gui:SetAttribute("ModalOvo", false)
	local function atualizarGuiaPrompt()
		promptOvoAtivo = gui:GetAttribute("PromptOvo") == true or gui:GetAttribute("ModalOvo") == true
		atualizarGuiaVisivel()
		atualizarBackpackModal()
	end
	gui:GetAttributeChangedSignal("PromptOvo"):Connect(atualizarGuiaPrompt)
	gui:GetAttributeChangedSignal("ModalOvo"):Connect(function()
		atualizarGuiaPrompt()
		-- Modal de ovo abriu: fecha qualquer outro modal do HUD para não empilhar.
		if gui:GetAttribute("ModalOvo") == true then
			Hud.alternar("")
		end
	end)
	posicionarPilhaTopo()

	-- B2: barra da mochila acima da hotbar (centralizada), sem cobrir botões centrais.
	local barraMochilaHUD = Instance.new("Frame")
	barraMochilaHUD.Name = "BarraMochilaHUD"
	barraMochilaHUD.AnchorPoint = Vector2.new(0.5, 1)
	barraMochilaHUD.Position = UDim2.new(0.5, 0, 1, -96)
	barraMochilaHUD.Size = UDim2.new(0, 280, 0, 24)
	barraMochilaHUD.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
	barraMochilaHUD.BackgroundTransparency = 0
	barraMochilaHUD.BorderSizePixel = 0
	barraMochilaHUD.ZIndex = 3
	barraMochilaHUD.Parent = gui
	local cantoMochilaHUD = Instance.new("UICorner")
	cantoMochilaHUD.CornerRadius = UDim.new(1, 0)
	cantoMochilaHUD.Parent = barraMochilaHUD
	local bordaMochilaHUD = Instance.new("UIStroke")
	bordaMochilaHUD.Color = Color3.fromRGB(90, 120, 170)
	bordaMochilaHUD.Thickness = 1
	bordaMochilaHUD.Parent = barraMochilaHUD
	local fillMochilaHUD = Instance.new("Frame")
	fillMochilaHUD.Name = "Fill"
	fillMochilaHUD.Size = UDim2.new(0, 0, 1, 0)
	fillMochilaHUD.BackgroundColor3 = Color3.fromRGB(120, 200, 255)
	fillMochilaHUD.BorderSizePixel = 0
	-- Global: o preenchimento precisa ficar acima do fundo (ZIndex 3) do container.
	fillMochilaHUD.ZIndex = 4
	fillMochilaHUD.Parent = barraMochilaHUD
	local cantoFillMochilaHUD = Instance.new("UICorner")
	cantoFillMochilaHUD.CornerRadius = UDim.new(1, 0)
	cantoFillMochilaHUD.Parent = fillMochilaHUD
	barraMochilaHUD.ClipsDescendants = true
	local txtMochilaHUD = Instance.new("TextLabel")
	txtMochilaHUD.Name = "Texto"
	txtMochilaHUD.BackgroundTransparency = 1
	txtMochilaHUD.Size = UDim2.new(1, 0, 1, 0)
	txtMochilaHUD.Font = UiTheme.CorpoBlack
	txtMochilaHUD.TextSize = 13
	txtMochilaHUD.TextColor3 = Color3.new(1, 1, 1)
	txtMochilaHUD.TextStrokeColor3 = Color3.fromRGB(8, 12, 20)
	txtMochilaHUD.TextStrokeTransparency = 0.15
	txtMochilaHUD.Text = "Mochila 0/0"
	txtMochilaHUD.ZIndex = 5
	txtMochilaHUD.Parent = barraMochilaHUD
	local linhaBuffs = Instance.new("UIListLayout")
	linhaBuffs.FillDirection = Enum.FillDirection.Horizontal
	linhaBuffs.HorizontalAlignment = Enum.HorizontalAlignment.Center
	linhaBuffs.VerticalAlignment = Enum.VerticalAlignment.Center
	linhaBuffs.Padding = UDim.new(0, 6)
	linhaBuffs.Parent = chipsBuffs
	local CORES_BUFF: { [string]: Color3 } = {
		Dano = Color3.fromRGB(232, 96, 104),
		Ouro = Color3.fromRGB(232, 186, 72),
		Velocidade = Color3.fromRGB(96, 190, 240),
	}
	local chipsPorTipo: { [string]: TextLabel } = {}
	for ordem, tipo in ipairs(BoostConfig.Ordem) do
		local chip = Instance.new("TextLabel")
		chip.Name = "Buff" .. tipo
		chip.LayoutOrder = ordem
		chip.Size = UDim2.new(0, 176, 0, 24)
		chip.BackgroundColor3 = CORES_BUFF[tipo] or Color3.fromRGB(90, 96, 112)
		chip.BackgroundTransparency = 0.08
		chip.Text = ""
		chip.Font = Enum.Font.GothamBlack
		chip.TextSize = 13
		chip.TextColor3 = Color3.new(1, 1, 1)
		chip.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
		chip.TextStrokeTransparency = 0.15
		chip.Visible = false
		chip.ZIndex = 5
		chip.Parent = chipsBuffs
		local cantoChip = Instance.new("UICorner")
		cantoChip.CornerRadius = UDim.new(1, 0)
		cantoChip.Parent = chip
		local bordaChip = Instance.new("UIStroke")
		bordaChip.Color = Color3.fromRGB(15, 15, 20)
		bordaChip.Thickness = 1.5
		bordaChip.Parent = chip
		chipsPorTipo[tipo] = chip
	end
	-- Estado inicial do admin: esconde botão/painel de quem não é admin.
	atualizarAdmin()

	-- Aviso do extrator: uma única instância pulsa e aponta para o slot 1.
	local avisoExtrator: Frame? = nil
	local function mostrarAvisoExtrator()
		-- Destrói o anterior: tentativas repetidas não empilham setas.
		if avisoExtrator then
			avisoExtrator:Destroy()
		end
		local aviso = Instance.new("Frame")
		aviso.Name = "AvisoExtrator"
		aviso.Size = UDim2.new(0, 300, 0, 26)
		-- Faixa central acima da mochila/guia; o layout inferior reposiciona sem colisão.
		aviso.AnchorPoint = Vector2.new(0.5, 1)
		aviso.Position = UDim2.new(0.5, 0, 1, -158)
		aviso.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
		aviso.BackgroundTransparency = 0.05
		aviso.BorderSizePixel = 0
		aviso.ZIndex = 6
		aviso.Parent = gui
		avisoExtrator = aviso
		posicionarPilhaTopo()
		local canto = Instance.new("UICorner")
		canto.CornerRadius = UDim.new(0, 8)
		canto.Parent = aviso
		local borda = Instance.new("UIStroke")
		borda.Color = UiTheme.Dourado
		borda.Thickness = 2
		borda.Parent = aviso
		local textoAviso = Instance.new("TextLabel")
		textoAviso.Name = "Texto"
		textoAviso.Size = UDim2.new(1, -12, 1, 0)
		textoAviso.Position = UDim2.new(0, 6, 0, 0)
		textoAviso.BackgroundTransparency = 1
		textoAviso.Text = "⛏️ Equipe o Extrator (slot 1)"
		textoAviso.TextColor3 = UiTheme.Dourado
		textoAviso.Font = Enum.Font.GothamBold
		textoAviso.ZIndex = 7
		textoAviso.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
		textoAviso.TextStrokeTransparency = 0.2
		textoAviso:SetAttribute("Contorno", true)
		textoAviso.Parent = aviso
		ajustarTexto(textoAviso, 13, 16)
		-- Seta logo abaixo: a ponta mira a primeira tecla da hotbar.
		local seta = Instance.new("TextLabel")
		seta.Name = "Seta"
		seta.Size = UDim2.new(0, 300, 0, 22)
		seta.Position = UDim2.new(0, 0, 1, 0)
		seta.BackgroundTransparency = 1
		seta.Text = "⬇"
		seta.TextColor3 = UiTheme.Dourado
		seta.Font = Enum.Font.GothamBold
		seta.ZIndex = 7
		seta.Parent = aviso
		ajustarTexto(seta, 12, 18)
		-- Pulso 3x (respeita efeitos reduzidos) e some em ~2,5 s, sem RenderStepped.
		task.spawn(function()
			if UiTheme.animacoesAtivas() then
				for _ = 1, 3 do
					if not aviso.Parent then
						return
					end
					TweenService:Create(aviso, TweenInfo.new(0.12), { BackgroundTransparency = 0.02 }):Play()
					TweenService:Create(borda, TweenInfo.new(0.12), { Transparency = 0 }):Play()
					task.wait(0.15)
					TweenService:Create(aviso, TweenInfo.new(0.12), { BackgroundTransparency = 0.18 }):Play()
					TweenService:Create(borda, TweenInfo.new(0.12), { Transparency = 0.35 }):Play()
					task.wait(0.1)
				end
			end
			task.wait(0.7)
			if aviso.Parent then
				TweenService:Create(aviso, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
				TweenService:Create(borda, TweenInfo.new(0.3), { Transparency = 1 }):Play()
				TweenService:Create(textoAviso, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
				TweenService:Create(seta, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
				task.wait(0.32)
				if aviso.Parent then
					aviso:Destroy()
				end
				if avisoExtrator == aviso then
					avisoExtrator = nil
					posicionarPilhaTopo()
				end
			end
		end)
	end

	-- Trava de raridade: o servidor manda AetherFx "Alerta" com o motivo.
	-- A Hud escuta o mesmo remote dos efeitos: o aviso não fica só no chat.
	local function aoAlerta(acao: string, carga: any)
		if acao ~= "Alerta" then
			return
		end
		local dados: any = if type(carga) == "table" then carga else {}
		-- Prioriza o texto legível; Motivo é só a categoria de raridade.
		local motivo = dados.Texto
		if type(motivo) ~= "string" or motivo == "" then
			motivo = dados.Motivo
		end
		if type(motivo) == "string" and motivo ~= "" then
			Hud.aviso("⚠️ " .. motivo)
		end
		-- Sem extrator: além do banner, seta extra para o slot 1 da hotbar.
		local textoBruto = if type(dados.Texto) == "string" then dados.Texto else ""
		if dados.Motivo == "SemExtrator" or string.find(textoBruto, "Equipe o seu Extrator", 1, true) then
			mostrarAvisoExtrator()
		end
	end
	local fxAtual = ReplicatedStorage:FindFirstChild("AetherFx")
	if fxAtual and fxAtual:IsA("RemoteEvent") then
		fxAtual.OnClientEvent:Connect(aoAlerta)
	else
		-- Servidor ainda criando o remote: espera até 10 s sem travar o HUD.
		task.spawn(function()
			local fxTardio = ReplicatedStorage:WaitForChild("AetherFx", 10)
			if fxTardio and fxTardio:IsA("RemoteEvent") then
				fxTardio.OnClientEvent:Connect(aoAlerta)
			end
		end)
	end

	-- Relógio leve (1 Hz): só timers visíveis. Sem GetDescendants/sem re-render completo.
	task.spawn(function()
		while gui and gui.Parent do
			task.wait(1)
			atualizarPresentes()
			atualizarBauVip()
			atualizarViraEm()
			-- Roleta: selo GRÁTIS! só quando há giro grátis.
			local gratisEm = tonumber(estadoAtual.RoletaGratisEm) or 0
			local gratisAtivo = os.time() >= gratisEm
			seloGratis.Visible = gratisAtivo
			UiTheme.pulsar(seloGratis, gratisAtivo, 1.08)
			-- Com o selo visível, o rótulo reserva a faixa da direita para não colidir.
			local rotuloAtualRoleta = btRoleta:FindFirstChild("Rotulo")
			if rotuloAtualRoleta and rotuloAtualRoleta:IsA("TextLabel") then
				rotuloAtualRoleta.AnchorPoint = Vector2.new(0, 0.5)
				rotuloAtualRoleta.Size = if gratisAtivo then UDim2.new(1, -80, 0, 30) else UDim2.new(1, -24, 0, 30)
				rotuloAtualRoleta.Position = UDim2.new(0, 12, 0.5, 0)
			end
			atualizarBadgePresentes()
			atualizarAdmin()
			atualizarBadgesMenu(estadoAtual)

			local coletados: any = estadoAtual.GiftsColetados or {}
			local tempoSessao = tonumber(estadoAtual.TempoSessao) or 0
			local restante = math.huge
			for indice, info in ipairs(Config.Presentes) do
				if not coletados[indice] then
					restante = math.min(restante, math.max(0, info.Tempo - tempoSessao))
				end
			end
			local btTempoAtual = botoes:FindFirstChild("BtTempo")
			if btTempoAtual and btTempoAtual:IsA("TextButton") then
				if restante == math.huge then
					btTempoAtual.Text = "⏱ Tempo"
				else
					btTempoAtual.Text =
						string.format("⏱ %02d:%02d", math.floor(restante / 60), math.floor(restante % 60))
				end
			end

			-- Atualiza só os chips de buff (sem varrer a árvore inteira).
			local agoraBuff = os.time()
			local ativosBuff: { [string]: any } = estadoAtual.ActiveBoosts or {}
			for tipo, chip in pairs(chipsPorTipo) do
				local info = ativosBuff[tipo]
				local resta = if type(info) == "table" and type(info.ExpiresAt) == "number"
					then math.floor(info.ExpiresAt - agoraBuff)
					else 0
				chip.Visible = resta > 0
				if resta > 0 then
					local mult = if type(info.Multiplier) == "number" then info.Multiplier else 1
					chip.Text =
						string.format("%s +%d%% - %d:%02d", tipo, math.floor((mult - 1) * 100), resta // 60, resta % 60)
				end
			end
			-- Guia do objetivo (barato): mantem orientacao sem re-render completo.
			-- Com prompt de ovo ativo ela fica oculta (o billboard do ovo manda).
			local frag = tonumber(estadoAtual.Fragmentos) or 0
			local cap = tonumber(estadoAtual.Capacidade) or 200
			local ouro = tonumber(estadoAtual.Ouro) or 0
			local petsTotal = 0
			local inventarioGuia = estadoAtual.InventarioPets
			if type(inventarioGuia) == "table" then
				for _, quantidade in pairs(inventarioGuia) do
					petsTotal += tonumber(quantidade) or 0
				end
			end
			local nivelAtual = tonumber(estadoAtual.Nivel) or 1
			local rebirths = tonumber(estadoAtual.Rebirths) or 0
			local ftueResta = math.ceil(ftueFim - os.clock())
			local proxUpgrade = Retencao.ProximoUpgrade(estadoAtual)
			if ftueResta > 0 then
				guiaObjetivo.Text = string.format("GUIA INICIAL (%ds) - %s", ftueResta, ftuePasso)
				guiaObjetivo.TextColor3 = Color3.fromRGB(170, 238, 255)
				guiaObjetivo.BackgroundColor3 = Color3.fromRGB(14, 30, 46)
			elseif cap > 0 and frag >= cap * 0.9 then
				guiaObjetivo.Text = "GUIA - Mochila cheia: venda na Forja"
				guiaObjetivo.TextColor3 = Color3.fromRGB(255, 200, 200)
				guiaObjetivo.BackgroundColor3 = Color3.fromRGB(52, 18, 24)
			else
				guiaObjetivo.TextColor3 = Color3.new(1, 1, 1)
				guiaObjetivo.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
				if frag > 0 then
					guiaObjetivo.Text = "GUIA - Venda os fragmentos na Forja"
				elseif petsTotal == 0 and ouro >= 100 then
					guiaObjetivo.Text = "GUIA - Abra um Ovo para ganhar seu primeiro Pet"
				elseif not proxUpgrade.Maximo and proxUpgrade.Custo > 0 and ouro >= proxUpgrade.Custo then
					guiaObjetivo.Text = "GUIA - Melhore " .. proxUpgrade.Nome .. " na Bancada de Gear"
				elseif nivelAtual >= 10 then
					guiaObjetivo.Text = "GUIA - Rebirth liberado: suba no Altar de Rebirth"
				elseif rebirths == 0 and ouro >= 8000 then
					guiaObjetivo.Text = "GUIA - Guarde ouro para a proxima zona"
				else
					guiaObjetivo.Text = "GUIA - Extraia cristais com o Extrator"
				end
			end
			atualizarGuiaVisivel()
		end
	end)

	-- Placa do altar nasce depois do HUD no boot: espera até 10 s pela peça.
	task.spawn(function()
		local inicio = os.clock()
		while not workspace:FindFirstChild("PlacaRebirth", true) and os.clock() - inicio < 10 do
			task.wait(0.5)
		end
		-- Estado ainda vazio: a próxima chamada de Hud.atualizar já pinta tudo.
		if estadoAtual.Rebirths ~= nil then
			atualizarPlacaRebirth(estadoAtual)
		end
	end)

	-- Última passada: qualquer emoji que sobrou vira ImageLabel do IconsConfig.
	-- B4: Diario (Colecao + Missoes) em janela propria.
	DiarioPanel.montar(gui, evento, function()
		Hud.alternar("")
	end)
	SantuarioEterPanel.montar(gui, evento, function()
		Hud.alternar("")
	end)

	-- Ultima passada: qualquer emoji que sobrou vira ImageLabel do IconsConfig.
	IconeTexto.aplicar(gui)
	gui.DescendantAdded:Connect(function(filho)
		task.defer(function()
			if filho:IsA("TextLabel") or filho:IsA("TextButton") then
				IconeTexto.aplicarEm(filho)
			end
		end)
	end)
	-- Estado inicial: sem modal aberto, Backpack visível e guia conforme política.
	-- Segunda passada: agora todos os modais existem (tamanho mobile e detalhe de pets).
	aplicarLayoutResponsivo()
	ajustarFecharModais()
	atualizarBackpackModal()
	atualizarGuiaVisivel()
	-- Prompt [E] ativo ou banner visível: reavalia a pilha a 5 Hz para o banner
	-- nunca cruzar o balão do prompt enquanto a câmera/personagem se move.
	-- Respawn: fecha modal pendente e devolve BarraTopo/Backpack + pilha ao estado base.
	jogador.CharacterAdded:Connect(function()
		task.defer(function()
			if not (gui and gui.Parent) then
				return
			end
			Hud.alternar("")
			atualizarBackpackModal()
			posicionarPilhaTopo()
		end)
	end)
	local promptEraAtivo = false
	local alertaEraAtivo = false
	task.spawn(function()
		while gui and gui.Parent do
			task.wait(0.2)
			if gui and gui.Parent then
				local pgAtual = jogador:FindFirstChild("PlayerGui")
				local prompt = pgAtual and pgAtual:FindFirstChild("AetherPrompt")
				local promptAtivo = prompt ~= nil and prompt:IsA("BillboardGui") and prompt.Enabled
				local anuncio = gui:FindFirstChild("Anuncio")
				local bannerAtivo = anuncio ~= nil and anuncio:IsA("GuiObject") and anuncio.Visible
				local alerta = gui:FindFirstChild("AlertaPopup")
				local alertaAtivo = alerta ~= nil and alerta:IsA("GuiObject") and alerta.Visible
				if promptAtivo or bannerAtivo or alertaAtivo or promptEraAtivo or alertaEraAtivo then
					posicionarPilhaTopo()
				end
				promptEraAtivo = promptAtivo
				alertaEraAtivo = alertaAtivo
			end
		end
	end)
end

-- Recebe o estado de monetização do servidor.
function Hud.monetizacao(d: { [string]: any })
	passesOwned = {}
	for _, chave in ipairs(d.Passes or {}) do
		passesOwned[chave] = true
	end
	local botoes = gui:FindFirstChild("Botoes")
	-- O botão fica em Botoes.Legado; busca recursiva mantém rótulo e cards juntos.
	local botaoVenda = botoes and botoes:FindFirstChild("BtVenderAgora", true)
	if botaoVenda and botaoVenda:IsA("TextButton") then
		botaoVenderAgora = botaoVenda
		botaoVenda.Text = rotuloVenda()
		ajustarLinhaUnica(botaoVenda, botaoVenda.Text, Enum.Font.GothamBlack, 104, 16, 11)
		IconeTexto.aplicarEm(botaoVenda)
		botaoVenda.TextColor3 = Color3.new(1, 1, 1)
	end
	local loja = gui:FindFirstChild("JanelaLoja")
	local conteudoLoja = loja and loja:FindFirstChild("Conteudo")
	local paginaPasses = conteudoLoja and conteudoLoja:FindFirstChild("Pagina_Gamepasses")
	local grade = paginaPasses and paginaPasses:FindFirstChild("Grade")
	if grade then
		for _, pass in ipairs(MonetizationConfig.GamePasses) do
			local cartao = grade:FindFirstChild("Pass_" .. pass.Chave)
			if cartao and cartao:IsA("Frame") then
				aplicarCardPass(cartao, pass, passesOwned[pass.Chave] == true)
			end
		end
	end
end

-- Estações que mantêm a janela aberta: nomes reais criados pelo WorldBuilder.
local ESTACOES_POR_JANELA: { [string]: { string } } = {
	Gear = { "BancadaGear" },
	Fusao = { "MaquinaFusao" },
	Rebirth = { "AltarRebirth", "AltarZ2", "AltarZ3" },
}
local DISTANCIA_ESTACAO = 16

-- Centro de uma estação: peça direta ou model com PrimaryPart/GetBoundingBox.
local function posicaoEstacao(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return inst.Position
	end
	if inst:IsA("Model") then
		local primaria = inst.PrimaryPart
		if primaria then
			return primaria.Position
		end
		local cf, tamanho = inst:GetBoundingBox()
		if tamanho.Magnitude <= 0 then
			return nil
		end
		return cf.Position
	end
	return nil
end

-- Menor distância do jogador até qualquer estação com o prefixo dado.
local function distanciaEstacao(prefixos: { string }): number?
	local hrp = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return nil
	end
	local estacoes = WorldRefs.estacoes()
	if not estacoes then
		return nil
	end
	local menor: number? = nil
	for _, inst in ipairs(estacoes:GetDescendants()) do
		for _, prefixo in ipairs(prefixos) do
			if string.sub(inst.Name, 1, #prefixo) == prefixo then
				local pos = posicaoEstacao(inst)
				if pos then
					local d = (hrp.Position - pos).Magnitude
					if menor == nil or d < menor then
						menor = d
					end
				end
				break
			end
		end
	end
	return menor
end

-- Token cancela o vigia anterior quando outra janela abre.
local vigiaToken = 0
local function _vigiarEstacao(nomeJanela: string)
	local prefixos = ESTACOES_POR_JANELA[nomeJanela]
	if not prefixos then
		return
	end
	local alvos: { string } = prefixos
	vigiaToken += 1
	local token = vigiaToken
	task.spawn(function()
		while token == vigiaToken and janelaAtual == nomeJanela do
			task.wait(0.25)
			if token ~= vigiaToken or janelaAtual ~= nomeJanela then
				return
			end
			local d = distanciaEstacao(alvos)
			if d and d > DISTANCIA_ESTACAO then
				Hud.alternar("")
				return
			end
		end
	end)
end

-- Telas de Rebirth fora do AetherHud: guarda o Enabled anterior para restaurar.
local rebirthOculto: { [Instance]: boolean } = {}

-- Admin/Missões são modais de tela cheia: o Altar não pode ficar por cima.
local function _ocultarRebirth(ocultar: boolean)
	if not (gui and gui.Parent) then
		if not resolverGui() then
			return
		end
	end
	-- Janela do HUD: reforça o fechamento mesmo se o loop de "Janela*" falhar.
	local janelaRebirth = gui:FindFirstChild("JanelaRebirth")
	if janelaRebirth and janelaRebirth:IsA("Frame") and ocultar then
		janelaRebirth.Visible = false
	end
	-- Versões antigas podem viver em outra ScreenGui com "Rebirth" no nome.
	local playerGui = jogador:FindFirstChild("PlayerGui")
	if not playerGui then
		return
	end
	for _, filho in ipairs(playerGui:GetChildren()) do
		if filho:IsA("ScreenGui") and filho ~= gui and string.find(string.lower(filho.Name), "rebirth", 1, true) then
			if ocultar then
				if rebirthOculto[filho] == nil then
					rebirthOculto[filho] = filho.Enabled
				end
				filho.Enabled = false
			elseif rebirthOculto[filho] ~= nil then
				filho.Enabled = rebirthOculto[filho]
			end
		end
	end
	if not ocultar then
		table.clear(rebirthOculto)
	end
end

function Hud.alternar(nome: string)
	if not (gui and gui.Parent) then
		if not resolverGui() then
			return
		end
	end
	local nomeNorm = tostring(nome or "")
	-- Normaliza aliases antes do toggle (botões antigos/acentuados/servidor).
	if nomeNorm == "Codigos" or nomeNorm == "Códigos" then
		nomeNorm = "CodigosHub"
	elseif nomeNorm == "Diário" or nomeNorm == "MissoesDiario" then
		nomeNorm = "Diario"
	elseif nomeNorm == "Poções" then
		nomeNorm = "Pocoes"
	end

	local alvoNome = if janelaAtual == nomeNorm then "" else nomeNorm
	-- Fluxo unico Pocoes: botao abre Loja na aba Pocoes (sem abrir JanelaPocoes legado).
	local abrirAbaPocoes = false
	if nomeNorm == "Pocoes" then
		local janelaLoja = gui:FindFirstChild("JanelaLoja")
		local marc = janelaLoja and janelaLoja:FindFirstChild("AbaAtual")
		local abaPocoes = marc and marc:IsA("StringValue") and (marc.Value == "Pocoes" or marc.Value == "Poções")
		local jaAberta = janelaAtual == "Loja" and abaPocoes
		alvoNome = if jaAberta then "" else "Loja"
		abrirAbaPocoes = alvoNome == "Loja"
	end

	-- B7: painel admin so abre para estado admin confirmado no cliente.
	if alvoNome == "Admin" and AdminController.estado().Admin ~= true then
		alvoNome = ""
	end
	-- Exclusividade: abrir um modal do HUD fecha o modal de ovo (se estiver aberto).
	if alvoNome ~= "" and gui:GetAttribute("ModalOvo") == true then
		gui:SetAttribute("FecharOvoModal", os.clock())
	end

	-- B4: Diario e uma janela propria (modulo), nao JanelaDiario no Hud.
	-- pcall garante que um erro de módulo não deixe a Backpack nativa presa.
	if alvoNome == "Diario" then
		pcall(DiarioPanel.abrir)
	else
		pcall(DiarioPanel.fechar)
	end
	if alvoNome == "Roleta" then
		pcall(RoletaController.abrir)
	else
		pcall(RoletaController.fechar)
	end
	if alvoNome == "SantuarioEter" then
		pcall(SantuarioEterPanel.abrir)
	else
		pcall(SantuarioEterPanel.fechar)
	end

	local antes = janelaAtual
	janelaAtual = alvoNome
	-- F8: abrir a Loja inicia a sessao do funil (o servidor gera o funnelSessionId).
	if alvoNome == "Loja" and antes ~= "Loja" then
		pcall(function()
			evento:FireServer("LojaAberta")
		end)
	end
	local aberta: Frame? = nil
	for _, filho in ipairs(gui:GetChildren()) do
		if filho:IsA("Frame") and string.sub(filho.Name, 1, 6) == "Janela" then
			local mostrar = filho.Name == "Janela" .. alvoNome and janelaAtual == alvoNome
			filho.Visible = mostrar
			if mostrar then
				aberta = filho
				if antes ~= janelaAtual then
					Sons.tocar("Janela")
				end
			end
		end
	end
	-- F10: ao abrir Pets, garante o layout compacto antes do primeiro frame visível.
	if alvoNome == "Pets" then
		local janelaPetsAlvo = gui:FindFirstChild("JanelaPets")
		local detalheAlvo = janelaPetsAlvo and janelaPetsAlvo:FindFirstChild("Detalhe")
		if detalheAlvo and detalheAlvo:IsA("Frame") then
			local detalhePetsAberto: Frame = detalheAlvo
			ajustarLayoutDetalhePet(detalhePetsAberto)
			task.defer(function()
				if detalhePetsAberto.Parent then
					ajustarLayoutDetalhePet(detalhePetsAberto)
				end
			end)
		end
	end
	if abrirAbaPocoes then
		local janelaLoja = gui:FindFirstChild("JanelaLoja")
		local marc = janelaLoja and janelaLoja:FindFirstChild("AbaAtual")
		if marc and marc:IsA("StringValue") then
			marc.Value = "Poções"
		end
	end
	local esc = gui:FindFirstChild("Escurecimento")
	if esc and esc:IsA("Frame") then
		local mostrarEsc = aberta ~= nil
		esc.Visible = mostrarEsc
		esc.Active = mostrarEsc
	end
	-- Backpack nativa só aparece quando nenhum modal (HUD, Diario, Roleta, Ovo) está aberto.
	atualizarBackpackModal()
	ajustarFecharModais()
	if type(estadoAtual) == "table" and estadoAtual.Ouro ~= nil then
		SaldoChip.atualizarTodos(estadoAtual)
	end
end

local function guiarForja()
	if guiaForjaAtiva then
		return
	end
	local plr = Players.LocalPlayer
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local estacoes = WorldRefs.estacoes()
	local forja = estacoes and estacoes:FindFirstChild("Forja")
	if not (hrp and forja and forja:IsA("BasePart")) then
		return
	end
	local destino: BasePart = forja
	guiaForjaAtiva = true
	local a0 = Instance.new("Attachment")
	a0.Parent = hrp
	local a1 = Instance.new("Attachment")
	a1.Parent = destino
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Color = ColorSequence.new(UiTheme.Dourado)
	beam.Width0, beam.Width1 = 0.6, 0.6
	beam.FaceCamera = true
	beam.Parent = hrp
	task.delay(4, function()
		beam:Destroy()
		a0:Destroy()
		a1:Destroy()
		guiaForjaAtiva = false
	end)
end

-- Explosão de estrelas/moedas na UI: cada partícula é destruída ao terminar.
local function explodirParticulas(hub: Frame)
	local camada = hub:FindFirstChild("Particulas")
	if not (camada and camada:IsA("Frame")) then
		return
	end
	local simbolos = { "★", "✦", "●", "🪙" }
	for i = 1, 16 do
		local p = Instance.new("TextLabel")
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Position = UDim2.fromScale(0.5, 0.55)
		p.Size = UDim2.new(0, 26, 0, 26)
		p.BackgroundTransparency = 1
		p.Text = simbolos[(i % #simbolos) + 1]
		p.TextColor3 = if i % 3 == 0
			then Color3.fromRGB(255, 205, 90)
			elseif i % 3 == 1 then Color3.fromRGB(96, 236, 255)
			else Color3.fromRGB(255, 255, 255)
		p.TextSize = math.random(18, 30)
		p.Font = Enum.Font.GothamBlack
		p.ZIndex = 21
		p.Parent = camada
		local ang = (i - 1) * (math.pi * 2) / 16 + math.random() * 0.4
		local dist = 130 + math.random(0, 90)
		local alvo = UDim2.new(0.5, math.cos(ang) * dist, 0.55, math.sin(ang) * dist * 0.7)
		TweenService:Create(p, TweenInfo.new(0.75, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = alvo,
			TextTransparency = 1,
			Rotation = math.random(-180, 180),
			Size = UDim2.new(0, 10, 0, 10),
		}):Play()
		task.delay(0.8, function()
			p:Destroy()
		end)
	end
end

-- Sucesso: mola no card, estrelas e prêmio. Chamado pelo evento CodigoOk.
function Hud.codigoOk(dados: { [string]: any })
	if not SfxPlayer.tocar("ui_success") then
		Sons.tocar("Premio")
	end
	hubOcupado = false
	local h = hubCodigos
	if not (h and h.Parent and h.Visible) then
		return
	end
	local ouro = tonumber(dados.Ouro) or 0
	local gemas = tonumber(dados.Gemas) or 0
	-- Recompensa na própria faixa fixa de status (sem pop-up sobre textos).
	local partes: { string } = {}
	if ouro > 0 then
		partes[#partes + 1] = "+" .. UiTheme.numero(ouro) .. " Ouro"
	end
	if gemas > 0 then
		partes[#partes + 1] = "+" .. UiTheme.numero(gemas) .. " Gemas"
	end
	if hubStatus then
		hubStatus.Text = if #partes > 0
			then "Código resgatado! " .. table.concat(partes, "  ")
			else "Código resgatado! Recompensa creditada."
		hubStatus.TextColor3 = Color3.fromRGB(112, 240, 168)
	end
	if hubCampo then
		hubCampo.Text = ""
	end
	if hubEscala then
		hubEscala.Scale = 1
		TweenService:Create(hubEscala, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.06,
		}):Play()
		task.delay(0.34, function()
			if hubEscala then
				TweenService:Create(hubEscala, TweenInfo.new(0.26, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
			end
		end)
	end
	explodirParticulas(h)
end

-- Erro: tremida horizontal + flash vermelho no contorno do campo.
function Hud.codigoErro(motivo: string)
	if not SfxPlayer.tocar("ui_error") then
		Sons.tocar("Erro")
	end
	hubOcupado = false
	local h = hubCodigos
	if not (h and h.Parent) then
		return
	end
	if hubStatus then
		hubStatus.Text = if motivo == "usado"
			then "Este código já foi resgatado nesta conta."
			elseif motivo == "vazio" then "Digite um código antes de resgatar."
			else "Código inválido. Confira letras e números."
		hubStatus.TextColor3 = Color3.fromRGB(255, 128, 138)
	end
	local campo = hubCampo
	if not campo then
		return
	end
	local baseX = campo.Position
	local borda = campo:FindFirstChildOfClass("UIStroke")
	if borda then
		borda.Color = Color3.fromRGB(245, 66, 86)
		task.delay(0.5, function()
			if borda.Parent then
				borda.Color = Color3.fromRGB(90, 110, 152)
			end
		end)
	end
	task.spawn(function()
		for i = 1, 6 do
			local desloc = if i % 2 == 0 then 8 else -8
			TweenService:Create(campo, TweenInfo.new(0.05), { Position = baseX + UDim2.new(0, desloc, 0, 0) }):Play()
			task.wait(0.05)
		end
		TweenService:Create(campo, TweenInfo.new(0.07), { Position = baseX }):Play()
	end)
end

-- Progresso do hub: chamado em Hud.atualizar com o estado mais recente.
local function atualizarProgressoCodigos(d: { [string]: any })
	if not (hubProgresso and hubBarra) then
		return
	end
	local total = 0
	for _ in pairs(Config.Codigos) do
		total += 1
	end
	local resgatados = 0
	local mapa = d.CodigosResgatados
	if type(mapa) == "table" then
		for _ in pairs(mapa) do
			resgatados += 1
		end
	end
	hubProgresso.Text = resgatados .. " / " .. total
	hubBarra.Size = UDim2.fromScale(if total > 0 then math.clamp(resgatados / total, 0, 1) else 0, 1)
	if hubDica and hubDica.Parent then
		if total > 0 and resgatados >= total then
			hubDica.Text = "Todos os códigos disponíveis já foram resgatados — fique de olho nas redes!"
		else
			hubDica.Text = "Siga @AetherForge nas redes para novos códigos"
		end
	end
end

function Hud.aviso(texto: string, semSfx: boolean?)
	if not semSfx then
		SfxPlayer.tocar("ui_notify")
	end
	local g = if gui and gui.Parent then gui else resolverGui()
	-- Superfície única de aviso: o banner do topo-centro cuida da animação.
	if g then
		-- Recalcula a faixa livre antes de mostrar para o toast já entrar no lugar certo.
		posicionarPilhaTopo()
		AlertPopupController.criar(g)
		AlertPopupController.mostrar(texto)
	end
	-- Mochila cheia: o guia dourado leva o jogador até a Forja.
	local minusculo = string.lower(texto)
	if string.find(minusculo, "mochila", 1, true) and string.find(minusculo, "cheia", 1, true) then
		guiarForja()
	end
end

-- Banner de marco: desce com quique, fica 3 s e sobe de volta.
function Hud.anunciar(texto: string)
	local g = if gui and gui.Parent then gui else resolverGui()
	local frame = g and g:FindFirstChild("Anuncio")
	if not (frame and frame:IsA("Frame")) then
		return
	end
	local rotuloBanner = frame:FindFirstChild("Texto")
	if not (rotuloBanner and rotuloBanner:IsA("TextLabel")) then
		return
	end
	-- Reinicia o mesmo banner em vez de criar um segundo toast.
	anuncioVersao += 1
	local versao = anuncioVersao
	-- Cancela animações anteriores: sem isso duas animações disputariam a posição.
	if anuncioEntrada then
		anuncioEntrada:Cancel()
	end
	if anuncioSaida then
		anuncioSaida:Cancel()
	end
	rotuloBanner.Text = texto
	frame.Visible = true
	-- A pilha posiciona o banner logo abaixo da BarraTopo e empurra guia/chips.
	posicionarPilhaTopo()
	-- Depois do layout automático (texto quebrado em 2 linhas) recalcula de novo.
	task.defer(posicionarPilhaTopo)
	frame.BackgroundTransparency = 0.4
	rotuloBanner.TextTransparency = 1
	anuncioEntrada = TweenService:Create(frame, TweenInfo.new(0.25), {
		BackgroundTransparency = 0.08,
	})
	-- Local explícito: o campo do módulo é opcional e não pode ser chamado direto.
	local entrada = anuncioEntrada
	if entrada then
		entrada:Play()
	end
	TweenService:Create(rotuloBanner, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
	task.delay(3, function()
		if versao ~= anuncioVersao then
			return
		end
		local saida = TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
			BackgroundTransparency = 1,
		})
		anuncioSaida = saida
		TweenService:Create(rotuloBanner, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		saida.Completed:Once(function()
			if versao == anuncioVersao then
				frame.Visible = false
				-- Sem banner, guia e chips voltam para a posição compacta.
				posicionarPilhaTopo()
			end
		end)
		saida:Play()
	end)
end

-- Atualiza números, listas, missões e opções de fusão.
function Hud.atualizar(d: { [string]: any })
	-- Guarda o ultimo estado: o cronometro dos presentes le daqui a cada segundo.
	estadoAtual = d
	-- FTUE: guarda o fim local (60 s) e o passo vindo do servidor.
	if type(d.FTUERestante) == "number" and d.FTUERestante > 0 and d.FTUEConcluido ~= true then
		ftueFim = os.clock() + d.FTUERestante
		ftuePasso = tostring(d.FTUEPasso or "")
	else
		ftueFim = 0
	end
	if not (gui and gui.Parent) then
		if not resolverGui() then
			return
		end
	end
	-- B4: atualiza Diario (colecao/missoes) com estado do servidor.
	DiarioPanel.atualizar(d)
	atualizarBadgesMenu(d)
	local topo = gui:FindFirstChild("BarraTopo") :: any
	topo.Nivel.Text = "Nv." .. d.Nivel .. " - " .. tostring(d.Patente or "Aprendiz")
	local xpRatio = math.clamp((tonumber(d.XP) or 0) / math.max(1, tonumber(d.XpNecessario) or 1), 0, 1)
	local nivelNum = tonumber(d.Nivel) or 1
	local barraXp = topo.XpFundo.XpBarra
	local subiuNivel = ultimoNivel > 0 and nivelNum ~= ultimoNivel
	local mudouXp = ultimoXpRatio == nil or math.abs(xpRatio - (ultimoXpRatio :: number)) > 0.0005
	if not UiTheme.animacoesAtivas() or ultimoXpRatio == nil then
		if tweenXp then
			tweenXp:Cancel()
			tweenXp = nil
		end
		barraXp.Size = UDim2.new(xpRatio, 0, 1, 0)
	elseif mudouXp or subiuNivel then
		if tweenXp then
			tweenXp:Cancel()
		end
		local novoXp = TweenService:Create(
			barraXp,
			TweenInfo.new(if subiuNivel then 0.42 else 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.new(xpRatio, 0, 1, 0) }
		)
		tweenXp = novoXp
		novoXp:Play()
		-- Pulso discreto no texto de XP: mais forte ao subir de nível.
		UiTheme.pulsoUnico(topo.XpTexto, if subiuNivel then 1.2 else 1.09, if subiuNivel then 0.34 else 0.22)
		barraXp.BackgroundColor3 = if subiuNivel then Color3.fromRGB(255, 214, 96) else UiTheme.Verde
		task.delay(0.36, function()
			if barraXp.Parent then
				barraXp.BackgroundColor3 = UiTheme.Verde
			end
		end)
	end
	ultimoXpRatio = xpRatio
	ultimoNivel = nivelNum
	topo.XpTexto.Text = "XP " .. UiTheme.numero(d.XP) .. " / " .. UiTheme.numero(d.XpNecessario)
	topo.Combo.Text = d.Combo > 1 and ("COMBO x" .. d.Combo) or ""

	-- B2: pílulas superiores (fonte UiTheme.numero) + lateral.
	local topoFrame = gui:FindFirstChild("BarraTopo")
	local function textoTopo(nome: string, texto: string)
		if not topoFrame then
			return
		end
		local pilha = topoFrame:FindFirstChild("PilhaTop" .. nome)
		local alvo = pilha and pilha:FindFirstChild(nome)
		if alvo and alvo:IsA("TextLabel") then
			alvo.Text = texto
		end
	end
	local multTexto = "x" .. UiTheme.numero(math.floor(d.MultOuro * 100) / 100)
	textoTopo("OuroTop", "Ouro: " .. UiTheme.numero(d.Ouro))
	textoTopo("GemasTop", "Gemas: " .. UiTheme.numero(d.Gemas))
	textoTopo("MultTop", multTexto)
	textoTopo("RebirthTop", "Rebirth " .. tostring(d.Rebirths))
	if topoFrame then
		reajustarTextosTopo(topoFrame :: Frame)
	end

	local lat = gui:FindFirstChild("Lateral") :: any
	textoRecurso(lat, "Ouro", "Ouro  " .. UiTheme.numero(d.Ouro))
	textoRecurso(lat, "Gemas", "Gemas  " .. UiTheme.numero(d.Gemas))
	textoRecurso(lat, "Mochila", "Mochila  " .. UiTheme.numero(d.Fragmentos) .. " / " .. UiTheme.numero(d.Capacidade))
	local multDuas = lat ~= nil and lat:GetAttribute("MultDuasLinhas") == true
	local separadorMult = if multDuas then "\n" else " | "
	textoRecurso(
		lat,
		"Mult",
		"x"
			.. UiTheme.numero(math.floor(d.MultOuro * 100) / 100)
			.. " ouro"
			.. separadorMult
			.. "x"
			.. UiTheme.numero(math.floor(d.MultXp * 100) / 100)
			.. " XP"
	)
	textoRecurso(lat, "Prestigio", "Rebirth " .. d.Rebirths)

	-- Runas (estado vindo do servidor em d.Runas).
	local janelaRunas = gui:FindFirstChild("JanelaRunas")
	if janelaRunas and janelaRunas:IsA("Frame") then
		local lista = janelaRunas:FindFirstChild("Lista")
		if lista and lista:IsA("ScrollingFrame") then
			for _, filho in ipairs(lista:GetChildren()) do
				if filho:IsA("Frame") and string.sub(filho.Name, 1, 5) == "Runa_" then
					local chave = string.sub(filho.Name, 6)
					local dono = type(d.Runas) == "table" and (d.Runas :: any)[chave] == true
					local bt = filho:FindFirstChild("Comprar")
					if bt and bt:IsA("TextButton") then
						bt.Text = if dono then "ADQUIRIDA" else "Comprar"
						UiTheme.estadoBotao(bt, if dono then "disabled" else "normal", UiTheme.Roxo)
						bt.Active = not dono
						bt.Interactable = not dono
					end
					local precoLbl = filho:FindFirstChild("Preco")
					if precoLbl and precoLbl:IsA("TextLabel") then
						local runa = (Config.Runas :: any)[chave]
						local preco = if type(runa) == "table" then tostring((runa :: any).Preco or 0) else "0"
						precoLbl.Text = if dono then "Ativa no perfil" else ("Preço: " .. preco .. " gemas")
						precoLbl.TextColor3 = if dono then UiTheme.Verde else UiTheme.Dourado
					end
				end
			end
		end
	end

	-- B8: compactação mobile de top bar/guia quando viewport pequena.
	local cam = workspace.CurrentCamera
	if cam then
		local vp = cam.ViewportSize
		local compacto = vp.X < 900 or vp.Y < 540
		compactoAtual = compacto
		local guia = gui:FindFirstChild("GuiaObjetivo")
		if guia and guia:IsA("TextLabel") then
			atualizarGuiaVisivel()
			guia.TextSize = if compacto then 14 else 16
		end
		local nivelLbl = topoFrame and topoFrame:FindFirstChild("Nivel")
		if nivelLbl and nivelLbl:IsA("TextLabel") then
			nivelLbl.Visible = true
			nivelLbl.TextSize = if compacto then 14 else 20
		end
		local xpTxt = topoFrame and topoFrame:FindFirstChild("XpTexto")
		if xpTxt and xpTxt:IsA("TextLabel") then
			xpTxt.TextSize = if compacto then 12 else 14
		end
		posicionarPilhaTopo()
	end

	-- BarraMochilaHUD (acima da hotbar, centralizada): cor progressiva e pulso no alerta.
	local barraMochilaHUD = gui:FindFirstChild("BarraMochilaHUD")
	local estadoMochila = HudLayout.estadoMochila(tonumber(d.Fragmentos) or 0, math.max(1, tonumber(d.Capacidade) or 1))
	if barraMochilaHUD and barraMochilaHUD:IsA("Frame") then
		local fill = barraMochilaHUD:FindFirstChild("Fill")
		local txt = barraMochilaHUD:FindFirstChild("Texto")
		local cap = math.max(1, tonumber(d.Capacidade) or 1)
		local frag = math.clamp(tonumber(d.Fragmentos) or 0, 0, cap)
		if fill and fill:IsA("Frame") then
			fill.Size = UDim2.new(estadoMochila.ratio, 0, 1, 0)
			fill.BackgroundColor3 = Color3.fromRGB(estadoMochila.cor[1], estadoMochila.cor[2], estadoMochila.cor[3])
		end
		local bordaMochila = barraMochilaHUD:FindFirstChildOfClass("UIStroke")
		if bordaMochila then
			bordaMochila.Color =
				Color3.fromRGB(estadoMochila.corBorda[1], estadoMochila.corBorda[2], estadoMochila.corBorda[3])
			bordaMochila.Thickness = if estadoMochila.alerta then 2 else 1
		end
		if txt and txt:IsA("TextLabel") then
			txt.Text = "Mochila " .. UiTheme.numero(frag) .. "/" .. UiTheme.numero(cap)
		end
		UiTheme.pulsar(barraMochilaHUD, estadoMochila.pulsar, 1.04)
	end

	-- Retenção: próximo Rebirth e alerta de mochila acima de 90%.
	local rebirthAtual = tonumber(d.Rebirths) or 0
	local noLimiteRebirth = rebirthAtual >= Config.Rebirth.MaxRebirths
	local reqRebirth = Economy.RequisitosRebirth(rebirthAtual)
	local nivelAtual = tonumber(d.Nivel) or 1
	local ouroAtual = tonumber(d.Ouro) or 0
	local prontoRebirth = nivelAtual >= reqRebirth.Nivel and ouroAtual >= reqRebirth.Ouro
	if retencaoTexto and retencaoBarra and retencaoTitulo then
		if noLimiteRebirth then
			retencaoTitulo.Text = "REBIRTH MÁXIMO"
			retencaoTexto.Text = "Limite de " .. Config.Rebirth.MaxRebirths .. " atingido"
			retencaoTexto.TextColor3 = Color3.fromRGB(255, 222, 140)
			retencaoBarra.Size = UDim2.fromScale(1, 1)
			retencaoBarra.BackgroundColor3 = UiTheme.Dourado
		else
			retencaoTitulo.Text = if prontoRebirth then "REBIRTH DISPONÍVEL" else "PRÓXIMO REBIRTH"
			retencaoTexto.Text = if prontoRebirth
				then "PRONTO! Vá ao Altar"
				else (
					"Nv. "
					.. nivelAtual
					.. "/"
					.. reqRebirth.Nivel
					.. " · "
					.. UiTheme.numero(ouroAtual)
					.. "/"
					.. UiTheme.numero(reqRebirth.Ouro)
				)
			retencaoTexto.TextColor3 = if prontoRebirth
				then Color3.fromRGB(150, 255, 190)
				else Color3.fromRGB(244, 247, 255)
			retencaoBarra.Size = UDim2.fromScale(
				math.min(nivelAtual / math.max(1, reqRebirth.Nivel), ouroAtual / math.max(1, reqRebirth.Ouro)),
				1
			)
			retencaoBarra.BackgroundColor3 = if prontoRebirth then UiTheme.Verde else Color3.fromRGB(190, 120, 255)
		end
	end
	local capacidade = math.max(1, tonumber(d.Capacidade) or 1)
	local ocupacao = (tonumber(d.Fragmentos) or 0) / capacidade
	if alertaMochila then
		alertaMochila.Visible = ocupacao >= 0.9
	end
	-- Avisos de mochila por cruzamento (90% e 100%): não repetem enquanto o nível não mudar.
	if ocupacao >= 1 then
		if nivelAvisoMochila < 2 then
			nivelAvisoMochila = 2
			if Preferencias.Feedback then
				Hud.aviso("Mochila cheia! Venda na Forja para continuar.")
			end
		end
	elseif ocupacao >= 0.9 then
		if nivelAvisoMochila >= 2 then
			nivelAvisoMochila = 1
		elseif nivelAvisoMochila < 1 then
			nivelAvisoMochila = 1
			if Preferencias.Feedback then
				Hud.aviso("Mochila 90% cheia — venda na Forja!")
			end
		end
	else
		nivelAvisoMochila = 0
	end
	-- Destaque/pulso sutil em Vender Agora quando a mochila está >=90% e o CTA é acionável.
	if botaoVenderAgora and botaoVenderAgora.Parent then
		local regraVenda = HudLayout.regraBadge("vender", {
			mestreForja = passesOwned.MestreForja == true,
			ocupacao = ocupacao,
		})
		local destacar = regraVenda.destacar
		local strokeBtn = botaoVenderAgora:FindFirstChildOfClass("UIStroke")
		if strokeBtn then
			strokeBtn.Color = if destacar then Color3.fromRGB(255, 215, 90) else Color3.fromRGB(10, 12, 18)
			strokeBtn.Thickness = if destacar then 2.6 else 1.6
			strokeBtn.Transparency = if destacar then 0 else 0.05
		end
		botaoVenderAgora.BackgroundColor3 = if destacar
			then Color3.fromRGB(30, 158, 88)
			else Color3.fromRGB(26, 138, 78)
		UiTheme.pulsar(botaoVenderAgora, regraVenda.pulsar, 1.05)
	end
	local pilhaMochila = lat:FindFirstChild("PilhaMochila")
	local bordaMochila = pilhaMochila and pilhaMochila:FindFirstChildOfClass("UIStroke")
	if bordaMochila then
		bordaMochila.Color =
			Color3.fromRGB(estadoMochila.corBorda[1], estadoMochila.corBorda[2], estadoMochila.corBorda[3])
		bordaMochila.Transparency = if estadoMochila.alerta then 0.1 else 0.5
		bordaMochila.Thickness = if estadoMochila.alerta then 2 else 1.3
	end
	SaldoChip.atualizarTodos(d)
	atualizarProgressoCodigos(d)

	-- Bancada de Gear: cabeçalho com o extrator atual, os 5 tiers e o botão.
	local gear = gui:FindFirstChild("JanelaGear") :: any
	local defs: any = Config.Gear
	local tier: number = math.clamp(math.floor(d.GearTier or 1), 1, #defs)
	local corrente: any = defs[tier] or defs[1]
	gear.Atual.Text = "Extrator atual: " .. corrente.Nome
	gear.Dano.Text = string.format("Dano %s · Recarga %.2fs", UiTheme.numero(corrente.Dano), corrente.Cooldown)

	-- Cada linha é recolorida pelo seu estado: atual, passado (✓) ou futuro.
	for i, info in ipairs(defs) do
		local linha = gear.Tiers:FindFirstChild("Tier" .. i)
		if linha and linha:IsA("Frame") then
			local passado = i < tier
			local atualLinha = i == tier
			local cor = if atualLinha
				then UiTheme.Ciano
				elseif passado then UiTheme.Verde
				else Color3.fromRGB(150, 158, 172)
			local nomeTier = linha:FindFirstChild("Nome")
			if nomeTier and nomeTier:IsA("TextLabel") then
				nomeTier.Text = i .. ". " .. info.Nome
				nomeTier.TextColor3 = if atualLinha
					then UiTheme.Ciano
					elseif passado then Color3.fromRGB(225, 232, 244)
					else Color3.fromRGB(166, 174, 190)
			end
			local detalheTier = linha:FindFirstChild("Detalhe")
			if detalheTier and detalheTier:IsA("TextLabel") then
				detalheTier.Text = string.format(
					"%s dano · %d Nv · %s ouro",
					UiTheme.numero(info.Dano),
					info.Nivel,
					UiTheme.numero(info.Custo)
				)
				detalheTier.TextColor3 = cor
			end
			local seloTier = linha:FindFirstChild("Selo")
			if seloTier and seloTier:IsA("TextLabel") then
				seloTier.Text = if atualLinha then "ATUAL" elseif passado then "✓" else ""
				seloTier.TextColor3 = cor
			end
			linha.BackgroundColor3 = if atualLinha
				then Color3.fromRGB(28, 48, 62)
				elseif passado then Color3.fromRGB(28, 46, 40)
				else UiTheme.Cartao
			local borda = linha:FindFirstChildOfClass("UIStroke")
			if borda then
				borda.Color = cor
				borda.Transparency = if atualLinha then 0.1 else 0.55
			end
			-- Ícone do tier: coloriza na cor do estado atual/passado.
			local iconeTierLinha = linha:FindFirstChild("Icone")
			local imgTier = iconeTierLinha and iconeTierLinha:FindFirstChild("Imagem")
			if imgTier and imgTier:IsA("ImageLabel") then
				imgTier.ImageColor3 = if atualLinha or passado
					then Color3.new(1, 1, 1)
					else Color3.fromRGB(150, 158, 178)
			end
		end
	end

	-- Botão de evolução: a UI só habilita quando nível e ouro atendem ao próximo.
	local btEvoluir = gear:FindFirstChild("Evoluir")
	if btEvoluir and btEvoluir:IsA("TextButton") then
		local proximo: any = if tier < #defs then defs[tier + 1] else nil
		local texto = "MÁXIMO"
		local liberado = false
		if proximo then
			if d.Nivel < proximo.Nivel then
				texto = "Nv. " .. proximo.Nivel .. " necessário"
			elseif d.Ouro < proximo.Custo then
				texto = "Faltam " .. UiTheme.numero(proximo.Custo - d.Ouro) .. " ouro"
			else
				texto = string.format("EVOLUIR — %s ouro", UiTheme.numero(proximo.Custo))
				liberado = true
			end
		end
		btEvoluir.Text = texto
		-- Desabilitado por Interactable: o servidor segue validando de qualquer forma.
		UiTheme.estadoBotao(btEvoluir, if liberado then "normal" else "disabled", UiTheme.sucesso)
		btEvoluir.Active = liberado
		btEvoluir.Interactable = liberado
		btEvoluir.Selectable = liberado
	end

	-- Botões de upgrade: mostram nível/teto e preço apenas como texto.
	-- O servidor continua validando custo e teto; nada de preço é enviado.
	local ups: any = d.Upgrades or {}
	-- Os botões agora moram no ScrollingFrame "Upgrades" da janela.
	local listaUps = gear:FindFirstChild("Upgrades")
	-- Nomes curtos: o botão tem largura fixa, então o rótulo precisa ser compacto.
	local NOME_CURTO: { [string]: string } =
		{ Mochila = "Mochila", Inventario = "Inventário", Velocidade = "Velocidade", SlotPet = "Slot Pet" }
	for _, chave in ipairs({ "Mochila", "Inventario", "Velocidade", "SlotPet" }) do
		local b = listaUps and listaUps:FindFirstChild("Up_" .. chave)
		local info = Config.Upgrades[chave]
		-- Nível exibido nunca passa do teto (evita "Slot Pet · 7/3").
		local nivel: number = if info then math.min(ups[chave] or 0, info.MaxLevel) else ups[chave] or 0
		local curto = NOME_CURTO[chave] or chave
		if b and b:IsA("TextButton") and info then
			if nivel >= info.MaxLevel then
				b.Text = curto .. " · " .. nivel .. "/" .. info.MaxLevel .. " · MÁX"
				UiTheme.estadoBotao(b, "disabled")
				b.Active, b.Interactable = false, false
			else
				local preco = Economy.CustoUpgrade(chave, nivel)
				b.Text = string.format("%s · %d/%d · %s ouro", curto, nivel, info.MaxLevel, UiTheme.numero(preco))
				UiTheme.estadoBotao(b, "normal", Color3.fromRGB(24, 128, 198))
				b.Active, b.Interactable = true, true
			end
			b.TextStrokeTransparency = if nivel >= info.MaxLevel then 0.7 else 0.86
		end
	end

	-- Grade de pets: cards leves reutilizados por chave (B1: sem ViewportFrame por item).
	local janelaPets = gui:FindFirstChild("JanelaPets") :: any
	local lista = janelaPets.Lista :: ScrollingFrame
	local vazio = janelaPets:FindFirstChild("Vazio")
	local detalhePets = janelaPets:FindFirstChild("Detalhe")
	-- Compatibilidade defensiva: removes qualquer label de vazio legado dentro da lista.
	local vazioLegadoPets = lista:FindFirstChild("Vazio")
	if vazioLegadoPets then
		vazioLegadoPets:Destroy()
	end
	local chaves: { string } = {}
	for chave in pairs(d.InventarioPets) do
		chaves[#chaves + 1] = chave
	end
	table.sort(chaves)

	local equipadasPorChave: { [string]: number } = {}
	for _, c in ipairs(d.PetsEquipados) do
		equipadasPorChave[c] = (equipadasPorChave[c] or 0) + 1
	end

	for _, filho in ipairs(lista:GetChildren()) do
		if filho:IsA("Frame") and string.sub(filho.Name, 1, 4) == "Pet_" then
			local chave = string.sub(filho.Name, 5)
			if not d.InventarioPets[chave] then
				selecionado[chave] = nil
				if petDetalheChave == chave then
					petDetalheChave = nil
				end
				filho:Destroy()
			end
		end
	end

	local totalInventario = 0
	local totalVisivel = 0
	local totalCopias = 0
	local chavesVisiveis: { string } = {}
	local visiveisSet: { [string]: boolean } = {}
	table.clear(petQtdCache)
	table.clear(petEqCache)
	for _, chave in ipairs(chaves) do
		local qtd: number = d.InventarioPets[chave] or 0
		if qtd > 0 then
			totalInventario += 1
			totalCopias += qtd
			local eq = equipadasPorChave[chave] or 0
			petQtdCache[chave] = qtd
			petEqCache[chave] = eq
			local existente = lista:FindFirstChild("Pet_" .. chave)
			local cartao: Frame
			if existente and existente:IsA("Frame") then
				cartao = existente
			else
				cartao = criarCartaoPet(lista, chave)
			end
			-- Filtro (F7): esconde sem destruir para reutilizar o card ao trocar o filtro.
			local passa = petPassaFiltro(chave, eq)
			cartao.Visible = passa
			if passa then
				totalVisivel += 1
				chavesVisiveis[#chavesVisiveis + 1] = chave
				visiveisSet[chave] = true
				cartao.LayoutOrder = totalVisivel
				atualizarCartaoPet(cartao, chave, qtd, eq, selecionado[chave] == true)
			end
		end
	end

	local equipadosLabel = janelaPets.Cabecalho:FindFirstChild("Equipados")
	if equipadosLabel and equipadosLabel:IsA("TextLabel") then
		equipadosLabel.Text = "Equipados: " .. #d.PetsEquipados .. " / " .. (d.Slots or 0)
	end
	local inventarioLabel = janelaPets.Cabecalho:FindFirstChild("Inventario")
	if inventarioLabel and inventarioLabel:IsA("TextLabel") then
		inventarioLabel.Text = "Inventário: " .. totalCopias .. (if totalCopias == 1 then " pet" else " pets")
	end
	local btFiltroLabel = janelaPets.Cabecalho:FindFirstChild("BtFiltroPets")
	if btFiltroLabel and btFiltroLabel:IsA("TextButton") then
		btFiltroLabel.Text = textoFiltroPet()
		ajustarLinhaUnica(btFiltroLabel, btFiltroLabel.Text, Enum.Font.GothamBold, 138, 14, 10)
	end

	-- Aviso próprio quando o filtro esconde tudo (não confundir com inventário vazio).
	local filtroVazio = janelaPets:FindFirstChild("FiltroVazio")
	if not filtroVazio and totalInventario > 0 and totalVisivel == 0 then
		local aviso = Instance.new("TextLabel")
		aviso.Name = "FiltroVazio"
		aviso.Position = UDim2.new(0, 12, 0, 60)
		aviso.Size = UDim2.new(1, -316, 1, -142)
		aviso.BackgroundTransparency = 1
		aviso.Text = "Nenhum pet neste filtro"
		aviso.TextColor3 = Color3.fromRGB(200, 206, 220)
		aviso.Font = Enum.Font.GothamBold
		aviso.TextScaled = true
		aviso.TextWrapped = true
		aviso.ZIndex = 4
		local limiteAviso = Instance.new("UITextSizeConstraint")
		limiteAviso.MinTextSize = 12
		limiteAviso.MaxTextSize = 15
		limiteAviso.Parent = aviso
		aviso.Parent = janelaPets
		filtroVazio = aviso
	end
	if filtroVazio and filtroVazio:IsA("TextLabel") then
		filtroVazio.Visible = totalInventario > 0 and totalVisivel == 0
	end

	if totalInventario == 0 then
		lista.Visible = false
		if detalhePets and detalhePets:IsA("Frame") then
			detalhePets.Visible = false
		end
		if vazio and vazio:IsA("Frame") then
			vazio.Visible = true
		end
		petDetalheChave = nil
		montarDetalhePet(nil)
	elseif totalVisivel == 0 then
		lista.Visible = false
		if detalhePets and detalhePets:IsA("Frame") then
			detalhePets.Visible = false
		end
		if vazio and vazio:IsA("Frame") then
			vazio.Visible = false
		end
		petDetalheChave = nil
		montarDetalhePet(nil)
	else
		lista.Visible = true
		if detalhePets and detalhePets:IsA("Frame") then
			detalhePets.Visible = true
		end
		if vazio and vazio:IsA("Frame") then
			vazio.Visible = false
		end
	end

	-- Detalhe unico (B1): mantem selecao atual ou escolhe o primeiro pet visivel.
	if totalVisivel > 0 then
		local alvo = petDetalheChave
		if not (alvo and visiveisSet[alvo]) then
			alvo = chavesVisiveis[1]
		end
		if alvo then
			local precisaRemontar = (petDetalheChave ~= alvo)
				or (petDetalheModelo == nil)
				or (petDetalheModelo.Parent == nil)
			-- Atualiza textos sempre; remonta viewport apenas quando troca/invalidou.
			if precisaRemontar then
				montarDetalhePet(alvo)
			else
				-- Refresh textual (qtd/equipado/mult) sem recriar modelo.
				local nomePet, estagio = Economy.SepararChave(alvo)
				local def = Economy.Pet(nomePet)
				local raridade = if def then def.Raridade else "Comum"
				local cor = corDaRaridade(raridade)
				local mult = if def then Economy.MultiplicadorPet(def) * Economy.MultiplicadorEstagio(estagio) else 1
				local qtd = petQtdCache[alvo] or 0
				local eq = petEqCache[alvo] or 0
				local detalhe = janelaPets:FindFirstChild("Detalhe")
				if detalhe and detalhe:IsA("Frame") then
					local nomeLbl = detalhe:FindFirstChild("Nome")
					local rarLbl = detalhe:FindFirstChild("Raridade")
					local multLbl = detalhe:FindFirstChild("Multiplicador")
					local statusLbl = detalhe:FindFirstChild("Status")
					if nomeLbl and nomeLbl:IsA("TextLabel") then
						nomeLbl.Text = UiTheme.nomePet(nomePet)
						nomeLbl.TextColor3 = cor
					end
					if rarLbl and rarLbl:IsA("TextLabel") then
						local sufixo = if estagio ~= "Normal" then ("  |  " .. nomeEstagio(estagio)) else ""
						rarLbl.Text = nomeRaridade(raridade) .. "  " .. estrelasRaridade(raridade) .. sufixo
						rarLbl.TextColor3 = cor
					end
					if multLbl and multLbl:IsA("TextLabel") then
						multLbl.Text = "Multiplicador: x" .. UiTheme.numero(mult)
					end
					if statusLbl and statusLbl:IsA("TextLabel") then
						statusLbl.Text = if eq > 0
							then string.format("Equipado %d/%d", math.min(eq, math.max(qtd, 1)), math.max(qtd, 1))
							else "No inventário"
						statusLbl.TextColor3 = if eq > 0 then UiTheme.Verde else Color3.fromRGB(185, 190, 200)
					end
				end
			end
		end
	end

	-- Máquina de Fusão: janela própria, alimentada pelo mesmo inventário.
	local janelaFusao = gui:FindFirstChild("JanelaFusao") :: any
	local listaFusao = janelaFusao.Lista :: ScrollingFrame
	local vazioFusao = janelaFusao:FindFirstChild("Vazio")
	-- Remove label legado de vazio que ficava dentro da lista em versões antigas.
	local vazioLegadoFusao = listaFusao:FindFirstChild("Vazio")
	if vazioLegadoFusao then
		vazioLegadoFusao:Destroy()
	end
	local chavesFusao: { string } = {}
	for chave in pairs(d.InventarioPets) do
		chavesFusao[#chavesFusao + 1] = chave
	end
	table.sort(chavesFusao)
	local vistosFusao: { [string]: boolean } = {}
	local fundiveis = 0
	local ordemFusao = 0
	for _, chave in ipairs(chavesFusao) do
		local qtd: number = d.InventarioPets[chave] or 0
		-- Só trios completos e ainda evoluíveis: etéreo é o topo da cadeia.
		if qtd >= 3 and not string.find(chave, "|Etereo") then
			fundiveis += 1
			ordemFusao += 1
			vistosFusao[chave] = true
			local nome, estagio = Economy.SepararChave(chave)
			local proximo = Economy.ProximoEstagio(estagio) or "Etereo"
			local def = Economy.Pet(nome)
			-- Prévia antes/depois: base da raridade × multiplicador do estágio.
			local base = if def then Economy.MultiplicadorPet(def) else 1
			local atual = base * Economy.MultiplicadorEstagio(estagio)
			local novo = base * Economy.MultiplicadorEstagio(proximo)
			local corEstagio = CORES_ESTAGIO[estagio] or CORES_ESTAGIO.Normal
			local existente = listaFusao:FindFirstChild("Fusao_" .. chave)
			local linhaFusao: Frame
			if existente and existente:IsA("Frame") then
				linhaFusao = existente
			else
				linhaFusao = criarLinhaFusao(listaFusao, chave)
			end
			linhaFusao.LayoutOrder = ordemFusao
			local borda = linhaFusao:FindFirstChild("Borda")
			if borda and borda:IsA("UIStroke") then
				borda.Color = corEstagio:Lerp(Color3.fromRGB(70, 82, 112), 0.5)
			end
			local icone = linhaFusao:FindFirstChild("Icone")
			if icone then
				local bordaIcone = icone:FindFirstChild("Borda")
				if bordaIcone and bordaIcone:IsA("UIStroke") then
					bordaIcone.Color = corEstagio
				end
				local simbolo = icone:FindFirstChild("Simbolo")
				if simbolo and simbolo:IsA("TextLabel") then
					simbolo.TextColor3 = corEstagio
				end
			end
			local nomeLbl = linhaFusao:FindFirstChild("Nome")
			if nomeLbl and nomeLbl:IsA("TextLabel") then
				nomeLbl.Text = UiTheme.nomePet(nome) .. " · " .. nomeEstagio(estagio)
			end
			local receitaLbl = linhaFusao:FindFirstChild("Receita")
			if receitaLbl and receitaLbl:IsA("TextLabel") then
				receitaLbl.Text = string.format("3x %s → 1x %s", nomeEstagio(estagio), nomeEstagio(proximo))
				receitaLbl.TextColor3 = corEstagio
			end
			local multiLbl = linhaFusao:FindFirstChild("Multi")
			if multiLbl and multiLbl:IsA("TextLabel") then
				multiLbl.Text = string.format("x%.2f → x%.2f · %d disponíveis", atual, novo, qtd)
			end
		end
	end
	for _, filho in ipairs(listaFusao:GetChildren()) do
		if filho:IsA("Frame") and string.sub(filho.Name, 1, 6) == "Fusao_" then
			local chave = string.sub(filho.Name, 7)
			if not vistosFusao[chave] then
				filho:Destroy()
			end
		end
	end
	listaFusao.CanvasSize = UDim2.new(0, 0, 0, 0)
	if fundiveis == 0 then
		listaFusao.Visible = false
		if vazioFusao and vazioFusao:IsA("Frame") then
			vazioFusao.Visible = true
		end
	else
		listaFusao.Visible = true
		if vazioFusao and vazioFusao:IsA("Frame") then
			vazioFusao.Visible = false
		end
	end

	-- Altar: requisitos dinâmicos, recompensa e comparação com o estado real.
	local janelaRebirth = gui:FindFirstChild("JanelaRebirth")
	if janelaRebirth then
		local r: number = d.Rebirths or 0
		local reqAltar = Economy.RequisitosRebirth(r)
		local rec = Economy.RecompensasRebirth(r)
		local tituloR = janelaRebirth:FindFirstChild("Titulo")
		if tituloR and tituloR:IsA("TextLabel") then
			tituloR.Text = "ALTAR DE REBIRTH · R" .. r
		end
		local okNivel = d.Nivel >= reqAltar.Nivel
		local okOuro = d.Ouro >= reqAltar.Ouro
		local corErro = Color3.fromRGB(255, 142, 142)
		local labelNivel = janelaRebirth:FindFirstChild("ReqNivel")
		if labelNivel and labelNivel:IsA("TextLabel") then
			labelNivel.Text = "Nível: " .. d.Nivel .. " / " .. reqAltar.Nivel
			labelNivel.TextColor3 = if okNivel then UiTheme.Verde else corErro
		end
		local labelOuro = janelaRebirth:FindFirstChild("ReqOuro")
		if labelOuro and labelOuro:IsA("TextLabel") then
			labelOuro.Text = "Ouro: " .. UiTheme.numero(d.Ouro) .. " / " .. UiTheme.numero(reqAltar.Ouro)
			labelOuro.TextColor3 = if okOuro then UiTheme.Verde else corErro
		end
		-- Os fills moram dentro de BarraNivelFundo/BarraOuroFundo: busca recursiva.
		local barraNivel = janelaRebirth:FindFirstChild("BarraNivelFill", true)
		if barraNivel and barraNivel:IsA("Frame") then
			local ratio = if reqAltar.Nivel > 0 then math.clamp(d.Nivel / reqAltar.Nivel, 0, 1) else 1
			barraNivel.Size = UDim2.fromScale(ratio, 1)
			-- Verde vibrante ao completar; ciano forte no progresso parcial.
			barraNivel.BackgroundColor3 = if okNivel then Color3.fromRGB(96, 236, 150) else Color3.fromRGB(86, 180, 255)
		end
		local barraOuro = janelaRebirth:FindFirstChild("BarraOuroFill", true)
		if barraOuro and barraOuro:IsA("Frame") then
			local ratio = if reqAltar.Ouro > 0 then math.clamp(d.Ouro / reqAltar.Ouro, 0, 1) else 1
			barraOuro.Size = UDim2.fromScale(ratio, 1)
			-- Dourado vibrante ao completar; âmbar visível no progresso parcial.
			barraOuro.BackgroundColor3 = if okOuro then Color3.fromRGB(255, 210, 86) else Color3.fromRGB(255, 176, 72)
		end
		local comparacao = janelaRebirth:FindFirstChild("Comparacao")
		if comparacao and comparacao:IsA("TextLabel") then
			-- Atual = bônus acumulado; novo = multiplicador devolvido pelo Economy.
			comparacao.Text = (
				string
					.format("Atual x%.2f → Após x%.2f", 1 + r * Config.Rebirth.BonusPorRebirth, rec.Mult)
					:gsub("%.", ",")
			)
			comparacao.TextColor3 = Color3.fromRGB(132, 232, 255)
		end
		local bonus = janelaRebirth:FindFirstChild("Bonus")
		if bonus and bonus:IsA("TextLabel") then
			bonus.Text = (string.format("+%d Gemas · +%.2fx permanente", rec.Gemas, rec.Ganho):gsub("%.", ","))
			bonus.TextColor3 = Color3.fromRGB(138, 246, 166)
		end
		local resumoRebirth = janelaRebirth:FindFirstChild("ResumoRebirth")
		if resumoRebirth and resumoRebirth:IsA("TextLabel") then
			resumoRebirth.TextColor3 = Color3.fromRGB(236, 242, 252)
		end
		-- Linha de bloqueio: diz exatamente o que falta antes de liberar o botão.
		local noLimite = r >= Config.Rebirth.MaxRebirths
		local faltas: { string } = {}
		if noLimite then
			faltas[#faltas + 1] = "Limite de " .. Config.Rebirth.MaxRebirths .. " Rebirths atingido"
		else
			if not okNivel then
				faltas[#faltas + 1] = (reqAltar.Nivel - d.Nivel) .. " níveis"
			end
			if not okOuro then
				faltas[#faltas + 1] = UiTheme.numero(math.max(0, reqAltar.Ouro - d.Ouro)) .. " de Ouro"
			end
		end
		local falta = janelaRebirth:FindFirstChild("Falta")
		if falta and falta:IsA("TextLabel") then
			falta.Text = if #faltas == 0 then "" else "Falta: " .. table.concat(faltas, " · ")
			falta.TextColor3 = corErro
		end
		local btRebirth = janelaRebirth:FindFirstChild("BtRebirth")
		if btRebirth and btRebirth:IsA("TextButton") then
			local liberado = okNivel and okOuro and not noLimite
			-- Desabilitado por Selectable/Interactable: o servidor segue validando.
			btRebirth.Interactable = liberado
			btRebirth.Text = if noLimite
				then "REBIRTH MÁXIMO"
				elseif liberado then "REALIZAR REBIRTH"
				else "REBIRTH BLOQUEADO"
			-- Botão único: verde esmeralda + contorno dourado quando liberado;
			-- estado disabled usa fundo neutro e texto claro (nunca escuro no escuro).
			UiTheme.estadoBotao(
				btRebirth,
				if liberado then "normal" else "disabled",
				if liberado then UiTheme.sucesso else nil
			)
			local fundo = btRebirth:FindFirstChild("Fundo")
			if fundo and fundo:IsA("Frame") then
				local bordaExistente = fundo:FindFirstChild("BordaDourada")
				local traco: UIStroke
				if bordaExistente and bordaExistente:IsA("UIStroke") then
					traco = bordaExistente
				else
					local nova = Instance.new("UIStroke")
					nova.Name = "BordaDourada"
					nova.Parent = fundo
					traco = nova
				end
				traco.Color = if liberado then UiTheme.Dourado else Color3.fromRGB(120, 128, 145)
				traco.Thickness = 2
				traco.Transparency = if liberado then 0.1 else 0.55
				traco.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			end
		end
	end

	-- Loja: runas compradas viram nível máximo e bloqueiam recompra.
	-- B3: Loja (abas Gamepasses/Pocoes/Moedas) + estados de compra/pocoes.
	local janelaLoja = gui:FindFirstChild("JanelaLoja")
	if janelaLoja and janelaLoja:IsA("Frame") then
		local conteudoLoja = janelaLoja:FindFirstChild("Conteudo")
		local paginaPasses = conteudoLoja and conteudoLoja:FindFirstChild("Pagina_Gamepasses")
		local paginaPocoes = conteudoLoja and conteudoLoja:FindFirstChild("Pagina_Pocoes")
		local paginaMoedas = conteudoLoja and conteudoLoja:FindFirstChild("Pagina_Moedas")
		local abaP = janelaLoja:FindFirstChild("Aba_Gamepasses")
		local abaPo = janelaLoja:FindFirstChild("Aba_Pocoes")
		local abaM = janelaLoja:FindFirstChild("Aba_Moedas")
		local marcadorAba = janelaLoja:FindFirstChild("AbaAtual")
		local marcadorTodos = janelaLoja:FindFirstChild("MostrarTodos")
		local abaLojaAtual = if marcadorAba and marcadorAba:IsA("StringValue") then marcadorAba.Value else "Gamepasses"
		local abaNorm = if abaLojaAtual == "Pocoes" then "Poções" else abaLojaAtual
		local mostrarTodosPasses = if marcadorTodos and marcadorTodos:IsA("BoolValue")
			then marcadorTodos.Value
			else false

		if paginaPasses and paginaPasses:IsA("Frame") then
			paginaPasses.Visible = abaNorm == "Gamepasses"
		end
		if paginaPocoes and paginaPocoes:IsA("ScrollingFrame") then
			paginaPocoes.Visible = abaNorm == "Poções"
		end
		if paginaMoedas and paginaMoedas:IsA("Frame") then
			paginaMoedas.Visible = abaNorm == "Moedas"
		end
		if abaP and abaP:IsA("TextButton") then
			pintarAbaLoja(abaP, abaNorm == "Gamepasses")
		end
		if abaPo and abaPo:IsA("TextButton") then
			pintarAbaLoja(abaPo, abaNorm == "Poções")
		end
		if abaM and abaM:IsA("TextButton") then
			pintarAbaLoja(abaM, abaNorm == "Moedas")
		end

		local grade = paginaPasses and paginaPasses:FindFirstChild("Grade")
		if grade and grade:IsA("ScrollingFrame") then
			local limite = if mostrarTodosPasses
				then #MonetizationConfig.GamePasses
				else math.min(6, #MonetizationConfig.GamePasses)
			for i, pass in ipairs(MonetizationConfig.GamePasses) do
				local card = grade:FindFirstChild("Pass_" .. pass.Chave)
				if card and card:IsA("Frame") then
					card.Visible = i <= limite
					aplicarCardPass(card, pass, passesOwned[pass.Chave] == true)
				end
			end
			local btnVerTodos = if paginaPasses then paginaPasses:FindFirstChild("VerTodos") else nil
			if btnVerTodos and btnVerTodos:IsA("TextButton") then
				btnVerTodos.Text = if mostrarTodosPasses then "Mostrar menos" else "Ver todos os passes"
				btnVerTodos.Visible = #MonetizationConfig.GamePasses > 6
			end
		end

		atualizarPocoesLoja(d)

		if paginaMoedas and paginaMoedas:IsA("Frame") then
			local aviso = paginaMoedas:FindFirstChild("Aviso")
			if aviso and aviso:IsA("TextLabel") then
				aviso.Text = "Pacotes de moedas com Robux chegam em breve — compras ainda indisponíveis."
			end
			local gradeMoedas = paginaMoedas:FindFirstChild("Grade")
			local rebirthsAtuais = tonumber(d.Rebirths) or 0
			if gradeMoedas and gradeMoedas:IsA("ScrollingFrame") then
				for i, pacote in ipairs(MonetizationConfig.PacotesMoeda) do
					local cartao = gradeMoedas:FindFirstChild("Pacote_" .. i)
					if cartao then
						local ouroLabel = cartao:FindFirstChild("Ouro")
						if ouroLabel and ouroLabel:IsA("TextLabel") then
							local textoOuro = Economy.Formatar(
								MonetizationConfig.calcularOuroPacote(pacote, rebirthsAtuais)
							) .. " Ouro"
							if ouroLabel.Text ~= textoOuro then
								ouroLabel.Text = textoOuro
							end
						end
					end
				end
			end
		end
	end

	-- Missões: abas Principais e Diárias alimentadas pelo mesmo estado.
	local janelaMissoes = gui:FindFirstChild("JanelaMissoes") :: any
	local estado: any = d.Missoes
	if janelaMissoes and type(estado) == "table" then
		local capitulos: any = estado.Capitulos or {}
		local atual: number = math.clamp(tonumber(estado.CapituloAtual) or 1, 1, math.max(#capitulos, 1))
		local cap: any = capitulos[atual]
		local liberado = type(cap) == "table" and cap.Liberado == true
		local missoesCap: any = if type(cap) == "table" then (cap.Missoes or {}) else {}
		local cab = janelaMissoes:FindFirstChild("Capitulo")
		if cab and cab:IsA("TextLabel") then
			local tituloCap = if type(cap) == "table" and type(cap.Titulo) == "string" then " · " .. cap.Titulo else ""
			cab.Text = "CAPÍTULO " .. tostring(atual) .. tituloCap
		end
		-- Preenche uma linha: texto, barra, progresso e botão de resgate.
		local function preencherLinha(linha: Instance?, m: any, sufixo: string, liberada: boolean)
			if not linha then
				return
			end
			local txt = linha:FindFirstChild("Txt" .. sufixo)
			local progLabel = linha:FindFirstChild("Prog" .. sufixo)
			local bt = linha:FindFirstChild("Bt" .. sufixo)
			local barraFundo = linha:FindFirstChild("BarraFundo")
			local barra = barraFundo and barraFundo:FindFirstChild("Barra")
			if type(m) ~= "table" then
				if txt and txt:IsA("TextLabel") then
					txt.Text = "—"
					txt.TextColor3 = Color3.fromRGB(150, 158, 172)
				end
				if progLabel and progLabel:IsA("TextLabel") then
					progLabel.Text = ""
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
			local meta = math.max(tonumber(m.Quantidade) or 0, 1)
			local prog = math.clamp(tonumber(m.Progresso) or 0, 0, meta)
			local texto = tostring(m.Texto or "Missão")
			if not liberada then
				texto = "BLOQUEADO · " .. texto
			end
			if txt and txt:IsA("TextLabel") then
				txt.Text = texto
				txt.TextColor3 = if liberada then Color3.fromRGB(235, 240, 250) else Color3.fromRGB(150, 158, 172)
			end
			if progLabel and progLabel:IsA("TextLabel") then
				progLabel.Text = prog .. "/" .. meta
			end
			if barra and barra:IsA("Frame") then
				barra.Size = UDim2.new(prog / meta, 0, 1, 0)
				barra.BackgroundColor3 = if prog >= meta then UiTheme.Verde else UiTheme.Ciano
			end
			linha:SetAttribute("MissaoId", tostring(m.Id or ""))
			if bt and bt:IsA("TextButton") then
				local pronto = liberada and prog >= meta and m.Resgatada ~= true
				local textoBotao: string
				if not liberada then
					textoBotao = "BLOQUEADO"
				elseif m.Resgatada == true then
					textoBotao = "RESGATADO"
				else
					textoBotao = "Resgatar (" .. tostring(tonumber(m.Gemas) or 5) .. " Gemas)"
				end
				bt.Text = textoBotao
				bt.Visible = true
				bt.Active, bt.Interactable, bt.Selectable = pronto, pronto, pronto
				bt.AutoButtonColor = pronto
				bt.TextColor3 = if pronto then Color3.new(1, 1, 1) else Color3.fromRGB(170, 178, 190)
				local fundo = bt:FindFirstChild("Fundo")
				if fundo and fundo:IsA("Frame") then
					fundo.BackgroundColor3 = if pronto then UiTheme.Verde else Color3.fromRGB(70, 78, 92)
				end
			end
		end
		local listaP = janelaMissoes:FindFirstChild("ListaPrincipais")
		if listaP then
			for i = 1, 5 do
				preencherLinha(listaP:FindFirstChild("Principal" .. i), missoesCap[i], tostring(i), liberado)
			end
		end
		-- Diárias: recompensa em Gemas ou poção, com resgate individual.
		local diarias: any = if type(estado.Diarias) == "table" then (estado.Diarias.Missoes or {}) else {}
		local listaD = janelaMissoes:FindFirstChild("ListaDiarias")
		if listaD then
			for i = 1, 4 do
				local m: any = diarias[i]
				local linha = listaD:FindFirstChild("Diaria" .. i)
				if type(m) == "table" then
					local recompensa = if type(m.Pocao) == "string" and m.Pocao ~= ""
						then m.Pocao
						else tostring(tonumber(m.Gemas) or 3) .. " Gemas"
					local copia: any = table.clone(m)
					copia.Texto = tostring(m.Texto or "Diária") .. " · " .. recompensa
					preencherLinha(linha, copia, tostring(i), true)
					local bt = linha and linha:FindFirstChild("Bt" .. i)
					if bt and bt:IsA("TextButton") and m.Resgatada ~= true then
						bt.Text = "Resgatar (" .. recompensa .. ")"
					end
				else
					preencherLinha(linha, nil, tostring(i), true)
				end
			end
		end
		atualizarViraEm()
	end

	-- Presentes: o estado alimenta o cronômetro de 1 Hz das cards.
	atualizarPresentes()
	-- Placa física do altar: acompanha o mesmo estado do jogador local.
	atualizarPlacaRebirth(d)
	-- Roleta: guarda o timestamp do giro grátis para o selo e o cronômetro.
	RoletaController.estado(d)
	-- Textos com emoji (✓, ✗, ⚠) viram ícone do IconsConfig a cada atualização.
	IconeTexto.aplicar(gui)
end

-- Atualização leve de missões: progresso/resgate chega pelo AetherNotify.
function Hud.atualizarMissoes(missoes: { [string]: any })
	if type(missoes) ~= "table" then
		return
	end
	estadoAtual.Missoes = missoes
	DiarioPanel.atualizar(estadoAtual)
	atualizarBadgesMenu(estadoAtual)
end

return Hud
