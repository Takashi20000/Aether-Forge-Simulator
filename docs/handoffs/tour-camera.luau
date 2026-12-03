--!strict
-- Controlador de câmera do tour visual (2026-12-03, v3).
-- Vive em PlayerGui e observa ReplicatedStorage.TourAlvo.
-- Cada valor aplica uma tomada: posiciona a câmera, liga/desliga o HUD e rotula.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local plr = Players.LocalPlayer
local cam = workspace.CurrentCamera
local raiz = workspace:WaitForChild("AetherForge", 30)
local est = raiz:WaitForChild("Estacoes", 20)
local gui = plr:WaitForChild("PlayerGui"):WaitForChild("AetherHud", 20)
local cfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

while not (plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")) do
	task.wait(0.2)
end
task.wait(1)

local info = Instance.new("ScreenGui")
info.Name = "TourInfo"
info.DisplayOrder = 20
info.ResetOnSpawn = false
info.IgnoreGuiInset = true
info.Parent = plr.PlayerGui

local rot = Instance.new("TextLabel")
rot.Size = UDim2.fromOffset(560, 28)
rot.Position = UDim2.new(0, 12, 1, -40)
rot.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
rot.BackgroundTransparency = 0.35
rot.TextColor3 = Color3.fromRGB(255, 255, 255)
rot.TextSize = 15
rot.Font = Enum.Font.GothamBold
rot.TextXAlignment = Enum.TextXAlignment.Left
rot.Text = "TOUR"
-- Rótulo de debug: só aparece quando o atributo é ligado (nunca no jogo normal).
rot.Visible = ReplicatedStorage:GetAttribute("TourRotulo") == true
rot.Parent = info

cam.CameraType = Enum.CameraType.Scriptable

-- O tour é sobre o mundo: esconde mochila e lista de jogadores do CoreGui.
local StarterGui = game:GetService("StarterGui")
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

-- Posição de uma estação: Part direta ou pivô do Model.
local function posDe(nome: string): Vector3?
	local o = est:FindFirstChild(nome)
	if not o then
		return nil
	end
	if o:IsA("BasePart") then
		return o.Position
	end
	local ok, pivot = pcall(function()
		return (o :: Model):GetPivot().Position
	end)
	if ok and pivot then
		return pivot
	end
	local p = o:FindFirstChildWhichIsA("BasePart")
	return if p then p.Position else nil
end

local function olhar(origem: Vector3, alvo: Vector3)
	cam.CFrame = CFrame.lookAt(origem, alvo)
end

local function fecharJanelas()
	for _, f in ipairs(gui:GetChildren()) do
		if f:IsA("GuiObject") and string.sub(f.Name, 1, 6) == "Janela" then
			f.Visible = false
		end
	end
end

-- Estação com offset relativo à posição dela.
local function estacao(nome: string, off: Vector3, olharOff: Vector3): boolean
	local p = posDe(nome)
	if not p then
		return false
	end
	olhar(p + off, p + olharOff)
	return true
end

local pontos: { [string]: () -> boolean } = {}

-- Vista aérea: câmera recuada o bastante para as 3 ilhas inteiras no quadro.
pontos.aerea = function(): boolean
	olhar(Vector3.new(150, 200, 560), Vector3.new(0, 0, 180))
	return true
end

-- Zonas: 3/4 lateral na altura do jogador, com a praça no centro (sem a VIP no primeiro plano).
for i = 1, 3 do
	local zona = cfg.Zonas[i]
	pontos["zona" .. i] = function(): boolean
		if not zona then
			return false
		end
		olhar(zona.Centro + Vector3.new(70, 32, -22), zona.Centro + Vector3.new(0, 7, 10))
		return true
	end
end

-- Forja: 3/4 da praça pelo lado da boca de magma, longe o bastante para a
-- chaminé de ~16 studs não tapar a etiqueta.
pontos.forja = function(): boolean
	return estacao("Forja", Vector3.new(19, 14, 18), Vector3.new(0, 9, 0))
end
-- Bancada: agora pela frente (o painel das picaretas fica em -Z).
pontos.bancada = function(): boolean
	return estacao("BancadaGear", Vector3.new(17, 13, 16), Vector3.new(0, 6, 0))
end
pontos.ovos = function(): boolean
	return estacao("Ovo_Cristalino", Vector3.new(28, 20, 44), Vector3.new(0, 5, 0))
end
pontos.fusao = function(): boolean
	return estacao("MaquinaFusao", Vector3.new(17, 15, 26), Vector3.new(0, 6, 0))
end
-- Altar: da praça para o fundo, escadaria e feixe no quadro.
pontos.altar = function(): boolean
	return estacao("AltarRebirth", Vector3.new(16, 14, 22), Vector3.new(0, 9, 0))
end
-- VIP vista de fora: portão de entrada no quadro, tapete e trono ao fundo.
pontos.vip_fora = function(): boolean
	return estacao("BarreiraVIP", Vector3.new(-40, 14, -10), Vector3.new(0, 5, 0))
end
pontos.vip_dentro = function(): boolean
	return estacao("BauVIP", Vector3.new(12, 10, -16), Vector3.new(0, 4, 0))
end
pontos.portais = function(): boolean
	return estacao("Portal_1", Vector3.new(12, 11, 26), Vector3.new(0, 3, 0))
end

-- HUD: câmera baixa no lobby, olhando a forja.
local function hudBase()
	local c = cfg.Zonas[1].Centro
	olhar(c + Vector3.new(-34, 20, 52), c + Vector3.new(0, 8, 0))
end

pontos.hud = function(): boolean
	hudBase()
	return true
end
pontos.hud_pets = function(): boolean
	hudBase()
	local j = gui:FindFirstChild("JanelaPets")
	if j then
		(j :: GuiObject).Visible = true
	end
	return true
end
pontos.hud_loja = function(): boolean
	hudBase()
	local j = gui:FindFirstChild("JanelaLoja")
	if j then
		(j :: GuiObject).Visible = true
	end
	return true
end

local comHud = { hud = true, hud_pets = true, hud_loja = true }

local function aplicar(nome: string)
	local fn = pontos[nome]
	if not fn then
		rot.Text = "TOUR ? " .. nome
		return
	end
	gui.Enabled = comHud[nome] == true
	fecharJanelas()
	local ok = fn()
	rot.Text = ("TOUR %s"):format(nome)
	print(("[TOUR] %s %s"):format(nome, if ok then "OK" else "FALHOU"))
end

local alvo = ReplicatedStorage:WaitForChild("TourAlvo", 20) :: StringValue?
if alvo then
	local ultimo = ""
	task.spawn(function()
		while true do
			local v = alvo.Value
			if v ~= "" and v ~= ultimo then
				ultimo = v
				aplicar(v)
			end
			task.wait(0.2)
		end
	end)
	-- Aplica o valor atual imediatamente (útil ao reinstalar o script).
	if alvo.Value ~= "" then
		ultimo = alvo.Value
		aplicar(alvo.Value)
	end
end
