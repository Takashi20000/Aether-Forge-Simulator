--!strict
-- Clona e encaixa os modelos rigados guardados em ReplicatedStorage.Assets3D.
-- O visual 3D mantém os Bones; as primitivas do modelo antigo ficam invisíveis
-- para preservar prompts, atributos, tags e a colisão já calibrada do mapa.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets3D = {}

-- Todos os FBX foram normalizados com a maior dimensão exatamente 2.0.
local TAMANHO_BASE = 2.0

local function pasta(): Instance?
	return ReplicatedStorage:FindFirstChild("Assets3D")
end

-- Remove o que o importador FBX cria além do necessário (poses iniciais e
-- PackageLink): os Bones já guardam a pose de repouso em Position.
local function limparCopia(copia: Model): Model
	local poses = copia:FindFirstChild("InitialPoses")
	if poses then
		poses:Destroy()
	end
	for _, filho in ipairs(copia:GetChildren()) do
		if filho:IsA("PackageLink") then
			filho:Destroy()
		end
	end
	return copia
end

-- Clona um asset e leva as tags do template junto (CollectionService não é
-- copiado automaticamente em todas as versões do Studio).
function Assets3D.clonar(nome: string): Model?
	local p = pasta()
	local base = p and p:FindFirstChild(nome)
	if not base or not base:IsA("Model") then
		return nil
	end
	local copia = base:Clone()
	limparCopia(copia)
	for _, tag in ipairs(CollectionService:GetTags(base)) do
		CollectionService:AddTag(copia, tag)
	end
	return copia
end

-- Diz se o modelo importado existe no lugar.
function Assets3D.disponivel(nome: string): boolean
	local p = pasta()
	return p ~= nil and p:FindFirstChild(nome) ~= nil
end

-- Troca o visual das primitivas pelo modelo rigado `nome`, encaixado na mesma
-- caixa do modelo original. As peças primitivas continuam ali (invisíveis)
-- para não perder prompts, atributos, tags, luzes e a colisão já calibrada.
function Assets3D.aplicar(alvo: Model, nome: string, ancorar: boolean?): Model
	local copia = Assets3D.clonar(nome)
	if not copia then
		return alvo
	end

	local cfAlvo, tamanhoAlvo = alvo:GetBoundingBox()
	local maior = math.max(tamanhoAlvo.X, tamanhoAlvo.Y, tamanhoAlvo.Z)
	if maior <= 1e-3 then
		copia:Destroy()
		return alvo
	end

	-- Escala uniforme até a maior dimensão bater com a do modelo primitivo.
	copia:ScaleTo(maior / TAMANHO_BASE)
	local cfCopia = copia:GetBoundingBox()
	copia:PivotTo(copia:GetPivot() + (cfAlvo.Position - cfCopia.Position))

	for _, peca in ipairs(alvo:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.Transparency = 1
			peca.CastShadow = false
		end
	end

	local fixar = if ancorar == nil then true else ancorar
	for _, peca in ipairs(copia:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.Anchored = fixar
			peca.CanCollide = false
			peca.CanTouch = false
			peca.CanQuery = false
			peca.Massless = true
			peca.CastShadow = true
		end
	end

	copia.Name = "Visual_" .. nome
	copia.Parent = alvo
	return alvo
end

return Assets3D
