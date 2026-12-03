--!strict
-- Monta o mundo do Aether Forge com peças nativas: ilhas, vila, pontes e estações.
local Config = require(game.ReplicatedStorage.Shared.GameConfig)
local ModelFactory = require(game.ReplicatedStorage.Shared.ModelFactory)

local Builder = {}

local function parte(
	parent: Instance,
	nome: string,
	pos: Vector3,
	tam: Vector3,
	cor: Color3,
	material: Enum.Material,
	transparencia: number?
): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Position = pos
	p.Size = tam
	p.Color = cor
	p.Material = material
	p.Transparency = transparencia or 0
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Placa compacta: título + subtítulo, curta distância e sem dominar a tela.
local function etiqueta(pai: Instance, titulo: string, subtitulo: string, cor: Color3, altura: number): BillboardGui
	local bg = Instance.new("BillboardGui")
	bg.Name = "Etiqueta"
	bg.Size = UDim2.new(0, 210, 0, 58)
	bg.StudsOffsetWorldSpace = Vector3.new(0, altura, 0)
	bg.AlwaysOnTop = false
	bg.LightInfluence = 0.25
	bg.MaxDistance = 24
	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.new(1, 0, 1, 0)
	fundo.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	fundo.BackgroundTransparency = 0.18
	fundo.Parent = bg
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 8)
	canto.Parent = fundo
	local borda = Instance.new("UIStroke")
	borda.Color = cor
	borda.Thickness = 1.5
	borda.Transparency = 0.15
	borda.Parent = fundo
	local tituloLabel = Instance.new("TextLabel")
	tituloLabel.Name = "Titulo"
	tituloLabel.Size = UDim2.new(1, -14, 0.58, 0)
	tituloLabel.Position = UDim2.new(0, 7, 0, 2)
	tituloLabel.BackgroundTransparency = 1
	tituloLabel.Text = titulo
	tituloLabel.TextColor3 = cor
	tituloLabel.TextScaled = true
	tituloLabel.Font = Enum.Font.GothamBold
	tituloLabel.TextXAlignment = Enum.TextXAlignment.Center
	tituloLabel.Parent = fundo
	local subLabel = Instance.new("TextLabel")
	subLabel.Name = "Subtitulo"
	subLabel.Size = UDim2.new(1, -14, 0.34, 0)
	subLabel.Position = UDim2.new(0, 7, 0.62, 0)
	subLabel.BackgroundTransparency = 1
	subLabel.Text = subtitulo
	subLabel.TextColor3 = Color3.fromRGB(210, 218, 232)
	subLabel.TextScaled = true
	subLabel.Font = Enum.Font.Gotham
	subLabel.TextXAlignment = Enum.TextXAlignment.Center
	subLabel.Parent = fundo
	bg.Parent = pai
	return bg
end

local function luz(pai: Instance, cor: Color3, alcance: number, intensidade: number)
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Range = alcance
	l.Brightness = intensidade
	l.Shadows = false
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

local function decorar(pai: Instance, modelo: Model, posicao: Vector3, rotY: number?)
	modelo:PivotTo(CFrame.new(posicao) * CFrame.Angles(0, rotY or 0, 0))
	modelo.Parent = pai
	return modelo
end

-- Nuvens: mar de nuvens em camadas + tufos no horizonte.
local function nuvens(root: Instance)
	local mar = parte(
		root,
		"MarDeNuvens",
		Vector3.new(0, -120, 0),
		Vector3.new(4000, 4, 4000),
		Color3.fromRGB(206, 218, 238),
		Enum.Material.SmoothPlastic,
		0.55
	)
	mar.CanCollide = false
	local mar2 = parte(
		root,
		"MarDeNuvens_Alto",
		Vector3.new(0, -86, 0),
		Vector3.new(4000, 3, 4000),
		Color3.fromRGB(224, 234, 250),
		Enum.Material.SmoothPlastic,
		0.78
	)
	mar2.CanCollide = false
	local pasta = Instance.new("Folder")
	pasta.Name = "Nuvens"
	pasta.Parent = root
	for i = 1, 16 do
		local angulo = (i - 1) * (math.pi * 2 / 16)
		local raio = 260 + (i % 4) * 70
		local tufo = parte(
			pasta,
			"Tufo" .. i,
			Vector3.new(math.cos(angulo) * raio, -58 - (i % 3) * 10, math.sin(angulo) * raio),
			Vector3.new(110 + (i % 3) * 30, 26, 110 + (i % 2) * 40),
			Color3.fromRGB(232, 240, 252),
			Enum.Material.SmoothPlastic,
			0.5
		)
		tufo.Shape = Enum.PartType.Ball
		tufo.CanCollide = false
	end
end

-- Casa da vila com telhado e detalhes.
local function vila(root: Instance, lobby: Vector3)
	local posicoes = {
		{
			pos = lobby + Vector3.new(-58, 0, -54),
			rot = math.rad(35),
			parede = Color3.fromRGB(214, 196, 168),
			telhado = Color3.fromRGB(150, 82, 58),
		},
		{
			pos = lobby + Vector3.new(58, 0, -54),
			rot = math.rad(-35),
			parede = Color3.fromRGB(190, 204, 214),
			telhado = Color3.fromRGB(78, 96, 128),
		},
		{
			pos = lobby + Vector3.new(-62, 0, 24),
			rot = math.rad(90),
			parede = Color3.fromRGB(208, 186, 160),
			telhado = Color3.fromRGB(120, 74, 56),
		},
		{
			pos = lobby + Vector3.new(62, 0, 24),
			rot = math.rad(-90),
			parede = Color3.fromRGB(196, 210, 188),
			telhado = Color3.fromRGB(86, 110, 92),
		},
		{
			pos = lobby + Vector3.new(0, 0, 66),
			rot = math.rad(180),
			parede = Color3.fromRGB(214, 202, 176),
			telhado = Color3.fromRGB(140, 88, 62),
		},
	}
	for _, info in ipairs(posicoes) do
		local casa = ModelFactory.casa(info.pos, info.rot, info.parede, info.telhado)
		casa.Parent = root
	end
end

function Builder.build(): Folder
	-- Remove o Baseplate padrão e configura iluminação cinematográfica suave.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 15.2
	lighting.Brightness = 1.25
	lighting.Ambient = Color3.fromRGB(42, 48, 64)
	lighting.OutdoorAmbient = Color3.fromRGB(78, 88, 108)
	lighting.EnvironmentDiffuseScale = 0.55
	lighting.EnvironmentSpecularScale = 0.35
	lighting.GlobalShadows = true
	for _, nome in ipairs({ "Atmosphere", "SunRays", "ColorCorrection", "Bloom" }) do
		local efeito = lighting:FindFirstChild(nome)
		if not efeito then
			efeito = Instance.new(
				if nome == "Atmosphere"
					then "Atmosphere"
					elseif nome == "SunRays" then "SunRaysEffect"
					elseif nome == "ColorCorrection" then "ColorCorrectionEffect"
					else "BloomEffect"
			)
			efeito.Name = nome
			efeito.Parent = lighting
		end
	end
	local atmosfera = lighting:FindFirstChild("Atmosphere") :: Atmosphere
	atmosfera.Density = 0.3
	atmosfera.Offset = 0.12
	atmosfera.Color = Color3.fromRGB(196, 210, 230)
	atmosfera.Decay = Color3.fromRGB(108, 116, 130)
	atmosfera.Glare = 0.08
	atmosfera.Haze = 1.6
	local raios = lighting:FindFirstChild("SunRays") :: SunRaysEffect
	raios.Intensity = 0.05
	raios.Spread = 0.45
	local correcao = lighting:FindFirstChild("ColorCorrection") :: ColorCorrectionEffect
	correcao.Saturation = 0.08
	correcao.Contrast = 0.12
	correcao.Brightness = -0.02
	correcao.TintColor = Color3.fromRGB(255, 248, 236)
	local bloom = lighting:FindFirstChild("Bloom") :: BloomEffect
	bloom.Intensity = 0.18
	bloom.Size = 20
	bloom.Threshold = 1.35

	local antigo = workspace:FindFirstChild("AetherForge")
	if antigo then
		antigo:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "AetherForge"
	root.Parent = workspace
	nuvens(root)
	local cristais = Instance.new("Folder")
	cristais.Name = "Cristais"
	cristais.Parent = root
	local estacoes = Instance.new("Folder")
	estacoes.Name = "Estacoes"
	estacoes.Parent = root

	-- Ilhas: plataforma, raiz rochosa, colunas e cristais.
	for i, zona in ipairs(Config.Zonas) do
		local materialChao = if i == 1
			then Enum.Material.Grass
			elseif i == 2 then Enum.Material.Cobblestone
			else Enum.Material.Slate
		local corChao = if i == 1
			then Color3.fromRGB(96, 148, 98)
			elseif i == 2 then Color3.fromRGB(84, 132, 120)
			else Color3.fromRGB(66, 62, 86)
		local chao = parte(root, "Chao_Z" .. i, zona.Centro, Vector3.new(150, 2, 150), corChao, materialChao)
		chao:SetAttribute("Zona", i)
		etiqueta(
			chao,
			"ZONA " .. i .. " - " .. zona.Nome,
			"Nível " .. zona.Nivel .. " | x" .. zona.Multiplicador .. " ouro",
			Color3.fromRGB(235, 242, 255),
			16
		)

		local raiz = ModelFactory.raizRochosa(zona.Centro, 75)
		raiz.Name = "Raiz_Z" .. i
		raiz.Parent = root

		for j = 1, 4 do
			local angulo = (j - 1) * math.pi / 2 + math.pi / 4
			local pos = zona.Centro + Vector3.new(math.cos(angulo) * 58, 0, math.sin(angulo) * 58)
			parte(
				root,
				"Coluna_Z" .. i .. "_" .. j,
				pos + Vector3.new(0, 7, 0),
				Vector3.new(3, 14, 3),
				Color3.fromRGB(78, 80, 96),
				Enum.Material.Slate
			)
			local ponta = parte(
				root,
				"ColunaPonta_Z" .. i .. "_" .. j,
				pos + Vector3.new(0, 15, 0),
				Vector3.new(1.6, 3, 1.6),
				zona.Cor,
				Enum.Material.Neon,
				0.1
			)
			ponta:SetAttribute("Girar", true)
			luz(ponta, zona.Cor, 16, 0.9)
		end

		for j = 1, zona.Cristais do
			local angulo = (j - 1) * (math.pi * 2 / zona.Cristais)
			local raio = 18 + (j % 3) * 9
			local pos = zona.Centro + Vector3.new(math.cos(angulo) * raio, 1, math.sin(angulo) * raio)
			local cor = zona.Cor:Lerp(Color3.fromRGB(255, 255, 255), 0.18)
			local nomeCristal = "Cristal_Z" .. i .. "_" .. j
			local cluster = ModelFactory.cristal(cor, 1)
			cluster.Name = nomeCristal
			cluster:PivotTo(CFrame.new(pos) * CFrame.Angles(0, j * 0.45, 0))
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

		if i == 2 then
			local ruina1 = ModelFactory.ruina(zona.Centro + Vector3.new(-42, 0, 34), math.rad(20))
			ruina1.Parent = root
			local ruina2 = ModelFactory.ruina(zona.Centro + Vector3.new(44, 0, -30), math.rad(-40))
			ruina2.Parent = root
		elseif i == 3 then
			for j = 1, 5 do
				local angulo = (j - 1) * (math.pi * 2 / 5)
				local pos = zona.Centro + Vector3.new(math.cos(angulo) * 44, 8 + (j % 2) * 4, math.sin(angulo) * 44)
				local ilhota = parte(
					root,
					"Ilhota_Z3_" .. j,
					pos,
					Vector3.new(12, 1.2, 12),
					Color3.fromRGB(64, 60, 84),
					Enum.Material.Slate
				)
				ilhota.Shape = Enum.PartType.Cylinder
				ilhota.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
				local ponta = parte(
					root,
					"IlhotaCristal_Z3_" .. j,
					pos + Vector3.new(0, 3, 0),
					Vector3.new(2, 5, 2),
					zona.Cor,
					Enum.Material.Neon,
					0.12
				)
				ponta.CFrame = CFrame.new(ponta.Position) * CFrame.Angles(math.rad(12), j, math.rad(12))
				luz(ponta, zona.Cor, 14, 0.9)
			end
		end
	end

	local lobby = Config.Zonas[1].Centro
	vila(root, lobby)

	-- Pontes ligando as três ilhas.
	local ponte1 = ModelFactory.ponte(Vector3.new(0, 0, 90), 34, 12)
	ponte1.Parent = root
	local ponte2 = ModelFactory.ponte(Vector3.new(0, 0, 270), 34, 12)
	ponte2.Parent = root

	-- Forja: base de pedra + bigorna, magma e braseiros.
	local forja = parte(
		estacoes,
		"Forja",
		lobby + Vector3.new(-30, 1, 14),
		Vector3.new(14, 2, 14),
		Color3.fromRGB(88, 90, 104),
		Enum.Material.Slate
	)
	etiqueta(forja, "FORJA", "Vender fragmentos", Color3.fromRGB(255, 214, 120), 7)
	prompt(forja, "Vender Fragmentos", 12)
	local forjaDecor = ModelFactory.forjaDecor()
	decorar(estacoes, forjaDecor, forja.Position + Vector3.new(0, 1, 0))

	-- Bancada de gear: mesa com ferramentas.
	local bancada = parte(
		estacoes,
		"BancadaGear",
		lobby + Vector3.new(30, 1, 14),
		Vector3.new(14, 2, 14),
		Color3.fromRGB(84, 86, 100),
		Enum.Material.Slate
	)
	etiqueta(bancada, "BANCADA DE GEAR", "Evoluir e upgrades", Color3.fromRGB(150, 230, 255), 7)
	prompt(bancada, "Abrir Bancada", 12)
	local bancadaDecor = ModelFactory.bancadaDecor()
	decorar(estacoes, bancadaDecor, bancada.Position + Vector3.new(0, 1, 0))

	-- Pedestais de ovos.
	local posicoesOvos =
		{ lobby + Vector3.new(-34, 1, -12), lobby + Vector3.new(0, 1, -12), lobby + Vector3.new(34, 1, -12) }
	local chaves = { "Pedra", "Cristalino", "Cosmico" }
	for i, chave in ipairs(chaves) do
		local ovo = Config.Ovos[chave]
		local modeloOvo = ModelFactory.ovo(ovo.Cor, chave)
		modeloOvo:PivotTo(CFrame.new(posicoesOvos[i]))
		modeloOvo.Parent = estacoes
		local pedestal = modeloOvo:FindFirstChild("Pedestal") :: Part
		local chances = {}
		for _, pet in ipairs(ovo.Pets) do
			table.insert(chances, pet.Raridade .. " " .. math.floor(pet.Chance * 100) .. "%")
		end
		etiqueta(pedestal, ovo.Nome, ovo.Preco .. " ouro | " .. table.concat(chances, " "), Color3.new(1, 1, 1), 7)
		prompt(pedestal, "Comprar Ovo", 12)
		luz(pedestal, ovo.Cor, 16, 1.0)
	end

	-- Máquina de fusão.
	local fusao = parte(
		estacoes,
		"MaquinaFusao",
		lobby + Vector3.new(0, 1, 34),
		Vector3.new(12, 2, 12),
		Color3.fromRGB(96, 92, 112),
		Enum.Material.Slate
	)
	etiqueta(fusao, "MÁQUINA DE FUSÃO", "3 pets iguais = evolução", Color3.fromRGB(255, 235, 150), 8)
	prompt(fusao, "Abrir Fusão", 12)
	local fusaoDecor = ModelFactory.fusaoDecor()
	decorar(estacoes, fusaoDecor, fusao.Position + Vector3.new(0, 1, 0))
	-- O núcleo vira filho direto de `estacoes`: o GameServer o busca por nome
	-- para girar. Reparentar parte ancorada preserva a posição no mundo.
	local nucleoFusao = fusaoDecor:FindFirstChild("NucleoFusao")
	if nucleoFusao and nucleoFusao:IsA("BasePart") then
		nucleoFusao.Parent = estacoes
	end

	-- Altar de rebirth.
	local altar = parte(
		estacoes,
		"AltarRebirth",
		lobby + Vector3.new(0, 1, -36),
		Vector3.new(16, 2, 16),
		Color3.fromRGB(96, 90, 116),
		Enum.Material.Marble
	)
	etiqueta(altar, "ALTAR DE REBIRTH", "Nível 8 + 25.000 ouro", Color3.fromRGB(205, 155, 255), 9)
	prompt(altar, "Rebirth", 12)
	local altarDecor = ModelFactory.altarDecor()
	decorar(estacoes, altarDecor, altar.Position + Vector3.new(0, 1, 0))

	-- Sala VIP: piso, colunas, cristal real, baú e barreira.
	local vip = lobby + Vector3.new(50, 1, 50)
	local pisoVip =
		parte(estacoes, "PisoVIP", vip, Vector3.new(34, 2, 34), Color3.fromRGB(206, 184, 120), Enum.Material.Marble)
	etiqueta(pisoVip, "SALA VIP", "Exclusivo Imperador", Color3.fromRGB(255, 220, 100), 8)
	for i = 1, 4 do
		local sinalX = if i % 2 == 1 then -1 else 1
		local sinalZ = if i <= 2 then -1 else 1
		local coluna = parte(
			estacoes,
			"ColunaVIP_" .. i,
			vip + Vector3.new(sinalX * 14, 6, sinalZ * 14),
			Vector3.new(2.5, 12, 2.5),
			Color3.fromRGB(230, 206, 140),
			Enum.Material.Marble
		)
		luz(coluna, Color3.fromRGB(255, 220, 120), 18, 1.0)
	end
	local barreira = parte(
		estacoes,
		"BarreiraVIP",
		vip + Vector3.new(-17, 4, 0),
		Vector3.new(1, 9, 16),
		Color3.fromRGB(255, 210, 90),
		Enum.Material.Neon,
		0.6
	)
	barreira.CanCollide = false
	local real = parte(
		cristais,
		"CristalReal",
		vip + Vector3.new(6, 5, 4),
		Vector3.new(3, 8, 3),
		Color3.fromRGB(255, 230, 120),
		Enum.Material.Neon,
		0.08
	)
	real:SetAttribute("Vida", Config.CristalVida)
	real:SetAttribute("MaxVida", Config.CristalVida)
	real:SetAttribute("Zona", 1)
	local cliqueReal = Instance.new("ClickDetector")
	cliqueReal.MaxActivationDistance = Config.AlcanceExtracao
	cliqueReal.Parent = real
	prompt(real, "Extrair Cristal Real", Config.AlcanceExtracao)
	luz(real, Color3.fromRGB(255, 220, 100), 16, 1.4)
	local bau = parte(
		estacoes,
		"BauVIP",
		vip + Vector3.new(-6, 1, 12),
		Vector3.new(5, 2, 5),
		Color3.fromRGB(92, 60, 36),
		Enum.Material.WoodPlanks
	)
	prompt(bau, "Abrir Baú VIP", 12)
	local bauDecor = ModelFactory.bauDecor()
	decorar(estacoes, bauDecor, bau.Position + Vector3.new(0, 1, 0))

	-- Vitrines dos passes.
	for i = 1, 3 do
		local corV = if i == 1
			then Color3.fromRGB(140, 120, 100)
			elseif i == 2 then Color3.fromRGB(80, 230, 255)
			else Color3.fromRGB(255, 215, 80)
		local totem = parte(
			estacoes,
			"Vitrine_" .. i,
			lobby + Vector3.new(-50, 1, 40 + (i - 1) * 12),
			Vector3.new(3, 1, 3),
			Color3.fromRGB(120, 112, 100),
			Enum.Material.Slate
		)
		local vitrine = ModelFactory.vitrineDecor(corV)
		decorar(estacoes, vitrine, totem.Position + Vector3.new(0, 0.5, 0))
		etiqueta(totem, "PASSE " .. tostring(i * 5) .. " R$", "Loja Robux", corV, 6)
	end

	-- Portais com arco monumental.
	for i, info in ipairs(Config.Portais) do
		local arco =
			ModelFactory.arcoPortal(Vector3.new(info.Posicao.X, 1, info.Posicao.Z), Color3.fromRGB(180, 110, 255))
		arco.Name = "ArcoPortal_" .. i
		arco.Parent = estacoes
		local portal = parte(
			estacoes,
			"Portal_" .. i,
			info.Posicao,
			Vector3.new(12, 12, 1),
			Color3.fromRGB(170, 90, 255),
			Enum.Material.Neon,
			0.45
		)
		portal:SetAttribute("NivelRequerido", info.Nivel)
		portal:SetAttribute("Zona", info.Zona)
		etiqueta(portal, info.Nome, "Requer nível " .. info.Nivel, Color3.fromRGB(225, 205, 255), 9)
		luz(portal, Color3.fromRGB(180, 90, 255), 20, 1.2)
	end

	-- Ambientação: árvores, lanternas e pedras.
	for _, zona in ipairs(Config.Zonas) do
		for j = 1, 6 do
			local angulo = j * (math.pi / 3) + 0.3
			local arvore =
				ModelFactory.arvore(zona.Centro + Vector3.new(math.cos(angulo) * 64, 0, math.sin(angulo) * 64), 1)
			arvore.Parent = root
			if j % 2 == 0 then
				ModelFactory.lanterna(zona.Centro + Vector3.new(math.cos(angulo) * 52, 0, math.sin(angulo) * 52)).Parent =
					root
			end
		end
		for j = 1, 5 do
			local angulo = j * 1.1 + 0.6
			local pedra = parte(
				root,
				"Pedra_Z" .. zona.Centro.Z .. "_" .. j,
				zona.Centro + Vector3.new(math.cos(angulo) * 44, 0.8, math.sin(angulo) * 44),
				Vector3.new(2 + j % 3, 1.6, 2 + (j + 1) % 3),
				Color3.fromRGB(78, 80, 92),
				Enum.Material.Slate
			)
			pedra.CFrame = CFrame.new(pedra.Position) * CFrame.Angles(0, angulo, math.rad(8))
		end
	end

	-- Spawn: plataforma central, virado para o centro da ilha.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnAether"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(lobby + Vector3.new(0, 2, -52)) * CFrame.Angles(0, math.pi, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 0.25
	spawn.Color = Color3.fromRGB(150, 220, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Parent = root
	for i = 1, 8 do
		local angulo = (i - 1) * math.pi / 4
		parte(
			root,
			"AnelSpawn_" .. i,
			lobby + Vector3.new(math.cos(angulo) * 6, 2.2, -52 + math.sin(angulo) * 6),
			Vector3.new(1, 1, 1),
			Color3.fromRGB(150, 220, 255),
			Enum.Material.Neon,
			0.2
		)
	end

	return root
end

return Builder
