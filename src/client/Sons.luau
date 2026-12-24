--!strict
-- Sons curtos de interface: cliques, modais, impacto e recompensas.
-- Usa apenas assets locais (rbxasset://) para nunca gerar erro de ContentId.
local SoundService = game:GetService("SoundService")

local Sons = {}

type Def = { id: string, volume: number, speed: number }

local DEFS: { [string]: Def } = {
	Clique = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.35, speed = 1.15 },
	Abrir = { id = "rbxasset://sounds/swoosh.wav", volume = 0.45, speed = 1.0 },
	Fechar = { id = "rbxasset://sounds/swoosh.wav", volume = 0.4, speed = 0.85 },
	Impacto = { id = "rbxasset://sounds/impact_water.mp3", volume = 0.25, speed = 1.6 },
	Quebra = { id = "rbxasset://sounds/action_falling.mp3", volume = 0.5, speed = 1.2 },
	Venda = { id = "rbxasset://sounds/action_get_up.mp3", volume = 0.45, speed = 1.1 },
	Premio = { id = "rbxasset://sounds/action_get_up.mp3", volume = 0.55, speed = 1.3 },
	Rebirth = { id = "rbxasset://sounds/action_jump.mp3", volume = 0.6, speed = 0.9 },
	Erro = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.35, speed = 0.7 },
}

-- Dois canais por som: cliques rápidos não cortam o efeito anterior.
local canais: { [string]: { Sound } } = {}
local proximo: { [string]: number } = {}
local ligado = true
local volumeSons = 1

-- Volume global (0..1) dos sons de interface; aplica também nos canais já criados.
function Sons.definirVolume(valor: number)
	if type(valor) ~= "number" or valor ~= valor then
		volumeSons = 1
	else
		volumeSons = math.clamp(valor, 0, 1)
	end
	for nome, lista in pairs(canais) do
		local def = DEFS[nome]
		if def then
			for _, som in ipairs(lista) do
				som.Volume = def.volume * volumeSons
			end
		end
	end
end

function Sons.volume(): number
	return volumeSons
end

-- Alterna o áudio da interface; devolve o novo estado para o botão.
function Sons.alternar(): boolean
	ligado = not ligado
	return ligado
end

function Sons.estaLigado(): boolean
	return ligado
end

-- Define o estado sem alternar: usado ao carregar o perfil do jogador.
function Sons.definir(estado: boolean)
	ligado = estado
end

local function criar(nome: string, def: Def): { Sound }
	local lista: { Sound } = {}
	for i = 1, 2 do
		local som = Instance.new("Sound")
		som.Name = nome .. i
		som.SoundId = def.id
		som.Volume = def.volume * volumeSons
		som.PlaybackSpeed = def.speed
		som.RollOffMode = Enum.RollOffMode.InverseTapered
		som.Parent = SoundService
		lista[i] = som
	end
	return lista
end

function Sons.tocar(nome: string)
	if not ligado then
		return
	end
	local def = DEFS[nome]
	if not def then
		return
	end
	local lista = canais[nome]
	if not lista then
		lista = criar(nome, def)
		canais[nome] = lista
	end
	local indice = (proximo[nome] or 0) % #lista + 1
	proximo[nome] = indice
	local som = lista[indice]
	som.Volume = def.volume * volumeSons
	som.TimePosition = 0
	som:Play()
end

return Sons
