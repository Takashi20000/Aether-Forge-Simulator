--!strict
-- Retenção (F7): streak diário de 7 dias, bônus de coleção, próximo upgrade e FTUE de 60 s.
local Config = require(script.Parent.GameConfig)
local Economy = require(script.Parent.Economy)

local Retencao = {}

Retencao.DuracaoFTUE = 60

-- Recompensas do ciclo semanal (dia 1..7); repetido a cada 7 dias de sequência.
Retencao.RecompensasStreak = {
	{ Ouro = 100 },
	{ Ouro = 250 },
	{ Gemas = 3 },
	{ Ouro = 500 },
	{ Gemas = 5 },
	{ Ouro = 1000 },
	{ Gemas = 12 },
} :: { { Ouro: number?, Gemas: number? } }

local NOMES_UPGRADE: { [string]: string } = {
	Velocidade = "Velocidade",
	Mochila = "Mochila",
	Inventario = "Inventário",
	SlotPet = "Slot Pet",
}

local ORDEM_UPGRADE = { "Velocidade", "Mochila", "Inventario", "SlotPet" }

local function inteiro(valor: any, minimo: number, maximo: number): number
	local n = tonumber(valor) or 0
	if n ~= n or n == math.huge or n == -math.huge then
		return minimo
	end
	return math.clamp(math.floor(n), minimo, maximo)
end

-- Dia serial (UTC) usado como chave do streak; nunca usa horário local.
function Retencao.DiaAtual(agora: number?): number
	local t = tonumber(agora) or os.time()
	return math.floor(t / 86400)
end

-- Transição do streak: retorna (novoDia, mudou, prêmio). Mesmo dia ou relógio
-- voltando não paga; buraco de mais de um dia reinicia no dia 1.
function Retencao.ProximoEstado(
	streak: any,
	ultimoDia: any,
	hoje: any
): (number, boolean, { Ouro: number?, Gemas: number? }?)
	local s = inteiro(streak, 0, 7)
	local u = inteiro(ultimoDia, 0, 9007199254740991)
	local h = inteiro(hoje, 0, 9007199254740991)
	if u > 0 and h <= u then
		return s, false, nil
	end
	local novo = if u > 0 and h == u + 1 then (if s >= 7 then 1 else math.max(1, s + 1)) else 1
	local premio = Retencao.RecompensasStreak[novo]
	return novo, true, premio
end

function Retencao.DescricaoPremio(premio: { Ouro: number?, Gemas: number? }?): string
	if not premio then
		return ""
	end
	local partes: { string } = {}
	if type(premio.Ouro) == "number" and premio.Ouro > 0 then
		table.insert(partes, "+" .. tostring(premio.Ouro) .. " ouro")
	end
	if type(premio.Gemas) == "number" and premio.Gemas > 0 then
		table.insert(partes, "+" .. tostring(premio.Gemas) .. " gemas")
	end
	return table.concat(partes, " e ")
end

-- Bônus de coleção: +0,5% de fragmentos por pet único descoberto (máx. 12 = +6%).
function Retencao.BonusColecao(descobertos: any): number
	local n = inteiro(descobertos, 0, 12)
	return n * 0.005
end

-- Próximo upgrade recomendado: o mais barato ainda não maximizado.
function Retencao.ProximoUpgrade(
	perfil: any
): { Chave: string, Nome: string, Nivel: number, Custo: number, Maximo: boolean }
	local melhorChave = "Velocidade"
	local melhorCusto = math.huge
	local melhorNivel = 0
	local melhorMaximo = true
	local ups: any = if type(perfil) == "table" and type(perfil.Upgrades) == "table" then perfil.Upgrades else {}
	for _, chave in ipairs(ORDEM_UPGRADE) do
		local info = (Config.Upgrades :: any)[chave]
		if info then
			local nivel = inteiro(ups[chave], 0, info.MaxLevel)
			if nivel < info.MaxLevel then
				local custo = Economy.CustoUpgrade(chave, nivel)
				if custo < melhorCusto then
					melhorCusto = custo
					melhorChave = chave
					melhorNivel = nivel
					melhorMaximo = false
				end
			end
		end
	end
	return {
		Chave = melhorChave,
		Nome = NOMES_UPGRADE[melhorChave] or melhorChave,
		Nivel = melhorNivel,
		Custo = if melhorMaximo then 0 else melhorCusto,
		Maximo = melhorMaximo,
	}
end

-- Passo do onboarding (FTUE de 60 s) derivado do estado real do perfil.
function Retencao.PassoFTUE(perfil: any): string
	if type(perfil) ~= "table" then
		return "Extraia cristais com o Extrator"
	end
	local totalPets = 0
	if type(perfil.Pets) == "table" then
		for _ in pairs(perfil.Pets) do
			totalPets += 1
		end
	end
	local equipados = if type(perfil.PetsEquipados) == "table" then #perfil.PetsEquipados else 0
	local ouro = tonumber(perfil.Ouro) or 0
	local nivel = tonumber(perfil.Nivel) or 1
	local fragmentos = tonumber(perfil.Fragmentos) or 0
	if fragmentos > 0 then
		return "Venda os fragmentos na Forja"
	elseif totalPets == 0 and ouro >= 100 then
		return "Abra um ovo e ganhe seu primeiro pet"
	elseif totalPets > 0 and equipados == 0 then
		return "Equipe um pet na janela Pets"
	elseif ouro >= 800 then
		return "Melhore o Extrator na Bancada de Gear"
	elseif nivel >= 10 then
		return "Faça seu primeiro Rebirth no Altar"
	end
	return "Extraia cristais com o Extrator"
end

-- Veterano com progresso não vê o tutorial de 60 s; perfil novo vê.
function Retencao.PrecisaOnboarding(perfil: any): boolean
	if type(perfil) ~= "table" or perfil.FTUEConcluido == true then
		return false
	end
	local nivel = tonumber(perfil.Nivel) or 1
	local rebirths = tonumber(perfil.Rebirths) or 0
	local ouroGanho = tonumber(perfil.OuroGanho) or 0
	local temPets = type(perfil.Pets) == "table" and next(perfil.Pets) ~= nil
	return not (nivel > 1 or rebirths > 0 or ouroGanho > 100 or temPets)
end

-- Onboarding encerra sozinho após 60 s; retorna true uma única vez para persistir.
function Retencao.ConcluirFTUE(perfil: any, agora: number?): boolean
	if type(perfil) ~= "table" or perfil.FTUEConcluido == true then
		return false
	end
	local inicio = tonumber(perfil.FTUEInicio) or 0
	if inicio <= 0 then
		return false
	end
	local t = tonumber(agora) or os.time()
	return t - inicio >= Retencao.DuracaoFTUE
end

-- Segundos restantes do FTUE (0 quando concluído ou expirado).
function Retencao.RestanteFTUE(perfil: any, agora: number?): number
	if type(perfil) ~= "table" or perfil.FTUEConcluido == true then
		return 0
	end
	local inicio = tonumber(perfil.FTUEInicio) or 0
	if inicio <= 0 then
		return Retencao.DuracaoFTUE
	end
	local t = tonumber(agora) or os.time()
	return math.clamp(Retencao.DuracaoFTUE - (t - inicio), 0, Retencao.DuracaoFTUE)
end

return Retencao
