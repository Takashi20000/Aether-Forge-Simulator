--!strict
-- Regra pura compartilhada de extracao: extrator na mao, jogador vivo, alcance, alvo ativo e cooldown.
export type FerramentaSnapshot = {
	AetherTool: boolean?,
	Tier: number?,
}

export type EstadoExtracao = {
	TemPerfil: boolean,
	JogadorVivo: boolean,
	Ferramenta: FerramentaSnapshot?,
	GearTier: number,
	Distancia: number,
	AlcanceMaximo: number,
	AlvoAtivo: boolean,
	VidaAlvo: number,
	TempoRestante: number?,
	TempoDesdeUltimo: number,
	CooldownMinimo: number,
}

local ValidacaoMineracao = {}

-- Extrator valido e o do tier atual do perfil; outra Tool na mao nunca vale.
function ValidacaoMineracao.EhExtrator(ferramenta: FerramentaSnapshot?, gearTier: number): boolean
	return ferramenta ~= nil and ferramenta.AetherTool == true and ferramenta.Tier == gearTier
end

-- Escolhe a ferramenta somente da mao (Character); a mochila nunca libera mineracao.
function ValidacaoMineracao.SelecionarFerramenta(
	naMao: { FerramentaSnapshot }?,
	_naMochila: { FerramentaSnapshot }?
): FerramentaSnapshot?
	if type(naMao) ~= "table" or #naMao == 0 then
		return nil
	end
	return naMao[1]
end

-- Fonte unica para cristais, Cristal de Eter e Meteoro: nada muta antes de aprovar.
function ValidacaoMineracao.Validar(estado: EstadoExtracao): (boolean, string?)
	if not estado.TemPerfil then
		return false, "sem_perfil"
	end
	if not estado.JogadorVivo then
		return false, "jogador_morto"
	end
	local ferramenta = estado.Ferramenta
	if not ferramenta then
		return false, "sem_extrator"
	end
	if not ValidacaoMineracao.EhExtrator(ferramenta, estado.GearTier) then
		return false, "extrator_invalido"
	end
	if not estado.AlvoAtivo or type(estado.VidaAlvo) ~= "number" or not (estado.VidaAlvo > 0) then
		return false, "alvo_inativo"
	end
	local tempo = estado.TempoRestante
	if tempo ~= nil and (type(tempo) ~= "number" or not (tempo > 0)) then
		return false, "alvo_inativo"
	end
	local distancia = estado.Distancia
	local alcance = estado.AlcanceMaximo
	if type(distancia) ~= "number" or type(alcance) ~= "number" or not (distancia >= 0 and distancia <= alcance) then
		return false, "fora_alcance"
	end
	if type(estado.TempoDesdeUltimo) ~= "number" or estado.TempoDesdeUltimo < estado.CooldownMinimo then
		return false, "cooldown"
	end
	return true, nil
end

return ValidacaoMineracao
