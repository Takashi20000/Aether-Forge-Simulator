--!strict
-- Sorteio da Roleta da Sorte: pesos, índice e escala de ouro.
-- O servidor é a única fonte de verdade; o cliente só anima o índice recebido.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RoletaConfig = require(Shared:WaitForChild("config"):WaitForChild("RoletaConfig"))

export type Fatia = RoletaConfig.Fatia

local RoletaService = {}

-- Soma dos pesos: usada para o sorteio e para validar a tabela em testes.
function RoletaService.TotalPeso(): number
	local total = 0
	for _, fatia in ipairs(RoletaConfig.Fatias) do
		total += fatia.Peso
	end
	return total
end

-- Sorteia uma fatia respeitando o peso; devolve o índice 1..N.
function RoletaService.Sortear(): number
	local total = RoletaService.TotalPeso()
	if total <= 0 then
		return 1
	end
	local alvo = math.random() * total
	local acumulado = 0
	for indice, fatia in ipairs(RoletaConfig.Fatias) do
		acumulado += fatia.Peso
		if alvo < acumulado then
			return indice
		end
	end
	return #RoletaConfig.Fatias
end

function RoletaService.Fatia(indice: number): Fatia?
	return RoletaConfig.Fatias[indice]
end

-- Ouro cresce 2x por zona: a roleta nunca vira troco na zona seguinte.
function RoletaService.OuroDaZona(base: number, zona: number): number
	-- Sanitiza base/zona: NaN/infinito/negativo nunca geram prêmio inválido.
	local b = if type(base) == "number"
			and base == base
			and base ~= math.huge
			and base ~= -math.huge
			and base > 0
		then base
		else 0
	local z: any = zona
	if type(z) ~= "number" or z ~= z or z == math.huge or z == -math.huge or z < 1 then
		z = 1
	end
	local fator = 2 ^ (math.min(math.floor(z), 3) - 1)
	return math.floor(b * fator)
end

function RoletaService.PrecoPorGiros(giros: number): RoletaConfig.Preco?
	for _, preco in ipairs(RoletaConfig.Precos) do
		if preco.Giros == giros then
			return preco
		end
	end
	return nil
end

-- Prêmio em texto curto para aviso e card de vitória.
function RoletaService.Descrever(fatia: Fatia, ouro: number, formatar: (number) -> string): string
	if fatia.Tipo == "Ouro" then
		return "+" .. formatar(ouro) .. " Ouro"
	elseif fatia.Tipo == "Gemas" then
		return "+" .. (fatia.Gemas or 0) .. " Gemas"
	elseif fatia.Tipo == "Boost" then
		return fatia.Nome .. " (15 min)"
	end
	return fatia.Nome
end

return RoletaService
