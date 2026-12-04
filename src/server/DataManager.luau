--!strict
-- Persistência do Aether Forge: DataStore com fallback em memória.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Economy = require(ReplicatedStorage.Shared.Economy)
local PlayerStats = require(ReplicatedStorage.Shared.config.PlayerStats)

export type Dados = {
	Ouro: number,
	Nivel: number,
	XP: number,
	GearTier: number,
	Fragmentos: number,
	Gemas: number,
	Rebirths: number,
	Upgrades: { Mochila: number, Velocidade: number, SlotPet: number, Inventario: number },
	InventarioPets: { [string]: number },
	PetsEquipados: { string },
	Runas: { [string]: boolean },
	CodigosResgatados: { [string]: boolean },
	Missoes: { { Tipo: number, Progresso: number } },
	GiftsColetados: { [number]: boolean },
	LastVipChestClaim: number,
}

local DataManager = {}
local Store: DataStore? = nil
local cache: { [number]: Dados } = {}
local modoMemoria = false
local avisou = false

local function avisar(mensagem: string)
	if avisou then
		return
	end
	avisou = true
	warn("[DataManager] " .. mensagem .. " Progresso mantido em memória nesta sessão.")
end

local okStore, resultadoStore = pcall(function()
	return DataStoreService:GetDataStore("AetherForge_v2")
end)
if okStore then
	Store = resultadoStore
else
	modoMemoria = true
	avisar("GetDataStore falhou (" .. tostring(resultadoStore) .. "). Publique o place e ative API Services.")
end

-- Runas padrão: todas as runas válidas desligadas.
local function runasPadrao(): { [string]: boolean }
	local runas: { [string]: boolean } = {}
	for chave in pairs(Config.Runas) do
		runas[chave] = false
	end
	return runas
end

-- Estrutura inicial de um jogador novo.
local function novo(): Dados
	local missoes = {}
	for i = 1, 3 do
		missoes[i] = { Tipo = i, Progresso = 0 }
	end
	return {
		Ouro = 0,
		Nivel = 1,
		XP = 0,
		GearTier = 1,
		Fragmentos = 0,
		Gemas = 0,
		Rebirths = 0,
		Upgrades = { Mochila = 0, Velocidade = 0, SlotPet = 0, Inventario = 0 },
		InventarioPets = {},
		PetsEquipados = {},
		Runas = runasPadrao(),
		CodigosResgatados = {},
		Missoes = missoes,
		GiftsColetados = {},
		LastVipChestClaim = 0,
	}
end

-- Sanitização: nunca confie no formato que vem do DataStore.
local function normalizar(raw: any): Dados
	local dados = novo()
	if type(raw) ~= "table" then
		return dados
	end
	if type(raw.Ouro) == "number" then
		dados.Ouro = math.max(0, math.floor(raw.Ouro))
	end
	if type(raw.Nivel) == "number" then
		dados.Nivel = math.clamp(math.floor(raw.Nivel), 1, 1000)
	end
	if type(raw.XP) == "number" then
		dados.XP = math.max(0, math.floor(raw.XP))
	end
	if type(raw.GearTier) == "number" then
		dados.GearTier = math.clamp(math.floor(raw.GearTier), 1, 5)
	end
	if type(raw.Fragmentos) == "number" then
		dados.Fragmentos = math.max(0, math.floor(raw.Fragmentos))
	end
	if type(raw.Gemas) == "number" then
		dados.Gemas = math.max(0, math.floor(raw.Gemas))
	end
	if type(raw.Rebirths) == "number" then
		dados.Rebirths = math.clamp(math.floor(raw.Rebirths), 0, Config.Rebirth.MaxRebirths)
	end
	-- Timestamp Unix do baú VIP: inteiro >= 0, sem NaN nem infinito.
	local vip = raw.LastVipChestClaim
	if type(vip) == "number" and vip == vip and vip ~= math.huge and vip ~= -math.huge then
		dados.LastVipChestClaim = math.max(0, math.floor(vip))
	end
	if type(raw.Upgrades) == "table" then
		local tabela: any = dados.Upgrades
		local limites: any = Config.Upgrades
		for _, chave in ipairs({ "Mochila", "Velocidade", "SlotPet", "Inventario" }) do
			local info = limites[chave]
			if info and type(raw.Upgrades[chave]) == "number" then
				local v = Economy.SanitizeNumber(raw.Upgrades[chave], info.MaxLevel)
				tabela[chave] = math.clamp(math.floor(v), 0, info.MaxLevel)
			end
		end
	end
	-- Migra chaves antigas (sem estágio) para "Nome|Normal".
	if type(raw.InventarioPets) == "table" then
		for nome, quantidade in pairs(raw.InventarioPets) do
			if type(nome) == "string" and type(quantidade) == "number" then
				local qtd = math.floor(Economy.SanitizeNumber(quantidade, Config.MAX_PET_INVENTORY_COM_PASS))
				if qtd > 0 then
					local chave = if string.find(nome, "|", 1, true) then nome else nome .. "|Normal"
					dados.InventarioPets[chave] = qtd
				end
			end
		end
	end
	if type(raw.PetsEquipados) == "table" then
		for _, nome in ipairs(raw.PetsEquipados) do
			if type(nome) == "string" and #dados.PetsEquipados < Config.MAX_EQUIPPED_SLOTS_COM_PASS then
				local chave = if string.find(nome, "|", 1, true) then nome else nome .. "|Normal"
				-- Cópias iguais são válidas: o limite é o total de slots equipados.
				if #dados.PetsEquipados < Config.MAX_EQUIPPED_SLOTS_COM_PASS then
					table.insert(dados.PetsEquipados, chave)
				end
			end
		end
	end
	-- Whitelist de runas: só copia chaves válidas marcadas como true.
	-- Evita que um save antigo reintroduza a Runa Magnetica removida.
	if type(raw.Runas) == "table" then
		local runasRaw: any = raw.Runas
		for chave in pairs(Config.Runas) do
			if runasRaw[chave] == true then
				dados.Runas[chave] = true
			end
		end
	end
	if type(raw.CodigosResgatados) == "table" then
		for chave, valor in pairs(raw.CodigosResgatados) do
			if type(chave) == "string" and valor == true then
				dados.CodigosResgatados[chave] = true
			end
		end
	end
	if type(raw.Missoes) == "table" then
		for i = 1, 3 do
			if type(raw.Missoes[i]) == "table" and type(raw.Missoes[i].Tipo) == "number" then
				dados.Missoes[i].Tipo = math.clamp(math.floor(raw.Missoes[i].Tipo), 1, #novo().Missoes)
				if type(raw.Missoes[i].Progresso) == "number" then
					dados.Missoes[i].Progresso = math.max(0, math.floor(raw.Missoes[i].Progresso))
				end
			end
		end
	end
	if type(raw.GiftsColetados) == "table" then
		for i, valor in pairs(raw.GiftsColetados) do
			if type(i) == "number" and valor == true then
				dados.GiftsColetados[i] = true
			end
		end
	end
	return dados
end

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

-- Aplica stats derivados (velocidade) no personagem já carregado.
function DataManager.AplicarStats(jogador: Player): boolean
	local dados = cache[jogador.UserId]
	if not dados then
		return false
	end
	local personagem = jogador.Character
	if not personagem then
		return false
	end
	return PlayerStats.Aplicar(jogador, personagem, dados)
end

function DataManager.salvar(userId: number, dados: Dados): boolean
	cache[userId] = dados
	if modoMemoria or not Store then
		return false
	end
	local copia = {
		Ouro = dados.Ouro,
		Nivel = dados.Nivel,
		XP = dados.XP,
		GearTier = dados.GearTier,
		Fragmentos = dados.Fragmentos,
		Gemas = dados.Gemas,
		Rebirths = dados.Rebirths,
		Upgrades = {
			Mochila = dados.Upgrades.Mochila,
			Velocidade = dados.Upgrades.Velocidade,
			SlotPet = dados.Upgrades.SlotPet,
			Inventario = dados.Upgrades.Inventario,
		},
		InventarioPets = {},
		PetsEquipados = {},
		Runas = {},
		CodigosResgatados = {},
		Missoes = {},
		GiftsColetados = {},
		LastVipChestClaim = dados.LastVipChestClaim,
	}
	for nome, quantidade in pairs(dados.InventarioPets) do
		copia.InventarioPets[nome] = quantidade
	end
	for i, nome in ipairs(dados.PetsEquipados) do
		copia.PetsEquipados[i] = nome
	end
	for chave, valor in pairs(dados.Runas) do
		copia.Runas[chave] = valor
	end
	for chave, valor in pairs(dados.CodigosResgatados) do
		copia.CodigosResgatados[chave] = valor
	end
	for i, m in ipairs(dados.Missoes) do
		copia.Missoes[i] = { Tipo = m.Tipo, Progresso = m.Progresso }
	end
	for i, valor in pairs(dados.GiftsColetados) do
		copia.GiftsColetados[i] = valor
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
