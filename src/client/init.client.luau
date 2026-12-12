--!strict
-- Ponto de entrada do cliente: liga eventos, HUD e efeitos do jogo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hud = require(script.Hud)
local Effects = require(script.Effects)
local PromptController = require(script.ui.CustomPromptController)
local EterController = require(script.gameplay.EterController)

local jogador = Players.LocalPlayer
local AetherEvent = ReplicatedStorage:WaitForChild("AetherEvent") :: RemoteEvent
local AetherNotify = ReplicatedStorage:WaitForChild("AetherNotify") :: RemoteEvent
local AetherFx = ReplicatedStorage:WaitForChild("AetherFx") :: RemoteEvent
local Monetizacao = ReplicatedStorage:WaitForChild("MonetizationEvent") :: RemoteEvent

Monetizacao.OnClientEvent:Connect(function(dados)
	Hud.monetizacao(dados)
end)

Effects.iniciar()
PromptController.iniciar()
EterController.iniciar()
Hud.criar(AetherEvent)

-- Estado, avisos, anúncios e abertura de janelas vindos do servidor.
AetherNotify.OnClientEvent:Connect(function(acao, carga)
	if acao == "Estado" then
		Hud.atualizar(carga)
	elseif acao == "Aviso" then
		Hud.aviso(carga)
	elseif acao == "Anuncio" then
		Hud.anunciar(carga)
	elseif acao == "Nivel" then
		Hud.aviso("Nível " .. carga.Nivel .. " - " .. carga.Patente)
	elseif acao == "AbrirBancada" then
		Hud.alternar("Gear")
	elseif acao == "AbrirFusao" then
		Hud.alternar("Fusao")
	elseif acao == "AbrirRebirth" then
		Hud.alternar("Rebirth")
	elseif acao == "AbrirCodigos" then
		Hud.alternar("CodigosHub")
	elseif acao == "CodigoOk" then
		Hud.codigoOk(carga)
	elseif acao == "CodigoErro" then
		Hud.codigoErro(tostring(carga and carga.Motivo or "invalido"))
	end
end)

-- Feedback visual: números, crítico, swing da ferramenta e eclosão.
AetherFx.OnClientEvent:Connect(function(acao, carga)
	if acao == "FloatText" then
		Effects.flutuante(carga)
		Effects.swing()
	elseif acao == "Critico" then
		Effects.critico(carga)
		Effects.swing()
	elseif acao == "Eclosao" then
		Effects.eclosao(carga)
	elseif acao == "Evolucao" then
		Effects.evolucao(carga)
	elseif acao == "Popup3D" then
		Effects.popup3d(carga)
	elseif acao == "EterBuff" then
		EterController.ativar(carga)
	end
end)

-- Balanço também ao ativar a Tool na mão.
jogador.CharacterAdded:Connect(function(personagem)
	personagem.ChildAdded:Connect(function(filho)
		if filho:IsA("Tool") and filho.Name == "Extrator Etéreo" then
			filho.Activated:Connect(function()
				Effects.swing()
			end)
		end
	end)
end)
