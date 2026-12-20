--!strict
-- Fábrica de modelos 3D low-poly: primitivas nativas, sem assets externos.
-- Convenção: modelos são construídos na origem (base em Y=0) e posicionados
-- com :PivotTo(CFrame), mantendo o pivô na base central.
local ModelFactory = {}

-- Cores de assinatura dos extratores vivem em `GameConfig.Gear[tier].Cor`.
local GameConfig = require(script.Parent:WaitForChild("GameConfig"))
-- Modelos 3D do Blender: quando existem em ReplicatedStorage.Assets3D, entram
-- no lugar das primitivas mantendo a caixa, prompts e atributos originais.
local Assets3D = require(script.Parent:WaitForChild("world"):WaitForChild("Assets3D"))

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
	local cf = modelo:GetBoundingBox()
	-- GetBoundingBox herda a rotação do PrimaryPart: em cilindros o eixo Y da caixa
	-- troca com X (santuário: 36,1 em vez de 17,8 → modelo subia 9,2 studs).
	-- Por isso medimos a base em Y pela AABB world-aligned de cada peça.
	local minY = math.huge
	for _, peca in ipairs(modelo:GetDescendants()) do
		if peca:IsA("BasePart") then
			local _, _, _, _, _, _, r10, r11, r12 = peca.CFrame:GetComponents()
			local meia = peca.Size / 2
			local meiaY = math.abs(r10) * meia.X + math.abs(r11) * meia.Y + math.abs(r12) * meia.Z
			minY = math.min(minY, peca.Position.Y - meiaY)
		end
	end
	if minY == math.huge then
		minY = cf.Position.Y
	end
	modelo:PivotTo(modelo:GetPivot() + (pos - Vector3.new(cf.Position.X, minY, cf.Position.Z)))
	if rotY and rotY ~= 0 then
		-- Gira no eixo vertical MUNDO passando pelo pivô: o pivô pode estar
		-- rotacionado (PrimaryPart cilíndrico), e aí seu Y local não é vertical.
		local pivo = modelo:GetPivot()
		modelo:PivotTo(CFrame.new(pivo.Position) * CFrame.Angles(0, rotY, 0) * (pivo - pivo.Position))
	end
	return modelo
end

-- Aglomerado de cristais: base de pedra, seis pontas inclinadas e núcleo neon.
-- Com `asset`, o visual é o modelo 3D rigado da zona e o Núcleo vira o proxy
-- invisível de HP/prompt.
function ModelFactory.cristal(cor: Color3, escala: number, asset: string?): Model
	if asset then
		local visual = Assets3D.clonar(asset)
		if visual then
			local m = novoModelo("CrystalCluster")
			-- Escala 2.6 leva o asset de 2 studs para ~5,2, o volume do cluster antigo.
			local s = escala * 2.6
			visual:ScaleTo(s)
			-- Centraliza a bbox no nó e assenta a base em y=0; o pivô do asset
			-- nem sempre fica no centro, então medimos a caixa real.
			local cfVisual, tam = visual:GetBoundingBox()
			local centroBase = Vector3.new(0, tam.Y * 0.5, 0)
			visual:PivotTo(visual:GetPivot() + (centroBase - cfVisual.Position))
			visual.Parent = m
			for _, peca in ipairs(visual:GetDescendants()) do
				if peca:IsA("BasePart") then
					peca.CanCollide = false
					peca.CanTouch = false
					peca.CanQuery = false
				end
			end
			local nucleo = esfera(
				"Nucleo",
				Vector3.new(0, 2.1 * escala, 0),
				Vector3.new(1.7, 2.3, 1.7) * escala,
				cor,
				Enum.Material.Neon,
				0.5
			)
			nucleo.Transparency = 1
			nucleo.CanCollide = false
			nucleo.CanTouch = true
			nucleo.CanQuery = true
			nucleo.Parent = m
			luz(nucleo, cor, 12, 1.1)
			m.PrimaryPart = nucleo
			return m
		end
	end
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

-- ===== Ovos colecionáveis =====
-- Três identidades (rocha, cristal e cósmico) com o mesmo contrato:
-- pedestal rúnico baixo, base em y = 0, frente +Z e PrimaryPart "Pedestal"
-- (o WorldBuilder ancora placa e prompt nela e mede GetExtentsSize).

-- Pedestal rúnico baixo: base de mármore, tampo e oito runas acesas em volta.
local function pedestalRuna(m: Model, corPedra: Color3, corRuna: Color3): Part
	local base = cilindro("Pedestal", Vector3.new(0, 0.6, 0), 1.2, 7.2, corPedra, Enum.Material.Marble)
	base.Parent = m
	local tampo = cilindro(
		"PedestalTampo",
		Vector3.new(0, 1.32, 0),
		0.28,
		6.6,
		corPedra:Lerp(Color3.fromRGB(255, 255, 255), 0.12),
		Enum.Material.Slate
	)
	decorativo(tampo)
	tampo.Parent = m
	for i = 1, 8 do
		local ang = (i - 1) * math.pi / 4
		local runa = parte(
			"RunaPedestal" .. i,
			Vector3.new(math.cos(ang) * 3.45, 0.62, math.sin(ang) * 3.45),
			Vector3.new(0.62, 0.62, 0.12),
			corRuna,
			Enum.Material.Neon,
			0.15
		)
		-- Face externa do cilindro: o eixo Z da peça aponta para fora.
		runa.CFrame = CFrame.new(runa.Position) * CFrame.Angles(0, math.pi / 2 - ang, 0)
		decorativo(runa)
		runa.Parent = m
	end
	return base
end

-- Ponto e normal na superfície de um elipsoide (casca do ovo).
local function pontoCasca(
	centro: Vector3,
	raioXZ: number,
	meiaAltura: number,
	ang: number,
	yLocal: number
): (Vector3, Vector3)
	local fator = math.sqrt(math.max(0.001, 1 - (yLocal / meiaAltura) ^ 2))
	local normal =
		Vector3.new(math.cos(ang) * fator / raioXZ, yLocal / (meiaAltura ^ 2), math.sin(ang) * fator / raioXZ).Unit
	local pos = centro + Vector3.new(math.cos(ang) * raioXZ * fator, yLocal, math.sin(ang) * raioXZ * fator)
	return pos, normal
end

-- Anel de placas facetadas sobre a casca: cada placa fica tangente à superfície.
local function anelFacetas(
	m: Model,
	prefixo: string,
	centro: Vector3,
	raioXZ: number,
	meiaAltura: number,
	yLocal: number,
	n: number,
	tam: Vector3,
	cor: Color3,
	material: Enum.Material,
	transparencia: number?,
	giro: number?
): ()
	local desloc = giro or 0
	for i = 1, n do
		local ang = (i - 1) * math.pi * 2 / n + desloc
		local pos, normal = pontoCasca(centro, raioXZ, meiaAltura, ang, yLocal)
		local placa = parte(prefixo .. i, pos, tam, cor, material, transparencia)
		-- lookAt alinha o eixo Z (espessura) com a normal: placa colada na casca.
		placa.CFrame = CFrame.lookAt(pos, pos + normal)
		decorativo(placa)
		placa.Parent = m
	end
end

-- Aro de segmentos em torno de um centro inclinado: estático, custo zero por frame.
local function aro(
	m: Model,
	prefixo: string,
	centro: Vector3,
	raio: number,
	inclinacao: number,
	giro: number,
	n: number,
	cor: Color3,
	material: Enum.Material,
	transparencia: number?
): CFrame
	local baseCF = CFrame.new(centro) * CFrame.Angles(inclinacao, giro, 0)
	for i = 1, n do
		local ang = (i - 1) * math.pi * 2 / n
		local seg = parte(prefixo .. i, centro, Vector3.new(0.82, 0.18, 0.18), cor, material, transparencia)
		seg.CFrame = baseCF
			* CFrame.new(math.cos(ang) * raio, 0, math.sin(ang) * raio)
			* CFrame.Angles(0, math.pi / 2 - ang, 0)
		decorativo(seg)
		seg.Parent = m
	end
	return baseCF
end

-- Z1 — Ovo de Pedra: casca oval facetada em quatro camadas rochosas, cinturão
-- de bronze e veios dourados incrustados. 54 peças.
local function ovoPedra(cor: Color3): Model
	local m = novoModelo("Ovo_Pedra")
	local pedestal = pedestalRuna(m, Color3.fromRGB(198, 188, 168), cor)
	local centro = Vector3.new(0, 4.3, 0)
	local raioXZ, meiaAltura = 2.35, 2.9

	local casca = esfera(
		"Casca",
		centro,
		Vector3.new(raioXZ * 2, meiaAltura * 2, raioXZ * 2),
		Color3.fromRGB(120, 116, 110),
		Enum.Material.Slate
	)
	casca.Parent = m

	-- Quatro camadas sobrepostas: rocha clareia de baixo para cima.
	local camadas = {
		{ y = -1.95, tam = Vector3.new(1.9, 1.5, 0.5), cor = Color3.fromRGB(96, 92, 88) },
		{ y = -0.75, tam = Vector3.new(2.0, 1.5, 0.5), cor = Color3.fromRGB(118, 112, 104) },
		{ y = 0.75, tam = Vector3.new(1.9, 1.5, 0.48), cor = Color3.fromRGB(134, 126, 114) },
		{ y = 1.95, tam = Vector3.new(1.7, 1.3, 0.46), cor = Color3.fromRGB(150, 142, 128) },
	}
	for c, camada in ipairs(camadas) do
		anelFacetas(
			m,
			"Rocha" .. c .. "_",
			centro,
			raioXZ,
			meiaAltura,
			camada.y,
			6,
			camada.tam,
			camada.cor,
			Enum.Material.Slate,
			nil,
			(c - 1) * 0.35
		)
	end

	-- Cinturão de bronze no equador, fechado por uma fivela frontal.
	for i = 1, 8 do
		local ang = (i - 1) * math.pi / 4
		local pos, _ = pontoCasca(centro, raioXZ, meiaAltura, ang, 0.1)
		local seg =
			parte("Cinto" .. i, pos, Vector3.new(1.55, 0.55, 0.42), Color3.fromRGB(176, 118, 62), Enum.Material.Metal)
		seg.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.pi / 2 - ang, 0)
		decorativo(seg)
		seg.Parent = m
	end
	local fivela = parte(
		"Fivela",
		centro + Vector3.new(0, 0.1, raioXZ + 0.12),
		Vector3.new(0.9, 0.8, 0.35),
		Color3.fromRGB(214, 168, 84),
		Enum.Material.Metal
	)
	decorativo(fivela)
	fivela.Parent = m

	-- Veios dourados: lascas finas incrustadas, distribuídas sem simetria óbvia.
	for i = 1, 10 do
		local ang = i * 1.27
		local yLocal = -1.4 + ((i * 0.53) % 2.8)
		local pos, normal = pontoCasca(centro, raioXZ, meiaAltura, ang, yLocal)
		local veio =
			parte("Veio" .. i, pos, Vector3.new(0.14, 1.3, 0.14), Color3.fromRGB(238, 196, 92), Enum.Material.Neon, 0.1)
		veio.CFrame = CFrame.lookAt(pos, pos + normal)
		decorativo(veio)
		veio.Parent = m
	end
	luz(fivela, Color3.fromRGB(255, 208, 120), 10, 0.4)

	m.PrimaryPart = pedestal
	m:SetAttribute("Girar", true)
	return m
end

-- Z2 — Ovo Cristalino: casca facetada turquesa, oito pontas prismáticas
-- rompendo a superfície e anel rúnico ciano inclinado (estático). 65 peças.
local function ovoCristalino(cor: Color3): Model
	local m = novoModelo("Ovo_Cristalino")
	local pedestal = pedestalRuna(m, Color3.fromRGB(186, 200, 206), cor)
	local centro = Vector3.new(0, 4.3, 0)
	local raioXZ, meiaAltura = 2.35, 2.9

	-- Núcleo translúcido: vidro escurecido evita o blob branco do bloom.
	local casca = esfera(
		"Casca",
		centro,
		Vector3.new(raioXZ * 2, meiaAltura * 2, raioXZ * 2),
		cor:Lerp(Color3.fromRGB(20, 60, 70), 0.35),
		Enum.Material.Glass,
		0.1
	)
	casca.Reflectance = 0.15
	casca.Parent = m

	local camadas = {
		{ y = -1.85, tam = Vector3.new(1.5, 1.3, 0.42) },
		{ y = -0.4, tam = Vector3.new(1.6, 1.4, 0.44) },
		{ y = 1.15, tam = Vector3.new(1.4, 1.3, 0.42) },
	}
	for c, camada in ipairs(camadas) do
		anelFacetas(
			m,
			"Faceta" .. c .. "_",
			centro,
			raioXZ,
			meiaAltura,
			camada.y,
			8,
			camada.tam,
			cor,
			Enum.Material.Glass,
			0.12,
			(c - 1) * 0.4
		)
	end

	-- Oito pontas prismáticas: prisma + ápice, saindo da casca em ângulos variados.
	for i = 1, 8 do
		local ang = (i - 1) * math.pi * 2 / 8 + 0.2
		local yLocal = -0.3 + (i % 3) * 0.85
		local pos, normal = pontoCasca(centro, raioXZ, meiaAltura, ang, yLocal)
		local alturaPonta = 2.4 + (i % 2) * 0.9
		-- Y local alinhado à normal: o prisma nasce da superfície para fora.
		local cf = CFrame.lookAt(pos, pos + normal) * CFrame.Angles(math.rad(-90), 0, 0)
		local prisma = parte("Ponta" .. i, pos, Vector3.new(0.72, alturaPonta, 0.72), cor, Enum.Material.Neon, 0.1)
		prisma.CFrame = cf * CFrame.new(0, alturaPonta * 0.35, 0)
		decorativo(prisma)
		prisma.Parent = m
		local apice = esfera(
			"Apice" .. i,
			cf * Vector3.new(0, alturaPonta * 0.85, 0),
			Vector3.new(0.4, 0.9, 0.4),
			cor:Lerp(Color3.fromRGB(255, 255, 255), 0.35),
			Enum.Material.Neon,
			0.05
		)
		decorativo(apice)
		apice.Parent = m
	end

	-- Anel rúnico ciano inclinado 18°: estático, sem RunService no servidor.
	local centroAnel = Vector3.new(0, 4.9, 0)
	local inclinacao = math.rad(18)
	local baseCF = aro(m, "AnelRuna", centroAnel, 3.5, inclinacao, 0, 10, cor, Enum.Material.Neon, 0.15)
	for i = 1, 4 do
		local ang = (i - 1) * math.pi / 2
		local runa = esfera(
			"RunaAnel" .. i,
			baseCF * Vector3.new(math.cos(ang) * 3.5, 0, math.sin(ang) * 3.5),
			Vector3.new(0.5, 0.5, 0.5),
			cor:Lerp(Color3.fromRGB(255, 255, 255), 0.3),
			Enum.Material.Neon,
			0.1
		)
		decorativo(runa)
		runa.Parent = m
	end
	luz(casca, cor, 12, 1.0)

	m.PrimaryPart = pedestal
	m:SetAttribute("Girar", true)
	return m
end

-- Z3 — Ovo Cósmico: obsidiana roxa com fissuras estelares magenta, coroa de
-- sete fragmentos flutuantes e dois aros astrolábicos cruzados. 89 peças.
local function ovoCosmico(cor: Color3): Model
	local m = novoModelo("Ovo_Cosmico")
	local pedestal = pedestalRuna(m, Color3.fromRGB(74, 66, 96), cor)
	local centro = Vector3.new(0, 4.3, 0)
	local raioXZ, meiaAltura = 2.3, 2.85
	local dourado = Color3.fromRGB(214, 176, 96)
	local magenta = Color3.fromRGB(232, 96, 208)

	local casca = esfera(
		"Casca",
		centro,
		Vector3.new(raioXZ * 2, meiaAltura * 2, raioXZ * 2),
		Color3.fromRGB(44, 38, 62),
		Enum.Material.Basalt
	)
	casca.Parent = m

	local camadas = {
		{ y = -1.8, tam = Vector3.new(1.8, 1.4, 0.46), cor = Color3.fromRGB(52, 44, 74) },
		{ y = -0.35, tam = Vector3.new(1.9, 1.5, 0.48), cor = Color3.fromRGB(60, 50, 84) },
		{ y = 1.15, tam = Vector3.new(1.7, 1.4, 0.46), cor = Color3.fromRGB(68, 56, 94) },
	}
	for c, camada in ipairs(camadas) do
		anelFacetas(
			m,
			"Obsidiana" .. c .. "_",
			centro,
			raioXZ,
			meiaAltura,
			camada.y,
			8,
			camada.tam,
			camada.cor,
			Enum.Material.Basalt,
			nil,
			(c - 1) * 0.32
		)
	end

	-- Fissuras estelares: catorze lascas magenta finas e levemente inclinadas.
	for i = 1, 14 do
		local ang = i * 0.92
		local yLocal = -1.5 + ((i * 0.41) % 3.0)
		local pos, normal = pontoCasca(centro, raioXZ, meiaAltura, ang, yLocal)
		local fissura = parte("Fissura" .. i, pos, Vector3.new(0.12, 1.1, 0.12), magenta, Enum.Material.Neon, 0.05)
		fissura.CFrame = CFrame.lookAt(pos, pos + normal) * CFrame.Angles(0, 0, math.rad((i % 3) * 9 - 9))
		decorativo(fissura)
		fissura.Parent = m
	end

	-- Dois aros astrolábicos cruzados: o segundo gira 70° e inclina ao contrário.
	aro(m, "AroA_", Vector3.new(0, 5.2, 0), 3.7, math.rad(24), 0, 12, dourado, Enum.Material.Metal)
	aro(m, "AroB_", Vector3.new(0, 5.2, 0), 3.4, math.rad(-30), math.rad(70), 12, dourado, Enum.Material.Metal)
	for i = 1, 2 do
		local eixo = esfera(
			"EixoAro" .. i,
			Vector3.new(0, 5.2, 0),
			Vector3.new(0.55, 0.55, 0.55) * (1.2 - i * 0.2),
			dourado,
			Enum.Material.Metal
		)
		decorativo(eixo)
		eixo.Parent = m
	end

	-- Coroa: sete fragmentos prismáticos flutuando acima, cada um com micro-orbe.
	for i = 1, 7 do
		local ang = (i - 1) * math.pi * 2 / 7
		local raio = 1.5 + (i % 2) * 0.7
		local y = 8.8 + (i % 3) * 0.7
		local pos = Vector3.new(math.cos(ang) * raio, y, math.sin(ang) * raio)
		local fragmento =
			parte("Fragmento" .. i, pos, Vector3.new(0.7, 1.5, 0.7), Color3.fromRGB(72, 58, 104), Enum.Material.Basalt)
		fragmento.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(12), ang, math.rad(18))
		decorativo(fragmento)
		fragmento.Parent = m
		local orbe = esfera(
			"OrbeCoroa" .. i,
			pos + Vector3.new(0, 1.0, 0),
			Vector3.new(0.34, 0.34, 0.34),
			magenta,
			Enum.Material.Neon,
			0.15
		)
		decorativo(orbe)
		orbe.Parent = m
	end

	-- Partículas discretas subindo da casca (Rate baixo: nada de nuvem).
	local brilho = Instance.new("ParticleEmitter")
	brilho.Name = "PoeiraEstelar"
	brilho.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	brilho.Rate = 6
	brilho.Lifetime = NumberRange.new(1.4, 2.4)
	brilho.Speed = NumberRange.new(0.8, 1.8)
	brilho.Size = NumberSequence.new(0.35)
	brilho.Color = ColorSequence.new(magenta)
	brilho.LightEmission = 1
	brilho.Parent = casca
	luz(casca, magenta, 12, 0.9)

	m.PrimaryPart = pedestal
	m:SetAttribute("Girar", true)
	return m
end

-- Despacha a identidade do ovo pelo nome; `cor` é opcional (chamadas antigas ok).
function ModelFactory.ovo(cor: Color3?, nome: string): Model
	local chave = string.lower(nome)
	local modelo: Model
	if string.find(chave, "cristal") then
		modelo = ovoCristalino(cor or Color3.fromRGB(96, 226, 214))
	elseif string.find(chave, "cosm") then
		modelo = ovoCosmico(cor or Color3.fromRGB(168, 96, 232))
	else
		modelo = ovoPedra(cor or Color3.fromRGB(146, 138, 124))
	end

	-- O visual rigado do ovo entra em runtime no PontoOvo. A casca procedural
	-- fica invisível só para manter a caixa da etiqueta e o apoio no pedestal.
	for _, p in ipairs(modelo:GetDescendants()) do
		if
			p:IsA("BasePart")
			and not string.match(p.Name, "^Pedestal")
			and not string.match(p.Name, "^RunaPedestal")
		then
			p.Transparency = 1
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
	end
	local ponto = Instance.new("Part")
	ponto.Name = "PontoOvo"
	ponto.Size = Vector3.new(2, 2, 2)
	ponto.Transparency = 1
	ponto.Anchored = true
	ponto.CanCollide = false
	ponto.CanTouch = false
	ponto.CanQuery = false
	ponto.CFrame = CFrame.new(0, 1.46, 0)
	ponto.Parent = modelo
	return modelo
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
	local aplicado = Assets3D.aplicar(m, "3d_28_ArvoreCristal")
	-- A árvore de cristal é mais volumosa que a procedural: a 100% da caixa ela
	-- engole o hub (a câmera do jogador entrava na copa). 55% mantém a silhueta
	-- com a base no mesmo lugar, descendo metade do encurtamento em Y.
	local visual = aplicado:FindFirstChild("Visual_3d_28_ArvoreCristal")
	if visual and visual:IsA("Model") then
		local _, antes = visual:GetBoundingBox()
		visual:ScaleTo(0.55)
		local _, depois = visual:GetBoundingBox()
		visual:PivotTo(visual:GetPivot() - Vector3.new(0, (antes.Y - depois.Y) * 0.5, 0))
	end
	return aplicado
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

-- Poste de lanterna quente, proporcional ao avatar (~3,7 studs de altura).
function ModelFactory.lanterna(pos: Vector3): Model
	local m = novoModelo("Lanterna")
	local poste = cilindro("Poste", Vector3.new(0, 1.7, 0), 3.4, 0.32, Color3.fromRGB(82, 62, 46), Enum.Material.Wood)
	poste.Parent = m
	local lampada = esfera(
		"Lampada",
		Vector3.new(0, 3.7, 0),
		Vector3.new(0.9, 0.9, 0.9),
		Color3.fromRGB(255, 205, 110),
		Enum.Material.Neon
	)
	lampada.Parent = m
	luz(lampada, Color3.fromRGB(255, 200, 110), 11, 0.9)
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

-- Telhado de duas águas assentado no topo real das paredes (`topoParede`).
-- Devolve a altura da cumeeira para pendurar chaminé sem flutuar.
local function telhadoAguas(m: Model, topoParede: number, largura: number, cor: Color3, material: Enum.Material): number
	local esp, prof, ang = 0.5, 6.8, math.rad(28)
	local meiaAltura = (prof * math.sin(ang) + esp * math.cos(ang)) / 2
	local centroY = topoParede + meiaAltura + 0.05
	local deslocZ = (prof * math.cos(ang)) / 2 - 0.9
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local agua = parte(
			"Telhado" .. i,
			Vector3.new(0, centroY, sinal * deslocZ),
			Vector3.new(largura, esp, prof),
			cor,
			material
		)
		agua.CFrame = CFrame.new(agua.Position) * CFrame.Angles(sinal * ang, 0, 0)
		agua.Parent = m
	end
	local cumeeira =
		parte("Cumeeira", Vector3.new(0, centroY + meiaAltura, 0), Vector3.new(largura + 0.4, 0.6, 0.9), cor, material)
	cumeeira.Parent = m
	return centroY + meiaAltura
end

-- Z1: casa rústica — base de pedra, madeira com enxaimel, telhado terracota e varanda.
local function casaRustica(pos: Vector3, rotY: number): Model
	local m = novoModelo("CasaRustica")
	local pedra = Color3.fromRGB(122, 114, 100)
	local madeira = Color3.fromRGB(134, 94, 60)
	local madeiraEscura = Color3.fromRGB(92, 62, 40)
	local terracota = Color3.fromRGB(176, 90, 58)

	local base = parte("Base", Vector3.new(0, 0.5, 0), Vector3.new(12, 1, 10), pedra, Enum.Material.Slate)
	base.Parent = m

	-- Paredes de madeira: topo real em y = 7, referência do telhado.
	local paredes = parte("Paredes", Vector3.new(0, 4, 0), Vector3.new(11, 6, 9), madeira, Enum.Material.WoodPlanks)
	paredes.Parent = m

	-- Enxaimel: montantes escuros nos cantos e nas faces, sem colidir.
	local montantes = {
		Vector3.new(-5.5, 4, -4.5),
		Vector3.new(5.5, 4, -4.5),
		Vector3.new(-5.5, 4, 4.5),
		Vector3.new(5.5, 4, 4.5),
		Vector3.new(0, 4, -4.53),
		Vector3.new(0, 4, 4.53),
		Vector3.new(-5.53, 4, 0),
		Vector3.new(5.53, 4, 0),
	}
	for i, p in ipairs(montantes) do
		local montante = parte("Montante" .. i, p, Vector3.new(0.45, 6, 0.45), madeiraEscura, Enum.Material.Wood)
		decorativo(montante)
		montante.Parent = m
	end
	-- Travessas horizontais em duas alturas nas faces frontal e traseira.
	for i = 1, 2 do
		local y = if i == 1 then 2.4 else 5.6
		local frente = parte(
			"Travessa" .. i,
			Vector3.new(0, y, -4.53),
			Vector3.new(11.1, 0.35, 0.35),
			madeiraEscura,
			Enum.Material.Wood
		)
		decorativo(frente)
		frente.Parent = m
		local tras = parte(
			"TravessaTras" .. i,
			Vector3.new(0, y, 4.53),
			Vector3.new(11.1, 0.35, 0.35),
			madeiraEscura,
			Enum.Material.Wood
		)
		decorativo(tras)
		tras.Parent = m
	end
	-- Duas escoras diagonais abaixo das janelas: leitura de enxaimel.
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local diagonal = parte(
			"Diagonal" .. i,
			Vector3.new(sinal * 2.6, 2.9, -4.56),
			Vector3.new(0.35, 3.6, 0.3),
			madeiraEscura,
			Enum.Material.Wood
		)
		diagonal.CFrame = CFrame.new(diagonal.Position) * CFrame.Angles(0, 0, math.rad(sinal * 32))
		decorativo(diagonal)
		diagonal.Parent = m
	end

	local porta = parte(
		"Porta",
		Vector3.new(0, 2.3, -4.56),
		Vector3.new(2.6, 4.6, 0.3),
		Color3.fromRGB(72, 48, 30),
		Enum.Material.Wood
	)
	decorativo(porta)
	porta.Parent = m
	local batente =
		parte("Batente", Vector3.new(0, 4.75, -4.54), Vector3.new(3.4, 0.5, 0.5), madeiraEscura, Enum.Material.Wood)
	decorativo(batente)
	batente.Parent = m
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local janela = parte(
			"Janela" .. i,
			Vector3.new(sinal * 3.5, 5.0, -4.56),
			Vector3.new(1.9, 1.9, 0.3),
			Color3.fromRGB(255, 218, 150),
			Enum.Material.Neon,
			0.2
		)
		decorativo(janela)
		janela.Parent = m
		luz(janela, Color3.fromRGB(255, 200, 130), 8, 0.5)
	end

	-- Telhado de duas águas: nasce em y = 7 (topo das paredes), sem travessia.
	local topoCumeeira = telhadoAguas(m, 7, 12.6, terracota, Enum.Material.Slate)
	-- Chaminé de tijolo atravessando a água direita e vencendo a cumeeira.
	local chamine = parte(
		"Chamine",
		Vector3.new(3.8, topoCumeeira - 1.2, 1.4),
		Vector3.new(1.2, 4.6, 1.2),
		Color3.fromRGB(126, 82, 66),
		Enum.Material.Brick
	)
	chamine.Parent = m
	local topoChamine = parte(
		"TopoChamine",
		Vector3.new(3.8, topoCumeeira + 1.2, 1.4),
		Vector3.new(1.6, 0.5, 1.6),
		Color3.fromRGB(84, 76, 70),
		Enum.Material.Slate
	)
	decorativo(topoChamine)
	topoChamine.Parent = m

	-- Varanda frontal: deck, dois postes e toldo de uma água.
	local deck = parte(
		"VarandaDeck",
		Vector3.new(0, 0.4, -6.5),
		Vector3.new(9, 0.8, 3.4),
		Color3.fromRGB(120, 86, 56),
		Enum.Material.WoodPlanks
	)
	deck.Parent = m
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local poste = parte(
			"VarandaPoste" .. i,
			Vector3.new(sinal * 3.9, 3.1, -7.6),
			Vector3.new(0.55, 5.4, 0.55),
			madeiraEscura,
			Enum.Material.Wood
		)
		poste.Parent = m
		local beiral = parte(
			"VarandaBeiral" .. i,
			Vector3.new(sinal * 3.9, 5.9, -7.6),
			Vector3.new(0.3, 0.3, 2.6),
			madeiraEscura,
			Enum.Material.Wood
		)
		decorativo(beiral)
		beiral.Parent = m
	end
	local toldo =
		parte("VarandaToldo", Vector3.new(0, 6.2, -6.7), Vector3.new(9.6, 0.35, 4.0), terracota, Enum.Material.Slate)
	toldo.CFrame = CFrame.new(toldo.Position) * CFrame.Angles(math.rad(10), 0, 0)
	decorativo(toldo)
	toldo.Parent = m

	m.PrimaryPart = base
	ModelFactory.assentar(m, pos, rotY)
	return m
end

-- Z2: casa arcana — pedra clara com veios turquesa, arco rúnico e telhado cônico.
local function casaArcana(pos: Vector3, rotY: number): Model
	local m = novoModelo("CasaArcana")
	local pedraClara = Color3.fromRGB(198, 202, 210)
	local pedraRuna = Color3.fromRGB(174, 182, 196)
	local turquesa = Color3.fromRGB(96, 226, 214)
	local azulTelha = Color3.fromRGB(66, 146, 172)

	local base = parte("Base", Vector3.new(0, 0.5, 0), Vector3.new(11.5, 1, 11.5), pedraRuna, Enum.Material.Slate)
	base.Parent = m
	local paredes = parte("Paredes", Vector3.new(0, 4, 0), Vector3.new(10, 6, 10), pedraClara, Enum.Material.Marble)
	paredes.Parent = m

	-- Veios de energia: tiras Neon finas nas quatro faces (parede lisa por baixo).
	local veios = {
		Vector3.new(-3.2, 4.0, -5.03),
		Vector3.new(2.4, 4.4, -5.03),
		Vector3.new(-4.2, 4.2, 5.03),
		Vector3.new(3.1, 3.8, 5.03),
		Vector3.new(-5.03, 4.1, -2.6),
		Vector3.new(5.03, 4.5, 2.2),
	}
	for i, p in ipairs(veios) do
		local tam = Vector3.new(0.28, 4.6, 0.12)
		if i > 4 then
			tam = Vector3.new(0.12, 4.6, 0.28)
		end
		local veio = parte("Veio" .. i, p, tam, turquesa, Enum.Material.Neon, 0.3)
		decorativo(veio)
		veio.Parent = m
	end

	-- Arco frontal em três peças: dois ombros de pedra e lintel com runa.
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local ombro = parte(
			"ArcoOmbro" .. i,
			Vector3.new(sinal * 1.9, 2.0, -5.02),
			Vector3.new(0.8, 4.0, 0.4),
			pedraRuna,
			Enum.Material.Slate
		)
		decorativo(ombro)
		ombro.Parent = m
	end
	local arcoTopo =
		parte("ArcoTopo", Vector3.new(0, 4.3, -5.02), Vector3.new(4.8, 0.8, 0.45), pedraRuna, Enum.Material.Slate)
	decorativo(arcoTopo)
	arcoTopo.Parent = m
	local runaArco =
		parte("RunaArco", Vector3.new(0, 5.2, -5.05), Vector3.new(5.0, 0.35, 0.2), turquesa, Enum.Material.Neon, 0.15)
	decorativo(runaArco)
	runaArco.Parent = m
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local janela = parte(
			"Janela" .. i,
			Vector3.new(sinal * 3.4, 5.4, -5.02),
			Vector3.new(1.5, 2.0, 0.2),
			Color3.fromRGB(140, 226, 236),
			Enum.Material.Glass,
			0.35
		)
		decorativo(janela)
		janela.Parent = m
	end

	-- Telhado cônico em quatro anéis: a base (14,6) cobre a diagonal das paredes.
	local aneis = {
		{ y = 8.1, altura = 2.2, diametro = 14.6 },
		{ y = 10.1, altura = 1.8, diametro = 10.8 },
		{ y = 11.7, altura = 1.4, diametro = 7.0 },
		{ y = 12.9, altura = 1.0, diametro = 3.4 },
	}
	for i, a in ipairs(aneis) do
		local anel =
			cilindro("Telhado" .. i, Vector3.new(0, a.y, 0), a.altura, a.diametro, azulTelha, Enum.Material.Slate)
		anel.Parent = m
	end
	local orbe =
		esfera("OrbeTopo", Vector3.new(0, 13.9, 0), Vector3.new(1.1, 1.1, 1.1), turquesa, Enum.Material.Neon, 0.1)
	decorativo(orbe)
	orbe.Parent = m

	-- Dois cristais pequenos ladeando a porta, apoiados sobre a base.
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local cristal = parte(
			"Cristal" .. i,
			Vector3.new(sinal * 5.5, 2.0, -4.6),
			Vector3.new(0.8, 2.2, 0.8),
			turquesa,
			Enum.Material.Neon,
			0.15
		)
		cristal.CFrame = CFrame.new(cristal.Position) * CFrame.Angles(0, 0, math.rad(sinal * 8))
		decorativo(cristal)
		cristal.Parent = m
	end
	luz(orbe, turquesa, 12, 0.8)

	m.PrimaryPart = base
	ModelFactory.assentar(m, pos, rotY)
	return m
end

-- Z3: casa cósmica — obsidiana, telhado escalonado roxo/dourado e pináculo rúnico.
local function casaCosmica(pos: Vector3, rotY: number): Model
	local m = novoModelo("CasaCosmica")
	local obsidiana = Color3.fromRGB(38, 34, 50)
	local obsidianaClara = Color3.fromRGB(56, 48, 72)
	local roxo = Color3.fromRGB(104, 70, 158)
	local dourado = Color3.fromRGB(214, 176, 96)

	local base =
		parte("Base", Vector3.new(0, 0.5, 0), Vector3.new(12, 1, 10), Color3.fromRGB(32, 28, 42), Enum.Material.Slate)
	base.Parent = m
	local paredes = parte("Paredes", Vector3.new(0, 4, 0), Vector3.new(11, 6, 9), obsidiana, Enum.Material.Basalt)
	paredes.Parent = m

	-- Faixas douradas nos cantos: marcam a silhueta escura sem colidir.
	local cantos = {
		Vector3.new(-5.5, 4, -4.5),
		Vector3.new(5.5, 4, -4.5),
		Vector3.new(-5.5, 4, 4.5),
		Vector3.new(5.5, 4, 4.5),
	}
	for i, c in ipairs(cantos) do
		local faixa = parte("CantoDourado" .. i, c, Vector3.new(0.35, 6.2, 0.35), dourado, Enum.Material.Metal)
		decorativo(faixa)
		faixa.Parent = m
	end
	local porta =
		parte("Porta", Vector3.new(0, 2.3, -4.56), Vector3.new(2.6, 4.6, 0.3), obsidianaClara, Enum.Material.Metal)
	decorativo(porta)
	porta.Parent = m
	local runaPorta =
		parte("RunaPorta", Vector3.new(0, 2.6, -4.72), Vector3.new(0.35, 3.4, 0.12), roxo, Enum.Material.Neon, 0.2)
	decorativo(runaPorta)
	runaPorta.Parent = m
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local janela = parte(
			"Janela" .. i,
			Vector3.new(sinal * 3.4, 5.2, -4.56),
			Vector3.new(1.2, 2.4, 0.25),
			roxo,
			Enum.Material.Neon,
			0.35
		)
		decorativo(janela)
		janela.Parent = m
	end

	-- Telhado escalonado: três lajes contíguas a partir de y = 7 (topo das paredes).
	local lajes = {
		{ y = 7.5, tam = Vector3.new(12.4, 1, 10.4) },
		{ y = 8.5, tam = Vector3.new(9.6, 1, 8.0) },
		{ y = 9.5, tam = Vector3.new(6.6, 1, 5.4) },
	}
	for i, l in ipairs(lajes) do
		local laje = parte("Laje" .. i, Vector3.new(0, l.y, 0), l.tam, roxo, Enum.Material.Slate)
		laje.Parent = m
		local borda = parte(
			"BordaDourada" .. i,
			Vector3.new(0, l.y + 0.5, 0),
			Vector3.new(l.tam.X + 0.4, 0.18, l.tam.Z + 0.4),
			dourado,
			Enum.Material.Metal
		)
		decorativo(borda)
		borda.Parent = m
	end

	-- Pináculo: base dourada, fuste escuro, ponta neon e runa orbitando.
	local pinaculoBase =
		parte("PinaculoBase", Vector3.new(0, 10.5, 0), Vector3.new(2.4, 1, 2.4), dourado, Enum.Material.Metal)
	decorativo(pinaculoBase)
	pinaculoBase.Parent = m
	local fuste = cilindro("Pinaculo", Vector3.new(0, 13.6, 0), 5.4, 0.9, obsidianaClara, Enum.Material.Basalt)
	decorativo(fuste)
	fuste.Parent = m
	local ponta =
		esfera("PinaculoPonta", Vector3.new(0, 16.6, 0), Vector3.new(1.1, 1.4, 1.1), roxo, Enum.Material.Neon, 0.1)
	decorativo(ponta)
	ponta.Parent = m

	local ancoraOrbita = Instance.new("Attachment")
	ancoraOrbita.Name = "Orbita"
	ancoraOrbita.Position = Vector3.new(0, 2.4, 0)
	ancoraOrbita.Parent = fuste
	local runa =
		parte("RunaOrbita", Vector3.new(1.7, 15.6, 0), Vector3.new(0.5, 0.5, 0.5), dourado, Enum.Material.Neon, 0.05)
	decorativo(runa)
	runa.Parent = m
	local orbita = Instance.new("ParticleEmitter")
	orbita.Name = "OrbitaEterea"
	orbita.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	orbita.Rate = 14
	orbita.Lifetime = NumberRange.new(1.2, 2.0)
	orbita.Speed = NumberRange.new(2.2, 3.4)
	orbita.Size = NumberSequence.new(0.45)
	orbita.Color = ColorSequence.new(dourado)
	orbita.LightEmission = 1
	orbita.Parent = ancoraOrbita

	-- Quatro pilaretes dourados nos cantos da base.
	for i = 1, 4 do
		local sx = if i % 2 == 1 then -1 else 1
		local sz = if i <= 2 then -1 else 1
		local pilarete = parte(
			"Pilarete" .. i,
			Vector3.new(sx * 5.6, 2.0, sz * 4.6),
			Vector3.new(0.8, 3.0, 0.8),
			dourado,
			Enum.Material.Metal
		)
		decorativo(pilarete)
		pilarete.Parent = m
	end

	luz(ponta, roxo, 12, 0.8)

	m.PrimaryPart = base
	ModelFactory.assentar(m, pos, rotY)
	return m
end

-- Três identidades arquitetônicas por zona; tema desconhecido cai no rústico.
function ModelFactory.casaTematica(pos: Vector3, rotY: number, tema: string): Model
	if tema == "arcano" then
		return casaArcana(pos, rotY)
	elseif tema == "cosmico" then
		return casaCosmica(pos, rotY)
	end
	return casaRustica(pos, rotY)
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
	return Assets3D.aplicar(m, "3d_23_Portal")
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
	-- Núcleo em Glass roxo saturado: Neon puro gerava bloom branco e apagava o cristal.
	-- Escolha de cor: roxo (150, 60, 220) contrasta com o dourado da coroa e do anel,
	-- lendo como "cristal do rei" em vez de bloco pálido. O Reflexo 0,15 evita o
	-- aspecto lavado que o Glass puro provoca.
	-- Centro em 5,7 com altura 7 => fundo em 2,2: fica 2,2 acima do topo do pedestal
	-- do santuário (base local 0 = AncoraCristal) e 8,1 abaixo do pináculo da cúpula.
	local roxoRei = Color3.fromRGB(150, 60, 220)
	local nucleo = parte(
		"NucleoRei",
		Vector3.new(0, 5.7, 0),
		Vector3.new(2.6, 7, 2.6),
		roxoRei,
		Enum.Material.Glass,
		0.25 -- vidro translúcido: lê como cristal, não como lâmpada
	)
	nucleo.Reflectance = 0.2 -- reflexo contido: tira o aspecto de peça roxa chapada
	nucleo.Parent = m
	-- Seis pontas inclinadas para fora, como uma coroa.
	for i = 1, 6 do
		local angulo = (i - 1) * math.pi / 3
		local ponta = parte(
			"Ponta" .. i,
			-- Coroa acompanha o novo topo do núcleo (9,2): centro 8,9.
			Vector3.new(math.cos(angulo) * 2.1, 8.9, math.sin(angulo) * 2.1),
			Vector3.new(1, 3.6, 1),
			Color3.fromRGB(255, 215, 90), -- dourado complementar ao roxo
			Enum.Material.Neon,
			0.05 -- quase opaco: emissivo define a silhueta da coroa
		)
		ponta.CFrame = CFrame.new(ponta.Position) * CFrame.Angles(0, -angulo, 0) * CFrame.Angles(math.rad(24), 0, 0)
		ponta.Parent = m
	end
	-- Anel dourado rente ao pedestal do santuário (base local em y = 0).
	local anel = cilindro("AnelRei", Vector3.new(0, 0.25, 0), 0.5, 5.2, dourado, Enum.Material.Metal)
	anel.Reflectance = 0.3 -- metal polido: reflete o ponto de luz do núcleo
	anel.Parent = m
	-- Haste curta ligando o anel ao núcleo flutuante (0,5 até 2,2).
	local haste = parte("HasteRei", Vector3.new(0, 1.35, 0), Vector3.new(0.6, 1.7, 0.6), dourado, Enum.Material.Metal)
	haste.Parent = m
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
	luzRei.Color = roxoRei -- mesma cor do núcleo: luz coesa, sem halo branco
	luzRei.Range = 12 -- ≤12: brilho contido dentro do santuário
	luzRei.Brightness = 0.6 -- 0,6: realça o roxo sem estourar o interior
	luzRei.Parent = nucleo
	m.PrimaryPart = anel
	return Assets3D.aplicar(m, "3d_09_CristalCosmicoObsidiana")
end

-- Forja Arcana (~15 studs): base rúnica octogonal em dois níveis, fornalha
-- abobadada com grade, núcleo incandescente, bigorna, fole e chaminé octogonal.
-- Pivô na base (y = 0) e frente de uso em +Z. `cor` pinta runas e energia.
function ModelFactory.forjaDecor(cor: Color3?): Model
	local m = novoModelo("ForjaDecor")
	local pedra = Color3.fromRGB(96, 92, 108)
	local pedraEscura = Color3.fromRGB(74, 70, 86)
	local metal = Color3.fromRGB(58, 62, 74)
	local bronze = Color3.fromRGB(176, 118, 62)
	local magma = Color3.fromRGB(226, 96, 40)
	local corRuna = cor or Color3.fromRGB(120, 220, 255)

	-- Base chanfrada: 8 painéis tangentes por nível formam o octógono.
	for nivel = 1, 2 do
		local raio = if nivel == 1 then 5.0 else 4.3
		local altura = if nivel == 1 then 0.45 else 1.35
		local largura = if nivel == 1 then 4.1 else 3.5
		for i = 1, 8 do
			local ang = (i - 1) * math.pi / 4
			local painel = parte(
				"Base" .. nivel .. "_" .. i,
				Vector3.new(math.cos(ang) * raio, altura, math.sin(ang) * raio),
				Vector3.new(largura, 0.9, 0.9),
				if nivel == 1 then pedra else pedraEscura,
				Enum.Material.Slate
			)
			painel.CFrame = CFrame.new(painel.Position) * CFrame.Angles(0, math.pi / 2 - ang, 0)
			decorativo(painel)
			painel.Parent = m
		end
	end

	-- Tampo central sem rotação: PrimaryPart com AABB vertical confiável.
	local tampoBase =
		parte("TampoBase", Vector3.new(0, 1.95, 0), Vector3.new(7.4, 0.35, 7.4), pedra, Enum.Material.Slate)
	decorativo(tampoBase)
	tampoBase.Parent = m

	-- Runas acesas na face externa do primeiro nível.
	for i = 1, 4 do
		local ang = (i - 1) * math.pi / 2
		local runa = parte(
			"Runa" .. i,
			Vector3.new(math.cos(ang) * 5.5, 0.5, math.sin(ang) * 5.5),
			Vector3.new(1.3, 0.45, 0.12),
			corRuna,
			Enum.Material.Neon,
			0.1
		)
		runa.CFrame = CFrame.new(runa.Position) * CFrame.Angles(0, math.pi / 2 - ang, 0)
		decorativo(runa)
		runa.Parent = m
	end

	-- Fornalha: corpo cilíndrico, cúpula abobadada e arco frontal em pedra.
	local corpo = cilindro("Corpo", Vector3.new(0, 4.3, 0), 4.2, 6.2, pedraEscura, Enum.Material.Slate)
	corpo.Parent = m
	local abobada = esfera("Abobada", Vector3.new(0, 6.5, 0), Vector3.new(6.2, 4.2, 6.2), pedra, Enum.Material.Slate)
	decorativo(abobada)
	abobada.Parent = m
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local arco = parte(
			"Arco" .. i,
			Vector3.new(sinal * 1.7, 4.3, 3.15),
			Vector3.new(0.55, 3.4, 0.55),
			pedra,
			Enum.Material.Slate
		)
		decorativo(arco)
		arco.Parent = m
	end
	local lintel = parte("Lintel", Vector3.new(0, 6.0, 3.15), Vector3.new(3.9, 0.55, 0.55), pedra, Enum.Material.Slate)
	decorativo(lintel)
	lintel.Parent = m

	-- Grade metálica na boca frontal (+Z), sobre o núcleo incandescente.
	for i = 1, 5 do
		local barra = parte(
			"Grade" .. i,
			Vector3.new((i - 3) * 0.62, 4.3, 3.2),
			Vector3.new(0.16, 2.9, 0.22),
			metal,
			Enum.Material.Metal
		)
		decorativo(barra)
		barra.Parent = m
	end
	for i = 1, 2 do
		local travessa = parte(
			"Travessa" .. i,
			Vector3.new(0, 3.2 + (i - 1) * 2.2, 3.2),
			Vector3.new(3.0, 0.16, 0.22),
			metal,
			Enum.Material.Metal
		)
		decorativo(travessa)
		travessa.Parent = m
	end

	-- Núcleo: esfera neon na boca, luz quente e brasas subindo.
	local nucleo =
		esfera("NucleoForja", Vector3.new(0, 4.2, 2.6), Vector3.new(2.4, 2.4, 2.4), magma, Enum.Material.Neon, 0.05)
	decorativo(nucleo)
	nucleo.Parent = m
	luz(nucleo, Color3.fromRGB(255, 132, 52), 14, 1.2)
	local brasas = Instance.new("ParticleEmitter")
	brasas.Name = "Brasas"
	brasas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	brasas.Rate = 18
	brasas.Lifetime = NumberRange.new(0.5, 1.2)
	brasas.Speed = NumberRange.new(2, 4)
	brasas.SpreadAngle = Vector2.new(18, 18)
	brasas.Size = NumberSequence.new(0.35)
	brasas.Color = ColorSequence.new(magma)
	brasas.LightEmission = 1
	brasas.Parent = nucleo

	-- Bigorna detalhada à frente (+Z), apoiada no piso à frente da base.
	local bigornaX = 1.0
	local bigornaZ = 5.9
	local bigornaBase = parte(
		"BigornaBase",
		Vector3.new(bigornaX, 0.35, bigornaZ),
		Vector3.new(1.6, 0.7, 1.2),
		metal,
		Enum.Material.Metal
	)
	decorativo(bigornaBase)
	bigornaBase.Parent = m
	local bigornaCintura = parte(
		"BigornaCintura",
		Vector3.new(bigornaX, 1.05, bigornaZ),
		Vector3.new(1.0, 0.8, 0.9),
		metal,
		Enum.Material.Metal
	)
	decorativo(bigornaCintura)
	bigornaCintura.Parent = m
	local bigornaFace = parte(
		"BigornaFace",
		Vector3.new(bigornaX, 1.75, bigornaZ),
		Vector3.new(2.6, 0.6, 1.4),
		metal,
		Enum.Material.Metal
	)
	bigornaFace.Parent = m
	local chifre = parte(
		"BigornaChifre",
		Vector3.new(bigornaX + 1.5, 1.75, bigornaZ),
		Vector3.new(1.5, 0.6, 0.6),
		metal,
		Enum.Material.Metal
	)
	chifre.Shape = Enum.PartType.Cylinder
	decorativo(chifre)
	chifre.Parent = m
	local bigornaLingote = parte(
		"BigornaLingote",
		Vector3.new(bigornaX - 0.4, 2.12, bigornaZ),
		Vector3.new(0.8, 0.2, 0.5),
		Color3.fromRGB(255, 172, 78),
		Enum.Material.Neon,
		0.05
	)
	bigornaLingote.CFrame = CFrame.new(bigornaLingote.Position) * CFrame.Angles(0, math.rad(8), 0)
	decorativo(bigornaLingote)
	bigornaLingote.Parent = m

	-- Fole em bronze no flanco esquerdo, fora da base: base, corpo, bocal e alavanca.
	local foleX = -5.95
	local foleZ = 0.3
	local foleBase =
		parte("FoleBase", Vector3.new(foleX, 0.2, foleZ), Vector3.new(1.6, 0.4, 2.6), bronze, Enum.Material.Metal)
	decorativo(foleBase)
	foleBase.Parent = m
	local foleCorpo =
		parte("FoleCorpo", Vector3.new(foleX, 1.2, foleZ), Vector3.new(1.2, 1.2, 2.2), bronze, Enum.Material.Metal)
	decorativo(foleCorpo)
	foleCorpo.Parent = m
	-- Bocal no eixo X: atravessa a parede da base e entra na fornalha.
	local bocal = cilindro("FoleBocal", Vector3.new(foleX + 1.45, 1.3, foleZ), 2.8, 0.36, bronze, Enum.Material.Metal)
	decorativo(bocal)
	bocal.Parent = m
	local alavanca = parte(
		"FoleAlavanca",
		Vector3.new(foleX, 2.5, foleZ + 0.7),
		Vector3.new(0.24, 2.6, 0.24),
		metal,
		Enum.Material.Metal
	)
	alavanca.CFrame = CFrame.new(alavanca.Position) * CFrame.Angles(math.rad(30), 0, 0)
	decorativo(alavanca)
	alavanca.Parent = m

	-- Chaminé octogonal segmentada: dois anéis de painéis e dois anéis neon.
	local chamineX, chamineZ = 2.4, -1.6
	for seg = 1, 2 do
		local centroY = 6.4 + (seg - 0.5) * 4.0
		for i = 1, 8 do
			local ang = (i - 1) * math.pi / 4
			local painel = parte(
				"Chamine" .. seg .. "_" .. i,
				Vector3.new(chamineX + math.cos(ang) * 1.5, centroY, chamineZ + math.sin(ang) * 1.5),
				Vector3.new(1.3, 3.9, 0.45),
				if seg == 1 then pedra else pedraEscura,
				Enum.Material.Slate
			)
			painel.CFrame = CFrame.new(painel.Position) * CFrame.Angles(0, math.pi / 2 - ang, 0)
			decorativo(painel)
			painel.Parent = m
		end
	end
	for anel = 1, 2 do
		local y = if anel == 1 then 10.4 else 14.4
		for i = 1, 8 do
			local ang = (i - 1) * math.pi / 4
			local energia = parte(
				"AnelEnergia" .. anel .. "_" .. i,
				Vector3.new(chamineX + math.cos(ang) * 1.62, y, chamineZ + math.sin(ang) * 1.62),
				Vector3.new(1.35, 0.22, 0.5),
				corRuna,
				Enum.Material.Neon,
				0.15
			)
			energia.CFrame = CFrame.new(energia.Position) * CFrame.Angles(0, math.pi / 2 - ang, 0)
			decorativo(energia)
			energia.Parent = m
		end
	end
	local topoChamine =
		cilindro("TopoChamine", Vector3.new(chamineX, 14.7, chamineZ), 0.6, 3.2, pedra, Enum.Material.Slate)
	decorativo(topoChamine)
	topoChamine.Parent = m
	-- Fumaça contida: Rate baixo evita nuvem branca sobre a ilha.
	local fumaca = Instance.new("ParticleEmitter")
	fumaca.Name = "Fumaca"
	fumaca.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fumaca.Rate = 9
	fumaca.Lifetime = NumberRange.new(1.4, 2.6)
	fumaca.Speed = NumberRange.new(2.5, 4.5)
	fumaca.SpreadAngle = Vector2.new(12, 12)
	fumaca.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.4) })
	fumaca.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	fumaca.Color = ColorSequence.new(Color3.fromRGB(150, 140, 150))
	fumaca.Parent = topoChamine

	m.PrimaryPart = tampoBase
	return Assets3D.aplicar(m, "3d_02_ForjaArcana")
end

-- Bancada de Artífice (~7 studs): tampo rúnico rente ao chão, painel com tubos
-- de energia e cristais, suporte holográfico com anel inclinado e mini-extrator.
-- Pivô na base (y = 0) e frente de uso em +Z. `cor` pinta runas e energia.
function ModelFactory.bancadaDecor(cor: Color3?): Model
	local m = novoModelo("BancadaDecor")
	local pedra = Color3.fromRGB(92, 96, 112)
	local pedraEscura = Color3.fromRGB(66, 70, 86)
	local metal = Color3.fromRGB(58, 62, 74)
	local bronze = Color3.fromRGB(170, 128, 70)
	local energia = cor or Color3.fromRGB(110, 225, 255)

	-- Tampo octogonal rente ao chão: 8 painéis + laje central (PrimaryPart).
	for i = 1, 8 do
		local ang = (i - 1) * math.pi / 4
		local painel = parte(
			"Tampo" .. i,
			Vector3.new(math.cos(ang) * 3.1, 0.45, math.sin(ang) * 3.1),
			Vector3.new(2.6, 0.9, 0.7),
			pedraEscura,
			Enum.Material.Slate
		)
		painel.CFrame = CFrame.new(painel.Position) * CFrame.Angles(0, math.pi / 2 - ang, 0)
		decorativo(painel)
		painel.Parent = m
	end
	local tampo =
		parte("TampoCentral", Vector3.new(0, 0.95, 0), Vector3.new(5.4, 0.25, 5.4), pedra, Enum.Material.Slate)
	tampo.Parent = m

	-- Runas gravadas no tampo, uma por aresta do octógono.
	for i = 1, 8 do
		local ang = (i - 1) * math.pi / 4
		local runa = parte(
			"RunaTampo" .. i,
			Vector3.new(math.cos(ang) * 2.1, 1.09, math.sin(ang) * 2.1),
			Vector3.new(1.0, 0.05, 0.16),
			energia,
			Enum.Material.Neon,
			0.1
		)
		runa.CFrame = CFrame.new(runa.Position) * CFrame.Angles(0, math.pi / 2 - ang, 0)
		decorativo(runa)
		runa.Parent = m
	end

	-- Painel vertical de fundo (-Z): plinto, chapa e dois tubos de energia.
	local plinto =
		parte("Plinto", Vector3.new(0, 0.2, -2.5), Vector3.new(5.2, 0.4, 0.8), pedraEscura, Enum.Material.Slate)
	decorativo(plinto)
	plinto.Parent = m
	local painel = parte("Painel", Vector3.new(0, 2.3, -2.5), Vector3.new(4.8, 3.8, 0.35), pedra, Enum.Material.Slate)
	painel.Parent = m
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local tubo =
			cilindro("Tubo" .. i, Vector3.new(sinal * 1.5, 2.5, -2.2), 3.0, 0.42, energia, Enum.Material.Neon, 0.15)
		decorativo(tubo)
		tubo.Parent = m
	end

	-- Três cristais no topo do painel, inclinados como uma coroa.
	for i = 1, 3 do
		local cristal = parte(
			"Cristal" .. i,
			Vector3.new((i - 2) * 1.4, 4.7, -2.5),
			Vector3.new(0.55, 1.3, 0.55),
			energia,
			Enum.Material.Glass,
			0.2
		)
		cristal.CFrame = CFrame.new(cristal.Position) * CFrame.Angles(0, math.rad(i * 25), math.rad(8))
		decorativo(cristal)
		cristal.Parent = m
	end

	-- Suporte holográfico central: coluna, base, anel inclinado e emissor.
	local coluna = cilindro("ColunaHolo", Vector3.new(0, 1.6, 0.7), 1.4, 0.55, metal, Enum.Material.Metal)
	decorativo(coluna)
	coluna.Parent = m
	local baseHolo = cilindro("BaseHolo", Vector3.new(0, 2.35, 0.7), 0.3, 2.0, bronze, Enum.Material.Metal)
	decorativo(baseHolo)
	baseHolo.Parent = m
	-- Anel estático inclinado 22°: sem RunService no servidor, custo zero por frame.
	local centroAnel = CFrame.new(Vector3.new(0, 3.1, 0.7)) * CFrame.Angles(math.rad(22), 0, 0)
	for i = 1, 8 do
		local ang = (i - 1) * math.pi / 4
		local segmento = parte(
			"AnelHolo" .. i,
			Vector3.new(0, 3.1, 0.7),
			Vector3.new(0.72, 0.14, 0.14),
			energia,
			Enum.Material.Neon,
			0.2
		)
		segmento.CFrame = centroAnel
			* CFrame.new(math.cos(ang) * 1.25, 0, math.sin(ang) * 1.25)
			* CFrame.Angles(0, math.pi / 2 - ang, 0)
		decorativo(segmento)
		segmento.Parent = m
	end
	for i = 1, 3 do
		local ang = (i - 1) * math.pi * 2 / 3
		local braco = parte(
			"BracoHolo" .. i,
			Vector3.new(math.cos(ang) * 0.65, 2.65, 0.7 + math.sin(ang) * 0.65),
			Vector3.new(0.12, 1.0, 0.12),
			metal,
			Enum.Material.Metal
		)
		braco.CFrame = CFrame.new(braco.Position)
			* CFrame.Angles(math.rad(18) * math.sin(ang), 0, math.rad(18) * math.cos(ang))
		decorativo(braco)
		braco.Parent = m
	end
	local emissor =
		esfera("EmissorHolo", Vector3.new(0, 3.1, 0.7), Vector3.new(0.7, 0.7, 0.7), energia, Enum.Material.Neon, 0.25)
	decorativo(emissor)
	emissor.Parent = m
	luz(emissor, energia, 10, 0.9)

	-- Mini-extrator flutuante dentro do anel: núcleo, três braços e anel de bronze.
	local extrator = novoModelo("MiniExtrator")
	local nucleoExtrator =
		esfera("NucleoExtrator", Vector3.new(0, 3.5, 0.7), Vector3.new(0.9, 0.9, 0.9), energia, Enum.Material.Neon, 0.1)
	nucleoExtrator.Parent = extrator
	for i = 1, 3 do
		local ang = (i - 1) * math.pi * 2 / 3
		local braco = parte(
			"BracoExtrator" .. i,
			Vector3.new(math.cos(ang) * 0.75, 3.5, 0.7 + math.sin(ang) * 0.75),
			Vector3.new(0.14, 0.14, 1.1),
			bronze,
			Enum.Material.Metal
		)
		braco.CFrame = CFrame.new(braco.Position) * CFrame.Angles(0, -ang, 0)
		decorativo(braco)
		braco.Parent = extrator
	end
	local anelExtrator = cilindro("AnelExtrator", Vector3.new(0, 3.5, 0.7), 0.16, 2.0, bronze, Enum.Material.Metal)
	decorativo(anelExtrator)
	anelExtrator.Parent = extrator
	luz(nucleoExtrator, energia, 8, 0.8)
	extrator.Parent = m

	m.PrimaryPart = tampo
	return Assets3D.aplicar(m, "3d_01_MesaGear")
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
	return Assets3D.aplicar(m, "3d_09_BauVIP")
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
	return Assets3D.aplicar(m, "3d_03_AltarRebirth")
end

-- Anel de 12 segmentos Neon do santuário de Rebirth: cada segmento é tangente.
-- O pivô fica no centro do anel para o WorldBuilder girar sem sair do lugar.
local function anelRebirth(nome: string, raio: number, y: number, incl: number, vel: number, cor: Color3): Model
	local m = novoModelo(nome)
	local lados = 12
	-- Corda do passo + 0,15: os segmentos encostam sem deixar fresta.
	local comprimento = 2 * math.pi * raio / lados + 0.15
	for i = 1, lados do
		local angulo = (i - 1) * (math.pi * 2 / lados)
		local pos = Vector3.new(math.cos(angulo) * raio, 0, math.sin(angulo) * raio)
		local segmento = parte("Segmento" .. i, pos, Vector3.new(comprimento, 0.35, 0.35), cor, Enum.Material.Neon, 0.2)
		-- X do bloco na tangente do círculo: o anel fecha sem quebrar a curva.
		segmento.CFrame = CFrame.new(pos) * CFrame.Angles(0, -angulo - math.rad(90), 0)
		decorativo(segmento)
		segmento.CastShadow = false
		segmento.Parent = m
	end
	-- Pivô = centro do anel já inclinado: a rotação acontece no eixo do próprio anel.
	m:PivotTo(CFrame.new(0, y, 0) * CFrame.Angles(math.rad(incl), 0, 0))
	m:SetAttribute("GirarRebirth", vel)
	return m
end

-- Santuário de Rebirth monumental (~21 studs): três degraus, plataforma, quatro
-- pilares, obelisco flutuante, dois anéis e feixe vertical. Base local em y = 0.
-- Modelos com atributo `GirarRebirth` são animados pelo WorldBuilder.
-- `corBrilho` (opcional) tinge runas, anéis e feixe: cada bioma tem sua cor.
function ModelFactory.santuarioRebirth(corBrilho: Color3?): Model
	local m = novoModelo("SantuarioRebirth")
	local pedra = Color3.fromRGB(96, 90, 116)
	local marmore = Color3.fromRGB(196, 192, 210)
	local marmoreEscuro = Color3.fromRGB(168, 164, 186)
	local roxo = corBrilho or Color3.fromRGB(150, 96, 226)
	local roxoNeon = if corBrilho then corBrilho:Lerp(Color3.new(1, 1, 1), 0.3) else Color3.fromRGB(186, 132, 255)

	-- Três degraus de 1 stud: o jogador sobe sem pulo; topo em y = 3.
	local degrau1 = parte("Degrau1", Vector3.new(0, 0.5, 0), Vector3.new(28, 1, 28), pedra, Enum.Material.Slate)
	degrau1.Parent = m
	local degrau2 =
		parte("Degrau2", Vector3.new(0, 1.5, 0), Vector3.new(22, 1, 22), marmoreEscuro, Enum.Material.Marble)
	degrau2.Parent = m
	local degrau3 = parte("Degrau3", Vector3.new(0, 2.5, 0), Vector3.new(16, 1, 16), pedra, Enum.Material.Slate)
	degrau3.Parent = m

	-- Plataforma central: topo em y = 3,6; é o adornee da placa do altar.
	local plataforma =
		parte("Plataforma", Vector3.new(0, 3.3, 0), Vector3.new(12, 0.6, 12), marmore, Enum.Material.Marble)
	plataforma.Parent = m

	-- Quatro pilares nos cantos da plataforma: colidem e sustentam o capitel.
	for i = 1, 4 do
		local sx = if i % 2 == 1 then -1 else 1
		local sz = if i <= 2 then -1 else 1
		local materialPilar = if i % 2 == 1 then Enum.Material.Marble else Enum.Material.Slate
		local pilar =
			parte("Pilar" .. i, Vector3.new(sx * 7, 10.5, sz * 7), Vector3.new(2, 15, 2), marmore, materialPilar)
		pilar.Parent = m
		local capitel = parte(
			"Capitel" .. i,
			Vector3.new(sx * 7, 18.2, sz * 7),
			Vector3.new(3, 1, 3),
			marmoreEscuro,
			Enum.Material.Slate
		)
		decorativo(capitel)
		capitel.Parent = m
		local faixa = parte(
			"FaixaPilar" .. i,
			Vector3.new(sx * 7, 12, sz * 7),
			Vector3.new(2.3, 0.6, 2.3),
			roxoNeon,
			Enum.Material.Neon,
			0.15
		)
		decorativo(faixa)
		faixa.Parent = m
	end

	-- Obelisco flutuante: base, fuste alto e ponta, tudo em mármore com runas neon.
	local obelisco = novoModelo("ObeliscoFlutuante")
	local obBase = parte("ObeliscoBase", Vector3.new(0, 6, 0), Vector3.new(4, 1, 4), marmore, Enum.Material.Marble)
	decorativo(obBase)
	obBase.Parent = obelisco
	local obFuste =
		parte("ObeliscoFuste", Vector3.new(0, 11.1, 0), Vector3.new(2.4, 9, 2.4), marmore, Enum.Material.Marble)
	decorativo(obFuste)
	obFuste.Parent = obelisco
	local obPonta =
		parte("ObeliscoPonta", Vector3.new(0, 16.6, 0), Vector3.new(1.2, 2, 1.2), marmore, Enum.Material.Marble)
	decorativo(obPonta)
	obPonta.Parent = obelisco
	-- Runas verticais nas quatro faces do fuste: brilho roxo sem estourar o mármore.
	for i = 1, 4 do
		local angulo = math.rad((i - 1) * 90)
		local pos = Vector3.new(math.cos(angulo) * 1.26, 11.1, math.sin(angulo) * 1.26)
		local runa = parte("RunaObelisco" .. i, pos, Vector3.new(0.12, 6.4, 0.6), roxoNeon, Enum.Material.Neon, 0.1)
		-- Gira a fasquia fina para a normal da face (X do bloco = direção radial).
		runa.CFrame = CFrame.new(pos) * CFrame.Angles(0, -angulo, 0)
		decorativo(runa)
		runa.Parent = obelisco
	end
	luz(obPonta, roxo, 14, 1.1)
	-- Gira em torno do próprio eixo vertical (pivô no centro do bounding box).
	obelisco:SetAttribute("GirarRebirth", 0.5)
	obelisco.Parent = m

	-- Dois anéis orbitando o obelisco em sentidos opostos.
	local anel1 = anelRebirth("Anel1", 6, 12, 12, 0.9, roxoNeon)
	anel1.Parent = m
	local anel2 = anelRebirth("Anel2", 8, 9, -12, -0.7, roxoNeon)
	anel2.Parent = m

	-- Feixe: do topo do fuste (y = 15,6) até uma âncora invisível em y = 52.
	local topoFuste = Instance.new("Attachment")
	topoFuste.Name = "TopoFuste"
	topoFuste.Position = Vector3.new(0, 4.5, 0)
	topoFuste.Parent = obFuste
	local ancora = parte(
		"AncoraFeixe",
		Vector3.new(0, 52, 0),
		Vector3.new(1, 1, 1),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		1
	)
	decorativo(ancora)
	ancora.Parent = m
	local topoAncora = Instance.new("Attachment")
	topoAncora.Name = "TopoAncora"
	topoAncora.Position = Vector3.new(0, 0, 0)
	topoAncora.Parent = ancora
	local feixe = Instance.new("Beam")
	feixe.Name = "FeixeRebirth"
	feixe.Attachment0 = topoFuste
	feixe.Attachment1 = topoAncora
	feixe.Width0 = 3
	feixe.Width1 = 0.6
	feixe.Color = ColorSequence.new(roxo)
	feixe.FaceCamera = true
	feixe.LightEmission = 1
	feixe.Parent = obFuste
	-- Cilindro reserva: o feixe continua visível mesmo se a textura do Beam falhar.
	local reserva = cilindro("FeixeReserva", Vector3.new(0, 33.8, 0), 36.4, 1.6, roxoNeon, Enum.Material.Neon, 0.9)
	decorativo(reserva)
	reserva.CastShadow = false
	reserva.Parent = m

	-- Placa: Titulo/Subtitulo ficam filhos diretos do BillboardGui porque o HUD
	-- os procura por nome (sem busca recursiva) para reescrever por jogador.
	local placa = Instance.new("BillboardGui")
	placa.Name = "PlacaRebirth"
	placa.Size = UDim2.new(0, 380, 0, 120)
	placa.StudsOffsetWorldSpace = Vector3.new(0, 20, -7)
	placa.AlwaysOnTop = false
	placa.LightInfluence = 0.25
	placa.MaxDistance = 160
	local fundo = Instance.new("Frame")
	fundo.Name = "Fundo"
	fundo.Size = UDim2.new(1, 0, 1, 0)
	fundo.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	fundo.BackgroundTransparency = 0.2
	fundo.Parent = placa
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 10)
	canto.Parent = fundo
	local borda = Instance.new("UIStroke")
	borda.Color = roxoNeon
	borda.Thickness = 1.5
	borda.Transparency = 0.15
	borda.Parent = fundo
	local titulo = Instance.new("TextLabel")
	titulo.Name = "Titulo"
	titulo.Size = UDim2.new(1, -16, 0.44, 0)
	titulo.Position = UDim2.new(0, 8, 0, 4)
	titulo.BackgroundTransparency = 1
	titulo.Text = "ALTAR DE REBIRTH"
	titulo.TextColor3 = roxoNeon
	titulo.TextScaled = false
	titulo.TextSize = 26
	titulo.TextWrapped = false
	titulo.Font = Enum.Font.GothamBold
	titulo.Parent = placa
	local subtitulo = Instance.new("TextLabel")
	subtitulo.Name = "Subtitulo"
	subtitulo.Size = UDim2.new(1, -16, 0.5, 0)
	subtitulo.Position = UDim2.new(0, 8, 0.46, 0)
	subtitulo.BackgroundTransparency = 1
	subtitulo.Text = "Nível 10 / 15 · 10.000 ouro"
	subtitulo.TextColor3 = Color3.fromRGB(210, 218, 232)
	subtitulo.TextSize = 17
	subtitulo.TextScaled = false
	subtitulo.TextWrapped = true
	subtitulo.TextYAlignment = Enum.TextYAlignment.Top
	subtitulo.Font = Enum.Font.Gotham
	subtitulo.Parent = placa
	placa.Parent = plataforma

	-- A ilha 3d_08 é o templo visual; o WorldBuilder assenta a base visível dela
	-- no piso da plataforma (offset de 30% da altura) sem cobrir o cristal.
	m.PrimaryPart = degrau1
	return Assets3D.aplicar(m, "3d_08_SantuarioEter")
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

	return Assets3D.aplicar(m, "3d_07_MaquinaFusao")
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

-- Fecha a ferramenta: Handle é o ponto de pega e todo adereço vira massa leve.
-- Nunca colide/ancora: o GameServer só empacota tudo numa Tool e solda no Handle.
local function fecharFerramenta(m: Model, handle: BasePart): Model
	handle.Anchored = false
	handle.Massless = true
	handle.CanCollide = false
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.Massless = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
	end
	m.PrimaryPart = handle
	return m
end

-- Ferramenta de coleta por tier: cinco silhuetas distintas, sempre com `Handle`
-- como PrimaryPart. A cor de destaque vem de `GameConfig.Gear[tier].Cor`.
function ModelFactory.ferramenta(tier: number): Model
	local indice = math.clamp(math.floor(tier), 1, #GameConfig.Gear)
	-- Caminho novo: a ferramenta é o próprio modelo 3D rigado de Assets3D.
	local nomes3D = {
		"3d_11_ExtratorEnferrujado",
		"3d_12_BrocaQuartzo",
		"3d_13_LancaPlasma",
		"3d_14_ManoplaEstelar",
		"3d_15_NucleoSingularidade",
	}
	local modelo3D = Assets3D.clonar(nomes3D[indice] or nomes3D[1])
	if modelo3D then
		local handle3D = modelo3D.PrimaryPart
		if handle3D then
			handle3D.Name = "Handle"
			modelo3D.PrimaryPart = handle3D
			handle3D.Anchored = false
			handle3D.Massless = true
			handle3D.CanCollide = false
			handle3D.CanTouch = false
			handle3D.CanQuery = false
			for _, peca in ipairs(modelo3D:GetDescendants()) do
				if peca:IsA("BasePart") then
					peca.Anchored = false
					peca.Massless = true
					peca.CanCollide = false
					peca.CanTouch = false
					peca.CanQuery = false
				end
			end
			-- Escala por tier: ferramentas longas 2,2; manopla e núcleo menores.
			modelo3D:ScaleTo(GameConfig.Gear[indice].Escala or 2.2)
			-- Empunhadura no terço inferior do cabo (palma), não no centro da malha.
			local existente = handle3D:FindFirstChild("Grip") :: Attachment?
			local grip: Attachment
			if existente then
				grip = existente
			else
				grip = Instance.new("Attachment")
				grip.Name = "Grip"
				grip.Parent = handle3D
			end
			grip.Position = Vector3.new(0, -handle3D.Size.Y * 0.22, 0)
			modelo3D.Name = "Ferramenta_" .. indice
			return modelo3D
		end
		modelo3D:Destroy()
	end
	local cor = GameConfig.Gear[indice].Cor
	local m = novoModelo("Ferramenta_" .. indice)
	local handle: Part

	if indice == 1 then
		-- T1: picareta curta e torta, ferro fosco enferrujado, sem energia.
		handle = cilindro("Handle", Vector3.new(0, 0, 0), 4, 0.42, Color3.fromRGB(76, 54, 36), Enum.Material.Wood)
		handle.Parent = m
		local cabeca =
			parte("CabecaFerro", Vector3.new(0, 1.85, 0), Vector3.new(2.5, 0.7, 0.7), cor, Enum.Material.Metal)
		cabeca.CFrame = CFrame.new(cabeca.Position) * CFrame.Angles(0, 0, math.rad(-13))
		cabeca.Parent = m
		local ponta = parte(
			"PontaGasta",
			Vector3.new(1.35, 1.68, 0),
			Vector3.new(0.8, 0.45, 0.5),
			cor:Lerp(Color3.fromRGB(40, 30, 24), 0.35),
			Enum.Material.Metal
		)
		ponta.CFrame = CFrame.new(ponta.Position) * CFrame.Angles(0, 0, math.rad(-22))
		ponta.Parent = m
		local contrapeso = parte(
			"Contrapeso",
			Vector3.new(-1.0, 1.62, 0),
			Vector3.new(0.6, 0.55, 0.55),
			Color3.fromRGB(66, 54, 44),
			Enum.Material.Metal
		)
		contrapeso.CFrame = CFrame.new(contrapeso.Position) * CFrame.Angles(0, 0, math.rad(8))
		contrapeso.Parent = m
		local encaixe = parte(
			"Encaixe",
			Vector3.new(0, 1.45, 0),
			Vector3.new(0.62, 0.42, 0.52),
			Color3.fromRGB(58, 50, 42),
			Enum.Material.Metal
		)
		encaixe.Parent = m
	elseif indice == 2 then
		-- T2: broca cônica de quartzo com veios ciano e ponta espiral.
		handle =
			cilindro("Handle", Vector3.new(0, -0.4, 0), 3.4, 0.44, Color3.fromRGB(96, 104, 112), Enum.Material.Metal)
		handle.Parent = m
		local corpo = cilindro(
			"CorpoBroca",
			Vector3.new(0, 1.35, 0),
			1.2,
			1.2,
			Color3.fromRGB(120, 130, 140),
			Enum.Material.Metal
		)
		corpo.Parent = m
		-- Três anéis neon que afinam: leem como veio espiral na broca.
		local veios = {
			{ y = 1.55, diam = 0.98 },
			{ y = 1.95, diam = 0.72 },
			{ y = 2.3, diam = 0.46 },
		}
		for i, v in ipairs(veios) do
			local espiral =
				cilindro("Espiral" .. i, Vector3.new(0, v.y, 0), 0.34, v.diam, cor, Enum.Material.Neon, 0.15)
			espiral.Parent = m
		end
		local ponta = cilindro("PontaBroca", Vector3.new(0, 2.65, 0), 0.5, 0.3, cor, Enum.Material.Neon, 0.05)
		ponta.Parent = m
		for i = 1, 2 do
			local sinal = if i == 1 then -1 else 1
			local veioLateral = parte(
				"VeioLateral" .. i,
				Vector3.new(sinal * 0.46, 1.5, 0),
				Vector3.new(0.1, 0.9, 0.1),
				cor,
				Enum.Material.Neon,
				0.1
			)
			veioLateral.Parent = m
		end
	elseif indice == 3 then
		-- T3: haste longa com lâmina fina laranja e Beam de plasma.
		handle = cilindro("Handle", Vector3.new(0, -0.5, 0), 4.8, 0.28, Color3.fromRGB(62, 66, 78), Enum.Material.Metal)
		handle.Parent = m
		local guarda = parte(
			"Guarda",
			Vector3.new(0, 1.55, 0),
			Vector3.new(1.4, 0.22, 0.3),
			Color3.fromRGB(96, 100, 112),
			Enum.Material.Metal
		)
		guarda.Parent = m
		local emissor =
			esfera("Emissor", Vector3.new(0, 1.8, 0), Vector3.new(0.42, 0.42, 0.42), cor, Enum.Material.Neon, 0.05)
		emissor.Parent = m
		local lamina =
			parte("Lamina", Vector3.new(0, 2.85, 0), Vector3.new(0.16, 2.0, 0.5), cor, Enum.Material.Neon, 0.05)
		lamina.Parent = m
		-- Ponta em cunha: lê como lâmina afiada, não como bloco.
		local pontaL = Instance.new("WedgePart")
		pontaL.Name = "Ponta"
		pontaL.Size = Vector3.new(0.16, 1.1, 0.5)
		pontaL.Color = cor
		pontaL.Material = Enum.Material.Neon
		pontaL.CFrame = CFrame.new(0, 3.95, 0) * CFrame.Angles(0, 0, math.rad(180))
		pontaL.Parent = m
		local contrapeso = esfera(
			"Contrapeso",
			Vector3.new(0, -2.75, 0),
			Vector3.new(0.4, 0.5, 0.4),
			Color3.fromRGB(90, 94, 104),
			Enum.Material.Metal
		)
		contrapeso.Parent = m
		-- Feixe de plasma ao longo da lâmina (efeito, não conta como BasePart).
		local inicio = Instance.new("Attachment")
		inicio.Name = "PlasmaInicio"
		inicio.Position = Vector3.new(0, -0.95, 0)
		inicio.Parent = lamina
		local fim = Instance.new("Attachment")
		fim.Name = "PlasmaFim"
		fim.Position = Vector3.new(0, 1.05, 0)
		fim.Parent = lamina
		local feixe = Instance.new("Beam")
		feixe.Name = "FeixePlasma"
		feixe.Attachment0 = inicio
		feixe.Attachment1 = fim
		feixe.Color = ColorSequence.new(cor)
		feixe.Width0 = 0.5
		feixe.Width1 = 0.28
		feixe.LightEmission = 1
		feixe.FaceCamera = true
		feixe.Parent = lamina
	elseif indice == 4 then
		-- T4: manopla/garra roxa com núcleo esférico e três garras curvas.
		handle = parte(
			"Handle",
			Vector3.new(0, 0, 0),
			Vector3.new(1.0, 1.8, 1.0),
			Color3.fromRGB(48, 42, 60),
			Enum.Material.Metal
		)
		handle.Parent = m
		local punho = parte(
			"Punho",
			Vector3.new(0, -1.15, 0),
			Vector3.new(1.55, 0.55, 1.55),
			Color3.fromRGB(70, 60, 86),
			Enum.Material.Metal
		)
		punho.Parent = m
		local placa = parte(
			"PlacaDorso",
			Vector3.new(0, 0.95, -0.5),
			Vector3.new(1.25, 0.28, 0.7),
			Color3.fromRGB(72, 62, 88),
			Enum.Material.Metal
		)
		placa.Parent = m
		local nucleo =
			esfera("NucleoEstelar", Vector3.new(0, 1.2, 0), Vector3.new(0.9, 0.9, 0.9), cor, Enum.Material.Neon, 0.08)
		nucleo.Parent = m
		for i = 1, 3 do
			local angulo = math.rad((i - 1) * 120 + 60)
			local garra = parte(
				"Garra" .. i,
				Vector3.new(math.cos(angulo) * 0.55, 1.75, math.sin(angulo) * 0.55),
				Vector3.new(0.24, 1.5, 0.3),
				cor,
				Enum.Material.Neon,
				0.1
			)
			garra.CFrame = CFrame.new(garra.Position) * CFrame.Angles(0, -angulo, 0) * CFrame.Angles(math.rad(26), 0, 0)
			garra.Parent = m
		end
	else
		-- T5: cetro com anel dourado orbitando um núcleo escuro luminoso.
		handle = cilindro("Handle", Vector3.new(0, -0.9, 0), 4.4, 0.22, Color3.fromRGB(52, 46, 40), Enum.Material.Metal)
		handle.Parent = m
		local empunhadura =
			cilindro("Empunhadura", Vector3.new(0, -2.1, 0), 0.6, 0.5, Color3.fromRGB(90, 78, 58), Enum.Material.Metal)
		empunhadura.Parent = m
		local encaixe = esfera("Encaixe", Vector3.new(0, 1.25, 0), Vector3.new(0.5, 0.5, 0.5), cor, Enum.Material.Metal)
		encaixe.Parent = m
		-- Núcleo escuro (absorve luz) + casca neon interna: "escuro luminoso".
		local nucleo = esfera(
			"NucleoEscuro",
			Vector3.new(0, 2.3, 0),
			Vector3.new(1.5, 1.5, 1.5),
			Color3.fromRGB(28, 22, 40),
			Enum.Material.SmoothPlastic
		)
		nucleo.Parent = m
		local brilho =
			esfera("NucleoBrilho", Vector3.new(0, 2.3, 0), Vector3.new(1.02, 1.02, 1.02), cor, Enum.Material.Neon, 0.35)
		brilho.Parent = m
		-- Anel dourado inclinado orbitando o núcleo (cilindro nasce no eixo X).
		local anel = cilindro("AnelOrbital", Vector3.new(0, 2.3, 0), 0.14, 3.6, cor, Enum.Material.Neon, 0.1)
		anel.CFrame = CFrame.new(anel.Position) * CFrame.Angles(math.rad(68), 0, math.rad(90))
		anel.Parent = m
		local ponta =
			esfera("PontaCetro", Vector3.new(0, 3.35, 0), Vector3.new(0.34, 0.34, 0.34), cor, Enum.Material.Neon, 0.05)
		ponta.Parent = m
	end

	-- Ferramenta fica solta na mão: malha sem âncora e sem colisão, com o
	-- Handle (invisível) ainda servindo de pivô e ponto de empunhadura.
	local nomes = {
		"3d_11_ExtratorEnferrujado",
		"3d_12_BrocaQuartzo",
		"3d_13_LancaPlasma",
		"3d_14_ManoplaEstelar",
		"3d_15_NucleoSingularidade",
	}
	return Assets3D.aplicar(fecharFerramenta(m, handle), nomes[indice] or nomes[1], false)
end

-- Versão "assinatura" da ferramenta: núcleo etéreo, aletas douradas e feixe pulsável.
-- O GameServer liga/desliga `Feixe` e `Particulas` por 0,2 s a cada extração.
function ModelFactory.extratorEtereo(): Model
	local m = novoModelo("ExtratorEtereo")
	local ciano = Color3.fromRGB(120, 240, 255)
	local dourado = Color3.fromRGB(255, 214, 120)

	local handle = cilindro("Handle", Vector3.new(0, 0, 0), 3.6, 0.4, Color3.fromRGB(54, 58, 68), Enum.Material.Metal)
	handle.Parent = m

	-- Núcleo cristalino ciano translúcido.
	local nucleo =
		esfera("NucleoEtereo", Vector3.new(0, 2.6, 0), Vector3.new(1.2, 1.9, 1.2), ciano, Enum.Material.Neon, 0.3)
	decorativo(nucleo)
	nucleo.Parent = m

	-- Quatro aletas douradas inclinadas em volta do núcleo.
	for i = 1, 4 do
		local angulo = (i - 1) * (math.pi / 2)
		local aleta = parte(
			"Aleta" .. i,
			Vector3.new(math.cos(angulo) * 0.85, 2.5, math.sin(angulo) * 0.85),
			Vector3.new(0.22, 1.4, 0.5),
			dourado,
			Enum.Material.Metal
		)
		aleta.CFrame = CFrame.new(aleta.Position) * CFrame.Angles(math.rad(16), angulo, 0)
		decorativo(aleta)
		aleta.Parent = m
	end

	-- Extremidades do feixe: nomes fixos consumidos pelo GameServer.
	local inicio = Instance.new("Attachment")
	inicio.Name = "PontaInicio"
	inicio.Position = Vector3.new(0, -1.0, 0)
	inicio.Parent = nucleo
	local fim = Instance.new("Attachment")
	fim.Name = "PontaFim"
	fim.Position = Vector3.new(0, 1.7, 0)
	fim.Parent = nucleo

	local feixe = Instance.new("Beam")
	feixe.Name = "Feixe"
	feixe.Attachment0 = inicio
	feixe.Attachment1 = fim
	feixe.Enabled = false
	feixe.LightEmission = 1
	feixe.Width0 = 0.35
	feixe.Width1 = 0.35
	feixe.Color = ColorSequence.new(Color3.fromRGB(120, 240, 255))
	feixe.Parent = nucleo

	-- Partículas do núcleo: desligadas até a extração.
	local particulas = Instance.new("ParticleEmitter")
	particulas.Name = "Particulas"
	particulas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particulas.Enabled = false
	particulas.Rate = 40
	particulas.Lifetime = NumberRange.new(0.4)
	particulas.Speed = NumberRange.new(5)
	particulas.Size = NumberSequence.new(0.35)
	particulas.Color = ColorSequence.new(ciano)
	particulas.LightEmission = 1
	particulas.Parent = nucleo

	luz(nucleo, ciano, 10, 1.0)
	decorativo(handle)
	m.PrimaryPart = handle
	return m
end

-- Santuário VIP octogonal (raio 17): mármore e ouro, porta frontal 9 × 8 (-Z),
-- paredes fechadas do piso (0,8) ao teto (11,4), cúpula escalonada. Base em y = 0.
function ModelFactory.santuarioVIP(): Model
	local m = novoModelo("SantuarioVIP")
	local marmore = Color3.fromRGB(236, 232, 224)
	local marmoreSombra = Color3.fromRGB(212, 206, 196)
	local ouro = Color3.fromRGB(228, 194, 112)
	local vitral = Color3.fromRGB(255, 216, 130)
	local tapete = Color3.fromRGB(126, 36, 44)

	-- Métrica do octógono: circunraio 17, lado ≈13,0, apótema ≈15,7.
	local raio = 17
	local lados = 8
	local anguloInicial = 22.5
	local apotema = raio * math.cos(math.pi / lados)
	local lado = 2 * raio * math.sin(math.pi / lados)

	-- Piso octogonal de mármore: reutiliza pisoPoligonal e reparenta as peças.
	local modeloPiso, mioloPiso = ModelFactory.pisoPoligonal(
		"Piso",
		Vector3.new(0, 0, 0),
		raio,
		lados,
		anguloInicial,
		marmore,
		Enum.Material.Marble,
		0.8,
		0.8
	)
	for _, peca in ipairs(modeloPiso:GetChildren()) do
		peca.Parent = m
	end
	modeloPiso:Destroy()
	mioloPiso.Name = "Piso"

	-- Tapete central 8 × 17: 0,02 acima do piso para não brigar por z.
	local carpet = parte("Tapete", Vector3.new(0, 0.86, -7.0), Vector3.new(8, 0.08, 17), tapete, Enum.Material.Fabric)
	decorativo(carpet)
	carpet.Parent = m

	-- Limiar dourado no vão da porta (z = -apótema), 0,02 acima do piso.
	local limiar = parte("Limiar", Vector3.new(0, 0.86, -apotema), Vector3.new(9, 0.08, 1.0), ouro, Enum.Material.Metal)
	decorativo(limiar)
	limiar.Parent = m

	-- Oito paredes nos lados do octógono: do topo do piso (0,8) até 11,4.
	local alturaParede = 10.6
	local yParede = 0.8 + alturaParede / 2
	for i = 0, lados - 1 do
		local meio = math.rad(45 + i * 45)
		local dir = Vector3.new(math.cos(meio), 0, math.sin(meio))
		local rot = CFrame.Angles(0, math.pi / 2 - meio, 0)
		if i == 5 then
			-- Face frontal (-Z): vão de porta 9 × 8 (0,8 → 8,8) + lintel até 11,4.
			local base = dir * apotema
			local tang = Vector3.new(-math.sin(meio), 0, math.cos(meio))
			for s = -1, 1, 2 do
				local nomePainel = if s < 0 then "ParedeFrontalA" else "ParedeFrontalB"
				local pos = base + tang * (5.5 * s) + Vector3.new(0, yParede, 0)
				local painel = parte(nomePainel, pos, Vector3.new(2, alturaParede, 0.5), marmore, Enum.Material.Marble)
				painel.CFrame = CFrame.new(pos) * rot
				painel.CanCollide = true
				painel.CanQuery = true
				painel.Parent = m
			end
			local posLintel = base + Vector3.new(0, 8.8 + 2.6 / 2, 0)
			local lintel = parte("Lintel", posLintel, Vector3.new(9, 2.6, 0.5), marmore, Enum.Material.Marble)
			lintel.CFrame = CFrame.new(posLintel) * rot
			lintel.CanCollide = true
			lintel.CanQuery = true
			lintel.Parent = m
		else
			local pos = dir * apotema + Vector3.new(0, yParede, 0)
			local parede =
				parte("Parede" .. (i + 1), pos, Vector3.new(lado, alturaParede, 0.5), marmore, Enum.Material.Marble)
			parede.CFrame = CFrame.new(pos) * rot
			parede.CanCollide = true
			parede.CanQuery = true
			parede.Parent = m
		end
	end

	-- Âncora do vão frontal: o WorldBuilder lê para pôr a barreira VIP.
	local ancoraPorta = parte(
		"AncoraPorta",
		Vector3.new(0, 4.4, -apotema),
		Vector3.new(9, 8, 0.2),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		1
	)
	ancoraPorta.CanCollide = false
	ancoraPorta.CanTouch = false
	ancoraPorta.CanQuery = false
	ancoraPorta.Parent = m

	-- Vitrais decorativos encostados nas paredes (7 lados; a frente é a porta).
	for i = 0, lados - 1 do
		if i ~= 5 then
			local meio = math.rad(45 + i * 45)
			local dir = Vector3.new(math.cos(meio), 0, math.sin(meio))
			local pos = dir * (apotema - 0.4) + Vector3.new(0, 6.0, 0)
			local painel = parte("Vitral" .. (i + 1), pos, Vector3.new(8, 7, 0.15), vitral, Enum.Material.Glass, 0.45)
			painel.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.pi / 2 - meio, 0)
			decorativo(painel)
			painel.Parent = m
		end
	end

	-- Oito colunas nos vértices (raio 17,6): sapata, fuste colidível e capitel.
	local raioColuna = 17.6
	for i = 0, lados - 1 do
		local angulo = math.rad(22.5 + i * 45)
		local x = math.cos(angulo) * raioColuna
		local z = math.sin(angulo) * raioColuna
		local sapata =
			cilindro("Sapata" .. (i + 1), Vector3.new(x, 1.2, z), 0.8, 3.6, marmoreSombra, Enum.Material.Marble)
		decorativo(sapata)
		sapata.Parent = m
		local fuste = cilindro("Coluna" .. (i + 1), Vector3.new(x, 6.1, z), 9.0, 2.6, marmore, Enum.Material.Marble)
		fuste.CanCollide = true
		fuste.CanQuery = true
		fuste.Parent = m
		local capitel = cilindro("Capitel" .. (i + 1), Vector3.new(x, 11.0, z), 0.8, 3.2, ouro, Enum.Material.Metal)
		decorativo(capitel)
		capitel.Parent = m
	end

	-- Laje octogonal fechada: mesma planta do piso, topo em 12,0 (base 11,4).
	local modeloLaje, mioloLaje = ModelFactory.pisoPoligonal(
		"TetoLaje",
		Vector3.new(0, 0, 0),
		raio,
		lados,
		anguloInicial,
		marmoreSombra,
		Enum.Material.Marble,
		0.6,
		12.0
	)
	for _, peca in ipairs(modeloLaje:GetChildren()) do
		peca.Parent = m
	end
	modeloLaje:Destroy()
	mioloLaje.Name = "TetoCentro"

	-- Cúpula escalonada: cada anel começa 0,05 acima do topo do anterior.
	local aneis = {
		{ base = 12.05, altura = 1.0, diametro = 30 },
		{ base = 13.10, altura = 1.0, diametro = 22 },
		{ base = 14.15, altura = 1.0, diametro = 14 },
		{ base = 15.20, altura = 1.0, diametro = 8 },
	}
	for i, a in ipairs(aneis) do
		local centroY = a.base + a.altura / 2
		local anel =
			cilindro("Cupula" .. i, Vector3.new(0, centroY, 0), a.altura, a.diametro, ouro, Enum.Material.Metal)
		anel.Parent = m
	end
	local pinaculo =
		esfera("Pinaculo", Vector3.new(0, 17.0, 0), Vector3.new(1.6, 1.6, 1.6), ouro, Enum.Material.Neon, 0.05)
	decorativo(pinaculo)
	pinaculo.Parent = m
	luz(pinaculo, Color3.fromRGB(255, 226, 160), 12, 0.5)

	-- Pedestal central: topo em y = 2,0, onde o WorldBuilder assenta o cristalRei.
	local pedestalBase = cilindro("PedestalBase", Vector3.new(0, 1.3, 0), 1.0, 6.4, marmoreSombra, Enum.Material.Marble)
	pedestalBase.Parent = m
	local pedestalTopo = cilindro("PedestalTopo", Vector3.new(0, 1.8, 0), 0.4, 5.2, ouro, Enum.Material.Metal)
	pedestalTopo.Parent = m
	luz(pedestalTopo, Color3.fromRGB(255, 224, 160), 12, 0.55)

	-- Âncora invisível do cristal: mesma posição/altura de antes.
	local ancora = parte(
		"AncoraCristal",
		Vector3.new(0, 2.0, 0),
		Vector3.new(2, 0.2, 2),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		1
	)
	ancora.CanCollide = false
	ancora.CanTouch = false
	ancora.CanQuery = false
	ancora.Parent = m

	m.PrimaryPart = mioloPiso
	-- Pivô na base central: PivotTo(pos) assenta o santuário em y = 0.
	m.WorldPivot = CFrame.new(0, 0, 0)
	return m
end

-- Véu energético do vão da ponte/portal. O Part central chama-se exatamente "Veio";
-- WorldBuilder/GameServer ligam e desligam a colisão dele.
function ModelFactory.barreiraPortal(cor: Color3, largura: number, altura: number): Model
	local m = novoModelo("BarreiraPortal")
	local veio = parte(
		"Veio",
		Vector3.new(0, altura / 2, 0),
		Vector3.new(largura, altura, 0.6),
		cor,
		Enum.Material.ForceField,
		0.55
	)
	veio.CanCollide = true
	veio.Parent = m

	-- Montantes laterais: ancoram o véu na boca do portal.
	for i = 1, 2 do
		local sinal = if i == 1 then -1 else 1
		local x = sinal * (largura / 2 + 0.7)
		local montante = parte(
			"Montante" .. i,
			Vector3.new(x, (altura + 1.2) / 2, 0),
			Vector3.new(1.0, altura + 1.2, 1.0),
			Color3.fromRGB(74, 70, 92),
			Enum.Material.Metal
		)
		montante.Parent = m
		local coroa = esfera(
			"Coroa" .. i,
			Vector3.new(x, altura + 1.4, 0),
			Vector3.new(0.9, 0.9, 0.9),
			cor,
			Enum.Material.Neon,
			0.2
		)
		decorativo(coroa)
		coroa.Parent = m
		luz(coroa, cor, 8, 0.5)
	end

	-- Feixe vertical sutil dentro do véu.
	local topo = Instance.new("Attachment")
	topo.Name = "Topo"
	topo.Position = Vector3.new(0, altura / 2, 0)
	topo.Parent = veio
	local fundo = Instance.new("Attachment")
	fundo.Name = "Fundo"
	fundo.Position = Vector3.new(0, -altura / 2, 0)
	fundo.Parent = veio
	local faisca = Instance.new("Beam")
	faisca.Name = "Faisca"
	faisca.Attachment0 = fundo
	faisca.Attachment1 = topo
	faisca.Color = ColorSequence.new(cor)
	faisca.Transparency = NumberSequence.new(0.6)
	faisca.Width0 = 0.4
	faisca.Width1 = 0.4
	faisca.LightEmission = 1
	faisca.FaceCamera = true
	faisca.Parent = veio

	local brilho = Instance.new("ParticleEmitter")
	brilho.Name = "BrilhoPortal"
	brilho.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	brilho.Rate = 12
	brilho.Lifetime = NumberRange.new(0.8, 1.6)
	brilho.Speed = NumberRange.new(1.5, 3)
	brilho.Size = NumberSequence.new(0.4)
	brilho.Transparency = NumberSequence.new(0.3, 1)
	brilho.Color = ColorSequence.new(cor)
	brilho.LightEmission = 1
	brilho.Parent = veio

	m.PrimaryPart = veio
	-- Pivô na base central: o WorldBuilder posiciona pela boca da ponte.
	m.WorldPivot = CFrame.new(0, 0, 0)
	return m
end

-- Detalhe de topo das ilhas distantes: arvore low-poly ou cristal facetado.
-- `escala` 1 rende um cristal de ~15 studs; os picos usam 1.7 a 2.4.
local function detalheIlha(pai: Instance, pos: Vector3, tipo: string, escala: number, corDetalhe: Color3)
	if tipo == "arvore" then
		local arvore = ModelFactory.arvore(pos, escala, corDetalhe:Lerp(Color3.fromRGB(40, 90, 60), 0.45))
		arvore.Name = "ArvoreDistante"
		arvore.Parent = pai
	else
		local altura = 15 * escala
		local largura = 2.2 * escala
		local cristal = parte(
			"CristalDistante",
			pos + Vector3.new(0, altura * 0.34, 0),
			Vector3.new(largura, altura, largura),
			corDetalhe,
			Enum.Material.Neon,
			0.12
		)
		cristal.CFrame = CFrame.new(cristal.Position) * CFrame.Angles(math.rad(9), math.rad(35), math.rad(7))
		cristal.Parent = pai
	end
end

-- Ilha distante do horizonte em dois perfis:
--  "emergente": plataforma baixa cujo penhasco mergulha no MarDeNuvens (Y=-165),
--               sem fundo solto no ar;
--  "relevo":    base acima das nuvens com 3 picos rochosos assimetricos e
--               detalhes grandes, para recortar a silhueta vista de perfil.
-- O corpo e feito de tres lobulos deslocados: nunca um disco perfeito no top-down.
function ModelFactory.ilhaDistante(
	centro: Vector3,
	raio: number,
	corTopo: Color3,
	corPedra: Color3,
	corDetalhe: Color3,
	detalhe: string,
	baseY: number,
	perfil: string?
): Model
	local m = novoModelo("IlhaDistante")
	local topo = centro.Y
	local profundidade = math.max(topo - baseY, 28)
	local comRelevo = perfil == "relevo"
	local principal: Part? = nil

	-- Lobulos: deslocamento lateral + topo mais baixo em cada um. Os offsets
	-- precisam passar de ~0,6 do raio para o lobulo aparecer fora do disco
	-- principal na vista aerea; abaixo disso a silhueta continua circular.
	local lobulos = {
		{ dx = 0.0, dz = 0.0, raioF = 1.0, queda = 0.0 },
		{ dx = 0.62, dz = -0.36, raioF = 0.56, queda = 0.12 },
		{ dx = -0.58, dz = 0.44, raioF = 0.48, queda = 0.07 },
	}
	for i, l in ipairs(lobulos) do
		local cx = centro.X + raio * l.dx
		local cz = centro.Z + raio * l.dz
		local r = raio * l.raioF
		local t = topo - profundidade * l.queda

		-- Corpo em quatro aneis decrescentes: funil continuo em vez do degrau
		-- unico que fazia a ilha parecer um piao invertido.
		-- O ultimo anel e um bico fino: sem ele a base fecha num disco plano e,
		-- como o MarDeNuvens e translucido (0,78), o corte aparece de perfil.
		-- Comeca em `t - 8` (base da grama): topo de corpo coplanar com topo de
		-- grama gera z-fighting e desenha fatias radiais na vista aerea.
		local segmentos = {
			{ escala = 1.0, fracao = 0.36, escurecer = 0.0, material = Enum.Material.Slate },
			{ escala = 0.78, fracao = 0.28, escurecer = 0.12, material = Enum.Material.Basalt },
			{ escala = 0.5, fracao = 0.22, escurecer = 0.22, material = Enum.Material.Slate },
			{ escala = 0.2, fracao = 0.14, escurecer = 0.3, material = Enum.Material.Basalt },
		}
		local cursor = t - 8
		for j, s in ipairs(segmentos) do
			local alturaSeg = profundidade * s.fracao
			local segmento = cilindro(
				"Corpo" .. i .. "_" .. j,
				Vector3.new(cx, cursor - alturaSeg / 2, cz),
				alturaSeg,
				r * 2 * s.escala,
				corPedra:Lerp(Color3.new(0, 0, 0), s.escurecer),
				s.material
			)
			segmento.Parent = m
			cursor -= alturaSeg
		end

		-- Grama: 8 studs de espessura. SmoothPlastic porque a tampa de cilindro
		-- mapeia textura em coordenadas polares: com Grass aparecem fatias radiais.
		local grama = cilindro(
			"Grama" .. i,
			Vector3.new(cx, t - 4, cz),
			8,
			r * 2.06,
			corTopo:Lerp(Color3.new(1, 1, 1), 0.04 * (i - 1)),
			Enum.Material.SmoothPlastic
		)
		grama.Parent = m
		if principal == nil then
			principal = grama
		end
	end

	if comRelevo then
		-- Tres picos assimetricos: blocos girados, sem a tampa circular do
		-- cilindro, para a silhueta de perfil ficar recortada.
		local picos = {
			{ dx = 0.28, dz = 0.06, raioF = 0.44, altura = 52, tipo = detalhe, escala = 2.4 },
			{ dx = -0.32, dz = -0.2, raioF = 0.34, altura = 38, tipo = "arvore", escala = 1.9 },
			{ dx = 0.0, dz = 0.4, raioF = 0.24, altura = 24, tipo = "cristal", escala = 1.7 },
		}
		-- Ilhas menores recebem picos proporcionalmente menores.
		local fator = math.clamp(raio / 180, 0.6, 1.3)
		for i, p in ipairs(picos) do
			local px = centro.X + raio * p.dx
			local pz = centro.Z + raio * p.dz
			local alturaPico = p.altura * fator
			local larguraPico = raio * p.raioF * 2
			-- Mesa em dois blocos (base larga + agulha estreita): um bloco unico
			-- lia como caixa de carga pousada na grama.
			local alturaBase = alturaPico * 0.42
			local base = parte(
				"Pico" .. i,
				Vector3.new(px, topo - 4 + (alturaBase + 4) / 2, pz),
				Vector3.new(larguraPico, alturaBase + 4, larguraPico * 0.78),
				corPedra:Lerp(Color3.new(1, 1, 1), 0.05 * i),
				Enum.Material.Slate
			)
			-- Giro proprio: nenhum pico alinhado com o outro.
			base.CFrame = CFrame.new(base.Position) * CFrame.Angles(0, math.rad(18 + i * 23), 0)
			base.Parent = m
			local alturaAgulha = alturaPico * 0.58
			local agulha = parte(
				"PicoAlto" .. i,
				Vector3.new(px + larguraPico * 0.06, topo - 4 + alturaBase + alturaAgulha / 2, pz - larguraPico * 0.04),
				Vector3.new(larguraPico * 0.6, alturaAgulha, larguraPico * 0.54),
				corPedra:Lerp(Color3.new(1, 1, 1), 0.1 * i),
				Enum.Material.Basalt
			)
			agulha.CFrame = CFrame.new(agulha.Position) * CFrame.Angles(0, math.rad(-12 - i * 17), 0)
			agulha.Parent = m
			-- Detalhe no alto do pico, em escala 1.7 a 2.4.
			detalheIlha(m, Vector3.new(px, topo + alturaPico - 2, pz), p.tipo, p.escala, corDetalhe)
		end
	else
		-- Emergente: um detalhe unico no terraco, sem picos.
		detalheIlha(m, Vector3.new(centro.X + raio * 0.32, topo - 1, centro.Z - raio * 0.26), detalhe, 1.8, corDetalhe)
	end

	-- Cenário puro: nada colide, é tocado, entra em raycast ou projeta sombra.
	for _, peca in ipairs(m:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.Anchored = true
			peca.CanCollide = false
			peca.CanTouch = false
			peca.CanQuery = false
			peca.CastShadow = false
		end
	end

	m.PrimaryPart = principal
	return m
end

-- Anel antigo de Éter: aro segmentado low-poly com cristais neon no aro.
-- Nasce centrado na origem local e é inclinado/posicionado por :PivotTo.
function ModelFactory.anelEter(pos: Vector3, raio: number, inclinacao: number, cor: Color3, corLuz: Color3): Model
	local m = novoModelo("AnelEter")
	local segmentos = 18
	local espessura = raio * 0.075
	local largura = raio * 0.16
	local principal: Part? = nil
	for i = 1, segmentos do
		local angulo = (i - 1) * (math.pi * 2 / segmentos)
		local comprimento = 2 * raio * math.sin(math.pi / segmentos) * 1.04
		local segmento = parte(
			"Aro" .. i,
			Vector3.new(math.cos(angulo) * raio, 0, math.sin(angulo) * raio),
			Vector3.new(comprimento, espessura, largura),
			cor,
			Enum.Material.Slate
		)
		-- Tangente do círculo: o eixo X local acompanha o anel.
		segmento.CFrame = CFrame.new(segmento.Position) * CFrame.Angles(0, -angulo - math.pi / 2, 0)
		segmento.Parent = m
		if principal == nil then
			principal = segmento
		end
	end
	for i = 1, 6 do
		local angulo = (i - 1) * (math.pi * 2 / 6) + 0.3
		local alturaCristal = raio * 0.18
		local cristal = parte(
			"CristalAnel" .. i,
			Vector3.new(math.cos(angulo) * raio, espessura + alturaCristal / 2, math.sin(angulo) * raio),
			Vector3.new(raio * 0.05, alturaCristal, raio * 0.05),
			corLuz,
			Enum.Material.Neon,
			0.1
		)
		cristal.CFrame = CFrame.new(cristal.Position) * CFrame.Angles(math.rad(12), angulo, math.rad(8))
		cristal.Parent = m
	end
	for _, peca in ipairs(m:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.Anchored = true
			peca.CanCollide = false
			peca.CanTouch = false
			peca.CanQuery = false
			peca.CastShadow = false
		end
	end
	m.PrimaryPart = principal
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(math.rad(inclinacao), math.rad(12), math.rad(22)))
	return m
end

-- Coluna de luz etérea: feixe Neon bem translúcido, luz e partículas subindo.
-- `altura` permite o feixe alto que atravessa os anéis antigos de Éter.
function ModelFactory.colunaLuz(pos: Vector3, cor: Color3, altura: number?): Model
	local m = novoModelo("ColunaLuz")
	local h = altura or 60
	-- Largura proporcional: feixe alto e fino lê como luz, não como pilar.
	local largura = math.clamp(h * 0.045, 2.6, 9)
	local feixe = cilindro("Feixe", Vector3.new(0, h / 2, 0), h, largura, cor, Enum.Material.Neon, 0.965)
	decorativo(feixe)
	feixe.CastShadow = false
	feixe.Parent = m
	local nucleo = cilindro("Nucleo", Vector3.new(0, h / 2, 0), h, largura * 0.34, cor, Enum.Material.Neon, 0.86)
	decorativo(nucleo)
	nucleo.CastShadow = false
	nucleo.Parent = m

	local particula = Instance.new("ParticleEmitter")
	particula.Name = "FaiscasSubindo"
	particula.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particula.Rate = 10
	particula.Lifetime = NumberRange.new(3, 5)
	particula.Speed = NumberRange.new(5, 8)
	particula.Size = NumberSequence.new(0.5)
	particula.Transparency = NumberSequence.new(0.3, 1)
	particula.Color = ColorSequence.new(cor)
	particula.LightEmission = 1
	particula.Parent = nucleo

	luz(nucleo, cor, 14, 0.8)

	m.PrimaryPart = feixe
	ModelFactory.assentar(m, pos)
	return m
end

-- Poeira etérea global: o WorldBuilder parenta em Workspace/Terrain.
-- Piso poligonal: um anel de faixas por aresta + miolo circular inscrito.
-- Visto de cima a silhueta e o N-gono exato; o miolo cobre o poligono interno
-- (raio = circunraio interno) para nao sobrar buraco nos vertices.
function ModelFactory.pisoPoligonal(
	nome: string,
	centro: Vector3,
	raio: number,
	lados: number,
	anguloInicial: number,
	cor: Color3,
	material: Enum.Material,
	espessura: number?,
	alturaTopo: number?
): (Model, Part)
	local esp = espessura or 6
	local topo = alturaTopo or 1
	-- Centro rebaixado: topo em `alturaTopo` e base em topo - espessura.
	local centroY = topo - esp / 2
	local modelo = novoModelo(nome)
	local apotema = raio * math.cos(math.pi / lados)
	-- Faixa larga o bastante para esconder a costura do miolo.
	local faixa = math.clamp(apotema * 0.28, 5, 24)
	local aresta = 2 * raio * math.sin(math.pi / lados)
	local passo = 360 / lados
	for i = 0, lados - 1 do
		local a1 = anguloInicial + i * passo
		local meio = math.rad(a1 + passo / 2)
		local dir = Vector3.new(math.cos(meio), 0, math.sin(meio))
		local pos = Vector3.new(centro.X, centroY, centro.Z) + dir * (apotema - faixa / 2)
		local peca = parte("Aresta_" .. i, pos, Vector3.new(aresta, esp, faixa), cor, material)
		-- Local Z aponta para fora: a espessura da faixa segue o raio.
		peca.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(90) - meio, 0)
		peca.CanCollide = true
		peca.CanQuery = true
		peca.Parent = modelo
	end
	local raioMiolo = (apotema - faixa) / math.cos(math.pi / lados) + 0.5
	local miolo = cilindro("Centro", Vector3.new(centro.X, centroY, centro.Z), esp, raioMiolo * 2, cor, material)
	miolo.CanCollide = true
	miolo.CanQuery = true
	miolo.Parent = modelo
	return modelo, miolo
end

-- Ilha satélite decorativa: grama no topo, três camadas de rocha, ponta cônica
-- limpa e um único detalhe (cristal ou árvore). Rotação opcional em Y.
function ModelFactory.ilhaSatelite(centro: Vector3, raio: number, rotY: number?, detalhe: string?): Model
	local m = novoModelo("IlhaSatelite")
	local topo = centro.Y

	-- Grama: cilindro achatado de 2 studs com o topo exatamente em `topo`.
	local grama = cilindro(
		"Grama",
		Vector3.new(centro.X, topo - 1, centro.Z),
		2,
		raio * 2,
		Color3.fromRGB(104, 156, 106),
		Enum.Material.Grass
	)
	grama.Parent = m

	-- Rocha em três camadas (100%, 70% e 40% do raio), descendo ~2,2×raio.
	local camadas = {
		{ escala = 1.0, altura = raio * 0.6 },
		{ escala = 0.7, altura = raio * 0.8 },
		{ escala = 0.4, altura = raio * 0.8 },
	}
	local fundoRocha = topo - 2
	for i, c in ipairs(camadas) do
		local material = if i == 2 then Enum.Material.Basalt else Enum.Material.Slate
		local rocha = cilindro(
			"Rocha" .. i,
			Vector3.new(centro.X, fundoRocha - c.altura / 2, centro.Z),
			c.altura,
			raio * 2 * c.escala,
			Color3.fromRGB(88 - i * 6, 84 - i * 6, 100 - i * 6),
			material
		)
		rocha.Parent = m
		fundoRocha -= c.altura
	end

	-- Ponta rochosa cônica: duas camadas centradas fecham a base sem hastes.
	local ponta1 = cilindro(
		"Ponta",
		Vector3.new(centro.X, fundoRocha - raio * 0.22, centro.Z),
		raio * 0.45,
		raio * 0.55,
		Color3.fromRGB(68, 64, 84),
		Enum.Material.Basalt
	)
	ponta1.Parent = m
	fundoRocha -= raio * 0.45
	local ponta2 = cilindro(
		"PontaFinal",
		Vector3.new(centro.X, fundoRocha - raio * 0.16, centro.Z),
		raio * 0.32,
		raio * 0.28,
		Color3.fromRGB(60, 56, 76),
		Enum.Material.Slate
	)
	ponta2.Parent = m

	-- Um único detalhe no topo: cristal neon inclinado ou árvore pequena.
	if detalhe == "arvore" then
		local arvore = ModelFactory.arvore(
			Vector3.new(centro.X + raio * 0.3, topo, centro.Z - raio * 0.25),
			0.45,
			Color3.fromRGB(58, 138, 76)
		)
		arvore.Name = "ArvoreSatelite"
		arvore.Parent = m
	else
		local cristal = parte(
			"CristalSatelite",
			Vector3.new(centro.X - raio * 0.25, topo + 1.6, centro.Z + raio * 0.15),
			Vector3.new(1.4, 3.2, 1.4),
			Color3.fromRGB(150, 225, 255),
			Enum.Material.Neon,
			0.15
		)
		cristal.CFrame = CFrame.new(cristal.Position) * CFrame.Angles(math.rad(8), math.rad(30), math.rad(10))
		cristal.Parent = m
	end

	-- Rotação em Y ao redor do topo central, sem deslocar a ilha.
	if rotY and rotY ~= 0 then
		local giro = CFrame.new(centro) * CFrame.Angles(0, rotY, 0) * CFrame.new(-centro)
		for _, peca in ipairs(m:GetDescendants()) do
			if peca:IsA("BasePart") then
				peca.CFrame = giro * peca.CFrame
			end
		end
	end

	-- Cenário puro: nada colide, é tocado ou entra em raycast.
	for _, peca in ipairs(m:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.Anchored = true
			peca.CanCollide = false
			peca.CanTouch = false
			peca.CanQuery = false
			peca.CastShadow = false
		end
	end

	m.PrimaryPart = grama
	return m
end

-- Jazida de minério: pedras angulares que colidem e cristais neon verdes.
-- Constrói perto da origem local; o WorldBuilder assenta em (p.X, 1, p.Z).
function ModelFactory.jazida(cor: Color3): Model
	local m = novoModelo("Jazida")

	-- Seis pedras num disco de ~7 x 7: base larga e baixa, sem virar muralha.
	local pedras = {
		{ pos = Vector3.new(0, 0.8, 0), tam = Vector3.new(2.8, 1.6, 2.6), rot = 14 },
		{ pos = Vector3.new(2.4, 0.7, 1.1), tam = Vector3.new(2.0, 1.4, 1.8), rot = 52 },
		{ pos = Vector3.new(-2.5, 0.7, 0.8), tam = Vector3.new(2.2, 1.4, 1.9), rot = 96 },
		{ pos = Vector3.new(0.6, 0.6, -2.6), tam = Vector3.new(2.4, 1.2, 2.0), rot = 33 },
		{ pos = Vector3.new(-1.4, 0.5, 2.6), tam = Vector3.new(1.6, 1.0, 1.4), rot = 74 },
		{ pos = Vector3.new(2.8, 0.4, -2.2), tam = Vector3.new(1.2, 0.8, 1.1), rot = 118 },
	}
	local principal: Part? = nil
	for i, p in ipairs(pedras) do
		local material = if i % 2 == 0 then Enum.Material.Basalt else Enum.Material.Slate
		local pedra = parte("Pedra" .. i, p.pos, p.tam, Color3.fromRGB(72 + i * 3, 74 + i * 3, 88 + i * 3), material)
		-- Três inclinações por eixo: a pedra lê como lasca, não como bloco.
		pedra.CFrame = CFrame.new(p.pos) * CFrame.Angles(math.rad(p.rot * 0.4), math.rad(p.rot), math.rad(p.rot * 0.2))
		pedra.CanCollide = true
		pedra.CanQuery = true
		pedra.CanTouch = false
		pedra.Parent = m
		if principal == nil then
			principal = pedra
		end
	end

	-- Veio raso na base: a cor do ponto tinge o depósito, sem colidir.
	local veioBase = cilindro("VeioBase", Vector3.new(0, 0.1, 0), 0.2, 7, cor, Enum.Material.Neon, 0.55)
	decorativo(veioBase)
	veioBase.Parent = m

	-- Quatro cristais neon verdes entre as pedras (2 a 4 studs), sem colisão.
	local cristais = {
		{ pos = Vector3.new(-1.1, 2.0, -1.2), altura = 3.6 },
		{ pos = Vector3.new(1.5, 1.7, -0.6), altura = 2.8 },
		{ pos = Vector3.new(0.4, 1.5, 1.8), altura = 2.2 },
		{ pos = Vector3.new(-2.0, 1.4, 1.7), altura = 2.4 },
	}
	for i, c in ipairs(cristais) do
		local cristal = parte(
			"Cristal" .. i,
			c.pos,
			Vector3.new(0.9, c.altura, 0.9),
			Color3.fromRGB(120, 230, 170),
			Enum.Material.Neon,
			0.2
		)
		cristal.CFrame = CFrame.new(c.pos) * CFrame.Angles(math.rad(i * 9 - 12), math.rad(i * 24), math.rad(6 * i - 10))
		decorativo(cristal)
		cristal.Parent = m
	end

	m.PrimaryPart = principal
	return m
end

function ModelFactory.poeiraEterea(): ParticleEmitter
	local poeira = Instance.new("ParticleEmitter")
	poeira.Name = "PoeiraEterea"
	poeira.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	poeira.Rate = 30
	poeira.Lifetime = NumberRange.new(6)
	poeira.Speed = NumberRange.new(1.5)
	poeira.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 0.9),
	})
	poeira.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	poeira.Color = ColorSequence.new(Color3.fromRGB(198, 226, 255))
	poeira.LightEmission = 0.25
	poeira.Drag = 0.4
	return poeira
end

-- Cristal de Éter Instável: torre facetada com anéis rúnicos sobre base de pedra.
-- Contrato: base em y = 0, PrimaryPart "CristalEterInstavel" (parte clicável).
function ModelFactory.cristalEter(): Model
	local m = novoModelo("CristalEterInstavel")
	local pedra = Color3.fromRGB(56, 60, 82)
	local cristal = Color3.fromRGB(52, 200, 180)
	local runa = Color3.fromRGB(122, 74, 224)

	-- Base em dois degraus (mesma leitura do asset do Blender).
	local base = cilindro("BaseEter", Vector3.new(0, 0.35, 0), 0.7, 11.0, pedra, Enum.Material.Slate)
	base.Parent = m
	local tampo = cilindro(
		"BaseEterTopo",
		Vector3.new(0, 0.95, 0),
		0.5,
		9.0,
		pedra:Lerp(Color3.new(1, 1, 1), 0.1),
		Enum.Material.Slate
	)
	tampo.Parent = m

	-- Oito runas acesas no topo da base.
	for i = 1, 8 do
		local ang = (i - 1) * math.pi / 4
		local r = 4.35
		local bloco = parte(
			"RunaEter" .. i,
			Vector3.new(math.cos(ang) * r, 0.98, math.sin(ang) * r),
			Vector3.new(0.62, 0.24, 0.2),
			runa,
			Enum.Material.Neon,
			0.1
		)
		bloco.CFrame = CFrame.lookAt(bloco.Position, bloco.Position + Vector3.new(math.cos(ang), 0, math.sin(ang)))
		decorativo(bloco)
		bloco.Parent = m
	end

	-- Torre central: três anéis hexagonais afinando até a ponta.
	-- O lado do hexágono regular é igual ao raio; o painel fica no apótema.
	local function anelPainel(nome: string, raio: number, altura: number, y: number)
		local apotema = raio * math.cos(math.pi / 6)
		for i = 1, 6 do
			local ang = (i - 1) * math.pi / 3
			local pos = Vector3.new(math.cos(ang) * apotema, y, math.sin(ang) * apotema)
			-- Alterna dois tons para o olho ler as facetas mesmo sem textura.
			local tom = if i % 2 == 0 then cristal else cristal:Lerp(Color3.fromRGB(18, 96, 96), 0.32)
			local painel =
				parte(nome .. i, pos, Vector3.new(raio, altura, 0.24), tom, Enum.Material.SmoothPlastic, 0.08)
			painel.CFrame = CFrame.lookAt(pos, pos + Vector3.new(math.cos(ang), 0, math.sin(ang)))
			painel.Parent = m
		end
	end
	anelPainel("PainelEterA", 2.35, 2.6, 2.45)
	anelPainel("PainelEterB", 1.65, 2.2, 4.15)
	anelPainel("PainelEterC", 1.05, 1.7, 5.65)

	local ponta = esfera(
		"PontaEter",
		Vector3.new(0, 7.1, 0),
		Vector3.new(0.75, 1.7, 0.75),
		cristal,
		Enum.Material.SmoothPlastic,
		0.05
	)
	ponta.Parent = m

	-- Três estilhaços inclinados em volta da torre (acima do pedestal).
	for i = 1, 3 do
		local ang = (i - 1) * (math.pi * 2) / 3 + math.rad(30)
		local pos = Vector3.new(math.cos(ang) * 3.35, 3.2, math.sin(ang) * 3.35)
		local estilhaco =
			parte("Estilhaco" .. i, pos, Vector3.new(0.95, 3.1, 0.5), cristal, Enum.Material.SmoothPlastic, 0.12)
		estilhaco.CFrame = CFrame.lookAt(pos, pos + Vector3.new(math.cos(ang), 0, math.sin(ang)))
			* CFrame.Angles(math.rad(12), 0, 0)
		estilhaco.Parent = m
	end

	-- Núcleo: parte clicável e âncora do prompt, visível entre a torre e a ponta.
	local nucleo = esfera(
		"CristalEterInstavel",
		Vector3.new(0, 6.55, 0),
		Vector3.new(1.05, 1.05, 1.05),
		Color3.fromRGB(170, 245, 232),
		Enum.Material.Neon,
		0.35
	)
	nucleo.Parent = m
	luz(nucleo, cristal, 11, 0.7)
	m.PrimaryPart = nucleo
	return Assets3D.aplicar(m, "3d_10_CristalEterInstavel")
end

-- Baú de Códigos & Prêmios (Hub Central da Z1): leitura cartoon, dourado + vermelho.
-- Contrato: base em y = 0, PrimaryPart "BauCodigos", frente para -Z.
function ModelFactory.bauCodigos(): Model
	local m = novoModelo("BauCodigos")
	local ouro = Color3.fromRGB(244, 196, 72)
	local ouroEscuro = Color3.fromRGB(196, 138, 40)
	local vermelho = Color3.fromRGB(214, 62, 74)
	local ciano = Color3.fromRGB(96, 236, 255)
	local pedra = Color3.fromRGB(58, 62, 82)

	-- Corpo vermelho com faixas douradas: silhueta de baú de recompensa.
	local corpo =
		parte("BauCodigos", Vector3.new(0, 1.35, 0), Vector3.new(4.4, 2.1, 2.9), vermelho, Enum.Material.SmoothPlastic)
	corpo.Parent = m
	local tampa =
		parte("TampaBau", Vector3.new(0, 2.72, 0), Vector3.new(4.55, 1.2, 3.0), ouro, Enum.Material.SmoothPlastic)
	tampa.Parent = m
	-- Faixas verticais e travessa superior douradas.
	for _, x in ipairs({ -1.62, 1.62 }) do
		local faixa = parte(
			"FaixaBau" .. tostring(x),
			Vector3.new(x, 1.5, 0),
			Vector3.new(0.42, 2.5, 3.0),
			ouro,
			Enum.Material.Metal
		)
		faixa.Parent = m
	end
	local travessa =
		parte("TravessaBau", Vector3.new(0, 2.35, 0), Vector3.new(4.6, 0.3, 3.05), ouroEscuro, Enum.Material.Metal)
	travessa.Parent = m
	-- Fecho ciano: o "prêmio" que o jogador enxerga de longe.
	local fecho =
		parte("FechoBau", Vector3.new(0, 2.2, -1.53), Vector3.new(0.9, 0.9, 0.22), ciano, Enum.Material.Neon, 0.05)
	fecho.Parent = m
	local centroFecho = esfera(
		"NucleoFecho",
		Vector3.new(0, 2.2, -1.62),
		Vector3.new(0.35, 0.35, 0.35),
		Color3.new(1, 1, 1),
		Enum.Material.Neon
	)
	centroFecho.Parent = m
	-- Pés de pedra: o baú não "flutua" no piso da praça.
	for _, desloc in ipairs({
		Vector3.new(-1.8, 0.2, -1.1),
		Vector3.new(1.8, 0.2, -1.1),
		Vector3.new(-1.8, 0.2, 1.1),
		Vector3.new(1.8, 0.2, 1.1),
	}) do
		local pe = parte("PeBau", Vector3.new(0, 0, 0) + desloc, Vector3.new(0.6, 0.4, 0.6), pedra, Enum.Material.Slate)
		pe.Parent = m
	end

	-- Moedas espalhadas no chão (decorativas, sem colisão) e dois cristais.
	for i = 1, 10 do
		local ang = (i - 1) * (math.pi * 2) / 10
		local raio = 3.1 + (i % 3) * 0.35
		local moeda = cilindro(
			"Moeda" .. i,
			Vector3.new(math.cos(ang) * raio, 0.08, math.sin(ang) * raio * 0.75),
			0.12,
			0.62,
			ouro,
			Enum.Material.Neon
		)
		decorativo(moeda)
		moeda.CFrame *= CFrame.Angles(0, ang, 0)
		moeda.Parent = m
	end
	for i = 1, 2 do
		local lado = if i == 1 then -1 else 1
		local baseCristal = parte(
			"CristalPremio" .. i,
			Vector3.new(lado * 3.3, 0.95, 1.15),
			Vector3.new(0.65, 1.9, 0.65),
			ciano,
			Enum.Material.Neon,
			0.18
		)
		baseCristal.CFrame *= CFrame.Angles(math.rad(lado * 10), math.rad(lado * 18), 0)
		baseCristal.Parent = m
	end

	luz(corpo, ciano, 12, 0.75)
	m.PrimaryPart = corpo
	return Assets3D.aplicar(m, "3d_27_BauCodigos")
end

-- ===== Acessos aos assets 3D para os spawns dinâmicos =====

-- Visual do ovo: o pedestal estático guarda o PontoOvo e o servidor clona aqui.
function ModelFactory.ovoVisual(chave: string): Model?
	local nomes = {
		Pedra = "3d_04_OvoPedra",
		Cristalino = "3d_05_OvoCristalino",
		Cosmico = "3d_06_OvoCosmico",
	}
	local visual = Assets3D.clonar(nomes[chave] or "")
	if visual then
		-- O clone nasce solto e cai; o ovo é estático e fica no pedestal.
		for _, peca in ipairs(visual:GetDescendants()) do
			if peca:IsA("BasePart") then
				peca.Anchored = true
				peca.CanCollide = false
				peca.CanTouch = false
				peca.CanQuery = false
			end
		end
	end
	return visual
end

-- Mapa dos 13 pets do catálogo para os 12 modelos ativos.
function ModelFactory.petVisual(nome: string): Model?
	local nomes = {
		["Golem de Rocha"] = "3d_17_PetGolem",
		["Cristalito"] = "3d_18_PetCristalito",
		["Guardião de Magma"] = "3d_19_PetGuardiao",
		["Titã Ancestral"] = "3d_20_PetDourado",
		["Tita Ancestral"] = "3d_20_PetDourado",
		["Sprite Azul"] = "3d_17_PetRaposaCristalina",
		["Prisma Vivo"] = "3d_16_PetCristalito",
		["Fênix de Quartzo"] = "3d_20_PetFenix",
		["Fenix de Quartzo"] = "3d_20_PetFenix",
		["Dragão Prismático"] = "3d_19_PetDragaoPrismatico",
		["Dragao Prismatico"] = "3d_19_PetDragaoPrismatico",
		["Orbe Astral"] = "3d_18_PetCorujaCosmica",
		["Cometa"] = "3d_21_PetDragaoPrismatico",
		["Nebulosa"] = "3d_21_PetEtereo",
		["Entidade Celestial"] = "3d_22_PetCoruja",
		["Fragmento Estelar"] = "3d_18_PetCorujaCosmica",
	}
	return Assets3D.clonar(nomes[nome] or "")
end

-- Meteorito 3D: o servidor usa o PrimaryPart como a "pedra" com HP.
function ModelFactory.meteorito(): Model?
	local m = Assets3D.clonar("3d_26_Meteorito")
	if not m then
		return nil
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
	end
	return m
end

-- Moeda gigante do hub: visual 3D ancorado; o giro é do controlador do cliente.
function ModelFactory.moeda(): Model?
	local m = Assets3D.clonar("3d_25_MoedaGigante")
	if not m then
		return nil
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
	end
	return m
end

return ModelFactory
