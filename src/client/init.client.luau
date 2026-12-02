--!strict
-- Ponto de entrada do cliente: HUD e interface serão iniciados aqui.
local Players = game:GetService("Players")
local Shared = game.ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local jogador = Players.LocalPlayer
print("[Cliente] " .. GameConfig.NomeJogo .. " carregado para " .. jogador.Name)
