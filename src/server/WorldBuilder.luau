--!strict
-- Monta o mundo do Aether Forge com peças nativas: ilhas, vila, pontes e estações.
local RunService = game:GetService("RunService")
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

-- Cache do build: posições aceitas e jazidas por zona alimentam o respawn (3B1).
local posicoesCristais: { Vector3 } = {}
local posicoesIniciais: { [number]: { Vector3 } } = { [1] = {}, [2] = {}, [3] = {} }
local jazidasPorZona: { [number]: { any } } = { [1] = {}, [2] = {}, [3] = {} }

-- Anel 6..16 studs: a raiz do raio mantém a área uniforme (sem aglomerar no centro).
local function raioAnel(rng: Random): number
	local u = rng:NextNumber()
	return math.sqrt(36 + u * (256 - 36))
end

-- Estrutura = todo ponto do Blueprint fora de jazida/cristal/meteoro (keep-out 18,5).
local function estruturaProxima(pos: Vector3): boolean
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo ~= "jazida" and p.Tipo ~= "cristal" and p.Tipo ~= "meteoro" then
			local dx = pos.X - p.X
			local dz = pos.Z - p.Z
			if math.sqrt(dx * dx + dz * dz) < 18.5 then
				return true
			end
		end
	end
	return false
end

-- Dois clusters a menos de 9,5 studs se sobrepõem: o candidato é recusado.
local function longeDeCristais(pos: Vector3, lista: { Vector3 }): boolean
	for _, c in ipairs(lista) do
		local dx = pos.X - c.X
		local dz = pos.Z - c.Z
		if math.sqrt(dx * dx + dz * dz) < 9.5 then
			return false
		end
	end
	return true
end

-- Chão sob o ponto: raio vertical de 60 studs, sem cristais nem jazidas no filtro.
local function chaoEm(x: number, z: number, pastaCristais: Instance?, pastaJazidas: Instance?): number?
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Exclude
	filtro.IgnoreWater = true
	local ignorar: { Instance } = {}
	if pastaCristais then
		table.insert(ignorar, pastaCristais)
	end
	if pastaJazidas then
		table.insert(ignorar, pastaJazidas)
	end
	filtro.FilterDescendantsInstances = ignorar
	local hit = workspace:Raycast(Vector3.new(x, 40, z), Vector3.new(0, -60, 0), filtro)
	if hit and hit.Instance:IsA("BasePart") and hit.Position.Y >= -1 and hit.Position.Y <= 8 then
		return hit.Position.Y
	end
	return nil
end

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
	maxDistancia: number?,
	fonte: number?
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
	-- Fonte fixa opcional: o rótulo de zona cresce sem depender do TextScaled.
	if fonte then
		tituloLabel.TextScaled = false
		tituloLabel.TextSize = fonte
		subLabel.TextScaled = false
		subLabel.TextSize = math.max(14, fonte * 0.6)
	end
	bg.Parent = pai
	return bg
end

-- Placa do Rebirth das zonas Z2/Z3: reusa `etiqueta`, mas sobe Titulo/Subtitulo
-- para o topo do GUI, pois o HUD os procura por nome sem busca recursiva.
local function placaRebirth(pai: BasePart, altura: number): BillboardGui
	local placa = etiqueta(
		pai,
		"ALTAR DE REBIRTH",
		"Nível 10 / 15 · 10.000 ouro",
		Color3.fromRGB(205, 155, 255),
		altura,
		UDim2.new(0, 340, 0, 96),
		140
	)
	placa.Name = "PlacaRebirth"
	for _, nome in ipairs({ "Titulo", "Subtitulo" }) do
		local rotulo = placa:FindFirstChild(nome, true)
		if rotulo then
			rotulo.Parent = placa
		end
	end
	return placa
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
	material: Enum.Material,
	transparencia: number?
): Part
	local p = parte(pai, nome, pos, Vector3.new(altura, diametro, diametro), cor, material, transparencia)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	return p
end

-- Distância mínima de qualquer ilha: horizonte e nuvens nunca caem no chão jogável.
local function longeDasIlhas(pos: Vector3, raioMinimo: number?): boolean
	local minimo = raioMinimo or 100
	for _, zona in ipairs(Config.Zonas) do
		local dx = pos.X - zona.Centro.X
		local dz = pos.Z - zona.Centro.Z
		if math.sqrt(dx * dx + dz * dz) < minimo then
			return false
		end
	end
	return true
end

-- Cor da zona mais próxima do ponto: tinge as silhuetas do horizonte.
local function corZonaMaisProxima(pos: Vector3): Color3
	local cor = Config.Zonas[1].Cor
	local menor = math.huge
	for _, zona in ipairs(Config.Zonas) do
		local dx = pos.X - zona.Centro.X
		local dz = pos.Z - zona.Centro.Z
		local d = dx * dx + dz * dz
		if d < menor then
			menor = d
			cor = zona.Cor
		end
	end
	return cor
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

	-- Camadas alta e baixa: tufos achatados entre 340 e 900 studs do centro.
	-- Nada nasce a menos de 100 studs de uma ilha (longeDasIlhas).
	local camadas = {
		{ y = -60, raio = 340, passo = 26, giro = 0.6 },
		{ y = -220, raio = 420, passo = 24, giro = 1.3 },
	}
	for c, camada in ipairs(camadas) do
		for i = 1, camada.passo do
			local angulo = (i - 1) * (math.pi * 2 / camada.passo) + camada.giro
			local raio = camada.raio + (i % 7) * 80
			local pos = Vector3.new(math.cos(angulo) * raio, camada.y, math.sin(angulo) * raio)
			if longeDasIlhas(pos) then
				local nuvem = parte(
					pasta,
					"NuvemC" .. c .. "_" .. i,
					pos,
					Vector3.new(420 + (i % 5) * 90, 12 + (i % 3) * 4, 380 + (i % 4) * 80),
					Color3.fromRGB(226, 236, 250),
					Enum.Material.SmoothPlastic,
					0.55
				)
				nuvem.Shape = Enum.PartType.Ball
				nuvem.CanCollide = false
				nuvem.CanQuery = false
				nuvem.CanTouch = false
				nuvem.CastShadow = false
			end
		end
	end

	-- Anel de nuvens baixas no horizonte: fecha a borda do mundo a 1000+ studs.
	for i = 1, 20 do
		local angulo = (i - 1) * (math.pi * 2 / 20) + 0.35
		local raio = 1000 + (i % 5) * 120
		local nuvem = parte(
			pasta,
			"NuvemHorizonte" .. i,
			Vector3.new(math.cos(angulo) * raio, -30 + (i % 4) * 12, math.sin(angulo) * raio),
			Vector3.new(520 + (i % 4) * 110, 16 + (i % 3) * 6, 460 + (i % 5) * 90),
			Color3.fromRGB(232, 240, 252),
			Enum.Material.SmoothPlastic,
			0.55
		)
		nuvem.Shape = Enum.PartType.Ball
		nuvem.CanCollide = false
		nuvem.CanQuery = false
		nuvem.CanTouch = false
		nuvem.CastShadow = false
	end
end

-- Casas do Blueprint: tema arquitetônico escolhido pela zona do ponto.
local function casasTematicas(root: Instance)
	local temas = { "rustico", "arcano", "cosmico" }
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo == "casa" then
			local tema = temas[Blueprint.ZonaDe(p)] or "rustico"
			-- casaTematica assenta a base em y = 0 a partir do y = 1 do chão.
			local casa = ModelFactory.casaTematica(Vector3.new(p.X, 1, p.Z), math.rad(p.Rot or 0), tema)
			casa.Name = p.Nome
			casa.Parent = root
		end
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

	-- Horizonte: silhuetas monumentais e colunas de luz, sempre fora do raio das ilhas.
	local horizonte = Instance.new("Folder")
	horizonte.Name = "Horizonte"
	horizonte.Parent = root
	local ceuEscuro = Color3.fromRGB(40, 44, 64)
	for i = 1, 14 do
		local angulo = (i - 1) * (math.pi * 2 / 14)
		local raio = 900 + (i % 4) * 160
		local pos = Vector3.new(math.cos(angulo) * raio, 0, math.sin(angulo) * raio)
		local montanha =
			ModelFactory.montanhaDistante(pos, 2.2 + (i % 5) * 0.55, corZonaMaisProxima(pos):Lerp(ceuEscuro, 0.55))
		montanha.Name = "Montanha_" .. i
		montanha.Parent = horizonte
	end
	local corLuzEterea = Color3.fromRGB(180, 220, 255)
	for i = 1, 6 do
		local angulo = (i - 1) * (math.pi * 2 / 6) + math.rad(25)
		local pos = Vector3.new(math.cos(angulo) * 1300, -40 - (i % 3) * 18, math.sin(angulo) * 1300)
		local coluna = ModelFactory.colunaLuz(pos, corLuzEterea)
		coluna.Name = "ColunaLuz_" .. i
		coluna.Parent = horizonte
	end

	-- Poeira etérea: emissor precisa de BasePart, então usa um plano invisível.
	local suportePoeira = parte(
		root,
		"PoeiraEtérea",
		Vector3.new(0, 60, 0),
		Vector3.new(2000, 1, 2000),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		1
	)
	suportePoeira.CanCollide = false
	suportePoeira.CanTouch = false
	suportePoeira.CanQuery = false
	local poeira = ModelFactory.poeiraEterea()
	poeira.Parent = suportePoeira

	local cristais = Instance.new("Folder")
	cristais.Name = "Cristais"
	cristais.Parent = root
	local estacoes = Instance.new("Folder")
	estacoes.Name = "Estacoes"
	estacoes.Parent = root

	-- Ilhas: piso poligonal (silhueta), raiz rochosa, obeliscos e cristais.
	for i, zona in ipairs(Config.Zonas) do
		local materialChao = if i == 1
			then Enum.Material.Grass
			elseif i == 2 then Enum.Material.Cobblestone
			else Enum.Material.Slate
		local corChao = if i == 1
			then Color3.fromRGB(96, 148, 98)
			elseif i == 2 then Color3.fromRGB(84, 132, 120)
			else Color3.fromRGB(92, 84, 116)
		-- Piso poligonal do Blueprint: 24 lados (Z1), hexagono (Z2), octogono (Z3).
		-- Topo em y = 1 e 6 de espessura, como o bloco quadrado anterior.
		local ilha = Blueprint.Ilhas[i]
		local chao, chaoCentro = ModelFactory.pisoPoligonal(
			"Chao_Z" .. i,
			zona.Centro,
			ilha.Raio,
			ilha.Lados,
			ilha.AnguloInicial,
			corChao,
			materialChao,
			6,
			1
		)
		-- A placa de zona fica presa na peca central do piso.
		chaoCentro.Name = "ChaoCentro_Z" .. i
		chao.Parent = root
		chao:SetAttribute("Zona", i)
		for _, peca in ipairs(chao:GetDescendants()) do
			if peca:IsA("BasePart") then
				peca:SetAttribute("Zona", i)
			end
		end
		etiqueta(
			chaoCentro,
			"ZONA " .. i .. " — " .. zona.Nome,
			"Nível " .. zona.Nivel .. " | x" .. zona.Multiplicador .. " ouro",
			Color3.fromRGB(235, 242, 255),
			30,
			UDim2.new(0, 460, 0, 104), -- 460x104: leitura da ilha, não domina a tela
			90, -- 90 studs: só perto; de longe polui e sobrepõe a placa do portal
			24
		)

		-- Raiz rochosa acompanha o raio da ilha: beiral do modelo cobre a grama.
		-- Hexagono/octogono recuam 4% para nao furar as arestas do piso.
		local chaoRaio = ilha.Raio * (if i == 1 then 1 else 0.96)
		local raiz = ModelFactory.raizRochosa(zona.Centro, chaoRaio)
		raiz.Name = "Raiz_Z" .. i
		raiz.Parent = root

		if i == 2 then
			local ruina1 = ModelFactory.ruina(zona.Centro + Vector3.new(-42, 0, 34), math.rad(20))
			ruina1.Parent = root
			local ruina2 = ModelFactory.ruina(zona.Centro + Vector3.new(44, 0, -30), math.rad(-40))
			ruina2.Parent = root
		end
	end

	-- Cristais: sorteados nas jazidas logo abaixo (Fase 3B1), não mais por ponto fixo.

	-- Obeliscos só na Zona 3 (marco cósmico), vindos do Blueprint.
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo == "obelisco" then
			local obelisco = ModelFactory.obelisco(Vector3.new(p.X, 1, p.Z), Config.Zonas[3].Cor, math.rad(p.Rot or 0))
			obelisco.Name = p.Nome
			obelisco.Parent = root
		end
	end

	casasTematicas(root)

	-- Satélites: ilhas menores no céu, fora do raio jogável (só leitura).
	local satelites = Instance.new("Folder")
	satelites.Name = "Satelites"
	satelites.Parent = root
	for i, sat in ipairs(Blueprint.Satelites) do
		-- `Altura` é o topo da grama: o modelo já nasce nessa coordenada.
		local ilha = ModelFactory.ilhaSatelite(Vector3.new(sat.X, sat.Altura, sat.Z), sat.Raio)
		ilha.Name = "Satelite" .. i
		ilha.Parent = satelites
	end

	-- Marcas de meteoro: disco neon raso + aro fino na borda, sem colisão.
	local marcas = Instance.new("Folder")
	marcas.Name = "MarcasMeteoro"
	marcas.Parent = root
	for i, met in ipairs(Blueprint.Meteoros) do
		local disco = cilindro(
			marcas,
			"MeteoroMarca" .. i,
			Vector3.new(met.X, 1.06, met.Z),
			0.2,
			met.Raio * 2,
			Color3.fromRGB(255, 110, 90),
			Enum.Material.Neon,
			0.72
		)
		disco.CanCollide = false
		disco.CanTouch = false
		disco.CanQuery = false
		disco.CastShadow = false
		-- Cilindro cheio não tem furo: a borda é um anel de blocos tangentes.
		-- y = 1,16 (topo do disco) evita z-fight nas faces coplanares.
		local lados = 24
		local comprimento = 2 * math.pi * met.Raio / lados + 0.25
		for s = 1, lados do
			local angulo = (s - 1) * (math.pi * 2 / lados)
			local pos = Vector3.new(met.X + math.cos(angulo) * met.Raio, 1.16, met.Z + math.sin(angulo) * met.Raio)
			local aro = parte(
				marcas,
				"MeteoroAro" .. i .. "_" .. s,
				pos,
				Vector3.new(comprimento, 0.1, 0.8),
				Color3.fromRGB(255, 150, 120),
				Enum.Material.Neon,
				0.45
			)
			-- X local na tangente do círculo: o bloco acompanha a curva.
			aro.CFrame = CFrame.new(pos) * CFrame.Angles(0, -angulo - math.rad(90), 0)
			aro.CanCollide = false
			aro.CanTouch = false
			aro.CanQuery = false
			aro.CastShadow = false
		end
	end

	-- Jazidas: pedras angulares + cristais verdes, uma por ponto do Blueprint.
	local jazidas = Instance.new("Folder")
	jazidas.Name = "Jazidas"
	jazidas.Parent = root
	-- Rebuild limpa os caches do sorteio (idempotência do build).
	table.clear(posicoesCristais)
	for i = 1, 3 do
		table.clear(posicoesIniciais[i])
		table.clear(jazidasPorZona[i])
	end
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo == "jazida" then
			local deposito = ModelFactory.jazida(Config.Zonas[Blueprint.ZonaDe(p)].Cor)
			deposito.Name = p.Nome
			-- Base das pedras em y = 1 (topo do chão), girada pelo Rot do ponto.
			ModelFactory.assentar(deposito, Vector3.new(p.X, 1, p.Z), math.rad(p.Rot or 0))
			deposito.Parent = jazidas
			-- Guarda o centro para o sorteio dos cristais e o respawn.
			table.insert(jazidasPorZona[Blueprint.ZonaDe(p)], p)
		end
	end

	-- Cristais aleatórios (3B1): Config.Zonas[i].Cristais divididos nas 3 jazidas.
	-- Anel 6..16 dentro do disco da jazida (raio 20), longe de estrutura e vizinho.
	local rng = Random.new()
	for i = 1, 3 do
		local zona = Config.Zonas[i]
		local jazidasDaZona = jazidasPorZona[i]
		local quantidade = zona.Cristais
		-- 12 vira 4/4/4 e 10 vira 4/3/3: as primeiras jazidas absorvem o resto.
		local porJazida = math.floor(quantidade / 3)
		local resto = quantidade - porJazida * 3
		local n = 0
		for j, jazida in ipairs(jazidasDaZona) do
			local alvo = porJazida + (if j <= resto then 1 else 0)
			for _ = 1, alvo do
				n += 1
				local pos: Vector3? = nil
				for _ = 1, 40 do
					local angulo = rng:NextNumber() * math.pi * 2
					local r = raioAnel(rng)
					local x = jazida.X + math.cos(angulo) * r
					local z = jazida.Z + math.sin(angulo) * r
					local plano = Vector3.new(x, 0, z)
					if not estruturaProxima(plano) and longeDeCristais(plano, posicoesCristais) then
						local y = chaoEm(x, z, cristais, jazidas)
						if y then
							pos = Vector3.new(x, y, z)
							break
						end
					end
				end
				-- Fallback: anel 9 sem keep-out; a ilha garante chão sob a jazida.
				if not pos then
					local angulo = rng:NextNumber() * math.pi * 2
					local x = jazida.X + math.cos(angulo) * 9
					local z = jazida.Z + math.sin(angulo) * 9
					pos = Vector3.new(x, chaoEm(x, z, cristais, jazidas) or 1, z)
				end
				local destino = pos :: Vector3
				local nome = "Cristal_Z" .. i .. "_" .. n
				local cluster = ModelFactory.cristal(zona.Cor:Lerp(Color3.new(1, 1, 1), 0.05), 1)
				cluster.Name = nome
				ModelFactory.assentar(cluster, destino, rng:NextNumber() * math.pi * 2)
				local nucleo = cluster:FindFirstChild("Nucleo") :: Part
				nucleo.Name = nome
				nucleo:SetAttribute("Vida", Config.CristalVida)
				nucleo:SetAttribute("MaxVida", Config.CristalVida)
				nucleo:SetAttribute("Zona", i)
				local clique = Instance.new("ClickDetector")
				-- Extrator Etéreo alcança o raio configurado.
				clique.MaxActivationDistance = Config.Extrator.Raio
				clique.Parent = nucleo
				prompt(nucleo, "Extrair Fragmentos", Config.Extrator.Raio)
				cluster.Parent = cristais
				table.insert(posicoesCristais, destino)
				table.insert(posicoesIniciais[i], destino)
			end
		end
	end

	-- Pontes do Blueprint: uma por ponto `ponte`, com largura e comprimento reais.
	-- zPontes alimenta depois as divisas de zona (gate no meio da ponte).
	local zPontes: { number } = {}
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo == "ponte" then
			local ponte =
				ModelFactory.ponte(Vector3.new(p.X, 0, p.Z), Blueprint.PonteComprimento, Blueprint.PonteLargura)
			ponte.Name = p.Nome
			ponte.Parent = root
			table.insert(zPontes, p.Z)
		end
	end

	-- Lajes das pontes: laje N em Z-26 e S em Z+26, topo em 1,01 (centro -1,99).
	-- 1,01 evita z-fight com o piso da ilha e cobre as fendas das bocas hex/oct.
	for i, z in ipairs(Blueprint.PontesZ) do
		for _, lado in ipairs({ { sufixo = "N", dz = -26 }, { sufixo = "S", dz = 26 } }) do
			local laje = parte(
				root,
				"AprochePonte" .. i .. lado.sufixo,
				Vector3.new(0, -1.99, z + lado.dz),
				Vector3.new(14, 6, 17),
				Color3.fromRGB(120, 118, 112),
				Enum.Material.Cobblestone
			)
			laje.CanCollide = true
			laje.CanQuery = true
			laje.Anchored = true
		end
	end

	-- Deck cívico: faixa de pedra sob as 5 estações, derivada do arco do Blueprint.
	-- 10 segmentos tangentes por zona; topo em y = 1,05 (centro 0,8), sem vão.
	for i = 1, #Config.Zonas do
		local arco = Blueprint.ArcCivico[i]
		if arco then
			local corDeck = Config.Zonas[i].Cor:Lerp(Color3.new(1, 1, 1), 0.55)
			local segmentos = 10
			local passoGraus = (arco.AnguloFinal - arco.AnguloInicial) / segmentos
			-- Corda do passo angular + 0,2: os cantos encostam sem buraco.
			local corda = 2 * arco.Raio * math.sin(math.rad(passoGraus) * 0.5) + 0.2
			for n = 1, segmentos do
				local graus = arco.AnguloInicial + (n - 0.5) * passoGraus
				local rad = math.rad(graus)
				local pos = Config.Zonas[i].Centro
					+ Vector3.new(math.cos(rad) * arco.Raio, 0.8, math.sin(rad) * arco.Raio)
				local prancha = parte(
					estacoes,
					"DeckCivicoZ" .. i .. "_" .. n,
					pos,
					Vector3.new(corda, 0.5, 18),
					corDeck,
					Enum.Material.Marble
				)
				-- Gira o retângulo: X = corda (tangente), Z = 18 (radial).
				prancha.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(90 - graus), 0)
				prancha.CanCollide = true
				prancha.CanQuery = true
			end
		end
	end

	-- Forja: 1 por zona. Z2 rende +10% na venda, Z3 +25%.
	-- Z2/Z3 ficam no centro exato (unico vazio de 14x14 antes do anel de cristais em raio 18).
	local forjas = {
		{ nome = "Forja", mult = 1.0, pos = mundo("Forja") },
		{ nome = "ForjaZ2", mult = 1.1, pos = mundo("ForjaZ2") },
		{ nome = "ForjaZ3", mult = 1.25, pos = mundo("ForjaZ3") },
	}
	for _, info in ipairs(forjas) do
		local p = ponto(info.nome)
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
		-- Bigorna no +Z local = frente de uso: yaw do Blueprint (Rot = Angulo + 180).
		decorar(estacoes, decor, forja.Position + Vector3.new(0, 1, 0), math.rad(p.Rot or 0))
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
		prompt(forja, "Vender Fragmentos", 13)
	end

	-- Estações repetidas nas 3 zonas: nome no mapa + ponto do Blueprint.
	local zonasEstacoes = {
		{ sufixo = "", bancada = "Bancada", fusao = "Fusao", altar = "AltarRebirth" },
		{ sufixo = "Z2", bancada = "BancadaZ2", fusao = "FusaoZ2", altar = "AltarZ2" },
		{ sufixo = "Z3", bancada = "BancadaZ3", fusao = "FusaoZ3", altar = "AltarZ3" },
	}

	-- Bancada de gear: mesa de 2 studs com o fundo no chão (centro y = 2).
	for _, info in ipairs(zonasEstacoes) do
		local p = ponto(info.bancada)
		local bancada = cilindro(
			estacoes,
			"BancadaGear" .. info.sufixo,
			Vector3.new(p.X, 2, p.Z),
			2,
			13,
			Color3.fromRGB(126, 122, 116),
			Enum.Material.Slate
		)
		-- Decor primeiro: a placa mede o topo real do modelo.
		local bancadaDecor = ModelFactory.bancadaDecor()
		decorar(estacoes, bancadaDecor, bancada.Position + Vector3.new(0, 1, 0), math.rad(p.Rot or 0))
		local alturaBancada = bancada.Size.Y * 0.5 + bancadaDecor:GetExtentsSize().Y + 3.5
		etiqueta(bancada, "BANCADA DE GEAR", "Evoluir e upgrades", Color3.fromRGB(150, 230, 255), alturaBancada)
		prompt(bancada, "Abrir Bancada", 13)
	end

	-- Pedestais de ovos: um por zona (Pedra Z1, Cristalino Z2, Cosmico Z3).
	local posicoesOvos = {
		mundo("OvoPedra"),
		mundo("OvoCristalino"),
		mundo("OvoCosmico"),
	}
	local chaves = { "Pedra", "Cristalino", "Cosmico" }
	for i, chave in ipairs(chaves) do
		local ovo = Config.Ovos[chave]
		local p = ponto("Ovo" .. chave)
		local modeloOvo = ModelFactory.ovo(ovo.Cor, chave)
		-- Casca do ovo ficava enterrada: assenta pela base do box, não pelo pedestal.
		-- Yaw explícito pelo Rot do Blueprint: o modelo é simétrico, mas a regra é única.
		ModelFactory.assentar(modeloOvo, posicoesOvos[i], math.rad(p.Rot or 0))
		modeloOvo.Parent = estacoes
		local pedestal = modeloOvo:FindFirstChild("Pedestal") :: Part
		local chances = {}
		for _, pet in ipairs(ovo.Pets) do
			table.insert(chances, pet.Raridade .. " " .. math.floor(pet.Chance * 100) .. "%")
		end
		-- Placa ancorada no próprio modelo do ovo: altura e largura reais da casca.
		local alturaOvo = modeloOvo:GetExtentsSize().Y + 2.8
		etiqueta(
			modeloOvo.PrimaryPart or pedestal,
			ovo.Nome,
			ovo.Preco .. " ouro | " .. table.concat(chances, " "),
			Color3.new(1, 1, 1),
			alturaOvo,
			UDim2.new(0, 300, 0, 84),
			60
		)
		prompt(pedestal, "Comprar Ovo", 13)
		luz(pedestal, ovo.Cor, 16, 1.0)
	end

	-- Máquina de fusão: caixa 12 x 2 x 12 com o fundo no chão (centro y = 2).
	for _, info in ipairs(zonasEstacoes) do
		local p = ponto(info.fusao)
		local fusao = parte(
			estacoes,
			"MaquinaFusao" .. info.sufixo,
			Vector3.new(p.X, 2, p.Z),
			Vector3.new(12, 2, 12),
			Color3.fromRGB(96, 92, 112),
			Enum.Material.Slate
		)
		local fusaoDecor = ModelFactory.fusaoDecor()
		decorar(estacoes, fusaoDecor, fusao.Position + Vector3.new(0, 1, 0), math.rad(p.Rot or 0))
		local alturaFusao = fusao.Size.Y * 0.5 + fusaoDecor:GetExtentsSize().Y + 3.0
		etiqueta(fusao, "MÁQUINA DE FUSÃO", "3 pets iguais = evolução", Color3.fromRGB(255, 235, 150), alturaFusao)
		prompt(fusao, "Abrir Fusão", 13)
		-- O núcleo vira filho direto de `estacoes`: o GameServer gira por nome.
		local nucleoFusao = fusaoDecor:FindFirstChild("NucleoFusao")
		if nucleoFusao and nucleoFusao:IsA("BasePart") then
			nucleoFusao.Name = "NucleoFusao" .. info.sufixo
			nucleoFusao.Parent = estacoes
		end
	end

	-- Altar de rebirth: Z1 recebe o santuário monumental; Z2/Z3 mantêm o altar compacto.
	-- Modelos com atributo GirarRebirth entram na lista do Heartbeat único.
	local rotacoesRebirth: { { Modelo: Model, BaseCFrame: CFrame, Velocidade: number, Angulo: number } } = {}
	for _, info in ipairs(zonasEstacoes) do
		local p = ponto(info.altar)
		local nomeAltar = if info.sufixo == "" then "AltarRebirth" else "Altar" .. info.sufixo
		-- Z1 é a peça central do monumento: base mais larga que os 28 do primeiro degrau.
		local largura = if info.sufixo == "" then 30 else 16
		local altar = parte(
			estacoes,
			nomeAltar,
			Vector3.new(p.X, 2, p.Z),
			Vector3.new(largura, 2, largura),
			Color3.fromRGB(96, 90, 116),
			Enum.Material.Marble
		)
		if info.sufixo == "" then
			-- Topo do altar em y = 3: o santuário nasce apoiado ali (base local y = 0).
			local santuario = ModelFactory.santuarioRebirth()
			santuario.Name = "SantuarioRebirth"
			ModelFactory.assentar(santuario, Vector3.new(p.X, 3, p.Z), math.rad(p.Rot or 0))
			santuario.Parent = estacoes
			-- Coleta anéis e obelisco: o pivô já vem pronto do ModelFactory.
			for _, peca in ipairs(santuario:GetDescendants()) do
				if peca:IsA("Model") then
					local velocidade = peca:GetAttribute("GirarRebirth")
					if type(velocidade) == "number" then
						table.insert(rotacoesRebirth, {
							Modelo = peca,
							BaseCFrame = peca:GetPivot(),
							Velocidade = velocidade,
							Angulo = 0,
						})
					end
				end
			end
		else
			local altarDecor = ModelFactory.altarDecor()
			decorar(estacoes, altarDecor, altar.Position + Vector3.new(0, 1, 0), math.rad(p.Rot or 0))
			-- Placa com valores-base: o HUD reescreve requisitos por jogador.
			placaRebirth(altar, 14)
		end
		prompt(altar, "Rebirth", 13)
	end

	-- Sala VIP: piso octogonal de mármore + colo de ligação + santuário.
	local vipPonto = ponto("SalaVIP")
	local vip = mundo("SalaVIP")
	local anexo = Blueprint.AnexoVIP
	local chaoVIP = ModelFactory.pisoPoligonal(
		"ChaoVIP",
		Vector3.new(vip.X, 0, vip.Z),
		anexo.Raio,
		anexo.Lados,
		anexo.AnguloInicial,
		Color3.fromRGB(232, 228, 220),
		Enum.Material.Marble,
		6,
		1
	)
	chaoVIP.Parent = estacoes
	chaoVIP:SetAttribute("Zona", 1)
	for _, peca in ipairs(chaoVIP:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca:SetAttribute("Zona", 1)
		end
	end
	-- Colo 12 x 24: topo em y = 1,02 liga a aresta da Z1 à face norte do anexo.
	local colo = parte(
		estacoes,
		"ColoVIP",
		Vector3.new(anexo.Colo.Centro.X, -1.98, anexo.Colo.Centro.Z),
		Vector3.new(anexo.Colo.Largura, 6, anexo.Colo.Comprimento),
		Color3.fromRGB(232, 228, 220),
		Enum.Material.Marble
	)
	colo:SetAttribute("Zona", 1)
	-- Terraço octogonal (raio 24) cabe dentro do anexo e sob o santuário Ø34.
	local terraco = ModelFactory.pisoPoligonal(
		"TerraçoVIP",
		Vector3.new(vip.X, 0, vip.Z),
		24,
		8,
		anexo.AnguloInicial,
		Color3.fromRGB(232, 228, 220),
		Enum.Material.Marble,
		1,
		2
	)
	terraco.Parent = estacoes
	terraco:SetAttribute("Zona", 1)
	local santuario = ModelFactory.santuarioVIP()
	-- A base do santuário é y = 0: assenta no topo do terraço (y = 2).
	-- Rot 180 do ponto SalaVIP: entrada virada para a ilha (norte).
	ModelFactory.assentar(santuario, Vector3.new(vip.X, 2, vip.Z), math.rad(vipPonto.Rot or 0))
	santuario.Parent = estacoes

	-- Cristal Real: assentado na âncora central do santuário.
	local ancora = santuario:FindFirstChild("AncoraCristal")
	local baseCristal = Vector3.new(vip.X, 2, vip.Z)
	if ancora and ancora:IsA("BasePart") then
		baseCristal = ancora.Position
	end
	local modeloRei = ModelFactory.cristalRei()
	ModelFactory.assentar(modeloRei, baseCristal)
	modeloRei.Name = "CristalReal"
	modeloRei.Parent = cristais
	local nucleoRei = modeloRei:FindFirstChild("NucleoRei") :: Part
	nucleoRei.Name = "CristalReal"
	nucleoRei:SetAttribute("Vida", Config.CristalVida)
	nucleoRei:SetAttribute("MaxVida", Config.CristalVida)
	nucleoRei:SetAttribute("Zona", 1)
	local cliqueReal = Instance.new("ClickDetector")
	cliqueReal.MaxActivationDistance = Config.Extrator.Raio
	cliqueReal.Parent = nucleoRei
	prompt(nucleoRei, "Extrair Cristal Real", Config.Extrator.Raio)

	-- Baú VIP ao lado do pedestal. Piso do santuário tem topo local 0,8; assentado
	-- em y = 2 → piso world em 2,8. Centro em 3,8 = baú de 2 de altura apoiado nele.
	local bau = parte(
		estacoes,
		"BauVIP",
		Vector3.new(vip.X - 6, 3.8, vip.Z - 9),
		Vector3.new(5, 2, 5),
		Color3.fromRGB(92, 60, 36),
		Enum.Material.WoodPlanks
	)
	-- Proxy invisível de interação; o visual é o baú decorado no piso.
	bau.Transparency = 1
	prompt(bau, "Abrir Baú VIP", 13)
	local bauDecor = ModelFactory.bauDecor()
	decorar(estacoes, bauDecor, Vector3.new(bau.Position.X, 2.8, bau.Position.Z))
	-- Sem colisão/raycast no visual: o prompt mora no proxy e não pode ser ocluído.
	for _, peca in ipairs(bauDecor:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.CanCollide = false
			peca.CanTouch = false
			peca.CanQuery = false
		end
	end

	-- Barreira de entrada do santuário: vão frontal de 9 de largura (0,8 → 8,8).
	-- O GameServer usa o Touched da peça para teleportar quem não é Imperador VIP.
	-- A âncora do modelo é a fonte da verdade: nada de recalcular ângulo/raio aqui.
	local ancoraPorta = santuario:FindFirstChild("AncoraPorta")
	local barreira = parte(
		estacoes,
		"BarreiraVIP",
		Vector3.new(vip.X, 4, vip.Z),
		Vector3.new(9, 8.4, 0.6),
		Color3.fromRGB(255, 215, 110),
		Enum.Material.ForceField,
		0.2
	)
	if ancoraPorta and ancoraPorta:IsA("BasePart") then
		-- 0,4 acima do centro da âncora (y local 4,4): cobre 0,8–8,8 sem fresta no topo.
		barreira.CFrame = ancoraPorta.CFrame * CFrame.new(0, 0.4, 0)
		barreira.Size = Vector3.new(9, 8.4, 0.6)
	else
		-- Fallback antigo: santuário sem âncora, barreira 26,5 studs à frente.
		local anguloEntrada = math.rad(vipPonto.Rot or 0)
		local direcaoEntrada = Vector3.new(-math.sin(anguloEntrada), 0, -math.cos(anguloEntrada))
		barreira.CFrame = CFrame.new(Vector3.new(vip.X, 4, vip.Z) + direcaoEntrada * 26.5)
			* CFrame.Angles(0, anguloEntrada, 0)
	end
	-- Parede real: o GameServer libera por grupo de colisão para quem é Imperador VIP.
	barreira.CanCollide = true
	barreira.CanTouch = true
	barreira.CanQuery = false
	luz(barreira, Color3.fromRGB(255, 215, 110), 12, 1.0)

	-- Game Passes agora vivem só na Loja do HUD: sem pavilhão nem vitrines no mapa.

	-- Portais: arco monumental + véu físico no vão (o GameServer libera a passagem).
	for i, info in ipairs(Config.Portais) do
		local corDestino = if info.Zona == 2 then Color3.fromRGB(60, 230, 220) else Color3.fromRGB(170, 90, 255)

		-- Sapata: topo em y = 1,02 (deck da ponte em 1,0): 2 centésimos matam o z-fight.
		-- 23 de largura para cobrir os pilares do arco, que ficam em ±8.
		parte(
			estacoes,
			"PortalSapata_" .. i,
			Vector3.new(info.Posicao.X, 0.42, info.Posicao.Z),
			Vector3.new(23, 1.2, 10),
			Color3.fromRGB(70, 74, 88),
			Enum.Material.Slate
		)
		local arco = ModelFactory.arcoPortal(Vector3.new(info.Posicao.X, 1, info.Posicao.Z), corDestino)
		arco.Name = "ArcoPortal_" .. i
		arco.Parent = estacoes

		-- Dois aros estáticos cruzados: dão leitura de vórtice ao portal.
		local aro1 = parte(
			estacoes,
			"PortalAro_" .. i .. "_1",
			info.Posicao,
			Vector3.new(12, 13.5, 0.25),
			corDestino,
			Enum.Material.Neon,
			0.55
		)
		-- Aros são só visuais: sem toque/raycast, não disputam a colisão do véu.
		aro1.CanCollide = false
		aro1.CanTouch = false
		aro1.CanQuery = false
		local aro2 = parte(
			estacoes,
			"PortalAro_" .. i .. "_2",
			info.Posicao,
			Vector3.new(13.5, 12, 0.25),
			corDestino,
			Enum.Material.Neon,
			0.75
		)
		aro2.CanCollide = false
		aro2.CanTouch = false
		aro2.CanQuery = false

		-- Véu físico: nome, atributos e CanCollide são controlados pelo GameServer.
		-- 13 x 16,4 preenche o vão interno (pilares em ±8, raio 1,5 → 13) e a
		-- altura útil até a viga (deck em y = 1, viga ~17,6 → 16,6).
		local veuPortal = ModelFactory.barreiraPortal(corDestino, 13, 16.4)
		local veio = veuPortal:FindFirstChild("Veio")
		if veio and veio:IsA("BasePart") then
			veio.Name = "VeioPortal" .. i
			veio:SetAttribute("NivelRequerido", info.Nivel)
			veio:SetAttribute("OuroRequerido", info.Ouro)
			veio:SetAttribute("RebirthRequerido", info.Rebirth)
			veio:SetAttribute("Zona", info.Zona)
			veio:SetAttribute("Portal", i)
			luz(veio, corDestino, 14, 1.0)
		end
		ModelFactory.assentar(veuPortal, Vector3.new(info.Posicao.X, 1, info.Posicao.Z))
		veuPortal.Name = "BarreiraPortal_" .. i
		veuPortal.Parent = estacoes

		local alvoPlaca = veuPortal:FindFirstChild("VeioPortal" .. i)
		local requisitos = "Nível " .. info.Nivel
		if info.Ouro > 0 then
			requisitos ..= " · " .. info.Ouro .. " ouro"
		end
		if info.Rebirth > 0 then
			requisitos ..= " · " .. info.Rebirth .. " rebirth"
		end
		local placa = etiqueta(
			alvoPlaca or veuPortal,
			-- Duas linhas: o nome da zona quebrava em "PORTAL — Vale".
			"PORTAL\n" .. Config.Zonas[info.Zona].Nome,
			requisitos,
			corDestino,
			21, -- 21 studs: acima da viga do arco (termina em ~14,5)
			UDim2.new(0, 320, 0, 96), -- 320x96: espaço para título em 2 linhas
			220
		)
		-- TextScaled + UITextSizeConstraint: o texto preenche a placa sem estourar.
		-- Busca recursiva: Titulo/Subtitulo vivem dentro do Frame de fundo do BillboardGui.
		local titulo = placa:FindFirstChild("Titulo", true)
		if titulo and titulo:IsA("TextLabel") then
			titulo.TextScaled = true
			local limite = Instance.new("UITextSizeConstraint")
			limite.MaxTextSize = 46 -- teto do título em duas linhas
			limite.MinTextSize = 10 -- piso menor: deixa o TextScaled caber o nome da zona
			limite.Parent = titulo
		end
		local subtitulo = placa:FindFirstChild("Subtitulo", true)
		if subtitulo and subtitulo:IsA("TextLabel") then
			subtitulo.TextScaled = true
			local limiteSub = Instance.new("UITextSizeConstraint")
			limiteSub.MaxTextSize = 22 -- subtítulo em uma linha, menor que o título
			limiteSub.MinTextSize = 8 -- piso baixo: "Nível X · Y ouro · Z rebirth" não corta
			limiteSub.Parent = subtitulo
		end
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
			-- Raio por tipo: estação precisa de mais folga que casa, VIP mantém o terraço.
			local raio = if p.Tipo == "vip"
				then 26
				elseif p.Tipo == "praca" then 22
				elseif p.Tipo == "casa" then 18
				elseif
					p.Tipo == "forja"
					or p.Tipo == "bancada"
					or p.Tipo == "fusao"
					or p.Tipo == "altar"
					or p.Tipo == "ovo"
				then 24
				else 20
			table.insert(zonasProtegidas, { X = p.X, Z = p.Z, Raio = raio })
		end
	end
	local function areaProtegida(pos: Vector3): boolean
		local plano = Vector3.new(pos.X, 0, pos.Z)
		for _, z in ipairs(zonasProtegidas) do
			-- Distância no plano XZ: a altura do objeto não conta.
			-- A copa é maior que o pivô da árvore: soma 2,5 de folga ao raio.
			if (plano - Vector3.new(z.X, 0, z.Z)).Magnitude < z.Raio + 2.5 then
				return true
			end
		end
		return false
	end

	for i, zona in ipairs(Config.Zonas) do
		local corCopa = coresCopa[i] or coresCopa[1]

		-- 22 tentativas: as descartadas pelas áreas protegidas ainda deixam a zona cheia.
		for j = 1, 22 do
			local angulo = (j - 1) * (math.pi * 2 / 22) + i * 0.7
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
			local pos = zona.Centro + Vector3.new(math.cos(angulo) * 52, 1, math.sin(angulo) * 52)
			-- Fora de terraço/estações: lanterna não nasce no mármore da VIP.
			if not areaProtegida(pos) then
				local lanterna = ModelFactory.lanterna(pos)
				lanterna.Parent = root
			end
		end
	end

	-- ===== Limites anti-void do Blueprint, gatilho de zona e piso de resgate =====
	-- Invisivel e solido: o jogador bate, mas nao ve nem toca.
	local function barreiraMapa(nome: string, pos: Vector3, tam: Vector3): Part
		local p = parte(root, nome, pos, tam, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
		p.CanCollide = true
		p.CanTouch = false
		p.CanQuery = false
		return p
	end
	-- Cada aresta dos poligonos ja virou retangulo no Blueprint: so instanciar.
	-- As bocas das pontes (|X| <= 12) ficam abertas porque o Blueprint as ignora.
	for i, limite in ipairs(Blueprint.Limites) do
		barreiraMapa(
			"Limite_" .. i,
			Vector3.new(limite.X, 40, limite.Z),
			Vector3.new(limite.Largura, 80, limite.Profundidade)
		)
	end
	-- Gatilho no vao do portal: marcador de zona, mesmo sem Touched ativo.
	for i, z in ipairs(zPontes) do
		local gatilho = parte(
			root,
			"GatilhoZona" .. tostring(i),
			Vector3.new(0, 6, z),
			Vector3.new(Blueprint.PonteLargura, 12, 4),
			Color3.new(1, 1, 1),
			Enum.Material.SmoothPlastic,
			1
		)
		gatilho.CanCollide = false
		gatilho.CanTouch = true
		gatilho.CanQuery = false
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

	-- Animação única: anéis e obelisco do santuário giram no mesmo Heartbeat.
	if #rotacoesRebirth > 0 then
		local rotacoes = rotacoesRebirth
		task.spawn(function()
			while #rotacoes > 0 do
				local dt = RunService.Heartbeat:Wait()
				for i = #rotacoes, 1, -1 do
					local r = rotacoes[i]
					if r.Modelo.Parent == nil then
						-- Rebuild do mapa destruiu o modelo: sai da lista.
						table.remove(rotacoes, i)
					else
						r.Angulo += r.Velocidade * dt
						r.Modelo:PivotTo(r.BaseCFrame * CFrame.Angles(0, r.Angulo, 0))
					end
				end
			end
		end)
	end

	return root
end

-- Respawn de cristal (3B1): anel novo em qualquer jazida da zona, mesmo filtro.
function Builder.posicaoAleatoriaCristal(zona: number): Vector3?
	local jazidasDaZona = jazidasPorZona[zona]
	if not jazidasDaZona or #jazidasDaZona == 0 then
		return nil
	end
	local raiz = workspace:FindFirstChild("AetherForge")
	local pastaCristais = if raiz then raiz:FindFirstChild("Cristais") else nil
	local pastaJazidas = if raiz then raiz:FindFirstChild("Jazidas") else nil
	-- Posições vivas do workspace: o respawn não cai sobre um cluster existente.
	local existentes: { Vector3 } = {}
	if pastaCristais then
		for _, modelo in ipairs(pastaCristais:GetChildren()) do
			if modelo:IsA("Model") then
				local cf = modelo:GetBoundingBox()
				table.insert(existentes, Vector3.new(cf.Position.X, 0, cf.Position.Z))
			end
		end
	end
	local rng = Random.new()
	for _ = 1, 24 do
		local jazida = jazidasDaZona[rng:NextInteger(1, #jazidasDaZona)]
		local angulo = rng:NextNumber() * math.pi * 2
		local r = raioAnel(rng)
		local x = jazida.X + math.cos(angulo) * r
		local z = jazida.Z + math.sin(angulo) * r
		if longeDeCristais(Vector3.new(x, 0, z), existentes) then
			local y = chaoEm(x, z, pastaCristais, pastaJazidas)
			if y then
				return Vector3.new(x, y, z)
			end
		end
	end
	-- Falhou: devolve uma posição aceita no build daquela zona.
	local iniciais = posicoesIniciais[zona]
	if iniciais and #iniciais > 0 then
		return iniciais[rng:NextInteger(1, #iniciais)]
	end
	return nil
end

return Builder
