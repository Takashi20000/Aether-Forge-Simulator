--!strict
-- Monta o mundo do Aether Forge só com peças nativas: sem assets externos.
local Config = require(game.ReplicatedStorage.Shared.GameConfig)
local ModelFactory = require(game.ReplicatedStorage.Shared.ModelFactory)

local Builder = {}

-- Cria uma peça padrão com cor, material e transparência configuráveis.
local function parte(parent: Instance, nome: string, pos: Vector3, tam: Vector3, cor: Color3, material: Enum.Material, transparencia: number?): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Position = pos
	p.Size = tam
	p.Color = cor
	p.Material = material
	p.Transparency = transparencia or 0
	p.Anchored = true
	p.Parent = parent
	return p
end

-- Etiqueta flutuante usando BillboardGui (texto sempre legível).
local function etiqueta(pai: Instance, texto: string, cor: Color3, altura: number): BillboardGui
	local bg = Instance.new("BillboardGui")
	bg.Name = "Etiqueta"
	bg.Size = UDim2.new(0, 320, 0, 80)
	bg.StudsOffset = Vector3.new(0, altura, 0)
	bg.AlwaysOnTop = false
	bg.MaxDistance = 35
	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.new(1, 0, 1, 0)
	fundo.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
	fundo.BackgroundTransparency = 0.25
	fundo.Parent = bg
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 8)
	canto.Parent = fundo
	local borda = Instance.new("UIStroke")
	borda.Color = cor
	borda.Thickness = 2
	borda.Parent = fundo
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = texto
	label.TextColor3 = cor
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextStrokeTransparency = 0.4
	label.Parent = bg
	bg.Parent = pai
	return bg
end

local function luz(pai: Instance, cor: Color3, alcance: number, intensidade: number)
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Range = alcance
	l.Brightness = intensidade
	l.Parent = pai
end

local function prompt(pai: Instance, texto: string, alcance: number)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = texto
	pp.ObjectText = pai.Name
	pp.MaxActivationDistance = alcance
	pp.HoldDuration = 0
	pp.Parent = pai
end

function Builder.build(): Folder
	-- Remove o Baseplate padrão e configura iluminação cinematográfica.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then baseplate:Destroy() end
	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 14.5
	lighting.Brightness = 2.2
	lighting.Ambient = Color3.fromRGB(95, 105, 130)
	lighting.OutdoorAmbient = Color3.fromRGB(120, 135, 160)
	for _, nome in ipairs({ "Atmosphere", "SunRays", "ColorCorrection", "Bloom" }) do
		local efeito = lighting:FindFirstChild(nome)
		if not efeito then
			efeito = Instance.new(if nome == "Atmosphere" then "Atmosphere" elseif nome == "SunRays" then "SunRaysEffect" elseif nome == "ColorCorrection" then "ColorCorrectionEffect" else "BloomEffect")
			efeito.Name = nome
			efeito.Parent = lighting
		end
	end
	local correcao = lighting:FindFirstChild("ColorCorrection") :: ColorCorrectionEffect?
	if correcao then correcao.Saturation, correcao.Contrast = 0.15, 0.08 end
	local bloom = lighting:FindFirstChild("Bloom") :: BloomEffect?
	if bloom then bloom.Intensity, bloom.Size, bloom.Threshold = 0.35, 24, 1.2 end

	-- Mar de nuvens distante para dar sensação de ilhas flutuantes.
	local nuvens = parte(workspace, "MarDeNuvens", Vector3.new(0, -90, 180), Vector3.new(2000, 2, 2000), Color3.fromRGB(190, 205, 230), Enum.Material.SmoothPlastic, 0.7)
	nuvens.CanCollide = false

	local antigo = workspace:FindFirstChild("AetherForge")
	if antigo then antigo:Destroy() end

	local root = Instance.new("Folder")
	root.Name = "AetherForge"
	root.Parent = workspace
	local cristais = Instance.new("Folder")
	cristais.Name = "Cristais"
	cristais.Parent = root
	local estacoes = Instance.new("Folder")
	estacoes.Name = "Estacoes"
	estacoes.Parent = root

	-- Plataformas, colunas e cristais das três zonas.
	for i, zona in ipairs(Config.Zonas) do
		local materialChao = if i == 1 then Enum.Material.Grass elseif i == 2 then Enum.Material.Cobblestone else Enum.Material.Slate
		local corChao = if i == 1 then Color3.fromRGB(110, 160, 105) elseif i == 2 then Color3.fromRGB(95, 140, 125) else Color3.fromRGB(75, 70, 95)
		local chao = parte(root, "Chao_Z" .. i, zona.Centro, Vector3.new(150, 2, 150), corChao, materialChao)
		-- Base rochosa cônica invertida sob a ilha.
		local rocha = parte(root, "Raiz_Z" .. i, zona.Centro + Vector3.new(0, -14, 0), Vector3.new(90, 26, 90), Color3.fromRGB(80, 78, 95), Enum.Material.Slate)
		rocha.Shape = Enum.PartType.Cylinder
		etiqueta(chao, "ZONA " .. i .. " - " .. zona.Nome .. " (Nv." .. zona.Nivel .. ")", Color3.new(1, 1, 1), 8)

		for j = 1, 4 do
			local angulo = (j - 1) * math.pi / 2
			local offset = Vector3.new(math.cos(angulo) * 60, 8, math.sin(angulo) * 60)
			local coluna = parte(root, "Coluna_Z" .. i .. "_" .. j, zona.Centro + offset, Vector3.new(4, 16, 4), zona.Cor, Enum.Material.Neon, 0.35)
			luz(coluna, zona.Cor, 30, 2)
		end

		for j = 1, zona.Cristais do
			local angulo = (j - 1) * (math.pi * 2 / zona.Cristais)
			local raio = 18 + (j % 3) * 10
			local pos = zona.Centro + Vector3.new(math.cos(angulo) * raio, 4, math.sin(angulo) * raio)
			local cor = zona.Cor:Lerp(Color3.fromRGB(255, 255, 255), 0.2)
			local nomeCristal = "Cristal_Z" .. i .. "_" .. j
			local cluster = ModelFactory.cristal(cor, 1)
			cluster.Name = nomeCristal
			cluster.PrimaryPart = cluster:FindFirstChild("Nucleo") :: Part?
			cluster:SetPrimaryPartCFrame(CFrame.new(pos) * CFrame.Angles(0, j * 0.4, 0))
			local cristal = cluster:FindFirstChild("Nucleo") :: Part
			cristal.Name = nomeCristal
			cristal:SetAttribute("Vida", Config.CristalVida)
			cristal:SetAttribute("MaxVida", Config.CristalVida)
			cristal:SetAttribute("Zona", i)
			local clique = Instance.new("ClickDetector")
			clique.MaxActivationDistance = Config.AlcanceExtracao
			clique.Parent = cristal
			prompt(cristal, "Extrair Fragmentos", Config.AlcanceExtracao)
			cluster.Parent = cristais
		end

		if i == 3 then
			local emissor = Instance.new("ParticleEmitter")
			emissor.Rate = 20
			emissor.Lifetime = NumberRange.new(3, 5)
			emissor.Speed = NumberRange.new(2, 5)
			emissor.Color = ColorSequence.new(zona.Cor)
			emissor.Size = NumberSequence.new(1)
			emissor.Parent = chao
		end
	end

	local lobby = Config.Zonas[1].Centro

	-- Forja, bancada e pedestais de ovos.
	local forja = parte(estacoes, "Forja", lobby + Vector3.new(-30, 2, 14), Vector3.new(14, 1, 14), Color3.fromRGB(255, 190, 60), Enum.Material.Neon)
	etiqueta(forja, "FORJA - VENDER FRAGMENTOS", Color3.fromRGB(255, 220, 120), 5)
	prompt(forja, "Vender Fragmentos", 10)
	luz(forja, Color3.fromRGB(255, 190, 60), 30, 4)

	local bancada = parte(estacoes, "BancadaGear", lobby + Vector3.new(30, 2, 14), Vector3.new(14, 1, 14), Color3.fromRGB(90, 200, 255), Enum.Material.Neon)
	etiqueta(bancada, "BANCADA DE GEAR - EVOLUIR / UPGRADES", Color3.fromRGB(150, 230, 255), 5)
	prompt(bancada, "Abrir Bancada", 10)
	luz(bancada, Color3.fromRGB(90, 200, 255), 30, 4)

	local posicoesOvos = { lobby + Vector3.new(-34, 2, -12), lobby + Vector3.new(0, 2, -12), lobby + Vector3.new(34, 2, -12) }
	local chaves = { "Pedra", "Cristalino", "Cosmico" }
	for i, chave in ipairs(chaves) do
		local ovo = Config.Ovos[chave]
		local modeloOvo = ModelFactory.ovo(ovo.Cor, chave)
		modeloOvo:SetPrimaryPartCFrame(CFrame.new(posicoesOvos[i]))
		modeloOvo.Parent = estacoes
		local pedestal = modeloOvo:FindFirstChild("Pedestal") :: Part
		pedestal.Name = "Ovo_" .. chave
		local chances = {}
		for _, pet in ipairs(ovo.Pets) do
			table.insert(chances, pet.Raridade .. " " .. math.floor(pet.Chance * 100) .. "%")
		end
		etiqueta(pedestal, ovo.Nome .. " - " .. ovo.Preco .. " ouro\n" .. table.concat(chances, " | "), Color3.new(1, 1, 1), 6)
		prompt(pedestal, "Comprar Ovo", 10)
		luz(pedestal, ovo.Cor, 25, 3)
	end

	-- Máquina de fusão: cristal giratório e abertura da aba de fusão.
	local fusao = parte(estacoes, "MaquinaFusao", lobby + Vector3.new(0, 2, 34), Vector3.new(12, 2, 12), Color3.fromRGB(255, 215, 90), Enum.Material.Neon)
	local nucleo = parte(estacoes, "NucleoFusao", lobby + Vector3.new(0, 7, 34), Vector3.new(3, 5, 3), Color3.fromRGB(255, 240, 160), Enum.Material.Neon, 0.2)
	nucleo:SetAttribute("Girar", true)
	etiqueta(fusao, "MAQUINA DE FUSAO - 3 IGUAIS", Color3.fromRGB(255, 235, 150), 7)
	prompt(fusao, "Abrir Fusao", 10)
	luz(nucleo, Color3.fromRGB(255, 220, 100), 30, 4)

	-- Altar de rebirth com anel luminoso.
	local altar = parte(estacoes, "AltarRebirth", lobby + Vector3.new(0, 2, -36), Vector3.new(16, 1, 16), Color3.fromRGB(180, 100, 255), Enum.Material.Neon)
	for j = 1, 8 do
		local angulo = (j - 1) * math.pi / 4
		parte(estacoes, "AnelRebirth_" .. j, altar.Position + Vector3.new(math.cos(angulo) * 7, 2, math.sin(angulo) * 7), Vector3.new(1.5, 3, 1.5), Color3.fromRGB(200, 150, 255), Enum.Material.Neon)
	end
	etiqueta(altar, "ALTAR DE REBIRTH - Nv.8 + 25.000 Ouro", Color3.new(1, 1, 1), 7)
	prompt(altar, "Rebirth", 10)
	luz(altar, Color3.fromRGB(180, 100, 255), 35, 4)

	-- Portais entre zonas.
	-- Sala VIP: pavilhão dourado com barreira, Cristal Real e Baú.
	local vip = lobby + Vector3.new(50, 2, 50)
	local pisoVip = parte(estacoes, "PisoVIP", vip, Vector3.new(32, 1, 32), Color3.fromRGB(210, 185, 110), Enum.Material.Marble)
	etiqueta(pisoVip, "SALA VIP - IMPERADOR", Color3.fromRGB(255, 215, 80), 7)
	local barreira = parte(estacoes, "BarreiraVIP", vip + Vector3.new(-16, 4, 0), Vector3.new(1, 9, 14), Color3.fromRGB(255, 210, 90), Enum.Material.Neon, 0.6)
	barreira.CanCollide = false
	local real = parte(cristais, "CristalReal", vip + Vector3.new(6, 4, 4), Vector3.new(3, 8, 3), Color3.fromRGB(255, 230, 120), Enum.Material.Neon, 0.1)
	real:SetAttribute("Vida", Config.CristalVida)
	real:SetAttribute("MaxVida", Config.CristalVida)
	real:SetAttribute("Zona", 1)
	local cliqueReal = Instance.new("ClickDetector")
	cliqueReal.MaxActivationDistance = Config.AlcanceExtracao
	cliqueReal.Parent = real
	prompt(real, "Extrair Cristal Real", Config.AlcanceExtracao)
	luz(real, Color3.fromRGB(255, 220, 100), 20, 4)
	local bau = parte(estacoes, "BauVIP", vip + Vector3.new(-6, 2, 10), Vector3.new(5, 3, 5), Color3.fromRGB(255, 200, 90), Enum.Material.Neon)
	prompt(bau, "Abrir Baú VIP", 10)
	luz(bau, Color3.fromRGB(255, 200, 90), 20, 3)

	-- Vitrines dos passes populares.
	for i = 1, 3 do
		local corV = if i == 1 then Color3.fromRGB(140, 120, 100) elseif i == 2 then Color3.fromRGB(80, 230, 255) else Color3.fromRGB(255, 215, 80)
		local totem = parte(estacoes, "Vitrine_" .. i, lobby + Vector3.new(-50, 2, 40 + (i - 1) * 12), Vector3.new(3, 8, 3), corV, Enum.Material.SmoothPlastic)
		etiqueta(totem, "Passe " .. tostring(i * 5) .. " R$", corV, 5)
	end

	for i, info in ipairs(Config.Portais) do
		local portal = parte(estacoes, "Portal_" .. i, info.Posicao, Vector3.new(22, 14, 2), Color3.fromRGB(180, 90, 255), Enum.Material.Neon, 0.55)
		portal:SetAttribute("NivelRequerido", info.Nivel)
		portal:SetAttribute("Zona", info.Zona)
		etiqueta(portal, info.Nome .. " - Nv." .. info.Nivel, Color3.new(1, 1, 1), 10)
		luz(portal, Color3.fromRGB(180, 90, 255), 35, 4)
	end

	-- Ambientação viva: árvores e lanternas ao longo dos caminhos.
	for _, zona in ipairs(Config.Zonas) do
		for j = 1, 6 do
			local angulo = j * (math.pi / 3)
			local arvore = ModelFactory.arvore(zona.Centro + Vector3.new(math.cos(angulo) * 62, 0, math.sin(angulo) * 62), 1)
			arvore.Parent = root
			if j % 2 == 0 then
				ModelFactory.lanterna(zona.Centro + Vector3.new(math.cos(angulo) * 50, 0, math.sin(angulo) * 50)).Parent = root
			end
		end
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnAether"
	spawn.Position = lobby + Vector3.new(0, 2, -28)
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Parent = root

	return root
end

return Builder
