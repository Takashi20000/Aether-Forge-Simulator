--!strict
-- Servico de analytics (F8): fila, cota local e no-op seguro em Studio/Lune.
-- Metodos oficiais: LogOnboardingFunnelStepEvent, LogFunnelStepEvent,
-- LogEconomyEvent e LogCustomEvent. Eventos so saem do servidor em producao.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Core = require(Shared:WaitForChild("AnalyticsCore"))

local AnalyticsService = {}

type SessaoLoja = { Id: string, MaiorPasso: number }
type Evento = { [string]: any }
type Fila = {
	Itens: { Evento },
	Cabeca: number,
	Cota: number,
	Inicio: number,
	Contagem: number,
	Enviados: number,
	Falhas: number,
	Descartados: number,
}

local servico: any = nil
local fila: Fila = Core.CriarFila(0, 0)
local onboardingMax: { [number]: number } = {}
local lojaSessoes: { [number]: SessaoLoja } = {}
local iniciado = false

local okServico, servicoObtido = pcall(function()
	return game:GetService("AnalyticsService")
end)
if okServico and servicoObtido then
	servico = servicoObtido
end

-- Em Studio/Lune o servico nao registra nada: vira no-op silencioso.
function AnalyticsService.Ativo(): boolean
	if not servico then
		return false
	end
	local ok, emStudio = pcall(function()
		return RunService:IsStudio()
	end)
	return ok and emStudio ~= true
end

-- Executa o corpo protegido: erro de tipo/ambiente nunca derruba o jogo.
local function executar(fn: () -> boolean): boolean
	local ok, resultado = pcall(fn)
	return ok and resultado == true
end

function AnalyticsService.AtualizarCota(ccu: number?): number
	local ok, cota = pcall(function()
		fila.Cota = Core.CotaLocalPorMinuto(ccu or 0)
		return fila.Cota
	end)
	return if ok then cota else fila.Cota
end

-- Passo 1..8 do funil de onboarding (one-time, monotônico por jogador).
function AnalyticsService.Onboarding(jogador: Player, passo: number): boolean
	return executar(function(): boolean
		if not AnalyticsService.Ativo() then
			return false
		end
		local nome = Core.PassoOnboarding(passo)
		if not nome then
			return false
		end
		local userId = jogador.UserId
		local maior = onboardingMax[userId] or 0
		if passo <= maior then
			return false
		end
		onboardingMax[userId] = passo
		local ok = Core.Enfileirar(fila, {
			Tipo = "Onboarding",
			Jogador = jogador,
			Passo = passo,
			Nome = nome,
		}, os.clock())
		return ok == true
	end)
end

-- Abre uma sessao nova de loja (funnelSessionId via GUID) e registra o passo 1.
function AnalyticsService.IniciarSessaoLoja(jogador: Player): string?
	local criado: string? = nil
	executar(function(): boolean
		if not AnalyticsService.Ativo() then
			return false
		end
		local okGuid, guid = pcall(function()
			return HttpService:GenerateGUID(false)
		end)
		local id = if okGuid
				and type(guid) == "string"
				and guid ~= ""
			then guid
			else tostring(os.time()) .. "-" .. tostring(jogador.UserId)
		local nome = Core.PassoLoja(1)
		if not nome then
			return false
		end
		lojaSessoes[jogador.UserId] = { Id = id, MaiorPasso = 1 }
		criado = id
		local ok = Core.Enfileirar(fila, {
			Tipo = "Loja",
			Jogador = jogador,
			Sessao = id,
			Passo = 1,
			Nome = nome,
		}, os.clock())
		return ok == true
	end)
	return criado
end

-- Passos 2..4 da loja dentro da sessao ativa (ignora passos repetidos/antigos).
function AnalyticsService.PassoLoja(jogador: Player, passo: number): boolean
	return executar(function(): boolean
		if not AnalyticsService.Ativo() then
			return false
		end
		local sessao = lojaSessoes[jogador.UserId]
		if not sessao then
			return false
		end
		local nome = Core.PassoLoja(passo)
		if not nome or passo <= sessao.MaiorPasso then
			return false
		end
		sessao.MaiorPasso = passo
		local ok = Core.Enfileirar(fila, {
			Tipo = "Loja",
			Jogador = jogador,
			Sessao = sessao.Id,
			Passo = passo,
			Nome = nome,
		}, os.clock())
		return ok == true
	end)
end

-- Evento de economia: quantidade sempre positiva; fluxo diz se entra ou sai.
function AnalyticsService.Economia(
	jogador: Player,
	fluxo: string,
	moeda: string,
	quantidade: number,
	saldo: number,
	transacao: string,
	sku: string?
): boolean
	return executar(function(): boolean
		if not AnalyticsService.Ativo() then
			return false
		end
		local fluxoOk = Core.Fluxo(fluxo)
		local moedaOk = Core.Moeda(moeda)
		local tipoOk = Core.TipoTransacao(transacao)
		if not (fluxoOk and moedaOk and tipoOk) then
			return false
		end
		if not Core.NumeroPositivo(quantidade) or not Core.NumeroNaoNegativo(saldo) then
			return false
		end
		local skuOk: string? = nil
		if sku ~= nil then
			skuOk = Core.Texto(sku, 48)
			if not skuOk then
				return false
			end
		end
		local ok = Core.Enfileirar(fila, {
			Tipo = "Economia",
			Jogador = jogador,
			Fluxo = fluxoOk,
			Moeda = moedaOk,
			Quantidade = quantidade,
			Saldo = saldo,
			Transacao = tipoOk,
			Sku = skuOk,
		}, os.clock())
		return ok == true
	end)
end

-- Evento customizado de catalogo fechado, com valor e ate 3 custom fields.
function AnalyticsService.Evento(jogador: Player, nome: string, valor: number?, campos: { [string]: any }?): boolean
	return executar(function(): boolean
		if not AnalyticsService.Ativo() then
			return false
		end
		local nomeOk = Core.EventoCustom(nome)
		if not nomeOk then
			return false
		end
		local valorOk: number? = nil
		if valor ~= nil then
			if not Core.NumeroNaoNegativo(valor) then
				return false
			end
			valorOk = valor
		end
		if campos ~= nil and type(campos) ~= "table" then
			return false
		end
		local camposOk = Core.CamposCustom(campos)
		local ok = Core.Enfileirar(fila, {
			Tipo = "Custom",
			Jogador = jogador,
			Nome = nomeOk,
			Valor = valorOk,
			Campos = camposOk,
		}, os.clock())
		return ok == true
	end)
end

-- Chama o metodo oficial protegido por pcall: falha vira false e o item e descartado.
local function enviarEvento(evento: Evento): boolean
	local metodo = evento.Tipo
	local jogador = evento.Jogador
	local campos = evento.Campos
	if metodo == "Onboarding" then
		return (pcall(function()
			servico:LogOnboardingFunnelStepEvent(jogador, evento.Passo, evento.Nome)
		end))
	elseif metodo == "Loja" then
		return (
			pcall(function()
				servico:LogFunnelStepEvent(jogador, Core.FunilLoja, evento.Sessao, evento.Passo, evento.Nome)
			end)
		)
	elseif metodo == "Economia" then
		return (
			pcall(function()
				local fluxoEnum = if evento.Fluxo == "Source"
					then Enum.AnalyticsEconomyFlowType.Source
					else Enum.AnalyticsEconomyFlowType.Sink
				if evento.Sku ~= nil then
					servico:LogEconomyEvent(
						jogador,
						fluxoEnum,
						evento.Moeda,
						evento.Quantidade,
						evento.Saldo,
						evento.Transacao,
						evento.Sku
					)
				else
					servico:LogEconomyEvent(
						jogador,
						fluxoEnum,
						evento.Moeda,
						evento.Quantidade,
						evento.Saldo,
						evento.Transacao
					)
				end
			end)
		)
	elseif metodo == "Custom" then
		return (
			pcall(function()
				local temCampos = type(campos) == "table" and next(campos) ~= nil
				if evento.Valor ~= nil and temCampos then
					servico:LogCustomEvent(jogador, evento.Nome, evento.Valor, campos)
				elseif evento.Valor ~= nil then
					servico:LogCustomEvent(jogador, evento.Nome, evento.Valor)
				elseif temCampos then
					servico:LogCustomEvent(jogador, evento.Nome, nil, campos)
				else
					servico:LogCustomEvent(jogador, evento.Nome)
				end
			end)
		)
	end
	return false
end

-- Drena a fila local; retorna (enviados, falhas).
function AnalyticsService.Processar(maxItens: number?): (number, number)
	local ok, enviados, falhas = pcall(function()
		if not AnalyticsService.Ativo() then
			return 0, 0
		end
		return Core.Processar(fila, enviarEvento, maxItens)
	end)
	if ok and type(enviados) == "number" and type(falhas) == "number" then
		return enviados, falhas
	end
	return 0, 0
end

-- Esquece o jogador (leave): libera sessoes e maximo do onboarding.
function AnalyticsService.LimparJogador(userId: number)
	onboardingMax[userId] = nil
	lojaSessoes[userId] = nil
end

-- Diagnostico e testes.
function AnalyticsService.Estado(): { [string]: any }
	return {
		Ativo = AnalyticsService.Ativo(),
		NaFila = Core.Tamanho(fila),
		Cota = fila.Cota,
		Enviados = fila.Enviados,
		Falhas = fila.Falhas,
		Descartados = fila.Descartados,
	}
end

-- Inicia o flush periodico (5 s) apenas em producao; Studio nao cria loop.
function AnalyticsService.Iniciar()
	if iniciado then
		return
	end
	iniciado = true
	if not AnalyticsService.Ativo() then
		return
	end
	task.spawn(function()
		while true do
			task.wait(5)
			AnalyticsService.Processar(40)
		end
	end)
end

return AnalyticsService
