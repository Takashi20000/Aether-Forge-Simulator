--!strict
-- Persistência do Aether Forge: DataStore com fallback em memória.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Economy = require(ReplicatedStorage.Shared.Economy)
local PlayerStats = require(ReplicatedStorage.Shared.config.PlayerStats)
local BoostService = require(script.Parent.core.BoostService)
local ProcessReceiptService = require(script.Parent.core.ProcessReceiptService)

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
	Preferencias: {
		Som: boolean,
		Popups: boolean,
		Guia: boolean,
		Tremor: boolean,
		Particulas: boolean,
		Feedback: boolean,
		Volume: number,
	},
	-- Diário de coleção (B4): descobertos e marcos resgatados (idempotente).
	PetsDescobertos: { [string]: boolean },
	DiarioMarcosResgatados: { [string]: boolean },
	-- Retenção (F7): streak diário, FTUE de 60 s e bônus de coleção.
	StreakDias: number,
	UltimoStreakDia: number,
	FTUEInicio: number,
	FTUEConcluido: boolean,
	-- Últimos PurchaseIds processados (janela limitada; idempotência do ProcessReceipt).
	ComprasProcessadas: { string },
}

local DataManager = {}
local Store: DataStore? = nil
local cache: { [number]: Dados } = {}
local modoMemoria = false
local avisou = false
-- Falha de leitura bloqueia só aquele perfil: nunca grava default por cima do save real.
local bloqueados: { [number]: boolean } = {}
local ultimoSalvo: { [number]: number } = {}
local TENTATIVAS = 3
local INTERVALO_AUTOSAVE = 45
local TETO_INTEIRO = 9007199254740991
local gravando: { [number]: boolean } = {}

-- Serializa gravações do mesmo perfil (salvar x compra) sem corromper o DataStore.
local function travarGravacao(userId: number, timeout: number?): boolean
	local inicio = os.clock()
	local limite = timeout or 8
	while gravando[userId] do
		if os.clock() - inicio >= limite then
			return false
		end
		task.wait(0.05)
	end
	gravando[userId] = true
	return true
end

local function liberarGravacao(userId: number)
	gravando[userId] = nil
end

-- Inteiro finito dentro de [minimo, maximo]; NaN/infinito/nil caem no padrão.
local function inteiroLimitado(valor: any, minimo: number, maximo: number, padrao: number): number
	if type(valor) ~= "number" or valor ~= valor or valor == math.huge or valor == -math.huge then
		return padrao
	end
	return math.clamp(math.floor(valor), minimo, maximo)
end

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
		Preferencias = {
			Som = true,
			Popups = true,
			Guia = true,
			Tremor = true,
			Particulas = true,
			Feedback = true,
			Volume = 1,
		},
		PetsDescobertos = {},
		DiarioMarcosResgatados = {},
		StreakDias = 0,
		UltimoStreakDia = 0,
		FTUEInicio = 0,
		FTUEConcluido = false,
		ComprasProcessadas = {},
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
	local total = 0
	for id, pet in pairs(raw.Pets) do
		if total >= MAX_PETS then
			break
		end
		if type(id) == "string" and type(pet) == "table" and type(pet.Nome) == "string" then
			local estagio = if type(pet.Estagio) == "string" then pet.Estagio else "Normal"
			-- Whitelist: só pet do catálogo e estágio conhecido entram no save.
			if Economy.Pet(pet.Nome) ~= nil and Economy.EstagioValido(estagio) then
				dados.Pets[id] = { Nome = pet.Nome, Estagio = estagio }
				total += 1
			end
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
				if not Economy.EstagioValido(estagio) then
					estagio = "Normal"
				end
				local valido = Economy.Pet(nomePet) ~= nil
				local qtd = if valido then math.floor(Economy.SanitizeNumber(quantidade, MAX_PETS)) else 0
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
	dados.Missoes.Capitulo = inteiroLimitado(raw.Capitulo, 1, 3, 1)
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
				dados.Missoes.Progresso[id] = inteiroLimitado(valor, 0, TETO_INTEIRO, 0)
			end
		end
	end
	local diariasRaw: any = raw.Diarias
	if type(diariasRaw) ~= "table" then
		return
	end
	local diarias = dados.Missoes.Diarias
	if type(diariasRaw.Dia) == "number" then
		diarias.Dia = inteiroLimitado(diariasRaw.Dia, 0, TETO_INTEIRO, 0)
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
				diarias.Progresso[id] = inteiroLimitado(valor, 0, TETO_INTEIRO, 0)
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
	-- Inteiros saneados: NaN/infinito/negativo nunca entram no perfil em memória.
	if type(raw.Ouro) == "number" then
		dados.Ouro = inteiroLimitado(raw.Ouro, 0, TETO_INTEIRO, 0)
	end
	if type(raw.OuroGanho) == "number" then
		dados.OuroGanho = inteiroLimitado(raw.OuroGanho, 0, TETO_INTEIRO, 0)
	end
	if type(raw.Nivel) == "number" then
		dados.Nivel = inteiroLimitado(raw.Nivel, 1, 1000, 1)
	end
	if type(raw.XP) == "number" then
		dados.XP = inteiroLimitado(raw.XP, 0, TETO_INTEIRO, 0)
	end
	if type(raw.GearTier) == "number" then
		dados.GearTier = inteiroLimitado(raw.GearTier, 1, 5, 1)
	end
	if type(raw.Fragmentos) == "number" then
		dados.Fragmentos = inteiroLimitado(raw.Fragmentos, 0, TETO_INTEIRO, 0)
	end
	if type(raw.Gemas) == "number" then
		dados.Gemas = inteiroLimitado(raw.Gemas, 0, TETO_INTEIRO, 0)
	end
	if type(raw.Rebirths) == "number" then
		dados.Rebirths = inteiroLimitado(raw.Rebirths, 0, Config.Rebirth.MaxRebirths, 0)
	end
	-- Timestamp Unix do baú VIP: inteiro >= 0, sem NaN nem infinito.
	local vip = raw.LastVipChestClaim
	if type(vip) == "number" then
		dados.LastVipChestClaim = inteiroLimitado(vip, 0, TETO_INTEIRO, 0)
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
	dados.LastFreeSpinTime = inteiroLimitado(tonumber(bruto.LastFreeSpinTime), 0, TETO_INTEIRO, 0)
	dados.BonusSpins = inteiroLimitado(tonumber(bruto.BonusSpins), 0, 30, 0)
	-- Preferências: qualquer valor ausente volta a ligado.
	local prefRaw: any = bruto.Preferencias
	if type(prefRaw) == "table" then
		-- Volume sempre finito em 0..1; saves v264 sem as chaves novas ficam ligados.
		local volumePref: any = prefRaw.Volume
		if
			type(volumePref) ~= "number"
			or volumePref ~= volumePref
			or volumePref == math.huge
			or volumePref == -math.huge
		then
			volumePref = 1
		end
		dados.Preferencias = {
			Som = prefRaw.Som ~= false,
			Popups = prefRaw.Popups ~= false,
			Guia = prefRaw.Guia ~= false,
			Tremor = prefRaw.Tremor ~= false,
			Particulas = prefRaw.Particulas ~= false,
			Feedback = prefRaw.Feedback ~= false,
			Volume = math.clamp(volumePref, 0, 1),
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
	-- Retenção (F7): saves antigos voltam aos defaults seguros (streak zerado, FTUE não concluído).
	if type(bruto.StreakDias) == "number" then
		dados.StreakDias = inteiroLimitado(bruto.StreakDias, 0, 7, 0)
	end
	if type(bruto.UltimoStreakDia) == "number" then
		dados.UltimoStreakDia = inteiroLimitado(bruto.UltimoStreakDia, 0, TETO_INTEIRO, 0)
	end
	if type(bruto.FTUEInicio) == "number" then
		dados.FTUEInicio = inteiroLimitado(bruto.FTUEInicio, 0, TETO_INTEIRO, 0)
	end
	dados.FTUEConcluido = bruto.FTUEConcluido == true
	-- Compras processadas: cópia saneada dos últimos 64 PurchaseIds.
	dados.ComprasProcessadas = ProcessReceiptService.normalizarHistorico(bruto.ComprasProcessadas)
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
		local carregou = false
		local ultimoErro: any = nil
		for tentativa = 1, TENTATIVAS do
			local ok, resultado = pcall(function()
				return Store:GetAsync(tostring(userId))
			end)
			if ok then
				dados = normalizar(resultado)
				carregou = true
				break
			end
			ultimoErro = resultado
			if tentativa < TENTATIVAS then
				task.wait(0.25 * tentativa)
			end
		end
		if not carregou then
			-- Sem leitura confiável: bloqueia só este perfil para não sobrescrever o save real.
			bloqueados[userId] = true
			avisar("GetAsync falhou (ative API Services): " .. tostring(ultimoErro) .. ".")
		end
	end
	cache[userId] = dados
	return dados
end

function DataManager.obter(alvo: Player | number): Dados?
	return cache[idDe(alvo)]
end

-- Perfis ainda em memória que podem ser gravados (ativos e retidos para nova tentativa).
function DataManager.perfisPendentes(): { { UserId: number, Dados: Dados } }
	local lista: { { UserId: number, Dados: Dados } } = {}
	for userId, perfil in pairs(cache) do
		if not bloqueados[userId] and perfil ~= nil then
			table.insert(lista, { UserId = userId, Dados = perfil })
		end
	end
	return lista
end

-- Aplica stats derivados (velocidade + passe) no personagem já carregado.
function DataManager.AplicarStats(jogador: Player, passoVeloz: boolean?): boolean
	local dados = cache[jogador.UserId]
	if not dados then
		return false
	end
	local personagem = jogador.Character
	if not personagem then
		return false
	end
	return PlayerStats.Aplicar(jogador, personagem, dados, BoostService.BonusVelocidade(dados), passoVeloz == true)
end

-- Cópia profunda do perfil para o DataStore (nunca compartilha tabelas vivas).
local function copiaPersistencia(perfil: Dados): Dados
	local copia: Dados = {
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
			Tremor = perfil.Preferencias.Tremor,
			Particulas = perfil.Preferencias.Particulas,
			Feedback = perfil.Preferencias.Feedback,
			Volume = perfil.Preferencias.Volume,
		},
		PetsDescobertos = {},
		DiarioMarcosResgatados = {},
		StreakDias = perfil.StreakDias,
		UltimoStreakDia = perfil.UltimoStreakDia,
		FTUEInicio = perfil.FTUEInicio,
		FTUEConcluido = perfil.FTUEConcluido,
		ComprasProcessadas = {},
	}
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
	for i, id in ipairs(perfil.ComprasProcessadas) do
		copia.ComprasProcessadas[i] = id
	end
	return copia
end

-- Salva o perfil: aceita (jogador) ou (userId, dados) para compatibilidade.
function DataManager.salvar(alvo: Player | number, dados: Dados?): boolean
	local userId = idDe(alvo)
	local perfil = dados or cache[userId]
	if not perfil then
		return false
	end
	cache[userId] = perfil
	if bloqueados[userId] or modoMemoria or not Store then
		return false
	end
	if not travarGravacao(userId) then
		avisar("Gravação anterior ainda em andamento; tente novamente.")
		return false
	end
	local copia = copiaPersistencia(perfil)
	-- UpdateAsync com retry/backoff: respeita conflitos e nunca derruba o Store inteiro.
	local ultimoErro: any = nil
	local salvou = false
	for tentativa = 1, TENTATIVAS do
		local ok, err = pcall(function()
			Store:UpdateAsync(tostring(userId), function()
				return copia
			end)
		end)
		if ok then
			ultimoSalvo[userId] = os.clock()
			salvou = true
			break
		end
		ultimoErro = err
		if tentativa < TENTATIVAS then
			task.wait(0.25 * tentativa)
		end
	end
	liberarGravacao(userId)
	if salvou then
		return true
	end
	avisar("UpdateAsync falhou (ative API Services): " .. tostring(ultimoErro) .. ".")
	return false
end

-- Compra de Developer Product: grava Ouro + histórico atomicamente, detecta duplicata
-- no Store e sincroniza a memória com o que foi persistido antes de devolver "OK".
function DataManager.persistirCompra(
	alvo: Player | number,
	ouro: number,
	purchaseId: string,
	_historico: { string }
): string
	local userId = idDe(alvo)
	local perfil = cache[userId]
	if not perfil or bloqueados[userId] or modoMemoria then
		return "FALHA"
	end
	local store = Store
	if not store then
		return "FALHA"
	end
	if type(ouro) ~= "number" or ouro ~= ouro or ouro <= 0 or ouro == math.huge then
		return "FALHA"
	end
	local valorOuro = math.min(TETO_INTEIRO, math.floor(ouro))
	if valorOuro <= 0 then
		return "FALHA"
	end
	if not ProcessReceiptService.purchaseIdValido(purchaseId) then
		return "FALHA"
	end
	if not travarGravacao(userId) then
		return "FALHA"
	end
	local ultimoErro: any = nil
	local status = "FALHA"
	local ouroSalvo: number? = nil
	for tentativa = 1, TENTATIVAS do
		local duplicada = false
		local ok, err = pcall(function()
			store:UpdateAsync(tostring(userId), function(brutoAtual: any)
				local atual = normalizar(brutoAtual)
				if ProcessReceiptService.jaProcessada(atual, purchaseId) then
					duplicada = true
					return brutoAtual
				end
				local copia = copiaPersistencia(perfil)
				-- Histórico canônico vem do perfil no momento da cópia (não de snapshot pré-lock).
				copia.ComprasProcessadas = ProcessReceiptService.proximoHistorico(copia.ComprasProcessadas, purchaseId)
				copia.Ouro = math.min(TETO_INTEIRO, math.floor(copia.Ouro) + valorOuro)
				ouroSalvo = copia.Ouro
				return copia
			end)
		end)
		if ok then
			if duplicada then
				status = "DUPLICADA"
				-- Store já tinha o ID: garante o histórico em memória (sem creditar Ouro de novo).
				ProcessReceiptService.registrarNoHistorico(perfil, purchaseId)
			else
				status = "OK"
				-- Memória = estado atual + delta persistido (nunca o snapshot antigo):
				-- sem alteração concorrente equivale ao salvo; com alteração, fica à frente.
				local ouroAtual = perfil.Ouro
				if
					type(ouroAtual) == "number"
					and ouroAtual == ouroAtual
					and ouroAtual ~= math.huge
					and ouroAtual ~= -math.huge
					and ouroAtual >= 0
				then
					perfil.Ouro = math.min(TETO_INTEIRO, math.floor(ouroAtual) + valorOuro)
				elseif ouroSalvo ~= nil then
					perfil.Ouro = ouroSalvo :: number
				end
				ProcessReceiptService.registrarNoHistorico(perfil, purchaseId)
				ultimoSalvo[userId] = os.clock()
			end
			break
		end
		ultimoErro = err
		if tentativa < TENTATIVAS then
			task.wait(0.25 * tentativa)
		end
	end
	liberarGravacao(userId)
	if status == "FALHA" then
		avisar("UpdateAsync da compra falhou: " .. tostring(ultimoErro) .. ".")
	end
	return status
end

-- Autosave com throttle: não repete gravação do mesmo perfil dentro da janela.
function DataManager.salvarAutosave(alvo: Player | number): boolean
	local userId = idDe(alvo)
	local ultimo = ultimoSalvo[userId]
	if ultimo and os.clock() - ultimo < INTERVALO_AUTOSAVE then
		return false
	end
	return DataManager.salvar(userId)
end

-- Saída do jogador: persiste e libera a memória; em falha mantém para o BindToClose.
function DataManager.descarregar(alvo: Player | number)
	local userId = idDe(alvo)
	if not bloqueados[userId] then
		local salvou = DataManager.salvar(userId)
		if not salvou and not modoMemoria then
			return
		end
	end
	cache[userId] = nil
	bloqueados[userId] = nil
	ultimoSalvo[userId] = nil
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
