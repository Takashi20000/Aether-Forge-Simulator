--!strict
-- Regras puras de economia: usadas por servidor e cliente sem duplicar cálculo.
local Config = require(script.Parent.GameConfig)

local Economy = {}

-- Curva progressiva de XP para o próximo nível.
function Economy.XpNecessario(nivel: number): number
	return math.floor(Config.XpBase * nivel ^ Config.ExpoenteXp)
end

-- Patente correspondente ao nível.
function Economy.Patente(nivel: number): string
	local atual = Config.Patentes[1].Nome
	for _, p in ipairs(Config.Patentes) do
		if nivel >= p.Nivel then
			atual = p.Nome
		end
	end
	return atual
end

-- Encontra a definição de um pet pelo nome em qualquer ovo.
local function defPet(nome: string)
	for _, ovo in pairs(Config.Ovos) do
		for _, pet in ipairs(ovo.Pets) do
			if pet.Nome == nome then
				return pet
			end
		end
	end
	return nil
end

-- Multiplicadores de Ouro e XP a partir do nível e dos pets equipados.
function Economy.Multiplicadores(nivel: number, pets: { string }): (number, number)
	local ouro = 1 + (nivel - 1) * Config.BonusOuroPorNivel
	local xp = 1
	for _, nome in ipairs(pets) do
		local pet = defPet(nome)
		if pet then
			ouro *= pet.Ouro
			xp *= pet.XP
		end
	end
	return ouro, xp
end

-- Sorteia um pet do ovo pela chance declarada no catálogo.
function Economy.RolarPet(chaveOvo: string)
	local ovo = Config.Ovos[chaveOvo]
	if not ovo then
		return nil
	end
	local total = 0
	for _, pet in ipairs(ovo.Pets) do
		total += pet.Chance
	end
	local sorteio = Random.new():NextNumber(0, total)
	local acumulado = 0
	for _, pet in ipairs(ovo.Pets) do
		acumulado += pet.Chance
		if sorteio <= acumulado then
			return pet
		end
	end
	return ovo.Pets[#ovo.Pets]
end

-- Preço escalonado de um upgrade conforme o nível atual dele.
function Economy.CustoUpgrade(chave: string, nivelAtual: number): number
	local info = Config.Upgrades[chave]
	if not info then
		return math.huge
	end
	return math.floor(info.Preco * (nivelAtual + 1) ^ 1.35)
end

return Economy
