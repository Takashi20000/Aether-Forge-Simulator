--!strict
-- Persistência do Aether Forge: DataStore com fallback em memória.
local DataStoreService = game:GetService("DataStoreService")

export type Dados = {
	Ouro: number,
	Nivel: number,
	XP: number,
	GearTier: number,
	Fragmentos: number,
	Upgrades: { Mochila: number, Velocidade: number, SlotPet: number },
	InventarioPets: { [string]: number },
	PetsEquipados: { string },
}

local DataManager = {}
local Store: DataStore? = nil
local cache: { [number]: Dados } = {}
local modoMemoria = false
local avisou = false

-- Avisa uma vez para não poluir o Output a cada autosave.
local function avisar(mensagem: string)
	if avisou then
		return
	end
	avisou = true
	warn("[DataManager] " .. mensagem .. " Progresso mantido em memória nesta sessão.")
end

-- Criação do store também pode falhar em place local não publicado.
local okStore, resultadoStore = pcall(function()
	return DataStoreService:GetDataStore("AetherForge_v1")
end)
if okStore then
	Store = resultadoStore
else
	modoMemoria = true
	avisar("GetDataStore falhou (" .. tostring(resultadoStore) .. "). Publique o place e ative API Services.")
end

-- Estrutura inicial de um jogador novo.
local function novo(): Dados
	return {
		Ouro = 0,
		Nivel = 1,
		XP = 0,
		GearTier = 1,
		Fragmentos = 0,
		Upgrades = { Mochila = 0, Velocidade = 0, SlotPet = 0 },
		InventarioPets = {},
		PetsEquipados = {},
	}
end

-- Sanitização: nunca confie no formato que vem do DataStore.
local function normalizar(raw: any): Dados
	local dados = novo()
	if type(raw) ~= "table" then
		return dados
	end
	if type(raw.Ouro) == "number" then dados.Ouro = math.max(0, math.floor(raw.Ouro)) end
	if type(raw.Nivel) == "number" then dados.Nivel = math.clamp(math.floor(raw.Nivel), 1, 1000) end
	if type(raw.XP) == "number" then dados.XP = math.max(0, math.floor(raw.XP)) end
	if type(raw.GearTier) == "number" then dados.GearTier = math.clamp(math.floor(raw.GearTier), 1, 5) end
	if type(raw.Fragmentos) == "number" then dados.Fragmentos = math.max(0, math.floor(raw.Fragmentos)) end
	if type(raw.Upgrades) == "table" then
		for _, chave in ipairs({ "Mochila", "Velocidade", "SlotPet" }) do
			if type(raw.Upgrades[chave]) == "number" then
				dados.Upgrades[chave] = math.clamp(math.floor(raw.Upgrades[chave]), 0, 20)
			end
		end
	end
	if type(raw.InventarioPets) == "table" then
		for nome, quantidade in pairs(raw.InventarioPets) do
			if type(nome) == "string" and type(quantidade) == "number" then
				dados.InventarioPets[nome] = math.max(1, math.floor(quantidade))
			end
		end
	end
	if type(raw.PetsEquipados) == "table" then
		for _, nome in ipairs(raw.PetsEquipados) do
			if type(nome) == "string" and #dados.PetsEquipados < 4 then
				table.insert(dados.PetsEquipados, nome)
			end
		end
	end
	return dados
end

-- Carrega do DataStore ou do cache, sem lançar erro para o jogo.
function DataManager.carregar(userId: number): Dados
	local existente = cache[userId]
	if existente then
		return existente
	end
	local dados = novo()
	if not modoMemoria and Store then
		local ok, resultado = pcall(function()
			return Store:GetAsync(tostring(userId))
		end)
		if ok then
			dados = normalizar(resultado)
		else
			modoMemoria = true
			avisar("GetAsync falhou (ative API Services): " .. tostring(resultado) .. ".")
		end
	end
	cache[userId] = dados
	return dados
end

function DataManager.obter(userId: number): Dados?
	return cache[userId]
end

-- Salva uma cópia simples; em modo memória só atualiza o cache.
function DataManager.salvar(userId: number, dados: Dados): boolean
	cache[userId] = dados
	if modoMemoria or not Store then
		return false
	end
	local copia: Dados = {
		Ouro = dados.Ouro,
		Nivel = dados.Nivel,
		XP = dados.XP,
		GearTier = dados.GearTier,
		Fragmentos = dados.Fragmentos,
		Upgrades = {
			Mochila = dados.Upgrades.Mochila,
			Velocidade = dados.Upgrades.Velocidade,
			SlotPet = dados.Upgrades.SlotPet,
		},
		InventarioPets = {},
		PetsEquipados = {},
	}
	for nome, quantidade in pairs(dados.InventarioPets) do
		copia.InventarioPets[nome] = quantidade
	end
	for i, nome in ipairs(dados.PetsEquipados) do
		copia.PetsEquipados[i] = nome
	end
	local ok, err = pcall(function()
		Store:SetAsync(tostring(userId), copia)
	end)
	if not ok then
		modoMemoria = true
		avisar("SetAsync falhou (ative API Services): " .. tostring(err) .. ".")
	end
	return ok
end

function DataManager.estaEmMemoria(): boolean
	return modoMemoria
end

return DataManager
