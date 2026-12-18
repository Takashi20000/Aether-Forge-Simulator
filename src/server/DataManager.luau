--!strict
-- Persistência do Aether Forge: DataStore com fallback em memória.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Economy = require(ReplicatedStorage.Shared.Economy)
local PlayerStats = require(ReplicatedStorage.Shared.config.PlayerStats)
local BoostService = require(script.Parent.core.BoostService)

export type DiariasDados = {
	Dia: number,
	Ids: { string },
	Progresso: { [string]: number },
	Resgatadas: { [string]: boolean },
}

export type MissoesDados = {
	Capitulo: number,
	Resgatadas: { [string]: boolean },
	Progresso: { [string]: number },
	Diarias: DiariasDados,
}

export type Dados = {
	Ouro: number,
	OuroGanho: number,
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
	Missoes: MissoesDados,
	UnlockedZones: { [number]: boolean },
	GiftsColetados: { [number]: boolean },
	LastVipChestClaim: number,
	BoostInventory: { [string]: number },
	ActiveBoosts: { [string]: { Multiplier: number, ExpiresAt: number } },
	-- Roleta da Sorte: último giro grátis (os.time) e giros extras pagos.
	LastFreeSpinTime: number,
	BonusSpins: number,
	-- Preferências do jogador: persistem entre sessões.
	Preferencias: { Som: boolean, Popups: boolean, Guia: boolean },
	-- Diário de coleção (B4): descobertos e marcos resgatados (idempotente).
	PetsDescobertos: { [string]: boolean },
	DiarioMarcosResgatados: { [string]: boolean },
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
	return {
		Ouro = 0,
		OuroGanho = 0,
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
		Missoes = {
			Capitulo = 1,
			Resgatadas = {},
			Progresso = {},
			Diarias = { Dia = 0, Ids = {}, Progresso = {}, Resgatadas = {} },
		},
		UnlockedZones = { [1] = true },
		GiftsColetados = {},
		LastVipChestClaim = 0,
		BoostInventory = {},
		ActiveBoosts = {},
		LastFreeSpinTime = 0,
		BonusSpins = 0,
		Preferencias = { Som = true, Popups = true, Guia = true },
		PetsDescobertos = {},
		DiarioMarcosResgatados = {},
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

-- Zonas: só chaves 1..3 booleanas; a zona 1 nunca é bloqueada.
local function normalizarZonas(raw: any, dados: Dados)
	if type(raw) == "table" then
		for i = 1, 3 do
			if raw[i] == true then
				dados.UnlockedZones[i] = true
			end
		end
	end
	dados.UnlockedZones[1] = true
end

-- Missões novas: capítulo + resgatadas + progresso + diárias.
local function normalizarMissoes(raw: any, dados: Dados)
	if type(raw) ~= "table" or type(raw.Capitulo) ~= "number" then
		return -- array antigo de 3 missões: descartado sem erro.
	end
	dados.Missoes.Capitulo = math.clamp(math.floor(raw.Capitulo), 1, 3)
	if type(raw.Resgatadas) == "table" then
		for id, valor in pairs(raw.Resgatadas) do
			if type(id) == "string" and valor == true then
				dados.Missoes.Resgatadas[id] = true
			end
		end
	end
	if type(raw.Progresso) == "table" then
		for id, valor in pairs(raw.Progresso) do
			if type(id) == "string" and type(valor) == "number" then
				dados.Missoes.Progresso[id] = math.max(0, math.floor(valor))
			end
		end
	end
	local diariasRaw: any = raw.Diarias
	if type(diariasRaw) ~= "table" then
		return
	end
	local diarias = dados.Missoes.Diarias
	if type(diariasRaw.Dia) == "number" then
		diarias.Dia = math.max(0, math.floor(diariasRaw.Dia))
	end
	if type(diariasRaw.Ids) == "table" then
		for _, id in ipairs(diariasRaw.Ids) do
			if type(id) == "string" then
				table.insert(diarias.Ids, id)
			end
		end
	end
	if type(diariasRaw.Progresso) == "table" then
		for id, valor in pairs(diariasRaw.Progresso) do
			if type(id) == "string" and type(valor) == "number" then
				diarias.Progresso[id] = math.max(0, math.floor(valor))
			end
		end
	end
	if type(diariasRaw.Resgatadas) == "table" then
		for id, valor in pairs(diariasRaw.Resgatadas) do
			if type(id) == "string" and valor == true then
				diarias.Resgatadas[id] = true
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
	if type(raw.OuroGanho) == "number" then
		dados.OuroGanho = math.max(0, math.floor(raw.OuroGanho))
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
	normalizarZonas(raw.UnlockedZones, dados)
	normalizarMissoes(raw.Missoes, dados)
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
	-- Roleta: tolera save antigo sem os campos e limita giros acumulados.
	dados.LastFreeSpinTime = math.max(0, math.floor(tonumber(bruto.LastFreeSpinTime) or 0))
	dados.BonusSpins = math.clamp(math.floor(tonumber(bruto.BonusSpins) or 0), 0, 30)
	-- Preferências: qualquer valor ausente volta a ligado.
	local prefRaw: any = bruto.Preferencias
	if type(prefRaw) == "table" then
		dados.Preferencias = {
			Som = prefRaw.Som ~= false,
			Popups = prefRaw.Popups ~= false,
			Guia = prefRaw.Guia ~= false,
		}
	end
	BoostService.Normalizar(dados)
	-- Diário (B4): normaliza e faz backfill dos pets já possuídos.
	if type(bruto.PetsDescobertos) == "table" then
		for nome, valor in pairs(bruto.PetsDescobertos) do
			if type(nome) == "string" and valor == true then
				local def = Economy.Pet(nome)
				if def then
					dados.PetsDescobertos[nome] = true
				end
			end
		end
	end
	if type(bruto.DiarioMarcosResgatados) == "table" then
		for id, valor in pairs(bruto.DiarioMarcosResgatados) do
			if type(id) == "string" and valor == true then
				dados.DiarioMarcosResgatados[id] = true
			end
		end
	end
	for _, pet in pairs(dados.Pets) do
		if type(pet.Nome) == "string" and pet.Nome ~= "" then
			dados.PetsDescobertos[pet.Nome] = true
		end
	end
	return dados
end

-- Aceita Player ou UserId em toda a API pública.
local function idDe(alvo: Player | number): number
	if type(alvo) == "number" then
		return alvo
	end
	return alvo.UserId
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

function DataManager.obter(alvo: Player | number): Dados?
	return cache[idDe(alvo)]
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

-- Salva o perfil: aceita (jogador) ou (userId, dados) para compatibilidade.
function DataManager.salvar(alvo: Player | number, dados: Dados?): boolean
	local userId = idDe(alvo)
	local perfil = dados or cache[userId]
	if not perfil then
		return false
	end
	cache[userId] = perfil
	if modoMemoria or not Store then
		return false
	end
	local copia = {
		Ouro = perfil.Ouro,
		OuroGanho = perfil.OuroGanho,
		Nivel = perfil.Nivel,
		XP = perfil.XP,
		GearTier = perfil.GearTier,
		Fragmentos = perfil.Fragmentos,
		Gemas = perfil.Gemas,
		Rebirths = perfil.Rebirths,
		Upgrades = {
			Mochila = perfil.Upgrades.Mochila,
			Velocidade = perfil.Upgrades.Velocidade,
			SlotPet = perfil.Upgrades.SlotPet,
			Inventario = perfil.Upgrades.Inventario,
		},
		Pets = {},
		PetsEquipados = {},
		Schema = perfil.Schema,
		BoostInventory = {},
		ActiveBoosts = {},
		Runas = {},
		CodigosResgatados = {},
		Missoes = {
			Capitulo = perfil.Missoes.Capitulo,
			Resgatadas = {},
			Progresso = {},
			Diarias = { Dia = perfil.Missoes.Diarias.Dia, Ids = {}, Progresso = {}, Resgatadas = {} },
		},
		UnlockedZones = {},
		GiftsColetados = {},
		LastVipChestClaim = perfil.LastVipChestClaim,
		LastFreeSpinTime = perfil.LastFreeSpinTime,
		BonusSpins = perfil.BonusSpins,
		Preferencias = {
			Som = perfil.Preferencias.Som,
			Popups = perfil.Preferencias.Popups,
			Guia = perfil.Preferencias.Guia,
		},
		PetsDescobertos = {},
		DiarioMarcosResgatados = {},
	}
	-- Cópia profunda: swap/rollback nunca compartilha as instâncias.
	for id, pet in pairs(perfil.Pets) do
		copia.Pets[id] = { Nome = pet.Nome, Estagio = pet.Estagio }
	end
	for i, id in ipairs(perfil.PetsEquipados) do
		copia.PetsEquipados[i] = id
	end
	for id, quantidade in pairs(perfil.BoostInventory) do
		copia.BoostInventory[id] = quantidade
	end
	for tipo, boost in pairs(perfil.ActiveBoosts) do
		copia.ActiveBoosts[tipo] = { Multiplier = boost.Multiplier, ExpiresAt = boost.ExpiresAt }
	end
	for chave, valor in pairs(perfil.Runas) do
		copia.Runas[chave] = valor
	end
	for chave, valor in pairs(perfil.CodigosResgatados) do
		copia.CodigosResgatados[chave] = valor
	end
	for id, valor in pairs(perfil.Missoes.Resgatadas) do
		copia.Missoes.Resgatadas[id] = valor
	end
	for id, valor in pairs(perfil.Missoes.Progresso) do
		copia.Missoes.Progresso[id] = valor
	end
	for i, id in ipairs(perfil.Missoes.Diarias.Ids) do
		copia.Missoes.Diarias.Ids[i] = id
	end
	for id, valor in pairs(perfil.Missoes.Diarias.Progresso) do
		copia.Missoes.Diarias.Progresso[id] = valor
	end
	for id, valor in pairs(perfil.Missoes.Diarias.Resgatadas) do
		copia.Missoes.Diarias.Resgatadas[id] = valor
	end
	for i = 1, 3 do
		copia.UnlockedZones[i] = perfil.UnlockedZones[i] == true
	end
	for i, valor in pairs(perfil.GiftsColetados) do
		copia.GiftsColetados[i] = valor
	end
	for nome, valor in pairs(perfil.PetsDescobertos) do
		copia.PetsDescobertos[nome] = valor
	end
	for id, valor in pairs(perfil.DiarioMarcosResgatados) do
		copia.DiarioMarcosResgatados[id] = valor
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

-- Atalho para o GameServer: persiste o perfil já carregado do jogador.
function DataManager.sincronizar(jogador: Player): boolean
	return DataManager.salvar(jogador)
end

-- Marca a zona como liberada e grava na hora; repetir não duplica nada.
function DataManager.marcarZona(jogador: Player, zona: number): boolean
	local dados = cache[jogador.UserId]
	if not dados then
		return false
	end
	local alvo = math.clamp(math.floor(Economy.SanitizeNumber(zona, 3)), 1, 3)
	dados.UnlockedZones[alvo] = true
	DataManager.salvar(jogador, dados)
	return true
end

function DataManager.zonaLiberada(alvo: Player | number, zona: number): boolean
	local dados = cache[idDe(alvo)]
	if not dados then
		return false
	end
	local indice = math.clamp(math.floor(Economy.SanitizeNumber(zona, 3)), 1, 3)
	return dados.UnlockedZones[indice] == true
end

-- Ouro histórico: soma uma única vez e nunca cai ao gastar.
function DataManager.creditarOuroGanho(jogador: Player, valor: number): number
	local dados = cache[jogador.UserId]
	if not dados then
		return 0
	end
	local ganho = math.floor(Economy.SanitizeNumber(valor, Config.LimiteGlobal))
	dados.OuroGanho = math.max(0, dados.OuroGanho + ganho)
	return dados.OuroGanho
end

function DataManager.estaEmMemoria(): boolean
	return modoMemoria
end

return DataManager
