--!strict
-- Interface do Aether Forge: HUD, janelas, fusão, runas e progressão.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local UiTheme = require(script.Parent.UiTheme)
local UiIcons = require(script.Parent.UiIcons)
local MonetizationConfig = require(ReplicatedStorage.Shared.MonetizationConfig)
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Economy = require(ReplicatedStorage.Shared.Economy)
local monetCmd = ReplicatedStorage:WaitForChild("MonetizationCmd")

local Hud = {}
local passesOwned: { [string]: boolean } = {}
local jogador = Players.LocalPlayer
local evento: RemoteEvent
local gui: ScreenGui
local janelaAtual = ""
-- Versão do banner: um fechamento antigo não pode apagar um marco mais novo.
local anuncioVersao = 0
-- Guia da forja: evita empilhar feixes quando a mochila continua cheia.
local guiaForjaAtiva = false
-- Tweens do banner: guardados para cancelar um marco anterior no meio da animação.
local anuncioEntrada: Tween? = nil
local anuncioSaida: Tween? = nil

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
	b.Font = UiTheme.Corpo
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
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
	-- Contextual: o contorno escuro acompanha as letras e garante leitura.
	-- Reaproveita a borda criada por aplicarContornos: criar outra duplicaria o traço.
	local existente = b:FindFirstChildOfClass("UIStroke")
	local borda: UIStroke = existente or Instance.new("UIStroke")
	borda.Parent = b
	borda.Color = Color3.fromRGB(15, 18, 28)
	borda.Thickness = 2
	borda.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	borda.Transparency = 0.15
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
local function janela(nome: string, pos: UDim2, altura: number): Frame
	local f = painel(nome, UDim2.new(0, 360, 0, altura), pos, 0.06)
	f.Visible = false
	local fechar = Instance.new("TextButton")
	fechar.Name = "Fechar"
	fechar.Size = UDim2.new(0, 26, 0, 26)
	fechar.Position = UDim2.new(1, -32, 0, 6)
	fechar.Text = "X"
	fechar.Font = Enum.Font.GothamBold
	fechar.BackgroundColor3 = Color3.fromRGB(196, 62, 74)
	fechar.TextColor3 = Color3.new(1, 1, 1)
	fechar.BorderSizePixel = 0
	fechar.ZIndex = 10
	fechar.Parent = f
	-- 22 px de teto num selo de 26 px: o X continua centralizado.
	ajustarTexto(fechar, 16, 22)
	local cantoFechar = Instance.new("UICorner")
	cantoFechar.CornerRadius = UDim.new(0, 8)
	cantoFechar.Parent = fechar
	fechar.MouseButton1Click:Connect(function()
		f.Visible = false
		janelaAtual = ""
	end)
	return f
end

-- Cada recurso vira uma pílula: ícone e texto dentro do mesmo fundo arredondado.
local function linhaRecurso(
	pai: Instance,
	nome: string,
	texto: string,
	y: number,
	cor: Color3,
	icone: (Instance, number, number) -> Frame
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

-- Contorno escuro de 2 px em todo texto: legibilidade sobre qualquer fundo.
local function aplicarContornos(raiz: Instance)
	local function em(inst: Instance)
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			local alvo = inst :: GuiObject
			local existente = alvo:FindFirstChildOfClass("UIStroke")
			if existente then
				existente.Thickness = 2
				existente.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			else
				local s = Instance.new("UIStroke")
				s.Color = Color3.fromRGB(15, 18, 28)
				s.Thickness = 2
				s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
				s.Transparency = 0.1
				s.Parent = alvo
			end
		end
	end
	for _, d in ipairs(raiz:GetDescendants()) do
		em(d)
	end
	-- Textos criados depois (lista de pets, avisos) também recebem contorno.
	raiz.DescendantAdded:Connect(em)
end

function Hud.criar(eventoRemoto: RemoteEvent)
	evento = eventoRemoto
	gui = Instance.new("ScreenGui")
	gui.Name = "AetherHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	-- Global: garante que o texto do botão (ZIndex 2) fique acima do Frame Fundo (1).
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	gui.Parent = jogador:WaitForChild("PlayerGui")

	-- Barra superior: nível, XP e combo.
	local topo = painel("BarraTopo", UDim2.new(0, 520, 0, 76), UDim2.new(0.5, -260, 0, 12))
	-- Limites de largura: mantém a barra centralizada sem vazar em telas estreitas.
	local limiteTopo = Instance.new("UISizeConstraint")
	limiteTopo.MaxSize = Vector2.new(560, 76)
	limiteTopo.MinSize = Vector2.new(400, 76)
	limiteTopo.Parent = topo
	local nivel = rotulo(topo, "Nivel", "Nv.1 - Aprendiz", UDim2.new(0, 14, 0, 4), UiTheme.Dourado, 24)
	-- Faixa de 32 px: o nível cresce até 30 sem invadir a barra de XP (y=42).
	nivel.Size = UDim2.new(1, -16, 0, 32)
	ajustarTexto(nivel, 18, 30)
	local fundoXp = Instance.new("Frame")
	fundoXp.Name, fundoXp.Size, fundoXp.Position, fundoXp.BackgroundColor3, fundoXp.Parent =
		"XpFundo", UDim2.new(1, -28, 0, 14), UDim2.new(0, 14, 0, 42), Color3.fromRGB(44, 50, 68), topo
	local cantoXp = Instance.new("UICorner")
	cantoXp.CornerRadius = UDim.new(1, 0)
	cantoXp.Parent = fundoXp
	local barraXp = Instance.new("Frame")
	barraXp.Name, barraXp.Size, barraXp.BackgroundColor3, barraXp.Parent =
		"XpBarra", UDim2.new(0, 0, 1, 0), UiTheme.Verde, fundoXp
	local cantoBarra = Instance.new("UICorner")
	cantoBarra.CornerRadius = UDim.new(1, 0)
	cantoBarra.Parent = barraXp
	local xpTexto = rotulo(topo, "XpTexto", "XP 0 / 100", UDim2.new(0, 14, 0, 56), nil, 18)
	-- Altura 20: o rodapé do painel (76) fecha exato e o texto fica centralizado.
	xpTexto.Size = UDim2.new(1, -16, 0, 20)
	ajustarTexto(xpTexto, 16, 24)
	-- Combo ancorado à direita da barra para não vazar e invadir a PlayerList.
	local combo = rotulo(topo, "Combo", "", UDim2.new(1, -184, 0, 8), Color3.fromRGB(255, 160, 80), 18)
	combo.Size = UDim2.new(0, 170, 0, 26)
	combo.TextXAlignment = Enum.TextXAlignment.Right

	-- Painel lateral: começa abaixo da PlayerList nativa (topo direito).
	local lateral = painel("Lateral", UDim2.new(0, 250, 0, 176), UDim2.new(1, -262, 0, 172))
	linhaRecurso(lateral, "Ouro", "Ouro  0", 8, UiTheme.Dourado, UiIcons.ouro)
	linhaRecurso(lateral, "Gemas", "Gemas  0", 38, UiTheme.Ciano, UiIcons.gemas)
	linhaRecurso(lateral, "Mochila", "Mochila  0 / 100", 68, Color3.fromRGB(200, 170, 255), UiIcons.fragmentos)
	linhaRecurso(lateral, "Mult", "x1 ouro | x1 XP", 100, Color3.fromRGB(200, 220, 240), UiIcons.xp)
	linhaRecurso(lateral, "Prestigio", "Rebirth 0", 132, Color3.fromRGB(200, 150, 255), UiIcons.rebirth)

	local aviso = Instance.new("TextLabel")
	-- Aviso à esquerda do painel de nível: nunca sobrepõe topo-centro nem o banner.
	aviso.Name, aviso.Size, aviso.Position, aviso.BackgroundTransparency, aviso.Text, aviso.TextColor3, aviso.TextSize, aviso.Font, aviso.TextStrokeTransparency, aviso.Parent =
		"Aviso",
		UDim2.new(0, 270, 0, 30),
		UDim2.new(0, 16, 0, 16),
		1,
		"",
		Color3.fromRGB(255, 235, 150),
		16,
		Enum.Font.GothamBold,
		0.5,
		gui
	aviso.TextXAlignment = Enum.TextXAlignment.Left
	aviso.TextWrapped = false
	aviso.TextTruncate = Enum.TextTruncate.AtEnd

	-- Banner de marco: frame escuro com filete dourado, logo abaixo da barra superior.
	local banner = Instance.new("Frame")
	banner.Name = "Anuncio"
	banner.Size = UDim2.new(1, -460, 0, 52)
	banner.Position = UDim2.new(0.5, 0, 0, 96)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.BackgroundColor3 = UiTheme.Fundo
	banner.BackgroundTransparency = 0.08
	banner.BorderSizePixel = 0
	banner.Visible = false
	banner.Parent = gui
	-- Largura limitada: em telas largas encolhe e nunca invade a PlayerList.
	local limiteBanner = Instance.new("UISizeConstraint")
	limiteBanner.MaxSize = Vector2.new(560, 52)
	limiteBanner.MinSize = Vector2.new(200, 52)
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
	-- Texto escalável: o banner encolhe no celular sem perder legibilidade.
	local textoBanner = Instance.new("TextLabel")
	textoBanner.Name = "Texto"
	textoBanner.Size = UDim2.new(1, -24, 1, -10)
	textoBanner.Position = UDim2.new(0, 12, 0, 5)
	textoBanner.BackgroundTransparency = 1
	textoBanner.Text = ""
	textoBanner.TextColor3 = UiTheme.Dourado
	textoBanner.TextScaled = true
	textoBanner.Font = Enum.Font.GothamBold
	textoBanner.Parent = banner
	local limiteTexto = Instance.new("UITextSizeConstraint")
	limiteTexto.MaxTextSize = 26
	limiteTexto.MinTextSize = 12
	limiteTexto.Parent = textoBanner

	-- Ações rápidas: painel no canto inferior direito, livre da hotbar central.
	local botoes = Instance.new("Frame")
	botoes.Name, botoes.Size, botoes.Position, botoes.BackgroundTransparency, botoes.Parent =
		"Botoes", UDim2.new(0, 360, 0, 250), UDim2.new(1, -372, 1, -262), 1, gui
	-- Camada 0: os botões daqui ficam no nível dos painéis (1), então um modal
	-- aberto ainda cobre a barra em vez de deixá-la boiando sobre a janela.
	botoes.ZIndex = 0
	botao(botoes, "BtPets", "Pets", UDim2.new(0, 0, 0, 0), function()
		Hud.alternar("Pets")
	end, UDim2.new(0, 172, 0, 42))
	botao(botoes, "BtGear", "Gear", UDim2.new(0, 180, 0, 0), function()
		Hud.alternar("Gear")
	end, UDim2.new(0, 172, 0, 42))
	botao(botoes, "BtLoja", "Loja", UDim2.new(0, 0, 0, 48), function()
		Hud.alternar("Loja")
	end, UDim2.new(0, 172, 0, 42))
	botao(botoes, "BtMissoes", "Missões", UDim2.new(0, 180, 0, 48), function()
		Hud.alternar("Missoes")
	end, UDim2.new(0, 172, 0, 42))
	botao(botoes, "BtPresentes", "Presentes", UDim2.new(0, 0, 0, 96), function()
		Hud.alternar("Presentes")
	end, UDim2.new(0, 172, 0, 42))
	botao(botoes, "BtCodigos", "Códigos", UDim2.new(0, 180, 0, 96), function()
		Hud.alternar("Codigos")
	end, UDim2.new(0, 172, 0, 42))
	botao(botoes, "BtRobux", "Loja Robux", UDim2.new(0, 0, 0, 148), function()
		Hud.alternar("Robux")
	end, UDim2.new(0, 172, 0, 40), UiTheme.Dourado)
	-- Frenesi Etéreo: evento curto do servidor, sem contador próprio no HUD.
	botao(botoes, "BtFrenesi", "FRENESI", UDim2.new(0, 180, 0, 148), function()
		evento:FireServer("Frenesi")
	end, UDim2.new(0, 172, 0, 40), UiTheme.Roxo)
	botao(botoes, "BtVenderAgora", "Vender Agora", UDim2.new(0, 0, 0, 196), function()
		if passesOwned.MestreForja then
			monetCmd:FireServer("VenderAgora")
		else
			Hud.aviso("Requer Mestre Forja - 10 R$")
		end
	end, UDim2.new(0, 352, 0, 40), UiTheme.Verde)

	-- Pets: lista, ações e aba de fusão.
	local pets = janela("JanelaPets", UDim2.new(0, 12, 0, 176), 440)
	rotulo(pets, "TituloFusao", "FUSÃO — 3 pets iguais", UDim2.new(0, 10, 0, 6), UiTheme.Dourado, 16)
	local lista = Instance.new("ScrollingFrame")
	lista.Name = "Lista"
	lista.Size = UDim2.new(1, -20, 1, -116)
	lista.Position = UDim2.new(0, 10, 0, 34)
	lista.ScrollBarThickness = 6
	-- Fundo escuro do tema: evita o cinza-claro padrão do ScrollingFrame.
	lista.BackgroundColor3 = UiTheme.Cartao
	lista.BackgroundTransparency = 0.15
	lista.BorderSizePixel = 0
	lista.Parent = pets
	botao(pets, "Melhores", "Equipar Melhores", UDim2.new(0, 10, 1, -76), function()
		evento:FireServer("Pet", { Acao = "Melhores" })
	end, UDim2.new(1, -20, 0, 34))
	botao(pets, "LimparComuns", "Auto-Excluir Comuns", UDim2.new(0, 10, 1, -38), function()
		evento:FireServer("Pet", { Acao = "LimparComuns" })
	end, UDim2.new(1, -20, 0, 34))

	-- Gear: tiers e upgrades limitados pelo teto de cada melhoria.
	local gear = janela("JanelaGear", UDim2.new(1, -372, 0, 176), 360)
	rotulo(gear, "Atual", "Atual: Tier 1", UDim2.new(0, 10, 0, 8), UiTheme.Ciano, 16)
	rotulo(gear, "Proximo", "Próximo: Tier 2", UDim2.new(0, 10, 0, 38), nil, 14)
	rotulo(gear, "Custo", "Evolua para extrair mais", UDim2.new(0, 10, 0, 68), nil, 12)
	botao(gear, "Evoluir", "Evoluir Gear", UDim2.new(0, 10, 0, 102), function()
		evento:FireServer("EvoluirGear")
	end, UDim2.new(1, -20, 0, 40), UiTheme.Ciano)
	for i, chave in ipairs({ "Mochila", "Inventario", "Velocidade", "SlotPet" }) do
		botao(gear, "Up_" .. chave, "Upgrade " .. chave, UDim2.new(0, 10, 0, 150 + (i - 1) * 44), function()
			evento:FireServer("Upgrade", chave)
		end, UDim2.new(1, -20, 0, 34))
	end

	-- Loja: ovos, runas e rebirth.
	local loja = janela("JanelaLoja", UDim2.new(0.5, -180, 0.2, 0), 370)
	rotulo(loja, "TituloOvos", "OVOS", UDim2.new(0, 10, 0, 6), UiTheme.Dourado, 16)
	for i, chave in ipairs({ "Pedra", "Cristalino", "Cosmico" }) do
		-- Nome e preço vêm do GameConfig: o jogador precisa saber o custo.
		local ovo = Config.Ovos[chave]
		local nome = if ovo and ovo.Nome then ovo.Nome else chave
		local preco = if ovo and ovo.Preco then ovo.Preco else 0
		local texto = nome .. " · " .. UiTheme.numero(preco) .. " g"
		botao(loja, "Ovo_" .. chave, texto, UDim2.new(0, 10, 0, 34 + (i - 1) * 38), function()
			evento:FireServer("ComprarOvo", chave)
		end, UDim2.new(1, -20, 0, 34))
	end
	rotulo(loja, "TituloRunas", "RUNAS COM GEMAS", UDim2.new(0, 10, 0, 156), UiTheme.Ciano, 16)
	for i, chave in ipairs({ "Magnetica", "Sorte", "Velocidade" }) do
		botao(loja, "Runa_" .. chave, "Comprar " .. chave, UDim2.new(0, 10, 0, 184 + (i - 1) * 38), function()
			evento:FireServer("Runa", chave)
		end, UDim2.new(1, -20, 0, 34))
	end
	botao(loja, "BtRebirth", "REBIRTH (Nv.8 + 25k)", UDim2.new(0, 10, 0, 306), function()
		evento:FireServer("Rebirth")
	end, UDim2.new(1, -20, 0, 44), UiTheme.Roxo)

	-- Missões com progresso e resgate.
	local missoes = janela("JanelaMissoes", UDim2.new(0, 12, 0.5, 0), 240)
	for i = 1, 3 do
		rotulo(missoes, "Missao" .. i, "Missão " .. i .. " - 0/0", UDim2.new(0, 10, 0, 8 + (i - 1) * 72), nil, 13)
		botao(missoes, "Resgatar" .. i, "Resgatar", UDim2.new(0, 10, 0, 34 + (i - 1) * 72), function()
			evento:FireServer("Missao", i)
		end, UDim2.new(1, -20, 0, 30), UiTheme.Verde)
	end

	-- Presentes por tempo online.
	local presentes = janela("JanelaPresentes", UDim2.new(1, -372, 0.5, 0), 240)
	for i = 1, 6 do
		botao(
			presentes,
			"Presente" .. i,
			"Presente " .. i .. " (" .. i .. " min)",
			UDim2.new(0, 10, 0, 6 + (i - 1) * 38),
			function()
				evento:FireServer("Presente", i)
			end,
			UDim2.new(1, -20, 0, 32)
		)
	end

	-- Códigos promocionais.
	local codigos = janela("JanelaCodigos", UDim2.new(0.5, -180, 0.55, 0), 160)
	local caixa = Instance.new("TextBox")
	caixa.Name, caixa.Size, caixa.Position, caixa.BackgroundColor3, caixa.Text, caixa.TextColor3, caixa.TextSize, caixa.Font, caixa.Parent =
		"Campo",
		UDim2.new(1, -20, 0, 40),
		UDim2.new(0, 10, 0, 10),
		Color3.fromRGB(38, 46, 62),
		"",
		Color3.new(1, 1, 1),
		16,
		Enum.Font.Gotham,
		codigos
	botao(codigos, "BtCodigo", "Resgatar Código", UDim2.new(0, 10, 0, 62), function()
		if caixa.Text ~= "" then
			evento:FireServer("Codigo", caixa.Text)
		end
	end, UDim2.new(1, -20, 0, 40), UiTheme.Dourado)

	-- Loja Robux: grade dos 11 passes.
	local robux = janela("JanelaRobux", UDim2.new(0.5, -240, 0.15, 0), 440)
	for i, pass in ipairs(MonetizationConfig.GamePasses) do
		local col = (i - 1) % 2
		local lin = math.floor((i - 1) / 2)
		local cartao = botao(
			robux,
			"Pass_" .. pass.Chave,
			pass.Nome .. " - " .. pass.Preco .. " R$",
			UDim2.new(0, 10 + col * 174, 0, 10 + lin * 70),
			function()
				if pass.GamePassId > 0 then
					monetCmd:FireServer("Comprar", pass.Chave)
				else
					Hud.aviso("Passe " .. pass.Nome .. " ainda sem ID - em breve")
				end
			end,
			UDim2.new(0, 166, 0, 62),
			if pass.Destaque then UiTheme.Dourado else nil
		)
		-- Card estreito (166 px) num par de colunas: piso 16 evita o nome vazar.
		ajustarTexto(cartao, 16, 24)
		if pass.Badge then
			cartao.Text = pass.Nome .. " ★ " .. pass.Preco .. " R$"
		end
	end

	-- ESC fecha qualquer modal aberto e limpa o estado atual.
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape then
			for _, n in ipairs({
				"Pets",
				"Gear",
				"Loja",
				"Missoes",
				"Presentes",
				"Codigos",
				"Robux",
			}) do
				local j = gui:FindFirstChild("Janela" .. n)
				if j then
					(j :: GuiObject).Visible = false
				end
			end
			janelaAtual = ""
		end
	end)

	-- Último passo: nenhum texto fica sem contorno.
	aplicarContornos(gui)
end

-- Recebe o estado de monetização do servidor.
function Hud.monetizacao(d: { [string]: any })
	passesOwned = {}
	for _, chave in ipairs(d.Passes or {}) do
		passesOwned[chave] = true
	end
	local botoes = gui:FindFirstChild("Botoes")
	local botaoVenda = botoes and botoes:FindFirstChild("BtVenderAgora")
	if botaoVenda and botaoVenda:IsA("TextButton") then
		botaoVenda.Text = passesOwned.MestreForja and "Vender Agora" or "🔒 Vender 10 R$"
	end
	local janelaRobux = gui:FindFirstChild("JanelaRobux")
	if janelaRobux then
		for _, pass in ipairs(MonetizationConfig.GamePasses) do
			local cartao = janelaRobux:FindFirstChild("Pass_" .. pass.Chave)
			if cartao and cartao:IsA("TextButton") and passesOwned[pass.Chave] then
				cartao.Text = "ADQUIRIDO ✔ " .. pass.Nome
				-- O fundo do botão agora é o Frame "Fundo": repinta ele, não o botão.
				local fundo = cartao:FindFirstChild("Fundo")
				if fundo and fundo:IsA("Frame") then
					fundo.BackgroundColor3 = UiTheme.Verde
					-- Sem refazer o gradiente, a base escura antiga apagaria o verde.
					gradiente(fundo, UiTheme.Verde)
				end
			end
		end
	end
end

function Hud.alternar(nome: string)
	janelaAtual = if janelaAtual == nome then "" else nome
	for _, n in ipairs({
		"JanelaPets",
		"JanelaGear",
		"JanelaLoja",
		"JanelaMissoes",
		"JanelaPresentes",
		"JanelaCodigos",
		"JanelaRobux",
	}) do
		local alvo = gui:FindFirstChild(n)
		if alvo and alvo:IsA("Frame") then
			alvo.Visible = n == "Janela" .. janelaAtual
		end
	end
end

-- Guia visual: feixe dourado do jogador até a Forja quando a mochila enche.
local function guiarForja()
	if guiaForjaAtiva then
		return
	end
	local plr = Players.LocalPlayer
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local est = workspace:FindFirstChild("AetherForge")
	local estacoes = est and est:FindFirstChild("Estacoes")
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

function Hud.aviso(texto: string)
	local a = gui:FindFirstChild("Aviso") :: TextLabel
	a.Text = texto
	-- Minúsculo: a mensagem do servidor pode variar em maiúsculas.
	local minusculo = string.lower(texto)
	if string.find(minusculo, "mochila", 1, true) and string.find(minusculo, "cheia", 1, true) then
		guiarForja()
	end
	task.delay(3, function()
		if a.Text == texto then
			a.Text = ""
		end
	end)
end

-- Banner de marco: desce com quique, fica 3 s e sobe de volta.
function Hud.anunciar(texto: string)
	local frame = gui and gui:FindFirstChild("Anuncio")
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
	frame.Position = UDim2.new(0.5, 0, 0, 56)
	frame.BackgroundTransparency = 0.4
	rotuloBanner.TextTransparency = 1
	anuncioEntrada = TweenService:Create(frame, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 96),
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
			Position = UDim2.new(0.5, 0, 0, 56),
			BackgroundTransparency = 1,
		})
		anuncioSaida = saida
		TweenService:Create(rotuloBanner, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		saida.Completed:Once(function()
			if versao == anuncioVersao then
				frame.Visible = false
			end
		end)
		saida:Play()
	end)
end

-- Atualiza números, listas, missões e opções de fusão.
function Hud.atualizar(d: { [string]: any })
	-- Filhos do painel são acessados por nome: cast único para any.
	local topo = gui:FindFirstChild("BarraTopo") :: any
	topo.Nivel.Text = "Nv." .. d.Nivel .. " - " .. d.Patente
	topo.XpFundo.XpBarra.Size = UDim2.new(math.clamp(d.XP / math.max(1, d.XpNecessario), 0, 1), 0, 1, 0)
	topo.XpTexto.Text = "XP " .. UiTheme.numero(d.XP) .. " / " .. UiTheme.numero(d.XpNecessario)
	topo.Combo.Text = d.Combo > 1 and ("COMBO x" .. d.Combo) or ""

	-- Recursos agora vivem dentro das pílulas: busca em dois níveis.
	local lat = gui:FindFirstChild("Lateral") :: any
	textoRecurso(lat, "Ouro", "Ouro  " .. UiTheme.numero(d.Ouro))
	textoRecurso(lat, "Gemas", "Gemas  " .. UiTheme.numero(d.Gemas))
	textoRecurso(lat, "Mochila", "Mochila  " .. UiTheme.numero(d.Fragmentos) .. " / " .. UiTheme.numero(d.Capacidade))
	textoRecurso(
		lat,
		"Mult",
		"x"
			.. UiTheme.numero(math.floor(d.MultOuro * 100) / 100)
			.. " ouro | x"
			.. UiTheme.numero(math.floor(d.MultXp * 100) / 100)
			.. " XP"
	)
	textoRecurso(lat, "Prestigio", "Rebirth " .. d.Rebirths)

	local gear = gui:FindFirstChild("JanelaGear") :: any
	gear.Atual.Text = "Atual: " .. d.GearNome .. " (Tier " .. d.GearTier .. ")"
	gear.Proximo.Text = "Próximo: Tier " .. math.min(d.GearTier + 1, 5)

	-- Botões de upgrade: mostram nível/teto e preço apenas como texto.
	-- O servidor continua validando custo e teto; nada de preço é enviado.
	local ups: any = d.Upgrades or {}
	for _, chave in ipairs({ "Mochila", "Inventario", "Velocidade", "SlotPet" }) do
		local b = gear:FindFirstChild("Up_" .. chave)
		local info = Config.Upgrades[chave]
		local nivel: number = ups[chave] or 0
		if b and b:IsA("TextButton") and info then
			if nivel >= info.MaxLevel then
				b.Text = info.Nome .. " · NÍVEL MÁXIMO"
				b.Active, b.Interactable, b.AutoButtonColor = false, false, false
			else
				local preco = Economy.CustoUpgrade(chave, nivel)
				b.Text = string.format("%s · Nv %d/%d · %s g", info.Nome, nivel, info.MaxLevel, UiTheme.numero(preco))
				b.Active, b.Interactable, b.AutoButtonColor = true, true, true
			end
		end
	end

	-- Lista de pets dentro da janela: também resolvida por nome.
	local janelaPets = gui:FindFirstChild("JanelaPets") :: any
	local lista = janelaPets.Lista :: ScrollingFrame
	-- Preserva o aviso de estado vazio; apenas os botões são recriados.
	local vazio = lista:FindFirstChild("Vazio")
	for _, filho in ipairs(lista:GetChildren()) do
		if filho ~= vazio then
			filho:Destroy()
		end
	end
	local y = 0
	local total = 0
	for chave, qtd in pairs(d.InventarioPets) do
		total += 1
		local eq = false
		for _, c in ipairs(d.PetsEquipados) do
			if c == chave then
				eq = true
			end
		end
		-- Multiplicador do card: pet x estágio, como o servidor calcula.
		local nomePet, estagioPet = Economy.SepararChave(chave)
		local defPet = Economy.Pet(nomePet)
		local multPet = if defPet
			then Economy.MultiplicadorPet(defPet) * Economy.MultiplicadorEstagio(estagioPet)
			else 1
		local cartaoPet = botao(
			lista,
			"Pet_" .. chave,
			(eq and "[EQUIPADO] " or "[EQUIPAR] ") .. chave .. " x" .. qtd .. " · x" .. string.format("%.1f", multPet),
			UDim2.new(0, 0, 0, y),
			function()
				evento:FireServer("Pet", { Acao = "Equipar", Nome = chave })
			end
		)
		-- A lista recorta o excedente: piso 16 preserva o nome do pet inteiro.
		ajustarTexto(cartaoPet, 16, 24)
		y += 34
		if qtd >= 3 and not string.find(chave, "|Etereo") then
			local proximo = string.find(chave, "|Dourado") and "Etereo" or "Dourado"
			botao(lista, "Fusao_" .. chave, "FUNDIR 3 -> " .. proximo, UDim2.new(0, 0, 0, y), function()
				evento:FireServer("Fusao", chave)
			end)
			y += 34
		end
	end
	lista.CanvasSize = UDim2.new(0, 0, 0, y)

	-- Estado vazio: sem pets, mostra uma dica centralizada em vez de área cinza.
	if total == 0 then
		if not vazio then
			local dica = Instance.new("TextLabel")
			dica.Name = "Vazio"
			dica.Size = UDim2.new(1, 0, 0, 64)
			dica.Position = UDim2.new(0, 0, 0, 8)
			dica.BackgroundTransparency = 1
			dica.Text = "Nenhum pet ainda — compre um ovo na Loja"
			-- Texto claro para ficar legível sobre o fundo escuro da lista.
			dica.TextColor3 = Color3.fromRGB(205, 216, 232)
			dica.TextSize = 15
			dica.Font = UiTheme.Corpo
			dica.TextWrapped = true
			dica.Parent = lista
		end
	elseif vazio then
		vazio:Destroy()
	end

	-- Missões e presentes: rótulos buscados por nome dentro do painel.
	local missoes = gui:FindFirstChild("JanelaMissoes") :: any
	for i, m in ipairs(d.Missoes) do
		local nome = if m.Tipo == 1
			then "Extraia 30 cristais"
			elseif m.Tipo == 2 then "Venda 1000 de Ouro"
			else "Choque 2 ovos"
		local meta = if m.Tipo == 1 then 30 elseif m.Tipo == 2 then 1000 else 2
		missoes["Missao" .. i].Text = nome .. " - " .. math.min(m.Progresso, meta) .. "/" .. meta
	end

	local presentes = gui:FindFirstChild("JanelaPresentes") :: any
	for i = 1, 6 do
		local ja = d.GiftsColetados[i] == true
		presentes["Presente" .. i].Text = ja and ("Presente " .. i .. " [COLETADO]")
			or ("Presente " .. i .. " (libera no tempo)")
	end
end

return Hud
