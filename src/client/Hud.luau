--!strict
-- Interface do Aether Forge: HUD, janelas, fusão, runas e progressão.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local UiTheme = require(script.Parent.UiTheme)
local UiIcons = require(script.Parent.UiIcons)
local Sons = require(script.Parent.Sons)
local Preferencias = require(script.Parent.Preferencias)
local AlertPopupController = require(script.Parent.ui.AlertPopupController)
local MonetizationConfig = require(ReplicatedStorage.Shared.MonetizationConfig)
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Economy = require(ReplicatedStorage.Shared.Economy)
local BoostConfig = require(ReplicatedStorage.Shared.config.BoostConfig)
local RoletaConfig = require(ReplicatedStorage.Shared.config.RoletaConfig)
local AdminConfig = require(ReplicatedStorage.Shared.config.AdminConfig)
-- Estado do admin chega pelo AetherNotify; o controller só lê e aplica no cliente.
local AdminController = require(script.Parent.gameplay.AdminController)
local RoletaController = require(script.Parent.gameplay.RoletaController)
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
	return string.format("🔒 Vender %d R$", precoMestreForja())
end

-- Feedback curto: troca o texto por "Vendendo..." e restaura em 0,6 s.
local function piscarVenda()
	local botoes = gui and gui:FindFirstChild("Botoes")
	local b = botoes and botoes:FindFirstChild("BtVenderAgora")
	if not (b and b:IsA("TextButton")) then
		return
	end
	b.Text = "Vendendo..."
	b.TextColor3 = UiTheme.Dourado
	task.delay(0.6, function()
		if b.Parent then
			b.Text = rotuloVenda()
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
	local fechar = Instance.new("TextButton")
	fechar.Name = "Fechar"
	fechar.Size = UDim2.new(0, 26, 0, 26)
	fechar.Position = UDim2.new(1, -32, 0, 6)
	fechar.Text = "X"
	fechar.Font = Enum.Font.GothamBold
	fechar.BackgroundColor3 = Color3.fromRGB(196, 62, 74)
	fechar.TextColor3 = Color3.new(1, 1, 1)
	fechar.BorderSizePixel = 0
	fechar.ZIndex = 12
	fechar.Parent = f
	-- 22 px de teto num selo de 26 px: o X continua centralizado.
	ajustarTexto(fechar, 16, 22)
	local cantoFechar = Instance.new("UICorner")
	cantoFechar.CornerRadius = UDim.new(0, 8)
	cantoFechar.Parent = fechar
	fechar.MouseButton1Click:Connect(function()
		-- Fecha pelo estado central: o escurecimento sai de cena junto.
		Hud.alternar("")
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

-- Padrão global de texto: branco puro + contorno preto em TODA a interface.
-- Uma única passagem cobre HUD, modais e o que for criado depois (lista de pets).
local function aplicarContornos(raiz: Instance)
	local function em(inst: Instance)
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			local alvo: any = inst
			alvo.TextColor3 = Color3.fromRGB(255, 255, 255)
			alvo.TextStrokeColor3 = Color3.fromRGB(15, 15, 20)
			alvo.TextStrokeTransparency = 0.35
			if inst:IsA("TextBox") then
				inst.PlaceholderColor3 = Color3.fromRGB(214, 218, 228)
			end
			local espessura = math.clamp(alvo.TextSize * 0.08, 1.5, 2.5)
			local achado = alvo:FindFirstChildOfClass("UIStroke")
			local borda: UIStroke
			if achado and achado:IsA("UIStroke") then
				borda = achado
			else
				borda = Instance.new("UIStroke")
				borda.Parent = alvo
			end
			borda.Color = Color3.fromRGB(15, 15, 20)
			borda.Thickness = espessura
			borda.Transparency = 0
			borda.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			-- Som de clique: liga uma vez por botão, inclusive nos criados depois.
			if inst:IsA("GuiButton") and inst:GetAttribute("SomClique") ~= true then
				inst:SetAttribute("SomClique", true)
				inst.MouseButton1Click:Connect(function()
					Sons.tocar("Clique")
				end)
			end
		end
	end
	for _, d in ipairs(raiz:GetDescendants()) do
		em(d)
	end
	-- Textos criados depois (lista de pets, avisos) também recebem contorno.
	raiz.DescendantAdded:Connect(em)
end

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
	Raro = Color3.fromRGB(90, 160, 255),
	Epico = Color3.fromRGB(190, 120, 255),
	Lendario = Color3.fromRGB(255, 205, 90),
	Mitico = Color3.fromRGB(255, 120, 200),
	Cosmico = Color3.fromRGB(255, 245, 210),
}

-- Nomes exibidos com acento: as chaves do Economy continuam sem acento.
local NOME_RARIDADE: { [string]: string } = {
	Comum = "Comum",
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
local function enquadrarEsfera(quadro: ViewportFrame, alvo: Instance)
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

-- Prepara o clone do pet: remove enfeites que não renderizam no quadro e troca
-- Neon por plástico liso (Neon vira clarão branco dentro do ViewportFrame).
local function prepararModeloPet(modelo: Model)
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
local function montarRetratoPet(quadro: ViewportFrame, cor: Color3)
	local modelo = Instance.new("Model")
	modelo.Name = "Pet"
	local corpo = Instance.new("Part")
	corpo.Name = "Corpo"
	corpo.Shape = Enum.PartType.Ball
	corpo.Size = Vector3.new(2, 2, 2)
	-- Escurece 15%: a cor pura estoura contra o fundo escuro do quadro.
	corpo.Color = Color3.new(cor.R * 0.85, cor.G * 0.85, cor.B * 0.85)
	corpo.Material = Enum.Material.SmoothPlastic
	corpo.Anchored = true
	corpo.CanCollide = false
	corpo.CanTouch = false
	corpo.CanQuery = false
	corpo.Position = Vector3.new(0, 0, 0)
	corpo.Parent = modelo
	-- Olhos na face -Z: é a frente que a câmera do quadro enxerga.
	for _, x in ipairs({ -0.55, 0.55 }) do
		local olho = Instance.new("Part")
		olho.Name = "Olho"
		olho.Shape = Enum.PartType.Ball
		olho.Size = Vector3.new(0.35, 0.35, 0.35)
		olho.Color = Color3.new(1, 1, 1)
		-- Neon branco: é o brilho do rosto no retrato.
		olho.Material = Enum.Material.Neon
		olho.Anchored = true
		olho.CanCollide = false
		olho.CanTouch = false
		olho.CanQuery = false
		olho.Position = Vector3.new(x, 0.3, -0.95)
		olho.Parent = modelo
	end
	-- Sem piso: em 54 px ele lia como retângulo preto cortando o pet.
	prepararModeloPet(modelo)
	modelo.Parent = quadro
	enquadrarEsfera(quadro, corpo)
end

-- Monta o card de um pet (estrutura fixa; os textos mudam em atualizarCartaoPet).
local function criarCartaoPet(pai: Instance, chave: string): Frame
	local cartao = Instance.new("Frame")
	cartao.Name = "Pet_" .. chave
	cartao.Size = UDim2.new(0, 196, 0, 118)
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

	-- Retrato 3D: nunca fica vazio, o pet nasce junto com o card.
	local quadro = Instance.new("ViewportFrame")
	quadro.Name = "Icone"
	-- 72 px: libera 20 px de texto sem encolher o pet a ponto de sumir.
	quadro.Size = UDim2.new(0, 72, 0, 72)
	quadro.Position = UDim2.new(0, 8, 0, 8)
	quadro.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
	quadro.BackgroundTransparency = 0
	quadro.BorderSizePixel = 0
	quadro.ZIndex = 3
	-- Sem piso: o contraste vem da luz de estúdio, não de uma caixa preta.
	quadro.Ambient = Color3.fromRGB(90, 95, 110)
	quadro.LightColor = Color3.fromRGB(255, 245, 230)
	quadro.LightDirection = Vector3.new(-0.4, -1, 0.6)
	quadro.Parent = cartao
	local cantoIcone = Instance.new("UICorner")
	cantoIcone.CornerRadius = UDim.new(0, 8)
	cantoIcone.Parent = quadro
	-- Câmera própria por quadro (AGENTS.md §6): sem ela o retrato fica vazio.
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = quadro
	quadro.CurrentCamera = camera
	montarRetratoPet(quadro, corDaRaridade("Comum"))

	-- Nome: 78 px de largura em duas linhas ("Golem de Rocha" sem reticências).
	local nomePet = Instance.new("TextLabel")
	nomePet.Name = "Nome"
	-- Retrato de 72 px + 8 de respiro: o texto começa em x = 80.
	nomePet.Size = UDim2.new(1, -118, 0, 30)
	nomePet.Position = UDim2.new(0, 80, 0, 8)
	nomePet.BackgroundTransparency = 1
	nomePet.Text = ""
	nomePet.TextColor3 = UiTheme.Texto
	-- Tamanho fixo: TextScaled comprime o nome até cortar letras.
	nomePet.TextSize = 12
	nomePet.Font = UiTheme.Corpo
	nomePet.TextXAlignment = Enum.TextXAlignment.Left
	nomePet.TextYAlignment = Enum.TextYAlignment.Top
	nomePet.TextWrapped = true
	nomePet.TextTruncate = Enum.TextTruncate.None
	nomePet.ZIndex = 4
	nomePet.Parent = cartao

	local selo = Instance.new("TextLabel")
	selo.Name = "Raridade"
	selo.Size = UDim2.new(0, 86, 0, 16)
	selo.Position = UDim2.new(0, 80, 0, 40)
	selo.BackgroundTransparency = 1
	selo.Text = ""
	selo.TextColor3 = CORES_RARIDADE.Comum
	selo.Font = UiTheme.Corpo
	selo.TextXAlignment = Enum.TextXAlignment.Left
	selo.ZIndex = 3
	selo.Parent = cartao
	ajustarTexto(selo, 10, 13)

	local mult = Instance.new("TextLabel")
	mult.Name = "Multiplicador"
	mult.Size = UDim2.new(0, 76, 0, 26)
	mult.Position = UDim2.new(0, 80, 0, 62)
	mult.BackgroundTransparency = 1
	mult.Text = ""
	mult.TextColor3 = UiTheme.Dourado
	mult.Font = Enum.Font.GothamBold
	mult.TextXAlignment = Enum.TextXAlignment.Left
	mult.ZIndex = 3
	mult.Parent = cartao
	ajustarTexto(mult, 13, 18)

	-- Quantas cópias existem: largura fixa no canto direito da linha do nome.
	local contador = Instance.new("TextLabel")
	contador.Name = "Contador"
	contador.Size = UDim2.new(0, 30, 0, 16)
	contador.Position = UDim2.new(1, -32, 0, 4)
	contador.BackgroundTransparency = 1
	contador.Text = ""
	contador.TextColor3 = Color3.fromRGB(210, 220, 235)
	contador.TextSize = 13
	contador.Font = UiTheme.Corpo
	contador.TextXAlignment = Enum.TextXAlignment.Right
	contador.ZIndex = 4
	contador.Parent = cartao

	-- Clique no card: equipa ou desequipa uma cópia desta chave.
	local clique = Instance.new("TextButton")
	clique.Name = "Clique"
	clique.Size = UDim2.new(1, 0, 1, 0)
	clique.BackgroundTransparency = 1
	clique.Text = ""
	clique.AutoButtonColor = false
	clique.ZIndex = 4
	clique.Parent = cartao
	clique.MouseButton1Click:Connect(function()
		evento:FireServer("Pet", { Acao = "Equipar", Nome = chave })
	end)

	-- Checkbox de exclusão: fica acima do clique para não equipar sem querer.
	local check = Instance.new("TextButton")
	check.Name = "Check"
	check.Size = UDim2.new(0, 20, 0, 20)
	check.Position = UDim2.new(1, -28, 0, 28)
	check.BackgroundColor3 = Color3.fromRGB(20, 25, 36)
	check.Text = ""
	check.TextColor3 = Color3.new(1, 1, 1)
	check.BorderSizePixel = 0
	check.ZIndex = 5
	check.Parent = cartao
	local cantoCheck = Instance.new("UICorner")
	cantoCheck.CornerRadius = UDim.new(0, 4)
	cantoCheck.Parent = check
	local bordaCheck = Instance.new("UIStroke")
	bordaCheck.Color = Color3.fromRGB(120, 132, 152)
	bordaCheck.Thickness = 1.5
	bordaCheck.Parent = check
	ajustarTexto(check, 10, 14)
	check.MouseButton1Click:Connect(function()
		selecionado[chave] = not (selecionado[chave] == true)
		check.Text = if selecionado[chave] then "✓" else ""
		check.BackgroundColor3 = if selecionado[chave] then UiTheme.Verde else Color3.fromRGB(20, 25, 36)
	end)

	return cartao
end

-- Atualiza textos e borda de um card já criado (sem recriar o ViewportFrame).
local function atualizarCartaoPet(cartao: Frame, chave: string, qtd: number, equipadas: number, marcado: boolean)
	local nome, estagio = Economy.SepararChave(chave)
	local def = Economy.Pet(nome)
	local raridade = if def then def.Raridade else "Comum"
	local cor = corDaRaridade(raridade)
	local mult = if def then Economy.MultiplicadorPet(def) * Economy.MultiplicadorEstagio(estagio) else 1
	local completo = qtd > 0 and equipadas >= qtd

	local borda = cartao:FindFirstChildOfClass("UIStroke")
	if borda then
		-- Borda verde quando todas as cópias estão equipadas.
		borda.Color = if completo then UiTheme.Verde else cor
		borda.Thickness = if completo then 2 else 1.5
	end
	local nomePet = cartao:FindFirstChild("Nome")
	if nomePet and nomePet:IsA("TextLabel") then
		nomePet.Text = nome
	end
	local selo = cartao:FindFirstChild("Raridade")
	if selo and selo:IsA("TextLabel") then
		selo.Text = nomeRaridade(raridade) .. (if estagio ~= "Normal" then " · " .. nomeEstagio(estagio) else "")
		selo.TextColor3 = cor
	end
	local multLabel = cartao:FindFirstChild("Multiplicador")
	if multLabel and multLabel:IsA("TextLabel") then
		multLabel.Text = "⚡ x" .. string.format("%.1f", mult)
	end
	local contador = cartao:FindFirstChild("Contador")
	if contador and contador:IsA("TextLabel") then
		contador.Text = "x" .. qtd
	end
	local check = cartao:FindFirstChild("Check")
	if check and check:IsA("TextButton") then
		check.Text = if marcado then "✓" else ""
		check.BackgroundColor3 = if marcado then UiTheme.Verde else Color3.fromRGB(20, 25, 36)
	end
	local quadro = cartao:FindFirstChild("Icone")
	if quadro and quadro:IsA("ViewportFrame") then
		local modelo = quadro:FindFirstChild("Pet")
		local corpo = modelo and modelo:FindFirstChild("Corpo")
		if modelo and corpo and corpo:IsA("BasePart") then
			-- Cor da raridade escurecida 15%: não estoura no fundo escuro.
			corpo.Color = Color3.new(cor.R * 0.85, cor.G * 0.85, cor.B * 0.85)
			-- Clone veio só com o Corpo: monta os dois olhos como no servidor.
			if #(modelo:GetChildren()) <= 1 then
				for _, x in ipairs({ -0.55, 0.55 }) do
					local olho = Instance.new("Part")
					olho.Name = "Olho"
					olho.Shape = Enum.PartType.Ball
					olho.Size = Vector3.new(0.35, 0.35, 0.35)
					olho.Color = Color3.new(1, 1, 1)
					olho.Material = Enum.Material.Neon
					olho.Anchored, olho.CanCollide, olho.CanTouch, olho.CanQuery = true, false, false, false
					olho.CFrame = corpo.CFrame * CFrame.new(x, 0.3, -0.95)
					olho.Parent = modelo
				end
			end
			enquadrarEsfera(quadro, corpo)
		end
	end
end

-- Selo pulsante "RESGATAR!" no botão Presentes quando algum prêmio fica pronto.
local badgePresentes: TextLabel? = nil
local pulsoBadge: Tween? = nil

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
	if prontos == 0 then
		if badgePresentes then
			badgePresentes.Visible = false
		end
		if pulsoBadge then
			pulsoBadge:Cancel()
			pulsoBadge = nil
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
		novo.Position = UDim2.new(0.5, 0, 0, -3)
		novo.Size = UDim2.fromOffset(104, 20)
		novo.BackgroundColor3 = Color3.fromRGB(232, 62, 72)
		novo.Text = "RESGATAR!"
		novo.Font = Enum.Font.GothamBlack
		novo.TextSize = 12
		novo.ZIndex = 20
		novo.Parent = bt
		local canto = Instance.new("UICorner")
		canto.CornerRadius = UDim.new(1, 0)
		canto.Parent = novo
		local borda = Instance.new("UIStroke")
		borda.Color = Color3.fromRGB(15, 15, 20)
		borda.Thickness = 2
		borda.Parent = novo
		local escala = Instance.new("UIScale")
		escala.Name = "Pulso"
		escala.Parent = novo
		badgePresentes = novo
		selo = novo
	end
	selo.Visible = true
	local escala = selo:FindFirstChild("Pulso")
	if escala and escala:IsA("UIScale") and not pulsoBadge then
		local tween = TweenService:Create(
			escala,
			TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.16 }
		)
		pulsoBadge = tween
		tween:Play()
	end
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
			if cronometro and cronometro:IsA("TextLabel") then
				local texto = if coletado then "COLETADO" elseif pronto then "PRONTO" else formatarTempo(restante)
				cronometro.Text = texto
				cronometro.TextColor3 = if coletado or pronto then UiTheme.Verde else UiTheme.Dourado
			end
			if libera and libera:IsA("TextLabel") then
				libera.Visible = not (coletado or pronto)
			end
			if resgatar and resgatar:IsA("TextButton") then
				-- Coletado: o rótulo COLETADO assume e o botão sai de cena.
				resgatar.Visible = not coletado
				local fundo = resgatar:FindFirstChild("Fundo")
				if pronto then
					resgatar.Text = "RESGATAR!"
					resgatar.Active, resgatar.Interactable, resgatar.AutoButtonColor = true, true, true
					if fundo and fundo:IsA("Frame") then
						fundo.BackgroundColor3 = UiTheme.Verde
					end
				elseif not coletado then
					resgatar.Text = "BLOQUEADO"
					resgatar.Active, resgatar.Interactable, resgatar.AutoButtonColor = false, false, false
					if fundo and fundo:IsA("Frame") then
						fundo.BackgroundColor3 = Color3.fromRGB(70, 78, 92)
					end
				end
			end
		end
	end
end

-- Constrói o card de um presente: recompensa exata, cronômetro e resgate.
local function criarCartaoPresente(pai: Instance, indice: number, info: { Tempo: number, Ouro: number, Gemas: number })
	local cartao = Instance.new("Frame")
	cartao.Name = "Presente" .. indice
	-- 96 px: recompensa, cronômetro e botão em três faixas sem colisão.
	cartao.Size = UDim2.new(0, 300, 0, 96)
	cartao.BackgroundColor3 = Color3.fromRGB(32, 38, 52)
	cartao.BackgroundTransparency = 0.03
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
	borda.Transparency = 0.4
	borda.Parent = cartao

	local icone = Instance.new("TextLabel")
	icone.Name = "Icone"
	icone.Size = UDim2.new(0, 44, 0, 44)
	icone.Position = UDim2.new(0, 10, 0, 13)
	icone.BackgroundTransparency = 1
	icone.Text = emojiRecompensa(info)
	icone.TextColor3 = UiTheme.Dourado
	icone.Font = UiTheme.Corpo
	icone.ZIndex = 3
	icone.Parent = cartao
	ajustarTexto(icone, 18, 26)

	local recompensa = Instance.new("TextLabel")
	recompensa.Name = "Recompensa"
	recompensa.Size = UDim2.new(1, -70, 0, 22)
	recompensa.Position = UDim2.new(0, 58, 0, 6)
	recompensa.BackgroundTransparency = 1
	recompensa.Text = textoRecompensa(info)
	recompensa.TextColor3 = Color3.fromRGB(235, 240, 250)
	recompensa.Font = Enum.Font.GothamBold
	recompensa.TextXAlignment = Enum.TextXAlignment.Left
	recompensa.ZIndex = 3
	recompensa.Parent = cartao
	ajustarTexto(recompensa, 12, 17)

	local libera = Instance.new("TextLabel")
	libera.Name = "Libera"
	libera.Size = UDim2.new(0, 70, 0, 20)
	libera.Position = UDim2.new(0, 58, 0, 32)
	libera.BackgroundTransparency = 1
	libera.Text = "Libera em"
	libera.TextColor3 = Color3.fromRGB(170, 180, 196)
	libera.Font = UiTheme.Corpo
	libera.TextXAlignment = Enum.TextXAlignment.Left
	libera.ZIndex = 3
	libera.Parent = cartao
	ajustarTexto(libera, 11, 14)

	local cronometro = Instance.new("TextLabel")
	cronometro.Name = "Cronometro"
	cronometro.Size = UDim2.new(0, 80, 0, 22)
	cronometro.Position = UDim2.new(0, 130, 0, 31)
	cronometro.BackgroundTransparency = 1
	-- Vazio até a primeira atualização: quem escreve é a função de estado única.
	cronometro.Text = ""
	cronometro.TextColor3 = UiTheme.Dourado
	cronometro.Font = Enum.Font.GothamBold
	cronometro.TextXAlignment = Enum.TextXAlignment.Left
	cronometro.ZIndex = 3
	cronometro.Parent = cartao
	ajustarTexto(cronometro, 13, 18)

	-- Sem selo "✓ Coletado" extra: o próprio cronômetro anuncia "COLETADO".
	local resgatar = botao(cartao, "Resgatar", "", UDim2.new(1, -108, 0, 58), function()
		evento:FireServer("Presente", indice)
	end, UDim2.new(0, 100, 0, 30), Color3.fromRGB(70, 78, 92))
	-- 34 px de altura: teto 18 mantém "RESGATAR!" inteiro no botão.
	ajustarTexto(resgatar, 11, 18)

	return cartao
end

-- Baú VIP: quadro local acima da estação, com contagem própria de 1 Hz.
local function atualizarBauVip()
	local est = workspace:FindFirstChild("AetherForge")
	local estacoes = est and est:FindFirstChild("Estacoes")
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
		quadro.Size = UDim2.fromOffset(190, 44)
		quadro.StudsOffset = Vector3.new(0, 4.6, 0)
		quadro.MaxDistance = 80
		-- Sempre visível sobre a peça, mas nunca atravessa paredes do mapa.
		quadro.AlwaysOnTop = true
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
		texto.Text = "PRONTO! 💎 +" .. Config.VIP.GEMAS .. " Gemas"
		texto.TextColor3 = UiTheme.Verde
	elseif type(prontoEm) == "number" then
		-- Contagem HH:MM:SS; o estado chega sem VipProntoEm até o servidor enviar.
		local restante = math.max(0, math.floor(prontoEm - agora))
		texto.Text = string.format(
			"⏳ %02d:%02d:%02d",
			math.floor(restante / 3600),
			math.floor((restante % 3600) / 60),
			restante % 60
		)
		texto.TextColor3 = UiTheme.Dourado
	else
		texto.Text = "⏳ --:--:--"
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
	local atual = 1 + d.Rebirths * 0.5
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
local function slotFusao(pai: Instance, x: number, y: number, estagio: string): TextLabel
	local cor = CORES_ESTAGIO[estagio] or CORES_ESTAGIO.Normal
	local slot = Instance.new("TextLabel")
	slot.Name = "Slot" .. estagio .. x
	slot.Size = UDim2.new(0, 22, 0, 22)
	slot.Position = UDim2.new(0, x, 0, y)
	slot.BackgroundColor3 = Color3.fromRGB(22, 27, 38)
	slot.Text = "◆"
	slot.TextColor3 = cor
	slot.Font = UiTheme.Corpo
	slot.TextScaled = true
	slot.Parent = pai
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 5)
	canto.Parent = slot
	local borda = Instance.new("UIStroke")
	borda.Color = cor
	borda.Thickness = 1.5
	borda.Parent = slot
	return slot
end

-- Linha da receita: 3 slots de entrada, seta, resultado e multiplicadores.
local function linhaReceita(pai: Instance, y: number, de: string, para: string, multDe: number, multPara: number)
	for s = 1, Config.Fusao.Necessario do
		slotFusao(pai, 10 + (s - 1) * 26, y, de)
	end
	local seta = Instance.new("TextLabel")
	seta.Name = "Seta"
	seta.Size = UDim2.new(0, 16, 0, 22)
	seta.Position = UDim2.new(0, 10 + Config.Fusao.Necessario * 26, 0, y)
	seta.BackgroundTransparency = 1
	seta.Text = ">>"
	seta.TextColor3 = Color3.fromRGB(210, 220, 235)
	seta.Font = Enum.Font.GothamBold
	seta.TextScaled = true
	seta.Parent = pai
	slotFusao(pai, 10 + Config.Fusao.Necessario * 26 + 18, y, para)
	local texto = Instance.new("TextLabel")
	texto.Name = "Info"
	texto.Size = UDim2.new(1, -170, 0, 22)
	texto.Position = UDim2.new(0, 152, 0, y)
	texto.BackgroundTransparency = 1
	texto.Text = string.format("1x %s · ⚡ x%.2f >> x%.2f", nomeEstagio(para), multDe, multPara)
	texto.TextColor3 = Color3.fromRGB(200, 220, 240)
	texto.Font = UiTheme.Corpo
	texto.TextSize = 12
	texto.TextXAlignment = Enum.TextXAlignment.Left
	texto.TextTruncate = Enum.TextTruncate.AtEnd
	texto.Parent = pai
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
	local conteudo = janelaAdmin:FindFirstChild("Conteudo")
	if not conteudo then
		return
	end
	for _, aba in ipairs(AdminConfig.Abas) do
		local pagina = conteudo:FindFirstChild("Pagina_" .. aba.Id)
		if pagina and pagina:IsA("ScrollingFrame") then
			pagina.Visible = aba.Id == id
		end
		local bt = janelaAdmin:FindFirstChild("Aba_" .. aba.Id)
		if bt and bt:IsA("TextButton") then
			-- Esmeralda no ativo: diferencia as abas do painel das de missões.
			pintarAba(bt, aba.Id == id, UiTheme.Verde)
		end
	end
end

-- Botão e painel admin: só aparecem com EhAdmin; Whitelist só com EhOP.
local function atualizarAdmin()
	if not gui then
		return
	end
	local st = AdminController.estado()
	local bt = gui:FindFirstChild("BtAdmin")
	if bt and bt:IsA("TextButton") then
		bt.Visible = st.Admin == true
	end
	local janelaAdmin = gui:FindFirstChild("JanelaAdmin")
	if not (janelaAdmin and janelaAdmin:IsA("Frame")) then
		return
	end
	-- Perdeu permissão com o painel aberto: fecha na hora.
	if st.Admin ~= true and janelaAdmin.Visible then
		Hud.alternar("")
	end
	local abaWhitelist = janelaAdmin:FindFirstChild("Aba_whitelist")
	if abaWhitelist and abaWhitelist:IsA("TextButton") then
		abaWhitelist.Visible = st.OP == true
		if st.OP ~= true then
			local conteudo = janelaAdmin:FindFirstChild("Conteudo")
			local pagina = conteudo and conteudo:FindFirstChild("Pagina_whitelist")
			if pagina and pagina:IsA("ScrollingFrame") and pagina.Visible then
				Hud.mostrarAbaAdmin("jogador")
			end
		end
	end
	local res = AdminController.resultado()
	local label = janelaAdmin:FindFirstChild("Resultado")
	if label and label:IsA("TextLabel") and type(res) == "table" then
		label.Text = (if res.ok == true then "✓ " else "✗ ") .. tostring(res.mensagem or "")
		label.TextColor3 = if res.ok == true then UiTheme.Verde else UiTheme.Vermelho
	end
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

	-- Escurecimento atrás das janelas: sem ele o HUD de trás atravessa o painel.
	local escurecimento = Instance.new("Frame")
	escurecimento.Name = "Escurecimento"
	escurecimento.Size = UDim2.fromScale(1, 1)
	escurecimento.BackgroundColor3 = Color3.new(0, 0, 0)
	escurecimento.BackgroundTransparency = 0.45
	escurecimento.BorderSizePixel = 0
	escurecimento.ZIndex = 5
	escurecimento.Visible = false
	-- Absorve cliques: nada do HUD atrás responde com uma janela aberta.
	escurecimento.Active = true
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
	local lateral = painel("Lateral", UDim2.new(0, 250, 0, 230), UDim2.new(1, -262, 0, 172))
	linhaRecurso(lateral, "Ouro", "Ouro  0", 8, UiTheme.Dourado, UiIcons.ouro)
	linhaRecurso(lateral, "Gemas", "Gemas  0", 38, UiTheme.Ciano, UiIcons.gemas)
	linhaRecurso(lateral, "Mochila", "Mochila  0 / 100", 68, Color3.fromRGB(200, 170, 255), UiIcons.fragmentos)
	linhaRecurso(lateral, "Mult", "x1 ouro | x1 XP", 100, Color3.fromRGB(200, 220, 240), UiIcons.xp)
	linhaRecurso(lateral, "Prestigio", "Rebirth 0", 132, Color3.fromRGB(200, 150, 255), UiIcons.rebirth)

	-- Retenção: caminho curto para o próximo Rebirth, sempre visível.
	local retencao = Instance.new("Frame")
	retencao.Name = "Retencao"
	retencao.Size = UDim2.new(1, -12, 0, 62)
	retencao.Position = UDim2.new(0, 6, 0, 164)
	retencao.BackgroundColor3 = UiTheme.Fundo
	retencao.BackgroundTransparency = 0.12
	retencao.BorderSizePixel = 0
	retencao.Parent = lateral
	local cantoRet = Instance.new("UICorner")
	cantoRet.CornerRadius = UDim.new(0, 12)
	cantoRet.Parent = retencao
	local bordaRet = Instance.new("UIStroke")
	bordaRet.Color = Color3.fromRGB(120, 96, 168)
	bordaRet.Thickness = 1.5
	bordaRet.Transparency = 0.3
	bordaRet.Parent = retencao
	local tituloRet = Instance.new("TextLabel")
	tituloRet.Name = "Titulo"
	tituloRet.Size = UDim2.new(1, -20, 0, 16)
	tituloRet.Position = UDim2.new(0, 10, 0, 6)
	tituloRet.BackgroundTransparency = 1
	tituloRet.Text = "PRÓXIMO REBIRTH"
	tituloRet.TextColor3 = Color3.fromRGB(205, 170, 255)
	tituloRet.Font = Enum.Font.GothamBold
	tituloRet.TextSize = 11
	tituloRet.TextXAlignment = Enum.TextXAlignment.Left
	tituloRet.Parent = retencao
	local textoRet = Instance.new("TextLabel")
	textoRet.Name = "Texto"
	textoRet.Size = UDim2.new(1, -20, 0, 16)
	textoRet.Position = UDim2.new(0, 10, 0, 23)
	textoRet.BackgroundTransparency = 1
	textoRet.Text = "Nv. 1/10 · 0/10K"
	textoRet.TextColor3 = Color3.fromRGB(230, 236, 248)
	textoRet.Font = Enum.Font.GothamMedium
	textoRet.TextSize = 12
	textoRet.TextXAlignment = Enum.TextXAlignment.Left
	textoRet.Parent = retencao
	local fundoRet = Instance.new("Frame")
	fundoRet.Size = UDim2.new(1, -20, 0, 8)
	fundoRet.Position = UDim2.new(0, 10, 0, 46)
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

	-- Alerta único do topo-centro: todos os bloqueios passam por aqui.
	AlertPopupController.criar(gui)

	-- Grade de ações (referência de alta dopamina): cards 2×2, banner da Roleta,
	-- Tempo dos presentes e atalhos rápidos na mesma coluna.
	local botoes = Instance.new("Frame")
	botoes.Name, botoes.Size, botoes.Position, botoes.BackgroundTransparency, botoes.Parent =
		"Botoes", UDim2.new(0, 360, 0, 300), UDim2.new(1, -372, 1, -312), 1, gui
	botoes.ZIndex = 2

	local function cardAcao(
		nome: string,
		texto: string,
		icone: string,
		pos: UDim2,
		cor: Color3,
		clique: () -> ()
	): TextButton
		local b = Instance.new("TextButton")
		b.Name = nome
		b.Size = UDim2.new(0, 142, 0, 64)
		b.Position = pos
		b.BackgroundColor3 = cor
		b.Text = ""
		b.AutoButtonColor = true
		b.ZIndex = 3
		b.Parent = botoes
		local canto = Instance.new("UICorner")
		canto.CornerRadius = UDim.new(0, 14)
		canto.Parent = b
		local borda = Instance.new("UIStroke")
		borda.Color = Color3.fromRGB(15, 15, 20)
		borda.Thickness = 2.5
		borda.Parent = b
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(cor:Lerp(Color3.new(1, 1, 1), 0.22), cor)
		grad.Rotation = 90
		grad.Parent = b
		local ic = Instance.new("TextLabel")
		ic.Name = "Icone"
		ic.BackgroundTransparency = 1
		ic.Position = UDim2.new(0, 10, 0, 6)
		ic.Size = UDim2.new(0, 42, 0, 40)
		ic.Text = icone
		ic.TextSize = 25
		ic.Font = Enum.Font.GothamBold
		ic.TextXAlignment = Enum.TextXAlignment.Left
		ic.ZIndex = 4
		ic.Parent = b
		local tx = Instance.new("TextLabel")
		tx.Name = "Rotulo"
		tx.BackgroundTransparency = 1
		tx.Position = UDim2.new(0, 10, 0, 42)
		tx.Size = UDim2.new(1, -16, 0, 18)
		tx.Text = texto
		tx.TextSize = 15
		tx.Font = Enum.Font.GothamBlack
		tx.TextXAlignment = Enum.TextXAlignment.Left
		tx.ZIndex = 4
		tx.Parent = b
		b.MouseButton1Click:Connect(clique)
		return b
	end

	cardAcao("BtLoja", "Loja", "🧺", UDim2.new(0, 0, 0, 0), Color3.fromRGB(255, 196, 64), function()
		Hud.alternar("Loja")
	end)
	cardAcao("BtPresentes", "Presentes", "🎁", UDim2.new(0, 150, 0, 0), Color3.fromRGB(86, 214, 132), function()
		Hud.alternar("Presentes")
	end)
	cardAcao("BtMissoes", "Diário", "📅", UDim2.new(0, 0, 0, 72), Color3.fromRGB(255, 120, 148), function()
		Hud.alternar("Missoes")
	end)
	cardAcao("BtCodigos", "Códigos", "🎟️", UDim2.new(0, 150, 0, 72), Color3.fromRGB(86, 132, 255), function()
		Hud.alternar("CodigosHub")
	end)

	-- Banner da Roleta: arco-íris, badge GRÁTIS pulsante e abertura do modal.
	local btRoleta = Instance.new("TextButton")
	btRoleta.Name = "BtRoleta"
	btRoleta.Size = UDim2.new(0, 292, 0, 56)
	btRoleta.Position = UDim2.new(0, 0, 0, 144)
	btRoleta.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	btRoleta.Text = ""
	btRoleta.AutoButtonColor = true
	btRoleta.ZIndex = 3
	btRoleta.Parent = botoes
	local cantoRoleta = Instance.new("UICorner")
	cantoRoleta.CornerRadius = UDim.new(0, 16)
	cantoRoleta.Parent = btRoleta
	local bordaRoleta = Instance.new("UIStroke")
	bordaRoleta.Color = Color3.fromRGB(15, 15, 20)
	bordaRoleta.Thickness = 3
	bordaRoleta.Parent = btRoleta
	local arcoIris = Instance.new("UIGradient")
	arcoIris.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 96, 120)),
		ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 196, 64)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(96, 226, 255)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(150, 120, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 96, 120)),
	})
	arcoIris.Parent = btRoleta
	local tituloRoleta = Instance.new("TextLabel")
	tituloRoleta.Name = "Rotulo"
	tituloRoleta.BackgroundTransparency = 1
	tituloRoleta.Position = UDim2.new(0, 14, 0, 8)
	tituloRoleta.Size = UDim2.new(1, -28, 0, 24)
	tituloRoleta.Text = "🎡 ROLETA DA SORTE"
	tituloRoleta.TextSize = 18
	tituloRoleta.Font = Enum.Font.GothamBlack
	tituloRoleta.TextXAlignment = Enum.TextXAlignment.Left
	tituloRoleta.ZIndex = 4
	tituloRoleta.Parent = btRoleta
	local subRoleta = Instance.new("TextLabel")
	subRoleta.Name = "Sub"
	subRoleta.BackgroundTransparency = 1
	subRoleta.Position = UDim2.new(0, 14, 0, 31)
	subRoleta.Size = UDim2.new(1, -100, 0, 16)
	subRoleta.Text = "Gire e ganhe prêmios"
	subRoleta.TextSize = 12
	subRoleta.Font = Enum.Font.GothamBold
	subRoleta.TextXAlignment = Enum.TextXAlignment.Left
	subRoleta.ZIndex = 4
	subRoleta.Parent = btRoleta
	-- Selo GRÁTIS: só aparece quando o giro de 3h está disponível.
	local seloGratis = Instance.new("TextLabel")
	seloGratis.Name = "Gratis"
	seloGratis.AnchorPoint = Vector2.new(1, 0.5)
	seloGratis.Position = UDim2.new(1, -10, 0.5, 0)
	seloGratis.Size = UDim2.new(0, 84, 0, 24)
	seloGratis.BackgroundColor3 = Color3.fromRGB(64, 214, 122)
	seloGratis.Text = "GRÁTIS!"
	seloGratis.TextSize = 13
	seloGratis.Font = Enum.Font.GothamBlack
	seloGratis.Visible = false
	seloGratis.ZIndex = 5
	seloGratis.Parent = btRoleta
	local cantoBadgeRoleta = Instance.new("UICorner")
	cantoBadgeRoleta.CornerRadius = UDim.new(1, 0)
	cantoBadgeRoleta.Parent = seloGratis
	local bordaSelo = Instance.new("UIStroke")
	bordaSelo.Color = Color3.fromRGB(15, 15, 20)
	bordaSelo.Thickness = 2
	bordaSelo.Parent = seloGratis
	local escalaSelo = Instance.new("UIScale")
	escalaSelo.Parent = seloGratis
	TweenService:Create(escalaSelo, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Scale = 1.12,
	}):Play()
	btRoleta.MouseButton1Click:Connect(function()
		Hud.alternar("Roleta")
	end)

	-- Tempo: abre os presentes e mostra o próximo disponível.
	local btTempo = botao(botoes, "BtTempo", "⏱ TEMPO", UDim2.new(0, 0, 0, 208), function()
		Hud.alternar("Presentes")
	end, UDim2.new(0, 142, 0, 36), Color3.fromRGB(86, 110, 160))
	btTempo.TextSize = 13

	local btVender = botao(botoes, "BtVenderAgora", rotuloVenda(), UDim2.new(0, 0, 0, 252), function()
		if passesOwned.MestreForja then
			monetCmd:FireServer("VenderAgora")
			piscarVenda()
		else
			-- Sem o passe: tenta abrir a compra; em Studio o prompt falha (engole).
			pcall(function()
				MarketplaceService:PromptGamePassPurchase(
					Players.LocalPlayer,
					MonetizationConfig.PorChave.MestreForja.GamePassId
				)
			end)
			Hud.aviso(string.format("Mestre da Forja — %d R$", precoMestreForja()))
		end
	end, UDim2.new(0, 292, 0, 38), UiTheme.Verde)
	-- Botão grande sem escala automática: o texto não estoura a pílula.
	btVender.TextScaled = false
	btVender.TextSize = 15

	-- Atalhos rápidos: coluna estreita à direita da grade, mesma camada.
	local atalhosRapidos = {
		{ Nome = "BtPets", Texto = "🐾\nPets", Y = 0, Acao = "Pets" },
		{ Nome = "BtPocoes", Texto = "🧪\nPoções", Y = 68, Acao = "Pocoes" },
		{ Nome = "BtConfig", Texto = "⚙\nConfig", Y = 136, Acao = "Config" },
	}
	for _, info in ipairs(atalhosRapidos) do
		local atalho = botao(botoes, info.Nome, info.Texto, UDim2.new(0, 300, 0, info.Y), function()
			Hud.alternar(info.Acao)
		end, UDim2.new(0, 60, 0, 60), Color3.fromRGB(58, 66, 92))
		atalho.TextSize = 12
		atalho.TextWrapped = false
	end
	-- Admin: botão no canto superior esquerdo, longe da PlayerList e da Hotbar.
	local btAdmin = botao(gui, "BtAdmin", "🛡️ Admin", UDim2.new(0, 12, 0, 96), function()
		Hud.alternar("Admin")
	end, UDim2.new(0, 150, 0, 38), UiTheme.Roxo)
	btAdmin.Visible = false

	-- Pets: grade de cards com retrato, raridade e multiplicador.
	local pets = janela("JanelaPets", UDim2.fromScale(0.68, 0.72))
	-- O X herdado da janela vira o ✕ do cabeçalho (mesma ação de fechar).
	local fecharPets = pets:FindFirstChild("Fechar")
	if fecharPets and fecharPets:IsA("TextButton") then
		fecharPets.Text = "✕"
		fecharPets.Position = UDim2.new(1, -40, 0, 8)
		fecharPets.Size = UDim2.new(0, 32, 0, 32)
		ajustarTexto(fecharPets, 16, 22)
	end

	-- Cabeçalho: título à esquerda, contadores dourado/cinza e ✕ à direita.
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
	ajustarTexto(equipadosPets, 11, 15)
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
	ajustarTexto(inventarioPets, 11, 15)

	-- Grade rolável: cards de 196x118 com retrato 3D e ações por clique.
	local lista = Instance.new("ScrollingFrame")
	lista.Name = "Lista"
	lista.Size = UDim2.new(1, -24, 1, -170)
	lista.Position = UDim2.new(0, 12, 0, 60)
	lista.ScrollBarThickness = 6
	lista.BackgroundColor3 = UiTheme.Cartao
	lista.BackgroundTransparency = 0.15
	lista.BorderSizePixel = 0
	lista.ZIndex = 1
	-- Canvas automático: a grade cresce com os cards, sem altura calculada à mão.
	lista.CanvasSize = UDim2.new(0, 0, 0, 0)
	lista.AutomaticCanvasSize = Enum.AutomaticSize.Y
	lista.ScrollingDirection = Enum.ScrollingDirection.Y
	lista.Parent = pets
	local gradePets = Instance.new("UIGridLayout")
	gradePets.Name = "Grade"
	gradePets.CellSize = UDim2.new(0, 196, 0, 118)
	gradePets.CellPadding = UDim2.new(0, 14, 0, 14)
	gradePets.SortOrder = Enum.SortOrder.LayoutOrder
	gradePets.Parent = lista

	-- Rodapé ancorado embaixo: três ações lado a lado.
	local rodape = Instance.new("Frame")
	rodape.Name = "Rodape"
	rodape.Size = UDim2.new(1, -24, 0, 60)
	rodape.Position = UDim2.new(0, 12, 1, -60)
	rodape.BackgroundTransparency = 1
	rodape.ZIndex = 3
	rodape.Parent = pets
	botao(rodape, "Melhores", "Equipar Melhores", UDim2.new(0, 0, 0, 10), function()
		evento:FireServer("Pet", { Acao = "Melhores" })
	end, UDim2.new(0.3333, -8, 0, 40), UiTheme.Dourado)
	botao(rodape, "DesequiparTodos", "Desequipar Todos", UDim2.new(0.3333, 4, 0, 10), function()
		evento:FireServer("Pet", { Acao = "DesequiparTodos" })
	end, UDim2.new(0.3333, -8, 0, 40))
	botao(rodape, "ExcluirSelecionados", "Excluir Selecionados", UDim2.new(0.6666, 8, 0, 10), function()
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
		-- Limpa a seleção local: o servidor confirma a exclusão e reenvia o estado.
		selecionado = {}
		evento:FireServer("Pet", { Acao = "ExcluirSelecionados", Nomes = nomes })
	end, UDim2.new(0.3333, -8, 0, 40), Color3.fromRGB(196, 62, 74))

	-- Máquina de Fusão: mesma moldura do painel de pets, aberta pela estação.
	local fusao = janela("JanelaFusao", UDim2.new(0, 360, 0, 440))
	rotulo(fusao, "Titulo", "MÁQUINA DE FUSÃO", UDim2.new(0, 10, 0, 6), UiTheme.Dourado, 16)
	-- Receita explícita: três slots de entrada, resultado e multiplicadores do Config.
	local receita = Instance.new("Frame")
	receita.Name = "Receita"
	receita.Size = UDim2.new(1, -20, 0, 56)
	receita.Position = UDim2.new(0, 10, 0, 28)
	receita.BackgroundTransparency = 1
	receita.Parent = fusao
	linhaReceita(
		receita,
		0,
		"Normal",
		"Dourado",
		Config.Fusao.Multiplicadores.Normal,
		Config.Fusao.Multiplicadores.Dourado
	)
	linhaReceita(
		receita,
		28,
		"Dourado",
		"Etereo",
		Config.Fusao.Multiplicadores.Dourado,
		Config.Fusao.Multiplicadores.Etereo
	)
	local listaFusao = Instance.new("ScrollingFrame")
	listaFusao.Name = "Lista"
	listaFusao.Size = UDim2.new(1, -20, 1, -176)
	listaFusao.Position = UDim2.new(0, 10, 0, 90)
	listaFusao.ScrollBarThickness = 6
	-- Mesmo fundo escuro da lista de pets: consistência entre os dois painéis.
	listaFusao.BackgroundColor3 = UiTheme.Cartao
	listaFusao.BackgroundTransparency = 0.15
	listaFusao.BorderSizePixel = 0
	listaFusao.Parent = fusao
	-- Rodapé fixo: explica a regra sem ocupar espaço da lista rolável.
	local dicaFusao = rotulo(
		fusao,
		"Dica",
		"Junte 3 pets iguais no mesmo estágio: o resultado sobe para Dourado e depois Etéreo.",
		UDim2.new(0, 10, 1, -66),
		nil,
		13
	)
	dicaFusao.Size = UDim2.new(1, -20, 0, 56)
	dicaFusao.TextWrapped = true
	dicaFusao.TextYAlignment = Enum.TextYAlignment.Top

	-- Gear: só é acessível pela Bancada de Gear no mapa (AbrirBancada).
	-- 68% x 72%: lista de tiers à esquerda e melhorias na coluna da direita.
	local gear = janela("JanelaGear", UDim2.fromScale(0.68, 0.72))
	local tituloGear = rotulo(gear, "Atual", "EXTRATOR ATUAL — —", UDim2.new(0, 10, 0, 8), UiTheme.Ciano, 16)
	-- 56 px livres à direita: o ✕ do cabeçalho nunca cobre o nome do extrator.
	tituloGear.Size = UDim2.new(1, -56, 0, 24)
	ajustarTexto(tituloGear, 12, 18)
	local danoGear = rotulo(gear, "Dano", "Dano — · Recarga —s", UDim2.new(0, 10, 0, 32), nil, 13)
	danoGear.Size = UDim2.new(1, -20, 0, 20)
	ajustarTexto(danoGear, 11, 15)

	-- Lista dos 5 tiers: 58% da largura à esquerda; rola se o painel for baixo.
	local tiers = Instance.new("ScrollingFrame")
	tiers.Name = "Tiers"
	tiers.Size = UDim2.new(0.58, -14, 1, -124)
	tiers.Position = UDim2.new(0, 10, 0, 56)
	tiers.BackgroundTransparency = 1
	tiers.BorderSizePixel = 0
	tiers.ScrollBarThickness = 4
	tiers.CanvasSize = UDim2.new(0, 0, 0, 0)
	tiers.AutomaticCanvasSize = Enum.AutomaticSize.Y
	tiers.ScrollingDirection = Enum.ScrollingDirection.Y
	tiers.Parent = gear
	for i, info in ipairs(Config.Gear) do
		local linha = Instance.new("Frame")
		linha.Name = "Tier" .. i
		linha.Size = UDim2.new(1, 0, 0, 34)
		linha.Position = UDim2.new(0, 0, 0, (i - 1) * 36)
		linha.BackgroundColor3 = UiTheme.Cartao
		linha.BackgroundTransparency = 0.55
		linha.BorderSizePixel = 0
		linha.ZIndex = 2
		linha.Parent = tiers
		local cantoLinha = Instance.new("UICorner")
		cantoLinha.CornerRadius = UDim.new(0, 8)
		cantoLinha.Parent = linha
		local bordaLinha = Instance.new("UIStroke")
		bordaLinha.Color = Color3.fromRGB(150, 158, 172)
		bordaLinha.Thickness = 1
		bordaLinha.Transparency = 0.6
		bordaLinha.Parent = linha
		-- Nome em cima e números embaixo: 34 px leem melhor que uma linha única.
		local nomeTier = Instance.new("TextLabel")
		nomeTier.Name = "Nome"
		nomeTier.Size = UDim2.new(1, -70, 0, 18)
		nomeTier.Position = UDim2.new(0, 8, 0, 1)
		nomeTier.BackgroundTransparency = 1
		nomeTier.Text = info.Tier .. ". " .. info.Nome
		nomeTier.TextColor3 = Color3.fromRGB(150, 158, 172)
		nomeTier.Font = Enum.Font.GothamBold
		nomeTier.TextXAlignment = Enum.TextXAlignment.Left
		nomeTier.ZIndex = 3
		nomeTier.Parent = linha
		ajustarTexto(nomeTier, 10, 14)
		local detalheTier = Instance.new("TextLabel")
		detalheTier.Name = "Detalhe"
		detalheTier.Size = UDim2.new(1, -70, 0, 13)
		detalheTier.Position = UDim2.new(0, 8, 0, 19)
		detalheTier.BackgroundTransparency = 1
		detalheTier.Text = string.format(
			"%s dano · %d Nv · %s ouro",
			UiTheme.numero(info.Dano),
			info.Nivel,
			UiTheme.numero(info.Custo)
		)
		detalheTier.TextColor3 = Color3.fromRGB(150, 158, 172)
		detalheTier.Font = UiTheme.Corpo
		detalheTier.TextXAlignment = Enum.TextXAlignment.Left
		detalheTier.ZIndex = 3
		detalheTier.Parent = linha
		ajustarTexto(detalheTier, 8, 11)
		-- Selo à direita: ATUAL no tier aberto, ✓ nos já superados, vazio nos futuros.
		local seloTier = Instance.new("TextLabel")
		seloTier.Name = "Selo"
		seloTier.Size = UDim2.new(0, 54, 0, 18)
		seloTier.Position = UDim2.new(1, -62, 0, 8)
		seloTier.BackgroundTransparency = 1
		seloTier.Text = ""
		seloTier.TextColor3 = UiTheme.Ciano
		seloTier.Font = Enum.Font.GothamBold
		seloTier.TextXAlignment = Enum.TextXAlignment.Right
		seloTier.ZIndex = 3
		seloTier.Parent = linha
		ajustarTexto(seloTier, 8, 12)
	end

	-- Botão único de evolução: texto e estado derivam de d.GearTier em atualizar.
	botao(gear, "Evoluir", "EVOLUIR", UDim2.new(0, 10, 1, -58), function()
		evento:FireServer("EvoluirGear")
	end, UDim2.new(0.58, -14, 0, 44), UiTheme.Ciano)

	-- Upgrades rolam à parte: cada botão mostra nível/teto e preço em atualizar.
	local tituloUps = rotulo(gear, "TituloUpgrades", "MELHORIAS", UDim2.new(0.58, 6, 0, 56), UiTheme.Dourado, 14)
	tituloUps.Size = UDim2.new(0.42, -16, 0, 18)
	local listaUps = Instance.new("ScrollingFrame")
	listaUps.Name = "Upgrades"
	listaUps.Size = UDim2.new(0.42, -16, 1, -88)
	listaUps.Position = UDim2.new(0.58, 6, 0, 78)
	listaUps.BackgroundTransparency = 1
	listaUps.BorderSizePixel = 0
	listaUps.ScrollBarThickness = 4
	listaUps.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaUps.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaUps.ScrollingDirection = Enum.ScrollingDirection.Y
	listaUps.Parent = gear
	local pilhaUps = Instance.new("UIListLayout")
	pilhaUps.Padding = UDim.new(0, 2)
	pilhaUps.SortOrder = Enum.SortOrder.LayoutOrder
	pilhaUps.Parent = listaUps
	for i, chave in ipairs({ "Mochila", "Inventario", "Velocidade", "SlotPet" }) do
		local b = botao(listaUps, "Up_" .. chave, "Upgrade " .. chave, UDim2.new(0, 0, 0, 0), function()
			evento:FireServer("Upgrade", chave)
		end, UDim2.new(1, 0, 0, 34))
		b.LayoutOrder = i
		-- Texto fixo e truncado: rótulo longo nunca vaza da largura do botão.
		b.TextScaled = false
		b.TextSize = 12
		b.TextTruncate = Enum.TextTruncate.AtEnd
		b.TextWrapped = false
	end

	-- Loja: runas e Game Passes. Ovos e Rebirth vivem nas estações do mapa.
	local loja = janela("JanelaLoja", UDim2.fromScale(0.76, 0.80))
	-- Faixa de título própria: y = 10 e 24 px de altura, nunca sob o topo.
	local tituloRunas = rotulo(loja, "TituloRunas", "LOJA", UDim2.new(0, 14, 0, 10), UiTheme.Ciano, 18)
	tituloRunas.Size = UDim2.new(1, -64, 0, 24)
	-- X do cabeçalho inteiro dentro da moldura (não encosta na borda direita).
	local fecharLoja = loja:FindFirstChild("Fechar")
	if fecharLoja and fecharLoja:IsA("TextButton") then
		fecharLoja.Position = UDim2.new(1, -40, 0, 8)
		fecharLoja.Size = UDim2.new(0, 32, 0, 32)
	end
	-- Vitrine da Roleta no topo: prêmios, porcentagens e acesso rápido.
	local vitrine = Instance.new("Frame")
	vitrine.Name = "VitrineRoleta"
	vitrine.Position = UDim2.new(0, 14, 0, 42)
	vitrine.Size = UDim2.new(1, -28, 0, 76)
	vitrine.BackgroundColor3 = Color3.fromRGB(52, 42, 84)
	vitrine.BorderSizePixel = 0
	vitrine.ZIndex = 3
	vitrine.Parent = loja
	local cantoVitrine = Instance.new("UICorner")
	cantoVitrine.CornerRadius = UDim.new(0, 14)
	cantoVitrine.Parent = vitrine
	local bordaVitrine = Instance.new("UIStroke")
	bordaVitrine.Color = Color3.fromRGB(15, 15, 20)
	bordaVitrine.Thickness = 2.5
	bordaVitrine.Parent = vitrine
	local brilhoVitrine = Instance.new("UIGradient")
	brilhoVitrine.Color = ColorSequence.new(Color3.fromRGB(96, 58, 130), Color3.fromRGB(40, 34, 62))
	brilhoVitrine.Rotation = 35
	brilhoVitrine.Parent = vitrine

	local tituloVitrine = Instance.new("TextLabel")
	tituloVitrine.Name = "Titulo"
	tituloVitrine.BackgroundTransparency = 1
	tituloVitrine.Position = UDim2.new(0, 14, 0, 6)
	tituloVitrine.Size = UDim2.new(0, 150, 0, 22)
	tituloVitrine.Text = "GIROS DA SORTE"
	tituloVitrine.Font = Enum.Font.GothamBlack
	tituloVitrine.TextSize = 16
	tituloVitrine.TextXAlignment = Enum.TextXAlignment.Left
	tituloVitrine.ZIndex = 4
	tituloVitrine.Parent = vitrine

	local dicaVitrine = Instance.new("TextLabel")
	dicaVitrine.Name = "Dica"
	dicaVitrine.BackgroundTransparency = 1
	dicaVitrine.Position = UDim2.new(0, 14, 0, 28)
	dicaVitrine.Size = UDim2.new(0, 150, 0, 16)
	dicaVitrine.Text = "1 giro grátis a cada 3h"
	dicaVitrine.Font = Enum.Font.GothamBold
	dicaVitrine.TextSize = 11
	dicaVitrine.TextXAlignment = Enum.TextXAlignment.Left
	dicaVitrine.ZIndex = 4
	dicaVitrine.Parent = vitrine

	-- Cinco chips com a porcentagem real de cada fatia.
	local chips = Instance.new("Frame")
	chips.Name = "Chips"
	chips.Position = UDim2.new(0, 170, 0, 40)
	chips.Size = UDim2.new(0, 420, 0, 28)
	chips.BackgroundTransparency = 1
	chips.ZIndex = 4
	chips.Parent = vitrine
	local linhaChips = Instance.new("UIListLayout")
	linhaChips.FillDirection = Enum.FillDirection.Horizontal
	linhaChips.Padding = UDim.new(0, 6)
	linhaChips.Parent = chips
	for indice, fatia in ipairs(RoletaConfig.Fatias) do
		local chip = Instance.new("TextLabel")
		chip.Name = "Chip" .. indice
		chip.Size = UDim2.new(0, 78, 0, 28)
		chip.BackgroundColor3 = fatia.Cor
		chip.Text = fatia.Peso .. "%"
		chip.Font = Enum.Font.GothamBlack
		chip.TextSize = 12
		chip.ZIndex = 5
		chip.Parent = chips
		local cantoChip = Instance.new("UICorner")
		cantoChip.CornerRadius = UDim.new(1, 0)
		cantoChip.Parent = chip
		local bordaChip = Instance.new("UIStroke")
		bordaChip.Color = Color3.fromRGB(15, 15, 20)
		bordaChip.Thickness = 2
		bordaChip.Parent = chip
	end

	local btVitrine = Instance.new("TextButton")
	btVitrine.Name = "AbrirRoleta"
	btVitrine.AnchorPoint = Vector2.new(1, 0.5)
	btVitrine.Position = UDim2.new(1, -12, 0.5, 0)
	btVitrine.Size = UDim2.new(0, 150, 0, 46)
	btVitrine.BackgroundColor3 = Color3.fromRGB(96, 226, 255)
	btVitrine.Text = "ABRIR ROLETA"
	btVitrine.Font = Enum.Font.GothamBlack
	btVitrine.TextSize = 14
	btVitrine.ZIndex = 5
	btVitrine.Parent = vitrine
	local cantoBtVitrine = Instance.new("UICorner")
	cantoBtVitrine.CornerRadius = UDim.new(0, 12)
	cantoBtVitrine.Parent = btVitrine
	local bordaBtVitrine = Instance.new("UIStroke")
	bordaBtVitrine.Color = Color3.fromRGB(15, 15, 20)
	bordaBtVitrine.Thickness = 3
	bordaBtVitrine.Parent = btVitrine
	btVitrine.MouseButton1Click:Connect(function()
		Hud.alternar("Roleta")
	end)

	-- Runas: compra única com Gemas. Magnetica foi removida do config.
	local DESCRICAO_RUNA: { [string]: string } = {
		Sorte = "Chance maior de pets raros",
		Velocidade = "Extração mais rápida",
	}
	for i, chave in ipairs({ "Sorte", "Velocidade" }) do
		local info = Config.Runas[chave]
		if info then
			-- Texto pronto antes do botão: evita comentários dentro da chamada.
			local textoRuna = string.format(
				"%s · Nv 0/%d\n💎 %d Gemas — %s",
				info.Nome,
				info.MaxLevel,
				info.Preco,
				DESCRICAO_RUNA[chave] or ""
			)
			-- Duas linhas de 52 px: conteúdo começa abaixo do título (44).
			-- Duas colunas de ~47%: as duas runas cabem na mesma linha.
			local posRuna = if i == 1 then UDim2.new(0, 14, 0, 126) else UDim2.new(0.5, 6, 0, 126)
			local runa = botao(loja, "Runa_" .. chave, textoRuna, posRuna, function()
				evento:FireServer("Runa", chave)
			end, UDim2.new(0.5, -20, 0, 52))
			-- Texto próprio com quebra: nome, preço e efeito na mesma pílula.
			runa.TextScaled = false
			runa.TextSize = 14
			runa.TextWrapped = true
			runa.TextTruncate = Enum.TextTruncate.None
			local limiteRuna = runa:FindFirstChildOfClass("UITextSizeConstraint")
			if limiteRuna then
				limiteRuna:Destroy()
			end
			local padRuna = Instance.new("UIPadding")
			padRuna.PaddingLeft = UDim.new(0, 8)
			padRuna.PaddingRight = UDim.new(0, 8)
			padRuna.Parent = runa
		end
	end

	-- Game Passes: título logo abaixo das runas, sem faixa vazia.
	-- Seção de poções na vitrine: preço fechado em Gemas, sem sair da Loja.
	rotulo(loja, "TituloPocoes", "- POÇÕES -", UDim2.new(0, 14, 0, 186), UiTheme.Roxo, 14)
	local vitrinePocoes = Instance.new("Frame")
	vitrinePocoes.Name = "PocoesLoja"
	vitrinePocoes.Position = UDim2.new(0, 14, 0, 210)
	vitrinePocoes.Size = UDim2.new(1, -28, 0, 40)
	vitrinePocoes.BackgroundTransparency = 1
	vitrinePocoes.ZIndex = 3
	vitrinePocoes.Parent = loja
	local linhaPocoes = Instance.new("UIListLayout")
	linhaPocoes.FillDirection = Enum.FillDirection.Horizontal
	linhaPocoes.Padding = UDim.new(0, 8)
	linhaPocoes.Parent = vitrinePocoes
	for _, chave in ipairs({ "dano_15", "ouro_15", "vel_15" }) do
		local item = BoostConfig.Itens[chave]
		if item then
			local cardPocao = botao(
				vitrinePocoes,
				"Pocao_" .. chave,
				string.format("%s · %d Gemas", item.Tipo, item.Gemas),
				UDim2.new(0, 0, 0, 0),
				function()
					Hud.alternar("Pocoes")
				end,
				UDim2.new(0, 200, 0, 40),
				UiTheme.Roxo
			)
			-- Botão de poção sem escala automática: 13 px caberia em 40 de altura.
			cardPocao.TextScaled = false
			cardPocao.TextSize = 13
		end
	end
	rotulo(loja, "TituloPasses", "- PASSES -", UDim2.new(0, 14, 0, 254), UiTheme.Dourado, 14)
	local grade = Instance.new("ScrollingFrame")
	grade.Name = "GradePasses"
	-- Grade em 2 colunas: ocupa toda a altura restante da loja.
	grade.Size = UDim2.new(1, -28, 1, -292)
	grade.Position = UDim2.new(0, 14, 0, 282)
	grade.BackgroundColor3 = UiTheme.Cartao
	grade.BackgroundTransparency = 0.05
	grade.BorderSizePixel = 0
	grade.ScrollBarThickness = 6
	-- Canvas automático: cresce com os cards em vez de altura fixa.
	grade.CanvasSize = UDim2.new(0, 0, 0, 0)
	grade.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grade.ScrollingDirection = Enum.ScrollingDirection.Y
	local padGrade = Instance.new("UIPadding")
	padGrade.PaddingTop = UDim.new(0, 8)
	padGrade.Parent = grade
	grade.Parent = loja
	local gradeLayout = Instance.new("UIGridLayout")
	gradeLayout.Name = "Grade"
	gradeLayout.CellSize = UDim2.new(0.5, -16, 0, 56)
	gradeLayout.CellPadding = UDim2.new(0, 10, 0, 4)
	gradeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gradeLayout.Parent = grade
	for i, pass in ipairs(MonetizationConfig.GamePasses) do
		local cartao = Instance.new("Frame")
		cartao.Name = "Pass_" .. pass.Chave
		cartao.Size = UDim2.new(0.5, -16, 0, 56)
		cartao.BackgroundColor3 = Color3.fromRGB(38, 46, 62)
		cartao.BorderSizePixel = 0
		cartao.LayoutOrder = i
		cartao.ZIndex = 2
		cartao.Parent = grade
		local cantoCartao = Instance.new("UICorner")
		cantoCartao.CornerRadius = UDim.new(0, 8)
		cantoCartao.Parent = cartao
		local bordaCartao = Instance.new("UIStroke")
		bordaCartao.Color = UiTheme.Dourado
		-- Passe em destaque tem o filete cheio; os demais ficam discretos.
		bordaCartao.Thickness = if pass.Destaque then 2 else 1.5
		bordaCartao.Transparency = if pass.Destaque then 0 else 0.35
		bordaCartao.Parent = cartao
		-- Nome truncável: nunca invade o preço nem o selo de estado.
		local nomePass = Instance.new("TextLabel")
		nomePass.Name = "Nome"
		nomePass.Size = UDim2.new(1, -180, 0, 20)
		nomePass.Position = UDim2.new(0, 10, 0, 4)
		nomePass.BackgroundTransparency = 1
		nomePass.Text = pass.Nome
		nomePass.TextColor3 = UiTheme.Dourado
		nomePass.TextSize = 16
		nomePass.Font = UiTheme.Corpo
		nomePass.TextXAlignment = Enum.TextXAlignment.Left
		nomePass.TextTruncate = Enum.TextTruncate.AtEnd
		nomePass.ZIndex = 3
		nomePass.Parent = cartao
		-- Preço sempre visível, inclusive depois de adquirir o passe.
		local preco = Instance.new("TextLabel")
		preco.Name = "Preco"
		preco.Size = UDim2.new(0, 72, 0, 20)
		preco.Position = UDim2.new(1, -176, 0, 4)
		preco.BackgroundTransparency = 1
		-- Preço inteiro via Economy: nada de centavos no catálogo.
		preco.Text = Economy.FormatarRobux(pass.Preco)
		preco.TextColor3 = UiTheme.Dourado
		preco.TextSize = 15
		preco.Font = Enum.Font.GothamBold
		preco.TextXAlignment = Enum.TextXAlignment.Right
		preco.ZIndex = 3
		preco.Parent = cartao
		-- Selo fixo à direita: ADQUIRIDO entra sem empurrar nome nem preço.
		local status = Instance.new("TextLabel")
		status.Name = "Status"
		status.Size = UDim2.new(0, 80, 0, 20)
		status.Position = UDim2.new(1, -96, 0, 4)
		status.BackgroundTransparency = 1
		status.Text = ""
		status.TextColor3 = Color3.fromRGB(36, 130, 86)
		status.TextSize = 12
		status.Font = Enum.Font.GothamBold
		status.TextXAlignment = Enum.TextXAlignment.Right
		status.ZIndex = 3
		status.Parent = cartao
		-- Descrição começa abaixo do título, sem colar nas letras do nome.
		local descPass = Instance.new("TextLabel")
		descPass.Name = "Descricao"
		descPass.Size = UDim2.new(1, -20, 0, 28)
		descPass.Position = UDim2.new(0, 10, 0, 24)
		descPass.BackgroundTransparency = 1
		descPass.Text = pass.Descricao
		-- Branco 0.85: legível sobre o card escuro sem competir com o nome.
		descPass.TextColor3 = Color3.fromRGB(217, 217, 217)
		descPass.TextSize = 12
		descPass.Font = UiTheme.Corpo
		descPass.TextXAlignment = Enum.TextXAlignment.Left
		descPass.TextYAlignment = Enum.TextYAlignment.Top
		-- Duas linhas: a descrição quebra sozinha em vez de vazar o card.
		descPass.TextWrapped = true
		descPass.ZIndex = 3
		descPass.Parent = cartao
		-- Botão invisível por cima: o card inteiro responde ao clique.
		local comprar = Instance.new("TextButton")
		comprar.Name = "Comprar"
		comprar.Size = UDim2.new(1, 0, 1, 0)
		comprar.BackgroundTransparency = 1
		comprar.Text = ""
		comprar.ZIndex = 4
		comprar.Parent = cartao
		comprar.MouseButton1Click:Connect(function()
			if pass.GamePassId > 0 then
				monetCmd:FireServer("Comprar", pass.Chave)
			else
				Hud.aviso("Passe " .. pass.Nome .. " ainda sem ID - em breve")
			end
		end)
	end

	-- Altar de Rebirth: requisitos, recompensa e comparação vêm do Economy.
	local rebirth = janela("JanelaRebirth", UDim2.fromScale(0.64, 0.68))
	local tituloRebirth =
		rotulo(rebirth, "Titulo", "ALTAR DE REBIRTH (Atual: R0)", UDim2.new(0, 16, 0.04, 0), UiTheme.Dourado, 16)
	tituloRebirth.Size = UDim2.new(1, -64, 0, 24)
	rotulo(rebirth, "ReqNivel", "Nível: 0 / 10", UDim2.new(0, 16, 0.16, 0), nil, 16)
	rotulo(rebirth, "ReqOuro", "Ouro: 0 / 10.000", UDim2.new(0, 16, 0.25, 0), nil, 16)
	rotulo(rebirth, "Comparacao", "x1,00 >> x1,50", UDim2.new(0, 16, 0.34, 0), UiTheme.Ciano, 17)
	rotulo(rebirth, "Bonus", "+0,50x permanente e +10 Gemas", UDim2.new(0, 16, 0.43, 0), UiTheme.Verde, 15)
	local faltaRebirth = rotulo(rebirth, "Falta", "", UDim2.new(0, 16, 0.54, 0), nil, 12)
	faltaRebirth.Size = UDim2.new(1, -32, 0, 48)
	faltaRebirth.TextWrapped = true
	-- Dica fixa: o rebirth sempre zera o nível, nunca os bens permanentes.
	local avisoRebirth = rotulo(
		rebirth,
		"AvisoRebirth",
		"Seu nível volta ao 1; pets, runas e passes permanecem.",
		UDim2.new(0, 16, 0.70, 0),
		nil,
		12
	)
	avisoRebirth.Size = UDim2.new(1, -32, 0, 32)
	avisoRebirth.TextWrapped = true
	botao(rebirth, "BtRebirth", "REBIRTH", UDim2.new(0, 10, 1, -58), function()
		evento:FireServer("Rebirth")
	end, UDim2.new(1, -20, 0, 46), UiTheme.Roxo)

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
		ajustarTexto(txt, 11, 15)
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

	-- Admin: painel só visível com EhAdmin; campos montados do AdminConfig.
	local admin = janela("JanelaAdmin", UDim2.fromScale(0.74, 0.80))
	-- Teto de tamanho: 900 de largura deixa o ✕ fora da PlayerList nativa.
	local limiteAdmin = Instance.new("UISizeConstraint")
	limiteAdmin.MaxSize = Vector2.new(900, 560)
	limiteAdmin.MinSize = Vector2.new(420, 300)
	limiteAdmin.Parent = admin
	local tituloAdmin = rotulo(admin, "TituloAdmin", "PAINEL DE ADMIN", UDim2.new(0, 14, 0, 8), UiTheme.Dourado, 16)
	tituloAdmin.Size = UDim2.new(1, -64, 0, 24)
	local conteudoAdmin = Instance.new("Frame")
	conteudoAdmin.Name = "Conteudo"
	-- Termina 34 px acima do rodapé: o "Resultado" não cobre o último comando.
	conteudoAdmin.Size = UDim2.new(1, -24, 1, -112)
	conteudoAdmin.Position = UDim2.new(0, 12, 0, 78)
	conteudoAdmin.BackgroundTransparency = 1
	conteudoAdmin.Parent = admin
	local paginas: { [string]: ScrollingFrame } = {}
	for i, aba in ipairs(AdminConfig.Abas) do
		local btAba = botao(admin, "Aba_" .. aba.Id, aba.Titulo, UDim2.new(0.25 * (i - 1), 14, 0, 38), function()
			Hud.mostrarAbaAdmin(aba.Id)
		end, UDim2.new(0.25, -18, 0, 30), Color3.fromRGB(70, 78, 92))
		-- Nome longo ("Gerenciar Whitelist") cabe encolhendo o texto.
		btAba.TextScaled = true
		btAba.TextWrapped = false
		local limiteAba = btAba:FindFirstChildOfClass("UITextSizeConstraint")
		if limiteAba then
			limiteAba.MinTextSize = 10
			limiteAba.MaxTextSize = 16
		end
		local pagina = Instance.new("ScrollingFrame")
		pagina.Name = "Pagina_" .. aba.Id
		pagina.Size = UDim2.new(1, 0, 1, 0)
		pagina.BackgroundTransparency = 1
		pagina.BorderSizePixel = 0
		-- Barra grossa: o polegar não encosta mais nos botões "Executar".
		pagina.ScrollBarThickness = 12
		-- Reserva a faixa da barra: os cartões nunca deslizam por baixo do polegar.
		pagina.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
		pagina.ClipsDescendants = true
		pagina.CanvasSize = UDim2.new(0, 0, 0, 0)
		pagina.AutomaticCanvasSize = Enum.AutomaticSize.Y
		pagina.ScrollingDirection = Enum.ScrollingDirection.Y
		pagina.Visible = aba.Id == "jogador"
		pagina.Parent = conteudoAdmin
		-- Respiro interno: cartões não colam na borda nem na barra de rolagem.
		local padPagina = Instance.new("UIPadding")
		padPagina.PaddingTop = UDim.new(0, 4)
		padPagina.PaddingBottom = UDim.new(0, 8)
		padPagina.PaddingLeft = UDim.new(0, 2)
		padPagina.PaddingRight = UDim.new(0, 14)
		padPagina.Parent = pagina
		local pilha = Instance.new("UIListLayout")
		pilha.Padding = UDim.new(0, 6)
		pilha.SortOrder = Enum.SortOrder.LayoutOrder
		pilha.Parent = pagina
		paginas[aba.Id] = pagina
	end
	local ordemAdmin = 0
	for _, cmd in ipairs(AdminConfig.Comandos) do
		local pagina = paginas[cmd.Aba]
		if pagina then
			ordemAdmin += 1
			local cartao = Instance.new("Frame")
			cartao.Name = "Cmd_" .. cmd.Nome
			cartao.Size = UDim2.new(1, -8, 0, 30 + #cmd.Argumentos * 30)
			cartao.BackgroundColor3 = UiTheme.Cartao
			cartao.BackgroundTransparency = 0.25
			cartao.BorderSizePixel = 0
			cartao.LayoutOrder = ordemAdmin
			cartao.Parent = pagina
			local canto = Instance.new("UICorner")
			canto.CornerRadius = UDim.new(0, 8)
			canto.Parent = cartao
			local tituloCmd = Instance.new("TextLabel")
			tituloCmd.Name = "Titulo"
			tituloCmd.Size = UDim2.new(1, -96, 0, 22)
			tituloCmd.Position = UDim2.new(0, 8, 0, 2)
			tituloCmd.BackgroundTransparency = 1
			tituloCmd.Text = cmd.Nome .. " — " .. cmd.Descricao
			tituloCmd.TextColor3 = UiTheme.Dourado
			tituloCmd.TextSize = 12
			tituloCmd.Font = UiTheme.Corpo
			tituloCmd.TextXAlignment = Enum.TextXAlignment.Left
			tituloCmd.TextTruncate = Enum.TextTruncate.AtEnd
			tituloCmd.Parent = cartao
			local campos: { [string]: TextBox } = {}
			for j, arg in ipairs(cmd.Argumentos) do
				local caixa = Instance.new("TextBox")
				caixa.Name = "Arg_" .. arg.Nome
				caixa.Size = UDim2.new(1, -96, 0, 24)
				caixa.Position = UDim2.new(0, 8, 0, 24 + (j - 1) * 28)
				caixa.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
				caixa.Text = ""
				caixa.PlaceholderText = arg.Nome .. (if arg.Obrigatorio then " *" else "")
				caixa.PlaceholderColor3 = Color3.fromRGB(140, 150, 166)
				caixa.TextColor3 = Color3.new(1, 1, 1)
				caixa.TextSize = 13
				caixa.Font = UiTheme.Corpo
				caixa.TextXAlignment = Enum.TextXAlignment.Left
				caixa.ClearTextOnFocus = false
				caixa.Parent = cartao
				local cantoCaixa = Instance.new("UICorner")
				cantoCaixa.CornerRadius = UDim.new(0, 6)
				cantoCaixa.Parent = caixa
				local padCaixa = Instance.new("UIPadding")
				padCaixa.PaddingLeft = UDim.new(0, 8)
				padCaixa.Parent = caixa
				campos[arg.Nome] = caixa
			end
			botao(cartao, "Executar", "Executar", UDim2.new(1, -84, 0, 4), function()
				local args: { [string]: any } = {}
				for _, arg in ipairs(cmd.Argumentos) do
					local caixa = campos[arg.Nome]
					local texto = if caixa then caixa.Text else ""
					texto = string.gsub(texto, "^%s*(.-)%s*$", "%1")
					if texto == "" then
						if arg.Obrigatorio then
							Hud.aviso("Preencha " .. arg.Nome .. " em " .. cmd.Nome)
							return
						end
					elseif arg.Tipo == "Numero" or arg.Tipo == "Zona" or arg.Tipo == "UserId" then
						args[arg.Nome] = tonumber(texto) or texto
					elseif arg.Tipo == "Booleano" then
						args[arg.Nome] = texto == "true" or texto == "1" or texto == "sim"
					else
						args[arg.Nome] = texto
					end
				end
				evento:FireServer("AdminComando", cmd.Nome, args)
			end, UDim2.new(0, 76, 0, 22), UiTheme.Verde)
		end
	end
	-- Respiro no fim de cada página: o 11º comando nunca cola na dobra.
	for _, pagina in paginas do
		local espaco = Instance.new("Frame")
		espaco.Name = "EspacoFim"
		espaco.Size = UDim2.new(1, 0, 0, 14)
		espaco.BackgroundTransparency = 1
		espaco.BorderSizePixel = 0
		espaco.LayoutOrder = 9999
		espaco.Parent = pagina
	end
	-- Aba inicial (esmeralda + negrito) pintada já no primeiro frame.
	Hud.mostrarAbaAdmin(AdminConfig.Abas[1].Id)
	local resultadoAdmin = rotulo(admin, "Resultado", "", UDim2.new(0, 14, 1, -30), UiTheme.Verde, 12)
	resultadoAdmin.Size = UDim2.new(1, -28, 0, 20)

	-- Presentes por tempo online: cards com recompensa exata e cronômetro vivo.
	local presentes = janela("JanelaPresentes", UDim2.new(0, 500, 0, 400))
	local tituloPresentes =
		rotulo(presentes, "TituloPresentes", "PRESENTES DE SESSÃO", UDim2.new(0, 14, 0, 10), UiTheme.Dourado, 16)
	tituloPresentes.Size = UDim2.new(1, -64, 0, 24)
	local listaPresentes = Instance.new("ScrollingFrame")
	listaPresentes.Name = "Lista"
	listaPresentes.Size = UDim2.new(1, -20, 1, -56)
	listaPresentes.Position = UDim2.new(0, 10, 0, 44)
	listaPresentes.BackgroundTransparency = 1
	listaPresentes.BorderSizePixel = 0
	listaPresentes.ScrollBarThickness = 4
	-- Canvas automático: a grade 2×3 cresce sozinha.
	listaPresentes.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaPresentes.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listaPresentes.ScrollingDirection = Enum.ScrollingDirection.Y
	listaPresentes.Parent = presentes
	local gradePresentes = Instance.new("UIGridLayout")
	gradePresentes.CellSize = UDim2.new(0.5, -6, 0, 96)
	gradePresentes.CellPadding = UDim2.new(0, 10, 0, 10)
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
		Color3.fromRGB(150, 158, 172),
		11
	)
	rodapeCodigos.Size = UDim2.new(1, -28, 0, 16)

	-- ===== Hub de Códigos & Prêmios (v2.3.0) =====
	-- Card cartoon: papel creme, contorno grosso escuro, X vermelho e CTA ciano.
	local hub = Instance.new("Frame")
	hub.Name = "JanelaCodigosHub"
	hub.AnchorPoint = Vector2.new(0.5, 0.5)
	hub.Position = UDim2.fromScale(0.5, 0.5)
	hub.Size = UDim2.new(0, 470, 0, 404)
	hub.BackgroundColor3 = Color3.fromRGB(250, 247, 238)
	hub.BorderSizePixel = 0
	hub.Visible = false
	hub.ZIndex = 10
	hub.Parent = gui

	local cantoHub = Instance.new("UICorner")
	cantoHub.CornerRadius = UDim.new(0, 24)
	cantoHub.Parent = hub
	local bordaHub = Instance.new("UIStroke")
	bordaHub.Color = Color3.fromRGB(30, 34, 46)
	bordaHub.Thickness = 4
	bordaHub.Parent = hub
	-- Sombra dura deslocada: profundidade "adesivo" do estilo arcade.
	local sombraHub = Instance.new("Frame")
	sombraHub.Name = "Sombra"
	sombraHub.Size = UDim2.new(1, 0, 1, 0)
	sombraHub.Position = UDim2.new(0, 9, 0, 10)
	sombraHub.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
	sombraHub.BackgroundTransparency = 0.45
	sombraHub.BorderSizePixel = 0
	sombraHub.ZIndex = 9
	sombraHub.Parent = hub
	local cantoSombra = Instance.new("UICorner")
	cantoSombra.CornerRadius = UDim.new(0, 24)
	cantoSombra.Parent = sombraHub

	local tituloHub = Instance.new("TextLabel")
	tituloHub.Name = "Titulo"
	tituloHub.Size = UDim2.new(1, -90, 0, 40)
	tituloHub.Position = UDim2.new(0, 45, 0, 26)
	tituloHub.BackgroundTransparency = 1
	tituloHub.Text = "RESGATAR CÓDIGOS"
	tituloHub.TextColor3 = Color3.fromRGB(28, 32, 44)
	tituloHub.Font = Enum.Font.GothamBlack
	tituloHub.TextSize = 26
	tituloHub.ZIndex = 20
	tituloHub.TextStrokeColor3 = Color3.new(1, 1, 1)
	tituloHub.TextStrokeTransparency = 0.65
	tituloHub.Parent = hub
	local subtituloHub = Instance.new("TextLabel")
	subtituloHub.Size = UDim2.new(1, -90, 0, 20)
	subtituloHub.Position = UDim2.new(0, 45, 0, 66)
	subtituloHub.BackgroundTransparency = 1
	subtituloHub.Text = "Prêmios de lançamento e bônus da comunidade"
	subtituloHub.TextColor3 = Color3.fromRGB(120, 124, 138)
	subtituloHub.Font = Enum.Font.GothamMedium
	subtituloHub.TextSize = 13
	subtituloHub.ZIndex = 20
	subtituloHub.Parent = hub

	-- X vermelho com "sombra" inferior: fecha pelo estado central do Hud.
	local fecharHub = Instance.new("TextButton")
	fecharHub.Name = "Fechar"
	fecharHub.AnchorPoint = Vector2.new(1, 0)
	fecharHub.Position = UDim2.new(1, -16, 0, 16)
	fecharHub.Size = UDim2.new(0, 44, 0, 44)
	fecharHub.BackgroundColor3 = Color3.fromRGB(245, 66, 86)
	fecharHub.Text = "X"
	fecharHub.TextColor3 = Color3.new(1, 1, 1)
	fecharHub.Font = Enum.Font.GothamBlack
	fecharHub.TextSize = 24
	fecharHub.BorderSizePixel = 0
	fecharHub.AutoButtonColor = true
	fecharHub.ZIndex = 13
	fecharHub.Parent = hub
	local cantoFecharHub = Instance.new("UICorner")
	cantoFecharHub.CornerRadius = UDim.new(0, 12)
	cantoFecharHub.Parent = fecharHub
	local bordaFecharHub = Instance.new("UIStroke")
	bordaFecharHub.Color = Color3.fromRGB(30, 34, 46)
	bordaFecharHub.Thickness = 3
	bordaFecharHub.Parent = fecharHub
	fecharHub.MouseButton1Click:Connect(function()
		Hud.alternar("")
	end)

	-- Campo pílula: fundo cinza-claro e contorno escuro de 2 px.
	local campo = Instance.new("TextBox")
	campo.Name = "Campo"
	campo.AnchorPoint = Vector2.new(0.5, 0)
	campo.Position = UDim2.new(0.5, 0, 0, 104)
	campo.Size = UDim2.new(0, 380, 0, 50)
	campo.BackgroundColor3 = Color3.fromRGB(34, 38, 50)
	campo.Text = ""
	campo.PlaceholderText = "Digite seu código..."
	campo.PlaceholderColor3 = Color3.fromRGB(150, 152, 162)
	campo.TextColor3 = Color3.fromRGB(34, 38, 50)
	campo.TextSize = 20
	campo.Font = Enum.Font.GothamBold
	campo.ClearTextOnFocus = false
	campo.ZIndex = 12
	campo.Parent = hub
	local cantoCampo = Instance.new("UICorner")
	cantoCampo.CornerRadius = UDim.new(1, 0)
	cantoCampo.Parent = campo
	local bordaCampo = Instance.new("UIStroke")
	bordaCampo.Color = Color3.fromRGB(34, 38, 50)
	bordaCampo.Thickness = 2
	bordaCampo.Parent = campo
	local padCampo = Instance.new("UIPadding")
	padCampo.PaddingLeft = UDim.new(0, 18)
	padCampo.PaddingRight = UDim.new(0, 18)
	padCampo.Parent = campo

	-- CTA ciano: profundidade escura embaixo e afundamento ao clicar.
	local btHub = Instance.new("TextButton")
	btHub.Name = "Resgatar"
	btHub.AnchorPoint = Vector2.new(0.5, 0)
	btHub.Position = UDim2.new(0.5, 0, 0, 174)
	btHub.Size = UDim2.new(0, 250, 0, 56)
	btHub.BackgroundTransparency = 1
	btHub.Text = "RESGATAR!"
	btHub.TextColor3 = Color3.new(1, 1, 1)
	btHub.Font = Enum.Font.GothamBlack
	btHub.TextSize = 25
	btHub.ZIndex = 13
	btHub.Parent = hub
	local profundidade = Instance.new("Frame")
	profundidade.Name = "Profundidade"
	profundidade.Size = UDim2.new(1, 0, 1, -4)
	profundidade.Position = UDim2.new(0, 0, 0, 7)
	profundidade.BackgroundColor3 = Color3.fromRGB(20, 112, 150)
	profundidade.BorderSizePixel = 0
	profundidade.ZIndex = 11
	profundidade.Parent = btHub
	local cantoProf = Instance.new("UICorner")
	cantoProf.CornerRadius = UDim.new(0, 15)
	cantoProf.Parent = profundidade
	local fundoBt = Instance.new("Frame")
	fundoBt.Name = "Fundo"
	fundoBt.Size = UDim2.new(1, 0, 1, 0)
	fundoBt.BackgroundColor3 = Color3.fromRGB(96, 236, 255)
	fundoBt.BorderSizePixel = 0
	fundoBt.ZIndex = 12
	fundoBt.Parent = btHub
	local cantoBt = Instance.new("UICorner")
	cantoBt.CornerRadius = UDim.new(0, 15)
	cantoBt.Parent = fundoBt
	local gradienteBt = Instance.new("UIGradient")
	gradienteBt.Rotation = 90
	gradienteBt.Color = ColorSequence.new(Color3.fromRGB(150, 250, 255), Color3.fromRGB(40, 186, 226))
	gradienteBt.Parent = fundoBt
	local bordaBt = Instance.new("UIStroke")
	bordaBt.Color = Color3.fromRGB(24, 86, 112)
	bordaBt.Thickness = 3
	bordaBt.ZIndex = 12
	bordaBt.Parent = btHub
	local contornoTexto = Instance.new("UIStroke")
	contornoTexto.Color = Color3.fromRGB(18, 78, 100)
	contornoTexto.Thickness = 2
	contornoTexto.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	contornoTexto.Parent = btHub

	local statusHub = Instance.new("TextLabel")
	statusHub.Name = "Status"
	statusHub.AnchorPoint = Vector2.new(0.5, 0)
	statusHub.Position = UDim2.new(0.5, 0, 0, 240)
	statusHub.Size = UDim2.new(0, 400, 0, 22)
	statusHub.BackgroundTransparency = 1
	statusHub.Text = "Cada código vale uma vez por conta."
	statusHub.TextColor3 = Color3.fromRGB(120, 124, 138)
	statusHub.Font = Enum.Font.GothamMedium
	statusHub.TextSize = 13
	statusHub.ZIndex = 12
	statusHub.Parent = hub

	-- Progresso: quantos códigos já foram resgatados nesta conta.
	local painelProgresso = Instance.new("Frame")
	painelProgresso.Name = "Progresso"
	painelProgresso.AnchorPoint = Vector2.new(0.5, 0)
	painelProgresso.Position = UDim2.new(0.5, 0, 0, 278)
	painelProgresso.Size = UDim2.new(0, 380, 0, 76)
	painelProgresso.BackgroundColor3 = Color3.fromRGB(238, 235, 226)
	painelProgresso.BorderSizePixel = 0
	painelProgresso.ZIndex = 12
	painelProgresso.Parent = hub
	local cantoProg = Instance.new("UICorner")
	cantoProg.CornerRadius = UDim.new(0, 16)
	cantoProg.Parent = painelProgresso
	local bordaProg = Instance.new("UIStroke")
	bordaProg.Color = Color3.fromRGB(198, 194, 184)
	bordaProg.Thickness = 2
	bordaProg.Parent = painelProgresso
	local rotuloProg = Instance.new("TextLabel")
	rotuloProg.Size = UDim2.new(1, -28, 0, 18)
	rotuloProg.Position = UDim2.new(0, 14, 0, 10)
	rotuloProg.BackgroundTransparency = 1
	rotuloProg.Text = "CÓDIGOS RESGATADOS"
	rotuloProg.TextColor3 = Color3.fromRGB(96, 100, 116)
	rotuloProg.Font = Enum.Font.GothamBold
	rotuloProg.TextSize = 12
	rotuloProg.TextXAlignment = Enum.TextXAlignment.Left
	rotuloProg.ZIndex = 13
	rotuloProg.Parent = painelProgresso
	local contagemProg = Instance.new("TextLabel")
	contagemProg.Name = "Contagem"
	contagemProg.Size = UDim2.new(1, -28, 0, 18)
	contagemProg.Position = UDim2.new(0, 14, 0, 10)
	contagemProg.BackgroundTransparency = 1
	contagemProg.Text = "0 / 0"
	contagemProg.TextColor3 = Color3.fromRGB(40, 150, 186)
	contagemProg.Font = Enum.Font.GothamBlack
	contagemProg.TextSize = 13
	contagemProg.TextXAlignment = Enum.TextXAlignment.Right
	contagemProg.ZIndex = 13
	contagemProg.Parent = painelProgresso
	local fundoBarraCod = Instance.new("Frame")
	fundoBarraCod.Size = UDim2.new(1, -28, 0, 10)
	fundoBarraCod.Position = UDim2.new(0, 14, 0, 38)
	fundoBarraCod.BackgroundColor3 = Color3.fromRGB(212, 208, 198)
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
	barraCod.BackgroundColor3 = Color3.fromRGB(96, 236, 255)
	barraCod.BorderSizePixel = 0
	barraCod.ZIndex = 14
	barraCod.Parent = fundoBarraCod
	local cantoFillCod = Instance.new("UICorner")
	cantoFillCod.CornerRadius = UDim.new(1, 0)
	cantoFillCod.Parent = barraCod

	local dicaHub = Instance.new("TextLabel")
	dicaHub.Size = UDim2.new(1, -60, 0, 18)
	dicaHub.Position = UDim2.new(0, 30, 0, 368)
	dicaHub.BackgroundTransparency = 1
	dicaHub.Text = "Siga @AetherForge nas redes para novos códigos"
	dicaHub.TextColor3 = Color3.fromRGB(150, 152, 162)
	dicaHub.Font = Enum.Font.Gotham
	dicaHub.TextSize = 12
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
		statusHub.TextColor3 = Color3.fromRGB(120, 124, 138)
		-- Afunda 5 px e volta: peso físico do botão arcade.
		TweenService:Create(btHub, TweenInfo.new(0.08), { Position = UDim2.new(0.5, 0, 0, 179) }):Play()
		task.delay(0.1, function()
			if btHub.Parent then
				TweenService:Create(btHub, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Position = UDim2.new(0.5, 0, 0, 174),
				}):Play()
			end
		end)
		evento:FireServer("Codigo", texto)
		-- Rede lenta não deixa o botão travado para sempre.
		task.delay(4, function()
			hubOcupado = false
		end)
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
				evento:FireServer("ActivateBoostPotion", id)
			end)
		end
	end

	-- Estado central -> selos e frascos; relógio próprio de 1 Hz.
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
					selo.Text = string.format(
						"%s +%d%% · %d:%02d",
						tipo,
						math.floor((mult - 1) * 100),
						resta // 60,
						resta % 60
					)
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
						"Usar · %s +%d%% · %d min   (x%d)",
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
		while pocoes.Parent do
			task.wait(1)
			atualizarPocoes()
		end
	end)

	-- ESC fecha qualquer modal aberto e limpa o estado atual.
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape then
			-- Estado central: esconde janelas e o escurecimento de uma vez.
			Hud.alternar("")
		end
	end)

	-- Camadas explícitas (ZIndexBehavior Global): HUD (2) < escurecimento (5)
	-- < janela (10) < conteúdo (11+). O X é o último a receber clique.
	local function subirConteudo(d: Instance)
		if d:IsA("ScrollingFrame") and d.BackgroundTransparency > 0.05 then
			d.BackgroundTransparency = 0.05
		end
		if d:IsA("GuiObject") and d.ZIndex < 11 then
			d.ZIndex = 11
		end
	end
	-- Estático: +10 preserva a ordem relativa (texto acima do Fundo do botão).
	local function deslocarConteudo(d: Instance)
		if d:IsA("ScrollingFrame") and d.BackgroundTransparency > 0.05 then
			d.BackgroundTransparency = 0.05
		end
		if d:IsA("GuiObject") then
			d.ZIndex = math.max(11, d.ZIndex + 10)
		end
	end
	-- Configurações: preferências persistentes no perfil + versão do jogo.
	local config = janela("JanelaConfig", UDim2.new(0, 380, 0, 340))
	local tituloConfig = Instance.new("TextLabel")
	tituloConfig.Name = "TituloConfig"
	tituloConfig.BackgroundTransparency = 1
	tituloConfig.Position = UDim2.new(0, 20, 0, 20)
	tituloConfig.Size = UDim2.new(1, -60, 0, 30)
	tituloConfig.Text = "CONFIGURAÇÕES"
	tituloConfig.Font = Enum.Font.GothamBlack
	tituloConfig.TextSize = 22
	tituloConfig.TextXAlignment = Enum.TextXAlignment.Left
	tituloConfig.Parent = config
	-- Um botão por preferência: alterna local, avisa o servidor e salva no perfil.
	local function botaoPreferencia(
		chave: string,
		rotuloLigado: string,
		rotuloDesligado: string,
		posY: number
	): TextButton
		local texto = if Preferencias[chave] then rotuloLigado else rotuloDesligado
		local b: TextButton = nil :: any
		b = botao(config, "Bt" .. chave, texto, UDim2.new(0, 20, 0, posY), function()
			local ligadoAgora = Preferencias.alternar(chave)
			b.Text = if ligadoAgora then rotuloLigado else rotuloDesligado
			evento:FireServer("Preferencias", Preferencias.snapshot())
		end, UDim2.new(1, -40, 0, 42), UiTheme.Roxo)
		return b
	end
	local btSom = botaoPreferencia("Som", "Sons da interface: Ligados", "Sons da interface: Desligados", 70)
	botaoPreferencia("Popups", "Pop-ups de dano: Ligados", "Pop-ups de dano: Desligados", 118)
	botaoPreferencia("Guia", "Guia no HUD: Ligado", "Guia no HUD: Desligado", 166)
	btSom.TextSize = 13
	local versaoConfig = Instance.new("TextLabel")
	versaoConfig.Name = "Versao"
	versaoConfig.BackgroundTransparency = 1
	versaoConfig.Position = UDim2.new(0, 20, 0, 222)
	versaoConfig.Size = UDim2.new(1, -40, 0, 20)
	versaoConfig.Text = "Aether Forge · v" .. Config.Versao
	versaoConfig.Font = UiTheme.Corpo
	versaoConfig.TextSize = 14
	versaoConfig.TextXAlignment = Enum.TextXAlignment.Left
	versaoConfig.Parent = config
	local dicaConfig = Instance.new("TextLabel")
	dicaConfig.Name = "Dica"
	dicaConfig.BackgroundTransparency = 1
	dicaConfig.Position = UDim2.new(0, 20, 0, 248)
	dicaConfig.Size = UDim2.new(1, -40, 0, 40)
	dicaConfig.Text = "Preferências salvas no seu perfil: valem em qualquer servidor."
	dicaConfig.Font = UiTheme.Corpo
	dicaConfig.TextSize = 13
	dicaConfig.TextWrapped = true
	dicaConfig.TextXAlignment = Enum.TextXAlignment.Left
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
				fechar.ZIndex = 12
			end
		end
	end

	-- Último passo: nenhum texto fica sem contorno.
	aplicarContornos(gui)
	-- Guia discreto do objetivo atual: retenção nos primeiros minutos.
	local guiaObjetivo = rotulo(gui, "GuiaObjetivo", "", UDim2.new(0.5, -230, 0, 94), Color3.new(1, 1, 1), 13)
	guiaObjetivo.Size = UDim2.new(0, 460, 0, 20)
	guiaObjetivo.TextXAlignment = Enum.TextXAlignment.Center
	guiaObjetivo.ZIndex = 4

	-- Buffs ativos fora do modal: o jogador vê o que está valendo na hora.
	local chipsBuffs = Instance.new("Frame")
	chipsBuffs.Name = "ChipsBuffs"
	chipsBuffs.AnchorPoint = Vector2.new(0.5, 0)
	chipsBuffs.Position = UDim2.new(0.5, 0, 0, 118)
	chipsBuffs.Size = UDim2.new(0, 600, 0, 24)
	chipsBuffs.BackgroundTransparency = 1
	chipsBuffs.ZIndex = 4
	chipsBuffs.Parent = gui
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
		chip.Size = UDim2.new(0, 168, 0, 22)
		chip.BackgroundColor3 = CORES_BUFF[tipo] or Color3.fromRGB(90, 96, 112)
		chip.BackgroundTransparency = 0.12
		chip.Text = ""
		chip.Font = Enum.Font.GothamBold
		chip.TextSize = 12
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
		-- Acima da hotbar (termina em -132), abaixo das janelas modais (10).
		aviso.Position = UDim2.new(0.5, -300, 1, -158)
		aviso.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
		aviso.BackgroundTransparency = 0.25
		aviso.BorderSizePixel = 0
		aviso.ZIndex = 6
		aviso.Parent = gui
		avisoExtrator = aviso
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
		textoAviso.Parent = aviso
		ajustarTexto(textoAviso, 12, 18)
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
		-- Pulso 3x e some em ~2,5 s, sem RenderStepped.
		task.spawn(function()
			for _ = 1, 3 do
				if not aviso.Parent then
					return
				end
				TweenService:Create(aviso, TweenInfo.new(0.12), { BackgroundTransparency = 0.05 }):Play()
				TweenService:Create(borda, TweenInfo.new(0.12), { Transparency = 0 }):Play()
				task.wait(0.15)
				TweenService:Create(aviso, TweenInfo.new(0.12), { BackgroundTransparency = 0.3 }):Play()
				TweenService:Create(borda, TweenInfo.new(0.12), { Transparency = 0.45 }):Play()
				task.wait(0.1)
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

	-- Relógio do HUD: presentes, baú VIP, virada diária e estado do admin, 1 Hz.
	task.spawn(function()
		while true do
			task.wait(1)
			atualizarPresentes()
			atualizarBadgePresentes()
			atualizarBauVip()
			atualizarViraEm()
			atualizarAdmin()
			-- Roleta: selo GRÁTIS e relógio do próximo presente na coluna de ações.
			local gratisEm = tonumber(estadoAtual.RoletaGratisEm) or 0
			seloGratis.Visible = os.time() >= gratisEm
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
					btTempoAtual.Text = "Tempo"
				else
					btTempoAtual.Text =
						string.format("⏱ %02d:%02d", math.floor(restante / 60), math.floor(restante % 60))
				end
			end
			-- Reforço do padrão global: cores dinâmicas voltam ao branco puro.
			for _, d in ipairs(gui:GetDescendants()) do
				if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
					(d :: any).TextColor3 = Color3.fromRGB(255, 255, 255)
				end
			end

			-- Chips dos buffs ativos: o mesmo dado do modal, sempre visível.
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
					chip.Text = string.format(
						"%s +%d%% · %d:%02d",
						tipo,
						math.floor((mult - 1) * 100),
						resta // 60,
						resta % 60
					)
				end
			end
			-- Guia do objetivo: uma linha curta, na ordem real de progressão.
			guiaObjetivo.Visible = Preferencias.Guia
			local frag = tonumber(estadoAtual.Fragmentos) or 0
			local cap = tonumber(estadoAtual.Capacidade) or 200
			local ouro = tonumber(estadoAtual.Ouro) or 0
			-- Inventário de Pets vem por chave: soma as quantidades para o guia.
			local petsTotal = 0
			local inventarioGuia = estadoAtual.InventarioPets
			if type(inventarioGuia) == "table" then
				for _, quantidade in pairs(inventarioGuia) do
					petsTotal += tonumber(quantidade) or 0
				end
			end
			local nivelAtual = tonumber(estadoAtual.Nivel) or 1
			local rebirths = tonumber(estadoAtual.Rebirths) or 0
			if cap > 0 and frag >= cap * 0.9 then
				guiaObjetivo.Text = "GUIA · Mochila cheia: venda na Forja"
			elseif frag > 0 then
				guiaObjetivo.Text = "GUIA · Venda os fragmentos na Forja"
			elseif petsTotal == 0 and ouro >= 100 then
				guiaObjetivo.Text = "GUIA · Abra um Ovo para ganhar seu primeiro Pet"
			elseif ouro >= 800 then
				guiaObjetivo.Text = "GUIA · Melhore o Extrator na Bancada de Gear"
			elseif nivelAtual >= 10 then
				guiaObjetivo.Text = "GUIA · Rebirth liberado: suba no Altar de Rebirth"
			elseif rebirths == 0 and ouro >= 8000 then
				guiaObjetivo.Text = "GUIA · Guarde ouro para a próxima zona"
			else
				guiaObjetivo.Text = "GUIA · Extraia cristais com o Extrator"
			end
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
		botaoVenda.Text = rotuloVenda()
		botaoVenda.TextColor3 = Color3.new(1, 1, 1)
	end
	local loja = gui:FindFirstChild("JanelaLoja")
	local grade = loja and loja:FindFirstChild("GradePasses")
	if grade then
		for _, pass in ipairs(MonetizationConfig.GamePasses) do
			local cartao = grade:FindFirstChild("Pass_" .. pass.Chave)
			if cartao and cartao:IsA("Frame") then
				local dono = passesOwned[pass.Chave] == true
				-- Fundo levemente esverdeado: preço e descrição continuam legíveis.
				cartao.BackgroundColor3 = if dono then Color3.fromRGB(22, 50, 39) else Color3.fromRGB(38, 46, 62)
				-- Filete esmeralda só no passe adquirido; dourado nos demais.
				local borda = cartao:FindFirstChildOfClass("UIStroke")
				if borda then
					borda.Color = if dono then Color3.fromRGB(36, 130, 86) else UiTheme.Dourado
					borda.Transparency = if dono then 0 else 0.35
				end
				-- Selo separado: o nome e o preço nunca são substituídos.
				local status = cartao:FindFirstChild("Status")
				if status and status:IsA("TextLabel") then
					status.Text = if dono then "ADQUIRIDO" else ""
				end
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
	local est = workspace:FindFirstChild("AetherForge")
	local estacoes = est and est:FindFirstChild("Estacoes")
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
local function vigiarEstacao(nomeJanela: string)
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
local function ocultarRebirth(ocultar: boolean)
	if not gui then
		return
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
	-- A roleta vive em um ScreenGui próprio; abrir/fechar acompanha o estado.
	local alvoNome = if janelaAtual == nome then "" else nome
	if alvoNome == "Roleta" then
		RoletaController.abrir()
	else
		RoletaController.fechar()
	end
	local antes = janelaAtual
	janelaAtual = if janelaAtual == nome then "" else nome
	if janelaAtual ~= antes then
		Sons.tocar(if janelaAtual == "" then "Fechar" else "Abrir")
	end
	-- Admin e Missões suprimem o Altar; qualquer outra janela devolve o estado.
	ocultarRebirth(janelaAtual == "Admin" or janelaAtual == "Missoes")
	-- Fecha TODA janela pelo prefixo "Janela", não por lista fixa: nenhum modal
	-- antigo (ex.: Rebirth) sobra visível atrás do ativo.
	local ativo = "Janela" .. janelaAtual
	for _, alvo in ipairs(gui:GetChildren()) do
		if alvo:IsA("Frame") and string.sub(alvo.Name, 1, 6) == "Janela" then
			local ehAtivo = alvo.Name == ativo
			alvo.Visible = ehAtivo
			-- ZIndexBehavior.Global: o número manda, não a ordem de criação.
			alvo.ZIndex = if ehAtivo then 10 else 9
		end
	end
	-- Escurecimento sempre sob o modal ativo, nunca por cima dele.
	-- Regra dura: só há scrim se alguma "Janela*" ficou de fato visível.
	-- Assim nenhum caminho de fechamento deixa a tela escurecida em repouso.
	local dim = gui:FindFirstChild("Escurecimento")
	if dim and dim:IsA("Frame") then
		local temModal = false
		for _, alvo in ipairs(gui:GetChildren()) do
			if alvo:IsA("Frame") and string.sub(alvo.Name, 1, 6) == "Janela" and alvo.Visible then
				temModal = true
				break
			end
		end
		dim.Visible = temModal and janelaAtual ~= ""
		dim.ZIndex = 5
	end
	-- Estações: Gear, Fusão e Rebirth fecham ao se afastar 16 studs da peça.
	if janelaAtual == "Gear" or janelaAtual == "Fusao" or janelaAtual == "Rebirth" then
		vigiarEstacao(janelaAtual)
	else
		vigiaToken += 1
	end
	-- Abriu Presentes: desenha na hora em vez de esperar o próximo segundo.
	if janelaAtual == "Presentes" then
		atualizarPresentes()
	end
	-- Modal aberto esconde os atalhos da direita: nada vaza atrás do card.
	local atalhos = gui:FindFirstChild("Botoes")
	if atalhos and atalhos:IsA("GuiObject") then
		atalhos.Visible = janelaAtual == ""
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

-- Pop-up do prêmio: ícone com brilho radial atrás.
local function mostrarPremio(hub: Frame, ouro: number, gemas: number)
	local pop = Instance.new("Frame")
	pop.Name = "Premio"
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	pop.Position = UDim2.fromScale(0.5, 0.5)
	pop.Size = UDim2.new(0, 220, 0, 150)
	pop.BackgroundTransparency = 1
	pop.ZIndex = 22
	pop.Parent = hub
	local escalaPop = Instance.new("UIScale")
	escalaPop.Scale = 0.3
	escalaPop.Parent = pop

	-- Três círculos concêntricos: brilho radial sem asset externo.
	for i = 3, 1, -1 do
		local halo = Instance.new("Frame")
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.Position = UDim2.new(0.5, 0, 0.42, 0)
		halo.Size = UDim2.new(0, 56 * i, 0, 56 * i)
		halo.BackgroundColor3 = if gemas > 0 then Color3.fromRGB(120, 220, 255) else Color3.fromRGB(255, 210, 96)
		halo.BackgroundTransparency = 0.45 + i * 0.12
		halo.BorderSizePixel = 0
		halo.ZIndex = 21
		halo.Parent = pop
		local cantoHalo = Instance.new("UICorner")
		cantoHalo.CornerRadius = UDim.new(1, 0)
		cantoHalo.Parent = halo
	end
	local icone = Instance.new("TextLabel")
	icone.AnchorPoint = Vector2.new(0.5, 0.5)
	icone.Position = UDim2.new(0.5, 0, 0.42, 0)
	icone.Size = UDim2.new(0, 90, 0, 90)
	icone.BackgroundTransparency = 1
	icone.Text = if gemas > 0 then "💎" else "🪙"
	icone.TextSize = 58
	icone.ZIndex = 23
	icone.Parent = pop
	local texto = Instance.new("TextLabel")
	texto.AnchorPoint = Vector2.new(0.5, 0)
	texto.Position = UDim2.new(0.5, 0, 0.78, 0)
	texto.Size = UDim2.new(1, 0, 0, 34)
	texto.BackgroundTransparency = 1
	-- Um prêmio por linha: ouro e gemas nunca competem pelo mesmo espaço.
	local partes: { string } = {}
	if ouro > 0 then
		table.insert(partes, "+" .. UiTheme.numero(ouro) .. " Ouro")
	end
	if gemas > 0 then
		table.insert(partes, "+" .. UiTheme.numero(gemas) .. " Gemas")
	end
	texto.Text = table.concat(partes, "  ")
	texto.TextColor3 = Color3.new(1, 1, 1)
	texto.Font = Enum.Font.GothamBlack
	texto.TextSize = 22
	texto.TextStrokeColor3 = Color3.fromRGB(30, 34, 46)
	texto.TextStrokeTransparency = 0
	texto.ZIndex = 23
	texto.Parent = pop

	TweenService:Create(escalaPop, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
	task.delay(1.5, function()
		local encolher = TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
			BackgroundTransparency = 1,
		})
		encolher:Play()
		task.delay(0.3, function()
			pop:Destroy()
		end)
	end)
end

-- Sucesso: mola no card, estrelas e prêmio. Chamado pelo evento CodigoOk.
function Hud.codigoOk(dados: { [string]: any })
	Sons.tocar("Premio")
	hubOcupado = false
	local h = hubCodigos
	if not (h and h.Parent and h.Visible) then
		return
	end
	local ouro = tonumber(dados.Ouro) or 0
	local gemas = tonumber(dados.Gemas) or 0
	if hubStatus then
		hubStatus.Text = "Código resgatado! Recompensa creditada."
		hubStatus.TextColor3 = Color3.fromRGB(40, 168, 96)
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
	mostrarPremio(h, ouro, gemas)
end

-- Erro: tremida horizontal + flash vermelho no contorno do campo.
function Hud.codigoErro(motivo: string)
	Sons.tocar("Erro")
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
		hubStatus.TextColor3 = Color3.fromRGB(214, 62, 74)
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
				borda.Color = Color3.fromRGB(34, 38, 50)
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
end

function Hud.aviso(texto: string)
	-- Superfície única de aviso: o banner do topo-centro cuida da animação.
	if gui then
		AlertPopupController.criar(gui)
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
	-- Guarda o último estado: o cronômetro dos presentes lê daqui a cada segundo.
	estadoAtual = d
	-- Filhos do painel são acessados por nome: cast único para any.
	local topo = gui:FindFirstChild("BarraTopo") :: any
	topo.Nivel.Text = "Nv." .. d.Nivel .. " - " .. tostring(d.Patente or "Aprendiz")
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

	-- Retenção: próximo Rebirth e alerta de mochila acima de 90%.
	local reqRebirth = Economy.RequisitosRebirth(tonumber(d.Rebirths) or 0)
	local nivelAtual = tonumber(d.Nivel) or 1
	local ouroAtual = tonumber(d.Ouro) or 0
	local prontoRebirth = nivelAtual >= reqRebirth.Nivel and ouroAtual >= reqRebirth.Ouro
	if retencaoTexto and retencaoBarra and retencaoTitulo then
		retencaoTexto.Text = if prontoRebirth
			then "PRONTO! Vá ao Altar de Rebirth"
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
		retencaoTexto.TextColor3 = if prontoRebirth then UiTheme.Verde else Color3.fromRGB(230, 236, 248)
		retencaoBarra.Size = UDim2.fromScale(
			math.min(nivelAtual / math.max(1, reqRebirth.Nivel), ouroAtual / math.max(1, reqRebirth.Ouro)),
			1
		)
		retencaoBarra.BackgroundColor3 = if prontoRebirth then UiTheme.Verde else Color3.fromRGB(190, 120, 255)
		retencaoTitulo.Text = if prontoRebirth then "REBIRTH DISPONÍVEL" else "PRÓXIMO REBIRTH"
	end
	local capacidade = math.max(1, tonumber(d.Capacidade) or 1)
	local ocupacao = (tonumber(d.Fragmentos) or 0) / capacidade
	if alertaMochila then
		alertaMochila.Visible = ocupacao >= 0.9
	end
	local pilhaMochila = lat:FindFirstChild("PilhaMochila")
	local bordaMochila = pilhaMochila and pilhaMochila:FindFirstChildOfClass("UIStroke")
	if bordaMochila then
		bordaMochila.Color = if ocupacao >= 0.9 then Color3.fromRGB(255, 110, 110) else Color3.fromRGB(200, 170, 255)
		bordaMochila.Transparency = if ocupacao >= 0.9 then 0.15 else 0.55
	end
	atualizarProgressoCodigos(d)

	-- Bancada de Gear: cabeçalho com o extrator atual, os 5 tiers e o botão.
	local gear = gui:FindFirstChild("JanelaGear") :: any
	local defs: any = Config.Gear
	local tier: number = math.clamp(math.floor(d.GearTier or 1), 1, #defs)
	local corrente: any = defs[tier] or defs[1]
	gear.Atual.Text = "EXTRATOR ATUAL — " .. corrente.Nome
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
					else Color3.fromRGB(150, 158, 172)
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
			linha.BackgroundTransparency = if atualLinha then 0.2 else 0.55
			local borda = linha:FindFirstChildOfClass("UIStroke")
			if borda then
				borda.Color = cor
				borda.Transparency = if atualLinha then 0.2 else 0.6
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
		btEvoluir.Active = liberado
		btEvoluir.Interactable = liberado
		btEvoluir.AutoButtonColor = liberado
		btEvoluir.Selectable = liberado
		btEvoluir.TextColor3 = if liberado then Color3.new(1, 1, 1) else Color3.fromRGB(150, 156, 170)
		local fundoEvoluir = btEvoluir:FindFirstChild("Fundo")
		if fundoEvoluir and fundoEvoluir:IsA("Frame") then
			fundoEvoluir.BackgroundColor3 = if liberado then UiTheme.Ciano else Color3.fromRGB(70, 78, 92)
		end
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
				b.Active, b.Interactable, b.AutoButtonColor = false, false, false
			else
				local preco = Economy.CustoUpgrade(chave, nivel)
				b.Text = string.format("%s · %d/%d · %s g", curto, nivel, info.MaxLevel, UiTheme.numero(preco))
				b.Active, b.Interactable, b.AutoButtonColor = true, true, true
			end
		end
	end

	-- Grade de pets: cards reutilizados por chave (evita recriar ViewportFrames).
	local janelaPets = gui:FindFirstChild("JanelaPets") :: any
	local lista = janelaPets.Lista :: ScrollingFrame
	local vazio = lista:FindFirstChild("Vazio")
	local chaves: { string } = {}
	for chave in pairs(d.InventarioPets) do
		chaves[#chaves + 1] = chave
	end
	table.sort(chaves)

	-- Conta cópias equipadas por chave: pets repetidos são permitidos.
	local equipadasPorChave: { [string]: number } = {}
	for _, c in ipairs(d.PetsEquipados) do
		equipadasPorChave[c] = (equipadasPorChave[c] or 0) + 1
	end

	-- Remove cards que sumiram do inventário.
	for _, filho in ipairs(lista:GetChildren()) do
		if filho:IsA("Frame") and string.sub(filho.Name, 1, 4) == "Pet_" then
			local chave = string.sub(filho.Name, 5)
			if not d.InventarioPets[chave] then
				selecionado[chave] = nil
				filho:Destroy()
			end
		end
	end

	local total = 0
	local totalCopias = 0
	for i, chave in ipairs(chaves) do
		local qtd: number = d.InventarioPets[chave] or 0
		if qtd > 0 then
			total += 1
			totalCopias += qtd
			local existente = lista:FindFirstChild("Pet_" .. chave)
			local cartao: Frame
			if existente and existente:IsA("Frame") then
				cartao = existente
			else
				cartao = criarCartaoPet(lista, chave)
			end
			cartao.LayoutOrder = i
			atualizarCartaoPet(cartao, chave, qtd, equipadasPorChave[chave] or 0, selecionado[chave] == true)
		end
	end

	-- Cabeçalho: equipados contra o total de slots e tamanho do inventário.
	local equipadosLabel = janelaPets.Cabecalho and janelaPets.Cabecalho.Equipados
	if equipadosLabel and equipadosLabel:IsA("TextLabel") then
		equipadosLabel.Text = "Equipados: " .. #d.PetsEquipados .. " / " .. (d.Slots or 0)
	end
	local inventarioLabel = janelaPets.Cabecalho and janelaPets.Cabecalho.Inventario
	if inventarioLabel and inventarioLabel:IsA("TextLabel") then
		inventarioLabel.Text = "Inventário: " .. totalCopias .. (if totalCopias == 1 then " pet" else " pets")
	end

	-- Estado vazio: sem pets, mostra uma dica centralizada em vez de área cinza.
	if total == 0 then
		if not vazio then
			local dica = Instance.new("TextLabel")
			dica.Name = "Vazio"
			-- A grade dita o tamanho; o texto escala dentro da célula.
			dica.Size = UDim2.new(0, 196, 0, 118)
			dica.BackgroundTransparency = 1
			dica.Text = "Nenhum pet ainda — choque um ovo no mapa"
			-- Texto claro para ficar legível sobre o fundo escuro da lista.
			dica.TextColor3 = Color3.fromRGB(205, 216, 232)
			dica.Font = UiTheme.Corpo
			dica.TextWrapped = true
			dica.ZIndex = 3
			dica.Parent = lista
			ajustarTexto(dica, 11, 15)
		end
	elseif vazio then
		vazio:Destroy()
	end

	-- Máquina de Fusão: janela própria, alimentada pelo mesmo inventário.
	local janelaFusao = gui:FindFirstChild("JanelaFusao") :: any
	local listaFusao = janelaFusao.Lista :: ScrollingFrame
	local vazioFusao = listaFusao:FindFirstChild("Vazio")
	for _, filho in ipairs(listaFusao:GetChildren()) do
		if filho ~= vazioFusao then
			filho:Destroy()
		end
	end
	local yFusao = 0
	local fundiveis = 0
	for chave, qtd in pairs(d.InventarioPets) do
		-- Só trios completos e ainda evoluíveis: etéreo é o topo da cadeia.
		if qtd >= 3 and not string.find(chave, "|Etereo") then
			fundiveis += 1
			local nome, estagio = Economy.SepararChave(chave)
			local proximo = Economy.ProximoEstagio(estagio) or "Etereo"
			local def = Economy.Pet(nome)
			-- Prévia antes/depois: base da raridade × multiplicador do estágio.
			local base = if def then Economy.MultiplicadorPet(def) else 1
			local atual = base * Economy.MultiplicadorEstagio(estagio)
			local novo = base * Economy.MultiplicadorEstagio(proximo)
			local linhaFusao = botao(
				listaFusao,
				"Fusao_" .. chave,
				string.format(
					"3x %s >> 1x %s · ⚡ x%.2f >> x%.2f · x%d",
					nomeEstagio(estagio),
					nomeEstagio(proximo),
					atual,
					novo,
					qtd
				),
				UDim2.new(0, 0, 0, yFusao),
				function()
					-- A UI não decide nada: o servidor valida o trio e o estágio.
					evento:FireServer("Fusao", chave)
				end
			)
			ajustarTexto(linhaFusao, 11, 16)
			yFusao += 34
		end
	end
	listaFusao.CanvasSize = UDim2.new(0, 0, 0, yFusao)
	if fundiveis == 0 then
		if not vazioFusao then
			local dica = Instance.new("TextLabel")
			dica.Name = "Vazio"
			dica.Size = UDim2.new(1, 0, 0, 64)
			dica.Position = UDim2.new(0, 0, 0, 8)
			dica.BackgroundTransparency = 1
			dica.Text = "Sem 3 pets iguais por enquanto — choque mais ovos"
			dica.TextColor3 = Color3.fromRGB(205, 216, 232)
			dica.TextSize = 15
			dica.Font = UiTheme.Corpo
			dica.TextWrapped = true
			dica.Parent = listaFusao
		end
	elseif vazioFusao then
		vazioFusao:Destroy()
	end

	-- Altar: requisitos dinâmicos, recompensa e comparação com o estado real.
	local janelaRebirth = gui:FindFirstChild("JanelaRebirth")
	if janelaRebirth then
		local r: number = d.Rebirths or 0
		local reqAltar = Economy.RequisitosRebirth(r)
		local rec = Economy.RecompensasRebirth(r)
		local tituloR = janelaRebirth:FindFirstChild("Titulo")
		if tituloR and tituloR:IsA("TextLabel") then
			tituloR.Text = "ALTAR DE REBIRTH (Atual: R" .. r .. ")"
		end
		local okNivel = d.Nivel >= reqAltar.Nivel
		local okOuro = d.Ouro >= reqAltar.Ouro
		local corErro = Color3.fromRGB(235, 90, 90)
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
		local comparacao = janelaRebirth:FindFirstChild("Comparacao")
		if comparacao and comparacao:IsA("TextLabel") then
			-- Atual = bônus acumulado; novo = multiplicador devolvido pelo Economy.
			comparacao.Text = (string.format("x%.2f >> x%.2f", 1 + r * 0.5, rec.Mult):gsub("%.", ","))
		end
		local bonus = janelaRebirth:FindFirstChild("Bonus")
		if bonus and bonus:IsA("TextLabel") then
			bonus.Text = (string.format("+%.2fx permanente e +%d Gemas", rec.Ganho, rec.Gemas):gsub("%.", ","))
		end
		-- Linha de bloqueio: diz exatamente o que falta antes de liberar o botão.
		local faltas: { string } = {}
		if not okNivel then
			faltas[#faltas + 1] = (reqAltar.Nivel - d.Nivel) .. " níveis"
		end
		if not okOuro then
			faltas[#faltas + 1] = UiTheme.numero(math.max(0, reqAltar.Ouro - d.Ouro)) .. " de Ouro"
		end
		local falta = janelaRebirth:FindFirstChild("Falta")
		if falta and falta:IsA("TextLabel") then
			falta.Text = if #faltas == 0 then "" else "Falta: " .. table.concat(faltas, " · ")
			falta.TextColor3 = corErro
		end
		local btRebirth = janelaRebirth:FindFirstChild("BtRebirth")
		if btRebirth and btRebirth:IsA("TextButton") then
			local liberado = okNivel and okOuro
			-- Desabilitado por Selectable/Interactable: o servidor segue validando.
			btRebirth.Active = liberado
			btRebirth.Interactable = liberado
			btRebirth.AutoButtonColor = liberado
			btRebirth.Selectable = liberado
			btRebirth.Text = if liberado then "REALIZAR REBIRTH" else "REBIRTH BLOQUEADO"
			btRebirth.TextColor3 = if liberado then Color3.new(1, 1, 1) else Color3.fromRGB(150, 156, 170)
			local fundo = btRebirth:FindFirstChild("Fundo")
			if fundo and fundo:IsA("Frame") then
				fundo.BackgroundColor3 = if liberado then UiTheme.Roxo else Color3.fromRGB(70, 78, 92)
			end
		end
	end

	-- Loja: runas compradas viram nível máximo e bloqueiam recompra.
	local janelaLoja = gui:FindFirstChild("JanelaLoja")
	if janelaLoja then
		local minhas: { [string]: boolean } = d.Runas or {}
		for _, chave in ipairs({ "Sorte", "Velocidade" }) do
			local info = Config.Runas[chave]
			local b = janelaLoja:FindFirstChild("Runa_" .. chave)
			if b and b:IsA("TextButton") and info then
				local nivel = if minhas[chave] == true then info.MaxLevel else 0
				local bonusRuna = (info :: any).Bonus
				local descricao = if type(bonusRuna) == "number"
					then string.format("Extração %d%% mais rápida", math.floor(bonusRuna * 100))
					else "Chance maior de pets raros"
				b.Text = string.format(
					"%s · Nv %d/%d\n💎 %d Gemas — %s",
					info.Nome,
					nivel,
					info.MaxLevel,
					info.Preco,
					descricao
				)
				local dono = minhas[chave] == true
				b.Active = not dono
				b.Interactable = not dono
				b.AutoButtonColor = not dono
				b.Selectable = not dono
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
end

return Hud
