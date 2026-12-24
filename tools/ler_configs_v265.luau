--!strict
-- Exporta as configs reais de src/shared como JSON para o simulador offline da Fase 5.
-- Roda sob Lune com ambiente Roblox mínimo: nada é digitado à mão no simulador.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

local Color3 = {
	fromRGB = function(r: number, g: number, b: number): any
		return { R = r, G = g, B = b }
	end,
	new = function(r: number?, g: number?, b: number?): any
		return { R = r or 0, G = g or 0, B = b or 0 }
	end,
}
local Vector3 = {
	new = function(x: number?, y: number?, z: number?): any
		return { X = x or 0, Y = y or 0, Z = z or 0 }
	end,
}
local function cframeFake(): any
	return setmetatable({ tipo = "CFrame" }, {
		__mul = function(_a: any, _b: any): any
			return cframeFake()
		end,
	})
end
local CFrame = {
	new = function(_x: number?, _y: number?, _z: number?): any
		return cframeFake()
	end,
	Angles = function(_x: number?, _y: number?, _z: number?): any
		return cframeFake()
	end,
}
local Enum = { Font = { GothamBold = "GothamBold" }, KeyCode = {}, PartType = {}, Material = {} }

-- Nó fake de Instance para script.Parent e require por ponto.
local function criarNo(nome: string): any
	local filhos: { [string]: any } = {}
	local no: any = { __nome = nome, __filhos = filhos }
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
			end
			local f = filhos[chave]
			if f == nil then
				error("Filho ausente em " .. nome .. ": " .. tostring(chave))
			end
			return f
		end,
	})
	return no
end

local function anexar(pai: any, nome: string, filho: any): any
	rawget(pai, "__filhos")[nome] = filho
	return filho
end

local noShared = criarNo("Shared")
local noConfig = anexar(noShared, "config", criarNo("config"))
local noMath = anexar(noShared, "math", criarNo("math"))
local noReplicated = criarNo("ReplicatedStorage")
anexar(noReplicated, "Shared", noShared)

local arqs: { [string]: string } = {
	GameConfig = "src/shared/GameConfig.luau",
	MonetizationConfig = "src/shared/MonetizationConfig.luau",
	RoletaConfig = "src/shared/config/RoletaConfig.luau",
	BoostConfig = "src/shared/config/BoostConfig.luau",
	QuestConfig = "src/shared/config/QuestConfig.luau",
	DiarioConfig = "src/shared/config/DiarioConfig.luau",
	SfxConfig = "src/shared/config/SfxConfig.luau",
	PlayerStats = "src/shared/config/PlayerStats.luau",
}
local nos: { [string]: any } = {}
local arquivoDoNo: { [any]: string } = {}
local function registrar(chave: string, pai: any, nome: string)
	local no = criarNo(chave)
	anexar(no, "Parent", pai)
	anexar(pai, nome, no)
	nos[chave] = no
	arquivoDoNo[no] = arqs[chave]
end
registrar("GameConfig", noShared, "GameConfig")
registrar("MonetizationConfig", noShared, "MonetizationConfig")
registrar("RoletaConfig", noConfig, "RoletaConfig")
registrar("BoostConfig", noConfig, "BoostConfig")
registrar("QuestConfig", noConfig, "QuestConfig")
registrar("DiarioConfig", noConfig, "DiarioConfig")
registrar("SfxConfig", noConfig, "SfxConfig")
registrar("PlayerStats", noConfig, "PlayerStats")

local gameMock = {
	GetService = function(_self: any, nome: string): any
		if nome == "ReplicatedStorage" then
			return noReplicated
		end
		error("Serviço não mockado no leitor de configs: " .. tostring(nome))
	end,
}

local cache: { [string]: any } = {}
local function carregarNo(no: any): any
	local arquivo = arquivoDoNo[no]
	if not arquivo then
		error("Nó não registrado: " .. tostring(no))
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
		Enum = Enum,
		math = math,
		string = string,
		table = table,
		os = os,
		task = { wait = function() end },
		require = function(alvo: any): any
			if type(alvo) ~= "table" or arquivoDoNo[alvo] == nil then
				error("require inesperado no leitor de configs: " .. tostring(alvo))
			end
			return carregarNo(alvo)
		end,
	}
	local chunk = luau.load(fonte, { debugName = arquivo, environment = env })
	local resultado = chunk()
	cache[arquivo] = resultado
	return resultado
end

-- Converte para JSON puro: mantém números/strings/booleanos e tabelas; descarta funções.
local function limpar(valor: any, profundidade: number): any
	local t = type(valor)
	if t == "number" or t == "string" or t == "boolean" then
		return valor
	end
	if t ~= "table" or profundidade > 8 then
		return nil
	end
	local copia: any = {}
	for chave, filho in pairs(valor) do
		local tc = type(chave)
		if tc == "string" or tc == "number" then
			local limpo = limpar(filho, profundidade + 1)
			if limpo ~= nil then
				copia[chave] = limpo
			end
		end
	end
	return copia
end

local saida: any = {}
for _, chave in ipairs({
	"GameConfig",
	"MonetizationConfig",
	"RoletaConfig",
	"BoostConfig",
	"QuestConfig",
	"DiarioConfig",
	"SfxConfig",
	"PlayerStats",
}) do
	local modulo = carregarNo(nos[chave])
	local limpo = limpar(modulo, 0)
	-- PorChave é redundante e contém referências duplicadas; remove para enxugar o JSON.
	if type(limpo) == "table" and chave == "MonetizationConfig" then
		limpo.PorChave = nil
	end
	saida[chave] = limpo
end

print(serde.encode("json", saida))
