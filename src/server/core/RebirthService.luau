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

-- Confere nível e ouro; motivo curto pois o HUD formata os números.
function RebirthService.PodeExecutar(dados: any): (boolean, string?)
	if type(dados) ~= "table" then
		return false, "Nivel"
	end
	local rebirths = math.max(0, math.floor(tonumber(dados.Rebirths) or 0))
	if rebirths >= Config.Rebirth.MaxRebirths then
		return false, "Nivel"
	end
	local req = Economy.RequisitosRebirth(rebirths)
	if (tonumber(dados.Nivel) or 0) < req.Nivel then
		return false, "Nivel"
	end
	if (tonumber(dados.Ouro) or 0) < req.Ouro then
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
	local atual = math.max(0, math.floor(tonumber(dados.Rebirths) or 0))
	local novo = math.min(atual + 1, Config.Rebirth.MaxRebirths)
	local recompensa = Economy.RecompensasRebirth(atual)
	dados.Ouro = 0
	dados.Fragmentos = 0
	dados.Nivel = 1
	dados.XP = 0
	dados.GearTier = 1
	dados.ZonaDesbloqueada = 1
	dados.Rebirths = novo
	dados.Gemas = math.floor((tonumber(dados.Gemas) or 0) + recompensa.Gemas)
	-- Upgrades, pets, runas, missões, gifts, códigos e VIP permanecem intactos.
	return true, { Rebirths = novo, Gemas = dados.Gemas, Mult = recompensa.Mult }
end

return RebirthService
