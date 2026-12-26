--!strict
-- Harness mínimo em Lune: carrega módulos Luau com stubs de Roblox e asserções.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local osPadrao = os

local Harness = {}

local function cframeFake(): any
	local c = {}
	setmetatable(c, {
		__mul = function(_a: any, _b: any): any
			return cframeFake()
		end,
	})
	return c
end

local Color3 = {
	fromRGB = function(r: number, g: number, b: number): any
		return setmetatable({ R = r, G = g, B = b }, {})
	end,
	new = function(r: number?, g: number?, b: number?): any
		return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, {})
	end,
}

local Vector3 = {
	new = function(x: number?, y: number?, z: number?): any
		return { X = x or 0, Y = y or 0, Z = z or 0 }
	end,
}

local CFrame = {
	new = function(_x: any, _y: any, _z: any): any
		return cframeFake()
	end,
	Angles = function(_x: any, _y: any, _z: any): any
		return cframeFake()
	end,
}

local RandomFake = {
	new = function(): any
		return {
			NextNumber = function(_self: any, minimo: number?, maximo: number?): number
				local a = if minimo ~= nil then minimo else 0
				local b = if maximo ~= nil then maximo else 1
				return a + math.random() * (b - a)
			end,
			NextInteger = function(_self: any, minimo: number, maximo: number): number
				return math.random(minimo, maximo)
			end,
		}
	end,
}

-- Nó fake de Instance: suporta script.Parent, filhos por ponto e WaitForChild.
local function criarNo(nome: string, arquivo: string?): any
	local filhos: { [string]: any } = {}
	local no: any = { __nome = nome, __arquivo = arquivo, __filhos = filhos }
	setmetatable(no, {
		__index = function(_t: any, chave: any): any
			if chave == "WaitForChild" then
				return function(_self: any, k: string): any
					local f = filhos[k]
					if f == nil then
						error("WaitForChild ausente em " .. nome .. ": " .. tostring(k))
					end
					return f
				end
			elseif chave == "FindFirstChild" then
				return function(_self: any, k: string): any
					return filhos[k]
				end
			end
			local f = filhos[chave]
			if f == nil then
				error("Filho ausente em " .. nome .. ": " .. tostring(chave))
			end
			return f
		end,
		__tostring = function(): string
			return "No<" .. nome .. ">"
		end,
	})
	return no
end

local function anexar(pai: any, nome: string, filho: any): any
	rawget(pai, "__filhos")[nome] = filho
	return filho
end

local nos: { [string]: any } = {}
local noShared = criarNo("Shared")
local noConfig = anexar(noShared, "config", criarNo("config"))
local noMath = anexar(noShared, "math", criarNo("math"))
anexar(noShared, "world", criarNo("world"))

local function registrar(chave: string, pai: any, nome: string, arquivo: string): any
	local no = criarNo(nome, arquivo)
	anexar(no, "Parent", pai)
	anexar(pai, nome, no)
	nos[chave] = no
	return no
end

registrar("GameConfig", noShared, "GameConfig", "src/shared/GameConfig.luau")
registrar("Economy", noShared, "Economy", "src/shared/Economy.luau")
registrar("ProbabilidadesOvo", noShared, "ProbabilidadesOvo", "src/shared/ProbabilidadesOvo.luau")
registrar("Juice", noShared, "Juice", "src/shared/Juice.luau")
registrar("Retencao", noShared, "Retencao", "src/shared/Retencao.luau")
registrar("Validadores", noShared, "Validadores", "src/shared/Validadores.luau")
registrar("ValidacaoMineracao", noShared, "ValidacaoMineracao", "src/shared/ValidacaoMineracao.luau")
registrar("RateLimit", noShared, "RateLimit", "src/shared/RateLimit.luau")
registrar("AnalyticsCore", noShared, "AnalyticsCore", "src/shared/AnalyticsCore.luau")
registrar("MonetizationConfig", noShared, "MonetizationConfig", "src/shared/MonetizationConfig.luau")
registrar("BigNum", noMath, "BigNum", "src/shared/math/BigNum.luau")
registrar("RoletaConfig", noConfig, "RoletaConfig", "src/shared/config/RoletaConfig.luau")
registrar("BoostConfig", noConfig, "BoostConfig", "src/shared/config/BoostConfig.luau")
registrar("PlayerStats", noConfig, "PlayerStats", "src/shared/config/PlayerStats.luau")
registrar("HudLayout", noShared, "HudLayout", "src/shared/HudLayout.luau")

local noServer = criarNo("Server")
local noCore = anexar(noServer, "core", criarNo("core"))
registrar("RebirthService", noCore, "RebirthService", "src/server/core/RebirthService.luau")
registrar("BoostService", noCore, "BoostService", "src/server/core/BoostService.luau")
registrar("RoletaService", noCore, "RoletaService", "src/server/core/RoletaService.luau")
registrar("ProcessReceiptService", noCore, "ProcessReceiptService", "src/server/core/ProcessReceiptService.luau")
registrar("DataManager", noServer, "DataManager", "src/server/DataManager.luau")
registrar("AnalyticsService", noServer, "AnalyticsService", "src/server/AnalyticsService.luau")

local noReplicated = criarNo("ReplicatedStorage")
anexar(noReplicated, "Shared", noShared)

-- Fake de DataStore/HttpService para testes de persistência do DataManager.
local fakeStore: any = {}
local fakeDataStoreService = {
	GetDataStore = function(_self: any, _nome: string): any
		return fakeStore
	end,
}
local guidContador = 0
local fakeHttpService = {
	GenerateGUID = function(_self: any, _semChaves: boolean?): string
		guidContador += 1
		return "guid-harness-" .. guidContador
	end,
}
-- Fake de AnalyticsService: registra chamadas e pode simular falha (pcall).
local fakeAnalyticsFalhar = false
local fakeAnalyticsChamadas: { any } = {}
local fakeAnalyticsService = {
	LogOnboardingFunnelStepEvent = function(_self: any, jogador: any, passo: any, nome: any)
		if fakeAnalyticsFalhar then
			error("falha simulada")
		end
		table.insert(fakeAnalyticsChamadas, { Metodo = "Onboarding", Jogador = jogador, Passo = passo, Nome = nome })
	end,
	LogFunnelStepEvent = function(_self: any, jogador: any, funil: any, sessao: any, passo: any, nome: any)
		if fakeAnalyticsFalhar then
			error("falha simulada")
		end
		table.insert(
			fakeAnalyticsChamadas,
			{ Metodo = "Funil", Jogador = jogador, Funil = funil, Sessao = sessao, Passo = passo, Nome = nome }
		)
	end,
	LogEconomyEvent = function(
		_self: any,
		jogador: any,
		fluxo: any,
		moeda: any,
		quantidade: any,
		saldo: any,
		transacao: any,
		sku: any
	)
		if fakeAnalyticsFalhar then
			error("falha simulada")
		end
		table.insert(fakeAnalyticsChamadas, {
			Metodo = "Economia",
			Jogador = jogador,
			Fluxo = fluxo,
			Moeda = moeda,
			Quantidade = quantidade,
			Saldo = saldo,
			Transacao = transacao,
			Sku = sku,
		})
	end,
	LogCustomEvent = function(_self: any, jogador: any, nome: any, valor: any, campos: any)
		if fakeAnalyticsFalhar then
			error("falha simulada")
		end
		table.insert(
			fakeAnalyticsChamadas,
			{ Metodo = "Custom", Jogador = jogador, Nome = nome, Valor = valor, Campos = campos }
		)
	end,
}
local fakeRunService = {
	studio = true,
	IsStudio = function(self: any): boolean
		return self.studio == true
	end,
}
local gameMock = {
	GetService = function(_self: any, nome: string): any
		if nome == "ReplicatedStorage" then
			return noReplicated
		elseif nome == "DataStoreService" then
			return fakeDataStoreService
		elseif nome == "HttpService" then
			return fakeHttpService
		elseif nome == "AnalyticsService" then
			return fakeAnalyticsService
		elseif nome == "RunService" then
			return fakeRunService
		end
		error("Serviço não mockado: " .. tostring(nome))
	end,
}
Harness.store = fakeStore
Harness.aoUpdateAsync = nil
Harness.fakeAnalytics = {
	chamadas = fakeAnalyticsChamadas,
	definirFalha = function(valor: boolean)
		fakeAnalyticsFalhar = valor
	end,
}
Harness.fakeRunService = fakeRunService

local relogioFake = 0
Harness.relogio = function(): number
	return relogioFake
end
Harness.avancarRelogio = function(segundos: number)
	relogioFake += segundos
end

local cache: { [string]: any } = {}

local function carregarNo(no: any): any
	local arquivo = rawget(no, "__arquivo")
	if type(arquivo) ~= "string" then
		error("Nó não é módulo: " .. tostring(no))
	end
	local existente = cache[arquivo]
	if existente ~= nil then
		return existente
	end
	local fonte = fs.readFile(arquivo)
	local env: { [any]: any } = {
		script = no,
		game = gameMock,
		Color3 = Color3,
		Vector3 = Vector3,
		CFrame = CFrame,
		Enum = {
			AnalyticsEconomyFlowType = { Source = "Source", Sink = "Sink" },
		},
		Random = RandomFake,
		os = setmetatable({
			clock = function(): number
				return relogioFake
			end,
		}, { __index = osPadrao }),
		task = {
			wait = function(segundos: number?): number
				local passo = if type(segundos) == "number" then segundos else 0
				relogioFake += passo
				return passo
			end,
		},
		warn = function()
			-- Silencioso nos testes puros: warnings de DataStore local não são falhas.
		end,
		require = function(alvo: any): any
			if type(alvo) ~= "table" or rawget(alvo, "__arquivo") == nil then
				error("require inesperado no harness: " .. tostring(alvo))
			end
			return carregarNo(alvo)
		end,
	}
	local chunk = luau.load(fonte, { debugName = arquivo, environment = env })
	local resultado = chunk()
	cache[arquivo] = resultado
	return resultado
end

function Harness.carregar(chave: string): any
	local no = nos[chave]
	if no == nil then
		error("Módulo não registrado no harness: " .. chave)
	end
	return carregarNo(no)
end

Harness.total = 0
Harness.falhas = {}

function Harness.teste(nome: string, fn: () -> ())
	Harness.total += 1
	local ok, err = pcall(fn)
	if ok then
		print("  [OK] " .. nome)
	else
		local texto = tostring(err)
		table.insert(Harness.falhas, nome .. ": " .. texto)
		print("  [FALHOU] " .. nome .. ": " .. texto)
	end
end

function Harness.igual(obtido: any, esperado: any, msg: string?)
	if obtido ~= esperado then
		error((msg or "igual") .. " — esperado " .. tostring(esperado) .. ", obtido " .. tostring(obtido), 2)
	end
end

function Harness.verdadeiro(valor: any, msg: string?)
	if not valor then
		error(msg or "esperado verdadeiro", 2)
	end
end

function Harness.aproximado(obtido: number, esperado: number, tol: number?, msg: string?)
	local t = tol or 1e-6
	if math.abs(obtido - esperado) > t then
		error((msg or "aproximado") .. " — esperado " .. tostring(esperado) .. ", obtido " .. tostring(obtido), 2)
	end
end

function Harness.finalizar(): number
	if #Harness.falhas > 0 then
		print("FALHOU: " .. #Harness.falhas .. " de " .. Harness.total .. " testes")
		for _, falha in ipairs(Harness.falhas) do
			print(" - " .. falha)
		end
		return 1
	end
	print("OK: " .. Harness.total .. " testes passaram")
	return 0
end

return Harness
