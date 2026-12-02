--!strict
-- Servidor autoritativo do Aether Forge: toda regra e validação vive aqui.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("GameConfig"))
local Economy = require(Shared:WaitForChild("Economy"))
local Builder = require(script.Parent.WorldBuilder)
local DataManager = require(script.Parent.DataManager)

if not workspace:FindFirstChild("AetherForge") then
	Builder.build()
end
local root = workspace:WaitForChild("AetherForge") :: Folder
local cristaisFolder = root:WaitForChild("Cristais") :: Folder
local estacoes = root:WaitForChild("Estacoes") :: Folder

local petsFolder = Instance.new("Folder")
petsFolder.Name = "Pets"
petsFolder.Parent = root

-- Canal único de comandos validados do cliente.
local AetherEvent = Instance.new("RemoteEvent")
AetherEvent.Name = "AetherEvent"
AetherEvent.Parent = ReplicatedStorage
local AetherNotify = Instance.new("RemoteEvent")
AetherNotify.Name = "AetherNotify"
AetherNotify.Parent = ReplicatedStorage
local AetherFx = Instance.new("RemoteEvent")
AetherFx.Name = "AetherFx"
AetherFx.Parent = ReplicatedStorage

local dadosJogador: { [number]: DataManager.Dados } = {}
local cooldowns: { [number]: number } = {}
local ultimoPortal: { [number]: number } = {}
local petCorpos: { [number]: { [string]: Part } } = {}

-- Avisa o cliente com uma ação e um payload pequeno.
local function notificar(jogador: Player, acao: string, carga: any)
	AetherNotify:FireClient(jogador, acao, carga)
end

local function capacidade(d: DataManager.Dados): number
	return Config.CapacidadeInicial + d.Upgrades.Mochila * Config.CapacidadePorUpgrade
end

local function slots(d: DataManager.Dados): number
	return Config.SlotsPetBase + d.Upgrades.SlotPet
end

-- Encontra a cor de um pet pelo nome no catálogo.
local function buscarPet(nome: string)
	for _, ovo in pairs(Config.Ovos) do
		for _, pet in ipairs(ovo.Pets) do
			if pet.Nome == nome then
				return pet
			end
		end
	end
	return nil
end

local function corRaridade(raridade: string): Color3
	if raridade == "Lendario" then return Color3.fromRGB(255, 200, 60) end
	if raridade == "Epico" then return Color3.fromRGB(200, 90, 255) end
	if raridade == "Raro" then return Color3.fromRGB(80, 200, 255) end
	return Color3.fromRGB(190, 200, 210)
end

-- Cria ou reconstrói a Tool na mão do jogador conforme o tier.
local function darFerramenta(jogador: Player, tier: number)
	local nome = "Extrator Etéreo"
	local alvos: { Instance } = {}
	for _, item in ipairs(jogador.Backpack:GetChildren()) do
		if item:IsA("Tool") and item.Name == nome then table.insert(alvos, item) end
	end
	if jogador.Character then
		for _, item in ipairs(jogador.Character:GetChildren()) do
			if item:IsA("Tool") and item.Name == nome then table.insert(alvos, item) end
		end
	end
	for _, item in ipairs(alvos) do
		item:Destroy()
	end

	local gear = Config.Gear[tier]
	local tool = Instance.new("Tool")
	tool.Name = nome
	tool.RequiresHandle = true
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1, 1.5 + tier * 0.3, 1)
	handle.Shape = Enum.PartType.Cylinder
	handle.Color = gear.Cor
	handle.Material = if tier >= 2 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Parent = tool

	if tier >= 3 then
		local l = Instance.new("PointLight")
		l.Color = gear.Cor
		l.Range = 14
		l.Brightness = 3
		l.Parent = handle
	end
	if tier >= 4 then
		local p = Instance.new("ParticleEmitter")
		p.Color = ColorSequence.new(gear.Cor)
		p.Rate = 25
		p.Lifetime = NumberRange.new(0.6, 1.2)
		p.Speed = NumberRange.new(2, 4)
		p.Size = NumberSequence.new(0.5)
		p.Parent = handle
	end
	if tier >= 5 then
		local orbe = Instance.new("Part")
		orbe.Name = "OrbeOrbital"
		orbe.Shape = Enum.PartType.Ball
		orbe.Size = Vector3.new(0.8, 0.8, 0.8)
		orbe.Color = Color3.new(1, 1, 1)
		orbe.Material = Enum.Material.Neon
		orbe.Position = Vector3.new(1.4, 0, 0)
		orbe.Parent = handle
	end
	tool.Parent = jogador.Backpack
end

-- Atualiza o TextLabel da patente sobre a cabeça do personagem.
local function atualizarPatente(jogador: Player, personagem: Model)
	local hrp = personagem:FindFirstChild("HumanoidRootPart")
	local texto = hrp and hrp:FindFirstChild("Patente") and hrp.Patente:FindFirstChild("Texto")
	local d = dadosJogador[jogador.UserId]
	if texto and texto:IsA("TextLabel") and d then
		texto.Text = "Nv." .. d.Nivel .. " - " .. Economy.Patente(d.Nivel)
	end
end

-- Ganha XP e sobe de nível quantas vezes for necessário.
local function adicionarXP(jogador: Player, quantia: number)
	local d = dadosJogador[jogador.UserId]
	if not d then return end
	d.XP += quantia
	while d.XP >= Economy.XpNecessario(d.Nivel) do
		d.XP -= Economy.XpNecessario(d.Nivel)
		d.Nivel += 1
		if jogador.Character then
			atualizarPatente(jogador, jogador.Character)
		end
		notificar(jogador, "Nivel", { Nivel = d.Nivel, Patente = Economy.Patente(d.Nivel) })
	end
end

-- Envia o estado completo para a interface do cliente.
local function sincronizar(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d then return end
	-- Espelha o estado no leaderstats para o placar do Roblox.
	local stats = jogador:FindFirstChild("leaderstats") :: Folder?
	if stats then
		local ouro = stats:FindFirstChild("Ouro") :: IntValue?
		local fragmentos = stats:FindFirstChild("Fragmentos") :: IntValue?
		local nivel = stats:FindFirstChild("Nivel") :: IntValue?
		if ouro then ouro.Value = d.Ouro end
		if fragmentos then fragmentos.Value = d.Fragmentos end
		if nivel then nivel.Value = d.Nivel end
	end
	local multOuro, multXp = Economy.Multiplicadores(d.Nivel, d.PetsEquipados)
	notificar(jogador, "Estado", {
		Ouro = d.Ouro,
		Fragmentos = d.Fragmentos,
		Nivel = d.Nivel,
		XP = d.XP,
		XpNecessario = Economy.XpNecessario(d.Nivel),
		Patente = Economy.Patente(d.Nivel),
		GearTier = d.GearTier,
		GearNome = Config.Gear[d.GearTier].Nome,
		Upgrades = d.Upgrades,
		InventarioPets = d.InventarioPets,
		PetsEquipados = d.PetsEquipados,
		Capacidade = capacidade(d),
		Slots = slots(d),
		MultOuro = multOuro,
		MultXp = multXp,
		EmMemoria = DataManager.estaEmMemoria(),
	})
end

-- Cria o modelo 3D de um pet equipado.
local function criarPetModelo(jogador: Player, nome: string)
	local def = buscarPet(nome)
	if not def then return end
	local cor = corRaridade(def.Raridade)
	local modelo = Instance.new("Model")
	modelo.Name = "Pet_" .. nome
	local corpo = Instance.new("Part")
	corpo.Name = "Corpo"
	corpo.Shape = Enum.PartType.Ball
	corpo.Size = Vector3.new(2, 2, 2)
	corpo.Color = cor
	corpo.Material = Enum.Material.Neon
	corpo.Parent = modelo
	modelo.PrimaryPart = corpo

	for _, x in ipairs({ -0.55, 0.55 }) do
		local olho = Instance.new("Part")
		olho.Shape = Enum.PartType.Ball
		olho.Size = Vector3.new(0.35, 0.35, 0.35)
		olho.Color = Color3.new(1, 1, 1)
		olho.Material = Enum.Material.Neon
		olho.Position = Vector3.new(x, 0.3, -0.95)
		olho.Parent = corpo
	end

	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.new(0, 180, 0, 40)
	bg.StudsOffset = Vector3.new(0, 2, 0)
	bg.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = nome .. " (" .. def.Raridade .. ")"
	label.TextColor3 = cor
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextStrokeTransparency = 0.4
	label.Parent = bg
	bg.Parent = corpo

	modelo.Parent = petsFolder
	if not petCorpos[jogador.UserId] then petCorpos[jogador.UserId] = {} end
	petCorpos[jogador.UserId][nome] = corpo
end

local function removerPetModelo(jogador: Player, nome: string)
	local corpos = petCorpos[jogador.UserId]
	if not corpos then return end
	local corpo = corpos[nome]
	if corpo then
		corpo.Parent:Destroy()
		corpos[nome] = nil
	end
end

-- Extração validada: distância, cooldown, vida do cristal e capacidade.
local function extrair(jogador: Player, cristal: Instance)
	local d = dadosJogador[jogador.UserId]
	if not d or not cristal:IsA("BasePart") then return end
	if string.sub(cristal.Name, 1, 7) ~= "Cristal" then return end
	local vida = cristal:GetAttribute("Vida") :: number?
	if not vida or vida <= 0 then return end

	local hrp = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then return end
	if (hrp.Position - cristal.Position).Magnitude > Config.AlcanceExtracao then return end

	local gear = Config.Gear[d.GearTier]
	local agora = os.clock()
	if agora - (cooldowns[jogador.UserId] or 0) < gear.Cooldown then return end
	cooldowns[jogador.UserId] = agora

	local zona = cristal:GetAttribute("Zona") :: number?
	local mult = zona and Config.Zonas[zona] and Config.Zonas[zona].Multiplicador or 1
	local quantidade = gear.Poder * mult
	local livre = capacidade(d) - d.Fragmentos
	if livre <= 0 then
		notificar(jogador, "Aviso", "Mochila cheia! Venda na Forja.")
		return
	end
	quantidade = math.min(quantidade, livre)
	d.Fragmentos += quantidade

	cristal:SetAttribute("Vida", vida - 1)
	if vida - 1 <= 0 then
		cristal.Transparency = 1
		cristal.CanCollide = false
		task.delay(Config.CristalRegen, function()
			cristal:SetAttribute("Vida", Config.CristalVida)
			cristal.Transparency = 0.1
			cristal.CanCollide = true
		end)
	end

	adicionarXP(jogador, quantidade * Config.XpPorFragmento)
	AetherFx:FireClient(jogador, "FloatText", "+" .. quantidade .. " Fragmentos")
	sincronizar(jogador)
end

-- Vende toda a mochila aplicando multiplicadores de nível e pets.
local function vender(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d then return end
	local frag = d.Fragmentos
	if frag <= 0 then
		notificar(jogador, "Aviso", "Mochila vazia!")
		return
	end
	local multOuro, multXp = Economy.Multiplicadores(d.Nivel, d.PetsEquipados)
	local ganho = math.floor(frag * multOuro)
	d.Ouro += ganho
	d.Fragmentos = 0
	adicionarXP(jogador, math.floor(frag * multXp * Config.XpBonusForja))
	AetherFx:FireClient(jogador, "FloatText", "+" .. ganho .. " Ouro!")
	notificar(jogador, "Aviso", "Vendido: +" .. ganho .. " ouro")
	sincronizar(jogador)
end

-- Evolui o extrator para o próximo tier.
local function evoluirGear(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d or d.GearTier >= #Config.Gear then
		notificar(jogador, "Aviso", "Gear no máximo!")
		return
	end
	local custo = Config.Gear[d.GearTier + 1].Custo
	if d.Ouro < custo then
		notificar(jogador, "Aviso", "Faltam " .. (custo - d.Ouro) .. " ouro")
		return
	end
	d.Ouro -= custo
	d.GearTier += 1
	darFerramenta(jogador, d.GearTier)
	AetherFx:FireClient(jogador, "Evolucao", Config.Gear[d.GearTier].Nome)
	notificar(jogador, "Aviso", "Gear agora é " .. Config.Gear[d.GearTier].Nome)
	sincronizar(jogador)
end

-- Compra e abre um ovo, sortando o pet no servidor.
local function comprarOvo(jogador: Player, chave: string)
	local d = dadosJogador[jogador.UserId]
	local ovo = Config.Ovos[chave]
	if not d or not ovo then return end
	if d.Ouro < ovo.Preco then
		notificar(jogador, "Aviso", "Faltam " .. (ovo.Preco - d.Ouro) .. " ouro")
		return
	end
	d.Ouro -= ovo.Preco
	local pet = Economy.RolarPet(chave)
	if not pet then return end
	d.InventarioPets[pet.Nome] = (d.InventarioPets[pet.Nome] or 0) + 1
	AetherFx:FireClient(jogador, "Eclosao", { Nome = pet.Nome, Raridade = pet.Raridade })
	notificar(jogador, "Aviso", "Você ganhou: " .. pet.Nome .. " (" .. pet.Raridade .. ")")
	sincronizar(jogador)
end

-- Equipa, desequipa, seleciona melhores ou remove repetidos.
local function acaoPet(jogador: Player, carga: any)
	local d = dadosJogador[jogador.UserId]
	if not d or type(carga) ~= "table" then return end
	local acao = carga.Acao
	if acao == "Equipar" and type(carga.Nome) == "string" then
		local nome = carga.Nome
		if (d.InventarioPets[nome] or 0) <= 0 then return end
		for i, atual in ipairs(d.PetsEquipados) do
			if atual == nome then
				table.remove(d.PetsEquipados, i)
				removerPetModelo(jogador, nome)
				sincronizar(jogador)
				return
			end
		end
		if #d.PetsEquipados >= slots(d) then
			notificar(jogador, "Aviso", "Slots de pet cheios!")
			return
		end
		table.insert(d.PetsEquipados, nome)
		criarPetModelo(jogador, nome)
	elseif acao == "Melhores" then
		local lista = {}
		for nome, quantidade in pairs(d.InventarioPets) do
			if quantidade > 0 then
				local pet = buscarPet(nome)
				table.insert(lista, { Nome = nome, Forca = pet and pet.Ouro or 1 })
			end
		end
		table.sort(lista, function(a, b) return a.Forca > b.Forca end)
		d.PetsEquipados = {}
		for _, item in ipairs(lista) do
			if #d.PetsEquipados >= slots(d) then break end
			table.insert(d.PetsEquipados, item.Nome)
		end
		for nome, _ in pairs(petCorpos[jogador.UserId] or {}) do removerPetModelo(jogador, nome) end
		for _, nome in ipairs(d.PetsEquipados) do criarPetModelo(jogador, nome) end
	elseif acao == "Limpar" then
		local vistos: { [string]: boolean } = {}
		for nome, quantidade in pairs(d.InventarioPets) do
			if vistos[nome] then
				d.InventarioPets[nome] = nil
			else
				vistos[nome] = true
			end
		end
		notificar(jogador, "Aviso", "Repetidos removidos")
	end
	sincronizar(jogador)
end

-- Compra um upgrade com preço escalonado e aplica o efeito.
local function comprarUpgrade(jogador: Player, chave: string)
	local d = dadosJogador[jogador.UserId]
	if not d or not Config.Upgrades[chave] then return end
	local niveau = d.Upgrades[chave]
	if not niveau then return end
	local custo = Economy.CustoUpgrade(chave, niveau)
	if d.Ouro < custo then
		notificar(jogador, "Aviso", "Faltam " .. (custo - d.Ouro) .. " ouro")
		return
	end
	d.Ouro -= custo
	d.Upgrades[chave] = niveau + 1
	if chave == "Velocidade" and jogador.Character then
		local humanoide = jogador.Character:FindFirstChildOfClass("Humanoid")
		if humanoide then humanoide.WalkSpeed = 16 + d.Upgrades.Velocidade * 4 end
	end
	notificar(jogador, "Aviso", Config.Upgrades[chave].Nome .. " nivel " .. d.Upgrades[chave])
	sincronizar(jogador)
end

-- Comandos do cliente: nunca confie em valores enviados por ele.
AetherEvent.OnServerEvent:Connect(function(jogador, acao, carga)
	if type(acao) ~= "string" or not dadosJogador[jogador.UserId] then return end
	if acao == "Extrair" and typeof(carga) == "Instance" then
		extrair(jogador, carga)
	elseif acao == "Vender" then
		vender(jogador)
	elseif acao == "EvoluirGear" then
		evoluirGear(jogador)
	elseif acao == "ComprarOvo" and type(carga) == "string" then
		comprarOvo(jogador, carga)
	elseif acao == "Pet" then
		acaoPet(jogador, carga)
	elseif acao == "Upgrade" and type(carga) == "string" then
		comprarUpgrade(jogador, carga)
	end
end)

-- Liga os prompts e cliques das estações e cristais.
for _, cristal in ipairs(cristaisFolder:GetChildren()) do
	if cristal:IsA("BasePart") then
		local clique = cristal:FindFirstChildOfClass("ClickDetector")
		local pp = cristal:FindFirstChildOfClass("ProximityPrompt")
		if clique then clique.MouseClick:Connect(function(jogador) extrair(jogador, cristal) end) end
		if pp then pp.Triggered:Connect(function(jogador) extrair(jogador, cristal) end) end
	end
end
if estacoes:FindFirstChild("Forja") then
	local pp = estacoes.Forja:FindFirstChildOfClass("ProximityPrompt")
	if pp then pp.Triggered:Connect(function(jogador) vender(jogador) end) end
end
if estacoes:FindFirstChild("BancadaGear") then
	local pp = estacoes.BancadaGear:FindFirstChildOfClass("ProximityPrompt")
	if pp then pp.Triggered:Connect(function(jogador) notificar(jogador, "AbrirBancada", true) end) end
end
for _, chave in ipairs({ "Pedra", "Cristalino", "Cosmico" }) do
	local pedestal = estacoes:FindFirstChild("Ovo_" .. chave)
	local pp = pedestal and pedestal:FindFirstChildOfClass("ProximityPrompt")
	if pp then pp.Triggered:Connect(function(jogador) comprarOvo(jogador, chave) end) end
end

-- Portais: nível insuficiente devolve ao lobby; nível certo teleporta à zona.
for _, portal in ipairs(estacoes:GetChildren()) do
	if string.sub(portal.Name, 1, 6) == "Portal" then
		portal.Touched:Connect(function(outro)
			local humanoide = outro.Parent and outro.Parent:FindFirstChildOfClass("Humanoid")
			if not humanoide then return end
			local jogador = Players:GetPlayerFromCharacter(humanoide.Parent)
			local d = jogador and dadosJogador[jogador.UserId]
			if not d or not jogador then return end
			if os.clock() - (ultimoPortal[jogador.UserId] or 0) < 3 then return end
			ultimoPortal[jogador.UserId] = os.clock()
			local hrp = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not hrp then return end
			local req = portal:GetAttribute("NivelRequerido") :: number?
			if req and d.Nivel < req then
				hrp.CFrame = CFrame.new(Config.Zonas[1].Centro + Vector3.new(0, 4, -30))
				notificar(jogador, "Aviso", "Nivel " .. req .. " necessario!")
			else
				local indice = portal:GetAttribute("Zona") :: number?
				local zona = indice and Config.Zonas[indice]
				if zona then
					hrp.CFrame = CFrame.new(zona.Centro + Vector3.new(0, 4, 0))
					notificar(jogador, "Aviso", "Bem-vindo a " .. zona.Nome .. "!")
				end
			end
		end)
	end
end

-- Pets seguem o jogador em formação de arco com suavização.
RunService.Heartbeat:Connect(function()
	for userId, corpos in pairs(petCorpos) do
		local jogador = Players:GetPlayerByUserId(userId)
		local hrp = jogador and jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			local total = 0
			for _, _ in pairs(corpos) do total += 1 end
			local i = 0
			local tempo = os.clock()
			for _, corpo in pairs(corpos) do
				i += 1
				local x = (i - 1) * 2.6 - (total - 1) * 1.3
				local alvo = hrp.CFrame * CFrame.new(x, 3 + math.sin(tempo * 2 + i) * 0.4, -4)
				corpo.CFrame = corpo.CFrame:Lerp(alvo, 0.12)
			end
		end
	end
end)

Players.PlayerAdded:Connect(function(jogador)
	local d = DataManager.carregar(jogador.UserId)
	dadosJogador[jogador.UserId] = d
	petCorpos[jogador.UserId] = {}

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = jogador
	for _, nome in ipairs({ "Ouro", "Fragmentos", "Nivel" }) do
		local v = Instance.new("IntValue")
		v.Name = nome
		v.Value = if nome == "Ouro" then d.Ouro elseif nome == "Fragmentos" then d.Fragmentos else d.Nivel
		v.Parent = stats
	end

	jogador.CharacterAdded:Connect(function(personagem)
		local hrp = personagem:WaitForChild("HumanoidRootPart") :: BasePart
		local bg = Instance.new("BillboardGui")
		bg.Name = "Patente"
		bg.Size = UDim2.new(0, 280, 0, 50)
		bg.StudsOffset = Vector3.new(0, 2.6, 0)
		bg.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Name = "Texto"
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.TextColor3 = Color3.fromRGB(255, 220, 120)
		label.TextStrokeTransparency = 0.4
		label.Parent = bg
		bg.Parent = hrp
		atualizarPatente(jogador, personagem)

		local humanoide = personagem:WaitForChild("Humanoid") :: Humanoid
		humanoide.WalkSpeed = 16 + d.Upgrades.Velocidade * 4
		darFerramenta(jogador, d.GearTier)
		for _, nome in ipairs(d.PetsEquipados) do
			criarPetModelo(jogador, nome)
		end
	end)

	sincronizar(jogador)
end)

Players.PlayerRemoving:Connect(function(jogador)
	local d = dadosJogador[jogador.UserId]
	if d then DataManager.salvar(jogador.UserId, d) end
	for nome, _ in pairs(petCorpos[jogador.UserId] or {}) do removerPetModelo(jogador, nome) end
	dadosJogador[jogador.UserId] = nil
	petCorpos[jogador.UserId] = nil
end)

-- Autosave e salvamento final.
task.spawn(function()
	while true do
		task.wait(60)
		for userId, dados in pairs(dadosJogador) do
			DataManager.salvar(userId, dados)
		end
	end
end)
game:BindToClose(function()
	for userId, dados in pairs(dadosJogador) do
		DataManager.salvar(userId, dados)
	end
end)
