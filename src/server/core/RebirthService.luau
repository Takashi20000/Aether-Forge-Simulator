--!strict
-- Rebirth: valida requisitos e reseta progresso preservando conquistas permanentes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Economy = require(ReplicatedStorage.Shared.Economy)

local RebirthService = {}

-- Reexporta os requisitos do Economy para o servidor ter fonte única.
function RebirthService.Requisitos(rebirths: number): { Nivel: number, Ouro: number }
	return Economy.RequisitosRebirth(rebirths)
end

-- Normaliza contador inteiro (NaN/infinito/negativo nunca envenenam o save).
local function inteiroSeguro(valor: any, teto: number): number
	local n = tonumber(valor)
	if type(n) ~= "number" then
		return 0
	end
	return math.clamp(math.floor(Economy.SanitizeNumber(n, teto)), 0, teto)
end

-- Confere nível e ouro; motivo curto pois o HUD formata os números.
function RebirthService.PodeExecutar(dados: any): (boolean, string?)
	if type(dados) ~= "table" then
		return false, "Nivel"
	end
	local rebirths = inteiroSeguro(dados.Rebirths, Config.Rebirth.MaxRebirths)
	if rebirths >= Config.Rebirth.MaxRebirths then
		return false, "Nivel"
	end
	local req = Economy.RequisitosRebirth(rebirths)
	if inteiroSeguro(dados.Nivel, 1000) < req.Nivel then
		return false, "Nivel"
	end
	if Economy.SanitizeNumber(tonumber(dados.Ouro) or 0, 9e15) < req.Ouro then
		return false, "Ouro"
	end
	return true, nil
end

-- Revalida e aplica o reset; devolve o resumo do novo estado.
function RebirthService.Executar(dados: any): (boolean, { Rebirths: number, Gemas: number, Mult: number }?)
	local pode = RebirthService.PodeExecutar(dados)
	if not pode then
		return false, nil
	end
	-- Clampe antes de elevar 2.6 para evitar inf em rebirths altos.
	local atual = inteiroSeguro(dados.Rebirths, Config.Rebirth.MaxRebirths)
	local novo = math.min(atual + 1, Config.Rebirth.MaxRebirths)
	local recompensa = Economy.RecompensasRebirth(atual)
	local gemasAtuais = math.floor(Economy.SanitizeNumber(tonumber(dados.Gemas) or 0, 9e15))
	dados.Ouro = 0
	dados.Fragmentos = 0
	dados.Nivel = 1
	dados.XP = 0
	dados.GearTier = 1
	dados.Rebirths = novo
	dados.Gemas = math.min(9007199254740991, gemasAtuais + recompensa.Gemas)
	-- Upgrades, pets, runas, missões, gifts, códigos e VIP permanecem intactos.
	return true, { Rebirths = novo, Gemas = dados.Gemas, Mult = recompensa.Mult }
end

return RebirthService
