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
	-- Clamp: evita manchas neon na grama sem apagar o brilho dos cristais.
	l.Range = math.min(alcance, 14)
	l.Brightness = math.clamp(intensidade, 0, 1.2)
	l.Shadows = false
	l.Parent = pai
end

-- Decoração pura: não colide, não é tocada e não entra em raycast.
local function decorativo(p: BasePart)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
end

-- Assenta o modelo com o fundo do bounding box em `pos` (rotação só em Y).
-- Corrige o afundamento: o pivô raramente coincide com a base geométrica.
function ModelFactory.assentar(modelo: Model, pos: Vector3, rotY: number?): Model
	local cf, tamanho = modelo:GetBoundingBox()
	local centroBase = Vector3.new(cf.Position.X, cf.Position.Y - tamanho.Y / 2, cf.Position.Z)
	modelo:PivotTo(modelo:GetPivot() + (pos - centroBase))
	-- Rotação opcional em torno do eixo vertical do novo centro XZ.
	if rotY and rotY ~= 0 then
		local novo = modelo:GetBoundingBox()
		local centro = novo.Position
		modelo:PivotTo(CFrame.new(centro) * CFrame.Angles(0, rotY, 0) * CFrame.new(-centro) * modelo:GetPivot())
	end
	return modelo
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
			0.18
		)
		ponta.CFrame = CFrame.new(ponta.Position) * CFrame.Angles(math.rad(16), angulo, math.rad(16))
		ponta.Parent = m
	end
	-- Núcleo na cor da zona e mais transparente: evita o blob branco por bloom.
	local nucleo = esfera(
		"Nucleo",
		Vector3.new(0, 2.1 * escala, 0),
		Vector3.new(1.7, 2.3, 1.7) * escala,
		cor,
		Enum.Material.Neon,
		0.5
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
			cor:Lerp(Color3.new(1, 1, 1), 0.45),
			Enum.Material.Neon,
			0.6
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

-- Árvore de escala real: tronco em três segmentos, quatro raízes e copa de cinco esferas.
-- Altura total ≈ 16 studs com escala = 1 (topo da última copa em 15,9).
function ModelFactory.arvore(pos: Vector3, escala: number, corCopa: Color3): Model
	local m = novoModelo("Arvore")
	local corTronco = Color3.fromRGB(92, 64, 44)

	-- Segmentos afinando de baixo para cima: o diâmetro cai, o tronco lê como árvore.
	local segmentos = {
		{ y = 1.2, altura = 2.6, diametro = 2.4 },
		{ y = 4.6, altura = 4.4, diametro = 1.9 },
		{ y = 7.6, altura = 2.6, diametro = 1.4 },
	}
	local troncoPrincipal: Part? = nil
	for i, s in ipairs(segmentos) do
		local tronco = cilindro(
			"Tronco" .. i,
			Vector3.new(0, s.y * escala, 0),
			s.altura * escala,
			s.diametro * escala,
			corTronco,
			Enum.Material.Wood
		)
		tronco.Parent = m
		if troncoPrincipal == nil then
			troncoPrincipal = tronco
		end
	end

	-- Quatro raízes: bloco longo inclinado 20° para fora e para baixo.
	for i = 1, 4 do
		local angulo = (i - 1) * math.pi * 0.5
		local raiz = parte(
			"Raiz" .. i,
			Vector3.new(math.cos(angulo) * 1.4 * escala, 0.85 * escala, math.sin(angulo) * 1.4 * escala),
			Vector3.new(3.2, 0.8, 0.8) * escala,
			corTronco,
			Enum.Material.Wood
		)
		-- Y aponta a raiz para o ângulo; Z de -20° derruba a ponta no chão.
		raiz.CFrame = CFrame.new(raiz.Position) * CFrame.Angles(0, angulo, math.rad(-20))
		decorativo(raiz)
		raiz.Parent = m
	end

	-- Copa: cinco esferas subindo de 9,5 a 14 com deslocamentos XZ de até 2,2.
	local copas = {
		{ y = 9.5, tam = 6.4, x = 0, z = 0 },
		{ y = 10.6, tam = 5.6, x = 2.2, z = 0.6 },
		{ y = 11.7, tam = 5.0, x = -2.0, z = -0.8 },
		{ y = 12.9, tam = 4.4, x = 0.9, z = -2.0 },
		{ y = 14.0, tam = 3.8, x = -0.7, z = 1.8 },
	}
	for i, c in ipairs(copas) do
		local copa = esfera(
			"Copa" .. i,
			Vector3.new(c.x * escala, c.y * escala, c.z * escala),
			Vector3.new(c.tam, c.tam, c.tam) * escala,
			-- Clareia por camada: dá volume sem branco estourado.
			corCopa:Lerp(Color3.fromRGB(255, 255, 255), 0.10 * i),
			Enum.Material.Grass
		)
		decorativo(copa)
		copa.Parent = m
	end

	m.PrimaryPart = troncoPrincipal
	-- Base geométrica (raiz mais baixa) exatamente no chão.
	ModelFactory.assentar(m, pos)
	return m
end

-- Arbusto de sub-bosque: duas esferas de grama com base assentada em y = 0.
function ModelFactory.arbusto(pos: Vector3, escala: number, cor: Color3): Model
	local m = novoModelo("Arbusto")
	local grande = esfera(
		"ArbustoGrande",
		Vector3.new(0, 1.3 * escala, 0),
		Vector3.new(2.6, 2.6, 2.6) * escala,
		cor,
		Enum.Material.Grass
	)
	decorativo(grande)
	grande.Parent = m
	local pequena = esfera(
		"ArbustoPequeno",
		Vector3.new(0.8 * escala, 2.2 * escala, 0.4 * escala),
		Vector3.new(1.9, 1.9, 1.9) * escala,
		cor:Lerp(Color3.fromRGB(255, 255, 255), 0.12),
		Enum.Material.Grass
	)
	decorativo(pequena)
	pequena.Parent = m
	m.PrimaryPart = grande
	ModelFactory.assentar(m, pos)
	return m
end

-- Pedra: três blocos de Slate com rotações distintas, base assentada em y = 0.
function ModelFactory.pedra(pos: Vector3, escala: number): Model
	local m = novoModelo("Pedra")
	local blocos = {
		{
			tam = Vector3.new(2.6, 1.4, 2.2),
			pos = Vector3.new(0, 0.7, 0),
			rot = CFrame.Angles(0, math.rad(14), 0),
		},
		{
			tam = Vector3.new(1.8, 1.0, 1.6),
			pos = Vector3.new(1.4, 0.5, 0.6),
			rot = CFrame.Angles(0, math.rad(41), math.rad(8)),
		},
		{
			tam = Vector3.new(1.2, 0.8, 1.4),
			pos = Vector3.new(-1.3, 0.4, -0.7),
			rot = CFrame.Angles(math.rad(6), math.rad(76), math.rad(-12)),
		},
	}
	local principal: Part? = nil
	for i, b in ipairs(blocos) do
		local bloco =
			parte("Pedra" .. i, b.pos * escala, b.tam * escala, Color3.fromRGB(78, 80, 92), Enum.Material.Slate)
		bloco.CFrame = CFrame.new(bloco.Position) * b.rot
		bloco.Parent = m
		if principal == nil then
			principal = bloco
		end
	end
	m.PrimaryPart = principal
	ModelFactory.assentar(m, pos)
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
	ModelFactory.assentar(m, pos)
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
	-- Telhado: base exatamente no topo das paredes (y = 8) e beiral de 0,6.
	local esp, prof, ang = 0.5, 6.8, math.rad(28)
	local meiaAltura = (prof * math.sin(ang) + esp * math.cos(ang)) / 2
	local centroY = 8 + meiaAltura + 0.05
	local deslocZ = (prof * math.cos(ang)) / 2 - 0.9
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local telhado = parte(
			"Telhado" .. i,
			Vector3.new(0, centroY, sinal * deslocZ),
			Vector3.new(13, esp, prof),
			corTelhado,
			Enum.Material.Slate
		)
		telhado.CFrame = CFrame.new(telhado.Position) * CFrame.Angles(sinal * ang, 0, 0)
		telhado.Parent = m
	end
	-- Cumeeira no encontro das duas águas (topo real = centroY + meiaAltura).
	local cumeeira = parte(
		"Cumeeira",
		Vector3.new(0, centroY + meiaAltura, 0),
		Vector3.new(13.4, 0.6, 0.9),
		corTelhado,
		Enum.Material.Slate
	)
	cumeeira.Parent = m
	local chamine = parte(
		"Chamine",
		Vector3.new(4, 11.6, 1),
		Vector3.new(1.2, 5.6, 1.2),
		Color3.fromRGB(110, 100, 92),
		Enum.Material.Brick
	)
	chamine.Parent = m
	m.PrimaryPart = base
	ModelFactory.assentar(m, pos, rotY)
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
	ModelFactory.assentar(m, pos, rotY)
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
			centro + Vector3.new(sinal * (largura * 0.5 - 0.4), 2.6, 0),
			Vector3.new(0.5, 3.2, comprimento),
			Color3.fromRGB(150, 128, 92),
			Enum.Material.WoodPlanks
		)
		trilho.Parent = m
		local z = -comprimento * 0.5 + 2
		while z <= comprimento * 0.5 - 2 do
			local poste = parte(
				"Poste" .. i .. "_" .. math.floor(z),
				centro + Vector3.new(sinal * (largura * 0.5 - 0.4), 1.7, z),
				Vector3.new(0.6, 3.4, 0.6),
				Color3.fromRGB(130, 108, 78),
				Enum.Material.Wood
			)
			poste.Parent = m
			z += 6
		end
		-- Parede invisível: 26 studs acima do deck, impossível pular para o void.
		local muralha = parte(
			"MuralhaInvisivel" .. i,
			centro + Vector3.new(sinal * (largura * 0.5 + 0.3), 14, 0),
			Vector3.new(0.6, 26, comprimento),
			Color3.new(1, 1, 1),
			Enum.Material.SmoothPlastic,
			1
		)
		muralha.CanCollide = true
		muralha.CanTouch = false
		muralha.CanQuery = false
		muralha.Parent = m
	end
	m.PrimaryPart = deck
	return m
end

-- Arco monumental de portal (~20 studs), base local em y = 0.
-- Pilares e viga colidem; cristais, capitais e runas são decoração.
function ModelFactory.arcoPortal(pos: Vector3, cor: Color3): Model
	local m = novoModelo("ArcoPortal")
	local pedraClara = Color3.fromRGB(78, 82, 96)
	local pedraEscura = Color3.fromRGB(68, 72, 86)

	-- Bases: sapata quadrada que assenta cada pilar no chão.
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local base = parte(
			"BasePilar" .. i,
			Vector3.new(sinal * 8, 0.7, 0),
			Vector3.new(4.2, 1.4, 4.2),
			pedraEscura,
			Enum.Material.Slate
		)
		decorativo(base)
		base.Parent = m
	end

	-- Pilares cilíndricos altos: colidem, o jogador esbarra neles.
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local pilar = cilindro("Pilar" .. i, Vector3.new(sinal * 8, 7.5, 0), 15, 3.0, pedraClara, Enum.Material.Slate)
		pilar.Parent = m
	end

	-- Capitéis, cristais e runas: coroam cada pilar sem interagir.
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local capitel = parte(
			"Capitel" .. i,
			Vector3.new(sinal * 8, 15.6, 0),
			Vector3.new(3.8, 1.2, 3.8),
			pedraEscura,
			Enum.Material.Slate
		)
		decorativo(capitel)
		capitel.Parent = m
		local cristal = esfera(
			"Cristal" .. i,
			Vector3.new(sinal * 8, 16.9, 0),
			Vector3.new(1.6, 1.6, 1.6),
			cor,
			Enum.Material.Neon,
			0.1
		)
		decorativo(cristal)
		cristal.Parent = m
		-- Runa externa em y = 9 e interna em y = 12: leitura de energia subindo.
		local runaExterna = parte(
			"Runa" .. i .. "Externa",
			Vector3.new(sinal * 8 + sinal * 1.55, 9, 0),
			Vector3.new(0.5, 2, 0.5),
			cor,
			Enum.Material.Neon,
			0.2
		)
		decorativo(runaExterna)
		runaExterna.Parent = m
		local runaInterna = parte(
			"Runa" .. i .. "Interna",
			Vector3.new(sinal * 8 - sinal * 1.55, 12, 0),
			Vector3.new(0.5, 2, 0.5),
			cor,
			Enum.Material.Neon,
			0.2
		)
		decorativo(runaInterna)
		runaInterna.Parent = m
	end

	-- Viga principal: colide e é o PrimaryPart do arco.
	local viga = parte("Viga", Vector3.new(0, 17.5, 0), Vector3.new(19, 2.6, 3.4), pedraClara, Enum.Material.Slate)
	viga.Parent = m
	local vigaAlta =
		parte("VigaAlta", Vector3.new(0, 19.4, 0), Vector3.new(16, 1, 2.8), pedraEscura, Enum.Material.Slate)
	decorativo(vigaAlta)
	vigaAlta.Parent = m

	-- Chave central luminosa, girada 45° para ler como losango.
	local chave = parte("Chave", Vector3.new(0, 18.6, 0), Vector3.new(3.4, 1.6, 1.6), cor, Enum.Material.Neon, 0.15)
	chave.CFrame = CFrame.new(chave.Position) * CFrame.Angles(0, 0, math.rad(45))
	decorativo(chave)
	chave.Parent = m

	m.PrimaryPart = viga
	-- Base do bounding box exatamente em `pos`: nada afunda no chão.
	ModelFactory.assentar(m, pos)
	return m
end

-- Raiz rochosa em seis camadas escalonadas: beiral largo sob a ilha, funil até -66.
function ModelFactory.raizRochosa(centro: Vector3, raio: number): Model
	local m = novoModelo("RaizRochosa")
	-- Camada 1 passa da borda da ilha (raio*2.30 > 150) para dar beiral visível.
	local camadas = {
		-- Topo em -1,0 (2 studs abaixo da grama): a rocha não cobre mais o Chao_Z.
		{
			altura = 9,
			diametro = raio * 2.30,
			y = -5.5,
			cor = Color3.fromRGB(104, 100, 116),
			material = Enum.Material.Slate,
		},
		{
			altura = 12,
			diametro = raio * 1.90,
			y = -15,
			cor = Color3.fromRGB(92, 88, 106),
			material = Enum.Material.Slate,
		},
		{
			altura = 12,
			diametro = raio * 1.50,
			y = -27,
			cor = Color3.fromRGB(80, 76, 96),
			material = Enum.Material.Basalt,
		},
		{
			altura = 12,
			diametro = raio * 1.10,
			y = -39,
			cor = Color3.fromRGB(70, 66, 86),
			material = Enum.Material.Basalt,
		},
		{
			altura = 14,
			diametro = raio * 0.70,
			y = -52,
			cor = Color3.fromRGB(60, 56, 76),
			material = Enum.Material.Basalt,
		},
		{
			altura = 16,
			diametro = raio * 0.35,
			y = -66,
			cor = Color3.fromRGB(52, 48, 68),
			material = Enum.Material.Slate,
		},
	}
	for i, c in ipairs(camadas) do
		local rocha = cilindro("Camada" .. i, centro + Vector3.new(0, c.y, 0), c.altura, c.diametro, c.cor, c.material)
		decorativo(rocha)
		-- Só o beiral projeta sombra; as camadas internas ficam leves.
		rocha.CastShadow = i == 1
		rocha.Parent = m
	end

	-- Seis blocos de beiral fora do raio: quebram o anel perfeito do cilindro.
	for i = 1, 6 do
		local angulo = (i - 1) * math.pi / 3 + 0.25
		local pos = centro
			+ Vector3.new(math.cos(angulo) * raio * 1.05, -6 - (i % 3) * 3, math.sin(angulo) * raio * 1.05)
		local bloco = parte(
			"RochaBeiral" .. i,
			pos,
			Vector3.new(10 + (i % 3) * 4, 6 + (i % 2) * 3, 9 + (i % 4) * 3),
			Color3.fromRGB(96, 92, 108),
			Enum.Material.Slate
		)
		bloco.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad((i % 3) * 9), angulo, math.rad((i % 2) * 12 - 6))
		decorativo(bloco)
		bloco.CastShadow = false
		bloco.Parent = m
	end

	-- Seis estalactites finas penduradas na borda da camada 3 (fundo em y = -33).
	local fundoCamada3 = -33
	for i = 1, 6 do
		local angulo = (i - 1) * (math.pi * 2 / 6) + 0.3
		local altura = 5 + (i % 3) * 2
		local diametro = 0.8 + (i % 3) * 0.3
		local pos = centro
			+ Vector3.new(math.cos(angulo) * raio * 0.70, fundoCamada3 - altura * 0.5, math.sin(angulo) * raio * 0.70)
		local estalactite =
			cilindro("Estalactite" .. i, pos, altura, diametro, Color3.fromRGB(72, 68, 88), Enum.Material.Basalt)
		decorativo(estalactite)
		estalactite.CastShadow = false
		estalactite.Parent = m
	end

	-- Três veios de cristal encravados na parede da camada 2, em ângulos variados.
	for i = 1, 3 do
		local angulo = (i - 1) * (math.pi * 2 / 3) + 0.6
		local pos = centro + Vector3.new(math.cos(angulo) * raio * 0.96, -15, math.sin(angulo) * raio * 0.96)
		local veio = parte(
			"VeioCristal" .. i,
			pos,
			Vector3.new(0.5, 6, 0.5),
			Color3.fromRGB(150, 235, 255),
			Enum.Material.Neon,
			0.35
		)
		-- Inclinação varia por veio: leem como fissuras brilhantes na rocha.
		veio.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(i * 14 - 20), angulo, math.rad(12 * i - 16))
		decorativo(veio)
		veio.CastShadow = false
		veio.Parent = m
	end

	m.PrimaryPart = m:FindFirstChild("Camada1") :: Part
	return m
end

-- Joia do rei: núcleo hexagonal alto, 6 pontas em coroa e anel dourado.
-- Base local em y = 0; o chamador assenta no pedestal.
function ModelFactory.cristalRei(): Model
	local m = novoModelo("CristalRei")
	local dourado = Color3.fromRGB(255, 214, 120)
	local nucleo = parte(
		"NucleoRei",
		Vector3.new(0, 4.2, 0),
		Vector3.new(2.6, 7, 2.6),
		Color3.fromRGB(255, 236, 170),
		Enum.Material.Neon,
		0.42
	)
	nucleo.Parent = m
	-- Seis pontas inclinadas para fora, como uma coroa.
	for i = 1, 6 do
		local angulo = (i - 1) * math.pi / 3
		local ponta = parte(
			"Ponta" .. i,
			Vector3.new(math.cos(angulo) * 2.1, 7.4, math.sin(angulo) * 2.1),
			Vector3.new(1, 3.6, 1),
			Color3.fromRGB(255, 226, 150),
			Enum.Material.Neon,
			0.2
		)
		ponta.CFrame = CFrame.new(ponta.Position) * CFrame.Angles(0, -angulo, 0) * CFrame.Angles(math.rad(24), 0, 0)
		ponta.Parent = m
	end
	-- Anel dourado na base do núcleo.
	local anel = cilindro("AnelRei", Vector3.new(0, 1.4, 0), 0.5, 5.2, dourado, Enum.Material.Metal)
	anel.Parent = m
	-- Pedestal ornamentado.
	local base =
		cilindro("PedestalRei", Vector3.new(0, 0.5, 0), 1, 5.6, Color3.fromRGB(198, 190, 178), Enum.Material.Marble)
	base.Parent = m
	local topo = cilindro("PedestalTopo", Vector3.new(0, 1.1, 0), 0.4, 4.6, dourado, Enum.Material.Marble)
	topo.Parent = m
	-- Partículas suaves subindo do núcleo.
	local brilho = Instance.new("ParticleEmitter")
	brilho.Name = "BrilhoRei"
	brilho.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	brilho.Rate = 6
	brilho.Lifetime = NumberRange.new(0.8, 1.6)
	brilho.Speed = NumberRange.new(1.2, 2.4)
	brilho.Size = NumberSequence.new(0.5)
	brilho.Color = ColorSequence.new(dourado)
	brilho.LightEmission = 1
	brilho.Parent = nucleo
	-- (nome próprio evita shadowing do helper `luz` do topo do arquivo)
	local luzRei = Instance.new("PointLight")
	luzRei.Color = dourado
	luzRei.Range = 18
	luzRei.Brightness = 0.8
	luzRei.Parent = nucleo
	m.PrimaryPart = base
	return m
end

-- Forja monumental (~14 studs): forno de pedra com magma, bigorna, martelo etéreo
-- flutuante, carrinho de minério e dois braseiros. Base local em y = 0.
function ModelFactory.forjaDecor(): Model
	local m = novoModelo("ForjaDecor")
	local pedra = Color3.fromRGB(104, 100, 116)
	local pedraEscura = Color3.fromRGB(88, 84, 100)
	local metal = Color3.fromRGB(62, 66, 76)
	local magma = Color3.fromRGB(214, 84, 32)

	-- Estrutura do forno: fundação, corpo alto e coifa de topo.
	local fundacao = parte("Fundacao", Vector3.new(0, 0.6, 0), Vector3.new(10, 1.2, 8), pedra, Enum.Material.Slate)
	decorativo(fundacao)
	fundacao.Parent = m

	-- Corpo é o PrimaryPart e a única peça com colisão.
	local corpo = parte("Corpo", Vector3.new(0, 4.2, 0), Vector3.new(7.5, 6, 6), pedraEscura, Enum.Material.Slate)
	corpo.Parent = m

	local coifa = parte("Coifa", Vector3.new(0, 7.65, 0), Vector3.new(8.4, 0.9, 6.8), pedra, Enum.Material.Slate)
	decorativo(coifa)
	coifa.Parent = m

	-- Boca de magma na face frontal (-Z), emissiva.
	local boca =
		parte("BocaMagma", Vector3.new(0, 3.6, -3.05), Vector3.new(3.2, 2.2, 0.6), magma, Enum.Material.Neon, 0.18)
	decorativo(boca)
	boca.Parent = m

	-- Chaminé lateral alta com topo alargado.
	local chamine =
		cilindro("Chamine", Vector3.new(2.2, 11.4, 1.2), 7, 2.4, Color3.fromRGB(76, 72, 88), Enum.Material.Slate)
	decorativo(chamine)
	chamine.Parent = m
	local topoChamine = cilindro("TopoChamine", Vector3.new(2.2, 15.2, 1.2), 0.9, 3.4, pedra, Enum.Material.Slate)
	decorativo(topoChamine)
	topoChamine.Parent = m

	-- Bigorna à frente (z positivo): base, corpo, topo e chifre cilíndrico no eixo X.
	local bigornaBase =
		parte("Bigorna_Base", Vector3.new(-1.6, 0.45, 4.2), Vector3.new(2.0, 0.9, 1.4), metal, Enum.Material.Metal)
	decorativo(bigornaBase)
	bigornaBase.Parent = m
	local bigornaCorpo =
		parte("Bigorna_Corpo", Vector3.new(-1.6, 1.55, 4.2), Vector3.new(2.6, 1.3, 1.5), metal, Enum.Material.Metal)
	decorativo(bigornaCorpo)
	bigornaCorpo.Parent = m
	local bigornaTopo =
		parte("Bigorna_Topo", Vector3.new(-1.6, 2.5, 4.2), Vector3.new(3.8, 0.55, 1.9), metal, Enum.Material.Metal)
	decorativo(bigornaTopo)
	bigornaTopo.Parent = m
	-- Chifre: Cylinder sem rotação resolve no eixo X (aponta para fora).
	local chifre =
		parte("Bigorna_Chifre", Vector3.new(0.2, 2.5, 4.2), Vector3.new(1.8, 0.75, 0.75), metal, Enum.Material.Metal)
	chifre.Shape = Enum.PartType.Cylinder
	decorativo(chifre)
	chifre.Parent = m

	-- Martelo Etéreo flutuante: cabo inclinado e cabeça neon.
	local cabo = parte(
		"Martelo_Cabo",
		Vector3.new(3.4, 6.4, 3.0),
		Vector3.new(0.45, 4.4, 0.45),
		Color3.fromRGB(92, 64, 44),
		Enum.Material.Wood
	)
	cabo.CFrame = CFrame.new(cabo.Position) * CFrame.Angles(0, 0, math.rad(25))
	decorativo(cabo)
	cabo.Parent = m
	local cabeca = parte(
		"Martelo_Cabeca",
		Vector3.new(3.4, 8.5, 3.0),
		Vector3.new(2.8, 1.1, 1.4),
		Color3.fromRGB(255, 214, 120),
		Enum.Material.Neon,
		0.15
	)
	cabeca:SetAttribute("MarteloEtereo", true)
	decorativo(cabeca)
	cabeca.Parent = m

	-- Carrinho de minério: caixa de madeira, quatro rodas e três pedras brilhantes.
	local caixa = parte(
		"Carrinho_Caixa",
		Vector3.new(-4.4, 1.5, 3.4),
		Vector3.new(2.8, 1.3, 1.8),
		Color3.fromRGB(110, 78, 50),
		Enum.Material.WoodPlanks
	)
	decorativo(caixa)
	caixa.Parent = m
	for i = 1, 4 do
		local dx = if i % 2 == 1 then -1.45 else 1.45
		local dz = if i <= 2 then -0.95 else 0.95
		local roda = parte(
			"Carrinho_Roda" .. i,
			Vector3.new(-4.4 + dx, 0.5, 3.4 + dz),
			Vector3.new(0.35, 1.0, 1.0),
			metal,
			Enum.Material.Metal
		)
		roda.Shape = Enum.PartType.Cylinder
		decorativo(roda)
		roda.Parent = m
	end
	local minerios = {
		Vector3.new(-4.8, 2.35, 3.4),
		Vector3.new(-4.2, 2.3, 3.3),
		Vector3.new(-4.5, 2.4, 3.6),
	}
	for i, pos in ipairs(minerios) do
		local minerio = esfera(
			"Carrinho_Minerio" .. i,
			pos,
			Vector3.new(0.7, 0.7, 0.7),
			Color3.fromRGB(255, 150, 60),
			Enum.Material.Neon
		)
		decorativo(minerio)
		minerio.Parent = m
	end

	-- Dois braseiros atrás: pedra + esfera neon, sem luz própria.
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local braseiro =
			cilindro("Braseiro" .. i, Vector3.new(sinal * 5.0, 1.3, -2.4), 2.6, 0.9, pedra, Enum.Material.Slate)
		decorativo(braseiro)
		braseiro.Parent = m
		local chama = esfera(
			"Chama" .. i,
			Vector3.new(sinal * 5.0, 2.8, -2.4),
			Vector3.new(0.85, 0.85, 0.85),
			Color3.fromRGB(255, 170, 80),
			Enum.Material.Neon
		)
		decorativo(chama)
		chama.Parent = m
	end

	-- Luz única: a boca de magma é a fonte de calor da estação.
	luz(boca, Color3.fromRGB(255, 130, 50), 14, 1.2)

	m.PrimaryPart = corpo
	return m
end

-- Bancada de armeiro (~9 studs): tampo alto, painel de fundo com três picaretas,
-- lâmpada de trabalho e caixote de insumos. Base local em y = 0.
function ModelFactory.bancadaDecor(): Model
	local m = novoModelo("BancadaDecor")
	local madeira = Color3.fromRGB(92, 64, 42)
	local metal = Color3.fromRGB(70, 72, 82)

	local tampo = parte(
		"Tampo",
		Vector3.new(0, 3.0, 0),
		Vector3.new(7.6, 0.6, 3.8),
		Color3.fromRGB(110, 78, 50),
		Enum.Material.WoodPlanks
	)
	tampo.Parent = m

	-- Quatro pernas nos cantos do tampo: 3 studs de altura sob a mesa.
	for i = 1, 4 do
		local sinalX = if i % 2 == 1 then -1 else 1
		local sinalZ = if i <= 2 then -1 else 1
		local perna = parte(
			"Perna" .. i,
			Vector3.new(sinalX * 3.2, 1.5, sinalZ * 1.5),
			Vector3.new(0.6, 3, 0.6),
			madeira,
			Enum.Material.Wood
		)
		perna.Parent = m
	end

	-- Prateleira baixa entre as pernas: guarda insumos sem bloquear a passagem.
	local prateleira =
		parte("Prateleira", Vector3.new(0, 1.4, 0), Vector3.new(6.8, 0.3, 3.4), madeira, Enum.Material.Wood)
	prateleira.Parent = m

	-- Painel de fundo onde as picaretas ficam penduradas.
	local painel = parte(
		"Painel",
		Vector3.new(0, 5.0, -1.9),
		Vector3.new(8, 4.2, 0.4),
		Color3.fromRGB(88, 60, 40),
		Enum.Material.Wood
	)
	painel.Parent = m

	-- Barra metálica horizontal que sustenta as ferramentas.
	local barra = parte("Barra", Vector3.new(0, 4.6, -1.6), Vector3.new(6.4, 0.3, 0.3), metal, Enum.Material.Metal)
	barra.Parent = m

	-- Três picaretas: cabo de madeira e cabeça neon em cor própria.
	local cabecas = {
		Color3.fromRGB(80, 230, 255),
		Color3.fromRGB(255, 150, 70),
		Color3.fromRGB(190, 90, 255),
	}
	for i, corCabeca in ipairs(cabecas) do
		local x = (i - 2) * 2.4
		local cabo = parte(
			"PicaretaCabo" .. i,
			Vector3.new(x, 6.0, -2.2),
			Vector3.new(0.28, 3.0, 0.28),
			Color3.fromRGB(96, 68, 44),
			Enum.Material.Wood
		)
		cabo.Parent = m
		local cabeca = parte(
			"PicaretaCabeca" .. i,
			Vector3.new(x, 7.6, -2.2),
			Vector3.new(2.4, 0.5, 0.6),
			corCabeca,
			Enum.Material.Neon
		)
		cabeca.Parent = m
	end

	-- Lâmpada de trabalho: haste metálica e globo quente com luz pontual.
	local haste =
		parte("LampadaHaste", Vector3.new(3.6, 7.0, 0.8), Vector3.new(0.25, 3.4, 0.25), metal, Enum.Material.Metal)
	haste.Parent = m
	local lampadaLuz = esfera(
		"LampadaLuz",
		Vector3.new(3.6, 8.9, 0.8),
		Vector3.new(0.7, 0.7, 0.7),
		Color3.fromRGB(255, 235, 160),
		Enum.Material.Neon
	)
	lampadaLuz.Parent = m
	luz(lampadaLuz, Color3.fromRGB(255, 230, 150), 12, 1.0)

	-- Caixote de insumos no chão, ao lado da bancada.
	local caixote = parte(
		"Caixote",
		Vector3.new(-3.4, 0.9, 2.4),
		Vector3.new(1.8, 1.8, 1.8),
		Color3.fromRGB(120, 86, 56),
		Enum.Material.WoodPlanks
	)
	caixote.Parent = m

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

-- Altar de rebirth em escadaria (~18 studs): três degraus, plataforma de mármore,
-- obelisco, cristal giratório, feixe vertical, tochas e runas. Base local em y = 0.
function ModelFactory.altarDecor(): Model
	local m = novoModelo("AltarDecor")
	local pedra = Color3.fromRGB(96, 90, 116)
	local pedraClara = Color3.fromRGB(104, 98, 124)
	local marmore = Color3.fromRGB(150, 144, 168)
	local neon = Color3.fromRGB(205, 150, 255)

	-- Degraus sobem 1 stud por nível: o jogador sobe sem pulo.
	local degrau1 = parte("Degrau1", Vector3.new(0, 0.5, 0), Vector3.new(15, 1, 15), pedra, Enum.Material.Slate)
	degrau1.Parent = m
	local degrau2 = parte("Degrau2", Vector3.new(0, 1.5, 0), Vector3.new(12, 1, 12), pedraClara, Enum.Material.Slate)
	degrau2.Parent = m
	local degrau3 = parte("Degrau3", Vector3.new(0, 2.5, 0), Vector3.new(9, 1, 9), pedra, Enum.Material.Slate)
	degrau3.Parent = m
	-- Plataforma: topo em y = 3,4, um degrau de 0,4 acima do Degrau3.
	local plataforma =
		parte("Plataforma", Vector3.new(0, 3.2, 0), Vector3.new(8.4, 0.4, 8.4), marmore, Enum.Material.Marble)
	plataforma.Parent = m

	-- Obelisco: base larga e fuste alto, ambos com colisão.
	local obeliscoBase =
		parte("ObeliscoBase", Vector3.new(0, 4.0, 0), Vector3.new(3.2, 1.2, 3.2), marmore, Enum.Material.Marble)
	obeliscoBase.Parent = m
	local obeliscoFuste =
		parte("ObeliscoFuste", Vector3.new(0, 8.1, 0), Vector3.new(2.2, 7, 2.2), marmore, Enum.Material.Marble)
	obeliscoFuste.Parent = m

	-- Cristal flutuante acima do fuste: o GameServer gira via atributo.
	local cristal =
		parte("Cristal", Vector3.new(0, 13.7, 0), Vector3.new(2.6, 4.2, 2.6), neon, Enum.Material.Neon, 0.35)
	cristal:SetAttribute("Girar", true)
	decorativo(cristal)
	cristal.Parent = m

	-- Feixe vertical quase transparente: lê como coluna de energia, não colide.
	local feixe = parte(
		"Feixe",
		Vector3.new(0, 28, 0),
		Vector3.new(2.4, 26, 2.4),
		Color3.fromRGB(170, 120, 235),
		Enum.Material.Neon,
		0.93
	)
	decorativo(feixe)
	feixe.Parent = m

	-- Quatro tochas nos cantos: haste de pedra + chama neon, sem luz própria.
	for i = 1, 4 do
		local sx = if i % 2 == 1 then -1 else 1
		local sz = if i <= 2 then -1 else 1
		local x, z = sx * 4.0, sz * 4.0
		local haste = cilindro("Tocha" .. i, Vector3.new(x, 3.6, z), 2.2, 0.45, pedra, Enum.Material.Slate)
		decorativo(haste)
		haste.Parent = m
		local chama = esfera(
			"Chama" .. i,
			Vector3.new(x, 4.9, z),
			Vector3.new(0.55, 0.55, 0.55),
			Color3.fromRGB(255, 180, 90),
			Enum.Material.Neon
		)
		decorativo(chama)
		chama.Parent = m
	end

	-- Quatro runas deitadas no piso, raio 5,6 (cantos da plataforma).
	for i = 1, 4 do
		local angulo = math.rad(45 + (i - 1) * 90)
		local runa = parte(
			"Runa" .. i,
			Vector3.new(math.cos(angulo) * 5.6, 3.35, math.sin(angulo) * 5.6),
			Vector3.new(2.4, 0.12, 0.6),
			neon,
			Enum.Material.Neon,
			0.8
		)
		runa.CFrame = CFrame.new(runa.Position) * CFrame.Angles(0, angulo, 0)
		decorativo(runa)
		runa.Parent = m
	end

	-- Uma única luz, no cristal: brilho localizado sem lavar o cenário.
	luz(cristal, Color3.fromRGB(205, 150, 255), 14, 0.9)

	m.PrimaryPart = degrau1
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

-- Obelisco de zona: base, fuste, faixa neon, capitel e cristal giratório no topo.
function ModelFactory.obelisco(pos: Vector3, cor: Color3, rotY: number): Model
	local m = novoModelo("Obelisco")
	local pedra = Color3.fromRGB(132, 128, 148)
	-- Base é o PrimaryPart: pivô na origem local para o PivotTo assentar em y = 0.
	local base = parte("Base", Vector3.new(0, 0.8, 0), Vector3.new(4.4, 1.6, 4.4), pedra, Enum.Material.Slate)
	base.Parent = m
	local fuste = parte("Fuste", Vector3.new(0, 7.3, 0), Vector3.new(3, 11, 3), pedra, Enum.Material.Slate)
	fuste.Parent = m
	local faixa = parte("Faixa", Vector3.new(0, 9.5, 0), Vector3.new(3.4, 0.6, 3.4), cor, Enum.Material.Neon, 0.2)
	faixa.Parent = m
	local capitel = parte("Capitel", Vector3.new(0, 13.4, 0), Vector3.new(2.2, 2.2, 2.2), pedra, Enum.Material.Slate)
	capitel.Parent = m
	local cristal = parte("Cristal", Vector3.new(0, 15.8, 0), Vector3.new(2.0, 3.0, 2.0), cor, Enum.Material.Neon, 0.1)
	cristal:SetAttribute("Girar", true)
	cristal.Parent = m
	luz(cristal, cor, 12, 0.9)
	m.PrimaryPart = base
	ModelFactory.assentar(m, pos, rotY)
	return m
end

return ModelFactory
