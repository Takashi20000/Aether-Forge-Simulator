--!strict
-- Regras puras de economia: usadas por servidor e cliente sem duplicar cálculo.
local Config = require(script.Parent.GameConfig)
local BigNum = require(script.Parent.math.BigNum)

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

-- Formatação compacta central: delega para o BigNum (1,5K, 2,3M).
function Economy.Formatar(valor: number): string
	-- Só descarta NaN/infinito/negativo; o teto da economia não limita o display.
	local seguro = if valor ~= valor or valor == math.huge or valor == -math.huge or valor < 0 then 0 else valor
	return BigNum.Abreviar(seguro)
end

-- Preço em Robux: mesma abreviação, sem centavos, com sufixo de moeda.
function Economy.FormatarRobux(valor: number): string
	return BigNum.Abreviar(math.floor(Economy.SanitizeNumber(valor, Config.LimiteGlobal))) .. " R$"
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

-- Instância de pet no save v2_S1: identidade estável + dados exibíveis.
export type PetInstancia = {
	Nome: string,
	Estagio: string,
}

-- Chave legada "Nome|Estagio" derivada de uma instância.
function Economy.ChaveDePet(pet: PetInstancia): string
	return pet.Nome .. "|" .. pet.Estagio
end

-- Contagem por chave: alimenta a UI antiga enquanto ela ainda existir.
function Economy.ContarPorChave(Pets: { [string]: PetInstancia }): { [string]: number }
	local contagem: { [string]: number } = {}
	for _, pet in pairs(Pets) do
		local chave = Economy.ChaveDePet(pet)
		contagem[chave] = (contagem[chave] or 0) + 1
	end
	return contagem
end

-- Descarta ids órfãos e repetidos: equipar pet inexistente nunca é válido.
function Economy.IdsValidos(Pets: { [string]: PetInstancia }, PetsEquipados: { string }): { string }
	local vistos: { [string]: boolean } = {}
	local validos: { string } = {}
	for _, id in ipairs(PetsEquipados) do
		if type(id) == "string" and Pets[id] ~= nil and not vistos[id] then
			vistos[id] = true
			table.insert(validos, id)
		end
	end
	return validos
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

-- Requisitos do próximo rebirth: nível e ouro crescem com o histórico.
function Economy.RequisitosRebirth(rebirths: number): { Nivel: number, Ouro: number }
	-- Sanitiza NaN/infinito e trava no teto antes da exponencial.
	local bruto = rebirths
	if bruto ~= bruto or bruto == math.huge or bruto == -math.huge then
		bruto = 0
	end
	local n = math.clamp(math.floor(bruto), 0, Config.Rebirth.MaxRebirths)
	return {
		Nivel = 10 + n * 5,
		Ouro = math.floor(10000 * (2.6 ^ n)),
	}
end

-- Recompensa após o rebirth: multiplicador resultante, gemas e ganho base.
function Economy.RecompensasRebirth(rebirths: number): { Mult: number, Gemas: number, Ganho: number }
	local bruto = rebirths
	if bruto ~= bruto or bruto == math.huge or bruto == -math.huge then
		bruto = 0
	end
	local n = math.clamp(math.floor(bruto), 0, Config.Rebirth.MaxRebirths)
	return {
		Mult = 1 + (n + 1) * 0.50,
		Gemas = 10 + n * 5,
		Ganho = 0.50,
	}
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

-- Sorteia o ScaleFactor de um cristal conforme a tabela da raridade.
function Economy.RolarEscala(raridade: string): number
	local escalas: any = Config.Cristais.Escalas
	local tabela: { { number } } = escalas[raridade] or escalas.Comum
	local sorteio = Random.new():NextNumber(0, 1)
	local acumulado = 0
	for _, par in ipairs(tabela) do
		acumulado += par[2]
		if sorteio <= acumulado then
			return par[1]
		end
	end
	-- Fallback: última faixa (a soma das chances é 1.0).
	return tabela[#tabela][1]
end

-- Normaliza a zona para 1..3: NaN/infinito viram 0 e sobem para 1.
local function zonaSegura(zona: number): number
	return math.clamp(math.floor(Economy.SanitizeNumber(zona, 3)), 1, 3)
end

-- Escala sempre dentro da faixa de sorteio (0.25..1.45).
local function escalaSegura(escala: number): number
	return math.clamp(Economy.SanitizeNumber(escala, 10), Config.Cristais.EncolhimentoMinimo, 1.45)
end

-- Multiplicador da raridade com fallback para Comum.
local function raridadeMult(raridade: string): number
	local mapa: any = Config.Cristais.RaridadeMult
	return mapa[raridade] or 1
end

-- HP máximo: floor(BaseHP_zona * Mult_raridade * escala).
function Economy.MaxHP(zona: number, raridade: string, escala: number): number
	local zonas: any = Config.Cristais.Zonas
	local dado = zonas[zonaSegura(zona)] or zonas[1]
	local hp = dado.BaseHP * raridadeMult(raridade) * escalaSegura(escala)
	return math.floor(Economy.SanitizeNumber(hp))
end

-- Fragmentos na quebra: floor(BaseShards_zona * Mult * escala^1.25).
function Economy.RecompensaFragmentos(zona: number, raridade: string, escala: number): number
	local zonas: any = Config.Cristais.Zonas
	local dado = zonas[zonaSegura(zona)] or zonas[1]
	local sf = escalaSegura(escala)
	local bruto = dado.BaseShards * raridadeMult(raridade) * sf ^ 1.25
	return math.floor(Economy.SanitizeNumber(bruto))
end

-- Entrada de Config.Gear para o tier pedido (clampado em 1..5).
function Economy.Extrator(tier: number): any
	local lista: any = Config.Gear
	local t = math.clamp(math.floor(Economy.SanitizeNumber(tier, 5)), 1, 5)
	return lista[t] or lista[1]
end

-- Gate de dano: extrator menor que o exigido não fere o cristal.
function Economy.PodeQuebrar(tier: number, zona: number, raridade: string): boolean
	local exigido: any = Config.Cristais.RequiredTier
	local porRaridade = exigido[zonaSegura(zona)] or {}
	local minimo = porRaridade[raridade] or 1
	local t = math.clamp(math.floor(Economy.SanitizeNumber(tier, 5)), 1, 5)
	return t >= minimo
end

return Economy
