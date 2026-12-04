--!strict
-- Persistência do Aether Forge: DataStore com fallback em memória.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Economy = require(ReplicatedStorage.Shared.Economy)
local PlayerStats = require(ReplicatedStorage.Shared.config.PlayerStats)
local BoostService = require(script.Parent.core.BoostService)

export type Dados = {
	Ouro: number,
	Nivel: number,
	XP: number,
	GearTier: number,
	Fragmentos: number,
	Gemas: number,
	Rebirths: number,
	Upgrades: { Mochila: number, Velocidade: number, SlotPet: number, Inventario: number },
	-- Pets por instância: id único (GUID) -> dados exibíveis.
	Pets: { [string]: { Nome: string, Estagio: string } },
	PetsEquipados: { string },
	Schema: string,
	Runas: { [string]: boolean },
	CodigosResgatados: { [string]: boolean },
	Missoes: { { Tipo: number, Progresso: number } },
	GiftsColetados: { [number]: boolean },
	LastVipChestClaim: number,
	BoostInventory: { [string]: number },
	ActiveBoosts: { [string]: { Multiplier: number, ExpiresAt: number } },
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
		Pets = {},
		PetsEquipados = {},
		Schema = "v2_S1",
		Runas = runasPadrao(),
		CodigosResgatados = {},
		Missoes = missoes,
		GiftsColetados = {},
		LastVipChestClaim = 0,
		BoostInventory = {},
		ActiveBoosts = {},
	}
end

-- Teto absoluto de instâncias (inclui bônus de passe).
local MAX_PETS = Config.MAX_PET_INVENTORY_COM_PASS

local function novoId(): string
	return HttpService:GenerateGUID(false)
end

-- Save novo: valida instâncias e remove ids órfãos dos equipados.
local function lerPetsNovos(raw: any, dados: Dados)
	if type(raw.Pets) ~= "table" then
		return
	end
	for id, pet in pairs(raw.Pets) do
		if type(id) == "string" and type(pet) == "table" and type(pet.Nome) == "string" then
			local estagio = if type(pet.Estagio) == "string" then pet.Estagio else "Normal"
			dados.Pets[id] = { Nome = pet.Nome, Estagio = estagio }
		end
	end
	local ids: { string } = {}
	if type(raw.PetsEquipados) == "table" then
		for _, id in ipairs(raw.PetsEquipados) do
			if type(id) == "string" and #ids < MAX_PETS then
				table.insert(ids, id)
			end
		end
	end
	dados.PetsEquipados = Economy.IdsValidos(dados.Pets, ids)
end

-- Migração única: cada unidade da contagem antiga vira uma instância com id.
local function migrarPetsLegado(raw: any, dados: Dados)
	local porChave: { [string]: { string } } = {}
	local total = 0
	if type(raw.InventarioPets) == "table" then
		for nome, quantidade in pairs(raw.InventarioPets) do
			if type(nome) == "string" and type(quantidade) == "number" then
				local chave = if string.find(nome, "|", 1, true) then nome else nome .. "|Normal"
				local nomePet, estagio = Economy.SepararChave(chave)
				local qtd = math.floor(Economy.SanitizeNumber(quantidade, MAX_PETS))
				porChave[chave] = porChave[chave] or {}
				for _ = 1, qtd do
					if total >= MAX_PETS then
						break
					end
					local id = novoId()
					dados.Pets[id] = { Nome = nomePet, Estagio = estagio }
					table.insert(porChave[chave], id)
					total += 1
				end
			end
		end
	end
	-- Equipados antigos eram chaves: cada entrada consome uma instância livre.
	if type(raw.PetsEquipados) == "table" then
		for _, nome in ipairs(raw.PetsEquipados) do
			if type(nome) == "string" and #dados.PetsEquipados < Config.MAX_EQUIPPED_SLOTS_COM_PASS then
				local chave = if string.find(nome, "|", 1, true) then nome else nome .. "|Normal"
				local lista = porChave[chave]
				if lista and #lista > 0 then
					local id = table.remove(lista, 1)
					if id then
						table.insert(dados.PetsEquipados, id)
					end
				end
			end
		end
	end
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
	-- Pets: save novo lê instâncias; save antigo migra a contagem uma única vez.
	if raw.Schema == "v2_S1" then
		lerPetsNovos(raw, dados)
	else
		migrarPetsLegado(raw, dados)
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
	-- Boosts: cópia bruta aqui; sanitização e expiração ficam no BoostService.
	local bruto: any = raw
	dados.BoostInventory = if type(bruto.BoostInventory) == "table" then bruto.BoostInventory else {}
	dados.ActiveBoosts = if type(bruto.ActiveBoosts) == "table" then bruto.ActiveBoosts else {}
	BoostService.Normalizar(dados)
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
	return PlayerStats.Aplicar(jogador, personagem, dados, BoostService.BonusVelocidade(dados))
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
		Pets = {},
		PetsEquipados = {},
		Schema = dados.Schema,
		BoostInventory = {},
		ActiveBoosts = {},
		Runas = {},
		CodigosResgatados = {},
		Missoes = {},
		GiftsColetados = {},
		LastVipChestClaim = dados.LastVipChestClaim,
	}
	-- Cópia profunda: swap/rollback nunca compartilha as instâncias.
	for id, pet in pairs(dados.Pets) do
		copia.Pets[id] = { Nome = pet.Nome, Estagio = pet.Estagio }
	end
	for i, id in ipairs(dados.PetsEquipados) do
		copia.PetsEquipados[i] = id
	end
	for id, quantidade in pairs(dados.BoostInventory) do
		copia.BoostInventory[id] = quantidade
	end
	for tipo, boost in pairs(dados.ActiveBoosts) do
		copia.ActiveBoosts[tipo] = { Multiplier = boost.Multiplier, ExpiresAt = boost.ExpiresAt }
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
