--!strict
-- Painel de admin: listas clicáveis, interruptores ON/OFF e ação contextual.
-- O cliente só escolhe; todo efeito é validado e aplicado pelo servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local AdminConfig = require(ReplicatedStorage.Shared.config.AdminConfig)
local BoostConfig = require(ReplicatedStorage.Shared.config.BoostConfig)
local UiTheme = require(script.Parent.Parent.UiTheme)
local AdminController = require(script.Parent.AdminController)

type Escolha = {
	Tipo: string,
	Chave: string,
	Rotulo: string,
	UserId: number?,
}

local AdminPanel = {}

local painel: Frame? = nil
local evento: RemoteEvent? = nil
local avisar: ((string) -> ())? = nil
local escolha: Escolha? = nil
local chipAtual: string = ""
local linhasToggle: { [string]: TextButton } = {}
local botaoPrincipal: TextButton? = nil
local tituloAcao: TextLabel? = nil
local dicaAcao: TextLabel? = nil
local chipsFrame: Frame? = nil

local ORDEM_OVOS: { string } = { "Pedra", "Cristalino", "Cosmico" }
local ORDEM_POCOES: { string } = { "dano_15", "dano_30", "ouro_15", "ouro_30", "vel_15", "vel_30" }

-- Rótulo do chip -> valor enviado ao servidor (fonte única: AdminConfig).
local VALORES_QTD: { [string]: { Valor: number, Modo: string } } = {}
for _, q in ipairs(AdminConfig.Quantidades) do
	VALORES_QTD[q.Rotulo] = { Valor = q.Valor, Modo = q.Modo }
end

-- Estilo base: cantos arredondados, texto branco e contorno preto.
local function estilizarTexto(rotulo: TextLabel, tamanho: number)
	rotulo.TextColor3 = Color3.new(1, 1, 1)
	rotulo.Font = UiTheme.Corpo
	rotulo.TextSize = tamanho
	rotulo.BackgroundTransparency = 1
	local contorno = Instance.new("UIStroke")
	contorno.Color = Color3.fromRGB(0, 0, 0)
	contorno.Thickness = 1.5
	contorno.Parent = rotulo
end

local function criarBotao(pai: Instance, nome: string, texto: string, cor: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = nome
	b.Text = texto
	b.BackgroundColor3 = cor
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = UiTheme.Corpo
	b.TextSize = 13
	b.ZIndex = 4
	b.Parent = pai
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 8)
	canto.Parent = b
	local contorno = Instance.new("UIStroke")
	contorno.Color = Color3.fromRGB(0, 0, 0)
	contorno.Thickness = 1.5
	contorno.Parent = b
	return b
end

local function criarLinha(pagina: ScrollingFrame, texto: string, ordem: number): TextButton
	local linha = criarBotao(pagina, "Linha_" .. ordem, texto, Color3.fromRGB(34, 40, 56))
	linha.Size = UDim2.new(1, -8, 0, 32)
	linha.LayoutOrder = ordem
	linha.TextXAlignment = Enum.TextXAlignment.Left
	linha.TextSize = 13
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.Parent = linha
	return linha
end

-- Marca visualmente a linha escolhida (fundo ciano + borda clara).
local function marcar(pagina: ScrollingFrame, alvo: TextButton)
	for _, filho in ipairs(pagina:GetChildren()) do
		if filho:IsA("TextButton") then
			filho.BackgroundColor3 = Color3.fromRGB(34, 40, 56)
			local borda = filho:FindFirstChildOfClass("UIStroke")
			if borda then
				borda.Color = Color3.fromRGB(0, 0, 0)
			end
		end
	end
	alvo.BackgroundColor3 = Color3.fromRGB(30, 92, 120)
	local borda = alvo:FindFirstChildOfClass("UIStroke")
	if borda then
		borda.Color = UiTheme.Ciano
	end
end

local function limparChips()
	local frame = chipsFrame
	if not frame then
		return
	end
	for _, filho in ipairs(frame:GetChildren()) do
		if filho:IsA("TextButton") then
			filho:Destroy()
		end
	end
end

local function definirChips(rotulos: { string }, padrao: string)
	limparChips()
	chipAtual = padrao
	local frame = chipsFrame
	if not frame then
		return
	end
	for indice, rotulo in ipairs(rotulos) do
		local chip = criarBotao(frame, "Chip_" .. indice, rotulo, Color3.fromRGB(52, 58, 76))
		chip.Size = UDim2.new(0, 62, 1, 0)
		chip.TextSize = 12
		chip.LayoutOrder = indice
		if rotulo == padrao then
			chip.BackgroundColor3 = Color3.fromRGB(30, 92, 120)
		end
		chip.Activated:Connect(function()
			definirChips(rotulos, rotulo)
			AdminPanel.atualizar()
		end)
	end
end

-- Envia o comando com o rótulo escolhido; o servidor responde por AdminResultado.
local function enviar(comando: string, args: { [string]: any })
	local remoto = evento
	if not remoto then
		return
	end
	remoto:FireServer("AdminComando", comando, args)
end

local function aplicarEscolha()
	local atual = escolha
	if not atual then
		if avisar then
			avisar("Escolha um item da lista")
		end
		return
	end
	local tipo = atual.Tipo
	if tipo == "Interruptor" then
		local ligado = if atual.Chave == "Voo" then AdminController.estado().Fly else AdminController.estado().Noclip
		enviar("toggle", { Chave = atual.Chave, Ativo = not ligado })
	elseif tipo == "Preset" then
		enviar("preset", { Id = atual.Chave })
	elseif tipo == "Recurso" then
		local info = VALORES_QTD[chipAtual]
		if not info then
			info = { Valor = 1000, Modo = "Somar" }
		end
		enviar("recurso", { Campo = atual.Chave, Valor = info.Valor, Modo = info.Modo })
	elseif tipo == "Pet" then
		enviar("pet", { Nome = atual.Chave, Estagio = chipAtual, Jogador = "" })
	elseif tipo == "Pocao" then
		enviar("pocao", { Chave = atual.Chave, Quantidade = tonumber(chipAtual) or 1 })
	elseif tipo == "Gear" then
		enviar("recurso", { Campo = "GearTier", Valor = tonumber(chipAtual) or 1, Modo = "Definir" })
	elseif tipo == "Ponto" then
		enviar("teleportar", { Ponto = atual.Chave })
	elseif tipo == "Jogador" then
		enviar("teleportar", { Jogador = atual.Chave })
	elseif tipo == "WhitelistAdd" then
		enviar("whitelist", { Acao = "Adicionar", UserId = atual.UserId })
	elseif tipo == "WhitelistRemove" then
		enviar("whitelist", { Acao = "Remover", UserId = atual.UserId })
	end
end

-- Texto e chips mudam com o tipo escolhido: o botão nunca é genérico.
local function refletirEscolha()
	local atual = escolha
	local botao = botaoPrincipal
	local titulo = tituloAcao
	local dica = dicaAcao
	if not (botao and titulo and dica) then
		return
	end
	if not atual then
		titulo.Text = "Selecione um item da lista"
		dica.Text = "A lista é montada do próprio jogo: nada de decorar nomes"
		botao.Text = "Aguardando"
		botao.BackgroundColor3 = Color3.fromRGB(60, 66, 82)
		limparChips()
		return
	end
	titulo.Text = atual.Rotulo
	local tipo = atual.Tipo
	if tipo == "Interruptor" then
		local st = AdminController.estado()
		local ligado = if atual.Chave == "Voo" then st.Fly else st.Noclip
		dica.Text = if ligado then "Estado atual: LIGADO" else "Estado atual: DESLIGADO"
		botao.Text = if ligado then "Desligar" else "Ligar"
		botao.BackgroundColor3 = if ligado then UiTheme.Vermelho else UiTheme.Verde
		definirChips({}, "")
	elseif tipo == "Preset" then
		dica.Text = "Ação imediata, auditada no servidor"
		botao.Text = "Executar"
		botao.BackgroundColor3 = UiTheme.Verde
		definirChips({}, "")
	elseif tipo == "Recurso" then
		local rotulos: { string } = {}
		for _, q in ipairs(AdminConfig.Quantidades) do
			table.insert(rotulos, q.Rotulo)
		end
		dica.Text = "Escolha a quantidade e aplique"
		botao.Text = "Conceder " .. (if chipAtual ~= "" then chipAtual else "+1K")
		botao.BackgroundColor3 = UiTheme.Verde
		definirChips(rotulos, if chipAtual ~= "" then chipAtual else "+1K")
	elseif tipo == "Pet" then
		dica.Text = "Pet entra no inventário com estágio escolhido"
		botao.Text = "Conceder pet"
		botao.BackgroundColor3 = UiTheme.Roxo
		definirChips(AdminConfig.Estagios, if chipAtual ~= "" then chipAtual else "Normal")
	elseif tipo == "Pocao" then
		dica.Text = "Frascos vão para o inventário de boosts"
		botao.Text = "Conceder poção"
		botao.BackgroundColor3 = UiTheme.Roxo
		definirChips({ "1", "5", "10" }, if chipAtual ~= "" then chipAtual else "1")
	elseif tipo == "Gear" then
		dica.Text = "Define o tier do Gear do executor"
		botao.Text = "Equipar tier"
		botao.BackgroundColor3 = UiTheme.Dourado
		definirChips({ "1", "2", "3", "4", "5" }, if chipAtual ~= "" then chipAtual else "1")
	elseif tipo == "Ponto" then
		dica.Text = "Teleporte imediato para o ponto escolhido"
		botao.Text = "Teleportar"
		botao.BackgroundColor3 = UiTheme.Ciano
		definirChips({}, "")
	elseif tipo == "Jogador" then
		dica.Text = "Vai para perto do jogador escolhido"
		botao.Text = "Teleportar"
		botao.BackgroundColor3 = UiTheme.Ciano
		definirChips({}, "")
	elseif tipo == "WhitelistAdd" then
		dica.Text = "Somente o OP pode alterar a whitelist"
		botao.Text = "Adicionar"
		botao.BackgroundColor3 = UiTheme.Verde
		definirChips({}, "")
	elseif tipo == "WhitelistRemove" then
		dica.Text = "O OP nunca pode ser removido"
		botao.Text = "Remover"
		botao.BackgroundColor3 = UiTheme.Vermelho
		definirChips({}, "")
	end
end

local function escolher(e: Escolha, linha: TextButton)
	local pagina = linha.Parent
	if pagina and pagina:IsA("ScrollingFrame") then
		marcar(pagina, linha)
	end
	escolha = e
	chipAtual = ""
	refletirEscolha()
end

local function pagina(id: string): ScrollingFrame?
	local frame = painel
	if not frame then
		return nil
	end
	local conteudo = frame:FindFirstChild("Conteudo")
	if not conteudo then
		return nil
	end
	local achada = conteudo:FindFirstChild("Pagina_" .. id)
	if achada and achada:IsA("ScrollingFrame") then
		return achada
	end
	return nil
end

-- Aba Recursos: uma linha por campo do AdminConfig.
local function montarRecursos()
	local alvo = pagina("recursos")
	if not alvo then
		return
	end
	local ordem = 0
	for _, recurso in ipairs(AdminConfig.Recursos) do
		ordem += 1
		local linha = criarLinha(alvo, recurso.Nome, ordem)
		linha.Activated:Connect(function()
			escolher({ Tipo = "Recurso", Chave = recurso.Chave, Rotulo = recurso.Nome }, linha)
		end)
	end
end

-- Aba Itens: pets por ovo, poções e tiers de Gear.
local function montarItens()
	local alvo = pagina("itens")
	if not alvo then
		return
	end
	local ordem = 0
	for _, chaveOvo in ipairs(ORDEM_OVOS) do
		local ovo = Config.Ovos[chaveOvo]
		if ovo then
			for _, pet in ipairs(ovo.Pets) do
				ordem += 1
				local linha = criarLinha(alvo, pet.Nome .. "  ·  " .. ovo.Nome, ordem)
				linha.Activated:Connect(function()
					escolher({ Tipo = "Pet", Chave = pet.Nome, Rotulo = pet.Nome }, linha)
				end)
			end
		end
	end
	for _, chave in ipairs(ORDEM_POCOES) do
		local item = BoostConfig.Itens[chave]
		if item then
			ordem += 1
			local linha = criarLinha(alvo, item.Tipo .. " · " .. item.Bonus * 100 .. "% · " .. chave, ordem)
			linha.Activated:Connect(function()
				escolher({ Tipo = "Pocao", Chave = chave, Rotulo = item.Tipo .. " (" .. chave .. ")" }, linha)
			end)
		end
	end
	for _, gear in ipairs(Config.Gear) do
		ordem += 1
		local linha = criarLinha(alvo, "Gear " .. gear.Tier .. " · " .. gear.Nome, ordem)
		linha.Activated:Connect(function()
			escolher({ Tipo = "Gear", Chave = tostring(gear.Tier), Rotulo = gear.Nome }, linha)
		end)
	end
end

-- Aba Alvos: pontos do mapa e jogadores online (sem digitar nome).
local function montarAlvos()
	local alvo = pagina("alvos")
	if not alvo then
		return
	end
	local ordem = 0
	for _, chave in ipairs(AdminConfig.Pontos) do
		ordem += 1
		local linha = criarLinha(alvo, AdminConfig.NomesPontos[chave] or chave, ordem)
		linha.Activated:Connect(function()
			escolher({ Tipo = "Ponto", Chave = chave, Rotulo = AdminConfig.NomesPontos[chave] or chave }, linha)
		end)
	end
	for _, jogador in ipairs(Players:GetPlayers()) do
		ordem += 1
		local linha = criarLinha(alvo, "Jogador · " .. jogador.Name, ordem)
		linha.Activated:Connect(function()
			escolher({ Tipo = "Jogador", Chave = jogador.Name, Rotulo = jogador.Name }, linha)
		end)
	end
end

-- Aba Whitelist (OP): adicionar jogadores online e remover ids em um clique.
local function montarWhitelist()
	local alvo = pagina("whitelist")
	if not alvo then
		return
	end
	local ordem = 0
	for _, jogador in ipairs(Players:GetPlayers()) do
		ordem += 1
		local linha = criarLinha(alvo, "Adicionar · " .. jogador.Name .. " (" .. jogador.UserId .. ")", ordem)
		linha.Activated:Connect(function()
			escolher(
				{ Tipo = "WhitelistAdd", Chave = jogador.Name, Rotulo = jogador.Name, UserId = jogador.UserId },
				linha
			)
		end)
	end
	for _, userId in ipairs(AdminController.estado().Whitelist) do
		ordem += 1
		local linha = criarLinha(alvo, "Remover · UserId " .. userId, ordem)
		linha.Activated:Connect(function()
			escolher(
				{ Tipo = "WhitelistRemove", Chave = tostring(userId), Rotulo = "UserId " .. userId, UserId = userId },
				linha
			)
		end)
	end
end

-- Aba Ações: interruptores ON/OFF e presets de conveniência.
local function montarAcoes()
	local alvo = pagina("acoes")
	if not alvo then
		return
	end
	local ordem = 0
	for _, item in ipairs(AdminConfig.Interruptores) do
		ordem += 1
		local linha = criarLinha(alvo, item.Nome .. " · ...", ordem)
		linhasToggle[item.Id] = linha
		linha.Activated:Connect(function()
			escolher(
				{ Tipo = "Interruptor", Chave = item.Id, Rotulo = item.Nome .. " (" .. item.Descricao .. ")" },
				linha
			)
		end)
	end
	for _, preset in ipairs(AdminConfig.Presets) do
		ordem += 1
		local linha = criarLinha(alvo, preset.Nome .. " · " .. preset.Descricao, ordem)
		linha.Activated:Connect(function()
			escolher({ Tipo = "Preset", Chave = preset.Id, Rotulo = preset.Nome }, linha)
		end)
	end
end

local MONTADORES: { [string]: () -> () } = {
	acoes = montarAcoes,
	recursos = montarRecursos,
	itens = montarItens,
	alvos = montarAlvos,
	whitelist = montarWhitelist,
}

-- Reconstrói uma página só quando ela é aberta: listas sempre frescas.
local function reconstruir(id: string)
	local alvo = pagina(id)
	if not alvo then
		return
	end
	for _, filho in ipairs(alvo:GetChildren()) do
		if filho:IsA("TextButton") then
			filho:Destroy()
		end
	end
	table.clear(linhasToggle)
	local montador = MONTADORES[id]
	if montador then
		montador()
	end
end

function AdminPanel.mostrarAba(id: string)
	local frame = painel
	if not frame then
		return
	end
	local abaValida = false
	local conteudo = frame:FindFirstChild("Conteudo")
	for _, aba in ipairs(AdminConfig.Abas) do
		if aba.Id == id then
			abaValida = true
		end
		local alvo = conteudo and conteudo:FindFirstChild("Pagina_" .. aba.Id)
		if alvo and alvo:IsA("ScrollingFrame") then
			alvo.Visible = aba.Id == id
		end
	end
	if not abaValida then
		return
	end
	-- Pinta as abas aqui também: a troca pode vir de um atalho ou do QA.
	for _, aba in ipairs(AdminConfig.Abas) do
		local bt = frame:FindFirstChild("Aba_" .. aba.Id)
		if bt and bt:IsA("TextButton") then
			bt.BackgroundColor3 = if aba.Id == id then UiTheme.Verde else Color3.fromRGB(55, 62, 78)
			bt.TextColor3 = Color3.new(1, 1, 1)
		end
	end
	escolha = nil
	chipAtual = ""
	reconstruir(id)
	refletirEscolha()
	AdminPanel.atualizar()
end

-- Relógio de 1 Hz: mantém ON/OFF e whitelist fiéis ao estado do servidor.
function AdminPanel.atualizar()
	local st = AdminController.estado()
	-- Contorno do Hud pode repintar fundos: a página fica sempre transparente.
	for _, aba in ipairs(AdminConfig.Abas) do
		local alvo = pagina(aba.Id)
		if alvo then
			alvo.BackgroundTransparency = 1
		end
	end
	for id, linha in pairs(linhasToggle) do
		local ligado = if id == "Voo" then st.Fly else st.Noclip
		linha.Text = (if id == "Voo" then "Voo admin" else "Noclip")
			.. " · "
			.. (if ligado then "LIGADO" else "DESLIGADO")
		linha.TextColor3 = if ligado then UiTheme.Verde else Color3.fromRGB(200, 205, 215)
	end
	if escolha and escolha.Tipo == "Interruptor" then
		refletirEscolha()
	end
end

-- Monta o painel dentro da janela já criada pelo Hud.
function AdminPanel.montar(janela: Frame, remoto: RemoteEvent, notificar: (string) -> ())
	if painel then
		return
	end
	evento = remoto
	avisar = notificar
	local conteudo = janela:FindFirstChild("Conteudo")
	if not (conteudo and conteudo:IsA("Frame")) then
		return
	end
	conteudo.Size = UDim2.new(1, -24, 1, -190)

	-- O Hud cria as páginas junto com as abas: recria para garantir lista vazia.
	for _, filho in ipairs(conteudo:GetChildren()) do
		if filho:IsA("ScrollingFrame") then
			filho:Destroy()
		end
	end

	-- Uma página rolável por aba, criada da configuração.
	for _, aba in ipairs(AdminConfig.Abas) do
		local alvo = Instance.new("ScrollingFrame")
		alvo.Name = "Pagina_" .. aba.Id
		alvo.Size = UDim2.new(1, 0, 1, 0)
		alvo.BackgroundTransparency = 1
		alvo.BorderSizePixel = 0
		alvo.ScrollBarThickness = 10
		alvo.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
		alvo.ClipsDescendants = true
		alvo.CanvasSize = UDim2.new(0, 0, 0, 0)
		alvo.AutomaticCanvasSize = Enum.AutomaticSize.Y
		alvo.ScrollingDirection = Enum.ScrollingDirection.Y
		alvo.Visible = false
		alvo.Parent = conteudo
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 4)
		pad.PaddingBottom = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 12)
		pad.Parent = alvo
		local pilha = Instance.new("UIListLayout")
		pilha.Padding = UDim.new(0, 6)
		pilha.SortOrder = Enum.SortOrder.LayoutOrder
		pilha.Parent = alvo
	end

	-- Barra de ação contextual no rodapé do painel.
	local barra = Instance.new("Frame")
	barra.Name = "BarraAcao"
	barra.Position = UDim2.new(0, 12, 1, -108)
	barra.Size = UDim2.new(1, -24, 0, 64)
	barra.BackgroundColor3 = Color3.fromRGB(24, 29, 42)
	barra.BorderSizePixel = 0
	barra.Parent = janela
	local cantoBarra = Instance.new("UICorner")
	cantoBarra.CornerRadius = UDim.new(0, 10)
	cantoBarra.Parent = barra
	local bordaBarra = Instance.new("UIStroke")
	bordaBarra.Color = Color3.fromRGB(70, 78, 96)
	bordaBarra.Thickness = 1.5
	bordaBarra.Parent = barra

	local titulo = Instance.new("TextLabel")
	titulo.Name = "AcaoTitulo"
	titulo.Position = UDim2.new(0, 12, 0, 4)
	titulo.Size = UDim2.new(1, -230, 0, 20)
	titulo.Text = "Selecione um item da lista"
	titulo.TextXAlignment = Enum.TextXAlignment.Left
	titulo.TextTruncate = Enum.TextTruncate.AtEnd
	titulo.Parent = barra
	estilizarTexto(titulo, 14)

	local dica = Instance.new("TextLabel")
	dica.Name = "AcaoDica"
	dica.Position = UDim2.new(0, 12, 0, 44)
	dica.Size = UDim2.new(1, -230, 0, 16)
	dica.Text = "A lista vem do próprio jogo: nada de decorar nomes"
	dica.TextXAlignment = Enum.TextXAlignment.Left
	dica.TextTruncate = Enum.TextTruncate.AtEnd
	dica.Parent = barra
	estilizarTexto(dica, 11)
	dica.TextColor3 = Color3.fromRGB(200, 205, 215)

	local chips = Instance.new("Frame")
	chips.Name = "Chips"
	chips.Position = UDim2.new(0, 12, 0, 24)
	chips.Size = UDim2.new(1, -230, 0, 20)
	chips.BackgroundTransparency = 1
	chips.Parent = barra
	local fila = Instance.new("UIListLayout")
	fila.FillDirection = Enum.FillDirection.Horizontal
	fila.Padding = UDim.new(0, 6)
	fila.SortOrder = Enum.SortOrder.LayoutOrder
	fila.Parent = chips

	local principal = criarBotao(barra, "BtPrincipal", "Aguardando", Color3.fromRGB(60, 66, 82))
	principal.AnchorPoint = Vector2.new(1, 0)
	principal.Position = UDim2.new(1, -12, 0, 12)
	principal.Size = UDim2.new(0, 190, 0, 34)
	principal.TextSize = 14
	principal.Activated:Connect(aplicarEscolha)

	tituloAcao, dicaAcao, chipsFrame, botaoPrincipal = titulo, dica, chips, principal
	painel = janela

	-- As abas já chamam Hud.mostrarAbaAdmin: aqui só a primeira página.
	AdminPanel.mostrarAba("acoes")
end

return AdminPanel
