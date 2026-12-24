--!strict
-- Rate limit por jogador e acao (F8): janela fixa com pausa curta apos excesso.
local RateLimit = {}

export type Bucket = { Janela: number, Contagem: number, PausaAte: number }
export type Estado = { [string]: Bucket }
export type Limite = { Max: number, Janela: number, Pausa: number }

-- Limites generosos para jogo normal, apertados contra spam de rede/exploit.
local LIMITES: { [string]: Limite } = {
	Mine = { Max = 4, Janela = 1, Pausa = 0.5 },
	Sell = { Max = 2, Janela = 1, Pausa = 0.5 },
	Buy = { Max = 6, Janela = 1, Pausa = 0.5 },
	Hatch = { Max = 3, Janela = 1, Pausa = 1 },
	Fuse = { Max = 2, Janela = 1, Pausa = 0.5 },
	Spin = { Max = 3, Janela = 1, Pausa = 1 },
	Code = { Max = 2, Janela = 2, Pausa = 2 },
	Claim = { Max = 4, Janela = 1, Pausa = 0.5 },
	Admin = { Max = 6, Janela = 1, Pausa = 1 },
	Teleport = { Max = 2, Janela = 3, Pausa = 2 },
}

-- Acoes do cliente (RemoteEvent) mapeadas para os 10 buckets acima.
local MAPA_EVENTOS: { [string]: string } = {
	Extrair = "Mine",
	Vender = "Sell",
	VenderAgora = "Sell",
	Comprar = "Buy",
	EvoluirGear = "Buy",
	ComprarOvo = "Hatch",
	Abrir3x = "Hatch",
	Pet = "Buy",
	Fusao = "Fuse",
	Rebirth = "Buy",
	Runa = "Buy",
	Codigo = "Code",
	Presente = "Claim",
	Roleta = "Spin",
	Preferencias = "Buy",
	ResgatarMissao = "Claim",
	ResgatarMarcoDiario = "Claim",
	BauVIP = "Claim",
	IrSantuarioEter = "Teleport",
	VIPComprado = "Buy",
	Upgrade = "Buy",
	DispararMeteoro = "Admin",
	Frenesi = "Admin",
	Simular = "Admin",
	AdminComando = "Admin",
	BuyBoostPotion = "Buy",
	ActivateBoostPotion = "Buy",
	LojaAberta = "Buy",
	LojaAba = "Buy",
}

-- Estado zerado por jogador (criado no join e descartado no leave).
function RateLimit.CriarEstado(): Estado
	return {}
end

function RateLimit.Limites(acao: string): Limite?
	return LIMITES[acao]
end

function RateLimit.Acoes(): { string }
	local lista: { string } = {}
	for nome in pairs(LIMITES) do
		table.insert(lista, nome)
	end
	table.sort(lista)
	return lista
end

-- Traduz o nome da acao de rede para o bucket; desconhecida retorna nil.
function RateLimit.MapearEvento(acaoEvento: any): string?
	if type(acaoEvento) ~= "string" then
		return nil
	end
	return MAPA_EVENTOS[acaoEvento]
end

-- Consome uma permissao; devolve (permitido, espera em segundos).
function RateLimit.Permitir(estado: Estado, acao: string, agora: number): (boolean, number)
	local limite = LIMITES[acao]
	if not limite then
		return false, 0
	end
	if type(agora) ~= "number" or agora ~= agora or agora == math.huge or agora == -math.huge then
		return false, 0
	end
	local bucket = estado[acao]
	if bucket then
		if agora < bucket.PausaAte then
			return false, bucket.PausaAte - agora
		end
		if agora - bucket.Janela < limite.Janela then
			if bucket.Contagem >= limite.Max then
				bucket.PausaAte = agora + limite.Pausa
				return false, limite.Pausa
			end
			bucket.Contagem += 1
			return true, 0
		end
	end
	estado[acao] = { Janela = agora, Contagem = 1, PausaAte = 0 }
	return true, 0
end

-- Remove buckets inativos para manter a memoria do jogador enxuta.
function RateLimit.Limpar(estado: Estado, agora: number, retencao: number?): number
	if type(agora) ~= "number" or agora ~= agora then
		return 0
	end
	local limiteTempo = if type(retencao) == "number" and retencao > 0 then retencao else 30
	local removidos = 0
	for acao, bucket in pairs(estado) do
		if agora - bucket.Janela > limiteTempo and agora >= bucket.PausaAte then
			estado[acao] = nil
			removidos += 1
		end
	end
	return removidos
end

return RateLimit
