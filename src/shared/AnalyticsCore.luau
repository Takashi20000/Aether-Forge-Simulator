--!strict
-- Regras puras de analytics (F8): funis, economia, eventos, fila e cota local.
local AnalyticsCore = {}

export type Evento = { [string]: any }
export type Fila = {
	Itens: { Evento },
	Cabeca: number,
	Cota: number,
	Inicio: number,
	Contagem: number,
	Enviados: number,
	Falhas: number,
	Descartados: number,
}

AnalyticsCore.LIMITE_BASE = 120
AnalyticsCore.LIMITE_POR_CCU = 20
AnalyticsCore.MAX_FILA = 200
AnalyticsCore.MAX_CUSTOM_FIELDS = 3

AnalyticsCore.FunilOnboarding = "OnboardingAether"
AnalyticsCore.FunilLoja = "LojaAether"

-- Onboarding: 8 passos one-time na ordem do loop principal.
AnalyticsCore.PassosOnboarding = {
	"Entrou no jogo",
	"Cristal quebrado",
	"Vendeu fragmentos",
	"Abriu um ovo",
	"Equipou um pet",
	"Melhorou o extrator",
	"Abriu a loja",
	"Concluiu o tutorial",
}

-- Loja: 4 passos recorrentes por sessao (funnelSessionId via GUID).
AnalyticsCore.PassosLoja = { "Abriu a loja", "Explorou a loja", "Tentou comprar", "Comprou" }

local MOEDAS: { [string]: boolean } = { Ouro = true, Gemas = true, Fragmentos = true }
local FLUXOS: { [string]: boolean } = { Source = true, Sink = true }
local TIPOS: { [string]: boolean } = {
	Gameplay = true,
	Shop = true,
	TimedReward = true,
	IAP = true,
	Onboarding = true,
	ContextualPurchase = true,
}

-- Catalogo fechado de eventos customizados (limite oficial: 100 nomes).
local EVENTOS: { [string]: boolean } = {
	SessaoIniciada = true,
	CristalQuebrado = true,
	VendaRealizada = true,
	OvoAberto = true,
	PetEquipado = true,
	PetFundido = true,
	GearEvoluido = true,
	Rebirth = true,
	RoletaGiro = true,
	CodigoResgatado = true,
	PresenteColetado = true,
	MissaoResgatada = true,
	LojaAberta = true,
	MeteoroParticipou = true,
	EterParticipou = true,
	StreakPago = true,
	ConquistaResgatada = true,
	BoostPotionUsado = true,
	UpgradeComprado = true,
	RunaComprada = true,
	TutorialConcluido = true,
}

-- Numero real finito (NaN/inf barrados).
function AnalyticsCore.NumeroFinito(valor: any): boolean
	return type(valor) == "number" and valor == valor and valor ~= math.huge and valor ~= -math.huge
end

function AnalyticsCore.NumeroPositivo(valor: any): boolean
	return AnalyticsCore.NumeroFinito(valor) and (valor :: number) > 0
end

function AnalyticsCore.NumeroNaoNegativo(valor: any): boolean
	return AnalyticsCore.NumeroFinito(valor) and (valor :: number) >= 0
end

-- Texto sanitizado: sem controle, espacos colapsados, tamanho em caracteres.
function AnalyticsCore.Texto(valor: any, maxLen: number?): string?
	if type(valor) ~= "string" then
		return nil
	end
	local limpo = string.gsub(valor, "%c", " ")
	limpo = string.gsub(limpo, "%s+", " ")
	limpo = string.gsub(limpo, "^ ", "")
	limpo = string.gsub(limpo, " $", "")
	local limite = if AnalyticsCore.NumeroFinito(maxLen) and (maxLen :: number) >= 1 then maxLen :: number else 64
	local tamanho = utf8.len(limpo) or #limpo
	if tamanho < 1 or tamanho > limite then
		return nil
	end
	return limpo
end

-- Nome do passo de onboarding (1..8); fora da faixa retorna nil.
function AnalyticsCore.PassoOnboarding(passo: any): string?
	if type(passo) ~= "number" or passo ~= math.floor(passo) then
		return nil
	end
	local indice = passo :: number
	if indice < 1 or indice > #AnalyticsCore.PassosOnboarding then
		return nil
	end
	return AnalyticsCore.PassosOnboarding[indice]
end

-- Nome do passo da loja (1..4); fora da faixa retorna nil.
function AnalyticsCore.PassoLoja(passo: any): string?
	if type(passo) ~= "number" or passo ~= math.floor(passo) then
		return nil
	end
	local indice = passo :: number
	if indice < 1 or indice > #AnalyticsCore.PassosLoja then
		return nil
	end
	return AnalyticsCore.PassosLoja[indice]
end

function AnalyticsCore.Moeda(valor: any): string?
	if type(valor) == "string" and MOEDAS[valor] then
		return valor
	end
	return nil
end

function AnalyticsCore.Fluxo(valor: any): string?
	if type(valor) == "string" and FLUXOS[valor] then
		return valor
	end
	return nil
end

function AnalyticsCore.TipoTransacao(valor: any): string?
	if type(valor) == "string" and TIPOS[valor] then
		return valor
	end
	return nil
end

function AnalyticsCore.EventoCustom(nome: any): string?
	if type(nome) == "string" and EVENTOS[nome] then
		return nome
	end
	return nil
end

-- Custom fields: no maximo 3 chaves validas, valores numericos finitos ou textos curtos.
function AnalyticsCore.CamposCustom(tabela: any): { [string]: any }
	local saida: { [string]: any } = {}
	if type(tabela) ~= "table" then
		return saida
	end
	local total = 0
	for chave, valor in pairs(tabela :: { [any]: any }) do
		if total >= AnalyticsCore.MAX_CUSTOM_FIELDS then
			break
		end
		if type(chave) == "string" and string.match(chave, "^[%a_][%w_]*$") and #chave <= 24 then
			if AnalyticsCore.NumeroFinito(valor) and math.abs(valor :: number) <= 1e12 then
				saida[chave] = valor
				total += 1
			elseif type(valor) == "string" then
				local texto = AnalyticsCore.Texto(valor, 48)
				if texto then
					saida[chave] = texto
					total += 1
				end
			end
		end
	end
	return saida
end

-- Limite global oficial: 120 + 20 * CCU requisicoes por minuto.
function AnalyticsCore.LimiteGlobalPorMinuto(ccu: any): number
	local n = if AnalyticsCore.NumeroNaoNegativo(ccu) then math.floor(ccu :: number) else 0
	return AnalyticsCore.LIMITE_BASE + AnalyticsCore.LIMITE_POR_CCU * n
end

-- Cota local conservadora: 25% do limite global (piso 30, teto 600) por minuto.
function AnalyticsCore.CotaLocalPorMinuto(ccu: any): number
	return math.clamp(math.floor(AnalyticsCore.LimiteGlobalPorMinuto(ccu) / 4), 30, 600)
end

function AnalyticsCore.CriarFila(ccu: number?, agora: number?): Fila
	return {
		Itens = {},
		Cabeca = 1,
		Cota = AnalyticsCore.CotaLocalPorMinuto(ccu or 0),
		Inicio = if AnalyticsCore.NumeroFinito(agora) then agora :: number else 0,
		Contagem = 0,
		Enviados = 0,
		Falhas = 0,
		Descartados = 0,
	}
end

function AnalyticsCore.Tamanho(fila: Fila): number
	return math.max(0, #fila.Itens - fila.Cabeca + 1)
end

-- Reinicia a janela de 1 minuto (tambem cobre clock voltando).
function AnalyticsCore.RenovarJanela(fila: Fila, agora: number): boolean
	if agora < fila.Inicio or agora - fila.Inicio >= 60 then
		fila.Inicio = agora
		fila.Contagem = 0
		return true
	end
	return false
end

-- Enfileira respeitando cota por minuto e teto de fila; nunca lanca erro.
function AnalyticsCore.Enfileirar(fila: Fila, evento: Evento, agora: number): (boolean, string?)
	AnalyticsCore.RenovarJanela(fila, agora)
	if fila.Contagem >= fila.Cota then
		fila.Descartados += 1
		return false, "cota"
	end
	if AnalyticsCore.Tamanho(fila) >= AnalyticsCore.MAX_FILA then
		fila.Descartados += 1
		return false, "fila"
	end
	table.insert(fila.Itens, evento)
	fila.Contagem += 1
	return true, nil
end

-- Drena ate maxItens; item que falha e descartado para nao travar a fila.
function AnalyticsCore.Processar(fila: Fila, enviar: (Evento) -> boolean, maxItens: number?): (number, number)
	local limite = if AnalyticsCore.NumeroFinito(maxItens) and (maxItens :: number) >= 1
		then math.floor(maxItens :: number)
		else 20
	local enviados, falhas = 0, 0
	while enviados + falhas < limite and AnalyticsCore.Tamanho(fila) > 0 do
		local item = fila.Itens[fila.Cabeca]
		local ok = false
		local chamou = pcall(function()
			ok = enviar(item) == true
		end)
		if chamou and ok then
			fila.Enviados += 1
			enviados += 1
		else
			fila.Falhas += 1
			falhas += 1
		end
		fila.Cabeca += 1
	end
	if fila.Cabeca > #fila.Itens then
		fila.Itens = {}
		fila.Cabeca = 1
	end
	return enviados, falhas
end

return AnalyticsCore
