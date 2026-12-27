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

-- Barreira única contra NaN, infinito, negativos e valores não numéricos.
function Economy.SanitizeNumber(value: number, maxCap: number?): number
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge or value < 0 then
		return 0
	end
	local teto: number = Config.LimiteGlobal
	local bruto: any = maxCap
	if type(bruto) == "number" and bruto == bruto and bruto ~= math.huge and bruto ~= -math.huge and bruto >= 0 then
		teto = bruto
	end
	return math.clamp(value, 0, teto)
end

-- Formatação compacta central: delega para o BigNum (1,5K, 2,3M).
function Economy.Formatar(valor: number): string
	-- Só descarta NaN/infinito/negativo; o teto da economia não limita o display.
	local seguro = if valor ~= valor or valor == math.huge or valor == -math.huge or valor < 0 then 0 else valor
	return BigNum.Abreviar(seguro)
end

-- Preço em Robux: rótulo explícito "Robux" (nunca R$ ambíguo, ERR-015).
function Economy.FormatarRobux(valor: number): string
	return BigNum.Abreviar(math.floor(Economy.SanitizeNumber(valor, Config.LimiteGlobal))) .. " Robux"
end

function Economy.XpNecessario(nivel: number): number
	local n = math.clamp(math.floor(Economy.SanitizeNumber(nivel, 1000)), 1, 1000)
	return math.floor(Config.XpBase * n ^ Config.ExpoenteXp)
end

function Economy.Patente(nivel: number): string
	local n = math.floor(Economy.SanitizeNumber(nivel, 1000000))
	local atual = Config.Patentes[1].Nome
	for _, p in ipairs(Config.Patentes) do
		if n >= p.Nivel then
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

-- Reconciliacao idempotente: chamar duas vezes devolve os mesmos ids, sem orfaos nem repetidos.
function Economy.ReconciliarPetsEquipados(Pets: { [string]: PetInstancia }, PetsEquipados: { string }?): { string }
	if type(Pets) ~= "table" then
		return {}
	end
	local lista: { string } = if type(PetsEquipados) == "table" then PetsEquipados else {}
	return Economy.IdsValidos(Pets, lista)
end

function Economy.MultiplicadorEstagio(estagio: string): number
	if type(estagio) ~= "string" then
		return 1
	end
	return Config.Fusao.Multiplicadores[estagio] or 1
end

-- Próximo estágio da fusão, ou nil quando já é Etéreo.
function Economy.ProximoEstagio(estagio: string): string?
	if type(estagio) ~= "string" then
		return nil
	end
	-- Local tipado evita indexar a config sem tipo.
	local estagios: { string } = Config.Fusao.Estagios
	for i, nome in ipairs(estagios) do
		if nome == estagio then
			return estagios[i + 1]
		end
	end
	return nil
end

-- Estágio conhecido de fusão: usado também na whitelist do save.
function Economy.EstagioValido(estagio: any): boolean
	if type(estagio) ~= "string" then
		return false
	end
	for _, nome in ipairs(Config.Fusao.Estagios) do
		if nome == estagio then
			return true
		end
	end
	return false
end

-- Multiplicador do pet: Ouro limitado à faixa da raridade.
function Economy.MultiplicadorPet(pet: PetInfo): number
	local faixa = Config.Raridades[pet.Raridade] or Config.Raridades.Comum
	return Economy.SanitizeNumber(math.clamp(pet.Ouro, faixa.Min, faixa.Max))
end

-- Multiplicadores finais: soma dentro da categoria, produto entre pilares.
function Economy.Multiplicadores(nivel: number, pets: { string }, rebirths: number?): (number, number)
	-- Sanitiza entradas antes da exponencial: NaN/infinito nunca viram multiplicador.
	local nv = math.clamp(math.floor(Economy.SanitizeNumber(nivel, 1000)), 1, 1000)
	local rb = math.clamp(
		math.floor(Economy.SanitizeNumber(rebirths or 0, Config.Rebirth.MaxRebirths)),
		0,
		Config.Rebirth.MaxRebirths
	)
	local baseOuro = 1 + (nv - 1) * Config.BonusOuroPorNivel
	local baseXp = 1
	local reb = 1 + rb * Config.Rebirth.BonusPorRebirth
	local somaOuro, somaXp = 0, 0
	local lista: { string } = if type(pets) == "table" then pets else {}
	for _, chave in ipairs(lista) do
		if type(chave) == "string" then
			local nome, estagio = Economy.SepararChave(chave)
			local pet = Economy.Pet(nome)
			if pet then
				local estagioMult = Economy.MultiplicadorEstagio(estagio)
				somaOuro += Economy.MultiplicadorPet(pet) * estagioMult - 1
				somaXp += pet.XP * estagioMult - 1
			end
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
	local ultimoValido: PetOvo? = nil
	for i, pet in ipairs(ovo.Pets) do
		local peso = pet.Chance
		if type(peso) ~= "number" or peso ~= peso or peso == math.huge or peso <= 0 then
			peso = 0
		end
		if sorteAtiva and pet.Raridade ~= "Comum" then
			peso *= 2
		end
		pesos[i] = peso
		total += peso
		if peso > 0 then
			ultimoValido = pet
		end
	end
	-- Tabela sem peso positivo: nunca chama NextNumber(0, 0); devolve o último pet válido.
	if total <= 0 or not ultimoValido then
		return ovo.Pets[1]
	end
	local sorteio = Random.new():NextNumber(0, total)
	local acumulado = 0
	for i, peso in ipairs(pesos) do
		if peso > 0 then
			acumulado += peso
			if sorteio <= acumulado then
				return ovo.Pets[i]
			end
		end
	end
	return ultimoValido
end

-- Custo do próximo nível: no teto retorna infinito para travar a compra.
function Economy.CustoUpgrade(chave: string, nivelAtual: number): number
	local info = Config.Upgrades[chave]
	if not info then
		return math.huge
	end
	-- Infinito ou nível no teto travam a compra; NaN/negativo caem no nível 0.
	if type(nivelAtual) ~= "number" or nivelAtual ~= nivelAtual or nivelAtual <= 0 then
		nivelAtual = 0
	elseif nivelAtual == math.huge or nivelAtual >= info.MaxLevel then
		return math.huge
	end
	local nivel = math.min(math.floor(nivelAtual), info.MaxLevel)
	if nivel >= info.MaxLevel then
		return math.huge
	end
	return Economy.SanitizeNumber(math.floor(info.Preco * info.Crescimento ^ nivel))
end

-- Custo do próximo rebirth: progressão geométrica em dois trechos (Híbrido v265).
function Economy.CustoRebirth(rebirths: number): number
	local n = math.clamp(
		math.floor(Economy.SanitizeNumber(rebirths, Config.Rebirth.MaxRebirths)),
		0,
		Config.Rebirth.MaxRebirths
	)
	local marco = math.clamp(
		math.floor(Economy.SanitizeNumber(Config.Rebirth.MarcoCrescimento, n)),
		0,
		Config.Rebirth.MaxRebirths
	)
	local c1 = Config.Rebirth.CrescimentoCusto
	local c2 = Config.Rebirth.CrescimentoCustoFinal
	local bruto = if n <= marco
		then Config.Rebirth.OuroBase * c1 ^ n
		else Config.Rebirth.OuroBase * c1 ^ marco * c2 ^ (n - marco)
	-- Teto de Ouro do perfil: acima disso o requisito ficaria inalcançável.
	return Economy.SanitizeNumber(math.floor(bruto), 9e15)
end

-- Requisitos do próximo rebirth: nível e ouro crescem com o histórico.
function Economy.RequisitosRebirth(rebirths: number): { Nivel: number, Ouro: number }
	-- Sanitiza NaN/infinito/nil e trava no teto antes da exponencial.
	local n = math.clamp(
		math.floor(Economy.SanitizeNumber(rebirths, Config.Rebirth.MaxRebirths)),
		0,
		Config.Rebirth.MaxRebirths
	)
	return {
		Nivel = Config.Rebirth.Nivel + n * Config.Rebirth.NivelPorRebirth,
		-- Mesmo custo cobrado/exibido: fonte única com CustoRebirth.
		Ouro = Economy.CustoRebirth(n),
	}
end

-- Recompensa após o rebirth: multiplicador resultante, gemas e ganho base.
function Economy.RecompensasRebirth(rebirths: number): { Mult: number, Gemas: number, Ganho: number }
	local n = math.clamp(
		math.floor(Economy.SanitizeNumber(rebirths, Config.Rebirth.MaxRebirths)),
		0,
		Config.Rebirth.MaxRebirths
	)
	return {
		Mult = 1 + (n + 1) * Config.Rebirth.BonusPorRebirth,
		Gemas = Config.Rebirth.Gemas + n * Config.Rebirth.GemasPorRebirth,
		Ganho = Config.Rebirth.BonusPorRebirth,
	}
end

-- Espaço de pets: base somada ao upgrade, respeitando o teto.
function Economy.Capacidade(d: DadosEconomia): number
	local inventario = math.floor(Economy.SanitizeNumber(d.Upgrades.Inventario or 0, 1000))
	return math.min(Config.INVENTARIO_BASE + inventario * Config.INVENTARIO_PACOTE, Config.MAX_PET_INVENTORY)
end

-- Slots de pet equipados: base + upgrade + bônus de passe, com teto final.
function Economy.SlotsEquipados(d: DadosEconomia, passBonus: number?): number
	local slot = math.floor(Economy.SanitizeNumber(d.Upgrades.SlotPet or 0, 1000))
	local bonus = math.floor(Economy.SanitizeNumber(passBonus or 0, 100))
	return math.min(Config.SlotsPetBase + slot + bonus, Config.MAX_EQUIPPED_SLOTS_COM_PASS)
end

-- Sorteia o ScaleFactor de um cristal conforme a tabela da raridade.
function Economy.RolarEscala(raridade: string): number
	local escalas: any = Config.Cristais.Escalas
	local tabela: { { number } } = (if type(raridade) == "string" then escalas[raridade] else nil) or escalas.Comum
	if type(tabela) ~= "table" or #tabela == 0 then
		return 1
	end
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

-- Gate único de quebra: Cristal de Éter segue o RequiredTier declarado no config.
function Economy.PodeQuebrarAlvo(
	tier: number,
	zona: number,
	raridade: string,
	ehEter: boolean,
	requiredTier: number?
): boolean
	local t = math.clamp(math.floor(Economy.SanitizeNumber(tier, 5)), 1, 5)
	if ehEter then
		local req: number = Config.Eter.RequiredTier
		if type(requiredTier) == "number" and requiredTier == requiredTier and requiredTier >= 1 then
			req = requiredTier
		end
		return t >= math.clamp(math.floor(req), 1, 5)
	end
	return Economy.PodeQuebrar(t, zona, raridade)
end

-- Poder do meteoro limitado a 1..3: dano e recompensa usam o mesmo valor.
function Economy.PoderMeteoro(tier: number): number
	return math.clamp(math.floor(Economy.SanitizeNumber(tier, 99)), 1, 3)
end

export type RecompensaMeteoro = {
	Poder: number,
	Fragmentos: number,
	Ouro: number,
	Gemas: number,
	XP: number,
}

-- Recompensa do meteoro proporcional ao tier (1..3) e à zona, sem inflar pelo Poder cru.
function Economy.RecompensaMeteoro(tier: number, multZona: number): RecompensaMeteoro
	local poder = Economy.PoderMeteoro(tier)
	local zonaMult = Economy.SanitizeNumber(multZona, 100)
	if zonaMult <= 0 then
		zonaMult = 1
	end
	local fragmentos = math.floor(Economy.SanitizeNumber(Config.Meteoro.BonusFragmentos * poder * 5 * zonaMult, 9e15))
	local ouro = math.floor(Economy.SanitizeNumber(Config.Meteoro.Ouro * poder * zonaMult, 9e15))
	local gemas = math.floor(Economy.SanitizeNumber(Config.Meteoro.Gemas * zonaMult, 9e15))
	return {
		Poder = poder,
		Fragmentos = fragmentos,
		Ouro = ouro,
		Gemas = gemas,
		XP = math.floor(Economy.SanitizeNumber(fragmentos * Config.XpPorFragmento, 9e15)),
	}
end

-- Marcos de combo (Combo -> bônus base): configurados em Config.Combo.Marcos.
local MARCOS_COMBO: { [number]: number } = {}
for _, marco in ipairs(Config.Combo.Marcos) do
	MARCOS_COMBO[marco.Combo] = marco.Bonus
end

-- Avança o combo: soma 1 dentro da janela até o máximo, senão recomeça em 1.
function Economy.AvancarCombo(anterior: number, dentroJanela: boolean, maximo: number?): number
	local teto = math.floor(Economy.SanitizeNumber(maximo or Config.Combo.Maximo, 99))
	if teto < 1 then
		teto = Config.Combo.Maximo
	end
	if not dentroJanela then
		return 1
	end
	local atual = math.floor(Economy.SanitizeNumber(anterior, 99))
	return math.min(atual + 1, teto)
end

-- Bônus do marco de combo: pago só quando o combo avança para um valor da tabela.
function Economy.BonusMarcoCombo(comboAnterior: number, comboNovo: number, zona: number): number
	local antes = math.floor(Economy.SanitizeNumber(comboAnterior, 99))
	local novo = math.floor(Economy.SanitizeNumber(comboNovo, 99))
	if novo <= antes then
		return 0
	end
	local bonus = MARCOS_COMBO[novo]
	if not bonus then
		return 0
	end
	local escala = math.max(1, math.floor(Economy.SanitizeNumber(zona, 10)))
	return math.floor(bonus * escala)
end

-- Ouro da venda: aplica passe, forja, admin e boost com piso seguro e teto do save.
function Economy.OuroVenda(
	fragmentos: number,
	multOuro: number,
	multZona: number,
	multPasse: number,
	multExtra: number?
): number
	local frag = Economy.SanitizeNumber(fragmentos, 9e15)
	local ouro = Economy.SanitizeNumber(multOuro, 1e6)
	if ouro <= 0 then
		ouro = 1
	end
	local zona = Economy.SanitizeNumber(multZona, 100)
	if zona <= 0 then
		zona = 1
	end
	local passe = Economy.SanitizeNumber(multPasse, 100)
	if passe <= 0 then
		passe = 1
	end
	local extra = Economy.SanitizeNumber(multExtra or 1, 100)
	if extra <= 0 then
		extra = 1
	end
	return math.floor(Economy.SanitizeNumber(frag * ouro * zona * passe * extra, 9e15))
end

return Economy
