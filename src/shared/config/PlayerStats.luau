--!strict
-- Estatisticas do jogador derivadas dos upgrades: calculo puro e aplicacao no Humanoid.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local MonetizationConfig = require(ReplicatedStorage.Shared.MonetizationConfig)
local BoostConfig = require(ReplicatedStorage.Shared.config.BoostConfig)

local PlayerStats = {}

-- Velocidade = base + upgrades; pocao e PassoVeloz entram por ultimo e respeitam o teto.
-- Pets e Runas nao entram aqui: pets dao Ouro/XP e a Runa de Velocidade reduz o cooldown de mineracao.
function PlayerStats.WalkSpeed(dados: any, bonusVelocidade: number?, passoVeloz: boolean?): number
	local nivel: number = 0
	if dados and type(dados.Upgrades) == "table" then
		local valor = dados.Upgrades.Velocidade
		if type(valor) == "number" and valor == valor and valor ~= math.huge and valor ~= -math.huge then
			nivel = math.max(0, math.floor(valor))
		end
	end
	local bonus = if type(bonusVelocidade) == "number"
			and bonusVelocidade == bonusVelocidade
			and bonusVelocidade ~= math.huge
			and bonusVelocidade ~= -math.huge
		then math.clamp(bonusVelocidade, 0, BoostConfig.CapBonus)
		else 0
	local bruto = Config.WalkSpeedBase + nivel * Config.WalkSpeedPorNivel
	local final = bruto * (1 + bonus)
	if passoVeloz == true then
		final *= MonetizationConfig.Stack.PassoVeloz
	end
	return math.clamp(final, 0, Config.Velocidade.Absoluto)
end

-- Aplica WalkSpeed no Humanoid; sem Humanoid apenas devolve false.
function PlayerStats.Aplicar(
	_jogador: Player,
	personagem: Model,
	dados: any,
	bonusVelocidade: number?,
	passoVeloz: boolean?
): boolean
	local humanoid = personagem:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end
	humanoid.WalkSpeed = PlayerStats.WalkSpeed(dados, bonusVelocidade, passoVeloz)
	return true
end

return PlayerStats
