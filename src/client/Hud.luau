--!strict
-- Interface dark-mode do Aether Forge: HUD, janelas, fusão, runas e progressão.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiTheme = require(script.Parent.UiTheme)
local MonetizationConfig = require(ReplicatedStorage.Shared.MonetizationConfig)
local monetCmd = ReplicatedStorage:WaitForChild("MonetizationCmd")

local Hud = {}
local passesOwned: { [string]: boolean } = {}
local jogador = Players.LocalPlayer
local evento: RemoteEvent
local gui: ScreenGui
local janelaAtual = ""

local function botao(pai: Instance, nome: string, texto: string, pos: UDim2, clique: () -> (), tam: UDim2?): TextButton
	local b = Instance.new("TextButton")
	b.Name = nome
	b.Size = tam or UDim2.new(1, -16, 0, 34)
	b.Position = pos
	b.BackgroundColor3 = Color3.fromRGB(48, 58, 78)
	b.Text = texto
	b.TextColor3 = Color3.fromRGB(235, 240, 250)
	b.TextSize = 13
	b.Font = Enum.Font.Gotham
	b.BorderSizePixel = 0
	b.Parent = pai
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
	l.Font = Enum.Font.GothamSemibold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = pai
	return l
end

local function janela(nome: string, pos: UDim2, altura: number): Frame
	local f = Instance.new("Frame")
	f.Name = nome
	f.Size = UDim2.new(0, 360, 0, altura)
	f.Position = pos
	f.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
	f.BackgroundTransparency = 0.12
	f.Visible = false
	f.Parent = gui
	return f
end

function Hud.criar(eventoRemoto: RemoteEvent)
	evento = eventoRemoto
	gui = Instance.new("ScreenGui")
	gui.Name = "AetherHud"
	gui.ResetOnSpawn = false
	gui.Parent = jogador:WaitForChild("PlayerGui")

	-- Barra superior: nível, XP e combo.
	local topo = Instance.new("Frame")
	topo.Name = "BarraTopo"
	topo.Size = UDim2.new(0, 520, 0, 66)
	topo.Position = UDim2.new(0.5, -260, 0, 10)
	topo.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
	topo.BackgroundTransparency = 0.15
	topo.Parent = gui
	rotulo(topo, "Nivel", "Nv.1 - Aprendiz", UDim2.new(0, 10, 0, 4), Color3.fromRGB(255, 215, 110), 20)
	local fundoXp = Instance.new("Frame")
	fundoXp.Name, fundoXp.Size, fundoXp.Position, fundoXp.BackgroundColor3, fundoXp.Parent = "XpFundo", UDim2.new(1, -20, 0, 14), UDim2.new(0, 10, 0, 36), Color3.fromRGB(50, 55, 70), topo
	local barraXp = Instance.new("Frame")
	barraXp.Name, barraXp.Size, barraXp.BackgroundColor3, barraXp.Parent = "XpBarra", UDim2.new(0, 0, 1, 0), Color3.fromRGB(90, 230, 170), fundoXp
	rotulo(topo, "XpTexto", "XP 0 / 100", UDim2.new(0, 10, 0, 50), nil, 12)
	rotulo(topo, "Combo", "", UDim2.new(0, 350, 0, 4), Color3.fromRGB(255, 160, 80), 18)

	-- Painel lateral com ouro, gemas, mochila e multiplicadores.
	local lateral = Instance.new("Frame")
	lateral.Name = "Lateral"
	lateral.Size = UDim2.new(0, 230, 0, 150)
	lateral.Position = UDim2.new(1, -240, 0, 10)
	lateral.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
	lateral.BackgroundTransparency = 0.15
	lateral.Parent = gui
	rotulo(lateral, "Ouro", "Ouro: 0", UDim2.new(0, 8, 0, 6), Color3.fromRGB(255, 215, 110))
	rotulo(lateral, "Gemas", "Gemas: 0", UDim2.new(0, 8, 0, 34), Color3.fromRGB(140, 230, 255))
	rotulo(lateral, "Mochila", "Mochila: 0 / 100", UDim2.new(0, 8, 0, 62))
	rotulo(lateral, "Mult", "x1 ouro | x1 XP", UDim2.new(0, 8, 0, 90), nil, 13)
	rotulo(lateral, "Prestigio", "Rebirth 0", UDim2.new(0, 8, 0, 116), Color3.fromRGB(200, 150, 255), 13)

	local aviso = Instance.new("TextLabel")
	aviso.Name, aviso.Size, aviso.Position, aviso.BackgroundTransparency, aviso.Text, aviso.TextColor3, aviso.TextSize, aviso.Font, aviso.TextStrokeTransparency, aviso.Parent = "Aviso", UDim2.new(0, 620, 0, 34), UDim2.new(0.5, -310, 0, 84), 1, "", Color3.fromRGB(255, 235, 150), 16, Enum.Font.GothamBold, 0.5, gui
	local anuncio = Instance.new("TextLabel")
	anuncio.Name, anuncio.Size, anuncio.Position, anuncio.BackgroundTransparency, anuncio.Text, anuncio.TextColor3, anuncio.TextSize, anuncio.Font, anuncio.TextStrokeTransparency, anuncio.Parent = "Anuncio", UDim2.new(0, 800, 0, 50), UDim2.new(0.5, -400, 0, 120), 1, "", Color3.fromRGB(255, 170, 90), 24, Enum.Font.GothamBold, 0.5, gui

	-- Botões de acesso rápido em duas linhas.
	local botoes = Instance.new("Frame")
	botoes.Name, botoes.Size, botoes.Position, botoes.BackgroundTransparency, botoes.Parent = "Botoes", UDim2.new(0, 330, 0, 190), UDim2.new(0.5, -165, 1, -200), 1, gui
	botao(botoes, "BtPets", "Pets", UDim2.new(0, 0, 0, 0), function() Hud.alternar("Pets") end, UDim2.new(0, 100, 0, 40))
	botao(botoes, "BtGear", "Gear", UDim2.new(0, 115, 0, 0), function() Hud.alternar("Gear") end, UDim2.new(0, 100, 0, 40))
	botao(botoes, "BtLoja", "Loja", UDim2.new(0, 230, 0, 0), function() Hud.alternar("Loja") end, UDim2.new(0, 100, 0, 40))
	botao(botoes, "BtMissoes", "Missoes", UDim2.new(0, 0, 0, 50), function() Hud.alternar("Missoes") end, UDim2.new(0, 100, 0, 40))
	botao(botoes, "BtPresentes", "Presentes", UDim2.new(0, 115, 0, 50), function() Hud.alternar("Presentes") end, UDim2.new(0, 100, 0, 40))
	botao(botoes, "BtCodigos", "Codigos", UDim2.new(0, 230, 0, 50), function() Hud.alternar("Codigos") end, UDim2.new(0, 100, 0, 40))
	botao(botoes, "BtRobux", "Loja Robux", UDim2.new(0, 0, 0, 100), function() Hud.alternar("Robux") end, UDim2.new(0, 330, 0, 36))
	botao(botoes, "BtVenderAgora", "Vender Agora", UDim2.new(0, 0, 0, 142), function()
		if passesOwned.MestreForja then monetCmd:FireServer("VenderAgora") else Hud.aviso("Requer Mestre Forja - 10 R$") end
	end, UDim2.new(0, 330, 0, 36))

	-- Pets: lista, ações e aba de fusão.
	local pets = janela("JanelaPets", UDim2.new(0, 12, 0.18, 0), 430)
	rotulo(pets, "TituloFusao", "--- FUSAO (3 iguais) ---", UDim2.new(0, 8, 0, 4), Color3.fromRGB(255, 215, 90))
	local lista = Instance.new("ScrollingFrame")
	lista.Name, lista.Size, lista.Position, lista.ScrollBarThickness, lista.Parent = "Lista", UDim2.new(1, -16, 1, -110), UDim2.new(0, 8, 0, 32), 6, pets
	botao(pets, "Melhores", "Equipar Melhores", UDim2.new(0, 8, 1, -74), function() evento:FireServer("Pet", { Acao = "Melhores" }) end)
	botao(pets, "LimparComuns", "Auto-Excluir Comuns", UDim2.new(0, 8, 1, -38), function() evento:FireServer("Pet", { Acao = "LimparComuns" }) end)

	-- Gear: tiers e upgrades.
	local gear = janela("JanelaGear", UDim2.new(1, -372, 0.18, 0), 300)
	rotulo(gear, "Atual", "Atual: Tier 1", UDim2.new(0, 8, 0, 8))
	rotulo(gear, "Proximo", "Proximo: Tier 2", UDim2.new(0, 8, 0, 38))
	rotulo(gear, "Custo", "Evolua para extrair mais", UDim2.new(0, 8, 0, 68), nil, 12)
	botao(gear, "Evoluir", "Evoluir Gear", UDim2.new(0, 8, 0, 100), function() evento:FireServer("EvoluirGear") end)
	for i, chave in ipairs({ "Mochila", "Velocidade", "SlotPet" }) do
		botao(gear, "Up_" .. chave, "Upgrade " .. chave, UDim2.new(0, 8, 0, 144 + (i - 1) * 40), function() evento:FireServer("Upgrade", chave) end)
	end

	-- Loja: ovos, runas e rebirth.
	local loja = janela("JanelaLoja", UDim2.new(0.5, -180, 0.2, 0), 360)
	rotulo(loja, "TituloOvos", "--- OVOS ---", UDim2.new(0, 8, 0, 4), Color3.fromRGB(255, 215, 90))
	for i, chave in ipairs({ "Pedra", "Cristalino", "Cosmico" }) do
		botao(loja, "Ovo_" .. chave, "Comprar " .. chave, UDim2.new(0, 8, 0, 32 + (i - 1) * 36), function() evento:FireServer("ComprarOvo", chave) end)
	end
	rotulo(loja, "TituloRunas", "--- RUNOS COM GEMAS ---", UDim2.new(0, 8, 0, 148), Color3.fromRGB(140, 230, 255))
	for i, chave in ipairs({ "Magnetica", "Sorte", "Velocidade" }) do
		botao(loja, "Runa_" .. chave, "Comprar " .. chave, UDim2.new(0, 8, 0, 176 + (i - 1) * 36), function() evento:FireServer("Runa", chave) end)
	end
	botao(loja, "BtRebirth", "REBIRTH (Nv.8 + 25k)", UDim2.new(0, 8, 0, 292), function() evento:FireServer("Rebirth") end, UDim2.new(1, -16, 0, 44))

	-- Missões com progresso e resgate.
	local missoes = janela("JanelaMissoes", UDim2.new(0, 12, 0.5, 0), 230)
	for i = 1, 3 do
		rotulo(missoes, "Missao" .. i, "Missao " .. i .. " - 0/0", UDim2.new(0, 8, 0, 8 + (i - 1) * 70), nil, 13)
		botao(missoes, "Resgatar" .. i, "Resgatar", UDim2.new(0, 8, 0, 34 + (i - 1) * 70), function() evento:FireServer("Missao", i) end, UDim2.new(1, -16, 0, 30))
	end

	-- Presentes por tempo online.
	local presentes = janela("JanelaPresentes", UDim2.new(1, -372, 0.5, 0), 230)
	for i = 1, 6 do
		botao(presentes, "Presente" .. i, "Presente " .. i .. " (" .. i .. " min)", UDim2.new(0, 8, 0, 6 + (i - 1) * 36), function() evento:FireServer("Presente", i) end)
	end

	-- Códigos promocionais.
	local codigos = janela("JanelaCodigos", UDim2.new(0.5, -180, 0.55, 0), 150)
	local caixa = Instance.new("TextBox")
	caixa.Name, caixa.Size, caixa.Position, caixa.BackgroundColor3, caixa.Text, caixa.TextColor3, caixa.TextSize, caixa.Font, caixa.Parent = "Campo", UDim2.new(1, -16, 0, 40), UDim2.new(0, 8, 0, 8), Color3.fromRGB(40, 48, 64), "", Color3.new(1, 1, 1), 16, Enum.Font.Gotham, codigos
	botao(codigos, "BtCodigo", "Resgatar Codigo", UDim2.new(0, 8, 0, 58), function() if caixa.Text ~= "" then evento:FireServer("Codigo", caixa.Text) end end)

	-- Loja Robux: grade dos 11 passes.
	local robux = janela("JanelaRobux", UDim2.new(0.5, -240, 0.15, 0), 420)
	for i, pass in ipairs(MonetizationConfig.GamePasses) do
		local col = (i - 1) % 2
		local lin = math.floor((i - 1) / 2)
		local cartao = botao(robux, "Pass_" .. pass.Chave, pass.Nome .. " - " .. pass.Preco .. " R$", UDim2.new(0, 8 + col * 172, 0, 8 + lin * 70), function()
			if pass.GamePassId > 0 then monetCmd:FireServer("Comprar", pass.Chave) else Hud.aviso("Passe " .. pass.Nome .. " ainda sem ID - em breve") end
		end, UDim2.new(0, 164, 0, 62))
		if pass.Destaque then cartao.BackgroundColor3 = UiTheme.Dourado end
		if pass.Badge then cartao.Text = pass.Nome .. " ★ " .. pass.Preco .. " R$" end
	end
end

-- Recebe o estado de monetização do servidor.
function Hud.monetizacao(d: { [string]: any })
	passesOwned = {}
	for _, chave in ipairs(d.Passes or {}) do passesOwned[chave] = true end
	local botaoVenda = gui:FindFirstChild("Botoes"):FindFirstChild("BtVenderAgora")
	if botaoVenda then botaoVenda.Text = passesOwned.MestreForja and "Vender Agora" or "🔒 Vender 10 R$" end
	local janelaRobux = gui:FindFirstChild("JanelaRobux")
	if janelaRobux then
		for _, pass in ipairs(MonetizationConfig.GamePasses) do
			local cartao = janelaRobux:FindFirstChild("Pass_" .. pass.Chave)
			if cartao and passesOwned[pass.Chave] then
				cartao.Text = "ADQUIRIDO ✔ " .. pass.Nome
				cartao.BackgroundColor3 = UiTheme.Verde
			end
		end
	end
end

function Hud.alternar(nome: string)
	janelaAtual = if janelaAtual == nome then "" else nome
	for _, n in ipairs({ "JanelaPets", "JanelaGear", "JanelaLoja", "JanelaMissoes", "JanelaPresentes", "JanelaCodigos", "JanelaRobux" }) do
		local alvo = gui:FindFirstChild(n)
		if alvo and alvo:IsA("Frame") then alvo.Visible = n == "Janela" .. janelaAtual end
	end
end

function Hud.aviso(texto: string)
	local a = gui:FindFirstChild("Aviso") :: TextLabel
	a.Text = texto
	task.delay(3, function() if a.Text == texto then a.Text = "" end end)
end

function Hud.anunciar(texto: string)
	local a = gui:FindFirstChild("Anuncio") :: TextLabel
	a.Text = texto
	task.delay(5, function() if a.Text == texto then a.Text = "" end end)
end

-- Atualiza números, listas, missões e opções de fusão.
function Hud.atualizar(d: { [string]: any })
	local topo = gui:FindFirstChild("BarraTopo") :: Frame
	topo.Nivel.Text = "Nv." .. d.Nivel .. " - " .. d.Patente
	topo.XpFundo.XpBarra.Size = UDim2.new(math.clamp(d.XP / math.max(1, d.XpNecessario), 0, 1), 0, 1, 0)
	topo.XpTexto.Text = "XP " .. d.XP .. " / " .. d.XpNecessario
	topo.Combo.Text = d.Combo > 1 and ("COMBO x" .. d.Combo) or ""

	local lat = gui:FindFirstChild("Lateral") :: Frame
	lat.Ouro.Text = "Ouro: " .. d.Ouro
	lat.Gemas.Text = "Gemas: " .. d.Gemas
	lat.Mochila.Text = "Mochila: " .. d.Fragmentos .. " / " .. d.Capacidade
	lat.Mult.Text = "x" .. math.floor(d.MultOuro * 100) / 100 .. " ouro | x" .. math.floor(d.MultXp * 100) / 100 .. " XP"
	lat.Prestigio.Text = "Rebirth " .. d.Rebirths

	local gear = gui:FindFirstChild("JanelaGear") :: Frame
	gear.Atual.Text = "Atual: " .. d.GearNome .. " (Tier " .. d.GearTier .. ")"
	gear.Proximo.Text = "Proximo: Tier " .. math.min(d.GearTier + 1, 5)

	local lista = gui:FindFirstChild("JanelaPets").Lista :: ScrollingFrame
	lista:ClearAllChildren()
	local y = 0
	for chave, qtd in pairs(d.InventarioPets) do
		local eq = false
		for _, c in ipairs(d.PetsEquipados) do if c == chave then eq = true end end
		botao(lista, "Pet_" .. chave, (eq and "[EQUIPADO] " or "[EQUIPAR] ") .. chave .. " x" .. qtd, UDim2.new(0, 0, 0, y), function() evento:FireServer("Pet", { Acao = "Equipar", Nome = chave }) end)
		y += 34
		if qtd >= 3 and not string.find(chave, "|Etereo") then
			local proximo = string.find(chave, "|Dourado") and "Etereo" or "Dourado"
			botao(lista, "Fusao_" .. chave, "FUNDIR 3 -> " .. proximo, UDim2.new(0, 0, 0, y), function() evento:FireServer("Fusao", chave) end)
			y += 34
		end
	end
	lista.CanvasSize = UDim2.new(0, 0, 0, y)

	local missoes = gui:FindFirstChild("JanelaMissoes") :: Frame
	for i, m in ipairs(d.Missoes) do
		local nome = if m.Tipo == 1 then "Extraia 30 cristais" elseif m.Tipo == 2 then "Venda 1000 de Ouro" else "Choque 2 ovos"
		local meta = if m.Tipo == 1 then 30 elseif m.Tipo == 2 then 1000 else 2
		missoes["Missao" .. i].Text = nome .. " - " .. math.min(m.Progresso, meta) .. "/" .. meta
	end

	local presentes = gui:FindFirstChild("JanelaPresentes") :: Frame
	for i = 1, 6 do
		local ja = d.GiftsColetados[i] == true
		presentes["Presente" .. i].Text = ja and ("Presente " .. i .. " [COLETADO]") or ("Presente " .. i .. " (libera no tempo)")
	end
end

return Hud
