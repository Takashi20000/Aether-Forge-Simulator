--!strict
-- Ponto de entrada do cliente: liga eventos, HUD e efeitos do jogo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hud = require(script.Hud)
local Effects = require(script.Effects)
local PromptController = require(script.ui.CustomPromptController)
local EterController = require(script.gameplay.EterController)
local RoletaController = require(script.gameplay.RoletaController)
local Sons = require(script.Sons)
local SfxPlayer = require(script.SfxPlayer)
local Preferencias = require(script.Preferencias)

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
RoletaController.iniciar(AetherEvent, function()
	Hud.alternar("")
end)
Hud.criar(AetherEvent)

-- Estado, avisos, anúncios e abertura de janelas vindos do servidor.
AetherNotify.OnClientEvent:Connect(function(acao, carga)
	if acao == "Estado" then
		-- Preferências vêm no estado: aplica antes de qualquer efeito novo.
		Preferencias.aplicar((carga :: any).Preferencias)
		Hud.atualizar(carga)
	elseif acao == "Aviso" then
		local texto = string.lower(tostring(carga))
		-- Venda usa sell_coins; avisos que já têm evento próprio não tocam ui_notify.
		local venda = string.find(texto, "vendid", 1, true) ~= nil
		local eventoProprio = venda
			or string.find(texto, "fusão", 1, true) ~= nil
			or string.find(texto, "fusao", 1, true) ~= nil
			or string.find(texto, "rebirth", 1, true) ~= nil
			or string.find(texto, "gear agora", 1, true) ~= nil
		if venda and not SfxPlayer.tocar("sell_coins") then
			Sons.tocar("Venda")
		end
		Hud.aviso(carga, eventoProprio)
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
	elseif acao == "AbrirSantuarioEter" then
		Hud.alternar("SantuarioEter")
	elseif acao == "Missoes" and type(carga) == "table" then
		Hud.atualizarMissoes(carga)
	elseif acao == "CodigoOk" then
		Hud.codigoOk(carga)
	elseif acao == "CodigoErro" then
		Hud.codigoErro(tostring(carga and carga.Motivo or "invalido"))
	elseif acao == "RoletaResultado" then
		RoletaController.resultado(carga)
	elseif acao == "RoletaErro" then
		RoletaController.erro(tostring(carga and carga.Motivo or "invalido"))
	elseif acao == "Combo" and type(carga) == "table" then
		-- Marco de combo: anúncio curto + som de prêmio, sem poluir a tela.
		local nivelCombo = tonumber(carga.Nivel) or 0
		local ganhoCombo = tonumber(carga.Fragmentos) or 0
		Sons.tocar("Premio")
		Hud.anunciar(string.format("COMBO x%d · +%d fragmentos", nivelCombo, ganhoCombo))
	end
end)

-- Feedback visual: números, crítico, swing da ferramenta e eclosão.
AetherFx.OnClientEvent:Connect(function(acao, carga)
	if acao == "FloatText" then
		if Preferencias.Popups then
			Effects.flutuante(carga)
		end
		Effects.impacto(carga)
		Effects.swing()
		local texto = tostring(carga)
		local textoCarga = texto
		if type(carga) == "table" and type((carga :: any).Texto) == "string" then
			textoCarga = (carga :: any).Texto
		end
		if string.find(texto, "QUEBROU", 1, true) then
			Sons.tocar("Quebra")
		elseif string.find(texto, "CRITICO", 1, true) then
			Sons.tocar("Premio")
		elseif string.find(string.lower(textoCarga), "ouro", 1, true) == nil and not SfxPlayer.tocar("mine_hit") then
			-- Venda já toca sell_coins no Aviso; mineração usa mine_hit (ou Impacto legado).
			Sons.tocar("Impacto")
		end
	elseif acao == "Critico" then
		Effects.critico(carga)
		Effects.impacto(carga)
		Effects.swing()
		-- Golpe crítico/quebra também é batida de mineração (sem som legado antes).
		SfxPlayer.tocar("mine_hit")
	elseif acao == "Eclosao" then
		Effects.eclosao(carga)
		if not SfxPlayer.tocar("egg_hatch") then
			Sons.tocar("Premio")
		end
	elseif acao == "Evolucao" then
		Effects.evolucao(carga)
		local texto = tostring(carga)
		local evento = "ui_success"
		if string.find(texto, "->", 1, true) then
			evento = "fusion_complete"
		elseif string.find(string.upper(texto), "REBIRTH", 1, true) then
			evento = "rebirth_fanfare"
		end
		-- Sem Ids reais, mantém o som legado de Rebirth para não mudar a experiência.
		if not SfxPlayer.tocar(evento) then
			Sons.tocar("Rebirth")
		end
	elseif acao == "Popup3D" then
		Effects.popup3d(carga)
	elseif acao == "EterBuff" then
		EterController.ativar(carga)
	end
end)

-- Balanço também ao ativar a Tool na mão (por atributo, sem depender do nome de hotbar).
jogador.CharacterAdded:Connect(function(personagem)
	personagem.ChildAdded:Connect(function(filho)
		if filho:IsA("Tool") and filho:GetAttribute("AetherTool") == true then
			filho.Activated:Connect(function()
				Effects.swing()
			end)
		end
	end)
end)
