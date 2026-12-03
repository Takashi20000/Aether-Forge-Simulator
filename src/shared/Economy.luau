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

-- Recorte usado pelas fórmulas de progressão do jogador.
export type DadosEconomia = {
	Upgrades: {
		Mochila: number?,
		Inventario: number?,
		Velocidade: number?,
		SlotPet: number?,
	},
}

-- Barreira única contra NaN, infinito e negativos.
function Economy.SanitizeNumber(value: number, maxCap: number?): number
	if value ~= value or value == math.huge or value == -math.huge or value < 0 then
		return 0
	end
	return math.clamp(value, 0, maxCap or Config.LimiteGlobal)
end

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

-- Multiplicador do pet: Ouro limitado à faixa da raridade.
function Economy.MultiplicadorPet(pet: PetInfo): number
	local faixa = Config.Raridades[pet.Raridade] or Config.Raridades.Comum
	return Economy.SanitizeNumber(math.clamp(pet.Ouro, faixa.Min, faixa.Max))
end

-- Multiplicadores finais: soma dentro da categoria, produto entre pilares.
function Economy.Multiplicadores(nivel: number, pets: { string }, rebirths: number?): (number, number)
	-- Local tipado: parâmetro opcional não estreita após reatribuição.
	local rb: number = rebirths or 0
	local baseOuro = 1 + (nivel - 1) * Config.BonusOuroPorNivel
	local baseXp = 1
	local reb = 1 + rb * Config.Rebirth.BonusPorRebirth
	local somaOuro, somaXp = 0, 0
	for _, chave in ipairs(pets) do
		local nome, estagio = Economy.SepararChave(chave)
		local pet = Economy.Pet(nome)
		if pet then
			local estagioMult = Economy.MultiplicadorEstagio(estagio)
			somaOuro += Economy.MultiplicadorPet(pet) * estagioMult - 1
			somaXp += pet.XP * estagioMult - 1
		end
	end
	local petOuro = 1 + somaOuro
	local petXp = 1 + somaXp
	return Economy.SanitizeNumber(baseOuro * reb * petOuro), Economy.SanitizeNumber(baseXp * reb * petXp)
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

-- Custo do próximo nível: no teto retorna infinito para travar a compra.
function Economy.CustoUpgrade(chave: string, nivelAtual: number): number
	local info = Config.Upgrades[chave]
	if not info or nivelAtual >= info.MaxLevel then
		return math.huge
	end
	local nivel = math.max(0, math.floor(nivelAtual))
	return Economy.SanitizeNumber(math.floor(info.Preco * info.Crescimento ^ nivel))
end

-- Custo do próximo rebirth: progressão geométrica a partir do ouro base.
function Economy.CustoRebirth(rebirths: number): number
	local n = math.max(0, math.floor(rebirths))
	return Economy.SanitizeNumber(math.floor(Config.Rebirth.OuroBase * Config.Rebirth.CrescimentoCusto ^ n))
end

-- Espaço de pets: base somada ao upgrade, respeitando o teto.
function Economy.Capacidade(d: DadosEconomia): number
	local inventario = d.Upgrades.Inventario or 0
	return math.min(Config.INVENTARIO_BASE + inventario * Config.INVENTARIO_PACOTE, Config.MAX_PET_INVENTORY)
end

-- Slots de pet equipados: base + upgrade + bônus de passe, com teto final.
function Economy.SlotsEquipados(d: DadosEconomia, passBonus: number?): number
	local slot = d.Upgrades.SlotPet or 0
	return math.min(Config.SlotsPetBase + slot + (passBonus or 0), Config.MAX_EQUIPPED_SLOTS_COM_PASS)
end

return Economy
