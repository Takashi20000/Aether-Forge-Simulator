--!strict
-- Fábrica de modelos 3D multi-peças: só peças nativas, sem assets externos.
local ModelFactory = {}

-- Peça base com todos os ajustes usados pelos modelos.
local function parte(nome: string, pos: Vector3, tam: Vector3, cor: Color3, material: Enum.Material, transparencia: number?): Part
	local p = Instance.new("Part")
	p.Name, p.Position, p.Size, p.Color, p.Material = nome, pos, tam, cor, material
	p.Transparency = transparencia or 0
	p.Anchored = true
	return p
end

-- Aglomerado de cristais: pontas inclinadas sobre base de Slate com núcleo Neon.
function ModelFactory.cristal(cor: Color3, escala: number): Model
	local modelo = Instance.new("Model")
	modelo.Name = "CrystalCluster"
	local base = parte("Base", Vector3.new(0, 0, 0), Vector3.new(5 * escala, 1.5, 5 * escala), Color3.fromRGB(70, 75, 90), Enum.Material.Slate)
	base.Parent = modelo
	for i = 1, 5 do
		local angulo = (i - 1) * (math.pi * 2 / 5)
		local ponta = parte("Ponta" .. i, Vector3.new(math.cos(angulo) * 1.5 * escala, 2.6 * escala, math.sin(angulo) * 1.5 * escala), Vector3.new(1.1 * escala, 5 * escala, 1.1 * escala), cor, Enum.Material.Neon, 0.15)
		ponta.Rotation = Vector3.new(math.cos(angulo) * 18, i * 30, math.sin(angulo) * 18)
		ponta.Parent = modelo
	end
	local nucleo = parte("Nucleo", Vector3.new(0, 2 * escala, 0), Vector3.new(1.6 * escala, 2.4 * escala, 1.6 * escala), Color3.new(1, 1, 1), Enum.Material.Neon, 0.35)
	nucleo.Parent = modelo
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness, luz.Parent = cor, 14, 3, nucleo
	return modelo
end

-- Ovo oval: esferas escalonadas, manchas e anel rúnico orbitando.
function ModelFactory.ovo(cor: Color3, nome: string): Model
	local modelo = Instance.new("Model")
	modelo.Name = "Ovo_" .. nome
	local base = parte("Pedestal", Vector3.new(0, 0, 0), Vector3.new(7, 1.2, 7), Color3.fromRGB(210, 195, 165), Enum.Material.Marble)
	base.Parent = modelo
	local casca = parte("Casca", Vector3.new(0, 3, 0), Vector3.new(4.5, 5.5, 4.5), cor, Enum.Material.SmoothPlastic)
	casca.Shape = Enum.PartType.Ball
	casca.Parent = modelo
	for i = 1, 4 do
		local mancha = parte("Mancha" .. i, Vector3.new(math.cos(i * 1.6) * 1.9, 2.6 + i * 0.4, math.sin(i * 1.6) * 1.9), Vector3.new(1.1, 1.1, 1.1), Color3.new(1, 1, 1), Enum.Material.Neon, 0.4)
		mancha.Shape = Enum.PartType.Ball
		mancha.Parent = modelo
	end
	local anel = parte("Anel", Vector3.new(0, 3, 0), Vector3.new(6, 0.2, 6), Color3.fromRGB(255, 215, 90), Enum.Material.Neon, 0.3)
	anel.Shape = Enum.PartType.Cylinder
	anel.Parent = modelo
	modelo:SetAttribute("Girar", true)
	return modelo
end

-- Árvore estilizada: tronho cilíndrico e copa de esferas.
function ModelFactory.arvore(pos: Vector3, escala: number): Model
	local modelo = Instance.new("Model")
	modelo.Name = "Arvore"
	local tronco = parte("Tronco", pos + Vector3.new(0, 3 * escala, 0), Vector3.new(1.4 * escala, 6 * escala, 1.4 * escala), Color3.fromRGB(105, 75, 55), Enum.Material.Wood)
	tronco.Shape = Enum.PartType.Cylinder
	tronco.Parent = modelo
	for i = 1, 3 do
		local copa = parte("Copa" .. i, pos + Vector3.new((i - 2) * 1.6 * escala, (7 + i % 2) * escala, 0), Vector3.new(4 * escala, 3.2 * escala, 4 * escala), Color3.fromRGB(60 + i * 12, 150 + i * 15, 110), Enum.Material.Grass)
		copa.Shape = Enum.PartType.Ball
		copa.Parent = modelo
	end
	return modelo
end

-- Poste de lanterna quente ao longo dos caminhos.
function ModelFactory.lanterna(pos: Vector3): Model
	local modelo = Instance.new("Model")
	modelo.Name = "Lanterna"
	local poste = parte("Poste", pos + Vector3.new(0, 3, 0), Vector3.new(0.6, 6, 0.6), Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
	poste.Parent = modelo
	local lampada = parte("Lampada", pos + Vector3.new(0, 6.4, 0), Vector3.new(1.4, 1.4, 1.4), Color3.fromRGB(255, 205, 110), Enum.Material.Neon)
	lampada.Shape = Enum.PartType.Ball
	lampada.Parent = modelo
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness, luz.Parent = Color3.fromRGB(255, 200, 110), 22, 2, lampada
	return modelo
end

return ModelFactory
