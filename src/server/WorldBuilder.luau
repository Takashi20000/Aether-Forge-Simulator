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
-- Tamanho/distância opcionais: a forja usa escala em studs para caber na tela.
local function etiqueta(
	pai: Instance,
	titulo: string,
	subtitulo: string,
	cor: Color3,
	altura: number,
	tamanho: UDim2?,
	maxDistancia: number?
): BillboardGui
	local bg = Instance.new("BillboardGui")
	bg.Name = "Etiqueta"
	bg.Size = tamanho or UDim2.new(0, 210, 0, 58)
	bg.StudsOffsetWorldSpace = Vector3.new(0, altura, 0)
	bg.AlwaysOnTop = false
	bg.LightInfluence = 0.25
	bg.MaxDistance = maxDistancia or 38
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
	tituloLabel.TextWrapped = false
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
	subLabel.TextWrapped = false
	subLabel.Font = Enum.Font.Gotham
	subLabel.TextXAlignment = Enum.TextXAlignment.Center
	subLabel.Parent = fundo
	bg.Parent = pai
	return bg
end

local function luz(pai: Instance, cor: Color3, alcance: number, intensidade: number)
	local l = Instance.new("PointLight")
	l.Color = cor
	-- Clamp: evita manchas neon na grama sem apagar o brilho dos cristais.
	l.Range = math.min(alcance, 14)
	l.Brightness = math.clamp(intensidade, 0, 1.2)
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
	-- Assenta pela base do bounding box: o pivô dos modelos não é a base.
	ModelFactory.assentar(modelo, posicao, rotY)
	modelo.Parent = pai
	return modelo
end

-- Cilindro vertical: o eixo nativo do Cylinder é X, então giramos 90° em Z.
local function cilindro(
	pai: Instance,
	nome: string,
	pos: Vector3,
	altura: number,
	diametro: number,
	cor: Color3,
	material: Enum.Material
): Part
	local p = parte(pai, nome, pos, Vector3.new(altura, diametro, diametro), cor, material)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	return p
end

-- Peça de cenário distante: só silhueta, nunca colide nem entra em raycast.
local function fantasma(p: Part): Part
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

-- Nuvens: mar único, bem abaixo das ilhas, + tufos achatados que quebram o plano.
local function nuvens(root: Instance)
	-- Camada única: um só plano evita aresta dura entre dois mares sobrepostos.
	-- 20000 de lado: a borda do mar some muito além do alcance da câmera.
	local mar = parte(
		root,
		"MarDeNuvens",
		Vector3.new(0, -140, 0),
		Vector3.new(20000, 4, 20000),
		Color3.fromRGB(198, 212, 236),
		Enum.Material.SmoothPlastic,
		0.72
	)
	-- Decorativo: não colide, não é tocado, não entra em raycast e não projeta sombra.
	mar.CanCollide = false
	mar.CanQuery = false
	mar.CanTouch = false
	mar.CastShadow = false

	-- Tufos: esferas achatadas em anel, com tamanho/altura variados para dar volume.
	local pasta = Instance.new("Folder")
	pasta.Name = "Nuvens"
	pasta.Parent = root
	for i = 1, 24 do
		local raio = 380 + (i % 7) * 110
		local angulo = math.rad((i - 1) * 15)
		local pos = Vector3.new(math.cos(angulo) * raio, -150 - (i % 5) * 14, math.sin(angulo) * raio)
		local tufo = parte(
			pasta,
			"TufoNuvem" .. i,
			pos,
			Vector3.new(240 + (i % 5) * 70, 10 + (i % 3) * 4, 240 + (i % 4) * 60),
			Color3.fromRGB(226, 236, 250),
			Enum.Material.SmoothPlastic,
			0.40 + (i % 3) * 0.07
		)
		-- Achatado: Shape Ball com eixo Y baixo simula cúmulo, não bolha.
		tufo.Shape = Enum.PartType.Ball
		tufo.CanCollide = false
		tufo.CanQuery = false
		tufo.CanTouch = false
		tufo.CastShadow = false
	end
end

-- Horizonte: anel de ilhas escuras e distantes que preenche o vazio do fundo.
local function ilhasDistantes(root: Instance)
	local horizonte = Instance.new("Folder")
	horizonte.Name = "Horizonte"
	horizonte.Parent = root

	local corRocha = Color3.fromRGB(72, 78, 102)
	local corTronco = Color3.fromRGB(50, 54, 74)
	local corCopa = Color3.fromRGB(58, 66, 86)

	for i = 1, 8 do
		-- Ângulo deslocado: evita simetria de roda que denuncia o truque.
		local angulo = (i - 1) * (math.pi * 2 / 8) + 0.35
		local raio = 900 + (i % 3) * 220
		local centro = Vector3.new(math.cos(angulo) * raio, 0, math.sin(angulo) * raio)

		local ilha = Instance.new("Model")
		ilha.Name = "IlhaDistante_" .. i
		ilha.Parent = horizonte

		local largX = 90 + (i % 4) * 30
		local largZ = 90 + (i % 3) * 25
		local topoY = -6 - (i % 3) * 14

		-- Bloco superior: o "chão" visível da silhueta.
		fantasma(
			parte(
				ilha,
				"Topo",
				centro + Vector3.new(0, topoY, 0),
				Vector3.new(largX, 8, largZ),
				corRocha,
				Enum.Material.Slate
			)
		)

		-- Cone de base: cilindro estreito bem abaixo, sugere a raiz rochosa da ilha.
		fantasma(
			cilindro(
				ilha,
				"Base",
				centro + Vector3.new(0, -32, 0),
				40,
				math.min(largX, largZ) * 0.55,
				corRocha,
				Enum.Material.Slate
			)
		)

		-- Duas árvores escuras: tronco + copa, apenas para dar escala à silhueta.
		local topoBloco = topoY + 4
		for j = 1, 2 do
			local desvioX = if j == 1 then -largX * 0.22 else largX * 0.24
			local desvioZ = if j == 1 then largZ * 0.12 else -largZ * 0.16
			local pe = centro + Vector3.new(desvioX, 0, desvioZ)
			fantasma(
				cilindro(
					ilha,
					"Tronco_" .. j,
					pe + Vector3.new(0, topoBloco + 3.5, 0),
					7,
					2,
					corTronco,
					Enum.Material.Slate
				)
			)
			local copa = fantasma(
				parte(
					ilha,
					"Copa_" .. j,
					pe + Vector3.new(0, topoBloco + 10.5, 0),
					Vector3.new(7, 7, 7),
					corCopa,
					Enum.Material.Slate
				)
			)
			copa.Shape = Enum.PartType.Ball
		end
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
			pos = lobby + Vector3.new(-54, 0, 44),
			rot = math.rad(135),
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
	-- Remove o Baseplate padrão e configura iluminação equilibrada.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 15
	lighting.Brightness = 1.45
	lighting.Ambient = Color3.fromRGB(105, 115, 140)
	lighting.OutdoorAmbient = Color3.fromRGB(130, 145, 170)
	lighting.EnvironmentDiffuseScale = 0.6
	lighting.EnvironmentSpecularScale = 0.8
	lighting.GlobalShadows = true
	-- ShadowSoftness pode faltar em definições de tipo antigas: protege com pcall.
	pcall(function()
		(lighting :: any).ShadowSoftness = 0.5
	end)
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
	atmosfera.Density = 0.18
	atmosfera.Offset = 0.15
	atmosfera.Color = Color3.fromRGB(199, 212, 232)
	atmosfera.Decay = Color3.fromRGB(106, 118, 134)
	atmosfera.Glare = 0.05
	atmosfera.Haze = 0.55
	local raios = lighting:FindFirstChild("SunRays") :: SunRaysEffect
	raios.Intensity = 0.08
	raios.Spread = 0.6
	local correcao = lighting:FindFirstChild("ColorCorrection") :: ColorCorrectionEffect
	correcao.Saturation = 0.12
	correcao.Contrast = 0.08
	correcao.Brightness = 0
	correcao.TintColor = Color3.fromRGB(255, 250, 242)
	local bloom = lighting:FindFirstChild("Bloom") :: BloomEffect
	bloom.Intensity = 0.15
	bloom.Threshold = 1.6
	bloom.Size = 24

	local antigo = workspace:FindFirstChild("AetherForge")
	if antigo then
		antigo:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "AetherForge"
	root.Parent = workspace
	nuvens(root)
	ilhasDistantes(root)
	local cristais = Instance.new("Folder")
	cristais.Name = "Cristais"
	cristais.Parent = root
	local estacoes = Instance.new("Folder")
	estacoes.Name = "Estacoes"
	estacoes.Parent = root

	-- Ilhas: plataforma, raiz rochosa, obeliscos e cristais.
	for i, zona in ipairs(Config.Zonas) do
		local materialChao = if i == 1
			then Enum.Material.Grass
			elseif i == 2 then Enum.Material.Cobblestone
			else Enum.Material.Slate
		local corChao = if i == 1
			then Color3.fromRGB(96, 148, 98)
			elseif i == 2 then Color3.fromRGB(84, 132, 120)
			else Color3.fromRGB(92, 84, 116)
		-- Chao com 6 de espessura e centro rebaixado: o topo continua em y = 1.
		local chao = parte(
			root,
			"Chao_Z" .. i,
			zona.Centro + Vector3.new(0, -2, 0),
			Vector3.new(150, 6, 150),
			corChao,
			materialChao
		)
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
			local obelisco = ModelFactory.obelisco(pos, zona.Cor, math.rad(j * 22))
			obelisco.Name = "Obelisco_Z" .. i .. "_" .. j
			obelisco.Parent = root
		end

		for j = 1, zona.Cristais do
			local angulo = (j - 1) * (math.pi * 2 / zona.Cristais)
			local raio = 18 + (j % 3) * 9
			local pos = zona.Centro + Vector3.new(math.cos(angulo) * raio, 1, math.sin(angulo) * raio)
			local cor = zona.Cor:Lerp(Color3.fromRGB(255, 255, 255), 0.05)
			local nomeCristal = "Cristal_Z" .. i .. "_" .. j
			local cluster = ModelFactory.cristal(cor, 1)
			cluster.Name = nomeCristal
			-- Assenta o cluster pela base (pivô no núcleo a 2,1 studs do chão).
			ModelFactory.assentar(cluster, pos, j * 0.45)
			local cristal = cluster:FindFirstChild("Nucleo") :: Part
			cristal.Name = nomeCristal
			cristal:SetAttribute("Vida", Config.CristalVida)
			cristal:SetAttribute("MaxVida", Config.CristalVida)
			cristal:SetAttribute("Zona", i)
			local clique = Instance.new("ClickDetector")
			-- Extrator Etéreo alcança 24 studs.
			clique.MaxActivationDistance = Config.Extrator.Raio
			clique.Parent = cristal
			prompt(cristal, "Extrair Fragmentos", Config.Extrator.Raio)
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

	-- Forja: 1 por zona. Z2 rende +10% na venda, Z3 +25%.
	-- Z2/Z3 ficam no centro exato (unico vazio de 14x14 antes do anel de cristais em raio 18).
	local forjas = {
		{ nome = "Forja", mult = 1.0, pos = lobby + Vector3.new(-30, 1, 14) },
		{ nome = "ForjaZ2", mult = 1.1, pos = Config.Zonas[2].Centro + Vector3.new(0, 1, 0) },
		{ nome = "ForjaZ3", mult = 1.25, pos = Config.Zonas[3].Centro + Vector3.new(0, 1, 0) },
	}
	for _, info in ipairs(forjas) do
		local forja = parte(
			estacoes,
			info.nome,
			info.pos,
			Vector3.new(14, 2, 14),
			Color3.fromRGB(84, 86, 100),
			Enum.Material.Slate
		)
		forja:SetAttribute("MultiplicadorVenda", info.mult)
		parte(
			estacoes,
			info.nome .. "Base",
			forja.Position + Vector3.new(0, -0.5, 0),
			Vector3.new(18, 1, 18),
			Color3.fromRGB(76, 78, 92),
			Enum.Material.Slate
		)
		local decor = ModelFactory.forjaDecor()
		decorar(estacoes, decor, forja.Position + Vector3.new(0, 1, 0))
		-- Altura visual (laje + monumento): a placa sobe só até o meio-alto.
		local alturaForja = forja.Size.Y + decor:GetExtentsSize().Y
		local bonus = math.floor((info.mult - 1) * 100 + 0.5)
		etiqueta(
			forja,
			"FORJA",
			if bonus > 0 then "Vender (+" .. bonus .. "%)" else "Vender fragmentos",
			Color3.fromRGB(255, 214, 120),
			alturaForja * 0.35,
			UDim2.new(0, 240, 0, 70),
			48
		)
		prompt(forja, "Vender Fragmentos", 12)
	end

	-- Bancada de gear: mesa com ferramentas.
	local bancada = cilindro(
		estacoes,
		"BancadaGear",
		lobby + Vector3.new(30, 1, 14),
		2,
		13,
		Color3.fromRGB(126, 122, 116),
		Enum.Material.Slate
	)
	etiqueta(bancada, "BANCADA DE GEAR", "Evoluir e upgrades", Color3.fromRGB(150, 230, 255), 14)
	prompt(bancada, "Abrir Bancada", 12)
	local bancadaDecor = ModelFactory.bancadaDecor()
	decorar(estacoes, bancadaDecor, bancada.Position + Vector3.new(0, 1, 0))

	-- Pedestais de ovos: um por zona (Pedra Z1, Cristalino Z2, Cosmico Z3).
	local posicoesOvos = {
		lobby + Vector3.new(16, 1, 20),
		Config.Zonas[2].Centro + Vector3.new(0, 1, -16),
		Config.Zonas[3].Centro + Vector3.new(0, 1, -16),
	}
	local chaves = { "Pedra", "Cristalino", "Cosmico" }
	for i, chave in ipairs(chaves) do
		local ovo = Config.Ovos[chave]
		local modeloOvo = ModelFactory.ovo(ovo.Cor, chave)
		-- Casca do ovo ficava enterrada: assenta pela base do box, não pelo pedestal.
		ModelFactory.assentar(modeloOvo, posicoesOvos[i])
		modeloOvo.Parent = estacoes
		local pedestal = modeloOvo:FindFirstChild("Pedestal") :: Part
		local chances = {}
		for _, pet in ipairs(ovo.Pets) do
			table.insert(chances, pet.Raridade .. " " .. math.floor(pet.Chance * 100) .. "%")
		end
		etiqueta(pedestal, ovo.Nome, ovo.Preco .. " ouro | " .. table.concat(chances, " "), Color3.new(1, 1, 1), 9)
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
	etiqueta(altar, "ALTAR DE REBIRTH", "Nível 8 + 25.000 ouro", Color3.fromRGB(205, 155, 255), 20)
	prompt(altar, "Rebirth", 12)
	local altarDecor = ModelFactory.altarDecor()
	decorar(estacoes, altarDecor, altar.Position + Vector3.new(0, 1, 0))

	-- Sala VIP: piso de mármore, colunas, portal, tapete, trono, cristal e baú.
	local vip = lobby + Vector3.new(50, 1, 50)
	-- `vip` é o centro do piso (2 de espessura): o topo pisável fica 1 acima.
	local topoVip = vip.Y + 1

	local pisoVip =
		parte(estacoes, "PisoVIP", vip, Vector3.new(34, 2, 34), Color3.fromRGB(198, 190, 178), Enum.Material.Marble)
	etiqueta(pisoVip, "SALA VIP", "Exclusivo Imperador", Color3.fromRGB(255, 220, 100), 14)

	-- Filetes dourados rentes ao topo: desenham o perímetro sem virar pista.
	local filetesPiso = {
		{ Vector3.new(0, 1.08, 16.4), Vector3.new(34, 0.15, 1.2) },
		{ Vector3.new(0, 1.08, -16.4), Vector3.new(34, 0.15, 1.2) },
		{ Vector3.new(16.4, 1.08, 0), Vector3.new(1.2, 0.15, 34) },
		{ Vector3.new(-16.4, 1.08, 0), Vector3.new(1.2, 0.15, 34) },
	}
	for i, filete in ipairs(filetesPiso) do
		parte(
			estacoes,
			"FileteVIP_" .. i,
			vip + filete[1],
			filete[2],
			Color3.fromRGB(255, 215, 120),
			Enum.Material.Neon,
			0.35
		)
	end

	-- Quatro colunas (fuste + base + capitel). Só duas recebem luz pontual.
	for i = 1, 4 do
		local sinalX = if i % 2 == 1 then -1 else 1
		local sinalZ = if i <= 2 then -1 else 1
		local eixo = Vector3.new(vip.X + sinalX * 14, 0, vip.Z + sinalZ * 14)
		local fuste = parte(
			estacoes,
			"ColunaVIP_" .. i,
			eixo + Vector3.new(0, 6, 0),
			Vector3.new(2.5, 12, 2.5),
			Color3.fromRGB(230, 206, 140),
			Enum.Material.Marble
		)
		parte(
			estacoes,
			"BaseColunaVIP_" .. i,
			eixo + Vector3.new(0, 1.4, 0),
			Vector3.new(3.4, 0.8, 3.4),
			Color3.fromRGB(230, 206, 140),
			Enum.Material.Marble
		)
		parte(
			estacoes,
			"CapitelVIP_" .. i,
			eixo + Vector3.new(0, 10.6, 0),
			Vector3.new(3.4, 0.8, 3.4),
			Color3.fromRGB(230, 206, 140),
			Enum.Material.Marble
		)
		if i == 1 or i == 4 then
			luz(fuste, Color3.fromRGB(255, 220, 120), 14, 1.0)
		end
	end

	-- Portal de entrada a oeste: dois pilares, viga e véu neon sem colisão.
	local portalX = vip.X - 16.5
	for i, sinalZ in ipairs({ -1, 1 }) do
		parte(
			estacoes,
			"VIP_Pilar" .. i,
			Vector3.new(portalX, 7.5, vip.Z + sinalZ * 8),
			Vector3.new(2.5, 11, 2.5),
			Color3.fromRGB(230, 206, 140),
			Enum.Material.Marble
		)
	end
	parte(
		estacoes,
		"VIP_Viga",
		Vector3.new(portalX, 13.5, vip.Z),
		Vector3.new(3, 2, 18),
		Color3.fromRGB(230, 206, 140),
		Enum.Material.Marble
	)
	local barreira = parte(
		estacoes,
		"BarreiraVIP",
		Vector3.new(portalX, 7.5, vip.Z),
		Vector3.new(0.5, 9, 14),
		Color3.fromRGB(255, 236, 170),
		Enum.Material.Neon,
		0.86
	)
	barreira.CanCollide = false

	-- Tapete do portal ao trono, com dois filetes dourados de borda.
	parte(
		estacoes,
		"VIP_Tapete",
		vip + Vector3.new(0, 1.1, 0),
		Vector3.new(26, 0.12, 7),
		Color3.fromRGB(150, 44, 58),
		Enum.Material.Fabric
	)
	for i, sinalZ in ipairs({ -1, 1 }) do
		parte(
			estacoes,
			"FileteTapete" .. i,
			vip + Vector3.new(0, 1.16, sinalZ * 3.6),
			Vector3.new(26, 0.14, 0.5),
			Color3.fromRGB(255, 215, 120),
			Enum.Material.Metal
		)
	end

	-- Trono encostado na parede leste, olhando para o portal.
	local ouro = Color3.fromRGB(220, 200, 150)
	local trono = Vector3.new(vip.X + 11, topoVip, vip.Z)
	parte(estacoes, "Trono_Base", trono + Vector3.new(0, 0.6, 0), Vector3.new(5, 1.2, 4), ouro, Enum.Material.Marble)
	parte(estacoes, "Trono_Assento", trono + Vector3.new(0, 1.7, 0), Vector3.new(5, 1, 3), ouro, Enum.Material.Marble)
	parte(
		estacoes,
		"Trono_Encosto",
		trono + Vector3.new(2.2, 4.2, 0),
		Vector3.new(1, 6, 4.4),
		ouro,
		Enum.Material.Marble
	)
	parte(estacoes, "Trono_Braco1", trono + Vector3.new(0, 2.6, -2), Vector3.new(1, 2.4, 1), ouro, Enum.Material.Marble)
	parte(estacoes, "Trono_Braco2", trono + Vector3.new(0, 2.6, 2), Vector3.new(1, 2.4, 1), ouro, Enum.Material.Marble)
	local coroa = parte(
		estacoes,
		"Trono_Coroa",
		trono + Vector3.new(2.2, 7.6, 0),
		Vector3.new(1.2, 1.2, 1.2),
		Color3.fromRGB(255, 215, 100),
		Enum.Material.Neon,
		0.1
	)
	coroa.Shape = Enum.PartType.Ball
	for i, sinalZ in ipairs({ -1, 1 }) do
		parte(
			estacoes,
			"Trono_Ponta" .. i,
			trono + Vector3.new(2.2, 8.8, sinalZ * 0.6),
			Vector3.new(0.4, 1.4, 0.4),
			Color3.fromRGB(255, 215, 100),
			Enum.Material.Neon,
			0.1
		)
	end

	local real = parte(
		cristais,
		"CristalReal",
		vip + Vector3.new(6, 5, 4),
		Vector3.new(2.4, 6, 2.4),
		Color3.fromRGB(255, 230, 120),
		Enum.Material.Neon,
		0.4
	)
	real:SetAttribute("Vida", Config.CristalVida)
	real:SetAttribute("MaxVida", Config.CristalVida)
	real:SetAttribute("Zona", 1)
	local cliqueReal = Instance.new("ClickDetector")
	cliqueReal.MaxActivationDistance = Config.Extrator.Raio
	cliqueReal.Parent = real
	prompt(real, "Extrair Cristal Real", Config.Extrator.Raio)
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
		-- Sapata: topo em y = 1 (mesma altura do deck da ponte) e 23 de largura
		-- para cobrir os pilares do arco, que ficam em ±8.
		parte(
			estacoes,
			"PortalSapata_" .. i,
			Vector3.new(info.Posicao.X, 0.4, info.Posicao.Z),
			Vector3.new(23, 1.2, 10),
			Color3.fromRGB(70, 74, 88),
			Enum.Material.Slate
		)
		local arco =
			ModelFactory.arcoPortal(Vector3.new(info.Posicao.X, 1, info.Posicao.Z), Color3.fromRGB(180, 110, 255))
		arco.Name = "ArcoPortal_" .. i
		arco.Parent = estacoes
		-- Dois aros estáticos cruzados: dão leitura de vórtice ao portal.
		local aro1 = parte(
			estacoes,
			"PortalAro_" .. i .. "_1",
			info.Posicao,
			Vector3.new(12, 13.5, 0.25),
			Color3.fromRGB(190, 120, 255),
			Enum.Material.Neon,
			0.55
		)
		-- Aros são só visuais: sem toque/raycast, não disputam o cooldown do portal.
		aro1.CanCollide = false
		aro1.CanTouch = false
		aro1.CanQuery = false
		local aro2 = parte(
			estacoes,
			"PortalAro_" .. i .. "_2",
			info.Posicao,
			Vector3.new(13.5, 12, 0.25),
			Color3.fromRGB(190, 120, 255),
			Enum.Material.Neon,
			0.75
		)
		aro2.CanCollide = false
		aro2.CanTouch = false
		aro2.CanQuery = false
		local portal = parte(
			estacoes,
			"Portal_" .. i,
			info.Posicao,
			Vector3.new(10, 12, 0.6),
			Color3.fromRGB(170, 90, 255),
			Enum.Material.Neon,
			0.55
		)
		portal:SetAttribute("NivelRequerido", info.Nivel)
		portal:SetAttribute("OuroRequerido", info.Ouro)
		portal:SetAttribute("RebirthRequerido", info.Rebirth)
		portal:SetAttribute("Zona", info.Zona)
		local requisitos = "Requer nível " .. info.Nivel
		if info.Ouro > 0 then
			requisitos ..= " + " .. info.Ouro .. " ouro"
		end
		if info.Rebirth > 0 then
			requisitos ..= " + " .. info.Rebirth .. " rebirth"
		end
		etiqueta(portal, info.Nome, requisitos, Color3.fromRGB(225, 205, 255), 21)
		luz(portal, Color3.fromRGB(180, 90, 255), 20, 1.2)
	end

	-- Ambientação em escala real: árvores, arbustos, lanternas e pedras.
	-- y = 1 em todas: o topo do chão das zonas fica em y = 1, não em 0.
	local coresCopa = {
		Color3.fromRGB(58, 138, 76),
		Color3.fromRGB(48, 150, 152),
		Color3.fromRGB(126, 74, 176),
	}
	-- Corredores das pontes: nenhuma vegetação nasce aqui.
	local function naPonte(pos: Vector3): boolean
		local pertoX = math.abs(pos.X) < 24
		local corredor1 = pos.Z > 60 and pos.Z < 120
		local corredor2 = pos.Z > 240 and pos.Z < 300
		return pertoX and (corredor1 or corredor2)
	end

	-- Forjas Z1/Z2/Z3: vegetação a menos de 26 studs encobre a estação.
	local posicoesForjas = {
		lobby + Vector3.new(-30, 1, 14),
		Config.Zonas[2].Centro + Vector3.new(0, 1, 0),
		Config.Zonas[3].Centro + Vector3.new(0, 1, 0),
	}
	local function pertoDeForja(pos: Vector3, raio: number?): boolean
		local limite = raio or 26
		local plano = Vector3.new(pos.X, 0, pos.Z)
		for _, p in ipairs(posicoesForjas) do
			-- Distância no plano XZ: a altura da árvore não conta.
			if (plano - Vector3.new(p.X, 0, p.Z)).Magnitude < limite then
				return true
			end
		end
		return false
	end

	for i, zona in ipairs(Config.Zonas) do
		local corCopa = coresCopa[i] or coresCopa[1]

		-- 14 árvores: raio largo abre a clareira e libera a visão das estações.
		for j = 1, 14 do
			local angulo = (j - 1) * (math.pi * 2 / 14) + i * 0.7
			local raio = 54 + (j % 4) * 6
			local escala = 0.9 + (j % 3) * 0.1
			local pos = zona.Centro + Vector3.new(math.cos(angulo) * raio, 1, math.sin(angulo) * raio)
			if not naPonte(pos) and not pertoDeForja(pos) then
				local arvore = ModelFactory.arvore(pos, escala, corCopa:Lerp(Color3.new(1, 1, 1), (j % 3) * 0.06))
				arvore.Name = "Arvore_" .. i .. "_" .. j
				arvore.Parent = root
			end
		end

		-- 10 arbustos entre 42 e 70 studs: preenchem o sub-bosque sem fechar a praça.
		for j = 1, 10 do
			local angulo = (j - 1) * (math.pi * 2 / 10) + i * 0.4
			local raio = 42 + (j % 5) * 7
			local pos = zona.Centro + Vector3.new(math.cos(angulo) * raio, 1, math.sin(angulo) * raio)
			if not naPonte(pos) and not pertoDeForja(pos) then
				local arbusto = ModelFactory.arbusto(
					pos,
					0.9 + (j % 3) * 0.15,
					corCopa:Lerp(Color3.fromRGB(255, 255, 255), 0.08 * (j % 4))
				)
				arbusto.Name = "Arbusto_" .. i .. "_" .. j
				arbusto.Parent = root
			end
		end

		-- 8 pedras entre 38 e 62 studs, soltas no anel externo.
		for j = 1, 8 do
			local angulo = (j - 1) * (math.pi * 2 / 8) + i * 0.9
			local raio = 38 + (j % 4) * 8
			local pos = zona.Centro + Vector3.new(math.cos(angulo) * raio, 1, math.sin(angulo) * raio)
			if not naPonte(pos) then
				local pedra = ModelFactory.pedra(pos, 0.9 + (j % 3) * 0.18)
				pedra.Name = "Pedra_" .. i .. "_" .. j
				pedra.Parent = root
			end
		end

		-- Duas lanternas por zona, no anel interno de circulação.
		for j = 1, 2 do
			local angulo = i * 0.7 + (j - 1) * math.pi
			local lanterna =
				ModelFactory.lanterna(zona.Centro + Vector3.new(math.cos(angulo) * 52, 1, math.sin(angulo) * 52))
			lanterna.Parent = root
		end
	end

	-- ===== Fechamento da Sala VIP: 4 paredes (3 com janela de vidro) + teto =====
	local pv = Color3.fromRGB(198, 190, 178)
	local vid = Color3.fromRGB(255, 232, 170)
	local yP = topoVip
	local function muro(
		nome: string,
		pos: Vector3,
		tam: Vector3,
		cor: Color3?,
		mat: Enum.Material?,
		transp: number?
	): Part
		return parte(estacoes, nome, pos, tam, cor or pv, mat or Enum.Material.Marble, transp)
	end
	-- Norte (z + 17) com janela central de 16 x 5.
	muro("VIP_N_Baixo", Vector3.new(vip.X, yP + 2.25, vip.Z + 17), Vector3.new(36, 4.5, 1))
	muro("VIP_N_Alto", Vector3.new(vip.X, yP + 10.75, vip.Z + 17), Vector3.new(36, 2.5, 1))
	muro("VIP_N_Esq", Vector3.new(vip.X - 13, yP + 7, vip.Z + 17), Vector3.new(10, 5, 1))
	muro("VIP_N_Dir", Vector3.new(vip.X + 13, yP + 7, vip.Z + 17), Vector3.new(10, 5, 1))
	muro("VIP_N_Vidro", Vector3.new(vip.X, yP + 7, vip.Z + 17), Vector3.new(16, 5, 0.4), vid, Enum.Material.Glass, 0.5)
	-- Sul (z - 17).
	muro("VIP_S_Baixo", Vector3.new(vip.X, yP + 2.25, vip.Z - 17), Vector3.new(36, 4.5, 1))
	muro("VIP_S_Alto", Vector3.new(vip.X, yP + 10.75, vip.Z - 17), Vector3.new(36, 2.5, 1))
	muro("VIP_S_Esq", Vector3.new(vip.X - 13, yP + 7, vip.Z - 17), Vector3.new(10, 5, 1))
	muro("VIP_S_Dir", Vector3.new(vip.X + 13, yP + 7, vip.Z - 17), Vector3.new(10, 5, 1))
	muro("VIP_S_Vidro", Vector3.new(vip.X, yP + 7, vip.Z - 17), Vector3.new(16, 5, 0.4), vid, Enum.Material.Glass, 0.5)
	-- Leste (x + 17).
	muro("VIP_L_Baixo", Vector3.new(vip.X + 17, yP + 2.25, vip.Z), Vector3.new(1, 4.5, 36))
	muro("VIP_L_Alto", Vector3.new(vip.X + 17, yP + 10.75, vip.Z), Vector3.new(1, 2.5, 36))
	muro("VIP_L_Esq", Vector3.new(vip.X + 17, yP + 7, vip.Z - 13), Vector3.new(1, 5, 10))
	muro("VIP_L_Dir", Vector3.new(vip.X + 17, yP + 7, vip.Z + 13), Vector3.new(1, 5, 10))
	muro("VIP_L_Vidro", Vector3.new(vip.X + 17, yP + 7, vip.Z), Vector3.new(0.4, 5, 16), vid, Enum.Material.Glass, 0.5)
	-- Oeste (x - 17): dois segmentos, deixando a abertura do portal (z +- 9).
	muro("VIP_O_1", Vector3.new(vip.X - 17, yP + 6, vip.Z + 13), Vector3.new(1, 12, 8))
	muro("VIP_O_2", Vector3.new(vip.X - 17, yP + 6, vip.Z - 13), Vector3.new(1, 12, 8))
	-- Teto: impede pular por cima.
	muro("VIP_Teto", Vector3.new(vip.X, yP + 12.4, vip.Z), Vector3.new(36, 0.8, 36))

	-- ===== Divisas a prova de contorno, perimetro e piso de resgate =====
	-- Invisivel e solido: o jogador bate, mas nao ve nem toca.
	local function barreiraMapa(nome: string, pos: Vector3, tam: Vector3): Part
		local p = parte(root, nome, pos, tam, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
		p.CanCollide = true
		p.CanTouch = false
		p.CanQuery = false
		return p
	end
	for _, z in ipairs({ 108, 288 }) do
		local sufixo = if z == 108 then "1" else "2"
		barreiraMapa("Divisa" .. sufixo .. "_Esq", Vector3.new(-41, 40, z), Vector3.new(68, 80, 2))
		barreiraMapa("Divisa" .. sufixo .. "_Dir", Vector3.new(41, 40, z), Vector3.new(68, 80, 2))
		-- Gatilho no vao do portal: o servidor decide quem passa (CanCollide = false).
		local gatilho = parte(
			root,
			"GatilhoZona" .. sufixo,
			Vector3.new(0, 6, z),
			Vector3.new(14, 12, 4),
			Color3.new(1, 1, 1),
			Enum.Material.SmoothPlastic,
			1
		)
		gatilho.CanCollide = false
		gatilho.CanTouch = true
		gatilho.CanQuery = false
	end
	-- Perimetro invisivel das 3 ilhas. Os lados que recebem ponte tem um vao
	-- central de 14 studs (|x| < 7), do tamanho da ponte; os demais ficam fechados.
	local ponteN = { true, true, false }
	local ponteS = { false, true, true }
	for i, zona in ipairs(Config.Zonas) do
		local c = zona.Centro
		if ponteN[i] then
			barreiraMapa("Perim" .. i .. "_N_Esq", Vector3.new(c.X - 41, 20, c.Z + 76), Vector3.new(68, 40, 2))
			barreiraMapa("Perim" .. i .. "_N_Dir", Vector3.new(c.X + 41, 20, c.Z + 76), Vector3.new(68, 40, 2))
		else
			barreiraMapa("Perim" .. i .. "_N", Vector3.new(c.X, 20, c.Z + 76), Vector3.new(154, 40, 2))
		end
		if ponteS[i] then
			barreiraMapa("Perim" .. i .. "_S_Esq", Vector3.new(c.X - 41, 20, c.Z - 76), Vector3.new(68, 40, 2))
			barreiraMapa("Perim" .. i .. "_S_Dir", Vector3.new(c.X + 41, 20, c.Z - 76), Vector3.new(68, 40, 2))
		else
			barreiraMapa("Perim" .. i .. "_S", Vector3.new(c.X, 20, c.Z - 76), Vector3.new(154, 40, 2))
		end
		barreiraMapa("Perim" .. i .. "_L", Vector3.new(c.X + 76, 20, c.Z), Vector3.new(2, 40, 154))
		barreiraMapa("Perim" .. i .. "_O", Vector3.new(c.X - 76, 20, c.Z), Vector3.new(2, 40, 154))
	end
	-- Piso de resgate: quem cair abaixo de -50 toca aqui e o servidor teleporta de volta.
	local resgate = parte(
		root,
		"PisoResgate",
		Vector3.new(0, -55, 250),
		Vector3.new(900, 2, 1000),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		1
	)
	resgate.CanCollide = false
	resgate.CanTouch = true
	resgate.CanQuery = false

	-- Spawn: plataforma central, virado para o centro da ilha.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnAether"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(lobby + Vector3.new(0, 2, -52)) * CFrame.Angles(0, math.pi, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	-- Spawn invisível: o jogador nasce sem ver placa nem "tapete" neon.
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.Color = Color3.new(1, 1, 1)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = root

	return root
end

return Builder
