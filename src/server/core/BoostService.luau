--!strict
-- Regras puras dos boosts: compra, ativação por tier e bônus por eixo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BoostConfig = require(ReplicatedStorage.Shared.config.BoostConfig)

local BoostService = {}

-- Recorte do perfil que este serviço toca (Dados é estruturalmente compatível).
export type Perfil = {
	Gemas: number,
	BoostInventory: { [string]: number },
	ActiveBoosts: { [string]: { Multiplier: number, ExpiresAt: number } },
}

local MAX_FRASCOS = 99

local TIPOS: { [string]: boolean } = {}
for _, tipo in ipairs(BoostConfig.Ordem) do
	TIPOS[tipo] = true
end

-- Remove expirados e reescreve inventário/ativos só com dados válidos.
function BoostService.Normalizar(d: Perfil)
	if type(d.BoostInventory) ~= "table" then
		d.BoostInventory = {}
	end
	if type(d.ActiveBoosts) ~= "table" then
		d.ActiveBoosts = {}
	end
	local agora = os.time()
	local inventario: { [string]: number } = {}
	for id, quantidade in pairs(d.BoostInventory) do
		if type(id) == "string" and BoostConfig.Itens[id] ~= nil and type(quantidade) == "number" then
			local qtd = if quantidade == quantidade then quantidade else 0
			inventario[id] = math.clamp(math.floor(qtd), 0, MAX_FRASCOS)
		end
	end
	d.BoostInventory = inventario
	local ativos: { [string]: { Multiplier: number, ExpiresAt: number } } = {}
	for tipo, boost in pairs(d.ActiveBoosts) do
		if type(tipo) == "string" and TIPOS[tipo] == true and type(boost) == "table" then
			local mult = boost.Multiplier
			local expira = boost.ExpiresAt
			if type(mult) == "number" and type(expira) == "number" then
				local m = math.clamp(mult, 0, BoostConfig.CapBonus)
				local e = math.min(expira, agora + BoostConfig.TetoSegundos)
				-- Só sobrevive boost do futuro com multiplicador positivo.
				if m > 0 and e > agora then
					ativos[tipo] = { Multiplier = m, ExpiresAt = e }
				end
			end
		end
	end
	d.ActiveBoosts = ativos
end

-- Soma do eixo ativo, já limitada ao teto global.
function BoostService.Bonus(d: Perfil, tipo: string): number
	BoostService.Normalizar(d)
	local ativo = d.ActiveBoosts[tipo]
	if not ativo then
		return 0
	end
	return math.clamp(ativo.Multiplier, 0, BoostConfig.CapBonus)
end

function BoostService.BonusDano(d: Perfil): number
	return BoostService.Bonus(d, "Dano")
end

function BoostService.BonusOuro(d: Perfil): number
	return BoostService.Bonus(d, "Ouro")
end

function BoostService.BonusVelocidade(d: Perfil): number
	return BoostService.Bonus(d, "Velocidade")
end

function BoostService.BonusSorte(d: Perfil): number
	return BoostService.Bonus(d, "Sorte")
end

function BoostService.BonusXP(d: Perfil): number
	return BoostService.Bonus(d, "XP")
end

-- Compra com gemas: preço vem sempre da config do servidor.
function BoostService.Comprar(d: Perfil, id: string): (boolean, string)
	local item = BoostConfig.Itens[id]
	if not item then
		return false, "Poção inválida"
	end
	if d.Gemas < item.Gemas then
		return false, "Faltam gemas (preço: " .. item.Gemas .. ")"
	end
	local atual = d.BoostInventory[id] or 0
	-- Confere o teto ANTES de cobrar: frasco cheio não consome gemas.
	if atual >= MAX_FRASCOS then
		return false, "Limite de frascos atingido (" .. MAX_FRASCOS .. ")"
	end
	d.Gemas -= item.Gemas
	d.BoostInventory[id] = atual + 1
	return true, "Poção comprada"
end

-- Ativa um frasco: frasco mais fraco que o ativo é bloqueado sem consumir.
function BoostService.Ativar(d: Perfil, id: string): (boolean, string)
	local item = BoostConfig.Itens[id]
	if not item then
		return false, "Poção inválida"
	end
	BoostService.Normalizar(d)
	local atual = d.BoostInventory[id] or 0
	if atual < 1 then
		return false, "Sem frascos dessa poção"
	end
	local ativo = d.ActiveBoosts[item.Tipo]
	if ativo and item.Bonus < ativo.Multiplier then
		return false, "Já existe um boost mais forte ativo"
	end
	if atual <= 1 then
		d.BoostInventory[id] = nil
	else
		d.BoostInventory[id] = atual - 1
	end
	local agora = os.time()
	-- Estende a partir do fim atual e trava no teto de 2 h.
	local base = if ativo and ativo.ExpiresAt > agora then ativo.ExpiresAt else agora
	local expira = math.min(base + item.Duracao, agora + BoostConfig.TetoSegundos)
	local mult = math.max(if ativo then ativo.Multiplier else 0, item.Bonus)
	d.ActiveBoosts[item.Tipo] = { Multiplier = mult, ExpiresAt = expira }
	return true, "Boost ativado"
end

return BoostService
