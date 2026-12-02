--!strict
-- Interface dark-mode do Aether Forge: HUD, janelas e botões validados no servidor.
local Players = game:GetService("Players")

local Hud = {}
local jogador = Players.LocalPlayer
local evento: RemoteEvent
local gui: ScreenGui
local estado: { [string]: any } = {}
local janelaAtual = ""

-- Cria um botão pequeno com texto e callback.
local function botao(pai: Instance, nome: string, texto: string, pos: UDim2, clique: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = nome
	b.Size = UDim2.new(1, -16, 0, 34)
	b.Position = pos
	b.BackgroundColor3 = Color3.fromRGB(48, 58, 78)
	b.Text = texto
	b.TextColor3 = Color3.fromRGB(235, 240, 250)
	b.TextSize = 14
	b.Font = Enum.Font.Gotham
	b.BorderSizePixel = 0
	b.Parent = pai
	b.MouseButton1Click:Connect(clique)
	return b
end

-- Monta toda a interface e guarda o RemoteEvent de comandos.
function Hud.criar(eventoRemoto: RemoteEvent)
	evento = eventoRemoto
	gui = Instance.new("ScreenGui")
	gui.Name = "AetherHud"
	gui.ResetOnSpawn = false
	gui.Parent = jogador:WaitForChild("PlayerGui")

	local fundo = Color3.fromRGB(18, 22, 32)
	local texto = Color3.fromRGB(235, 242, 255)

	-- Barra superior de nível, patente e XP.
	local topo = Instance.new("Frame")
	topo.Name = "BarraTopo"
	topo.Size = UDim2.new(0, 520, 0, 66)
	topo.Position = UDim2.new(0.5, -260, 0, 10)
	topo.BackgroundColor3 = fundo
	topo.BackgroundTransparency = 0.15
	topo.BorderSizePixel = 0
	topo.Parent = gui

	local nivel = Instance.new("TextLabel")
	nivel.Name = "Nivel"
	nivel.Size = UDim2.new(1, -20, 0, 26)
	nivel.Position = UDim2.new(0, 10, 0, 4)
	nivel.BackgroundTransparency = 1
	nivel.Text = "Nv.1 - Aprendiz"
	nivel.TextColor3 = Color3.fromRGB(255, 215, 110)
	nivel.TextSize = 20
	nivel.Font = Enum.Font.GothamBold
	nivel.TextXAlignment = Enum.TextXAlignment.Left
	nivel.Parent = topo

	local xpFundo = Instance.new("Frame")
	xpFundo.Name = "XpFundo"
	xpFundo.Size = UDim2.new(1, -20, 0, 14)
	xpFundo.Position = UDim2.new(0, 10, 0, 36)
	xpFundo.BackgroundColor3 = Color3.fromRGB(50, 55, 70)
	xpFundo.Parent = topo
	local xpBarra = Instance.new("Frame")
	xpBarra.Name = "XpBarra"
	xpBarra.Size = UDim2.new(0, 0, 1, 0)
	xpBarra.BackgroundColor3 = Color3.fromRGB(90, 230, 170)
	xpBarra.Parent = xpFundo
	local xpTexto = Instance.new("TextLabel")
	xpTexto.Name = "XpTexto"
	xpTexto.Size = UDim2.new(1, -20, 0, 16)
	xpTexto.Position = UDim2.new(0, 10, 0, 50)
	xpTexto.BackgroundTransparency = 1
	xpTexto.Text = "XP 0 / 100"
	xpTexto.TextColor3 = texto
	xpTexto.TextSize = 12
	xpTexto.Font = Enum.Font.Gotham
	xpTexto.TextXAlignment = Enum.TextXAlignment.Left
	xpTexto.Parent = topo

	-- Painel lateral com ouro, mochila e multiplicadores.
	local lateral = Instance.new("Frame")
	lateral.Name = "Lateral"
	lateral.Size = UDim2.new(0, 230, 0, 116)
	lateral.Position = UDim2.new(1, -240, 0, 10)
	lateral.BackgroundColor3 = fundo
	lateral.BackgroundTransparency = 0.15
	lateral.BorderSizePixel = 0
	lateral.Parent = gui
	for i, nome in ipairs({ "Ouro", "Mochila", "Mult" }) do
		local l = Instance.new("TextLabel")
		l.Name = nome
		l.Size = UDim2.new(1, -16, 0, 28)
		l.Position = UDim2.new(0, 8, 0, 8 + (i - 1) * 34)
		l.BackgroundTransparency = 1
		l.Text = nome
		l.TextColor3 = texto
		l.TextSize = 15
		l.Font = Enum.Font.GothamSemibold
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = lateral
	end

	-- Mensagens curtas na parte superior.
	local aviso = Instance.new("TextLabel")
	aviso.Name = "Aviso"
	aviso.Size = UDim2.new(0, 520, 0, 34)
	aviso.Position = UDim2.new(0.5, -260, 0, 84)
	aviso.BackgroundTransparency = 1
	aviso.Text = ""
	aviso.TextColor3 = Color3.fromRGB(255, 235, 150)
	aviso.TextSize = 16
	aviso.Font = Enum.Font.GothamBold
	aviso.TextStrokeTransparency = 0.5
	aviso.Parent = gui

	-- Botões de acesso rápido.
	local botoes = Instance.new("Frame")
	botoes.Name = "Botoes"
	botoes.Size = UDim2.new(0, 330, 0, 46)
	botoes.Position = UDim2.new(0.5, -165, 1, -56)
	botoes.BackgroundTransparency = 1
	botoes.Parent = gui
	botao(botoes, "BtPets", "Pets", UDim2.new(0, 0, 0, 0), function() Hud.alternar("Pets") end).Size = UDim2.new(0, 100, 0, 40)
	botao(botoes, "BtGear", "Gear", UDim2.new(0, 115, 0, 0), function() Hud.alternar("Gear") end).Size = UDim2.new(0, 100, 0, 40)
	botao(botoes, "BtLoja", "Loja", UDim2.new(0, 230, 0, 0), function() Hud.alternar("Loja") end).Size = UDim2.new(0, 100, 0, 40)

	-- Janela de pets com lista reorganizada a cada atualização.
	local pets = Instance.new("Frame")
	pets.Name = "JanelaPets"
	pets.Size = UDim2.new(0, 340, 0, 340)
	pets.Position = UDim2.new(0, 12, 0.2, 0)
	pets.BackgroundColor3 = fundo
	pets.BackgroundTransparency = 0.1
	pets.Visible = false
	pets.Parent = gui
	local listaPets = Instance.new("ScrollingFrame")
	listaPets.Name = "Lista"
	listaPets.Size = UDim2.new(1, -16, 1, -80)
	listaPets.Position = UDim2.new(0, 8, 0, 8)
	listaPets.CanvasSize = UDim2.new(0, 0, 0, 0)
	listaPets.ScrollBarThickness = 6
	listaPets.Parent = pets
	botao(pets, "Melhores", "Equipar Melhores", UDim2.new(0, 8, 1, -68), function() evento:FireServer("Pet", { Acao = "Melhores" }) end)
	botao(pets, "Limpar", "Excluir Repetidos", UDim2.new(0, 8, 1, -34), function() evento:FireServer("Pet", { Acao = "Limpar" }) end)

	-- Janela de gear e upgrades.
	local gear = Instance.new("Frame")
	gear.Name = "JanelaGear"
	gear.Size = UDim2.new(0, 340, 0, 300)
	gear.Position = UDim2.new(1, -352, 0.2, 0)
	gear.BackgroundColor3 = fundo
	gear.BackgroundTransparency = 0.1
	gear.Visible = false
	gear.Parent = gui
	for i, nome in ipairs({ "Atual", "Proximo", "Custo" }) do
		local l = Instance.new("TextLabel")
		l.Name = nome
		l.Size = UDim2.new(1, -16, 0, 26)
		l.Position = UDim2.new(0, 8, 0, 8 + (i - 1) * 30)
		l.BackgroundTransparency = 1
		l.TextColor3 = texto
		l.TextSize = 15
		l.Font = Enum.Font.GothamSemibold
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = gear
	end
	botao(gear, "Evoluir", "Evoluir Gear", UDim2.new(0, 8, 0, 104), function() evento:FireServer("EvoluirGear") end)
	for i, chave in ipairs({ "Mochila", "Velocidade", "SlotPet" }) do
		botao(gear, "Up_" .. chave, "Upgrade " .. chave, UDim2.new(0, 8, 0, 148 + (i - 1) * 40), function()
			evento:FireServer("Upgrade", chave)
		end)
	end

	-- Janela da loja de ovos.
	local loja = Instance.new("Frame")
	loja.Name = "JanelaLoja"
	loja.Size = UDim2.new(0, 340, 0, 190)
	loja.Position = UDim2.new(0.5, -170, 0.22, 0)
	loja.BackgroundColor3 = fundo
	loja.BackgroundTransparency = 0.1
	loja.Visible = false
	loja.Parent = gui
	for i, chave in ipairs({ "Pedra", "Cristalino", "Cosmico" }) do
		botao(loja, "Ovo_" .. chave, "Comprar " .. chave, UDim2.new(0, 8, 0, 8 + (i - 1) * 44), function()
			evento:FireServer("ComprarOvo", chave)
		end)
	end
end

-- Alterna a visibilidade de uma janela.
function Hud.alternar(nome: string)
	janelaAtual = if janelaAtual == nome then "" else nome
	for _, janela in ipairs({ "JanelaPets", "JanelaGear", "JanelaLoja" }) do
		local alvo = gui:FindFirstChild(janela)
		if alvo and alvo:IsA("Frame") then
			alvo.Visible = janela == "Janela" .. janelaAtual
		end
	end
end

-- Atualiza todos os números e listas com o estado enviado pelo servidor.
function Hud.atualizar(dados: { [string]: any })
	estado = dados
	local topo = gui:FindFirstChild("BarraTopo") :: Frame
	topo.Nivel.Text = "Nv." .. dados.Nivel .. " - " .. dados.Patente
	local necessario = math.max(1, dados.XpNecessario)
	topo.XpFundo.XpBarra.Size = UDim2.new(math.clamp(dados.XP / necessario, 0, 1), 0, 1, 0)
	topo.XpTexto.Text = "XP " .. dados.XP .. " / " .. dados.XpNecessario

	local lateral = gui:FindFirstChild("Lateral") :: Frame
	lateral.Ouro.Text = "Ouro: " .. dados.Ouro
	lateral.Mochila.Text = "Mochila: " .. dados.Fragmentos .. " / " .. dados.Capacidade
	lateral.Mult.Text = "x" .. math.floor(dados.MultOuro * 100) / 100 .. " ouro | x" .. math.floor(dados.MultXp * 100) / 100 .. " XP"

	local gear = gui:FindFirstChild("JanelaGear") :: Frame
	local proximo = math.min(dados.GearTier + 1, 5)
	gear.Atual.Text = "Atual: " .. dados.GearNome .. " (Tier " .. dados.GearTier .. ")"
	gear.Proximo.Text = "Próximo: Tier " .. proximo
	gear.Custo.Text = "Poder vem do Gear; evolua para extrair mais"

	local lista = gui.JanelaPets.Lista :: ScrollingFrame
	lista:ClearAllChildren()
	local y = 0
	for nome, quantidade in pairs(dados.InventarioPets) do
		local equipado = false
		for _, n in ipairs(dados.PetsEquipados) do
			if n == nome then equipado = true end
		end
		botao(lista, "Pet_" .. nome, (equipado and "[EQUIPADO] " or "[EQUIPAR] ") .. nome .. " x" .. quantidade, UDim2.new(0, 0, 0, y), function()
			evento:FireServer("Pet", { Acao = "Equipar", Nome = nome })
		end)
		y += 40
	end
	lista.CanvasSize = UDim2.new(0, 0, 0, y)
end

-- Mostra uma mensagem temporária no topo.
function Hud.mensagem(texto: string)
	local aviso = gui:FindFirstChild("Aviso") :: TextLabel
	aviso.Text = texto
	task.delay(3, function()
		if aviso.Text == texto then aviso.Text = "" end
	end)
end

return Hud
