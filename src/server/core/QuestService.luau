--!strict
-- Missões autoritativas: capítulos lineares, diárias e resgate com gemas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataManager = require(script.Parent.Parent.DataManager)
local QuestConfig = require(ReplicatedStorage.Shared.config.QuestConfig)

local QuestService = {}

export type MissaoEstado = {
	Id: string,
	Texto: string,
	Tipo: string,
	Alvo: string?,
	Quantidade: number,
	Progresso: number,
	Resgatada: boolean,
	Gemas: number,
}

export type CapituloEstado = {
	Id: string,
	Titulo: string,
	Liberado: boolean,
	Completo: boolean,
	Missoes: { MissaoEstado },
}

export type DiariaEstado = {
	Id: string,
	Texto: string,
	Tipo: string,
	Alvo: string?,
	Quantidade: number,
	Progresso: number,
	Resgatada: boolean,
	Gemas: number,
	Ouro: number?,
	Pocao: string?,
}

export type Estado = {
	CapituloAtual: number,
	Capitulos: { CapituloEstado },
	Diarias: { Dia: number, Missoes: { DiariaEstado } },
}

local DIAS_QUANTIDADE = 4
local SEGUNDOS_POR_DIA = 86400
local AO_ATUALIZAR: ((Player) -> ())? = nil

-- Callback único para o GameServer reenviar o estado após mudanças.
function QuestService.DefinirAoAtualizar(fn: (Player) -> ())
	AO_ATUALIZAR = fn
end

local function disparar(jogador: Player)
	if AO_ATUALIZAR then
		AO_ATUALIZAR(jogador)
	end
end

local function diaAtual(): number
	return os.time() // SEGUNDOS_POR_DIA
end

-- Sorteio determinístico: mesmo dia + mesmo jogador = mesmas diárias.
local function garantirDiarias(jogador: Player, d: DataManager.Dados)
	local diarias = d.Missoes.Diarias
	local hoje = diaAtual()
	if diarias.Dia == hoje and #diarias.Ids == DIAS_QUANTIDADE then
		return
	end
	local rng = Random.new(hoje * 1000003 + jogador.UserId)
	local indices: { number } = {}
	for i = 1, #QuestConfig.Diarias do
		indices[i] = i
	end
	for i = #indices, 2, -1 do
		local j = rng:NextInteger(1, i)
		indices[i], indices[j] = indices[j], indices[i]
	end
	local ids: { string } = {}
	for i = 1, math.min(DIAS_QUANTIDADE, #indices) do
		ids[i] = QuestConfig.Diarias[indices[i]].Id
	end
	diarias.Dia = hoje
	diarias.Ids = ids
	diarias.Progresso = {}
	diarias.Resgatadas = {}
end

-- Tipo e alvo precisam casar; missão sem alvo aceita qualquer alvo.
local function casar(missao: QuestConfig.Missao | QuestConfig.Diaria, tipo: string, alvo: string?): boolean
	if missao.Tipo ~= tipo then
		return false
	end
	local exigido = missao.Alvo
	if exigido ~= nil and alvo ~= nil and exigido ~= alvo then
		return false
	end
	return true
end

-- Progresso efetivo: stats acumuladas leem o valor atual; contadores somam.
local function progressoAtual(
	jogador: Player,
	d: DataManager.Dados,
	missao: QuestConfig.Missao | QuestConfig.Diaria,
	salvo: number?
): number
	local tipo = missao.Tipo
	if tipo == "Nivel" then
		return math.min(d.Nivel, missao.Quantidade)
	elseif tipo == "Rebirths" then
		return math.min(d.Rebirths, missao.Quantidade)
	elseif tipo == "ZonaLiberada" then
		local zona = tonumber(missao.Alvo) or 1
		return if DataManager.zonaLiberada(jogador, zona) then 1 else 0
	elseif tipo == "OuroGanho" then
		return math.min(d.OuroGanho, missao.Quantidade)
	end
	return math.clamp(salvo or 0, 0, missao.Quantidade)
end

-- Grava o progresso de uma missão no mapa indicado.
local function registrarMissao(
	jogador: Player,
	d: DataManager.Dados,
	missao: QuestConfig.Missao | QuestConfig.Diaria,
	tipo: string,
	quantidade: number,
	mapa: { [string]: number }
)
	local valor: number
	if tipo == "Nivel" or tipo == "Rebirths" or tipo == "ZonaLiberada" or tipo == "OuroGanho" then
		valor = progressoAtual(jogador, d, missao, mapa[missao.Id])
	else
		valor = math.min((mapa[missao.Id] or 0) + quantidade, missao.Quantidade)
	end
	mapa[missao.Id] = valor
end

local function capituloCompleto(d: DataManager.Dados, capitulo: QuestConfig.Capitulo): boolean
	for _, missao in ipairs(capitulo.Missoes) do
		if not d.Missoes.Resgatadas[missao.Id] then
			return false
		end
	end
	return true
end

-- Gate: capítulo 1 sempre aberto; os demais exigem o anterior 5/5 e a zona.
local function capituloLiberado(jogador: Player, d: DataManager.Dados, indice: number): boolean
	if indice <= 1 then
		return true
	end
	local atual = QuestConfig.Capitulos[indice]
	local anterior = QuestConfig.Capitulos[indice - 1]
	if not atual or not anterior then
		return false
	end
	if not capituloCompleto(d, anterior) then
		return false
	end
	return DataManager.zonaLiberada(jogador, atual.RequerZona)
end

-- Estado completo para o Hud: capítulos, progresso e diárias do dia.
function QuestService.Estado(jogador: Player): Estado?
	local d = DataManager.obter(jogador)
	if not d then
		return nil
	end
	garantirDiarias(jogador, d)
	local capitulos: { CapituloEstado } = {}
	for indice, capitulo in ipairs(QuestConfig.Capitulos) do
		local missoes: { MissaoEstado } = {}
		for _, missao in ipairs(capitulo.Missoes) do
			local progresso = progressoAtual(jogador, d, missao, d.Missoes.Progresso[missao.Id])
			table.insert(missoes, {
				Id = missao.Id,
				Texto = missao.Texto,
				Tipo = missao.Tipo,
				Alvo = missao.Alvo,
				Quantidade = missao.Quantidade,
				Progresso = math.min(progresso, missao.Quantidade),
				Resgatada = d.Missoes.Resgatadas[missao.Id] == true,
				Gemas = missao.Gemas,
			})
		end
		table.insert(capitulos, {
			Id = capitulo.Id,
			Titulo = capitulo.Titulo,
			Liberado = capituloLiberado(jogador, d, indice),
			Completo = capituloCompleto(d, capitulo),
			Missoes = missoes,
		})
	end
	local diarias: { DiariaEstado } = {}
	for _, id in ipairs(d.Missoes.Diarias.Ids) do
		local diaria = QuestConfig.PorId[id]
		if diaria then
			local progresso = progressoAtual(jogador, d, diaria, d.Missoes.Diarias.Progresso[id])
			local recompensa = (diaria :: QuestConfig.Diaria).Recompensa
			table.insert(diarias, {
				Id = diaria.Id,
				Texto = diaria.Texto,
				Tipo = diaria.Tipo,
				Alvo = diaria.Alvo,
				Quantidade = diaria.Quantidade,
				Progresso = math.min(progresso, diaria.Quantidade),
				Resgatada = d.Missoes.Diarias.Resgatadas[id] == true,
				Gemas = recompensa.Gemas or 0,
				Ouro = recompensa.Ouro,
				Pocao = recompensa.Pocao,
			})
		end
	end
	return {
		CapituloAtual = d.Missoes.Capitulo,
		Capitulos = capitulos,
		Diarias = { Dia = d.Missoes.Diarias.Dia, Missoes = diarias },
	}
end

-- Registra uma ação do gameplay e atualiza capítulo atual + diárias do dia.
function QuestService.Registrar(jogador: Player, tipo: string, alvo: string?, quantidade: number?)
	local d = DataManager.obter(jogador)
	if not d then
		return
	end
	local qtd = quantidade or 1
	if qtd ~= qtd or qtd <= 0 or qtd == math.huge then
		qtd = 1
	end
	if tipo == "OuroGanho" then
		DataManager.creditarOuroGanho(jogador, qtd)
	end
	garantirDiarias(jogador, d)
	local mudou = false
	local capitulo = QuestConfig.Capitulos[d.Missoes.Capitulo]
	if capitulo and capituloLiberado(jogador, d, d.Missoes.Capitulo) then
		for _, missao in ipairs(capitulo.Missoes) do
			if not d.Missoes.Resgatadas[missao.Id] and casar(missao, tipo, alvo) then
				registrarMissao(jogador, d, missao, tipo, qtd, d.Missoes.Progresso)
				mudou = true
			end
		end
	end
	for _, id in ipairs(d.Missoes.Diarias.Ids) do
		local diaria = QuestConfig.PorId[id]
		if diaria and not d.Missoes.Diarias.Resgatadas[id] and casar(diaria, tipo, alvo) then
			registrarMissao(jogador, d, diaria, tipo, qtd, d.Missoes.Diarias.Progresso)
			mudou = true
		end
	end
	if mudou then
		DataManager.salvar(jogador)
		disparar(jogador)
	end
end

-- Resgate: valida gate, progresso e duplicidade antes de pagar.
function QuestService.Resgatar(jogador: Player, missaoId: string): (boolean, string)
	local d = DataManager.obter(jogador)
	if not d then
		return false, "Dados ainda não carregados"
	end
	garantirDiarias(jogador, d)
	local indice = d.Missoes.Capitulo
	local capitulo = QuestConfig.Capitulos[indice]
	if capitulo then
		for _, missao in ipairs(capitulo.Missoes) do
			if missao.Id == missaoId then
				if not capituloLiberado(jogador, d, indice) then
					return false, "Capítulo bloqueado"
				end
				if d.Missoes.Resgatadas[missaoId] then
					return false, "Missão já resgatada"
				end
				local progresso = progressoAtual(jogador, d, missao, d.Missoes.Progresso[missaoId])
				if progresso < missao.Quantidade then
					return false, "Progresso insuficiente"
				end
				d.Missoes.Resgatadas[missaoId] = true
				d.Gemas += missao.Gemas
				if capituloCompleto(d, capitulo) and indice < #QuestConfig.Capitulos then
					d.Missoes.Capitulo = indice + 1
				end
				DataManager.salvar(jogador)
				disparar(jogador)
				return true, "Missão resgatada! +" .. missao.Gemas .. " gemas"
			end
		end
	end
	for _, id in ipairs(d.Missoes.Diarias.Ids) do
		if id == missaoId then
			local diaria = QuestConfig.PorId[id]
			if not diaria then
				break
			end
			if d.Missoes.Diarias.Resgatadas[id] then
				return false, "Missão diária já resgatada"
			end
			local progresso = progressoAtual(jogador, d, diaria, d.Missoes.Diarias.Progresso[id])
			if progresso < diaria.Quantidade then
				return false, "Progresso insuficiente"
			end
			d.Missoes.Diarias.Resgatadas[id] = true
			local recompensa = (diaria :: QuestConfig.Diaria).Recompensa
			if recompensa.Gemas then
				d.Gemas += recompensa.Gemas
			end
			if recompensa.Ouro then
				d.Ouro += recompensa.Ouro
				QuestService.Registrar(jogador, "OuroGanho", nil, recompensa.Ouro)
			end
			if recompensa.Pocao then
				d.BoostInventory[recompensa.Pocao] = math.min(99, (d.BoostInventory[recompensa.Pocao] or 0) + 1)
			end
			DataManager.salvar(jogador)
			disparar(jogador)
			return true, "Diária resgatada! Recompensa creditada."
		end
	end
	return false, "Missão inexistente"
end

return QuestService
