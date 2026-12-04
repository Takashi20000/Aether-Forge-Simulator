--!strict
-- Estatisticas do jogador derivadas dos upgrades: calculo puro e aplicacao no Humanoid.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)

local PlayerStats = {}

-- Velocidade = base + upgrades * ganho por nivel; boost entra por último e respeita o teto.
function PlayerStats.WalkSpeed(dados: any, bonusVelocidade: number?): number
	local nivel: number = 0
	if dados and type(dados.Upgrades) == "table" then
		local valor = dados.Upgrades.Velocidade
		if type(valor) == "number" then
			nivel = math.max(0, math.floor(valor))
		end
	end
	local bruto = Config.WalkSpeedBase + nivel * Config.WalkSpeedPorNivel
	return math.clamp(bruto * (1 + (bonusVelocidade or 0)), 0, Config.Velocidade.Absoluto)
end

-- Aplica WalkSpeed no Humanoid; sem Humanoid apenas devolve false.
function PlayerStats.Aplicar(_jogador: Player, personagem: Model, dados: any, bonusVelocidade: number?): boolean
	local humanoid = personagem:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end
	humanoid.WalkSpeed = PlayerStats.WalkSpeed(dados, bonusVelocidade)
	return true
end

return PlayerStats
