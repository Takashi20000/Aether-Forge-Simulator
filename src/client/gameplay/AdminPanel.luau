--!strict
-- Painel de admin (B7): 4 grupos clicáveis + ação contextual.
-- O cliente só escolhe; todo efeito é validado no servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local AdminConfig = require(ReplicatedStorage.Shared.config.AdminConfig)
local BoostConfig = require(ReplicatedStorage.Shared.config.BoostConfig)
local UiTheme = require(script.Parent.Parent.UiTheme)
local SfxPlayer = require(script.Parent.Parent.SfxPlayer)
local AdminController = require(script.Parent.AdminController)

type Escolha = {
	Tipo: string,
	Chave: string,
	Rotulo: string,
	Detalhe: string?,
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
local chipsFrame: ScrollingFrame? = nil
local refletirEscolha: () -> () = function() end

local ORDEM_OVOS: { string } = { "Pedra", "Cristalino", "Cosmico" }
local ORDEM_POCOES: { string } = {
	"dano_15",
	"dano_30",
	"ouro_15",
	"ouro_30",
	"vel_15",
	"vel_30",
	"sorte_15",
	"sorte_30",
	"xp_15",
	"xp_30",
}

-- Rótulos de exibição: as chaves internas continuam em ASCII para o servidor.
local ROTULO_ESTAGIO: { [string]: string } = {
	Normal = "Normal",
	Dourado = "Dourado",
	Etereo = "Etéreo",
}
local ROTULO_RARIDADE: { [string]: string } = {
	Comum = "Comum",
	Incomum = "Incomum",
	Raro = "Raro",
	Epico = "Épico",
	Lendario = "Lendário",
	Mitico = "Mítico",
	Cosmico = "Cósmico",
}
local ROTULO_INTERRUPTOR: { [string]: string } = {
	Voo = "Voo admin",
	Noclip = "Atravessar paredes",
}

local COR_LINHA = Color3.fromRGB(42, 52, 72)
local COR_LINHA_ATIVA = Color3.fromRGB(28, 78, 112)
local COR_BORDA_LINHA = Color3.fromRGB(100, 120, 152)
local COR_TEXTO = Color3.fromRGB(238, 244, 252)
local COR_SCROLL = Color3.fromRGB(148, 168, 200)

local VALORES_QTD: { [string]: { Valor: number, Modo: string } } = {}
for _, q in ipairs(AdminConfig.Quantidades) do
	VALORES_QTD[q.Rotulo] = { Valor = q.Valor, Modo = q.Modo }
end

-- Texto dos rótulos: limpo, sem contorno grosso e sem UIStroke.
local function estilizarTexto(rotulo: TextLabel, tamanho: number)
	rotulo.TextColor3 = COR_TEXTO
	rotulo.Font = UiTheme.Corpo
	rotulo.TextSize = tamanho
	rotulo.BackgroundTransparency = 1
	rotulo.TextStrokeTransparency = 1
	rotulo:SetAttribute("SemContorno", true)
end

-- Botão do Design System com ZIndex alto para continuar acima da página
-- mesmo quando criado depois do passe global de ZIndex.
local function criarBotao(pai: Instance, nome: string, texto: string, cor: Color3, tamanho: UDim2?): TextButton
	local b = UiTheme.botao({
		pai = pai,
		nome = nome,
		texto = texto,
		tamanho = tamanho or UDim2.fromOffset(120, 36),
		cor = cor,
		fonte = UiTheme.CorpoBold,
		tamanhoTexto = 14,
		minTexto = 12,
		raio = 9,
	})
	b.TextScaled = true
	b.TextStrokeTransparency = 0.72
	b:SetAttribute("SemContorno", true)
	local fundo = b:FindFirstChild("Fundo")
	if fundo and fundo:IsA("GuiObject") then
		fundo.ZIndex = 13
		local borda = fundo:FindFirstChild("Borda")
		if borda and borda:IsA("UIStroke") then
			borda.Thickness = 1.2
			borda.Transparency = 0.35
		end
	end
	b.ZIndex = 14
	return b
end

local function criarLinha(pagina: ScrollingFrame, texto: string, ordem: number, altura: number?): TextButton
	-- Altura opcional: linhas de interruptor/recurso usam 30 px para caber sem rolar.
	local alturaLinha = altura or 48
	local linha = criarBotao(pagina, "Linha_" .. ordem, texto, COR_LINHA, UDim2.new(1, -8, 0, alturaLinha))
	linha.LayoutOrder = ordem
	linha.TextScaled = false
	linha.TextSize = 14
	linha.TextWrapped = true
	linha.TextTruncate = Enum.TextTruncate.AtEnd
	linha.TextXAlignment = Enum.TextXAlignment.Left
	linha.TextYAlignment = Enum.TextYAlignment.Center
	linha.TextColor3 = COR_TEXTO
	linha.Font = UiTheme.Corpo
	linha.TextStrokeTransparency = 0.86
	local pad = Instance.new("UIPadding")
	local padV = if alturaLinha <= 34 then 2 else 4
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, padV)
	pad.PaddingBottom = UDim.new(0, padV)
	pad.Parent = linha
	-- Borda discreta ja na criacao: linhas nao selecionadas ficam legiveis.
	local fundoLinha = linha:FindFirstChild("Fundo")
	if fundoLinha and fundoLinha:IsA("GuiObject") then
		local bordaLinha = fundoLinha:FindFirstChild("Borda")
		if bordaLinha and bordaLinha:IsA("UIStroke") then
			bordaLinha.Color = COR_BORDA_LINHA
			bordaLinha.Thickness = 1.1
			bordaLinha.Transparency = 0.25
		end
	end
	return linha
end

local function estilizarLinha(linha: TextButton, selecionada: boolean)
	local baseAttr = linha:GetAttribute("CorBase")
	local base: Color3 = if typeof(baseAttr) == "Color3" then baseAttr :: Color3 else COR_LINHA
	UiTheme.estadoBotao(linha, "normal", if selecionada then COR_LINHA_ATIVA else base)
	linha.TextColor3 = if selecionada then Color3.new(1, 1, 1) else COR_TEXTO
	linha.TextStrokeTransparency = if selecionada then 0.78 else 0.88
	local fundo = linha:FindFirstChild("Fundo")
	if fundo and fundo:IsA("GuiObject") then
		local borda = fundo:FindFirstChild("Borda")
		if borda and borda:IsA("UIStroke") then
			borda.Color = if selecionada then Color3.fromRGB(120, 190, 255) else COR_BORDA_LINHA
			borda.Thickness = if selecionada then 1.5 else 1.1
			borda.Transparency = if selecionada then 0.12 else 0.25
		end
	end
end

local function marcar(pagina: ScrollingFrame, alvo: TextButton)
	for _, filho in ipairs(pagina:GetChildren()) do
		if filho:IsA("TextButton") then
			estilizarLinha(filho, filho == alvo)
		end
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
	-- Sem opções, a faixa some para não parecer um campo vazio.
	frame.Visible = false
end

-- Cria chips com valor interno separado do rótulo exibido (ex.: Etereo -> Etéreo).
local function definirChips(valores: { string }, padrao: string, rotulos: { [string]: string }?)
	limparChips()
	chipAtual = padrao
	local frame = chipsFrame
	if not frame then
		return
	end
	frame.Visible = #valores > 0
	for indice, valor in ipairs(valores) do
		local exibicao = if rotulos and rotulos[valor] then rotulos[valor] else valor
		local ativo = valor == padrao
		local cor = if ativo then UiTheme.acao else Color3.fromRGB(46, 56, 78)
		local chip = criarBotao(frame, "Chip_" .. indice, exibicao, cor, UDim2.fromOffset(66, 28))
		chip.LayoutOrder = indice
		chip.Size = UDim2.fromOffset(66, 28)
		chip.TextScaled = false
		chip.TextSize = 12
		chip.TextWrapped = false
		chip.TextTruncate = Enum.TextTruncate.AtEnd
		chip.TextColor3 = if ativo then Color3.new(1, 1, 1) else Color3.fromRGB(238, 244, 252)
		chip.Font = if ativo then UiTheme.CorpoBold else UiTheme.Corpo
		chip.TextStrokeTransparency = 0.82
		chip.ZIndex = 14
		local fundo = chip:FindFirstChild("Fundo")
		if fundo and fundo:IsA("GuiObject") then
			fundo.ZIndex = 13
			local borda = fundo:FindFirstChild("Borda")
			if borda and borda:IsA("UIStroke") then
				borda.Color = if ativo then Color3.fromRGB(150, 210, 255) else COR_BORDA_LINHA
				borda.Thickness = if ativo then 1.4 else 1.0
				borda.Transparency = if ativo then 0.2 else 0.35
			end
		end
		chip.MouseButton1Click:Connect(function()
			SfxPlayer.tocar("ui_select")
			chipAtual = valor
			refletirEscolha()
		end)
	end
end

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
			avisar("Selecione um item da lista")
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
	elseif tipo == "Meteoro" then
		local zona = tonumber(chipAtual)
		enviar("meteoro", { Zona = zona })
	elseif tipo == "Frenesi" then
		local mult = if chipAtual == "x5" then 5 else 2
		enviar("frenesi", { Multiplicador = mult, Minutos = 5 })
	elseif tipo == "Cristais" then
		local zona = tonumber(chipAtual)
		enviar("cristais", { Acao = atual.Chave, Zona = zona })
	elseif tipo == "WhitelistAdd" then
		enviar("whitelist", { Acao = "Adicionar", UserId = atual.UserId })
	elseif tipo == "WhitelistRemove" then
		enviar("whitelist", { Acao = "Remover", UserId = atual.UserId })
	end
end

local function aplicarCorBotao(botao: TextButton, cor: Color3)
	UiTheme.estadoBotao(botao, "normal", cor)
	botao.TextColor3 = UiTheme.Texto
	botao.TextStrokeTransparency = 0.68
	botao.Interactable = true
	botao.Active = true
	botao.Selectable = true
end

refletirEscolha = function()
	local atual = escolha
	local botao = botaoPrincipal
	local titulo = tituloAcao
	local dica = dicaAcao
	if not (botao and titulo and dica) then
		return
	end
	if not atual then
		titulo.Text = "Selecione um item da lista"
		dica.Text = "Lista montada a partir do jogo, sem nomes fixos."
		botao.Text = "Aguardando"
		aplicarCorBotao(botao, Color3.fromRGB(60, 66, 82))
		limparChips()
		chipAtual = ""
		return
	end
	titulo.Text = atual.Rotulo
	local tipo = atual.Tipo
	if tipo == "Interruptor" then
		local st = AdminController.estado()
		local ligado = if atual.Chave == "Voo" then st.Fly else st.Noclip
		local detalhe = if atual.Detalhe and atual.Detalhe ~= "" then " · " .. atual.Detalhe else ""
		dica.Text = (if ligado then "Estado atual: Ativado" else "Estado atual: Desativado") .. detalhe
		botao.Text = if ligado then "Desativar" else "Ativar"
		aplicarCorBotao(botao, if ligado then UiTheme.perigo else UiTheme.sucesso)
		definirChips({}, "")
	elseif tipo == "Preset" then
		dica.Text = "Ação imediata, auditada no servidor."
		botao.Text = "Executar"
		aplicarCorBotao(botao, UiTheme.sucesso)
		definirChips({}, "")
	elseif tipo == "Recurso" then
		local rotulos: { string } = {}
		for _, q in ipairs(AdminConfig.Quantidades) do
			table.insert(rotulos, q.Rotulo)
		end
		local padrao = if chipAtual ~= "" then chipAtual else "+1K"
		dica.Text = "Escolha a quantidade e aplique."
		botao.Text = "Conceder " .. padrao
		aplicarCorBotao(botao, UiTheme.sucesso)
		definirChips(rotulos, padrao)
	elseif tipo == "Pet" then
		local padrao = if chipAtual ~= "" then chipAtual else "Normal"
		dica.Text = "O pet entra no inventário com o estágio escolhido."
		botao.Text = "Conceder pet"
		aplicarCorBotao(botao, UiTheme.Roxo)
		definirChips(AdminConfig.Estagios, padrao, ROTULO_ESTAGIO)
	elseif tipo == "Pocao" then
		local padrao = if chipAtual ~= "" then chipAtual else "1"
		dica.Text = "Os frascos vão para o inventário de boosts."
		botao.Text = "Conceder poção"
		aplicarCorBotao(botao, UiTheme.Roxo)
		definirChips({ "1", "5", "10" }, padrao)
	elseif tipo == "Gear" then
		local padrao = if chipAtual ~= "" then chipAtual else "1"
		dica.Text = "Define o nível do Gear do executor."
		botao.Text = "Equipar nível"
		aplicarCorBotao(botao, UiTheme.Dourado)
		definirChips({ "1", "2", "3", "4", "5" }, padrao)
	elseif tipo == "Ponto" then
		dica.Text = "Teleporte imediato para o ponto escolhido."
		botao.Text = "Teleportar"
		aplicarCorBotao(botao, UiTheme.acao)
		definirChips({}, "")
	elseif tipo == "Jogador" then
		dica.Text = "Vai para perto do jogador escolhido."
		botao.Text = "Teleportar"
		aplicarCorBotao(botao, UiTheme.acao)
		definirChips({}, "")
	elseif tipo == "Meteoro" then
		local padrao = if chipAtual ~= "" then chipAtual else "1"
		dica.Text = "Dispara um meteoro na zona escolhida (ou aleatória)."
		botao.Text = "Disparar meteoro"
		aplicarCorBotao(botao, UiTheme.aviso)
		definirChips({ "1", "2", "3" }, padrao)
	elseif tipo == "Frenesi" then
		local padrao = if chipAtual ~= "" then chipAtual else "x2"
		dica.Text = "Ativa o frenesi global por 5 minutos."
		botao.Text = "Ativar frenesi"
		aplicarCorBotao(botao, UiTheme.aviso)
		definirChips({ "x2", "x5" }, padrao)
	elseif tipo == "Cristais" then
		local padrao = if chipAtual ~= "" then chipAtual else "1"
		dica.Text = "Quebra ou respawna os cristais da zona."
		botao.Text = "Executar"
		aplicarCorBotao(botao, UiTheme.sucesso)
		definirChips({ "1", "2", "3" }, padrao)
	elseif tipo == "WhitelistAdd" then
		dica.Text = "Somente o OP pode alterar a whitelist."
		botao.Text = "Adicionar"
		aplicarCorBotao(botao, UiTheme.sucesso)
		definirChips({}, "")
	elseif tipo == "WhitelistRemove" then
		dica.Text = "O OP nunca pode ser removido."
		botao.Text = "Remover"
		aplicarCorBotao(botao, UiTheme.perigo)
		definirChips({}, "")
	end
end

local function escolher(e: Escolha, linha: TextButton)
	SfxPlayer.tocar("ui_select")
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

local function criarTituloSecao(paginaAlvo: ScrollingFrame, texto: string, ordem: number, cor: Color3?)
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Secao_" .. ordem
	lbl.Size = UDim2.new(1, -8, 0, 18)
	lbl.BackgroundTransparency = 1
	lbl.Text = texto
	lbl.TextColor3 = cor or UiTheme.Dourado
	lbl.Font = UiTheme.CorpoBold
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextStrokeTransparency = 1
	lbl.LayoutOrder = ordem
	lbl.Parent = paginaAlvo
end

local function montarPetsOvos()
	local alvo = pagina("pets_ovos")
	if not alvo then
		return
	end
	local ordem = 0
	criarTituloSecao(alvo, "PETS", ordem, UiTheme.Roxo)
	ordem += 1
	for _, chaveOvo in ipairs(ORDEM_OVOS) do
		local ovo: any = (Config.Ovos :: any)[chaveOvo]
		if ovo then
			for _, petAny in ipairs(ovo.Pets) do
				local pet: any = petAny
				ordem += 1
				local nome = UiTheme.nomePet(tostring(pet.Nome))
				local raridade = ROTULO_RARIDADE[tostring(pet.Raridade)] or tostring(pet.Raridade)
				local linha = criarLinha(alvo, nome .. " · " .. tostring(ovo.Nome) .. " · " .. raridade, ordem)
				linha.Activated:Connect(function()
					escolher({ Tipo = "Pet", Chave = tostring(pet.Nome), Rotulo = nome }, linha)
				end)
			end
		end
	end
	criarTituloSecao(alvo, "POÇÕES", ordem, UiTheme.Roxo)
	ordem += 1
	for _, chave in ipairs(ORDEM_POCOES) do
		local item: any = (BoostConfig.Itens :: any)[chave]
		if type(item) == "table" then
			ordem += 1
			local nome = string.format(
				"Poção de %s +%d%% · %d min",
				tostring(item.Tipo),
				math.floor(item.Bonus * 100),
				math.floor(item.Duracao / 60)
			)
			local linha = criarLinha(alvo, nome, ordem)
			linha.Activated:Connect(function()
				escolher({ Tipo = "Pocao", Chave = chave, Rotulo = nome }, linha)
			end)
		end
	end
	criarTituloSecao(alvo, "GEAR", ordem, UiTheme.Ciano)
	ordem += 1
	for _, gearAny in ipairs(Config.Gear) do
		local gear: any = gearAny
		ordem += 1
		local nome = tostring(gear.Nome)
		local linha = criarLinha(alvo, "Nível " .. tostring(gear.Tier) .. " · " .. nome, ordem)
		linha.Activated:Connect(function()
			escolher({ Tipo = "Gear", Chave = tostring(gear.Tier), Rotulo = nome }, linha)
		end)
	end
end

local function montarEventos()
	local alvo = pagina("eventos")
	if not alvo then
		return
	end
	local ordem = 0
	criarTituloSecao(alvo, "EVENTOS / METEORO", ordem, UiTheme.Dourado)
	ordem += 1
	local linhaMeteoro = criarLinha(alvo, "Disparar meteoro (zona)", ordem)
	linhaMeteoro.Activated:Connect(function()
		escolher({ Tipo = "Meteoro", Chave = "meteoro", Rotulo = "Meteoro" }, linhaMeteoro)
	end)
	ordem += 1
	local linhaFrenesi = criarLinha(alvo, "Ativar frenesi global (5 min)", ordem)
	linhaFrenesi.Activated:Connect(function()
		escolher({ Tipo = "Frenesi", Chave = "frenesi", Rotulo = "Frenesi" }, linhaFrenesi)
	end)
	ordem += 1
	local linhaQuebrar = criarLinha(alvo, "Quebrar cristais da zona", ordem)
	linhaQuebrar.Activated:Connect(function()
		escolher({ Tipo = "Cristais", Chave = "Quebrar", Rotulo = "Quebrar cristais" }, linhaQuebrar)
	end)
	ordem += 1
	local linhaRespawn = criarLinha(alvo, "Respawnar cristais da zona", ordem)
	linhaRespawn.Activated:Connect(function()
		escolher({ Tipo = "Cristais", Chave = "Respawnar", Rotulo = "Respawnar cristais" }, linhaRespawn)
	end)
	ordem += 1
	for _, presetAny in ipairs(AdminConfig.Presets) do
		local preset: any = presetAny
		if preset.Grupo == "eventos" then
			ordem += 1
			local linha = criarLinha(alvo, tostring(preset.Nome) .. " · " .. tostring(preset.Descricao), ordem)
			linha.Activated:Connect(function()
				escolher({ Tipo = "Preset", Chave = tostring(preset.Id), Rotulo = tostring(preset.Nome) }, linha)
			end)
		end
	end
end

local function montarTeleporte()
	local alvo = pagina("teleporte")
	if not alvo then
		return
	end
	local ordem = 0
	criarTituloSecao(alvo, "PONTOS", ordem, UiTheme.Ciano)
	ordem += 1
	for _, chave in ipairs(AdminConfig.Pontos) do
		ordem += 1
		local nome = AdminConfig.NomesPontos[chave] or chave
		local linha = criarLinha(alvo, nome, ordem)
		linha.Activated:Connect(function()
			escolher({ Tipo = "Ponto", Chave = chave, Rotulo = nome }, linha)
		end)
	end
	criarTituloSecao(alvo, "JOGADORES", ordem, UiTheme.Ciano)
	ordem += 1
	for _, jogador in ipairs(Players:GetPlayers()) do
		ordem += 1
		local linha = criarLinha(alvo, "Jogador · " .. jogador.Name, ordem)
		linha.Activated:Connect(function()
			escolher({ Tipo = "Jogador", Chave = jogador.Name, Rotulo = jogador.Name }, linha)
		end)
	end
	criarTituloSecao(alvo, "UTILIDADES", ordem, UiTheme.Dourado)
	ordem += 1
	for _, presetAny in ipairs(AdminConfig.Presets) do
		local preset: any = presetAny
		if preset.Grupo == "teleporte" then
			ordem += 1
			local linha = criarLinha(alvo, tostring(preset.Nome) .. " · " .. tostring(preset.Descricao), ordem)
			linha.Activated:Connect(function()
				escolher({ Tipo = "Preset", Chave = tostring(preset.Id), Rotulo = tostring(preset.Nome) }, linha)
			end)
		end
	end
	if AdminController.estado().OP then
		criarTituloSecao(alvo, "WHITELIST (OP)", ordem, UiTheme.Roxo)
		ordem += 1
		for _, jogador in ipairs(Players:GetPlayers()) do
			ordem += 1
			local linha = criarLinha(alvo, "Adicionar · " .. jogador.Name .. " (ID " .. jogador.UserId .. ")", ordem)
			linha.Activated:Connect(function()
				escolher(
					{ Tipo = "WhitelistAdd", Chave = jogador.Name, Rotulo = jogador.Name, UserId = jogador.UserId },
					linha
				)
			end)
		end
		for _, userId in ipairs(AdminController.estado().Whitelist) do
			ordem += 1
			local linha = criarLinha(alvo, "Remover · ID " .. userId, ordem)
			linha.Activated:Connect(function()
				escolher({
					Tipo = "WhitelistRemove",
					Chave = tostring(userId),
					Rotulo = "ID " .. userId,
					UserId = userId,
				}, linha)
			end)
		end
	end
end

-- Interruptores ficam no topo da aba Economia.
local function montarInterruptoresNoTopo(paginaAlvo: ScrollingFrame, ordemInicio: number): number
	local ordem = ordemInicio
	-- Ordem própria por elemento evita título empatar com a última linha anterior.
	ordem += 1
	criarTituloSecao(paginaAlvo, "INTERRUPTORES", ordem, UiTheme.Roxo)
	for _, itemAny in ipairs(AdminConfig.Interruptores) do
		local item: any = itemAny
		ordem += 1
		local nome = ROTULO_INTERRUPTOR[tostring(item.Id)] or tostring(item.Nome)
		local linha = criarLinha(paginaAlvo, nome .. " · Desativado", ordem, 30)
		linhasToggle[tostring(item.Id)] = linha
		linha.Activated:Connect(function()
			escolher({
				Tipo = "Interruptor",
				Chave = tostring(item.Id),
				Rotulo = nome,
				Detalhe = tostring(item.Descricao),
			}, linha)
		end)
	end
	return ordem
end

local function montarEconomiaCompleta()
	local alvo = pagina("economia")
	if not alvo then
		return
	end
	local ordem = 0
	ordem = montarInterruptoresNoTopo(alvo, ordem)
	ordem += 1
	criarTituloSecao(alvo, "RECURSOS", ordem, UiTheme.Dourado)
	for _, recursoAny in ipairs(AdminConfig.Recursos) do
		local recurso: any = recursoAny
		ordem += 1
		local nome = tostring(recurso.Nome)
		local linha = criarLinha(alvo, nome, ordem, 30)
		linha.Activated:Connect(function()
			escolher({ Tipo = "Recurso", Chave = tostring(recurso.Chave), Rotulo = nome }, linha)
		end)
	end
	ordem += 1
	criarTituloSecao(alvo, "UTILIDADES", ordem, UiTheme.Dourado)
	for _, presetAny in ipairs(AdminConfig.Presets) do
		local preset: any = presetAny
		if preset.Grupo == "economia" then
			ordem += 1
			local linha = criarLinha(alvo, tostring(preset.Nome) .. " · " .. tostring(preset.Descricao), ordem)
			linha.Activated:Connect(function()
				escolher({ Tipo = "Preset", Chave = tostring(preset.Id), Rotulo = tostring(preset.Nome) }, linha)
			end)
		end
	end
end

local MONTADORES: { [string]: () -> () } = {
	economia = montarEconomiaCompleta,
	pets_ovos = montarPetsOvos,
	eventos = montarEventos,
	teleporte = montarTeleporte,
}

local construido: { [string]: boolean } = {}

local function reconstruir(id: string, forcar: boolean?)
	local alvo = pagina(id)
	if not alvo then
		return
	end
	if construido[id] and not forcar then
		return
	end
	for _, filho in ipairs(alvo:GetChildren()) do
		if filho:IsA("TextButton") or filho:IsA("TextLabel") then
			filho:Destroy()
		end
	end
	table.clear(linhasToggle)
	local montador = MONTADORES[id]
	if montador then
		montador()
	end
	construido[id] = true
end

local function acharAba(frame: Frame, id: string): TextButton?
	local direto = frame:FindFirstChild("Aba_" .. id)
	if direto and direto:IsA("TextButton") then
		return direto
	end
	local abas = frame:FindFirstChild("AbasAdmin")
	if abas then
		local dentro = abas:FindFirstChild("Aba_" .. id)
		if dentro and dentro:IsA("TextButton") then
			return dentro
		end
	end
	local achado = frame:FindFirstChild("Aba_" .. id, true)
	if achado and achado:IsA("TextButton") then
		return achado
	end
	return nil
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
		id = AdminConfig.Abas[1].Id
	end
	for _, aba in ipairs(AdminConfig.Abas) do
		local bt = acharAba(frame, aba.Id)
		if bt then
			local ativo = aba.Id == id
			UiTheme.estadoBotao(bt, "normal", if ativo then UiTheme.acao else Color3.fromRGB(38, 45, 62))
			bt.TextColor3 = if ativo then Color3.new(1, 1, 1) else Color3.fromRGB(215, 224, 240)
			bt.Font = if ativo then UiTheme.CorpoBold else UiTheme.Corpo
			bt.TextStrokeTransparency = if ativo then 0.55 else 0.82
			bt:SetAttribute("SemContorno", true)
			local fundo = bt:FindFirstChild("Fundo")
			if fundo and fundo:IsA("GuiObject") then
				local borda = fundo:FindFirstChild("Borda")
				if borda and borda:IsA("UIStroke") then
					borda.Color = if ativo then Color3.fromRGB(150, 210, 255) else COR_BORDA_LINHA
					borda.Thickness = if ativo then 1.5 else 1.0
					borda.Transparency = if ativo then 0.12 else 0.45
				end
			end
		end
	end
	escolha = nil
	chipAtual = ""
	reconstruir(id, false)
	refletirEscolha()
	AdminPanel.atualizar()
end

function AdminPanel.atualizar()
	local st = AdminController.estado()
	for _, aba in ipairs(AdminConfig.Abas) do
		local alvo = pagina(aba.Id)
		if alvo then
			alvo.BackgroundTransparency = 1
		end
	end
	for id, linha in pairs(linhasToggle) do
		local ligado = if id == "Voo" then st.Fly else st.Noclip
		local nome = ROTULO_INTERRUPTOR[id] or id
		linha.Text = nome .. " · " .. (if ligado then "Ativado" else "Desativado")
		linha.TextColor3 = if ligado then UiTheme.Verde else COR_TEXTO
		linha.TextStrokeTransparency = 0.85
	end
	if escolha and escolha.Tipo == "Interruptor" then
		refletirEscolha()
	end
end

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
	conteudo.Size = UDim2.new(1, -28, 1, -222)

	for _, filho in ipairs(conteudo:GetChildren()) do
		if filho:IsA("ScrollingFrame") then
			filho:Destroy()
		end
	end

	for _, aba in ipairs(AdminConfig.Abas) do
		local alvo = Instance.new("ScrollingFrame")
		alvo.Name = "Pagina_" .. aba.Id
		alvo.Size = UDim2.new(1, 0, 1, 0)
		alvo.BackgroundTransparency = 1
		alvo.BorderSizePixel = 0
		alvo.ScrollBarThickness = 8
		alvo.ScrollBarImageColor3 = COR_SCROLL
		alvo.ScrollBarImageTransparency = 0
		alvo.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
		alvo.ClipsDescendants = true
		alvo.CanvasSize = UDim2.new(0, 0, 0, 0)
		alvo.AutomaticCanvasSize = Enum.AutomaticSize.Y
		alvo.ScrollingDirection = Enum.ScrollingDirection.Y
		alvo.Visible = false
		alvo.Parent = conteudo
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 3)
		pad.PaddingBottom = UDim.new(0, 18)
		pad.PaddingLeft = UDim.new(0, 2)
		pad.PaddingRight = UDim.new(0, 20)
		pad.Parent = alvo
		local pilha = Instance.new("UIListLayout")
		pilha.Padding = UDim.new(0, 4)
		pilha.SortOrder = Enum.SortOrder.LayoutOrder
		pilha.Parent = alvo
	end

	local barra = Instance.new("Frame")
	barra.Name = "BarraAcao"
	barra.Position = UDim2.new(0, 14, 1, -116)
	barra.Size = UDim2.new(1, -28, 0, 92)
	barra.BackgroundColor3 = Color3.fromRGB(24, 29, 42)
	barra.BorderSizePixel = 0
	barra.Parent = janela
	local cantoBarra = Instance.new("UICorner")
	cantoBarra.CornerRadius = UDim.new(0, 12)
	cantoBarra.Parent = barra
	local bordaBarra = Instance.new("UIStroke")
	bordaBarra.Color = Color3.fromRGB(70, 88, 120)
	bordaBarra.Thickness = 1.2
	bordaBarra.Transparency = 0.25
	bordaBarra.Parent = barra

	local titulo = Instance.new("TextLabel")
	titulo.Name = "AcaoTitulo"
	titulo.Position = UDim2.new(0, 14, 0, 6)
	titulo.Size = UDim2.new(1, -28, 0, 20)
	titulo.Text = "Selecione um item da lista"
	titulo.TextXAlignment = Enum.TextXAlignment.Left
	titulo.TextScaled = true
	titulo.TextWrapped = false
	titulo.TextTruncate = Enum.TextTruncate.AtEnd
	titulo.Parent = barra
	estilizarTexto(titulo, 15)
	local limiteTitulo = Instance.new("UITextSizeConstraint")
	limiteTitulo.MinTextSize = 12
	limiteTitulo.MaxTextSize = 15
	limiteTitulo.Parent = titulo

	local dica = Instance.new("TextLabel")
	dica.Name = "AcaoDica"
	dica.Position = UDim2.new(0, 14, 0, 25)
	dica.Size = UDim2.new(1, -28, 0, 17)
	dica.Text = "Lista montada a partir do jogo, sem nomes fixos."
	dica.TextXAlignment = Enum.TextXAlignment.Left
	dica.TextTruncate = Enum.TextTruncate.AtEnd
	dica.Parent = barra
	estilizarTexto(dica, 13)
	dica.TextColor3 = Color3.fromRGB(232, 240, 250)

	local chips = Instance.new("ScrollingFrame")
	chips.Name = "Chips"
	chips.Position = UDim2.new(0, 14, 0, 46)
	chips.Size = UDim2.new(1, -232, 0, 26)
	chips.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
	chips.BackgroundTransparency = 0.05
	chips.BorderSizePixel = 0
	chips.ScrollBarThickness = 0
	chips.CanvasSize = UDim2.new(0, 0, 0, 0)
	chips.AutomaticCanvasSize = Enum.AutomaticSize.X
	chips.ScrollingDirection = Enum.ScrollingDirection.X
	chips.ClipsDescendants = true
	chips.Parent = barra
	local fila = Instance.new("UIListLayout")
	fila.FillDirection = Enum.FillDirection.Horizontal
	fila.Padding = UDim.new(0, 6)
	fila.SortOrder = Enum.SortOrder.LayoutOrder
	fila.Parent = chips

	local principal =
		criarBotao(barra, "BtPrincipal", "Aguardando", Color3.fromRGB(60, 66, 82), UDim2.fromOffset(196, 38))
	principal.AnchorPoint = Vector2.new(1, 0)
	principal.Position = UDim2.new(1, -14, 0, 42)
	principal.Size = UDim2.fromOffset(196, 38)
	principal.TextSize = 14
	principal.MouseButton1Click:Connect(aplicarEscolha)

	tituloAcao, dicaAcao, chipsFrame, botaoPrincipal = titulo, dica, chips, principal
	painel = janela

	AdminPanel.mostrarAba(AdminConfig.Abas[1].Id)
	AdminPanel.atualizar()
end

return AdminPanel
