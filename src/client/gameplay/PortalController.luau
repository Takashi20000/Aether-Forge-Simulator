--!strict
-- Portais e VIP no cliente: esconde requisitos de zonas liberadas e abre a compra.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Workspace = game:GetService("Workspace")

local jogador = Players.LocalPlayer
local AetherNotify = ReplicatedStorage:WaitForChild("AetherNotify") :: RemoteEvent
local AetherEvent = ReplicatedStorage:WaitForChild("AetherEvent") :: RemoteEvent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("GameConfig"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))

local PortalController = {}

local iniciado = false
local vipAtivo = false
-- Texto original de cada Subtítulo (por instância) para restaurar quando preciso.
local textosOriginais: { [TextLabel]: string } = {}
-- Portais já anunciados no Output: uma linha por portal, para o QA.
local portaisAnunciados: { [number]: boolean } = {}
-- Último mapa de zonas recebido: reaplica quando a placa replica depois.
local ultimoMapa: any = nil

-- Game Pass do Imperador VIP (0 = sem compra configurada).
local passVip: any = (MonetizationConfig :: any).PorChave
local PASS_VIP: number = if passVip and passVip.ImperadorVIP then tonumber(passVip.ImperadorVIP.GamePassId) or 0 else 0

local function estacoes(): Folder?
	local raiz = Workspace:FindFirstChild("AetherForge")
	local pasta = raiz and raiz:FindFirstChild("Estacoes")
	return if pasta and pasta:IsA("Folder") then pasta else nil
end

-- Zona do portal: atributo do modelo (fonte do mapa) ou contrato de Config.Portais.
local function zonaDoPortal(indice: number): any
	local pasta = estacoes()
	local barreira = pasta and pasta:FindFirstChild("BarreiraPortal_" .. indice)
	if barreira then
		local direto = barreira:GetAttribute("Zona")
		if type(direto) == "number" then
			return direto
		end
		for _, item in ipairs(barreira:GetDescendants()) do
			local valor = item:GetAttribute("Zona")
			if type(valor) == "number" then
				return valor
			end
		end
	end
	local info = Config.Portais[indice]
	return if info then info.Zona else nil
end

-- Todos os Subtítulos do portal: a placa pode viver dentro de VeioPortalN.
local function subtitulosDoPortal(indice: number): { TextLabel }
	local lista: { TextLabel } = {}
	local pasta = estacoes()
	local barreira = pasta and pasta:FindFirstChild("BarreiraPortal_" .. indice)
	if not barreira then
		return lista
	end
	for _, item in ipairs(barreira:GetDescendants()) do
		if item:IsA("TextLabel") and item.Name == "Subtitulo" then
			table.insert(lista, item)
		end
	end
	return lista
end

-- Zona liberada: troca só os Subtítulos dos portais, nunca os das estações.
local function aplicarZonas(mapa: any)
	if type(mapa) == "table" then
		ultimoMapa = mapa
	end
	local zonas = if type(mapa) == "table" then mapa else ultimoMapa
	for indice = 1, 2 do
		local zona = zonaDoPortal(indice)
		local liberada = zonas ~= nil and zona ~= nil and zonas[zona] == true
		local lista = subtitulosDoPortal(indice)
		for _, subtitulo in ipairs(lista) do
			if textosOriginais[subtitulo] == nil then
				textosOriginais[subtitulo] = subtitulo.Text
			end
			if liberada then
				subtitulo.Text = "ÁREA LIBERADA"
				subtitulo.TextColor3 = Color3.fromRGB(120, 255, 170)
			else
				subtitulo.Text = textosOriginais[subtitulo] or subtitulo.Text
				subtitulo.TextColor3 = Color3.fromRGB(210, 218, 232)
			end
		end
		-- Anúncio único: só quando a placa existe e a zona está liberada.
		if liberada and #lista > 0 and not portaisAnunciados[indice] then
			portaisAnunciados[indice] = true
			print("[QA] Portal " .. indice .. ": AREA LIBERADA")
		end
	end
end

local function comprarVIP()
	if PASS_VIP <= 0 then
		return
	end
	-- Marcador de QA: prova que o prompt foi aberto com o id certo.
	print("[QA] PromptGamePassPurchase VIP", PASS_VIP)
	jogador:SetAttribute("QA_VIPPrompt", true)
	MarketplaceService:PromptGamePassPurchase(jogador, PASS_VIP)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(alvo, passId, comprado)
	if alvo == jogador and passId == PASS_VIP and comprado then
		-- Quem valida a compra é o servidor (UserOwnsGamePassAsync).
		AetherEvent:FireServer("VIPComprado")
	end
end)

AetherNotify.OnClientEvent:Connect(function(acao, carga)
	if acao == "Zonas" then
		aplicarZonas(carga)
	elseif acao == "VIPComprar" then
		comprarVIP()
	elseif acao == "VIPAtivo" then
		vipAtivo = carga == true
	end
end)

function PortalController.iniciar()
	if iniciado then
		return
	end
	iniciado = true
	-- Espera o mapa replicar para as placas existirem antes da primeira troca.
	task.spawn(function()
		local raiz = Workspace:WaitForChild("AetherForge", 30)
		if not raiz then
			return
		end
		raiz:WaitForChild("Estacoes", 15)
		-- Mapa replicou: reaplica o último estado conhecido nas placas recém-chegadas.
		if ultimoMapa then
			aplicarZonas(ultimoMapa)
		end
	end)
end

function PortalController.vipAtivo(): boolean
	return vipAtivo
end

return PortalController
