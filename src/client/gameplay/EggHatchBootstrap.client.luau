--!strict
-- Bootstrap do modal de ovos: roda dentro de PlayerScripts e liga o controlador.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EggHatch = require(script.Parent.EggHatchController)

local AetherEvent = ReplicatedStorage:WaitForChild("AetherEvent") :: RemoteEvent
local AetherNotify = ReplicatedStorage:WaitForChild("AetherNotify") :: RemoteEvent
local AetherFx = ReplicatedStorage:WaitForChild("AetherFx") :: RemoteEvent

EggHatch.iniciar({ Evento = AetherEvent, Notify = AetherNotify, Fx = AetherFx })
