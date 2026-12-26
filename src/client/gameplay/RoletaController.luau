--!strict
-- Modal da Roleta da Sorte: tema escuro/roxo, 8 fatias, giro com desaceleracao e resultado do servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Sons = require(script.Parent.Parent.Sons)
local SfxPlayer = require(script.Parent.Parent.SfxPlayer)
local UiTheme = require(script.Parent.Parent.UiTheme)
local SaldoChip = require(script.Parent.Parent.ui.SaldoChip)
local IconsConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config"):WaitForChild("IconsConfig"))
local RoletaConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("config"):WaitForChild("RoletaConfig"))

type MetaFatia = {
	Chave: string,
	Curto: string,
	Emblema: string,
}

-- Metadados de exibição por fatia: ícone oficial quando existe e rótulo com acento.
local META: { [string]: MetaFatia } = {
	ouro_medio = { Chave = "FatiaOuro", Curto = "Ouro", Emblema = "O" },
	gemas_15 = { Chave = "FatiaGemas", Curto = "+15 Gemas", Emblema = "+15" },
	ouro_grande = { Chave = "FatiaOuro", Curto = "Ouro Grande", Emblema = "OG" },
	pocao_ouro = { Chave = "FatiaPocaoOuro", Curto = "Poção de Ouro", Emblema = "PO" },
	pocao_dano = { Chave = "FatiaPocaoDano", Curto = "Poção de Dano", Emblema = "PD" },
	pocao_xp = { Chave = "XP", Curto = "Poção de XP", Emblema = "XP" },
	pocao_sorte = { Chave = "FichaGiro", Curto = "Poção de Sorte", Emblema = "PS" },
	pet_lendario = { Chave = "FatiaPet", Curto = "Dragão Prismático", Emblema = "DP" },
}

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
local premioIcone: Frame? = nil
local premioTexto: TextLabel? = nil
local botoesCompra: { [number]: TextButton } = {}

local girando = false
local gratisEm = 0
local bonusSpins = 0

local ESCURO = Color3.fromRGB(14, 10, 28)
local ROXO_PAINEL = Color3.fromRGB(26, 17, 52)
local DOURADO = UiTheme.Dourado

local function metaDe(fatia: { Id: string, Nome: string }): MetaFatia
	return META[fatia.Id] or { Chave = "PremioFallback", Curto = fatia.Nome, Emblema = string.sub(fatia.Nome, 1, 2) }
end

local function texto(
	pai: Instance,
	nome: string,
	valor: string,
	tamanho: number,
	cor: Color3?,
	fonte: Enum.Font?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = nome
	label.BackgroundTransparency = 1
	label.Text = valor
	label.TextColor3 = cor or Color3.new(1, 1, 1)
	label.Font = fonte or Enum.Font.GothamBold
	label.TextSize = tamanho
	-- Um único contorno escuro; nunca UIStroke contextual duplicando o traço.
	label.TextStrokeColor3 = ESCURO
	label.TextStrokeTransparency = 0.35
	-- Global: o texto precisa ficar acima do ZIndex do pai para não sumir.
	label.ZIndex = if pai:IsA("GuiObject") then pai.ZIndex + 1 else 1
	label.Parent = pai
	return label
end

-- Botão UiTheme com Fundo acima do painel (ZIndex global): texto z, fundo z-1.
local function elevarBotao(botao: TextButton, z: number)
	botao.ZIndex = z
	local fundo = botao:FindFirstChild("Fundo")
	if fundo and fundo:IsA("GuiObject") then
		fundo.ZIndex = z - 1
	end
end

local function formatarTempo(segundos: number): string
	local s = math.max(0, math.floor(segundos))
	return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60)
end

local function fatiaAngulo(): number
	local total = math.max(1, #RoletaConfig.Fatias)
	return 360 / total
end

-- Preenche um emblema circular: asset oficial do IconsConfig ou sigla local limpa.
local function preencherEmblema(caixa: Frame, chave: string, emblema: string, tamanho: number)
	for _, filho in ipairs(caixa:GetChildren()) do
		if filho:IsA("ImageLabel") or filho:IsA("TextLabel") or filho:IsA("UIStroke") then
			filho:Destroy()
		end
	end
	-- Dragão na fatia roxa: medalhão mais claro, aro dourado e ícone ampliado.
	local destaquePet = chave == "FatiaPet"
	caixa.BackgroundColor3 = if destaquePet then Color3.fromRGB(86, 58, 168) else Color3.fromRGB(16, 12, 34)
	caixa.BackgroundTransparency = if destaquePet then 0 else 0.22
	local borda = Instance.new("UIStroke")
	borda.Name = "BordaEmblema"
	borda.Color = if destaquePet then Color3.fromRGB(255, 224, 130) else Color3.new(1, 1, 1)
	borda.Thickness = if destaquePet then 2.5 else 2
	borda.Transparency = if destaquePet then 0 else 0.35
	borda.Parent = caixa
	local url = IconsConfig.url(chave)
	if url ~= "" then
		local img = Instance.new("ImageLabel")
		img.Name = "Icone"
		img.BackgroundTransparency = 1
		img.Image = url
		img.ScaleType = Enum.ScaleType.Fit
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = if destaquePet then UDim2.fromScale(0.9, 0.9) else UDim2.fromScale(0.78, 0.78)
		if destaquePet then
			img.ImageColor3 = Color3.fromRGB(255, 248, 255)
		end
		img.ZIndex = caixa.ZIndex + 1
		img.Parent = caixa
	else
		local lbl = Instance.new("TextLabel")
		lbl.Name = "Sigla"
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.Text = emblema
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextScaled = true
		lbl.TextColor3 = Color3.new(1, 1, 1)
		local lim = Instance.new("UITextSizeConstraint")
		lim.MinTextSize = 12
		lim.MaxTextSize = math.max(12, math.floor(tamanho * 0.42))
		lim.Parent = lbl
		lbl.ZIndex = caixa.ZIndex + 1
		lbl.Parent = caixa
	end
end

local function criarEmblema(pai: Instance, chave: string, emblema: string, tamanho: number): Frame
	local caixa = Instance.new("Frame")
	caixa.Name = "Emblema"
	caixa.Size = UDim2.fromOffset(tamanho, tamanho)
	caixa.BorderSizePixel = 0
	caixa.ZIndex = 9
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(1, 0)
	canto.Parent = caixa
	caixa.Parent = pai
	preencherEmblema(caixa, chave, emblema, tamanho)
	return caixa
end

local function atualizarBotoes()
	if not botaoGratis then
		return
	end
	local livre = os.time() >= gratisEm or bonusSpins > 0
	if bonusSpins > 0 then
		botaoGratis.Text = "GIRAR GRÁTIS (" .. bonusSpins .. ")"
	elseif livre then
		botaoGratis.Text = "GIRAR GRÁTIS"
	else
		botaoGratis.Text = "Aguarde " .. formatarTempo(gratisEm - os.time())
	end
	local podeGirar = livre and not girando
	UiTheme.estadoBotao(botaoGratis, if podeGirar then "normal" else "disabled", UiTheme.sucesso)
	-- Pulso só enquanto o giro grátis é realmente acionável.
	UiTheme.pulsar(botaoGratis, podeGirar, 1.04)
	if botaoRobux then
		botaoRobux.Text = string.format(
			"Robux: %d/%d/%d · em breve",
			RoletaConfig.Precos[1].Robux,
			RoletaConfig.Precos[2].Robux,
			RoletaConfig.Precos[3].Robux
		)
		UiTheme.estadoBotao(botaoRobux, if girando then "disabled" else "normal", Color3.fromRGB(92, 86, 140))
	end
	for _, preco in ipairs(RoletaConfig.Precos) do
		local bt = botoesCompra[preco.Giros]
		if bt then
			bt.Text = string.format("%dx · %d Gemas", preco.Giros, preco.Gemas)
			UiTheme.estadoBotao(bt, if girando then "disabled" else "normal", UiTheme.acao)
		end
	end
end

-- Roda de 8 fatias: blocos radiais coloridos, divisores dourados, aro e emblemas.
local function montarDisco(area: Frame): Frame
	local d = Instance.new("Frame")
	d.Name = "Disco"
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.fromScale(0.5, 0.5)
	d.Size = UDim2.fromOffset(400, 400)
	d.BackgroundColor3 = DOURADO
	d.BorderSizePixel = 0
	d.ZIndex = 6
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(1, 0)
	canto.Parent = d
	local borda = Instance.new("UIStroke")
	borda.Color = ESCURO
	borda.Thickness = 5
	borda.Parent = d
	d.Parent = area

	local fatias = RoletaConfig.Fatias
	local ang = fatiaAngulo()
	for i, fatia in ipairs(fatias) do
		local base = (i - 1) * ang
		-- 7 blocos radiais do mesmo tom fecham a cunha sem buracos.
		for k = 0, 6 do
			local angulo = math.rad(base + k * (ang / 6))
			local bloco = Instance.new("Frame")
			bloco.Name = "Fatia" .. i .. "_" .. k
			bloco.AnchorPoint = Vector2.new(0.5, 0.5)
			bloco.Size = UDim2.fromOffset(62, 116)
			bloco.Position = UDim2.new(0.5, math.cos(angulo) * 122, 0.5, math.sin(angulo) * 122)
			bloco.Rotation = math.deg(angulo) + 90
			bloco.BackgroundColor3 = fatia.Cor
			bloco.BorderSizePixel = 0
			bloco.ZIndex = 7
			bloco.Parent = d
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 4)
			c.Parent = bloco
		end
		-- Emblema circular: gira junto com a fatia, mas o círculo disfarça a rotação.
		local meta = metaDe(fatia)
		local angCentro = math.rad(base)
		local emblema = criarEmblema(d, meta.Chave, meta.Emblema, 44)
		emblema.AnchorPoint = Vector2.new(0.5, 0.5)
		emblema.Position = UDim2.new(0.5, math.cos(angCentro) * 120, 0.5, math.sin(angCentro) * 120)
	end
	-- Divisores nas fronteiras das fatias: leitura imediata do setor vencedor.
	for i = 1, #fatias do
		local fronteira = math.rad((i - 1) * ang - ang / 2)
		local linha = Instance.new("Frame")
		linha.Name = "Divisor" .. i
		linha.AnchorPoint = Vector2.new(0.5, 0.5)
		linha.Size = UDim2.fromOffset(4, 118)
		linha.Position = UDim2.new(0.5, math.cos(fronteira) * 122, 0.5, math.sin(fronteira) * 122)
		linha.Rotation = math.deg(fronteira) + 90
		linha.BackgroundColor3 = Color3.fromRGB(255, 214, 110)
		linha.BorderSizePixel = 0
		linha.ZIndex = 8
		linha.Parent = d
		local cLinha = Instance.new("UICorner")
		cLinha.CornerRadius = UDim.new(1, 0)
		cLinha.Parent = linha
	end
	return d
end

local function montarLegenda(pai: Frame)
	local legenda = Instance.new("Frame")
	legenda.Name = "Legenda"
	legenda.BackgroundTransparency = 1
	legenda.Position = UDim2.new(0, 12, 0, 318)
	legenda.Size = UDim2.new(1, -24, 0, 176)
	legenda.ZIndex = 6
	legenda.Parent = pai
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = legenda
	for i, fatia in ipairs(RoletaConfig.Fatias) do
		local meta = metaDe(fatia)
		local linha = Instance.new("Frame")
		linha.Name = "Item" .. i
		linha.LayoutOrder = i
		linha.Size = UDim2.new(1, 0, 0, 20)
		linha.BackgroundTransparency = 1
		linha.ZIndex = 7
		linha.Parent = legenda
		local ponto = Instance.new("Frame")
		ponto.Name = "Cor"
		ponto.AnchorPoint = Vector2.new(0, 0.5)
		ponto.Position = UDim2.new(0, 0, 0.5, 0)
		ponto.Size = UDim2.fromOffset(12, 12)
		ponto.BackgroundColor3 = fatia.Cor
		ponto.BorderSizePixel = 0
		ponto.ZIndex = 8
		ponto.Parent = linha
		local cantoPonto = Instance.new("UICorner")
		cantoPonto.CornerRadius = UDim.new(1, 0)
		cantoPonto.Parent = ponto
		local emblema = criarEmblema(linha, meta.Chave, meta.Emblema, 18)
		emblema.AnchorPoint = Vector2.new(0, 0.5)
		emblema.Position = UDim2.new(0, 20, 0.5, 0)
		emblema.ZIndex = 9
		local lbl = texto(linha, "Nome", meta.Curto, 13, Color3.new(1, 1, 1))
		lbl.AnchorPoint = Vector2.new(0, 0.5)
		lbl.Position = UDim2.new(0, 46, 0.5, 0)
		lbl.Size = UDim2.new(1, -46, 1, 0)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.ZIndex = 8
	end
end

local function mostrarPremio(indice: number, textoPremio: string)
	local fatia = RoletaConfig.Fatias[indice]
	if not premioCard or not premioIcone or not premioTexto then
		return
	end
	premioCard.Visible = true
	premioCard.BackgroundColor3 = Color3.fromRGB(24, 16, 50)
	local borda = premioCard:FindFirstChildOfClass("UIStroke")
	if borda then
		borda.Color = (fatia and fatia.Cor) or DOURADO
	end
	if fatia then
		local meta = metaDe(fatia)
		preencherEmblema(premioIcone, meta.Chave, meta.Emblema, 44)
	end
	premioTexto.Text = textoPremio ~= "" and textoPremio or ((fatia and metaDe(fatia).Curto) or "Prêmio")
end

local function girar(indice: number, textoPremio: string)
	if girando or not disco then
		return
	end
	girando = true
	atualizarBotoes()
	if status then
		status.Text = "Girando..."
		status.TextColor3 = DOURADO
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
	-- Ticks leves com task.wait (sem RenderStepped), acelerando até o prêmio.
	task.spawn(function()
		local intervalo = 0.16
		while girando do
			task.wait(intervalo)
			if not girando then
				break
			end
			SfxPlayer.tocar("roulette_tick")
			intervalo = math.max(0.06, intervalo * 0.93)
		end
	end)
	tween.Completed:Wait()
	girando = false
	atualizarBotoes()
	mostrarPremio(indice, textoPremio)
	if not SfxPlayer.tocar("roulette_win") then
		Sons.tocar("OvoLendario")
	end
	if status then
		status.Text = "Prêmio recebido!"
		status.TextColor3 = UiTheme.Verde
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
	-- Global: o Fundo dos botões (ZIndex 1) fica atrás do texto do TextButton (ZIndex 2).
	tela.ZIndexBehavior = Enum.ZIndexBehavior.Global
	-- B8: safe area real (mobile notch/ilha); IgnoreGuiInset false + CoreUISafeInsets.
	tela.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	tela.IgnoreGuiInset = false
	tela.Parent = playerGui
	gui = tela

	local fundo = Instance.new("Frame")
	fundo.Name = "Fundo"
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = Color3.fromRGB(8, 6, 18)
	fundo.BackgroundTransparency = 0.3
	fundo.BorderSizePixel = 0
	fundo.ZIndex = 1
	fundo.Parent = tela

	local sombra = Instance.new("Frame")
	sombra.Name = "Sombra"
	sombra.AnchorPoint = Vector2.new(0.5, 0.5)
	sombra.Position = UDim2.new(0.5, 10, 0.5, 12)
	sombra.Size = UDim2.fromOffset(776, 646)
	sombra.BackgroundColor3 = Color3.fromRGB(4, 2, 10)
	sombra.BackgroundTransparency = 0.4
	sombra.BorderSizePixel = 0
	sombra.ZIndex = 2
	sombra.Parent = tela
	local cantoSombra = Instance.new("UICorner")
	cantoSombra.CornerRadius = UDim.new(0, 30)
	cantoSombra.Parent = sombra

	local moldura = Instance.new("Frame")
	moldura.Name = "Moldura"
	moldura.AnchorPoint = Vector2.new(0.5, 0.5)
	moldura.Position = UDim2.new(0.5, 0, 0.5, 0)
	moldura.Size = UDim2.fromOffset(776, 646)
	moldura.BackgroundColor3 = Color3.fromRGB(18, 11, 40)
	moldura.BorderSizePixel = 0
	moldura.ZIndex = 3
	moldura.Parent = tela
	local cantoMoldura = Instance.new("UICorner")
	cantoMoldura.CornerRadius = UDim.new(0, 30)
	cantoMoldura.Parent = moldura
	local bordaMoldura = Instance.new("UIStroke")
	bordaMoldura.Color = DOURADO
	bordaMoldura.Thickness = 4
	bordaMoldura.Parent = moldura

	local janela = Instance.new("Frame")
	janela.Name = "Janela"
	janela.AnchorPoint = Vector2.new(0.5, 0.5)
	janela.Position = UDim2.new(0.5, 0, 0.5, 0)
	janela.Size = UDim2.fromOffset(760, 630)
	janela.BackgroundColor3 = Color3.fromRGB(54, 32, 112)
	janela.BorderSizePixel = 0
	janela.ZIndex = 4
	janela.Parent = tela
	-- B8: modal dentro da área segura em mobile pequeno (667x375 / 844x390).
	local limiteJanela = Instance.new("UISizeConstraint")
	limiteJanela.MaxSize = Vector2.new(800, 700)
	limiteJanela.MinSize = Vector2.new(260, 240)
	limiteJanela.Parent = janela
	local escalaJanela = Instance.new("UIScale")
	escalaJanela.Scale = 1
	escalaJanela.Parent = janela
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 24)
	canto.Parent = janela
	UiTheme.glossy(janela, Color3.fromRGB(62, 36, 130))

	-- Faixa do cabeçalho em azul com coroa: título em caixa alta e centrado.
	local cabecalho = Instance.new("Frame")
	cabecalho.Name = "Cabecalho"
	cabecalho.AnchorPoint = Vector2.new(0, 0)
	cabecalho.Position = UDim2.new(0, 204, 0, 10)
	cabecalho.Size = UDim2.fromOffset(400, 54)
	cabecalho.BackgroundColor3 = Color3.fromRGB(54, 118, 220)
	cabecalho.BorderSizePixel = 0
	cabecalho.ZIndex = 6
	cabecalho.Parent = janela
	local cantoCab = Instance.new("UICorner")
	cantoCab.CornerRadius = UDim.new(0, 14)
	cantoCab.Parent = cabecalho
	UiTheme.glossy(cabecalho, Color3.fromRGB(54, 118, 220))
	local bordaCab = cabecalho:FindFirstChildOfClass("UIStroke")
	if bordaCab then
		bordaCab.Color = DOURADO
		bordaCab.Thickness = 3
		bordaCab.Transparency = 0.05
	end
	local coroa = Instance.new("ImageLabel")
	coroa.Name = "Coroa"
	coroa.BackgroundTransparency = 1
	coroa.Image = IconsConfig.url("CoroaVIP")
	coroa.ScaleType = Enum.ScaleType.Fit
	coroa.AnchorPoint = Vector2.new(0, 0.5)
	coroa.Position = UDim2.new(0, 14, 0.5, 0)
	coroa.Size = UDim2.fromOffset(36, 36)
	coroa.ZIndex = 8
	coroa.Parent = cabecalho
	local titulo = texto(cabecalho, "Titulo", "ROLETA DA SORTE", 28, Color3.new(1, 1, 1), UiTheme.Titulo)
	titulo.AnchorPoint = Vector2.new(0.5, 0.5)
	titulo.Position = UDim2.new(0.5, 8, 0.5, 0)
	titulo.Size = UDim2.new(1, -72, 1, 0)
	titulo.TextScaled = true
	titulo.ZIndex = 8
	local limiteTitulo = Instance.new("UITextSizeConstraint")
	limiteTitulo.MinTextSize = 18
	limiteTitulo.MaxTextSize = 30
	limiteTitulo.Parent = titulo

	local fechar = UiTheme.botao({
		pai = janela,
		nome = "Fechar",
		texto = "X",
		posicao = UDim2.new(1, -58, 0, 12),
		tamanho = UDim2.fromOffset(44, 44),
		cor = UiTheme.Vermelho,
		clique = function()
			fecharRoleta(true)
		end,
		raio = 12,
		fonte = UiTheme.Titulo,
		tamanhoTexto = 24,
	})
	elevarBotao(fechar, 9)
	-- Chip de saldo à esquerda do cabeçalho (camada acima do painel, sem cobrir o X).
	-- AnchorPoint (0,0): o chip cresce para a direita, dentro da borda esquerda do painel.
	local chipRoleta = SaldoChip.garantir(janela, UDim2.new(0, 12, 0, 14), 10, 184)
	chipRoleta.AnchorPoint = Vector2.new(0, 0)

	-- Roda à esquerda (420x420) e painel de ações/premiações à direita.
	local areaDisco = Instance.new("Frame")
	areaDisco.Name = "AreaDisco"
	areaDisco.Position = UDim2.new(0, 8, 0, 92)
	areaDisco.Size = UDim2.fromOffset(420, 420)
	areaDisco.BackgroundTransparency = 1
	areaDisco.ZIndex = 5
	areaDisco.Parent = janela
	disco = montarDisco(areaDisco)

	-- Centro fixo: não gira com a roda, então "SORTE" permanece sempre legível.
	local centro = Instance.new("Frame")
	centro.Name = "Centro"
	centro.AnchorPoint = Vector2.new(0.5, 0.5)
	centro.Position = UDim2.fromScale(0.5, 0.5)
	centro.Size = UDim2.fromOffset(130, 130)
	centro.BackgroundColor3 = DOURADO
	centro.BorderSizePixel = 0
	centro.ZIndex = 15
	centro.Parent = areaDisco
	local cantoCentro = Instance.new("UICorner")
	cantoCentro.CornerRadius = UDim.new(1, 0)
	cantoCentro.Parent = centro
	UiTheme.glossy(centro, DOURADO)
	local bordaCentro = centro:FindFirstChildOfClass("UIStroke")
	if bordaCentro then
		bordaCentro.Color = ESCURO
		bordaCentro.Thickness = 4
	end
	local centroInterno = Instance.new("Frame")
	centroInterno.Name = "CentroInterno"
	centroInterno.AnchorPoint = Vector2.new(0.5, 0.5)
	centroInterno.Position = UDim2.fromScale(0.5, 0.5)
	centroInterno.Size = UDim2.fromOffset(104, 104)
	centroInterno.BackgroundColor3 = Color3.fromRGB(34, 20, 72)
	centroInterno.BorderSizePixel = 0
	centroInterno.ZIndex = 16
	centroInterno.Parent = centro
	local cantoInterno = Instance.new("UICorner")
	cantoInterno.CornerRadius = UDim.new(1, 0)
	cantoInterno.Parent = centroInterno
	local bordaInterno = Instance.new("UIStroke")
	bordaInterno.Color = DOURADO
	bordaInterno.Thickness = 2
	bordaInterno.Parent = centroInterno
	local marca = texto(centroInterno, "Marca", "SORTE", 22, Color3.new(1, 1, 1), UiTheme.Titulo)
	marca.Size = UDim2.fromScale(1, 1)
	marca.TextXAlignment = Enum.TextXAlignment.Center
	marca.ZIndex = 17

	-- Ponteiro em losango no topo-centro (12h): a ponta inferior invade o aro e marca a fatia.
	local ponteiro = Instance.new("Frame")
	ponteiro.Name = "Ponteiro"
	ponteiro.AnchorPoint = Vector2.new(0.5, 0.5)
	ponteiro.Position = UDim2.new(0.5, 0, 0, 10)
	ponteiro.Size = UDim2.fromOffset(36, 36)
	ponteiro.Rotation = 45
	ponteiro.BackgroundColor3 = DOURADO
	ponteiro.BorderSizePixel = 0
	ponteiro.ZIndex = 30
	ponteiro.Parent = areaDisco
	local cantoPonteiro = Instance.new("UICorner")
	cantoPonteiro.CornerRadius = UDim.new(0, 6)
	cantoPonteiro.Parent = ponteiro
	local bordaPonteiro = Instance.new("UIStroke")
	bordaPonteiro.Color = ESCURO
	bordaPonteiro.Thickness = 3
	bordaPonteiro.Parent = ponteiro
	local mioloPonteiro = Instance.new("Frame")
	mioloPonteiro.Name = "Miolo"
	mioloPonteiro.AnchorPoint = Vector2.new(0.5, 0.5)
	mioloPonteiro.Position = UDim2.fromScale(0.5, 0.5)
	mioloPonteiro.Size = UDim2.fromOffset(14, 14)
	mioloPonteiro.BackgroundColor3 = UiTheme.Vermelho
	mioloPonteiro.BorderSizePixel = 0
	mioloPonteiro.ZIndex = 31
	mioloPonteiro.Parent = ponteiro
	local cantoMiolo = Instance.new("UICorner")
	cantoMiolo.CornerRadius = UDim.new(1, 0)
	cantoMiolo.Parent = mioloPonteiro

	local painel = Instance.new("Frame")
	painel.Name = "Painel"
	painel.Position = UDim2.new(0, 446, 0, 90)
	painel.Size = UDim2.fromOffset(292, 512)
	painel.BackgroundColor3 = ROXO_PAINEL
	painel.BackgroundTransparency = 0.06
	painel.BorderSizePixel = 0
	painel.ZIndex = 5
	painel.Parent = janela
	local cantoPainel = Instance.new("UICorner")
	cantoPainel.CornerRadius = UDim.new(0, 16)
	cantoPainel.Parent = painel
	local bordaPainel = Instance.new("UIStroke")
	bordaPainel.Color = Color3.fromRGB(96, 68, 178)
	bordaPainel.Thickness = 2
	bordaPainel.Transparency = 0.2
	bordaPainel.Parent = painel

	local lblStatus = texto(painel, "Status", "Pronto para girar", 14, UiTheme.TextoSuave)
	lblStatus.Position = UDim2.new(0, 12, 0, 10)
	lblStatus.Size = UDim2.new(1, -24, 0, 34)
	lblStatus.TextWrapped = true
	lblStatus.TextXAlignment = Enum.TextXAlignment.Left
	lblStatus.TextYAlignment = Enum.TextYAlignment.Center
	lblStatus.ZIndex = 6
	status = lblStatus

	local gratis = UiTheme.botao({
		pai = painel,
		nome = "Gratis",
		texto = "GIRAR GRÁTIS",
		posicao = UDim2.fromOffset(12, 50),
		tamanho = UDim2.new(1, -24, 0, 46),
		cor = UiTheme.sucesso,
		clique = function()
			if not girando then
				enviar("Gratis", 1)
			end
		end,
		raio = 12,
		tamanhoTexto = 20,
	})
	elevarBotao(gratis, 7)
	botaoGratis = gratis

	local y = 104
	for _, preco in ipairs(RoletaConfig.Precos) do
		local bt = UiTheme.botao({
			pai = painel,
			nome = "Comprar" .. preco.Giros,
			texto = string.format("%dx · %d Gemas", preco.Giros, preco.Gemas),
			posicao = UDim2.fromOffset(12, y),
			tamanho = UDim2.new(1, -24, 0, 42),
			cor = UiTheme.acao,
			clique = function()
				if not girando then
					enviar("Gemas", preco.Giros)
				end
			end,
			raio = 10,
			minTexto = 12,
			tamanhoTexto = 15,
		})
		elevarBotao(bt, 7)
		botoesCompra[preco.Giros] = bt
		y += 48
	end

	local brRobux = UiTheme.botao({
		pai = painel,
		nome = "Robux",
		texto = "Robux: em breve",
		posicao = UDim2.fromOffset(12, 250),
		tamanho = UDim2.new(1, -24, 0, 36),
		cor = Color3.fromRGB(92, 86, 140),
		clique = function()
			if not girando then
				enviar("Robux", 1)
			end
		end,
		raio = 10,
		minTexto = 12,
		tamanhoTexto = 13,
	})
	elevarBotao(brRobux, 7)
	botaoRobux = brRobux

	local tituloPremios = texto(painel, "TituloPremios", "PRÊMIOS DA RODA", 12, DOURADO)
	tituloPremios.Position = UDim2.new(0, 12, 0, 296)
	tituloPremios.Size = UDim2.new(1, -24, 0, 18)
	tituloPremios.ZIndex = 6
	montarLegenda(painel)

	-- Card de prêmio logo abaixo da roda.
	local pPremio = Instance.new("Frame")
	pPremio.Name = "Premio"
	pPremio.Position = UDim2.new(0, 14, 0, 526)
	pPremio.Size = UDim2.fromOffset(412, 54)
	pPremio.BackgroundColor3 = Color3.fromRGB(24, 16, 50)
	pPremio.BorderSizePixel = 0
	pPremio.Visible = false
	pPremio.ZIndex = 25
	pPremio.Parent = janela
	premioCard = pPremio
	local cantoPremio = Instance.new("UICorner")
	cantoPremio.CornerRadius = UDim.new(0, 14)
	cantoPremio.Parent = pPremio
	local bordaPremio = Instance.new("UIStroke")
	bordaPremio.Color = DOURADO
	bordaPremio.Thickness = 2
	bordaPremio.Parent = pPremio

	local caixaIcone = Instance.new("Frame")
	caixaIcone.Name = "Icone"
	caixaIcone.AnchorPoint = Vector2.new(0, 0.5)
	caixaIcone.Position = UDim2.new(0, 10, 0.5, 0)
	caixaIcone.Size = UDim2.fromOffset(44, 44)
	caixaIcone.BorderSizePixel = 0
	caixaIcone.ZIndex = 26
	local cantoIcone = Instance.new("UICorner")
	cantoIcone.CornerRadius = UDim.new(1, 0)
	cantoIcone.Parent = caixaIcone
	caixaIcone.Parent = pPremio
	premioIcone = caixaIcone

	local textoPremio = texto(pPremio, "Texto", "", 20, Color3.new(1, 1, 1))
	textoPremio.Position = UDim2.new(0, 64, 0, 0)
	textoPremio.Size = UDim2.new(1, -76, 1, 0)
	textoPremio.TextXAlignment = Enum.TextXAlignment.Left
	textoPremio.TextTruncate = Enum.TextTruncate.AtEnd
	textoPremio.ZIndex = 26
	premioTexto = textoPremio

	local dica = texto(janela, "Dica", "O servidor sorteia, valida e entrega o prêmio.", 12, UiTheme.TextoSuave)
	dica.AnchorPoint = Vector2.new(0.5, 0)
	dica.Position = UDim2.new(0.5, 0, 0, 592)
	dica.Size = UDim2.new(1, -40, 0, 22)
	dica.TextXAlignment = Enum.TextXAlignment.Center
	dica.TextStrokeTransparency = 0.6
	dica.ZIndex = 6

	atualizarBotoes()

	-- B8: escala tudo (moldura, sombra e conteúdo) na área segura real do ScreenGui.
	local function aplicarEscalaRoleta()
		local tamanho: Vector2? = nil
		if gui then
			local tamanhoGui = (gui :: ScreenGui).AbsoluteSize
			if tamanhoGui.X > 0 and tamanhoGui.Y > 0 then
				tamanho = tamanhoGui
			end
		end
		if not tamanho then
			local cam = workspace.CurrentCamera
			if not cam then
				return
			end
			tamanho = cam.ViewportSize
		end
		local area: Vector2 = tamanho or Vector2.new(1366, 768)
		-- Reserva a faixa inferior da hotbar nativa: o modal nunca cobre os slots.
		local reservaInferior = 56
		local escala = math.clamp(math.min((area.X - 24) / 776, (area.Y - 24 - reservaInferior) / 646), 0.5, 1)
		-- Sobe o conjunto metade da reserva para manter as margens simétricas.
		local deslocamentoY = -reservaInferior / 2
		moldura.Position = UDim2.new(0.5, 0, 0.5, deslocamentoY)
		sombra.Position = UDim2.new(0.5, 10, 0.5, 12 + deslocamentoY)
		janela.Position = UDim2.new(0.5, 0, 0.5, deslocamentoY)
		moldura.Size = UDim2.fromOffset(776 * escala, 646 * escala)
		sombra.Size = UDim2.fromOffset(776 * escala, 646 * escala)
		local sc = janela:FindFirstChildOfClass("UIScale")
		if sc then
			sc.Scale = escala
		end
		-- X maior quando o modal encolhe: alvo de toque físico de 40 px no mobile.
		-- O tamanho é dividido pela escala para compensar o UIScale da janela.
		if escala < 0.8 then
			local tam = math.ceil(40 / escala)
			local margem = math.ceil(10 / escala)
			local topo = math.ceil(8 / escala)
			fechar.Size = UDim2.fromOffset(tam, tam)
			fechar.Position = UDim2.new(1, -(tam + margem), 0, topo)
			fechar.TextSize = math.floor(22 / escala)
		else
			fechar.Size = UDim2.fromOffset(44, 44)
			fechar.Position = UDim2.new(1, -58, 0, 12)
			fechar.TextSize = 24
		end
	end
	aplicarEscalaRoleta()
	if gui then
		(gui :: ScreenGui):GetPropertyChangedSignal("AbsoluteSize"):Connect(aplicarEscalaRoleta)
	end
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
	atualizarBotoes()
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
	SaldoChip.atualizarTodos(d)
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
		status.TextColor3 = UiTheme.Vermelho
	end
	if not SfxPlayer.tocar("ui_error") then
		Sons.tocar("Erro")
	end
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
			status.TextColor3 = UiTheme.Verde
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
