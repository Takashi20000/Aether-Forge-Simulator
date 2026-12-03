--!strict
-- Fábrica de modelos 3D low-poly: primitivas nativas, sem assets externos.
-- Convenção: modelos são construídos na origem (base em Y=0) e posicionados
-- com :PivotTo(CFrame), mantendo o pivô na base central.
local ModelFactory = {}

local function parte(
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
	return p
end

-- Cilindro vertical: no Roblox o eixo do Cylinder é X, então rotacionamos 90° em Z.
local function cilindro(
	nome: string,
	pos: Vector3,
	altura: number,
	diametro: number,
	cor: Color3,
	material: Enum.Material,
	transparencia: number?
): Part
	local p = parte(nome, pos, Vector3.new(altura, diametro, diametro), cor, material, transparencia)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	return p
end

local function esfera(
	nome: string,
	pos: Vector3,
	tam: Vector3,
	cor: Color3,
	material: Enum.Material,
	transparencia: number?
): Part
	local p = parte(nome, pos, tam, cor, material, transparencia)
	p.Shape = Enum.PartType.Ball
	return p
end

local function novoModelo(nome: string): Model
	local m = Instance.new("Model")
	m.Name = nome
	return m
end

local function luz(pai: Instance, cor: Color3, alcance: number, intensidade: number)
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Range = alcance
	l.Brightness = intensidade
	l.Shadows = false
	l.Parent = pai
end

-- Decoração pura: não colide, não é tocada e não entra em raycast.
local function decorativo(p: BasePart)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
end

-- Aglomerado de cristais: base de pedra, seis pontas inclinadas e núcleo neon.
function ModelFactory.cristal(cor: Color3, escala: number): Model
	local m = novoModelo("CrystalCluster")
	local base = cilindro(
		"Base",
		Vector3.new(0, 0.6 * escala, 0),
		1.2 * escala,
		5.4 * escala,
		Color3.fromRGB(64, 68, 84),
		Enum.Material.Slate
	)
	base.Parent = m
	for i = 1, 6 do
		local angulo = (i - 1) * (math.pi * 2 / 6)
		local raio = 1.55 * escala
		local altura = (3.6 + (i % 2) * 1.2) * escala
		local ponta = parte(
			"Ponta" .. i,
			Vector3.new(math.cos(angulo) * raio, altura * 0.5 + 1.0 * escala, math.sin(angulo) * raio),
			Vector3.new(1.0 * escala, altura, 1.0 * escala),
			cor,
			Enum.Material.Neon,
			0.08
		)
		ponta.CFrame = CFrame.new(ponta.Position) * CFrame.Angles(math.rad(16), angulo, math.rad(16))
		ponta.Parent = m
	end
	local nucleo = esfera(
		"Nucleo",
		Vector3.new(0, 2.1 * escala, 0),
		Vector3.new(1.7, 2.3, 1.7) * escala,
		Color3.new(1, 1, 1),
		Enum.Material.Neon,
		0.25
	)
	nucleo.Parent = m
	luz(nucleo, cor, 12, 1.1)
	m.PrimaryPart = nucleo
	return m
end

-- Ovo oval com pedestal, manchas e anel de runas.
function ModelFactory.ovo(cor: Color3, nome: string): Model
	local m = novoModelo("Ovo_" .. nome)
	local pedestal =
		cilindro("Pedestal", Vector3.new(0, 0.6, 0), 1.2, 7, Color3.fromRGB(206, 194, 170), Enum.Material.Marble)
	pedestal.Parent = m
	local casca = esfera("Casca", Vector3.new(0, 3.7, 0), Vector3.new(4.5, 5.6, 4.5), cor, Enum.Material.SmoothPlastic)
	casca.Parent = m
	for i = 1, 4 do
		local angulo = i * 1.6
		local mancha = esfera(
			"Mancha" .. i,
			Vector3.new(math.cos(angulo) * 1.9, 3.0 + i * 0.5, math.sin(angulo) * 1.9),
			Vector3.new(1.1, 1.1, 1.1),
			Color3.new(1, 1, 1),
			Enum.Material.Neon,
			0.35
		)
		mancha.Parent = m
	end
	for i = 1, 10 do
		local angulo = (i - 1) * (math.pi * 2 / 10)
		local runa = parte(
			"Runa" .. i,
			Vector3.new(math.cos(angulo) * 3.3, 3.7, math.sin(angulo) * 3.3),
			Vector3.new(0.5, 0.5, 0.5),
			Color3.fromRGB(255, 215, 90),
			Enum.Material.Neon,
			0.2
		)
		runa.CFrame = CFrame.new(runa.Position) * CFrame.Angles(0, angulo, math.rad(45))
		runa.Parent = m
	end
	m.PrimaryPart = pedestal
	m:SetAttribute("Girar", true)
	return m
end

-- Árvore estilizada: tronco vertical e copa de três esferas.
function ModelFactory.arvore(pos: Vector3, escala: number): Model
	local m = novoModelo("Arvore")
	local tronco = cilindro(
		"Tronco",
		Vector3.new(0, 3 * escala, 0),
		6 * escala,
		1.4 * escala,
		Color3.fromRGB(96, 68, 48),
		Enum.Material.Wood
	)
	tronco.Parent = m
	for i = 1, 3 do
		local copa = esfera(
			"Copa" .. i,
			Vector3.new((i - 2) * 1.7 * escala, (7.2 + (i % 2) * 1.1) * escala, 0),
			Vector3.new(4.2, 3.4, 4.2) * escala,
			Color3.fromRGB(58 + i * 14, 148 + i * 16, 108 + i * 8),
			Enum.Material.Grass
		)
		copa.Parent = m
	end
	m.PrimaryPart = tronco
	m:PivotTo(CFrame.new(pos))
	return m
end

-- Poste de lanterna quente.
function ModelFactory.lanterna(pos: Vector3): Model
	local m = novoModelo("Lanterna")
	local poste = cilindro("Poste", Vector3.new(0, 3, 0), 6, 0.55, Color3.fromRGB(82, 62, 46), Enum.Material.Wood)
	poste.Parent = m
	local lampada = esfera(
		"Lampada",
		Vector3.new(0, 6.5, 0),
		Vector3.new(1.4, 1.4, 1.4),
		Color3.fromRGB(255, 205, 110),
		Enum.Material.Neon
	)
	lampada.Parent = m
	luz(lampada, Color3.fromRGB(255, 200, 110), 16, 1.0)
	m.PrimaryPart = poste
	m:PivotTo(CFrame.new(pos))
	return m
end

-- Casa low-poly: base, paredes, porta, janelas, telhado inclinado e chaminé.
function ModelFactory.casa(pos: Vector3, rotY: number, corParede: Color3, corTelhado: Color3): Model
	local m = novoModelo("Casa")
	local base = parte(
		"Base",
		Vector3.new(0, 0.5, 0),
		Vector3.new(12, 1, 10),
		Color3.fromRGB(120, 112, 100),
		Enum.Material.Slate
	)
	base.Parent = m
	local paredes = parte("Paredes", Vector3.new(0, 4.5, 0), Vector3.new(11, 7, 9), corParede, Enum.Material.Brick)
	paredes.Parent = m
	local porta = parte(
		"Porta",
		Vector3.new(0, 2.5, -4.6),
		Vector3.new(2.8, 5, 0.3),
		Color3.fromRGB(70, 46, 30),
		Enum.Material.Wood
	)
	porta.Parent = m
	for i = 1, 2 do
		local janela = parte(
			"Janela" .. i,
			Vector3.new(-3.2 + (i - 1) * 6.4, 5, -4.55),
			Vector3.new(2, 2, 0.3),
			Color3.fromRGB(255, 222, 150),
			Enum.Material.Neon,
			0.15
		)
		janela.Parent = m
	end
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local telhado = parte(
			"Telhado" .. i,
			Vector3.new(0, 8.4, sinal * 2.3),
			Vector3.new(13, 0.5, 6.8),
			corTelhado,
			Enum.Material.Slate
		)
		telhado.CFrame = CFrame.new(telhado.Position) * CFrame.Angles(sinal * math.rad(30), 0, 0)
		telhado.Parent = m
	end
	local cumeeira =
		parte("Cumeeira", Vector3.new(0, 9.3, 0), Vector3.new(13.4, 0.6, 0.8), corTelhado, Enum.Material.Slate)
	cumeeira.Parent = m
	local chamine = parte(
		"Chamine",
		Vector3.new(4, 9.8, 1),
		Vector3.new(1.2, 3.2, 1.2),
		Color3.fromRGB(110, 100, 92),
		Enum.Material.Brick
	)
	chamine.Parent = m
	m.PrimaryPart = base
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, rotY, 0))
	return m
end

-- Ruína: pilares quebrados, blocos caídos e musgo.
function ModelFactory.ruina(pos: Vector3, rotY: number): Model
	local m = novoModelo("Ruina")
	local alturas = { 6, 3.4, 4.8 }
	for i = 1, 3 do
		local pilar = cilindro(
			"Pilar" .. i,
			Vector3.new(-4 + (i - 1) * 4, alturas[i] * 0.5, 0),
			alturas[i],
			1.3,
			Color3.fromRGB(92, 96, 108),
			Enum.Material.Slate
		)
		pilar.Parent = m
	end
	local bloco = parte(
		"BlocoCaido",
		Vector3.new(2.5, 0.9, 2.4),
		Vector3.new(3.2, 1.4, 2.2),
		Color3.fromRGB(86, 90, 100),
		Enum.Material.Slate
	)
	bloco.CFrame = CFrame.new(bloco.Position) * CFrame.Angles(0, math.rad(28), math.rad(12))
	bloco.Parent = m
	for i = 1, 3 do
		local musgo = parte(
			"Musgo" .. i,
			Vector3.new(-3 + i * 2.4, 0.2, 1.2 - i * 0.5),
			Vector3.new(1.6, 0.4, 1.2),
			Color3.fromRGB(70, 130, 82),
			Enum.Material.Grass
		)
		musgo.Parent = m
	end
	m.PrimaryPart = bloco
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, rotY, 0))
	return m
end

-- Ponte de pedra com corrimão, alinhada ao eixo Z.
function ModelFactory.ponte(centro: Vector3, comprimento: number, largura: number): Model
	local m = novoModelo("Ponte")
	local deck = parte(
		"Deck",
		centro + Vector3.new(0, 0.5, 0),
		Vector3.new(largura, 1, comprimento),
		Color3.fromRGB(104, 100, 112),
		Enum.Material.Cobblestone
	)
	deck.Parent = m
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local trilho = parte(
			"Corrimao" .. i,
			centro + Vector3.new(sinal * (largura * 0.5 - 0.4), 1.8, 0),
			Vector3.new(0.5, 0.5, comprimento),
			Color3.fromRGB(150, 128, 92),
			Enum.Material.WoodPlanks
		)
		trilho.Parent = m
		local z = -comprimento * 0.5 + 2
		while z <= comprimento * 0.5 - 2 do
			local poste = parte(
				"Poste" .. i .. "_" .. math.floor(z),
				centro + Vector3.new(sinal * (largura * 0.5 - 0.4), 1.1, z),
				Vector3.new(0.6, 2.2, 0.6),
				Color3.fromRGB(130, 108, 78),
				Enum.Material.Wood
			)
			poste.Parent = m
			z += 6
		end
	end
	m.PrimaryPart = deck
	return m
end

-- Arco monumental de portal, com pilares e cristais no topo.
function ModelFactory.arcoPortal(pos: Vector3, cor: Color3): Model
	local m = novoModelo("ArcoPortal")
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local pilar = cilindro(
			"Pilar" .. i,
			Vector3.new(sinal * 8, 6, 0),
			12,
			2.2,
			Color3.fromRGB(78, 82, 96),
			Enum.Material.Slate
		)
		pilar.Parent = m
		local brilho = esfera(
			"Cristal" .. i,
			Vector3.new(sinal * 8, 12.4, 0),
			Vector3.new(1.4, 1.4, 1.4),
			cor,
			Enum.Material.Neon,
			0.1
		)
		brilho.Parent = m
	end
	local viga = parte(
		"Viga",
		Vector3.new(0, 12.2, 0),
		Vector3.new(18.5, 1.4, 2.4),
		Color3.fromRGB(78, 82, 96),
		Enum.Material.Slate
	)
	viga.Parent = m
	local chave = parte("Chave", Vector3.new(0, 13.4, 0), Vector3.new(3, 1.2, 1.2), cor, Enum.Material.Neon, 0.15)
	chave.CFrame = CFrame.new(chave.Position) * CFrame.Angles(0, 0, math.rad(45))
	chave.Parent = m
	m.PrimaryPart = viga
	m:PivotTo(CFrame.new(pos))
	return m
end

-- Raiz rochosa cônica empilhada sob a ilha.
function ModelFactory.raizRochosa(centro: Vector3, raio: number): Model
	local m = novoModelo("RaizRochosa")
	local camadas = {
		{ altura = 6, diametro = raio * 2.0, y = -3, cor = Color3.fromRGB(96, 94, 110) },
		{ altura = 7, diametro = raio * 1.55, y = -9.5, cor = Color3.fromRGB(84, 82, 98) },
		{ altura = 7, diametro = raio * 1.1, y = -16.5, cor = Color3.fromRGB(72, 70, 86) },
		{ altura = 9, diametro = raio * 0.62, y = -24.5, cor = Color3.fromRGB(60, 58, 74) },
	}
	for i, c in ipairs(camadas) do
		local rocha =
			cilindro("Camada" .. i, centro + Vector3.new(0, c.y, 0), c.altura, c.diametro, c.cor, Enum.Material.Slate)
		rocha.Parent = m
	end
	m.PrimaryPart = m:FindFirstChild("Camada1") :: Part
	return m
end

-- Forja: bigorna, núcleo de magma e quatro braseiros.
function ModelFactory.forjaDecor(): Model
	local m = novoModelo("ForjaDecor")
	local corpo = parte(
		"Bigorna_Corpo",
		Vector3.new(0, 2.2, 0),
		Vector3.new(2.4, 1.2, 1.5),
		Color3.fromRGB(58, 62, 72),
		Enum.Material.Metal
	)
	corpo.Parent = m
	local topo = parte(
		"Bigorna_Topo",
		Vector3.new(0, 3.0, 0),
		Vector3.new(3.6, 0.5, 1.8),
		Color3.fromRGB(66, 70, 82),
		Enum.Material.Metal
	)
	topo.Parent = m
	local chifre = parte(
		"Bigorna_Chifre",
		Vector3.new(2.1, 3.0, 0),
		Vector3.new(1.4, 0.6, 0.6),
		Color3.fromRGB(66, 70, 82),
		Enum.Material.Metal
	)
	chifre.Shape = Enum.PartType.Cylinder
	chifre.Parent = m
	local nucleo = esfera(
		"NucleoMagma",
		Vector3.new(0, 3.9, 0),
		Vector3.new(1.1, 1.1, 1.1),
		Color3.fromRGB(255, 120, 40),
		Enum.Material.Neon
	)
	nucleo.Parent = m
	luz(nucleo, Color3.fromRGB(255, 140, 60), 14, 1.3)
	for i = 1, 4 do
		local angulo = (i - 1) * math.pi * 0.5 + math.pi * 0.25
		local x, z = math.cos(angulo) * 5, math.sin(angulo) * 5
		local pilar =
			cilindro("Pilar" .. i, Vector3.new(x, 2.2, z), 4.4, 0.8, Color3.fromRGB(78, 80, 94), Enum.Material.Slate)
		pilar.Parent = m
		local braseiro = esfera(
			"Braseiro" .. i,
			Vector3.new(x, 4.7, z),
			Vector3.new(0.9, 0.9, 0.9),
			Color3.fromRGB(255, 190, 90),
			Enum.Material.Neon
		)
		braseiro.Parent = m
	end
	m.PrimaryPart = corpo
	return m
end

-- Bancada de gear: mesa, suporte e ferramentas.
function ModelFactory.bancadaDecor(): Model
	local m = novoModelo("BancadaDecor")
	local tampo = parte(
		"Tampo",
		Vector3.new(0, 2.2, 0),
		Vector3.new(6.4, 0.5, 3.2),
		Color3.fromRGB(104, 72, 48),
		Enum.Material.WoodPlanks
	)
	tampo.Parent = m
	for i = 1, 4 do
		local x = if i % 2 == 1 then -2.6 else 2.6
		local z = if i <= 2 then -1.2 else 1.2
		local perna = parte(
			"Perna" .. i,
			Vector3.new(x, 1.1, z),
			Vector3.new(0.5, 2.2, 0.5),
			Color3.fromRGB(84, 58, 38),
			Enum.Material.Wood
		)
		perna.Parent = m
	end
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local poste = parte(
			"PosteFerramenta" .. i,
			Vector3.new(sinal * 2.4, 3.6, 0.8),
			Vector3.new(0.4, 2.8, 0.4),
			Color3.fromRGB(70, 72, 82),
			Enum.Material.Metal
		)
		poste.Parent = m
	end
	local barra = parte(
		"BarraFerramenta",
		Vector3.new(0, 4.9, 0.8),
		Vector3.new(5.2, 0.4, 0.4),
		Color3.fromRGB(70, 72, 82),
		Enum.Material.Metal
	)
	barra.Parent = m
	local cabo = parte(
		"Picareta_Cabo",
		Vector3.new(0.8, 4.0, 0.8),
		Vector3.new(0.3, 2.2, 0.3),
		Color3.fromRGB(96, 68, 44),
		Enum.Material.Wood
	)
	cabo.Parent = m
	local cabeca = parte(
		"Picareta_Cabeca",
		Vector3.new(0.8, 5.1, 0.8),
		Vector3.new(1.8, 0.35, 0.4),
		Color3.fromRGB(120, 210, 230),
		Enum.Material.Neon
	)
	cabeca.Parent = m
	m.PrimaryPart = tampo
	return m
end

-- Baú VIP com faixas douradas.
function ModelFactory.bauDecor(): Model
	local m = novoModelo("BauDecor")
	local corpo = parte(
		"Corpo",
		Vector3.new(0, 1.2, 0),
		Vector3.new(4, 2.4, 3),
		Color3.fromRGB(96, 62, 38),
		Enum.Material.WoodPlanks
	)
	corpo.Parent = m
	local tampa = parte(
		"Tampa",
		Vector3.new(0, 3.0, 0),
		Vector3.new(4.4, 1.2, 3.4),
		Color3.fromRGB(110, 74, 44),
		Enum.Material.WoodPlanks
	)
	tampa.Parent = m
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local faixa = parte(
			"Faixa" .. i,
			Vector3.new(sinal * 1.5, 1.8, 0),
			Vector3.new(0.4, 3.4, 3.5),
			Color3.fromRGB(255, 205, 90),
			Enum.Material.Metal
		)
		faixa.Parent = m
	end
	local fecho = parte(
		"Fecho",
		Vector3.new(0, 2.4, -1.7),
		Vector3.new(0.8, 0.9, 0.3),
		Color3.fromRGB(255, 215, 100),
		Enum.Material.Neon
	)
	fecho.Parent = m
	m.PrimaryPart = corpo
	return m
end

-- Altar de rebirth com anel de pilares e cristal central.
function ModelFactory.altarDecor(): Model
	local m = novoModelo("AltarDecor")
	for i = 1, 8 do
		local angulo = (i - 1) * math.pi * 0.25
		local x, z = math.cos(angulo) * 7, math.sin(angulo) * 7
		local pilar =
			cilindro("Pilar" .. i, Vector3.new(x, 1.6, z), 3.2, 1.0, Color3.fromRGB(92, 88, 108), Enum.Material.Slate)
		pilar.Parent = m
		local ponta = esfera(
			"Ponta" .. i,
			Vector3.new(x, 3.5, z),
			Vector3.new(0.8, 1.4, 0.8),
			Color3.fromRGB(190, 120, 255),
			Enum.Material.Neon,
			0.15
		)
		ponta.Parent = m
	end
	local nucleo = parte(
		"Nucleo",
		Vector3.new(0, 5.0, 0),
		Vector3.new(2.2, 4.4, 2.2),
		Color3.fromRGB(205, 150, 255),
		Enum.Material.Neon,
		0.12
	)
	nucleo.CFrame = CFrame.new(nucleo.Position) * CFrame.Angles(0, math.rad(45), 0)
	nucleo.Parent = m
	nucleo:SetAttribute("Girar", true)
	luz(nucleo, Color3.fromRGB(190, 120, 255), 20, 1.4)
	m.PrimaryPart = nucleo
	return m
end

-- Máquina de fusão: deck, pilares, câmara de vidro, núcleo e anéis orbitais.
-- O deck fica na origem local (0,0,0) para o PivotTo do WorldBuilder assentar no chão.
function ModelFactory.fusaoDecor(): Model
	local m = novoModelo("FusaoDecor")
	local escuro = Color3.fromRGB(58, 54, 76)
	local neon = Color3.fromRGB(255, 214, 96)
	local runaCor = Color3.fromRGB(150, 235, 255)

	-- Deck central: PrimaryPart do decor, mantém o pivô na base do modelo.
	local deck = parte("DeckFusao", Vector3.new(0, 0, 0), Vector3.new(12.2, 0.3, 12.2), escuro, Enum.Material.Metal)
	decorativo(deck)
	deck.Parent = m
	m.PrimaryPart = deck

	-- Faixa neon no perímetro do deck (lê de longe como máquina ligada).
	local faixas = {
		{ Vector3.new(0, 0.18, 6.15), Vector3.new(12.5, 0.16, 0.4) },
		{ Vector3.new(0, 0.18, -6.15), Vector3.new(12.5, 0.16, 0.4) },
		{ Vector3.new(6.15, 0.18, 0), Vector3.new(0.4, 0.16, 12.5) },
		{ Vector3.new(-6.15, 0.18, 0), Vector3.new(0.4, 0.16, 12.5) },
	}
	for i, faixa in ipairs(faixas) do
		local p = parte("FaixaFusao" .. i, faixa[1], faixa[2], neon, Enum.Material.Neon, 0.15)
		decorativo(p)
		p.Parent = m
	end

	-- Quatro pilares de canto, com anel neon no topo e runa na face externa.
	local cantos = {
		Vector3.new(-5, 0, -5),
		Vector3.new(5, 0, -5),
		Vector3.new(-5, 0, 5),
		Vector3.new(5, 0, 5),
	}
	for i, canto in ipairs(cantos) do
		-- Pilar colide: o jogador pisa e esbarra nele.
		local pilar =
			parte("PilarFusao" .. i, canto + Vector3.new(0, 3.65, 0), Vector3.new(2, 7, 2), escuro, Enum.Material.Slate)
		pilar.Parent = m
		local anel =
			cilindro("AnelPilar" .. i, canto + Vector3.new(0, 7.35, 0), 0.35, 2.5, neon, Enum.Material.Neon, 0.1)
		decorativo(anel)
		anel.Parent = m
		local sinalX = if canto.X > 0 then 1 else -1
		local runa = parte(
			"RunaFusao" .. i,
			Vector3.new(canto.X + sinalX * 1.1, 5.4, canto.Z),
			Vector3.new(0.4, 0.4, 1.2),
			runaCor,
			Enum.Material.Neon,
			0.1
		)
		decorativo(runa)
		runa.Parent = m
	end

	-- Pedestal curto que sustenta a câmara de vidro.
	local pedestal = cilindro("PedestalFusao", Vector3.new(0, 2.0, 0), 4.0, 3.6, escuro, Enum.Material.Slate)
	decorativo(pedestal)
	pedestal.Parent = m

	-- Câmara de vidro achatada em volta do núcleo.
	local camara = esfera(
		"CamaraFusao",
		Vector3.new(0, 7, 0),
		Vector3.new(5.2, 6.4, 5.2),
		Color3.fromRGB(176, 226, 255),
		Enum.Material.Glass,
		0.72
	)
	decorativo(camara)
	camara.Parent = m

	-- Núcleo neon: o WorldBuilder reparenta para `estacoes` (GameServer gira).
	local nucleo = esfera(
		"NucleoFusao",
		Vector3.new(0, 7, 0),
		Vector3.new(2.4, 2.4, 2.4),
		Color3.fromRGB(255, 240, 170),
		Enum.Material.Neon,
		0.05
	)
	decorativo(nucleo)
	nucleo.Parent = m
	nucleo:SetAttribute("Girar", true)
	luz(nucleo, Color3.fromRGB(255, 220, 100), 20, 1.4)

	-- Três anéis orbitais inclinados: um quase horizontal e dois verticais cruzados.
	local orbitais = {
		{ 16, 0 },
		{ 74, 55 },
		{ 74, -55 },
	}
	for i, orbital in ipairs(orbitais) do
		local anel = cilindro("AnelOrbital" .. i, Vector3.new(0, 7, 0), 0.22, 7.0, neon, Enum.Material.Neon, 0.45)
		-- Cilindro nasce no eixo X: giramos para a vertical e inclinamos.
		anel.CFrame = CFrame.new(anel.Position)
			* CFrame.Angles(0, math.rad(orbital[2]), 0)
			* CFrame.Angles(math.rad(orbital[1]), 0, math.rad(90))
		decorativo(anel)
		anel.Parent = m
	end

	-- Dois tubos laterais ligando o deck à câmara.
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local tubo = parte(
			"TuboFusao" .. i,
			Vector3.new(sinal * 3.0, 3.4, 0),
			Vector3.new(0.7, 4.2, 0.7),
			Color3.fromRGB(74, 70, 92),
			Enum.Material.Metal
		)
		tubo.CFrame = CFrame.new(tubo.Position) * CFrame.Angles(0, 0, math.rad(sinal * 16))
		decorativo(tubo)
		tubo.Parent = m
	end

	return m
end

-- Vitrine de passe: pedestal, cúpula de vidro e item flutuante.
function ModelFactory.vitrineDecor(cor: Color3): Model
	local m = novoModelo("VitrineDecor")
	local pedestal =
		cilindro("Pedestal", Vector3.new(0, 0.6, 0), 1.2, 2.8, Color3.fromRGB(206, 194, 170), Enum.Material.Marble)
	pedestal.Parent = m
	local cupula = esfera(
		"Cupula",
		Vector3.new(0, 2.6, 0),
		Vector3.new(2.6, 3.2, 2.6),
		Color3.fromRGB(180, 220, 255),
		Enum.Material.Glass,
		0.75
	)
	cupula.Parent = m
	local item = esfera("Item", Vector3.new(0, 2.6, 0), Vector3.new(1.1, 1.1, 1.1), cor, Enum.Material.Neon)
	item.Parent = m
	m.PrimaryPart = pedestal
	return m
end

return ModelFactory
