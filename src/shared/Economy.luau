--!strict
-- Regras puras de economia: usadas por servidor e cliente sem duplicar cálculo.
local Config = require(script.Parent.GameConfig)

local Economy = {}

-- Tipos públicos: pet base e pet de ovo (com chance de sorteio).
export type PetInfo = {
	Nome: string,
	Raridade: string,
	Ouro: number,
	XP: number,
}

export type PetOvo = PetInfo & { Chance: number }

function Economy.XpNecessario(nivel: number): number
	return math.floor(Config.XpBase * nivel ^ Config.ExpoenteXp)
end

function Economy.Patente(nivel: number): string
	local atual = Config.Patentes[1].Nome
	for _, p in ipairs(Config.Patentes) do
		if nivel >= p.Nivel then
			atual = p.Nome
		end
	end
	return atual
end

-- Encontra um pet pelo nome em qualquer ovo ou na lista exclusiva.
function Economy.Pet(nome: string): PetInfo?
	for _, ovo in pairs(Config.Ovos) do
		for _, pet in ipairs(ovo.Pets) do
			if pet.Nome == nome then
				return pet
			end
		end
	end
	if Config.PetExclusivo.Nome == nome then
		return Config.PetExclusivo
	end
	return nil
end

-- Chave do inventário: "Nome|Estagio" para suportar fusão.
function Economy.ChavePet(nome: string, estagio: string?): string
	return nome .. "|" .. (estagio or "Normal")
end

function Economy.SepararChave(chave: string): (string, string)
	local nome, estagio = string.match(chave, "^(.+)|(.+)$")
	if not nome then
		return chave, "Normal"
	end
	return nome, estagio or "Normal"
end

function Economy.MultiplicadorEstagio(estagio: string): number
	return Config.Fusao.Multiplicadores[estagio] or 1
end

-- Próximo estágio da fusão, ou nil quando já é Etéreo.
function Economy.ProximoEstagio(estagio: string): string?
	-- Local tipado evita indexar a config sem tipo.
	local estagios: { string } = Config.Fusao.Estagios
	for i, nome in ipairs(estagios) do
		if nome == estagio then
			return estagios[i + 1]
		end
	end
	return nil
end

-- Multiplicadores finais: nível, rebirths e pets equipados com estágio.
function Economy.Multiplicadores(nivel: number, pets: { string }, rebirths: number?): (number, number)
	-- Local tipado: parâmetro opcional não estreita após reatribuição.
	local rb: number = rebirths or 0
	local ouro = 1 + (nivel - 1) * Config.BonusOuroPorNivel + rb * Config.Rebirth.BonusPorRebirth
	local xp = 1 + rb * Config.Rebirth.BonusPorRebirth
	for _, chave in ipairs(pets) do
		local nome, estagio = Economy.SepararChave(chave)
		local pet = Economy.Pet(nome)
		if pet then
			local m = Economy.MultiplicadorEstagio(estagio)
			ouro *= pet.Ouro * m
			xp *= pet.XP * m
		end
	end
	return ouro, xp
end

-- Roleta de pets; a Runa da Sorte dobra pesos de raridade alta.
function Economy.RolarPet(chaveOvo: string, sorteAtiva: boolean?): PetOvo?
	local ovo = Config.Ovos[chaveOvo]
	if not ovo then
		return nil
	end
	local pesos = {}
	local total = 0
	for i, pet in ipairs(ovo.Pets) do
		local peso = pet.Chance
		if sorteAtiva and pet.Raridade ~= "Comum" then
			peso *= 2
		end
		pesos[i] = peso
		total += peso
	end
	local sorteio = Random.new():NextNumber(0, total)
	local acumulado = 0
	for i, peso in ipairs(pesos) do
		acumulado += peso
		if sorteio <= acumulado then
			return ovo.Pets[i]
		end
	end
	return ovo.Pets[#ovo.Pets]
end

function Economy.CustoUpgrade(chave: string, nivelAtual: number): number
	local info = Config.Upgrades[chave]
	if not info then
		return math.huge
	end
	return math.floor(info.Preco * (nivelAtual + 1) ^ 1.35)
end

return Economy
