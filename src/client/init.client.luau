--!strict
-- Ponto de entrada do cliente: liga eventos, HUD e efeitos visuais.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hud = require(script.Parent.Hud)
local Effects = require(script.Parent.Effects)

local AetherEvent = ReplicatedStorage:WaitForChild("AetherEvent") :: RemoteEvent
local AetherNotify = ReplicatedStorage:WaitForChild("AetherNotify") :: RemoteEvent
local AetherFx = ReplicatedStorage:WaitForChild("AetherFx") :: RemoteEvent

Effects.iniciar()
Hud.criar(AetherEvent)

-- Estado, avisos e abertura de janelas vindos do servidor.
AetherNotify.OnClientEvent:Connect(function(acao, carga)
	if acao == "Estado" then
		Hud.atualizar(carga)
	elseif acao == "Aviso" then
		Hud.mensagem(carga)
	elseif acao == "Nivel" then
		Hud.mensagem("Nível " .. carga.Nivel .. " - " .. carga.Patente)
	elseif acao == "AbrirBancada" then
		Hud.alternar("Gear")
	end
end)

-- Feedback visual: números, eclosão e evolução.
AetherFx.OnClientEvent:Connect(function(acao, carga)
	if acao == "FloatText" then
		Effects.flutuante(carga)
	elseif acao == "Eclosao" then
		Effects.eclosao(carga)
	elseif acao == "Evolucao" then
		Effects.evolucao(carga)
	end
end)
