--!strict
-- Monta o mundo do Aether Forge com peças nativas: ilhas, vila, pontes e estações.
local Config = require(game.ReplicatedStorage.Shared.GameConfig)
local ModelFactory = require(game.ReplicatedStorage.Shared.ModelFactory)
local Blueprint = require(game.ReplicatedStorage.Shared.world.Blueprint)

-- Ponto do Blueprint por nome: coordenada única, nunca digitada duas vezes.
local function ponto(nome: string): any
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Nome == nome then
			return p
		end
	end
	error("Blueprint sem o ponto " .. nome)
end

-- Posição no mundo a partir do ponto (chão em y = 1).
local function mundo(nome: string, altura: number?): Vector3
	local p = ponto(nome)
	return Vector3.new(p.X, altura or 1, p.Z)
end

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

-- Casa da vila com telhado e detalhes.
local function vila(root: Instance)
	local posicoes = {
		{ nome = "Casa1", parede = Color3.fromRGB(214, 196, 168), telhado = Color3.fromRGB(150, 82, 58) },
		{ nome = "Casa2", parede = Color3.fromRGB(190, 204, 214), telhado = Color3.fromRGB(78, 96, 128) },
		{ nome = "Casa3", parede = Color3.fromRGB(208, 186, 160), telhado = Color3.fromRGB(120, 74, 56) },
	}
	for _, info in ipairs(posicoes) do
		local p = ponto(info.nome)
		local casa = ModelFactory.casa(Vector3.new(p.X, 1, p.Z), math.rad(p.Rot or 0), info.parede, info.telhado)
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

		if i == 2 then
			local ruina1 = ModelFactory.ruina(zona.Centro + Vector3.new(-42, 0, 34), math.rad(20))
			ruina1.Parent = root
			local ruina2 = ModelFactory.ruina(zona.Centro + Vector3.new(44, 0, -30), math.rad(-40))
			ruina2.Parent = root
		end
	end

	-- Cristais: um por ponto do Blueprint, cor e atributos pela zona mais próxima.
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo == "cristal" then
			local i = Blueprint.ZonaDe(p)
			local zona = Config.Zonas[i]
			local cluster = ModelFactory.cristal(zona.Cor:Lerp(Color3.new(1, 1, 1), 0.05), 1)
			cluster.Name = p.Nome
			-- Assenta pela base: o pivô do cluster fica acima do chão.
			ModelFactory.assentar(cluster, Vector3.new(p.X, 1, p.Z), math.rad(p.Rot or 0))
			local cristal = cluster:FindFirstChild("Nucleo") :: Part
			cristal.Name = p.Nome
			cristal:SetAttribute("Vida", Config.CristalVida)
			cristal:SetAttribute("MaxVida", Config.CristalVida)
			cristal:SetAttribute("Zona", i)
			local clique = Instance.new("ClickDetector")
			-- Extrator Etéreo alcança o raio configurado.
			clique.MaxActivationDistance = Config.Extrator.Raio
			clique.Parent = cristal
			prompt(cristal, "Extrair Fragmentos", Config.Extrator.Raio)
			cluster.Parent = cristais
		end
	end

	-- Obeliscos só na Zona 3 (marco cósmico), vindos do Blueprint.
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo == "obelisco" then
			local obelisco = ModelFactory.obelisco(Vector3.new(p.X, 1, p.Z), Config.Zonas[3].Cor, math.rad(p.Rot or 0))
			obelisco.Name = p.Nome
			obelisco.Parent = root
		end
	end

	vila(root)

	-- Pontes ligando as três ilhas.
	local ponte1 = ModelFactory.ponte(Vector3.new(0, 0, 90), 34, 12)
	ponte1.Parent = root
	local ponte2 = ModelFactory.ponte(Vector3.new(0, 0, 270), 34, 12)
	ponte2.Parent = root

	-- Forja: 1 por zona. Z2 rende +10% na venda, Z3 +25%.
	-- Z2/Z3 ficam no centro exato (unico vazio de 14x14 antes do anel de cristais em raio 18).
	local forjas = {
		{ nome = "Forja", mult = 1.0, pos = mundo("Forja") },
		{ nome = "ForjaZ2", mult = 1.1, pos = mundo("ForjaZ2") },
		{ nome = "ForjaZ3", mult = 1.25, pos = mundo("ForjaZ3") },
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
		-- Topo real do modelo + 3,5 studs: a placa nunca entra na chaminé.
		local alturaForja = forja.Size.Y * 0.5 + decor:GetExtentsSize().Y + 3.5
		local bonus = math.floor((info.mult - 1) * 100 + 0.5)
		etiqueta(
			forja,
			"FORJA",
			if bonus > 0 then "Vender (+" .. bonus .. "%)" else "Vender fragmentos",
			Color3.fromRGB(255, 214, 120),
			alturaForja,
			UDim2.new(0, 240, 0, 70),
			90
		)
		prompt(forja, "Vender Fragmentos", 12)
	end

	-- Bancada de gear: mesa com ferramentas.
	local bancada =
		cilindro(estacoes, "BancadaGear", mundo("Bancada"), 2, 13, Color3.fromRGB(126, 122, 116), Enum.Material.Slate)
	-- Decor primeiro: a placa mede o topo real do modelo.
	local bancadaDecor = ModelFactory.bancadaDecor()
	decorar(estacoes, bancadaDecor, bancada.Position + Vector3.new(0, 1, 0), math.rad(ponto("Bancada").Rot or 0))
	local alturaBancada = bancada.Size.Y * 0.5 + bancadaDecor:GetExtentsSize().Y + 3.5
	etiqueta(bancada, "BANCADA DE GEAR", "Evoluir e upgrades", Color3.fromRGB(150, 230, 255), alturaBancada)
	prompt(bancada, "Abrir Bancada", 12)

	-- Pedestais de ovos: um por zona (Pedra Z1, Cristalino Z2, Cosmico Z3).
	local posicoesOvos = {
		mundo("OvoPedra"),
		mundo("OvoCristalino"),
		mundo("OvoCosmico"),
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
		-- Altura do ovo inteiro + 3,2: a placa fica acima da casca, centrada no pedestal.
		local alturaOvo = modeloOvo:GetExtentsSize().Y + 3.2
		etiqueta(
			pedestal,
			ovo.Nome,
			ovo.Preco .. " ouro | " .. table.concat(chances, " "),
			Color3.new(1, 1, 1),
			alturaOvo
		)
		prompt(pedestal, "Comprar Ovo", 12)
		luz(pedestal, ovo.Cor, 16, 1.0)
	end

	-- Máquina de fusão.
	local fusao = parte(
		estacoes,
		"MaquinaFusao",
		mundo("Fusao"),
		Vector3.new(12, 2, 12),
		Color3.fromRGB(96, 92, 112),
		Enum.Material.Slate
	)
	local fusaoDecor = ModelFactory.fusaoDecor()
	decorar(estacoes, fusaoDecor, fusao.Position + Vector3.new(0, 1, 0), math.rad(ponto("Fusao").Rot or 0))
	local alturaFusao = fusao.Size.Y * 0.5 + fusaoDecor:GetExtentsSize().Y + 3.0
	etiqueta(fusao, "MÁQUINA DE FUSÃO", "3 pets iguais = evolução", Color3.fromRGB(255, 235, 150), alturaFusao)
	prompt(fusao, "Abrir Fusão", 12)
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
		mundo("AltarRebirth"),
		Vector3.new(16, 2, 16),
		Color3.fromRGB(96, 90, 116),
		Enum.Material.Marble
	)
	local altarDecor = ModelFactory.altarDecor()
	decorar(estacoes, altarDecor, altar.Position + Vector3.new(0, 1, 0), math.rad(ponto("AltarRebirth").Rot or 0))
	local alturaAltar = altar.Size.Y * 0.5 + altarDecor:GetExtentsSize().Y + 3.0
	etiqueta(altar, "ALTAR DE REBIRTH", "Nível 8 + 25.000 ouro", Color3.fromRGB(205, 155, 255), alturaAltar)
	prompt(altar, "Rebirth", 12)

	-- Sala VIP: piso de mármore, colunas, portal, tapete, trono, cristal e baú.
	local vip = mundo("SalaVIP", 1)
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
		local eixo = Vector3.new(vip.X + sinalX * 15.5, 0, vip.Z + sinalZ * 15.5)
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

	-- Cristal do Rei: joia prismática sobre pedestal, encostada na parede norte.
	local modeloRei = ModelFactory.cristalRei()
	ModelFactory.assentar(modeloRei, vip + Vector3.new(0, 1, 9))
	modeloRei.Parent = cristais
	local nucleoRei = modeloRei:FindFirstChild("NucleoRei") :: Part
	nucleoRei.Name = "CristalReal"
	-- O GameServer procura o cristal pelo nome do modelo e do núcleo.
	modeloRei.Name = "CristalReal"
	nucleoRei:SetAttribute("Vida", Config.CristalVida)
	nucleoRei:SetAttribute("MaxVida", Config.CristalVida)
	nucleoRei:SetAttribute("Zona", 1)
	local cliqueReal = Instance.new("ClickDetector")
	cliqueReal.MaxActivationDistance = Config.Extrator.Raio
	cliqueReal.Parent = nucleoRei
	prompt(nucleoRei, "Extrair Cristal Real", Config.Extrator.Raio)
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

	-- Vitrines dos passes: 4 totens em pavilhão em volta da praça do Blueprint.
	local praca = mundo("PracaGamePasses")
	for i = 1, 4 do
		local corV = if i == 1
			then Color3.fromRGB(140, 120, 100)
			elseif i == 2 then Color3.fromRGB(80, 230, 255)
			elseif i == 3 then Color3.fromRGB(255, 215, 80)
			else Color3.fromRGB(160, 255, 160)
		local desvio = Vector3.new(-7 + ((i - 1) % 2) * 14, 0, -7 + math.floor((i - 1) / 2) * 14)
		local totem = parte(
			estacoes,
			"Vitrine_" .. i,
			praca + desvio,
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

	-- Nada de árvore/pedra/lanterna em cima de estação, casa ou praça.
	local zonasProtegidas: { { X: number, Z: number, Raio: number } } = {}
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo ~= "cristal" and p.Tipo ~= "ponte" then
			local raio = if p.Tipo == "vip" then 26 elseif p.Tipo == "casa" then 16 else 20
			table.insert(zonasProtegidas, { X = p.X, Z = p.Z, Raio = raio })
		end
	end
	local function areaProtegida(pos: Vector3): boolean
		local plano = Vector3.new(pos.X, 0, pos.Z)
		for _, z in ipairs(zonasProtegidas) do
			-- Distância no plano XZ: a altura do objeto não conta.
			if (plano - Vector3.new(z.X, 0, z.Z)).Magnitude < z.Raio then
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
			if not naPonte(pos) and not areaProtegida(pos) then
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
			if not naPonte(pos) and not areaProtegida(pos) then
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
			if not naPonte(pos) and not areaProtegida(pos) then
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
	-- Cúpula: três lajes escalonadas + pináculo dourado.
	for i, info in ipairs({
		{ tam = Vector3.new(36, 1, 36), y = 12.4, cor = Color3.fromRGB(214, 196, 150) },
		{ tam = Vector3.new(27, 1, 27), y = 13.6, cor = Color3.fromRGB(230, 206, 140) },
		{ tam = Vector3.new(18, 1, 18), y = 14.8, cor = Color3.fromRGB(244, 220, 150) },
	}) do
		muro("VIP_Cupula" .. i, Vector3.new(vip.X, yP + info.y, vip.Z), info.tam, info.cor, Enum.Material.Marble)
	end
	local pinaculo = parte(
		estacoes,
		"VIP_Pinaculo",
		Vector3.new(vip.X, yP + 16.2, vip.Z),
		Vector3.new(2.4, 2.4, 2.4),
		Color3.fromRGB(255, 215, 100),
		Enum.Material.Neon,
		0.1
	)
	pinaculo.Shape = Enum.PartType.Ball
	luz(pinaculo, Color3.fromRGB(255, 220, 120), 22, 1.4)

	-- Pilastras internas: ritmo de arcada sem ocupar o piso central.
	for i = 1, 4 do
		local sinalX = if i % 2 == 1 then -1 else 1
		local sinalZ = if i <= 2 then -1 else 1
		for _, desvio in ipairs({ -6.5, 6.5 }) do
			parte(
				estacoes,
				"PilastraVIP_" .. i .. "_" .. tostring(desvio),
				Vector3.new(vip.X + sinalX * 15.2, yP + 6, vip.Z + sinalZ * 6.5 + desvio),
				Vector3.new(1, 12, 1.2),
				Color3.fromRGB(230, 206, 140),
				Enum.Material.Marble
			)
		end
	end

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

	-- Praça de pedra no centro da Z1: piso pisável do spawn, sem tapete neon.
	local pracaZ1 = cilindro(
		root,
		"PracaCentral",
		mundo("PracaCentral", 0.5),
		1,
		30,
		Color3.fromRGB(150, 146, 140),
		Enum.Material.Cobblestone
	)
	pracaZ1.CanCollide = true
	-- Aro dourado raso: assina o centro sem virar pista.
	local aro = cilindro(
		root,
		"AroPraca",
		mundo("PracaCentral", 1.02),
		0.1,
		31.5,
		Color3.fromRGB(214, 186, 120),
		Enum.Material.Metal
	)
	aro.CanCollide = false
	aro.CanTouch = false
	aro.CanQuery = false

	-- Spawn: praça central, virado para a forja.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnAether"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(mundo("PracaCentral", 2)) * CFrame.Angles(0, math.pi, 0)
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
