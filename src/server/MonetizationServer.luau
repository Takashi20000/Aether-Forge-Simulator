--!strict
-- Servidor de monetização: verificação de Game Passes, cache e regras de empilhamento.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("MonetizationConfig"))
local Validadores = require(Shared:WaitForChild("Validadores"))
local RateLimit = require(Shared:WaitForChild("RateLimit"))

local Monetization = {}

-- Canais: estado para o cliente e comandos validados do cliente.
local Status = Instance.new("RemoteEvent")
Status.Name = "MonetizationEvent"
Status.Parent = ReplicatedStorage
local Comandos = Instance.new("RemoteEvent")
Comandos.Name = "MonetizationCmd"
Comandos.Parent = ReplicatedStorage

local cache: { [number]: { [string]: boolean } } = {}
local limites: { [number]: any } = {}
local handlers: { [string]: (Player, any) -> () } = {}
local ouvintes: { (Player) -> () } = {}

-- Avisa sistemas dependentes (ex.: velocidade/slots no GameServer) apos o cache mudar.
local function notificarOuvintes(jogador: Player)
	if jogador.Parent == nil then
		return
	end
	for _, ouvinte in ipairs(ouvintes) do
		local ok, erro = pcall(function()
			ouvinte(jogador)
		end)
		if not ok then
			warn("[Monetization] ouvinte falhou: " .. tostring(erro))
		end
	end
end

-- Registra um ouvinte chamado quando os passes carregam, mudam ou sao comprados.
function Monetization.aoMudar(ouvinte: (Player) -> ())
	table.insert(ouvintes, ouvinte)
end

function Monetization.ehStudio(): boolean
	return RunService:IsStudio()
end

-- No Studio (ou com IDs ainda zerados) os passes podem ser ligados para teste.
function Monetization.noModoSimulacao(): boolean
	return RunService:IsStudio()
end

-- Verifica todos os passes no PlayerAdded com pcall, sem quebrar o jogo se falhar.
function Monetization.carregar(jogador: Player)
	local possuidos: { [string]: boolean } = {}
	for _, pass in ipairs(Config.GamePasses) do
		if pass.GamePassId > 0 then
			local ok, owned = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(jogador.UserId, pass.GamePassId)
			end)
			possuidos[pass.Chave] = ok and owned == true
		else
			possuidos[pass.Chave] = false
		end
	end
	cache[jogador.UserId] = possuidos
	Monetization.sincronizar(jogador)
	notificarOuvintes(jogador)
end

function Monetization.possui(jogador: Player, chave: string): boolean
	local t = cache[jogador.UserId]
	return t ~= nil and t[chave] == true
end

-- Liga/desliga um passe no modo simulação (somente Studio).
function Monetization.ativar(jogador: Player, chave: string, ligado: boolean)
	if not Config.PorChave[chave] or not Monetization.noModoSimulacao() then
		return
	end
	if not cache[jogador.UserId] then
		cache[jogador.UserId] = {}
	end
	cache[jogador.UserId][chave] = ligado == true
	Monetization.sincronizar(jogador)
	notificarOuvintes(jogador)
end

-- Regras exatas de empilhamento.
function Monetization.multOuro(jogador: Player): number
	return (Monetization.possui(jogador, "DobroOuro") and Config.Stack.DobroOuro or 1)
		* (Monetization.possui(jogador, "MestreForja") and Config.Stack.MestreForja or 1)
		* (Monetization.possui(jogador, "ImperadorVIP") and Config.Stack.ImperadorVIP or 1)
end

function Monetization.multXP(jogador: Player): number
	return (Monetization.possui(jogador, "DobroXP") and Config.Stack.DobroXP or 1)
		* (Monetization.possui(jogador, "ImperadorVIP") and Config.Stack.ImperadorVIP or 1)
end

function Monetization.capacidadeMult(jogador: Player): number
	return Monetization.possui(jogador, "MochilaDupla") and Config.Stack.MochilaDupla or 1
end

function Monetization.slotsBonus(jogador: Player): number
	return (Monetization.possui(jogador, "MaisSlotsPet") and Config.Stack.BonusSlots or 0)
		+ (Monetization.possui(jogador, "ImperadorVIP") and Config.Stack.BonusSlotVIP or 0)
end

function Monetization.poderMult(jogador: Player): number
	return Monetization.possui(jogador, "PoderTitanico") and Config.Stack.PoderTitanicoPoder or 1
end

function Monetization.criticoBonus(jogador: Player): number
	return Monetization.possui(jogador, "PoderTitanico") and Config.Stack.PoderTitanicoCritico or 0
end

function Monetization.raioIma(jogador: Player): number
	return Monetization.possui(jogador, "ImaEtereo") and Config.Stack.RaioIma or 0
end

function Monetization.bonusFragmentos(jogador: Player): number
	return Monetization.possui(jogador, "ImaEtereo") and Config.Stack.ImaEtereo or 1
end

function Monetization.sorteDivina(jogador: Player): boolean
	return Monetization.possui(jogador, "SorteDivina")
end

-- Envia o estado completo para a interface.
function Monetization.sincronizar(jogador: Player)
	local t = cache[jogador.UserId] or {}
	local lista = {}
	for chave, val in pairs(t) do
		if val then
			table.insert(lista, chave)
		end
	end
	Status:FireClient(jogador, {
		Passes = lista,
		MultOuro = Monetization.multOuro(jogador),
		MultXP = Monetization.multXP(jogador),
		Simulacao = Monetization.noModoSimulacao(),
	})
end

-- Compra em tempo real: aplica benefícios na hora que o Roblox confirma.
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(jogador, passId, wasPurchased)
	if not wasPurchased then
		return
	end
	for _, pass in ipairs(Config.GamePasses) do
		if pass.GamePassId == passId then
			if not cache[jogador.UserId] then
				cache[jogador.UserId] = {}
			end
			cache[jogador.UserId][pass.Chave] = true
			Status:FireClient(jogador, { Compra = pass.Chave, Nome = pass.Nome })
			Monetization.sincronizar(jogador)
			notificarOuvintes(jogador)
			break
		end
	end
end)

-- Outros sistemas registram aqui ações exclusivas (VenderAgora, Abrir3x, BaúVIP...).
function Monetization.registrar(acao: string, fn: (Player, any) -> ())
	handlers[acao] = fn
end

Comandos.OnServerEvent:Connect(function(jogador, acao, carga)
	if type(acao) ~= "string" then
		return
	end
	-- F8: Comandos de monetizacao tambem entram no rate limit por acao.
	local estado = limites[jogador.UserId]
	if not estado then
		estado = RateLimit.CriarEstado()
		limites[jogador.UserId] = estado
	end
	local bucket = RateLimit.MapearEvento(acao) or "Buy"
	if not RateLimit.Permitir(estado, bucket, os.clock()) then
		return
	end
	if acao == "Simular" and Validadores.Tabela(carga) and type(carga.Chave) == "string" then
		Monetization.ativar(jogador, carga.Chave, carga.Ligado == true)
	elseif acao == "Comprar" then
		local chave = Validadores.Texto(carga, 32)
		local pass = if chave then Config.PorChave[chave] else nil
		if pass and pass.GamePassId > 0 and not Monetization.ehStudio() then
			MarketplaceService:PromptGamePassPurchase(jogador, pass.GamePassId)
		end
	else
		local fn = handlers[acao]
		if fn then
			fn(jogador, carga)
		end
	end
end)

Players.PlayerRemoving:Connect(function(jogador)
	cache[jogador.UserId] = nil
	limites[jogador.UserId] = nil
end)

return Monetization
