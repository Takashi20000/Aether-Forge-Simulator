--!strict
-- Ponto de entrada do servidor: novos sistemas devem ser exigidos aqui.
local Players = game:GetService("Players")
local Shared = game.ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

-- Boas-vindas simples; substitua pela inicialização dos sistemas do jogo.
Players.PlayerAdded:Connect(function(jogador)
	print("[Servidor] " .. jogador.Name .. " entrou em " .. GameConfig.NomeJogo)
end)

print("[Servidor] " .. GameConfig.NomeJogo .. " pronto (v" .. GameConfig.Versao .. ")")
