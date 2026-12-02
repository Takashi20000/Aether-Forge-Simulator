--!strict
-- Monta o mundo do Aether Forge só com peças nativas: sem assets externos.
local Config = require(script.Parent.GameConfig)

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
	bg.AlwaysOnTop = true
	bg.MaxDistance = 150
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
		local chao = parte(root, "Chao_Z" .. i, zona.Centro, Vector3.new(150, 2, 150), zona.Cor, Enum.Material.SmoothPlastic)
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
			local cristal = parte(cristais, "Cristal_Z" .. i .. "_" .. j, pos, Vector3.new(2.5, 7, 2.5), cor, Enum.Material.Neon, 0.1)
			cristal.Rotation = Vector3.new(0, j * 23, 0)
			cristal:SetAttribute("Vida", Config.CristalVida)
			cristal:SetAttribute("MaxVida", Config.CristalVida)
			cristal:SetAttribute("Zona", i)
			local clique = Instance.new("ClickDetector")
			clique.MaxActivationDistance = Config.AlcanceExtracao
			clique.Parent = cristal
			prompt(cristal, "Extrair Fragmentos", Config.AlcanceExtracao)
			luz(cristal, cor, 14, 3)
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
		local pedestal = parte(estacoes, "Ovo_" .. chave, posicoesOvos[i], Vector3.new(10, 3, 10), ovo.Cor, Enum.Material.Neon)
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
	for i, info in ipairs(Config.Portais) do
		local portal = parte(estacoes, "Portal_" .. i, info.Posicao, Vector3.new(22, 14, 2), Color3.fromRGB(180, 90, 255), Enum.Material.Neon, 0.55)
		portal:SetAttribute("NivelRequerido", info.Nivel)
		portal:SetAttribute("Zona", info.Zona)
		etiqueta(portal, info.Nome .. " - Nv." .. info.Nivel, Color3.new(1, 1, 1), 10)
		luz(portal, Color3.fromRGB(180, 90, 255), 35, 4)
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
