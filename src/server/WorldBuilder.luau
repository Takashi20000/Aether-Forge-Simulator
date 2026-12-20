--!strict
-- Monta o mundo do Aether Forge com peças nativas: ilhas, vila, pontes e estações.
local RunService = game:GetService("RunService")
local IconsConfig = require(game:GetService("ReplicatedStorage").Shared.config.IconsConfig)
local Config = require(game.ReplicatedStorage.Shared.GameConfig)
local ModelFactory = require(game.ReplicatedStorage.Shared.ModelFactory)
local Blueprint = require(game.ReplicatedStorage.Shared.world.Blueprint)

-- Títulos de exibição das ilhas: acento e nome bonito, sem depender do config.
-- (GameConfig/Blueprint ficam com chaves sem acento; a placa mostra isto.)
local TITULOS_ILHA = {
	"ZONA 1 · Clareira da Forja",
	"ZONA 2 · Vale Cristalino",
	"ZONA 3 · Cidadela Cósmica",
}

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
-- Na segunda passada o limite cai para 7,0 para completar a cota da zona.
local function longeDeCristais(pos: Vector3, lista: { Vector3 }, minimo: number?): boolean
	local limite = minimo or 9.5
	for _, c in ipairs(lista) do
		local dx = pos.X - c.X
		local dz = pos.Z - c.Z
		if math.sqrt(dx * dx + dz * dz) < limite then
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

-- Placa padrão do mundo: 9 x 2,8 studs (escala métrica), texto autoajustado.
-- TextScaled + UITextSizeConstraint (28/10) mantém a leitura sem estourar a caixa.
-- O traço é escuro de propósito: separa a placa do céu claro sem lavar o texto.
local function etiqueta(
	pai: Instance,
	titulo: string,
	subtitulo: string,
	_cor: Color3,
	altura: number,
	_tamanho: UDim2?,
	maxDistancia: number?,
	fonte: number?
): BillboardGui
	local bg = Instance.new("BillboardGui")
	bg.Name = "Etiqueta"
	bg.Size = UDim2.new(9, 0, 2.8, 0) -- 9 x 2,8 studs em qualquer distância
	bg.StudsOffsetWorldSpace = Vector3.new(0, altura, 0)
	bg.AlwaysOnTop = false
	bg.LightInfluence = 0.2
	bg.MaxDistance = maxDistancia or 38
	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.new(1, 0, 1, 0)
	fundo.BackgroundColor3 = Color3.fromRGB(14, 18, 26)
	fundo.BackgroundTransparency = 0.12
	fundo.Parent = bg
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 14)
	canto.Parent = fundo
	-- Traço escuro (não na cor da zona): contorno limpo em fundo claro de céu.
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(6, 8, 14)
	borda.Thickness = 2.5
	borda.Transparency = 0.05
	borda.Parent = fundo
	local tituloLabel = Instance.new("TextLabel")
	tituloLabel.Name = "Titulo"
	tituloLabel.Size = UDim2.new(1, -16, 0.6, 0)
	tituloLabel.Position = UDim2.new(0, 8, 0, 2)
	tituloLabel.BackgroundTransparency = 1
	-- Separador único do mundo: "—" vira "·" (padrão das placas).
	tituloLabel.Text = string.gsub(titulo, " — ", " · ")
	tituloLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	tituloLabel.TextStrokeColor3 = Color3.fromRGB(15, 15, 20)
	tituloLabel.TextStrokeTransparency = 0.1
	tituloLabel.TextScaled = true
	tituloLabel.TextWrapped = false
	tituloLabel.Font = Enum.Font.GothamBold
	tituloLabel.TextXAlignment = Enum.TextXAlignment.Center
	local limiteTitulo = Instance.new("UITextSizeConstraint")
	limiteTitulo.MaxTextSize = 28
	limiteTitulo.MinTextSize = 10
	limiteTitulo.Parent = tituloLabel
	tituloLabel.Parent = fundo
	local subLabel = Instance.new("TextLabel")
	subLabel.Name = "Subtitulo"
	subLabel.Size = UDim2.new(1, -16, 0.32, 0)
	subLabel.Position = UDim2.new(0, 8, 0.64, 0)
	subLabel.BackgroundTransparency = 1
	subLabel.Text = subtitulo
	subLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	subLabel.TextStrokeColor3 = Color3.fromRGB(15, 15, 20)
	subLabel.TextStrokeTransparency = 0.15
	subLabel.TextScaled = true
	subLabel.TextWrapped = false
	subLabel.Font = Enum.Font.Gotham
	subLabel.TextXAlignment = Enum.TextXAlignment.Center
	local limiteSub = Instance.new("UITextSizeConstraint")
	limiteSub.MaxTextSize = 22
	limiteSub.MinTextSize = 9
	limiteSub.Parent = subLabel
	subLabel.Parent = fundo
	-- Fonte opcional = TETO do TextScaled: o texto nunca estoura a caixa de 9 studs.
	if fonte then
		limiteTitulo.MaxTextSize = math.min(fonte, 28)
		limiteSub.MaxTextSize = math.min(math.max(10, fonte * 0.7), 22)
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
		70 -- alcance curto: some ao longe e não invade a Sala VIP vizinha
	)
	placa.Name = "PlacaRebirth"
	-- Caixa menor: fica colada à estação e libera o enquadramento da cúpula VIP.
	placa.Size = UDim2.new(7, 0, 2.2, 0)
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

-- Snap de assentamento: mede a base real (AABB de cada peça) e cola no piso pedido.
-- Cilindro girado engana o pivô: aqui a folga é medida, não presumida.
local function assentarEm(modelo: Model, posicao: Vector3, rotY: number?): Model
	ModelFactory.assentar(modelo, posicao, rotY)
	local minY = math.huge
	for _, peca in ipairs(modelo:GetDescendants()) do
		if peca:IsA("BasePart") then
			local _, _, _, _, _, _, r10, r11, r12 = peca.CFrame:GetComponents()
			local meia = peca.Size / 2
			local meiaY = math.abs(r10) * meia.X + math.abs(r11) * meia.Y + math.abs(r12) * meia.Z
			minY = math.min(minY, peca.Position.Y - meiaY)
		end
	end
	if minY < math.huge then
		local ajuste = posicao.Y - minY
		if math.abs(ajuste) > 0.001 then
			modelo:PivotTo(modelo:GetPivot() + Vector3.new(0, ajuste, 0))
		end
	end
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

-- Anel baixo do Baú de Códigos: 24 segmentos finos, sem disco ciano chapado.
local function criarAnelBau(pai: Instance, pos: Vector3): { BasePart }
	local pecas: { BasePart } = {}
	local raio = 10.5
	local qtd = 24
	for i = 0, qtd - 1 do
		local ang = (i / qtd) * math.pi * 2
		local seg = parte(
			pai,
			"AnelBauCodigos",
			Vector3.new(pos.X + math.cos(ang) * raio, 1.05, pos.Z + math.sin(ang) * raio),
			Vector3.new(2.5, 0.05, 0.42),
			Color3.fromRGB(96, 236, 255),
			Enum.Material.Neon,
			0.55
		)
		seg.CFrame = CFrame.new(seg.Position) * CFrame.Angles(0, -(ang + math.pi / 2), 0)
		seg.CanCollide = false
		seg.CanTouch = false
		seg.CanQuery = false
		seg.CastShadow = false
		table.insert(pecas, seg)
	end
	return pecas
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

-- Índice da zona mais próxima do ponto: escolhe a paleta das ilhas distantes.
local function zonaMaisProxima(pos: Vector3): number
	local indice = 1
	local menor = math.huge
	for i, zona in ipairs(Config.Zonas) do
		local dx = pos.X - zona.Centro.X
		local dz = pos.Z - zona.Centro.Z
		local d = dx * dx + dz * dz
		if d < menor then
			menor = d
			indice = i
		end
	end
	return indice
end

-- Nuvens: mar único bem abaixo das ilhas + bancos achatados entre -35 e -105.
local function nuvens(root: Instance)
	-- Plano base: uma única Part tem limite de 2048 studs por eixo, então o
	-- "10000 de lado" é montado como grade 5x5 de blocos encostados (passo =
	-- 2048, sem sobreposição). Sobrepor mancha a emenda: duas faces
	-- translúcidas empilhadas ficam mais opacas e desenham uma linha clara.
	local mar = Instance.new("Folder")
	mar.Name = "MarDeNuvens"
	mar.Parent = root
	for ix = -2, 2 do
		for iz = -2, 2 do
			local bloco = parte(
				mar,
				"Bloco",
				Vector3.new(ix * 2048, -165, iz * 2048),
				Vector3.new(2048, 4, 2048),
				Color3.fromRGB(180, 204, 232),
				Enum.Material.SmoothPlastic,
				0.78
			)
			-- Decorativo: não colide, não é tocado, não entra em raycast nem deixa sombra.
			bloco.CanCollide = false
			bloco.CanQuery = false
			bloco.CanTouch = false
			bloco.CastShadow = false
		end
	end

	-- Bancos: 26 esferas achatadas em anel irregular, com altitude alternada.
	local pasta = Instance.new("Folder")
	pasta.Name = "Nuvens"
	pasta.Parent = root
	for i = 1, 26 do
		local angulo = (i - 1) * (math.pi * 2 / 26) + 0.28 + (i % 3) * 0.05
		local raio = 320 + (i % 6) * 145
		local pos = Vector3.new(math.cos(angulo) * raio, -35 - (i % 5) * 17, math.sin(angulo) * raio)
		if longeDasIlhas(pos, 90) then
			local nuvem = parte(
				pasta,
				"NuvemBanco" .. i,
				pos,
				Vector3.new(280 + (i % 5) * 80, 10 + (i % 3) * 4, 240 + (i % 4) * 70),
				Color3.fromRGB(226, 236, 250),
				Enum.Material.SmoothPlastic,
				0.45 + (i % 4) * 0.04
			)
			-- Achatado: Shape Ball com eixo Y baixo simula cúmulo, não bolha.
			nuvem.Shape = Enum.PartType.Ball
			nuvem.CanCollide = false
			nuvem.CanQuery = false
			nuvem.CanTouch = false
			nuvem.CastShadow = false
		end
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

-- Chão sob um ponto no modo híbrido: o mapa fixo já está montado, então o
-- raycast só precisa ignorar os cristais runtime e as jazidas estáticas.
local function chaoRuntime(x: number, z: number, pastaCristais: Instance?, pastaJazidas: Instance?): number?
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Exclude
	local ignorar: { Instance } = {}
	if pastaCristais then
		table.insert(ignorar, pastaCristais)
	end
	if pastaJazidas then
		table.insert(ignorar, pastaJazidas)
	end
	filtro.FilterDescendantsInstances = ignorar
	filtro.IgnoreWater = true
	local hit = workspace:Raycast(Vector3.new(x, 40, z), Vector3.new(0, -60, 0), filtro)
	return if hit then hit.Position.Y else nil
end

-- Cristais dinâmicos: distribui a cota de cada zona entre as jazidas do mapa
-- fixo e clona o visual 3D correspondente.
local function povoarCristais(root: Folder, mapa: Folder)
	local cristais = root:FindFirstChild("Cristais")
	if not cristais then
		return
	end
	local jazidas = mapa:FindFirstChild("Jazidas")
	local nomes = {
		"3d_07_CristalPedraAmbar",
		"3d_08_CristalEsmeraldaTurquesa",
		"3d_09_CristalCosmicoObsidiana",
	}
	local porZona: { [number]: { any } } = { [1] = {}, [2] = {}, [3] = {} }
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo == "jazida" then
			table.insert(porZona[Blueprint.ZonaDe(p)], p)
		end
	end
	local rng = Random.new()
	for i = 1, 3 do
		local zona = Config.Zonas[i]
		local quantidade = zona.Cristais
		local por = math.floor(quantidade / 3)
		local resto = quantidade - por * 3
		local n = 0
		local usados: { Vector3 } = {}
		for j, p in ipairs(porZona[i]) do
			local alvo = por + (if j <= resto then 1 else 0)
			for _ = 1, alvo do
				n += 1
				-- Tenta até 32 posições: 24 na regra normal e 8 com separação menor
				-- para fechar a cota da zona sem encostar em estruturas.
				local escolhido: Vector3? = nil
				for tentativa = 1, 32 do
					local raio = if tentativa <= 24 then 8 + rng:NextNumber() * 10 else 8 + rng:NextNumber() * 16
					local separacao = if tentativa <= 24 then 9.5 else 7.0
					local angulo = rng:NextNumber() * math.pi * 2
					local cx = p.X + math.cos(angulo) * raio
					local cz = p.Z + math.sin(angulo) * raio
					local candidato = Vector3.new(cx, 0, cz)
					if not estruturaProxima(candidato) and longeDeCristais(candidato, usados, separacao) then
						local cy = chaoRuntime(cx, cz, cristais, jazidas)
						if cy then
							escolhido = Vector3.new(cx, cy, cz)
							break
						end
					end
				end
				if not escolhido then
					n -= 1
					continue
				end
				local x, y, z = escolhido.X, escolhido.Y, escolhido.Z
				table.insert(usados, Vector3.new(x, 0, z))
				local nome = "Cristal_Z" .. i .. "_" .. n
				local cluster = ModelFactory.cristal(zona.Cor:Lerp(Color3.new(1, 1, 1), 0.05), 1, nomes[i])
				cluster.Name = nome
				ModelFactory.assentar(cluster, Vector3.new(x, y, z), rng:NextNumber() * math.pi * 2)
				local nucleo = cluster:FindFirstChild("Nucleo")
				if nucleo and nucleo:IsA("BasePart") then
					nucleo.Name = nome
					nucleo:SetAttribute("Vida", Config.CristalVida)
					nucleo:SetAttribute("MaxVida", Config.CristalVida)
					nucleo:SetAttribute("Zona", i)
					nucleo:SetAttribute("GroundY", y)
					cluster:SetAttribute("GroundY", y)
					local clique = Instance.new("ClickDetector")
					clique.MaxActivationDistance = Config.Extrator.Raio
					clique.Parent = nucleo
					prompt(nucleo, "Extrair Fragmentos", math.min(Config.Extrator.Raio, 12))
					local pp = nucleo:FindFirstChildOfClass("ProximityPrompt")
					if pp then
						pp.RequiresLineOfSight = false
						pp.MaxActivationDistance = math.min(Config.Extrator.Raio, 12)
					end
				end
				cluster.Parent = cristais
			end
		end
	end
end

-- ===== Normalização do mapa fixo (Etapa A) =====
-- O MapaFixo vem do .rbxm com peças antigas e escalas do lote 1. Ajustamos em
-- runtime para a correção valer no Play e no rojo build sem re-salvar o modelo.

local function caixaDe(inst: Instance): (CFrame, Vector3)
	if inst:IsA("Model") then
		return inst:GetBoundingBox()
	end
	if inst:IsA("BasePart") then
		return inst.CFrame, inst.Size
	end
	return CFrame.new(), Vector3.zero
end

local function minYDe(inst: Instance): number
	local menor = math.huge
	local function considerar(p: BasePart)
		-- A linha Y da matriz de rotação projeta a altura real no mundo.
		local _, _, _, _, _, _, r10, r11, r12 = p.CFrame:GetComponents()
		local meia = math.abs(r10) * p.Size.X * 0.5 + math.abs(r11) * p.Size.Y * 0.5 + math.abs(r12) * p.Size.Z * 0.5
		menor = math.min(menor, p.Position.Y - meia)
	end
	if inst:IsA("BasePart") then
		considerar(inst)
	elseif inst:IsA("Model") then
		for _, p in ipairs(inst:GetDescendants()) do
			if p:IsA("BasePart") then
				considerar(p)
			end
		end
	end
	return if menor == math.huge then 0 else menor
end

local function moverY(inst: Instance, delta: number)
	if math.abs(delta) < 1e-4 then
		return
	end
	if inst:IsA("Model") then
		inst:PivotTo(inst:GetPivot() + Vector3.new(0, delta, 0))
	elseif inst:IsA("BasePart") then
		inst.Position += Vector3.new(0, delta, 0)
	end
end

local function assentar(inst: Instance, y: number)
	moverY(inst, y - minYDe(inst))
end

-- A Model pode ter peças invisíveis giradas que inflam a AABB. Para assentar
-- o visual, medimos o maior MeshPart visível e movemos o Model inteiro por ele.
local function meshPrincipal(inst: Instance): BasePart?
	local escolhido: BasePart? = nil
	local maior = 0
	local function considerar(p: BasePart)
		if p.Transparency >= 1 then
			return
		end
		local volume = p.Size.X * p.Size.Y * p.Size.Z
		if volume > maior then
			maior = volume
			escolhido = p
		end
	end
	if inst:IsA("BasePart") then
		considerar(inst)
	elseif inst:IsA("Model") then
		for _, p in ipairs(inst:GetDescendants()) do
			if p:IsA("BasePart") then
				considerar(p)
			end
		end
	end
	return escolhido
end

local function minYDaPeca(p: BasePart): number
	local _, _, _, _, _, _, r10, r11, r12 = p.CFrame:GetComponents()
	local meia = math.abs(r10) * p.Size.X * 0.5 + math.abs(r11) * p.Size.Y * 0.5 + math.abs(r12) * p.Size.Z * 0.5
	return p.Position.Y - meia
end

local function maxYDaPeca(p: BasePart): number
	local _, _, _, _, _, _, r10, r11, r12 = p.CFrame:GetComponents()
	local meia = math.abs(r10) * p.Size.X * 0.5 + math.abs(r11) * p.Size.Y * 0.5 + math.abs(r12) * p.Size.Z * 0.5
	return p.Position.Y + meia
end

local function assentarMesh(inst: Instance, y: number)
	local mesh = meshPrincipal(inst)
	if not mesh then
		assentar(inst, y)
		return
	end
	moverY(inst, y - minYDaPeca(mesh))
end

local function escalar(inst: Instance, fator: number)
	if math.abs(fator - 1) < 1e-4 then
		return
	end
	if inst:IsA("Model") then
		inst:ScaleTo(inst:GetScale() * fator)
	elseif inst:IsA("BasePart") then
		inst.Size *= fator
	end
end

local function chaoSob(x: number, z: number, ignorar: { Instance }): number?
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Exclude
	filtro.FilterDescendantsInstances = ignorar
	filtro.IgnoreWater = true
	local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), filtro)
	return if hit then hit.Position.Y else nil
end

local function removerFilho(pai: Instance, nome: string)
	local item = pai:FindFirstChild(nome)
	if item then
		item:Destroy()
	end
end

-- MesaGear, Forja e Fusão: escala uniforme pela largura, base no chão e uma
-- caixa invisível de colisão no lugar das placas antigas.
local function normalizarEstacoes(estacoes: Folder)
	type Alvo = { Estacao: string, Visual: string, Largura: number, Hitbox: string }
	local alvos: { Alvo } = {
		{ Estacao = "BancadaDecor", Visual = "Visual_3d_01_MesaGear", Largura = 9.5, Hitbox = "ColisaoMesaGear" },
		{ Estacao = "ForjaDecor", Visual = "Visual_3d_02_ForjaArcana", Largura = 10.5, Hitbox = "ColisaoForja" },
		{ Estacao = "FusaoDecor", Visual = "Visual_3d_07_MaquinaFusao", Largura = 14.0, Hitbox = "ColisaoFusao" },
	}
	for _, alvo in ipairs(alvos) do
		for _, estacao in ipairs(estacoes:GetChildren()) do
			if estacao.Name == alvo.Estacao and estacao:IsA("Model") then
				local visual = estacao:FindFirstChild(alvo.Visual, true)
				if visual and (visual:IsA("Model") or visual:IsA("BasePart")) then
					local _, tamAntes = caixaDe(visual)
					local fator = alvo.Largura / math.max(tamAntes.X, 1e-3)
					escalar(visual, fator)
					local cf, tam = caixaDe(visual)
					local chao = chaoSob(cf.Position.X, cf.Position.Z, { estacao }) or (cf.Position.Y - tam.Y * 0.5)
					assentarMesh(visual, chao)
					local meshFinal = meshPrincipal(visual)
					local cfFinal: CFrame, tamFinal: Vector3
					if meshFinal then
						cfFinal, tamFinal = caixaDe(meshFinal)
					else
						cfFinal, tamFinal = caixaDe(visual)
					end
					local tamanho = Vector3.new(tamFinal.X * 0.82, tamFinal.Y * 0.9, tamFinal.Z * 0.82)
					local existente = estacao:FindFirstChild(alvo.Hitbox)
					local hitbox: BasePart
					if existente and existente:IsA("BasePart") then
						hitbox = existente
					else
						local novo = Instance.new("Part")
						novo.Name = alvo.Hitbox
						novo.Anchored = true
						novo.Transparency = 1
						novo.CanCollide = true
						novo.CanTouch = true
						novo.CanQuery = true
						novo.Parent = estacao
						hitbox = novo
					end
					hitbox.Size = tamanho
					hitbox.CFrame = CFrame.new(cfFinal.Position.X, chao + tamanho.Y * 0.5, cfFinal.Position.Z)
					for _, p in ipairs(estacao:GetDescendants()) do
						if p:IsA("BasePart") and p ~= hitbox then
							p.CanCollide = false
							p.CanTouch = false
							p.CanQuery = false
						end
					end
					estacao:SetAttribute("EtapaA", true)
				end
			end
		end
	end
end

-- O altar 3D é irmão do santuário dentro de Estacoes. A plataforma central é o
-- piso real: assentamos o mesh nela e deixamos o prompt acima do tampo.
-- Apoia o templo 3D no piso real da plataforma e garante colisão nas peças.
local function apoiarTemplo(sant: Model, piso: number)
	for _, nome in ipairs({ "Degrau1", "Degrau2", "Degrau3", "Plataforma" }) do
		local degrau = sant:FindFirstChild(nome, true)
		if degrau and degrau:IsA("BasePart") then
			degrau.Transparency = 0
			degrau.Color = Color3.fromRGB(118, 112, 104)
			degrau.Material = Enum.Material.Slate
			degrau.Anchored = true
			degrau.CanCollide = true
			degrau.CanTouch = true
			degrau.CanQuery = true
			degrau.CastShadow = true
		end
	end
	local ilha = sant:FindFirstChild("Visual_3d_08_SantuarioEter", true)
	if ilha and (ilha:IsA("Model") or ilha:IsA("BasePart")) then
		-- A malha da ilha tem um espeto central comprido: o BottomY do bounding
		-- box fica ~30% abaixo da base larga visível. Medido com os vértices do
		-- EditableMesh, a base visível começa em minY + 0,30 * altura da malha.
		-- O bbox do Model gira os eixos (Y=24,8 / Z=34,1); o Size.Y da MeshPart
		-- (34,1) é a altura local usada na medição. Assentar pelo bbox deixava
		-- ~10 studs de vão; usamos a base visível para fechar o vão sem subir a
		-- ilha sobre o cristal do pedestal.
		local meshIlha = meshPrincipal(ilha)
		local _, tamanhoIlha = caixaDe(ilha)
		local alturaIlha = if meshIlha then meshIlha.Size.Y else tamanhoIlha.Y
		moverY(ilha, piso - (minYDe(ilha) + alturaIlha * 0.30))
		for _, p in ipairs(ilha:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = true
				p.CanTouch = true
				p.CanQuery = true
			end
		end
		if ilha:IsA("Model") then
			local mesh = meshPrincipal(ilha)
			if mesh then
				ilha.PrimaryPart = mesh
			end
		end
		ilha:SetAttribute("EtapaA", true)
	end
	sant:SetAttribute("EtapaA", true)
end

local function normalizarAltar(estacoes: Folder)
	local altar = estacoes:FindFirstChild("Visual_3d_03_AltarRebirth")
		or estacoes:FindFirstChild("3d_03_AltarRebirth", true)
	local santuarioPrincipal = estacoes:FindFirstChild("SantuarioRebirth")
	if not altar and not santuarioPrincipal then
		return
	end
	local pisoPlatform: number? = nil
	if santuarioPrincipal and santuarioPrincipal:IsA("Model") then
		local plataforma = santuarioPrincipal:FindFirstChild("Plataforma", true)
		if plataforma and plataforma:IsA("BasePart") then
			pisoPlatform = plataforma.Position.Y + plataforma.Size.Y * 0.5
		end
	end
	local alvoCentro = Vector3.new(0, 1, -92)
	if altar and (altar:IsA("Model") or altar:IsA("BasePart")) then
		local cf, _ = caixaDe(altar)
		alvoCentro = cf.Position
	elseif santuarioPrincipal and santuarioPrincipal:IsA("Model") then
		alvoCentro = santuarioPrincipal:GetPivot().Position
	end
	local pisoFinal: number = pisoPlatform
		or (if altar then chaoSob(alvoCentro.X, alvoCentro.Z, { altar }) else nil)
		or 1
	if altar and (altar:IsA("Model") or altar:IsA("BasePart")) then
		for _, p in ipairs(altar:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Transparency = 0
				p.Anchored = true
				p.CanCollide = true
				p.CanTouch = true
				p.CanQuery = true
			end
		end
		assentarMesh(altar, pisoFinal + 0.02)
		if altar:IsA("Model") then
			local mesh = meshPrincipal(altar)
			if mesh then
				altar.PrimaryPart = mesh
			end
		end
		altar:SetAttribute("EtapaA", true)
	end
	-- Altura real do topo do pedestal de cristal (Z1), medido pelas peças visíveis.
	local meshAltar = if altar then meshPrincipal(altar) else nil
	local topoPedestal = if meshAltar then maxYDaPeca(meshAltar) else nil
	-- O templo assenta no piso da plataforma nas 3 zonas; subir até o topo do
	-- pedestal escondia o cristal dentro da ilha. O prompt continua acima do
	-- pedestal (topoPedestal), sem colisão.
	for _, sant in ipairs(estacoes:GetChildren()) do
		if sant:IsA("Model") and string.sub(sant.Name, 1, 9) == "Santuario" then
			apoiarTemplo(sant, pisoFinal)
		end
	end
	-- O prompt flutua acima do tampo, sem colisão para não prender o jogador.
	local topo = topoPedestal or (pisoFinal + 4)
	local prompts = {
		estacoes:FindFirstChild("AltarRebirth"),
		estacoes:FindFirstChild("AltarZ2"),
		estacoes:FindFirstChild("AltarZ3"),
	}
	for _, promptPart in ipairs(prompts) do
		if promptPart and promptPart:IsA("BasePart") then
			promptPart.Transparency = 1
			promptPart.CanCollide = false
			promptPart.CanTouch = false
			promptPart.CanQuery = false
			promptPart.Position = Vector3.new(promptPart.Position.X, topo + 1.2, promptPart.Position.Z)
			local pp = promptPart:FindFirstChildOfClass("ProximityPrompt")
			if pp then
				pp.MaxActivationDistance = 16
				pp.RequiresLineOfSight = false
				pp.ActionText = "Rebirth"
				pp.ObjectText = "Altar de Rebirth"
			end
		end
	end
end

-- Ovos: PontoOvo no topo do tampo, billboard ancorado no ponto e prompt único.
local function normalizarOvos(estacoes: Folder)
	for _, ovo in ipairs(estacoes:GetChildren()) do
		if ovo.Name:sub(1, 4) == "Ovo_" then
			local pedestal = ovo:FindFirstChild("Pedestal", true)
			local pontoOvo = ovo:FindFirstChild("PontoOvo", true)
			if pedestal and pedestal:IsA("BasePart") and pontoOvo and pontoOvo:IsA("BasePart") then
				local topo = pedestal.Position.Y + pedestal.Size.X * 0.5
				pontoOvo.Position = Vector3.new(pedestal.Position.X, topo + 0.15, pedestal.Position.Z)
				pontoOvo.Transparency = 1
				pontoOvo.CanCollide = false
				pontoOvo.CanTouch = true
				pontoOvo.CanQuery = true
				-- Ponto de interação no MEIO do ovo (base + metade da altura 1.35x).
				local centroOvo = pontoOvo.Position + Vector3.new(0, 1.45, 0)
				-- Prompt preso ao centro real do ovo (alcance confortável).
				local ancora = ovo:FindFirstChild("PromptAnchorOvo")
				if not (ancora and ancora:IsA("BasePart")) then
					local nova = Instance.new("Part")
					nova.Name = "PromptAnchorOvo"
					nova.Anchored = true
					nova.CanCollide = false
					nova.CanTouch = false
					nova.CanQuery = false
					nova.Transparency = 1
					nova.Size = Vector3.new(1, 1, 1)
					nova.Parent = ovo
					ancora = nova
				end
				if ancora and ancora:IsA("BasePart") then
					ancora.Position = centroOvo
					ancora.Anchored = true
					ancora.CanCollide = false
					ancora.CanTouch = false
					ancora.CanQuery = false
					ancora.Transparency = 1
				end
				for _, bg in ipairs(ovo:GetDescendants()) do
					if bg:IsA("BillboardGui") then
						bg.Adornee = pontoOvo
						-- 35% menor que o billboard antigo (430x132), entre a BarraTopo e o prompt.
						bg.StudsOffsetWorldSpace = Vector3.new(0, 6.4, 0)
						bg.Size = UDim2.fromOffset(280, 86)
						bg.MaxDistance = 40
						bg.AlwaysOnTop = false
						bg.LightInfluence = 0.15
						for _, txt in ipairs(bg:GetDescendants()) do
							if txt:IsA("TextLabel") then
								txt.TextScaled = true
								txt.TextWrapped = true
								txt.Font = Enum.Font.GothamBold
								txt.TextStrokeTransparency = 0.25
								-- O billboard salvo dava 60% ao título e só 32% ao subtítulo;
								-- rebalanceia para 30px de título + 49px de preço/raridades.
								if txt.Name == "Titulo" then
									txt.Size = UDim2.new(1, -16, 0, 30)
									txt.Position = UDim2.new(0, 8, 0, 3)
								elseif txt.Name == "Subtitulo" then
									txt.Size = UDim2.new(1, -14, 0, 49)
									txt.Position = UDim2.new(0, 7, 0, 33)
								end
							end
						end
					end
				end
				-- Raridades coloridas: o billboard salvo no MapaFixo vinha com texto plano.
				local chaveOvo = string.sub(ovo.Name, 5)
				local cfgOvo = Config.Ovos[chaveOvo]
				local coresRar: { [string]: string } = {
					Comum = "#F2F5F7",
					Incomum = "#7CFFB2",
					Raro = "#5FE0FF",
					Epico = "#C77DFF",
					Lendario = "#FFD166",
					Mitico = "#FF8AD8",
				}
				-- Rótulos com acento; a cor continua vindo pela chave original.
				local rotulosRar: { [string]: string } = {
					Epico = "Épico",
					Lendario = "Lendário",
				}
				local partesTxt: { string } = {}
				if cfgOvo then
					for _, pet in ipairs(cfgOvo.Pets) do
						local rar = tostring(pet.Raridade)
						local hex = coresRar[rar] or "#FFFFFF"
						local rotulo = rotulosRar[rar] or rar
						table.insert(
							partesTxt,
							string.format(
								'<font color="%s"><stroke color="#111111" thickness="2">%s %d%%</stroke></font>',
								hex,
								rotulo,
								math.floor((pet.Chance or 0) * 100)
							)
						)
					end
				end
				for _, bg in ipairs(ovo:GetDescendants()) do
					if bg:IsA("BillboardGui") then
						for _, txt in ipairs(bg:GetDescendants()) do
							if txt:IsA("TextLabel") then
								if string.find(txt.Text, "%%") then
									txt.RichText = true
									-- Neste Roblox TextScaled e TextWrapped andam juntos; o texto
									-- quebra em linhas curtas (preço + 2 linhas de raridade) para caber.
									txt.TextWrapped = true
									txt.TextYAlignment = Enum.TextYAlignment.Center
									txt.TextStrokeTransparency = 0.15
									if cfgOvo and #partesTxt > 0 then
										local linhasRar: { string } = {}
										local meio = math.ceil(#partesTxt / 2)
										table.insert(linhasRar, table.concat(partesTxt, " ", 1, meio))
										if #partesTxt > meio then
											table.insert(linhasRar, table.concat(partesTxt, " ", meio + 1))
										end
										txt.Text = string.format(
											'<font color="#FFD166"><b>Ovo — %d ouro</b></font>\n%s',
											cfgOvo.Preco,
											table.concat(linhasRar, "\n")
										)
									end
								else
									txt.RichText = false
									txt.TextWrapped = true
									txt.Text = string.upper(txt.Text)
								end
							end
						end
					end
				end
				local temPrompt = false
				for _, item in ipairs(ovo:GetDescendants()) do
					if item:IsA("ProximityPrompt") then
						temPrompt = true
						item.MaxActivationDistance = 16
						item.RequiresLineOfSight = false
						item.ActionText = "Abrir Ovo"
						if ancora and ancora:IsA("BasePart") and item.Parent ~= ancora then
							item.Parent = ancora
						end
					end
				end
				if not temPrompt then
					local pp = Instance.new("ProximityPrompt")
					pp.ActionText = "Abrir Ovo"
					pp.ObjectText = ovo.Name
					pp.MaxActivationDistance = 16
					pp.RequiresLineOfSight = false
					pp.Parent = if ancora and ancora:IsA("BasePart") then ancora else pontoOvo
				end
				ovo:SetAttribute("EtapaA", true)
			end
		end
	end
end

-- Deixa a peça em pé: topo no Y mundo e frente na direção pedida.
-- O asset do portal vem com +35,7° no aro; mirar a frente em +Z desfaz o giro
-- e deixa o portal perpendicular à ponte.
local function aprumar(inst: Instance, frenteAlvo: Vector3?)
	local mesh = meshPrincipal(inst)
	if not mesh then
		return
	end
	local frente = mesh.CFrame:VectorToWorldSpace(Vector3.zAxis)
	local plana = Vector3.new(frente.X, 0, frente.Z)
	if frenteAlvo then
		plana = Vector3.new(frenteAlvo.X, 0, frenteAlvo.Z)
	end
	if plana.Magnitude < 1e-3 then
		plana = Vector3.zAxis
	end
	plana = plana.Unit
	local alvo = CFrame.lookAt(mesh.Position, mesh.Position - plana, Vector3.yAxis)
	local delta = alvo * mesh.CFrame:Inverse()
	if inst:IsA("Model") then
		inst:PivotTo(delta * inst:GetPivot())
	elseif inst:IsA("BasePart") then
		inst.CFrame = delta * inst.CFrame
	end
end

-- Portais: remove arco/véu antigos, apruma o mesh no eixo da ponte e recria o
-- véu centrado na abertura, com cor própria de cada mundo.
local function normalizarPortais(estacoes: Folder)
	for i = 1, 2 do
		local arco = estacoes:FindFirstChild("ArcoPortal_" .. i)
		local visual = arco and arco:FindFirstChild("Visual_3d_23_Portal", true)
		if not visual then
			visual = estacoes:FindFirstChild("Portal3D_" .. i, true)
		end
		if visual and (visual:IsA("Model") or visual:IsA("BasePart")) then
			local inst: Instance = visual
			inst.Parent = estacoes
			inst.Name = "Portal3D_" .. i
			if not inst:GetAttribute("YawCorrigido") then
				aprumar(inst, Vector3.zAxis)
				inst:SetAttribute("YawCorrigido", true)
			end
			-- Centra o aro no eixo da ponte definido em Config.Portais.
			local referencia = Config.Portais[i] and Config.Portais[i].Posicao
			local mesh = meshPrincipal(inst)
			if referencia and mesh then
				local delta = Vector3.new(referencia.X - mesh.Position.X, 0, referencia.Z - mesh.Position.Z)
				if delta.Magnitude > 1e-3 then
					if inst:IsA("Model") then
						inst:PivotTo(inst:GetPivot() + delta)
					elseif inst:IsA("BasePart") then
						inst.Position += delta
					end
				end
			end
			local cf = caixaDe(inst)
			-- Exclui Estacoes inteiro: arcos e lintéis antigos ficam acima da
			-- ponte e dariam um "chão" falso para o raio.
			local chao = chaoSob(
				referencia and referencia.X or cf.Position.X,
				referencia and referencia.Z or cf.Position.Z,
				{ estacoes }
			) or (mesh and minYDaPeca(mesh)) or 1
			assentarMesh(inst, chao + 0.05)
		end
		if arco then
			arco:Destroy()
		end
		removerFilho(estacoes, "BarreiraPortal_" .. i)
		removerFilho(estacoes, "PortalSapata_" .. i)
		removerFilho(estacoes, "PortalLintel_" .. i)
		removerFilho(estacoes, "PortalAro_" .. i .. "_1")
		removerFilho(estacoes, "PortalAro_" .. i .. "_2")
		removerFilho(estacoes, "VeioPortal" .. i)
		if visual and (visual:IsA("Model") or visual:IsA("BasePart")) then
			local inst: Instance = visual
			local mesh = meshPrincipal(inst)
			local cf = caixaDe(inst)
			local centro = if mesh then mesh.Position else cf.Position
			local info = Config.Portais[i]
			local zona = if info then info.Zona else i + 1
			local cor = if i == 1 then Color3.fromRGB(60, 230, 220) else Color3.fromRGB(200, 80, 255)
			local frente = if mesh then mesh.CFrame:VectorToWorldSpace(Vector3.zAxis) else Vector3.zAxis
			local plana = Vector3.new(frente.X, 0, frente.Z)
			if plana.Magnitude < 1e-3 then
				plana = Vector3.zAxis
			end
			local modelo = Instance.new("Model")
			modelo.Name = "BarreiraPortal_" .. i
			local veio = Instance.new("Part")
			veio.Name = "VeioPortal" .. i
			veio.Size = Vector3.new(8.4, 9.6, 0.4)
			veio.CFrame = CFrame.lookAt(centro, centro - plana.Unit, Vector3.yAxis)
			veio.Color = cor
			veio.Material = Enum.Material.ForceField
			-- Secao 0: portal visual oculto; logica de bloqueio/progressao preservada.
			veio.Transparency = 1
			veio.Anchored = true
			veio.CanCollide = true
			veio.CanTouch = true
			veio.CanQuery = true
			veio:SetAttribute("Zona", zona)
			veio:SetAttribute("Portal", i)
			if info then
				veio:SetAttribute("NivelRequerido", info.Nivel)
				veio:SetAttribute("OuroRequerido", info.Ouro)
				veio:SetAttribute("RebirthRequerido", info.Rebirth)
			end
			veio.Parent = modelo
			modelo.PrimaryPart = veio
			modelo:SetAttribute("Zona", zona)
			modelo.Parent = estacoes
		end
	end
end

-- Espalha os cristais com keep-out de estruturas e sem dois clusters colados.
local function normalizarSpawn(mapa: Folder)
	local spawn = mapa:FindFirstChild("SpawnAether")
	if spawn and spawn:IsA("SpawnLocation") then
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.CanQuery = false
		spawn.CanTouch = false
	end
	local piso = mapa:FindFirstChild("PisoResgate")
	if piso and piso:IsA("BasePart") then
		piso.Transparency = 1
		piso.CanCollide = false
		piso.CanTouch = true
		piso.CanQuery = false
	end
	for _, nome in ipairs({ "PracaCentral", "AroPraca", "Jazidas", "MarcasMeteoro", "Limite_70", "Limite_71" }) do
		removerFilho(mapa, nome)
	end
	-- Remove decks civicos e peças antigas de forja/portal que possam estar no MapaFixo.
	for _, item in ipairs(mapa:GetDescendants()) do
		if item:IsA("BasePart") or item:IsA("Model") then
			local n = item.Name
			local antigoPortal = n:match("^ArcoPortal")
				or n:match("^PortalAro")
				or n:match("^BarreiraPortal")
				or n:match("^PortalSapata")
				or n:match("^PortalLintel")
				or n:match("^VeioPortal")
			local baseForja = n == "ForjaBase" or n == "ForjaZ2Base" or n == "ForjaZ3Base"
			local lixo = baseForja or n:match("^DeckCivicoZ") ~= nil or n == "AroPraca" or antigoPortal ~= nil
			if lixo then
				item:Destroy()
			end
		end
	end
end

local function normalizarArvores(mapa: Folder)
	local rng = Random.new(20261214)
	-- Exclui todas as árvores do raycast: a copa de uma não pode servir de chão
	-- para outra. Sem isso, metade das árvores fica flutuando.
	local arvores: { Instance } = {}
	for _, item in ipairs(mapa:GetDescendants()) do
		if item:IsA("Model") and item.Name:sub(1, 7) == "Arvore_" then
			table.insert(arvores, item)
		end
	end
	for _, item in ipairs(arvores) do
		local visual = item:FindFirstChild("Visual_3d_28_ArvoreCristal", true)
			or item:FindFirstChild("3d_28_ArvoreCristal", true)
		if visual and (visual:IsA("Model") or visual:IsA("BasePart")) then
			local _, tam = caixaDe(visual)
			local alvoAltura = 6.0 * (0.85 + rng:NextNumber() * 0.35)
			escalar(visual, alvoAltura / math.max(tam.Y, 1e-3))
			-- Yaw puro: remove inclinação/tombo acumulado do asset/mapa.
			local cfAntes, _ = caixaDe(visual)
			local yaw = rng:NextNumber() * math.pi * 2
			local meshArvore = meshPrincipal(visual)
			if meshArvore then
				-- Alinha o UpVector do mesh ao Y do mundo: corrige tombo baked no asset,
				-- nao so o yaw do pivo do Model.
				local frente = meshArvore.CFrame.LookVector
				local plana = Vector3.new(frente.X, 0, frente.Z)
				if plana.Magnitude < 1e-3 then
					plana = Vector3.zAxis
				end
				local emPe = CFrame.lookAt(meshArvore.Position, meshArvore.Position + plana.Unit, Vector3.yAxis)
				local rotAtual = meshArvore.CFrame - meshArvore.CFrame.Position
				local rotAlvo = CFrame.Angles(0, yaw, 0) * (emPe - emPe.Position)
				local giro = CFrame.new(meshArvore.Position)
					* (rotAlvo * rotAtual:Inverse())
					* CFrame.new(-meshArvore.Position)
				if visual:IsA("Model") then
					visual:PivotTo(giro * visual:GetPivot())
				elseif visual:IsA("BasePart") then
					visual.CFrame = giro * visual.CFrame
				end
			else
				local alvoCf = CFrame.new(cfAntes.Position) * CFrame.Angles(0, yaw, 0)
				if visual:IsA("Model") then
					visual:PivotTo(alvoCf)
				elseif visual:IsA("BasePart") then
					visual.CFrame = alvoCf
				end
			end
			local cf, _ = caixaDe(visual)
			-- Pequena variação no chão sem sair da ilha.
			local jx = cf.Position.X + rng:NextNumber(-1.2, 1.2)
			local jz = cf.Position.Z + rng:NextNumber(-1.2, 1.2)
			local chao = chaoSob(jx, jz, arvores)
			if chao then
				local delta = Vector3.new(jx - cf.Position.X, 0, jz - cf.Position.Z)
				if visual:IsA("Model") then
					visual:PivotTo(visual:GetPivot() + delta)
				elseif visual:IsA("BasePart") then
					visual.Position += delta
				end
				assentarMesh(visual, chao)
			else
				chao = chaoSob(cf.Position.X, cf.Position.Z, arvores)
				if chao then
					assentarMesh(visual, chao)
				end
			end
		end
	end
end

-- Santuario de Eter: remove a placa preta legada e garante a ancora do letreiro
-- central (o MapaFixo salvo ainda traz so a placa fisica).
local function normalizarSantuarioEter(estacoes: Folder)
	local santuario = estacoes:FindFirstChild("SantuarioEter")
	local centro = Vector3.new(0, 1.1, 300)
	if santuario and santuario:IsA("BasePart") then
		centro = santuario.Position
	end
	for _, d in ipairs(estacoes:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "PlacaSantuarioEter" then
			d:Destroy()
		end
	end
	if santuario then
		for _, d in ipairs(santuario:GetDescendants()) do
			if d:IsA("BasePart") then
				local n = string.lower(d.Name)
				local cor = d.Color
				local escura = cor.R < 0.2 and cor.G < 0.2 and cor.B < 0.2
				local placa = string.find(n, "placa", 1, true) or string.find(n, "sign", 1, true)
				local retangular = d.Size.X > 4 and d.Size.Y > 1 and d.Size.Z < 2.5
				if (placa and escura) or (escura and retangular and d.Position.Y > 4) then
					d:Destroy()
				end
			end
		end
	end
	local ancora = estacoes:FindFirstChild("AncoraPlacaSantuarioEter")
	if ancora and not ancora:IsA("BasePart") then
		ancora:Destroy()
		ancora = nil
	end
	if not ancora then
		local novo = Instance.new("Part")
		novo.Name = "AncoraPlacaSantuarioEter"
		novo.Anchored = true
		novo.CanCollide = false
		novo.CanTouch = false
		novo.CanQuery = false
		novo.Transparency = 1
		novo.Size = Vector3.new(1, 1, 1)
		novo.Parent = estacoes
		etiqueta(
			novo,
			"SANTUARIO DE ETER",
			"Cristal instavel - Zona 2",
			Color3.fromRGB(150, 245, 225),
			0,
			UDim2.new(0, 360, 0, 96),
			70
		)
		ancora = novo
	end
	local ancoraParte: BasePart = ancora :: BasePart
	ancoraParte.Position = Vector3.new(centro.X, 9.5, centro.Z)
end

-- Bancadas de gear: aplica escala/rotacao/assentamento tambem no MapaFixo salvo.
-- O mapa antigo guardou o decor em escala 1 e o proxy 6x6; o proxy segue sendo
-- a parte visivel para o GameServer (BasePart + prompt).
local function normalizarBancadasGear(estacoes: Folder)
	local decores: { Model } = {}
	for _, item in ipairs(estacoes:GetChildren()) do
		if item:IsA("Model") and item.Name == "BancadaDecor" then
			table.insert(decores, item)
		end
	end
	if #decores == 0 then
		return
	end
	for _, proxy in ipairs(estacoes:GetChildren()) do
		if proxy:IsA("BasePart") and string.sub(proxy.Name, 1, 11) == "BancadaGear" then
			local sufixo = string.sub(proxy.Name, 12)
			local decor: Model? = nil
			local melhor = math.huge
			for _, d in ipairs(decores) do
				local cf = d:GetPivot().Position
				local dist = (Vector3.new(cf.X, 0, cf.Z) - Vector3.new(proxy.Position.X, 0, proxy.Position.Z)).Magnitude
				if dist < melhor then
					melhor = dist
					decor = d
				end
			end
			if decor and melhor < 12 then
				if decor:GetAttribute("BancadaNormV3") ~= true then
					decor:ScaleTo(1.30)
					decor:SetAttribute("BancadaNormV3", true)
				end
				local alvo = Vector3.new(0, 1, 0)
				if sufixo == "Z2" or sufixo == "Z3" then
					local nomeZona = if sufixo == "Z2" then "ValeCristalino" else "PantanoSombrio"
					local zonasFolder = workspace:FindFirstChild("Zonas")
					local pasta = zonasFolder and zonasFolder:FindFirstChild(nomeZona)
					local ancora = pasta and pasta:FindFirstChild("Ancora" .. nomeZona)
					if ancora and ancora:IsA("BasePart") then
						alvo = ancora.Position
					end
				end
				local cfAtual = decor:GetPivot().Position
				local pos = Vector3.new(cfAtual.X, 1, cfAtual.Z)
				local dir = alvo - pos
				local yaw = if dir.Magnitude > 0.1 then math.atan2(-dir.X, -dir.Z) else 0
				ModelFactory.assentar(decor, pos, yaw)
				local minY = math.huge
				for _, peca in ipairs(decor:GetDescendants()) do
					if peca:IsA("BasePart") then
						minY = math.min(minY, minYDaPeca(peca))
					end
				end
				if minY < math.huge then
					decor:PivotTo(decor:GetPivot() + Vector3.new(0, 1 - minY, 0))
				end
				proxy.Size = Vector3.new(8, 1, 8)
				proxy.Position = Vector3.new(decor:GetPivot().Position.X, 1.5, decor:GetPivot().Position.Z)
				local et = proxy:FindFirstChild("Etiqueta")
				if et and et:IsA("BillboardGui") then
					et.StudsOffsetWorldSpace = Vector3.new(0, decor:GetExtentsSize().Y + 3.4, 0)
				end
			end
		end
	end
end

-- Remove artefatos legados (aros de eter, marcas de meteoro e orbes rosas)
-- de qualquer profundidade do MapaFixo, sem tocar em portais ativos.
local function limparArtefatosLegados(mapa: Folder)
	local remover: { Instance } = {}
	for _, item in ipairs(mapa:GetDescendants()) do
		local n = item.Name
		if
			n:match("^AnelEter")
			or n:match("^CristalAnel")
			or n:match("^MeteoroAro")
			or n:match("^MeteoroMarca")
			or n == "MarcasMeteoro"
			or n:match("^OrbeCoroa")
		then
			table.insert(remover, item)
		end
	end
	for _, item in ipairs(remover) do
		if item.Parent then
			item:Destroy()
		end
	end
end

-- Lanternas do MapaFixo salvo: a versão antiga tinha poste de 6 studs e
-- lâmpada 1.4, parecendo uma esfera gigante perto da cratera. Ajusta no lugar
-- para a escala atual (poste 3.4, lâmpada 0.9, luz 11) sem recriar o modelo.
local function normalizarLanternas(mapa: Folder)
	for _, modelo in ipairs(mapa:GetChildren()) do
		if modelo:IsA("Model") and modelo.Name == "Lanterna" then
			local poste = modelo:FindFirstChild("Poste")
			local lampada = modelo:FindFirstChild("Lampada")
			if poste and poste:IsA("BasePart") and poste.Size.X > 4 then
				-- O cilindro é rotacionado 90° em Z: Size.X é a altura real.
				local chao = poste.Position.Y - poste.Size.X * 0.5
				poste.Size = Vector3.new(3.4, 0.32, 0.32)
				poste.Position = Vector3.new(poste.Position.X, chao + 1.7, poste.Position.Z)
				if lampada and lampada:IsA("BasePart") then
					lampada.Size = Vector3.new(0.9, 0.9, 0.9)
					lampada.Position = Vector3.new(lampada.Position.X, chao + 3.7, lampada.Position.Z)
					local brilho = lampada:FindFirstChildWhichIsA("PointLight")
					if brilho then
						brilho.Range = 11
						brilho.Brightness = 0.9
					end
				end
			end
		end
	end
end

local function normalizarMapaFixo(mapa: Folder)
	local estacoes = mapa:FindFirstChild("Estacoes")
	-- Baú de Códigos: a placa flutuante colidia com a GUIA/chips no topo; o prompt já identifica o baú.
	if estacoes and estacoes:IsA("Folder") then
		local bau = estacoes:FindFirstChild("BauCodigos")
		local placa = bau and bau:FindFirstChild("Etiqueta", true)
		if placa and placa:IsA("BillboardGui") then
			placa:Destroy()
		end
		-- Disco ciano chapado legado -> anel fino de 24 segmentos (idempotente).
		local aneis: { Instance } = {}
		for _, filho in ipairs(estacoes:GetChildren()) do
			if filho.Name == "AnelBauCodigos" then
				table.insert(aneis, filho)
			end
		end
		if #aneis == 1 and aneis[1]:IsA("BasePart") then
			local p = (aneis[1] :: BasePart).Position
			aneis[1]:Destroy()
			criarAnelBau(estacoes, Vector3.new(p.X, 1.05, p.Z))
		end
	end
	-- Versao 4: limpa artefatos legados em todo o mapa e reaplica os fixes.
	if mapa:GetAttribute("NormV") ~= 4 then
		mapa:SetAttribute("NormV", 4)
		limparArtefatosLegados(mapa)
		if estacoes and estacoes:IsA("Folder") then
			normalizarEstacoes(estacoes)
			normalizarAltar(estacoes)
			normalizarOvos(estacoes)
			normalizarPortais(estacoes)
			normalizarSantuarioEter(estacoes)
			normalizarBancadasGear(estacoes)
		end
		normalizarSpawn(mapa)
	end
	-- Gates independentes: sobem de versao para reaplicar em mapas ja salvos.
	if estacoes and estacoes:IsA("Folder") then
		if mapa:GetAttribute("AltarNormV") ~= 5 then
			mapa:SetAttribute("AltarNormV", 5)
			normalizarAltar(estacoes)
		end
		if mapa:GetAttribute("OvosNormV") ~= 8 then
			mapa:SetAttribute("OvosNormV", 8)
			normalizarOvos(estacoes)
		end
	end
	-- Remove aros gigantes inclinados e restos do horizonte legado.
	if mapa:GetAttribute("HorizonteNormV") ~= 3 then
		mapa:SetAttribute("HorizonteNormV", 3)
		limparArtefatosLegados(mapa)
		local horizonteFixo = mapa:FindFirstChild("Horizonte")
		if horizonteFixo then
			for _, peca in ipairs(horizonteFixo:GetChildren()) do
				if string.sub(peca.Name, 1, 8) == "AnelEter" then
					peca:Destroy()
				end
			end
		end
	end
	-- Arvores V3: alinha o UpVector do mesh (a V2 so corrigia o yaw do pivo).
	if mapa:GetAttribute("ArvoresNormV3") ~= true then
		mapa:SetAttribute("ArvoresNormV3", true)
		normalizarArvores(mapa)
	end
	-- Lanternas V1: o MapaFixo salvo ainda guarda a lanterna alta antiga.
	if mapa:GetAttribute("LanternasNormV") ~= 1 then
		mapa:SetAttribute("LanternasNormV", 1)
		normalizarLanternas(mapa)
	end
end

-- Runtime do modo híbrido: o mapa fixo fica intacto; só os dinâmicos nascem.
local function construirRuntime(mapa: Folder): Folder
	-- O place construído pelo Rojo ainda traz o Baseplate do projeto.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	local antigo = workspace:FindFirstChild("AetherForge")
	if antigo then
		antigo:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "AetherForge"
	root.Parent = workspace
	for _, nome in ipairs({ "Cristais", "Pets", "Meteoros", "Moedas" }) do
		local pasta = Instance.new("Folder")
		pasta.Name = nome
		pasta.Parent = root
	end
	normalizarMapaFixo(mapa)
	povoarCristais(root, mapa)

	-- Ovos: o pedestal estático tem o PontoOvo; o visual 3D nasce no runtime.
	-- Códigos de QA: -1 sem Estacoes, -2 pedestal/ponto faltando, >=0 criados.
	local ovosCriados = -1
	local estacoes = mapa:FindFirstChild("Estacoes")
	if estacoes then
		ovosCriados = 0
		for _, chave in ipairs({ "Pedra", "Cristalino", "Cosmico" }) do
			local pedestal = estacoes:FindFirstChild("Ovo_" .. chave)
			local pontoOvo = pedestal and pedestal:FindFirstChild("PontoOvo")
			if pontoOvo and pontoOvo:IsA("BasePart") then
				local visual = ModelFactory.ovoVisual(chave)
				if visual then
					-- Ovo 35% maior, como no caminho classico.
					visual:ScaleTo(1.35)
					-- O clone nasce na origem do asset: centraliza no pedestal em XZ
					-- antes de assentar, senão todos os ovos caem no mesmo ponto.
					local cfOvo = caixaDe(visual)
					local deltaXZ =
						Vector3.new(pontoOvo.Position.X - cfOvo.Position.X, 0, pontoOvo.Position.Z - cfOvo.Position.Z)
					visual:PivotTo(visual:GetPivot() + deltaXZ)
					assentarMesh(visual, pontoOvo.Position.Y + 0.05)
					visual.Name = "VisualOvo"
					visual.Parent = pedestal
					ovosCriados += 1
				end
			elseif ovosCriados >= 0 then
				ovosCriados = -2
			end
		end
	end
	root:SetAttribute("OvosVisuais", ovosCriados)
	return root
end

function Builder.build(): Folder
	-- Modo híbrido: se o cenário fixo já está no Workspace, ele é a fonte do
	-- mapa. Só nascem aqui os elementos dinâmicos (cristais, ovos, pets, etc.).
	local mapaPronto = workspace:FindFirstChild("MapaFixo")
	if mapaPronto and mapaPronto:IsA("Folder") then
		return construirRuntime(mapaPronto)
	end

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
	atmosfera.Density = 0.3
	atmosfera.Offset = 0.15
	atmosfera.Color = Color3.fromRGB(176, 216, 238)
	atmosfera.Decay = Color3.fromRGB(92, 118, 136)
	atmosfera.Glare = 0.03
	atmosfera.Haze = 0.28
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

	-- Restos de edição manual: peças escuras soltas acima de y=40 perto da Z1/VIP.
	-- O build só limpa a pasta AetherForge; sobras no Workspace raiz ficavam no céu.
	-- Filtro conservador: só BasePart direto no Workspace, opaco, escuro e perto.
	local alvoZ1 = Config.Zonas[1].Centro
	local alvoVIP = mundo("SalaVIP")
	for _, obj in ipairs(workspace:GetChildren()) do
		if obj:IsA("BasePart") and obj.Position.Y > 40 and obj.Transparency < 0.9 then
			local brilho = (obj.Color.R + obj.Color.G + obj.Color.B) / 3
			local plano = Vector3.new(obj.Position.X, 0, obj.Position.Z)
			local d1 = (plano - Vector3.new(alvoZ1.X, 0, alvoZ1.Z)).Magnitude
			local d2 = (plano - Vector3.new(alvoVIP.X, 0, alvoVIP.Z)).Magnitude
			if brilho < 0.35 and (d1 < 140 or d2 < 140) then
				-- Nome + posição no Output: o QA sabe o que era o bloco escuro.
				warn("[WorldBuilder] bloco escuro solto removido: " .. obj.Name .. " @ " .. tostring(obj.Position))
				obj:Destroy()
			end
		end
	end

	local root = Instance.new("Folder")
	root.Name = "AetherForge"
	root.Parent = workspace
	nuvens(root)

	-- Horizonte: 10 ilhas distantes em anel irregular + 2 anéis de Éter + colunas.
	local horizonte = Instance.new("Folder")
	horizonte.Name = "Horizonte"
	horizonte.Parent = root
	local paletas = {
		{
			topo = Color3.fromRGB(96, 148, 98),
			pedra = Color3.fromRGB(84, 80, 96),
			detalhe = Color3.fromRGB(132, 228, 164),
		},
		{
			topo = Color3.fromRGB(76, 150, 148),
			pedra = Color3.fromRGB(64, 92, 108),
			detalhe = Color3.fromRGB(120, 222, 255),
		},
		{
			topo = Color3.fromRGB(104, 86, 138),
			pedra = Color3.fromRGB(78, 62, 104),
			detalhe = Color3.fromRGB(192, 122, 255),
		},
	}
	local centroMapa = Config.Zonas[2].Centro
	-- Dois perfis misturados no anel: 6 ilhas baixas cujo penhasco mergulha no
	-- MarDeNuvens (base em -175, sem fundo solto no ar) e 4 ilhas medias com
	-- picos rochosos no topo, para recortar a silhueta vista de perfil.
	local dadosIlhas = {
		{ ang = 8, raio = 1180, topo = 12, base = -175, tamanho = 200, perfil = "emergente", detalhe = "cristal" },
		{ ang = 41, raio = 1420, topo = 46, base = -70, tamanho = 215, perfil = "relevo", detalhe = "cristal" },
		{ ang = 77, raio = 1260, topo = -2, base = -175, tamanho = 130, perfil = "emergente", detalhe = "arvore" },
		{ ang = 108, raio = 1600, topo = 34, base = -88, tamanho = 250, perfil = "relevo", detalhe = "arvore" },
		{ ang = 139, raio = 1220, topo = 22, base = -175, tamanho = 175, perfil = "emergente", detalhe = "cristal" },
		{ ang = 172, raio = 1500, topo = 16, base = -175, tamanho = 95, perfil = "emergente", detalhe = "arvore" },
		{ ang = 205, raio = 1330, topo = 52, base = -68, tamanho = 260, perfil = "relevo", detalhe = "cristal" },
		{ ang = 238, raio = 1650, topo = 4, base = -175, tamanho = 145, perfil = "emergente", detalhe = "arvore" },
		{ ang = 271, raio = 1200, topo = 30, base = -95, tamanho = 185, perfil = "relevo", detalhe = "arvore" },
		{ ang = 306, raio = 1540, topo = 24, base = -175, tamanho = 235, perfil = "emergente", detalhe = "cristal" },
	}

	for i, dados in ipairs(dadosIlhas) do
		local angulo = math.rad(dados.ang)
		local pos = Vector3.new(
			centroMapa.X + math.cos(angulo) * dados.raio,
			dados.topo,
			centroMapa.Z + math.sin(angulo) * dados.raio
		)
		local paleta = paletas[zonaMaisProxima(pos)]
		-- Perspectiva aérea: o que está longe clareia e puxa para o tom do céu,
		-- mas sem apagar a cor da zona (verde / ciano / roxo).
		local corLonge = Color3.fromRGB(198, 216, 238)
		local ilha = ModelFactory.ilhaDistante(
			pos,
			dados.tamanho,
			paleta.topo:Lerp(corLonge, 0.3),
			paleta.pedra:Lerp(corLonge, 0.42),
			paleta.detalhe:Lerp(corLonge, 0.1),
			dados.detalhe,
			dados.base,
			dados.perfil
		)
		ilha.Name = "IlhaDistante_" .. i
		ilha.Parent = horizonte
	end

	-- Dois anéis antigos de Éter: nos vãos do anel de ilhas, meio imersos nas nuvens.
	-- Cada anel ganha um único feixe de luz atravessando o centro: nada de colunas
	-- soltas no vazio.
	-- Os anéis gigantes inclinados foram removidos: só a coluna de luz suave fica.
	local corLuzEterea = Color3.fromRGB(180, 220, 255)
	local colunas = {
		{ ang = 221, raio = 1520 },
		{ ang = 24, raio = 1500 },
	}
	for i, dados in ipairs(colunas) do
		local angulo = math.rad(dados.ang)
		local pos =
			Vector3.new(centroMapa.X + math.cos(angulo) * dados.raio, -72, centroMapa.Z + math.sin(angulo) * dados.raio)
		local coluna = ModelFactory.colunaLuz(Vector3.new(pos.X, -165, pos.Z), corLuzEterea, 215)
		coluna.Name = "ColunaLuz_" .. i
		coluna.Parent = horizonte
	end

	-- Bancos baixos em volta dos anéis: a metade inferior some na neblina.
	local pastaNuvens = root:FindFirstChild("Nuvens")
	if pastaNuvens then
		local bancosAneis = {
			{ ang = 221, raio = 1520, y = -88, tam = Vector3.new(680, 18, 520) },
			{ ang = 221, raio = 1520, y = -104, tam = Vector3.new(560, 14, 440) },
			{ ang = 24, raio = 1500, y = -96, tam = Vector3.new(720, 20, 560) },
			{ ang = 24, raio = 1500, y = -112, tam = Vector3.new(600, 14, 460) },
		}
		for i, bancoDados in ipairs(bancosAneis) do
			local a = math.rad(bancoDados.ang + (i % 2) * 4)
			local raioBanco = bancoDados.raio + (i % 2) * 40
			local banco = parte(
				pastaNuvens,
				"NuvemAnel" .. i,
				Vector3.new(
					centroMapa.X + math.cos(a) * raioBanco,
					bancoDados.y,
					centroMapa.Z + math.sin(a) * raioBanco
				),
				bancoDados.tam,
				Color3.fromRGB(226, 236, 250),
				Enum.Material.SmoothPlastic,
				0.5
			)
			banco.Shape = Enum.PartType.Ball
			banco.CanCollide = false
			banco.CanQuery = false
			banco.CanTouch = false
			banco.CastShadow = false
		end
	end

	-- Regra dura do cenário: nada do horizonte colide, é tocado ou entra em raycast.
	for _, peca in ipairs(horizonte:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.Anchored = true
			peca.CanCollide = false
			peca.CanTouch = false
			peca.CanQuery = false
			peca.CastShadow = false
		end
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
			TITULOS_ILHA[i] or ("ZONA " .. i),
			"Nível " .. zona.Nivel .. " | x" .. zona.Multiplicador .. " ouro",
			Color3.fromRGB(235, 242, 255),
			30,
			UDim2.new(0, 460, 0, 104), -- 460x104: leitura da ilha, não domina a tela
			90, -- 90 studs: só perto; de longe polui e sobrepõe a placa do portal
			24
		)

		-- Luz de bioma: um halo fixo no centro da ilha dá identidade a cada zona.
		local CORES_BIOMA = {
			Color3.fromRGB(255, 214, 150),
			Color3.fromRGB(150, 220, 255),
			Color3.fromRGB(170, 130, 255),
		}
		local luzBioma = Instance.new("Part")
		luzBioma.Name = "LuzBioma_Z" .. i
		luzBioma.Anchored = true
		luzBioma.CanCollide = false
		luzBioma.CanQuery = false
		luzBioma.CanTouch = false
		luzBioma.Transparency = 1
		luzBioma.Size = Vector3.new(2, 2, 2)
		luzBioma.Position = chaoCentro.Position + Vector3.new(0, 14, 0)
		luzBioma.Parent = root
		local brilhoBioma = Instance.new("PointLight")
		brilhoBioma.Color = CORES_BIOMA[i] or Color3.fromRGB(255, 255, 255)
		brilhoBioma.Brightness = 0.55
		brilhoBioma.Range = 85
		brilhoBioma.Shadows = false
		brilhoBioma.Parent = luzBioma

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
		local ilha = ModelFactory.ilhaSatelite(
			Vector3.new(sat.X, sat.Altura, sat.Z),
			sat.Raio,
			math.rad(sat.RotY or 0),
			sat.Detalhe
		)
		ilha.Name = "Satelite" .. i
		ilha.Parent = satelites
	end

	-- Secao 0: MarcasMeteoro antigas removidas (nao criar marcas visuais). Evento do meteoro segue no GameServer.

	-- Secao 0 (segura): remove malha visual das Jazidas, mas mantem centros para spawn/respawn de cristais.
	local jazidas: Folder? = nil
	-- Rebuild limpa os caches do sorteio (idempotencia do build).
	table.clear(posicoesCristais)
	for i = 1, 3 do
		table.clear(posicoesIniciais[i])
		table.clear(jazidasPorZona[i])
	end
	for _, p in ipairs(Blueprint.Pontos) do
		if p.Tipo == "jazida" then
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
				-- GroundY: superfície onde o cluster está apoiado. O 04 usa para
				-- ancorar o encolhimento sem afundar o cristal no chão.
				nucleo:SetAttribute("GroundY", destino.Y)
				cluster:SetAttribute("GroundY", destino.Y)
				local clique = Instance.new("ClickDetector")
				-- Extrator Etéreo alcança o raio configurado.
				clique.MaxActivationDistance = Config.Extrator.Raio
				clique.Parent = nucleo
				prompt(nucleo, "Extrair Fragmentos", math.min(Config.Extrator.Raio, 12))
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

	-- Secao 0 (segura): nao cria DeckCivicoZ* (removidos do runtime/mapa).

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
		-- Base feia de pedra removida: forja fica limpa no terreno.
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

	-- Bancada de gear: sem base de pedra. O decor pousa direto no piso (y = 1) e
	-- um proxy invisível mantém o contrato do GameServer (BasePart + prompt).
	for _, info in ipairs(zonasEstacoes) do
		local p = ponto(info.bancada)
		local bancadaDecor = ModelFactory.bancadaDecor()
		bancadaDecor:ScaleTo(1.30)
		-- Frente da bancada voltada para o centro do hub/zona.
		local alvoBancada = if info.sufixo == ""
			then Vector3.new(0, 1, 0)
			else (function()
				local nomeZona = if info.sufixo == "Z2" then "ValeCristalino" else "PantanoSombrio"
				local zonasFolder = workspace:FindFirstChild("Zonas")
				local pasta = zonasFolder and zonasFolder:FindFirstChild(nomeZona)
				local ancora = pasta and pasta:FindFirstChild("Ancora" .. nomeZona)
				if ancora and ancora:IsA("BasePart") then
					return ancora.Position
				end
				return Vector3.new(0, 1, 0)
			end)()
		-- Pequeno recuo lateral para nao colidir com arvore/prop no spawn.
		local posBancada =
			Vector3.new(p.X + (if info.sufixo == "" then 2 else 0), 1, p.Z + (if info.sufixo == "" then -2 else 0))
		local dirB = alvoBancada - posBancada
		local yawB = if dirB.Magnitude > 0.1 then math.atan2(-dirB.X, -dirB.Z) else math.rad(p.Rot or 0)
		decorar(estacoes, bancadaDecor, posBancada, yawB)
		-- Reassenta no chao real apos escala/rotacao.
		local minY = math.huge
		for _, d in ipairs(bancadaDecor:GetDescendants()) do
			if d:IsA("BasePart") then
				minY = math.min(minY, minYDaPeca(d))
			end
		end
		if minY < math.huge then
			bancadaDecor:PivotTo(bancadaDecor:GetPivot() + Vector3.new(0, 1 - minY, 0))
		end
		local proxy = parte(
			estacoes,
			"BancadaGear" .. info.sufixo,
			posBancada + Vector3.new(0, 0.5, 0),
			Vector3.new(8, 1, 8),
			Color3.new(1, 1, 1),
			Enum.Material.SmoothPlastic,
			1
		)
		-- A presenca fisica e o proprio decor: o proxy so carrega prompt/placa.
		proxy.CanCollide = false
		proxy.CanTouch = false
		proxy.CanQuery = false
		-- Topo real do decor + folga: a placa nunca entra na lampada.
		local alturaBancada = bancadaDecor:GetExtentsSize().Y + 3.4
		etiqueta(proxy, "BANCADA DE GEAR", "Evoluir e upgrades", Color3.fromRGB(150, 230, 255), alturaBancada)
		prompt(proxy, "Abrir Bancada", 13)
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
		-- Casca/ponto do ovo: maior e assentado no topo real do pedestal.
		local pontoOvo = modeloOvo:FindFirstChild("PontoOvo")
		if pontoOvo and pontoOvo:IsA("BasePart") then
			pontoOvo.Position = Vector3.new(0, 2.15, 0)
			pontoOvo.Size = Vector3.new(2.4, 2.4, 2.4)
		end
		local pedestal = modeloOvo:FindFirstChild("Pedestal") :: Part
		if pedestal then
			-- Ovo visual maior (proporcional ao jogador), mantendo pedestal.
			for _, d in ipairs(modeloOvo:GetDescendants()) do
				if d:IsA("BasePart") and d ~= pedestal then
					d.Size = d.Size * 1.35
					d.Position = pedestal.Position + (d.Position - pedestal.Position) * 1.35
				end
			end
		end
		-- Yaw explicito pelo Rot do Blueprint.
		ModelFactory.assentar(modeloOvo, posicoesOvos[i], math.rad(p.Rot or 0))
		modeloOvo.Parent = estacoes
		pedestal = modeloOvo:FindFirstChild("Pedestal") :: Part

		-- Billboard com RichText por raridade.
		local corR = {
			Comum = "#F2F5F7",
			Incomum = "#7CFFB2",
			Raro = "#5FE0FF",
			Epico = "#C77DFF",
			Lendario = "#FFD166",
			Mitico = "#FF8AD8",
		}
		-- Rótulos exibidos com acento; a cor continua vindo pela chave original.
		local rotuloR: { [string]: string } = {
			Epico = "Épico",
			Lendario = "Lendário",
		}
		local partesTxt = {}
		for _, pet in ipairs(ovo.Pets) do
			local rar = tostring(pet.Raridade)
			local hex = corR[rar] or "#FFFFFF"
			local rotulo = rotuloR[rar] or rar
			table.insert(
				partesTxt,
				string.format(
					'<font color="%s"><stroke color="#111111" thickness="2">%s %d%%</stroke></font>',
					hex,
					rotulo,
					math.floor((pet.Chance or 0) * 100)
				)
			)
		end
		local ancoraLabel = modeloOvo.PrimaryPart or pedestal
		local alturaOvo = modeloOvo:GetExtentsSize().Y + 1.6
		local bg = Instance.new("BillboardGui")
		-- ~35% menor: cabe sobre o ovo sem tampar o Altar/BarraTopo.
		bg.Name = "EtiquetaOvo"
		bg.Size = UDim2.new(0, 280, 0, 86)
		bg.StudsOffsetWorldSpace = Vector3.new(0, alturaOvo + 1.4, 0)
		bg.AlwaysOnTop = false
		bg.LightInfluence = 0.2
		bg.MaxDistance = 38
		bg.Parent = ancoraLabel
		local fundo = Instance.new("Frame")
		fundo.Size = UDim2.fromScale(1, 1)
		fundo.BackgroundColor3 = Color3.fromRGB(14, 18, 26)
		fundo.BackgroundTransparency = 0.12
		fundo.BorderSizePixel = 0
		fundo.Parent = bg
		Instance.new("UICorner", fundo).CornerRadius = UDim.new(0, 10)
		local borda = Instance.new("UIStroke")
		borda.Color = Color3.fromRGB(6, 8, 14)
		borda.Thickness = 1.5
		borda.Parent = fundo
		local t1 = Instance.new("TextLabel")
		t1.BackgroundTransparency = 1
		t1.Size = UDim2.new(1, -20, 0.42, 0)
		t1.Position = UDim2.new(0, 10, 0, 5)
		t1.Text = string.upper(tostring(ovo.Nome))
		t1.TextColor3 = Color3.new(1, 1, 1)
		t1.Font = Enum.Font.GothamBold
		t1.TextScaled = true
		t1.TextWrapped = true
		t1.TextStrokeTransparency = 0.2
		t1.Parent = fundo
		local t2 = Instance.new("TextLabel")
		t2.BackgroundTransparency = 1
		t2.Size = UDim2.new(1, -18, 0.52, 0)
		t2.Position = UDim2.new(0, 9, 0.42, 0)
		t2.RichText = true
		-- Preço + duas linhas curtas de raridade: TextScaled/TextWrapped cabem sem cortar.
		local linhasRarLegado: { string } = {}
		local meioLegado = math.ceil(#partesTxt / 2)
		if #partesTxt > 0 then
			table.insert(linhasRarLegado, table.concat(partesTxt, " ", 1, meioLegado))
		end
		if #partesTxt > meioLegado then
			table.insert(linhasRarLegado, table.concat(partesTxt, " ", meioLegado + 1))
		end
		t2.Text = string.format(
			'<font color="#FFE08A"><b>Preço: %d ouro</b></font>\n%s',
			ovo.Preco,
			table.concat(linhasRarLegado, "\n")
		)
		t2.TextColor3 = Color3.new(1, 1, 1)
		t2.Font = Enum.Font.GothamBold
		t2.TextScaled = true
		t2.TextWrapped = true
		t2.TextStrokeTransparency = 0.25
		t2.Parent = fundo

		-- Prompt no centro real do ovo (alcance confortável).
		local cfOvo, _ = modeloOvo:GetBoundingBox()
		local aindaPrompt = Instance.new("Part")
		aindaPrompt.Name = "PromptAnchorOvo"
		aindaPrompt.Anchored = true
		aindaPrompt.CanCollide = false
		aindaPrompt.CanTouch = false
		aindaPrompt.CanQuery = false
		aindaPrompt.Transparency = 1
		aindaPrompt.Size = Vector3.new(1, 1, 1)
		local basePed = if pedestal then pedestal.Position else posicoesOvos[i]
		aindaPrompt.Position = if cfOvo then cfOvo.Position else basePed + Vector3.new(0, 4.2, 0)
		aindaPrompt.Parent = modeloOvo
		prompt(aindaPrompt, "Abrir Ovo", 12)
		luz(pedestal, ovo.Cor, 16, 1.0)
	end

	-- Santuário de Éter (Z2): dais octogonal no centro do Vale Cristalino.
	-- O Cristal de Éter Instável nasce aqui a cada ciclo do evento.
	local centroEter = Vector3.new(Config.Eter.Posicao.X, 0, Config.Eter.Posicao.Z)
	local dais = cilindro(
		estacoes,
		"SantuarioEter",
		Vector3.new(centroEter.X, 1.1, centroEter.Z),
		1.0,
		28,
		Color3.fromRGB(52, 62, 74),
		Enum.Material.Slate
	)
	dais.CanCollide = true
	local discoEter = cilindro(
		estacoes,
		"DiscoEter",
		Vector3.new(centroEter.X, 1.63, centroEter.Z),
		0.08,
		12,
		Color3.fromRGB(46, 132, 122),
		Enum.Material.Neon,
		0.72
	)
	discoEter.CanCollide = false
	discoEter.CanTouch = false
	discoEter.CanQuery = false
	-- Quatro pilares com runa acesa: referência de escala R15 e leitura à distância.
	for i = 1, 4 do
		local ang = (i - 1) * math.pi / 2 + math.rad(45)
		local px = centroEter.X + math.cos(ang) * 12.6
		local pz = centroEter.Z + math.sin(ang) * 12.6
		local pilar = parte(
			estacoes,
			"PilarEter" .. i,
			Vector3.new(px, 4.5, pz),
			Vector3.new(1.3, 7, 1.3),
			Color3.fromRGB(58, 64, 84),
			Enum.Material.Slate
		)
		pilar.CanCollide = true
		local runa = parte(
			estacoes,
			"RunaPilarEter" .. i,
			Vector3.new(px, 8.2, pz),
			Vector3.new(0.9, 0.9, 0.9),
			Color3.fromRGB(178, 120, 255),
			Enum.Material.Neon,
			0.05
		)
		runa.CanCollide = false
		runa.CanTouch = false
		runa.CanQuery = false
		luz(runa, Color3.fromRGB(150, 240, 220), 10, 0.7)
	end
	-- Remove placa fisica preta legada (bloco afastado) e mantem so BillboardGui central.
	for _, d in ipairs(estacoes:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "PlacaSantuarioEter" then
			d:Destroy()
		end
	end
	local santuarioEter = estacoes:FindFirstChild("SantuarioEter")
	if santuarioEter then
		for _, d in ipairs(santuarioEter:GetDescendants()) do
			if d:IsA("BasePart") then
				local n = string.lower(d.Name)
				local cor = d.Color
				local escura = cor.R < 0.2 and cor.G < 0.2 and cor.B < 0.2
				local placa = string.find(n, "placa", 1, true) or string.find(n, "sign", 1, true)
				local retangular = d.Size.X > 4 and d.Size.Y > 1 and d.Size.Z < 2.5
				if (placa and escura) or (escura and retangular and d.Position.Y > 4) then
					d:Destroy()
				end
			end
		end
	end
	local ancoraPlacaSant = Instance.new("Part")
	ancoraPlacaSant.Name = "AncoraPlacaSantuarioEter"
	ancoraPlacaSant.Anchored = true
	ancoraPlacaSant.CanCollide = false
	ancoraPlacaSant.CanTouch = false
	ancoraPlacaSant.CanQuery = false
	ancoraPlacaSant.Transparency = 1
	ancoraPlacaSant.Size = Vector3.new(1, 1, 1)
	ancoraPlacaSant.Position = Vector3.new(centroEter.X, 9.5, centroEter.Z)
	ancoraPlacaSant.Parent = estacoes
	etiqueta(
		ancoraPlacaSant,
		"SANTUARIO DE ETER",
		"Cristal instavel - Zona 2",
		Color3.fromRGB(150, 245, 225),
		0,
		UDim2.new(0, 360, 0, 96),
		70
	)

	-- Âncora invisível: o GameServer usa a posição como base do cristal.
	local ancoraEter = parte(
		estacoes,
		"AncoraEter",
		Config.Eter.Posicao,
		Vector3.new(2, 2, 2),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		1
	)
	ancoraEter.CanCollide = false
	ancoraEter.CanTouch = false
	ancoraEter.CanQuery = false

	-- Máquina de fusão: decor direto no piso (y = 1), sem bloco de pedra.
	for _, info in ipairs(zonasEstacoes) do
		local p = ponto(info.fusao)
		local fusaoDecor = ModelFactory.fusaoDecor()
		decorar(estacoes, fusaoDecor, Vector3.new(p.X, 1, p.Z), math.rad(p.Rot or 0))
		local proxy = parte(
			estacoes,
			"MaquinaFusao" .. info.sufixo,
			Vector3.new(p.X, 1.5, p.Z),
			Vector3.new(6, 1, 6),
			Color3.new(1, 1, 1),
			Enum.Material.SmoothPlastic,
			1
		)
		proxy.CanCollide = false
		proxy.CanTouch = false
		proxy.CanQuery = false
		local alturaFusao = fusaoDecor:GetExtentsSize().Y + 3.0
		etiqueta(proxy, "MÁQUINA DE FUSÃO", "3 pets iguais = evolução", Color3.fromRGB(255, 235, 150), alturaFusao)
		prompt(proxy, "Abrir Fusão", 13)
		-- O núcleo vira filho direto de `estacoes`: o GameServer gira por nome.
		local nucleoFusao = fusaoDecor:FindFirstChild("NucleoFusao")
		if nucleoFusao and nucleoFusao:IsA("BasePart") then
			nucleoFusao.Name = "NucleoFusao" .. info.sufixo
			nucleoFusao.Parent = estacoes
		end
	end

	-- Altar de rebirth unificado: o MESMO santuário nas 3 zonas, escala global 0,65.
	-- Z2/Z3 abandonam o altar compacto; só o brilho neon muda de cor por bioma.
	-- Modelos com atributo GirarRebirth entram na lista do Heartbeat único.
	local rotacoesRebirth: { { Modelo: Model, BaseCFrame: CFrame, Velocidade: number, Angulo: number } } = {}
	local escalaAltar = 0.65
	local coresAltar = {
		Color3.fromRGB(120, 235, 150), -- Z1 verde
		Color3.fromRGB(70, 225, 210), -- Z2 teal
		Color3.fromRGB(186, 132, 255), -- Z3 roxo
	}
	for zi, info in ipairs(zonasEstacoes) do
		local p = ponto(info.altar)
		local nomeAltar = if info.sufixo == "" then "AltarRebirth" else "Altar" .. info.sufixo
		local santuario = ModelFactory.santuarioRebirth(coresAltar[zi])
		santuario.Name = if info.sufixo == "" then "SantuarioRebirth" else "Santuario" .. info.sufixo
		-- Escala global: 0,65 encolhe ~35% sem redesenhar a geometria.
		santuario:ScaleTo(escalaAltar)
		-- A placa interna sai: o HUD procura a placa no proxy do altar.
		local placaInterna = santuario:FindFirstChild("PlacaRebirth", true)
		if placaInterna then
			placaInterna:Destroy()
		end
		-- Textura/UV ruim: limpa textura e aplica materiais limpos (sem mudar formato).
		for _, d in ipairs(santuario:GetDescendants()) do
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
			if d:IsA("BasePart") then
				local n = string.lower(d.Name)
				if
					string.find(n, "cristal", 1, true)
					or string.find(n, "runa", 1, true)
					or string.find(n, "nucleo", 1, true)
				then
					d.Material = Enum.Material.Neon
				elseif
					string.find(n, "pilar", 1, true)
					or string.find(n, "base", 1, true)
					or string.find(n, "plata", 1, true)
				then
					d.Material = Enum.Material.Slate
					d.Color = Color3.fromRGB(86, 90, 104)
				else
					if d.Material == Enum.Material.Plastic or d.Material == Enum.Material.SmoothPlastic then
						d.Material = Enum.Material.Slate
					end
				end
				-- Colisao real nas partes solidas principais.
				if d.Transparency < 0.95 and d.Size.Magnitude > 1.5 then
					d.CanCollide = true
				end
				d.Anchored = true
			end
		end
		assentarEm(santuario, Vector3.new(p.X, 1, p.Z), math.rad(p.Rot or 0))
		santuario.Parent = estacoes
		-- Proxy invisivel: o GameServer exige uma BasePart direta em `estacoes`.
		local alturaProxy = 1 + 3.6 * escalaAltar
		local altar = parte(
			estacoes,
			nomeAltar,
			Vector3.new(p.X, alturaProxy, p.Z),
			Vector3.new(6, 1, 6),
			Color3.new(1, 1, 1),
			Enum.Material.SmoothPlastic,
			1
		)
		altar.CanCollide = false
		altar.CanTouch = false
		altar.CanQuery = false
		prompt(altar, "Rebirth", 13)
		-- Placa acima do obelisco (18,6 local × 0,65): o HUD reescreve os requisitos.
		placaRebirth(altar, 18.6 * escalaAltar + 2)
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
	-- O disco/anel de pedra que cerca a Sala VIP é piso real: âncora e colisão explícitas.
	for _, disco in ipairs({ chaoVIP, terraco }) do
		for _, peca in ipairs(disco:GetDescendants()) do
			if peca:IsA("BasePart") then
				peca.Anchored = true
				peca.CanCollide = true
				peca.CanQuery = true
			end
		end
	end
	-- SurfaceY da Sala VIP: topo do terraço (y = 2). O octógono encosta aqui.
	local surfaceVIP = 2
	local santuarioVip = ModelFactory.santuarioVIP()
	-- Rot 180 do ponto SalaVIP: entrada virada para a ilha (norte).
	assentarEm(santuarioVip, Vector3.new(vip.X, surfaceVIP, vip.Z), math.rad(vipPonto.Rot or 0))
	santuarioVip.Parent = estacoes
	-- Piso interno do santuário (topo local 0,8): onde baú e Cristal Real pousam.
	local surfaceInterna = surfaceVIP + 0.8

	-- Barreiras perimetrais invisíveis da ilha VIP: 7 lados do octógono de raio 26.
	-- A face norte (90°) fica aberta: é a boca do colo que liga a Z1.
	local apotemaBordaVIP = 26 * math.cos(math.pi / 8)
	local ladoBordaVIP = 2 * 26 * math.sin(math.pi / 8) + 0.6
	for i = 0, 7 do
		local meio = math.rad(anexo.AnguloInicial + 22.5 + i * 45)
		if math.abs(meio - math.pi / 2) > 0.01 then
			local pos = Vector3.new(
				vip.X + math.cos(meio) * apotemaBordaVIP,
				surfaceVIP + 6,
				vip.Z + math.sin(meio) * apotemaBordaVIP
			)
			local muralha = parte(
				estacoes,
				"MuralhaVIP" .. i,
				pos,
				Vector3.new(ladoBordaVIP, 12, 0.8),
				Color3.new(1, 1, 1),
				Enum.Material.SmoothPlastic,
				1
			)
			muralha.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.pi / 2 - meio, 0)
			muralha.Anchored = true
			muralha.CanCollide = true
			muralha.CanTouch = false
			muralha.CanQuery = false
		end
	end

	-- Cristal Real: assentado na âncora central do santuário.
	local ancora = santuarioVip:FindFirstChild("AncoraCristal")
	local baseCristal = Vector3.new(vip.X, surfaceInterna, vip.Z)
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
	-- Superfície de apoio: o 04 ancora o encolhimento nesta altura.
	nucleoRei:SetAttribute("GroundY", baseCristal.Y)
	modeloRei:SetAttribute("GroundY", baseCristal.Y)
	local cliqueReal = Instance.new("ClickDetector")
	cliqueReal.MaxActivationDistance = Config.Extrator.Raio
	cliqueReal.Parent = nucleoRei
	prompt(nucleoRei, "Extrair Cristal Real", Config.Extrator.Raio)

	-- Baú VIP: visual apoiado no piso interno do santuário (SurfaceY + 0,8).
	-- O proxy invisível fica na MESMA altura, para o prompt nascer no chão.
	local bauX, bauZ = vip.X - 6, vip.Z - 9
	local bauDecor = ModelFactory.bauDecor()
	decorar(estacoes, bauDecor, Vector3.new(bauX, surfaceInterna, bauZ))
	-- Sem colisão/raycast no visual: o prompt mora no proxy e não pode ser ocluído.
	for _, peca in ipairs(bauDecor:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.CanCollide = false
			peca.CanTouch = false
			peca.CanQuery = false
		end
	end
	local bau = parte(
		estacoes,
		"BauVIP",
		Vector3.new(bauX, surfaceInterna + 1.2, bauZ),
		Vector3.new(5, 2.4, 5),
		Color3.fromRGB(92, 60, 36),
		Enum.Material.WoodPlanks,
		1
	)
	bau.CanCollide = false
	bau.CanTouch = false
	bau.CanQuery = false
	prompt(bau, "Abrir Baú VIP", 13)
	-- Placa do baú (9 x 2,8): ancorada no proxy central, 4,2 acima da tampa.
	etiqueta(bau, "BAÚ VIP", "Recompensa diária do Imperador", Color3.fromRGB(255, 214, 120), 4.2, nil, 60)

	-- Placa da Sala VIP: dourada, 11 x 3,2 studs, acima da cúpula/entrada.
	-- Âncora invisível no topo real do santuário: BasePart dá Adornee estável.
	local ancoraPlacaVIP = parte(
		estacoes,
		"PlacaVIPAncora",
		Vector3.new(vip.X, surfaceVIP + santuarioVip:GetExtentsSize().Y, vip.Z),
		Vector3.new(1, 1, 1),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		1
	)
	ancoraPlacaVIP.CanCollide = false
	ancoraPlacaVIP.CanTouch = false
	ancoraPlacaVIP.CanQuery = false
	-- BillboardGui próprio (não usa `etiqueta`): aqui o AlwaysOnTop evita que a
	-- viga do arco corte o título, e o constraint 34/12 garante leitura do 👑.
	local placaVIP = Instance.new("BillboardGui")
	placaVIP.Name = "PlacaVIP"
	placaVIP.Size = UDim2.new(11, 0, 3.2, 0) -- 11 x 3,2 studs em qualquer distância
	placaVIP.StudsOffsetWorldSpace = Vector3.new(0, 4.8, 0)
	placaVIP.AlwaysOnTop = true -- só esta placa: sobe por cima da geometria do arco
	placaVIP.LightInfluence = 0.2
	placaVIP.MaxDistance = 220
	local fundoVIP = Instance.new("Frame")
	fundoVIP.Size = UDim2.new(1, 0, 1, 0)
	fundoVIP.BackgroundColor3 = Color3.fromRGB(14, 18, 26)
	fundoVIP.BackgroundTransparency = 0.1
	fundoVIP.Parent = placaVIP
	local cantoVIP = Instance.new("UICorner")
	cantoVIP.CornerRadius = UDim.new(0, 16)
	cantoVIP.Parent = fundoVIP
	-- Traço escuro grosso: separa a placa dourada do céu claro.
	local bordaVIP = Instance.new("UIStroke")
	bordaVIP.Color = Color3.fromRGB(6, 8, 14)
	bordaVIP.Thickness = 3
	bordaVIP.Transparency = 0
	bordaVIP.Parent = fundoVIP
	local tituloVIP = Instance.new("TextLabel")
	tituloVIP.Name = "Titulo"
	tituloVIP.Size = UDim2.new(1, -20, 0.62, 0)
	tituloVIP.Position = UDim2.new(0, 10, 0, 3)
	tituloVIP.BackgroundTransparency = 1
	tituloVIP.Text = "ÁREA VIP"
	tituloVIP.TextColor3 = Color3.fromRGB(255, 214, 120)
	tituloVIP.TextScaled = true
	tituloVIP.TextWrapped = false
	tituloVIP.Font = Enum.Font.GothamBold
	tituloVIP.TextXAlignment = Enum.TextXAlignment.Center
	local limiteTituloVIP = Instance.new("UITextSizeConstraint")
	limiteTituloVIP.MinTextSize = 12
	limiteTituloVIP.MaxTextSize = 34
	limiteTituloVIP.Parent = tituloVIP
	tituloVIP.Parent = fundoVIP
	-- Coroa em ImageLabel: a placa 3D não depende de fonte de emoji.
	local coroaVIP = Instance.new("ImageLabel")
	coroaVIP.Name = "Coroa"
	coroaVIP.Position = UDim2.new(0, 8, 0, 6)
	coroaVIP.Size = UDim2.new(0, 40, 0, 40)
	coroaVIP.BackgroundTransparency = 1
	coroaVIP.Image = IconsConfig.url("CoroaVIP")
	coroaVIP.ZIndex = 2
	coroaVIP.Parent = fundoVIP
	local subVIP = Instance.new("TextLabel")
	subVIP.Name = "Subtitulo"
	subVIP.Size = UDim2.new(1, -20, 0.3, 0)
	subVIP.Position = UDim2.new(0, 10, 0.66, 0)
	subVIP.BackgroundTransparency = 1
	subVIP.Text = "Imperador · acesso exclusivo"
	subVIP.TextColor3 = Color3.fromRGB(255, 236, 180)
	subVIP.TextScaled = true
	subVIP.TextWrapped = false
	subVIP.Font = Enum.Font.Gotham
	subVIP.TextXAlignment = Enum.TextXAlignment.Center
	local limiteSubVIP = Instance.new("UITextSizeConstraint")
	limiteSubVIP.MinTextSize = 10
	limiteSubVIP.MaxTextSize = 20
	limiteSubVIP.Parent = subVIP
	subVIP.Parent = fundoVIP
	placaVIP.Parent = ancoraPlacaVIP

	-- Barreira amarela do vão frontal (0,8 → 8,8): neon âmbar translúcido e sólido.
	-- O GameServer usa Touched + grupo de colisão "BarreiraVIPGrupo" por jogador.
	-- A âncora do modelo é a fonte da verdade: nada de recalcular ângulo/raio aqui.
	local ancoraPorta = santuarioVip:FindFirstChild("AncoraPorta")
	local barreira = parte(
		estacoes,
		"BarreiraVIP",
		Vector3.new(vip.X, surfaceVIP + 4, vip.Z),
		Vector3.new(9, 8.4, 0.6),
		Color3.fromRGB(255, 210, 45),
		Enum.Material.Neon,
		0.45
	)
	barreira.Anchored = true
	barreira.CanCollide = true
	if ancoraPorta and ancoraPorta:IsA("BasePart") then
		-- 0,4 acima do centro da âncora (y local 4,4): cobre 0,8–8,8 sem fresta no topo.
		barreira.CFrame = ancoraPorta.CFrame * CFrame.new(0, 0.4, 0)
		barreira.Size = Vector3.new(9, 8.4, 0.6)
	else
		-- Fallback antigo: santuário sem âncora, barreira 26,5 studs à frente.
		local anguloEntrada = math.rad(vipPonto.Rot or 0)
		local direcaoEntrada = Vector3.new(-math.sin(anguloEntrada), 0, -math.cos(anguloEntrada))
		barreira.CFrame = CFrame.new(Vector3.new(vip.X, surfaceVIP + 4, vip.Z) + direcaoEntrada * 26.5)
			* CFrame.Angles(0, anguloEntrada, 0)
	end
	-- Parede real: o GameServer libera por grupo de colisão para quem é Imperador VIP.
	barreira.CanTouch = true
	barreira.CanQuery = false
	barreira:SetAttribute("GrupoColisao", "BarreiraVIPGrupo")
	luz(barreira, Color3.fromRGB(255, 210, 45), 12, 1.0)

	-- Game Passes agora vivem só na Loja do HUD: sem pavilhão nem vitrines no mapa.

	-- Portais (Secao 0 segura): remove visuais antigos (ArcoPortal/PortalAro/Sapata/Lintel),
	-- mas mantem a logica de progressao (BarreiraPortal + VeioPortal + atributos).
	for i, info in ipairs(Config.Portais) do
		local corDestino = if info.Zona == 2 then Color3.fromRGB(60, 230, 220) else Color3.fromRGB(170, 90, 255)
		local veuPortal = ModelFactory.barreiraPortal(corDestino, 13.8, 16.8)
		local veio = veuPortal:FindFirstChild("Veio")
		if veio and veio:IsA("BasePart") then
			veio.Name = "VeioPortal" .. i
			veio:SetAttribute("NivelRequerido", info.Nivel)
			veio:SetAttribute("OuroRequerido", info.Ouro)
			veio:SetAttribute("RebirthRequerido", info.Rebirth)
			veio:SetAttribute("Zona", info.Zona)
			veio:SetAttribute("Portal", i)
			veio.Transparency = 1
			veio.CanCollide = true
			veio.CanTouch = true
			veio.CanQuery = true
			luz(veio, corDestino, 10, 0.6)
		end
		for _, d in ipairs(veuPortal:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "VeioPortal" .. i then
				d.Transparency = 1
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
			end
		end
		ModelFactory.assentar(veuPortal, Vector3.new(info.Posicao.X, 1, info.Posicao.Z))
		veuPortal.Name = "BarreiraPortal_" .. i
		veuPortal.Parent = estacoes

		local alvoPlaca = veuPortal:FindFirstChild("VeioPortal" .. i)
		local requisitos = "Nivel " .. info.Nivel
		if info.Ouro > 0 then
			requisitos ..= " | " .. info.Ouro .. " ouro"
		end
		if info.Rebirth > 0 then
			requisitos ..= " | " .. info.Rebirth .. " rebirth"
		end
		local placa = etiqueta(
			alvoPlaca or veuPortal,
			"PORTAL\n" .. Config.Zonas[info.Zona].Nome,
			requisitos,
			corDestino,
			10,
			UDim2.new(0, 320, 0, 96),
			120
		)
		local titulo = placa:FindFirstChild("Titulo", true)
		if titulo and titulo:IsA("TextLabel") then
			titulo.TextScaled = true
			local limite = Instance.new("UITextSizeConstraint")
			limite.MaxTextSize = 46
			limite.MinTextSize = 10
			limite.Parent = titulo
		end
		local subtitulo = placa:FindFirstChild("Subtitulo", true)
		if subtitulo and subtitulo:IsA("TextLabel") then
			subtitulo.TextScaled = true
			local limiteSub = Instance.new("UITextSizeConstraint")
			limiteSub.MaxTextSize = 22
			limiteSub.MinTextSize = 8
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

	-- Hub Central de Códigos (Z1): baú de prêmios entre a praça e a forja.
	local posBau = Vector3.new(6, 1, 10)
	local modeloBau = ModelFactory.bauCodigos()
	decorar(estacoes, modeloBau, posBau, math.atan2(posBau.X, posBau.Z))
	-- Sem placa flutuante: o prompt "Abrir Códigos" já nomeia o baú sem poluir o topo.
	-- Anel fino de 24 segmentos no chão (sem disco ciano chapado sob o baú).
	local anelBauPecas = criarAnelBau(estacoes, posBau)
	-- Pulso discreto do anel: chama atenção sem cobrir o chão de ciano.
	task.spawn(function()
		while anelBauPecas[1] and anelBauPecas[1].Parent do
			local transparencia = 0.58 + 0.16 * math.sin(os.clock() * 2.4)
			for _, seg in ipairs(anelBauPecas) do
				seg.Transparency = transparencia
			end
			RunService.Heartbeat:Wait()
		end
	end)
	local corpoBau = modeloBau.PrimaryPart
	if corpoBau then
		prompt(corpoBau, "Abrir Códigos", 12)
		local ppBau = corpoBau:FindFirstChildOfClass("ProximityPrompt")
		if ppBau then
			ppBau.ObjectText = "Códigos & Prêmios"
		end
	end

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
	local mapa = workspace:FindFirstChild("MapaFixo")
	local pastaCristais = if raiz then raiz:FindFirstChild("Cristais") else nil
	local pastaJazidas = if mapa
		then mapa:FindFirstChild("Jazidas")
		elseif raiz then raiz:FindFirstChild("Jazidas")
		else nil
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
