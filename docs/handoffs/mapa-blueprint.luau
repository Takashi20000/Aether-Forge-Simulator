--!strict
-- Planta baixa top-down do Aether Forge, gerada a partir do Workspace REAL.
-- Instale como LocalScript em PlayerGui durante o Play e capture com shot.ps1.
-- Desenha ilhas, pontes, estações, decoração e imprime conflitos no Output.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local plr = Players.LocalPlayer
local cfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local antigo = plr.PlayerGui:FindFirstChild("MapaBlueprint")
if antigo then
	antigo:Destroy()
end

local mundo = workspace:WaitForChild("AetherForge")

-- Enquadramento: Z no eixo horizontal (-100 → 460), X no vertical (-110 → 110).
local ZMIN, ZMAX = -100, 460
local XMIN, XMAX = -110, 110

-- Escala fixa de desenho + UIScale: independe do ViewportSize reportado no Play solo.
local LARGURA, ALTURA = 1400, 800
local ESCALA = (LARGURA - 100) / (ZMAX - ZMIN)
local OX, OY = 50, 190

local function px(z: number): number
	return OX + (z - ZMIN) * ESCALA
end
local function py(x: number): number
	return OY + (x - XMIN) * ESCALA
end

local gui = Instance.new("ScreenGui")
gui.Name = "MapaBlueprint"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = plr.PlayerGui

local preto = Instance.new("Frame")
preto.Size = UDim2.fromScale(1, 1)
preto.BackgroundColor3 = Color3.fromRGB(6, 8, 12)
preto.BorderSizePixel = 0
preto.Parent = gui

local fundo = Instance.new("Frame")
fundo.AnchorPoint = Vector2.new(0.5, 0.5)
fundo.Size = UDim2.fromOffset(LARGURA, ALTURA)
fundo.Position = UDim2.fromScale(0.5, 0.5)
fundo.BackgroundColor3 = Color3.fromRGB(10, 13, 20)
fundo.BorderSizePixel = 0
fundo.Parent = gui
-- O canvas encolhe junto com a janela: nada sai do quadro em viewport pequeno.
local escalaGui = Instance.new("UIScale")
escalaGui.Scale = 1
escalaGui.Parent = fundo
task.defer(function()
	local cam = workspace.CurrentCamera
	if cam then
		local vp = cam.ViewportSize
		escalaGui.Scale = math.min(vp.X / LARGURA, vp.Y / ALTURA)
	end
end)

local titulo = Instance.new("TextLabel")
titulo.Size = UDim2.new(1, -120, 0, 60)
titulo.Position = UDim2.new(0, 60, 0, 60)
titulo.BackgroundTransparency = 1
titulo.Text = "AETHER FORGE — PLANTA BAIXA (coordenadas reais do Workspace)"
titulo.TextColor3 = Color3.fromRGB(255, 205, 90)
titulo.TextSize = 30
titulo.Font = Enum.Font.GothamBold
titulo.TextXAlignment = Enum.TextXAlignment.Left
titulo.Parent = fundo

local legenda = Instance.new("TextLabel")
legenda.Size = UDim2.new(1, -120, 0, 34)
legenda.Position = UDim2.new(0, 60, 0, 118)
legenda.BackgroundTransparency = 1
legenda.Text = "amarelo = estação · verde = cristal · cinza = casa/ruína · roxo = árvore/pedra · vermelho = CONFLITO com corredor · faixa clara = ponte"
legenda.TextColor3 = Color3.fromRGB(190, 205, 225)
legenda.TextSize = 15
legenda.Font = Enum.Font.Gotham
legenda.TextXAlignment = Enum.TextXAlignment.Left
legenda.Parent = fundo

local function retangulo(nome: string, x: number, y: number, w: number, h: number, cor: Color3, transp: number?): Frame
	local f = Instance.new("Frame")
	f.Name = nome
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = cor
	f.BackgroundTransparency = transp or 0
	f.BorderSizePixel = 0
	f.Parent = fundo
	return f
end

local function rotulo(texto: string, x: number, y: number, tamanho: number, cor: Color3)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(260, tamanho + 6)
	l.BackgroundTransparency = 1
	l.Text = texto
	l.TextColor3 = cor
	l.TextSize = tamanho
	l.Font = Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = fundo
end

local conflitos: { string } = {}

-- Ilhas: um retângulo por zona (150 × 150).
for i, zona in ipairs(cfg.Zonas) do
	local c = zona.Centro
	local x = px(c.Z - 75)
	local y = py(c.X - 75)
	retangulo("Ilha" .. i, x, y, 150 * ESCALA, 150 * ESCALA, Color3.fromRGB(40, 58, 52), 0.15)
	local b = Instance.new("UIStroke")
	b.Color = Color3.fromRGB(90, 120, 150)
	b.Thickness = 2
	b.Parent = fundo:FindFirstChild("Ilha" .. i)
	rotulo("Z" .. i .. " · " .. zona.Nome, x + 10, y + 8, 16, Color3.fromRGB(150, 230, 255))
end

-- Corredores das pontes: faixa protegida de 26 de largura (X ±13) em Z 75..105 e 255..285.
local corredores = {
	{ nome = "Corredor1", z1 = 72, z2 = 108 },
	{ nome = "Corredor2", z1 = 252, z2 = 288 },
}
for _, c in ipairs(corredores) do
	local x = px(c.z1)
	local y = py(-13)
	local w = (c.z2 - c.z1) * ESCALA
	local h = 26 * ESCALA
	local f = retangulo(c.nome, x, y, w, h, Color3.fromRGB(120, 220, 170), 0.72)
	local b = Instance.new("UIStroke")
	b.Color = Color3.fromRGB(120, 220, 170)
	b.Thickness = 2
	b.Parent = f
end

-- Classificação por nome dos modelos do mundo.
local ESTACOES = { "Forja", "Bancada", "Fusao", "Altar", "VIP", "Maquina", "Ovo" }
-- Ponte e arco do portal SÃO o corredor: nunca contam como conflito.
local CORREDOR = { "Ponte", "ArcoPortal", "Portal", "Sapata" }

local function contem(nome: string, lista: { string }): boolean
	for _, chave in ipairs(lista) do
		if string.find(nome, chave) then
			return true
		end
	end
	return false
end

local function classe(nome: string): (string, Color3, number)
	if contem(nome, CORREDOR) then
		return "corredor", Color3.fromRGB(120, 220, 170), 6
	end
	if contem(nome, ESTACOES) then
		return "estacao", Color3.fromRGB(255, 205, 90), 10
	end
	if string.find(nome, "Cristal") then
		return "cristal", Color3.fromRGB(120, 235, 160), 5
	end
	if string.find(nome, "Casa") or string.find(nome, "Ruina") or string.find(nome, "Obelisco") then
		return "casa", Color3.fromRGB(175, 175, 185), 7
	end
	return "decor", Color3.fromRGB(150, 110, 235), 4
end

local function conflitoComCorredor(nome: string, cx: number, cz: number, raio: number): boolean
	if contem(nome, CORREDOR) or string.find(nome, "Cristal") then
		return false
	end
	for _, c in ipairs(corredores) do
		if cz + raio > c.z1 and cz - raio < c.z2 and math.abs(cx) - raio < 13 then
			return true
		end
	end
	return false
end

local desenhados = 0

-- Coleta: filhos diretos do mundo + conteúdo de Estacoes e Cristais.
local alvos: { Instance } = {}
for _, obj in ipairs(mundo:GetChildren()) do
	if obj.Name ~= "Estacoes" and obj.Name ~= "Cristais" then
		table.insert(alvos, obj)
	end
end
for _, pasta in ipairs({ "Estacoes", "Cristais" }) do
	local p = mundo:FindFirstChild(pasta)
	if p then
		for _, obj in ipairs(p:GetChildren()) do
			table.insert(alvos, obj)
		end
	end
end

for _, obj in ipairs(alvos) do
	local ok, cf, size = pcall(function()
		return (obj :: Model):GetBoundingBox()
	end)
	if ok and cf and size then
		local raio = math.max(size.X, size.Z) / 2
		local tipo, cor, diam = classe(obj.Name)
		if raio > 0.5 and raio < 60 and cf.Position.Y > -20 then
			local conflito = conflitoComCorredor(obj.Name, cf.Position.X, cf.Position.Z, raio)
			local corFinal = if conflito then Color3.fromRGB(255, 80, 80) else cor
			local d = math.clamp(diam + raio * 1.2, 4, 22)
			local f = retangulo("M" .. desenhados, px(cf.Position.Z) - d / 2, py(cf.Position.X) - d / 2, d, d, corFinal, 0.1)
			local canto = Instance.new("UICorner")
			canto.CornerRadius = UDim.new(1, 0)
			canto.Parent = f
			desenhados += 1
			if conflito then
				table.insert(
					conflitos,
					string.format("%s (%.1f, %.1f) r=%.1f", obj.Name, cf.Position.X, cf.Position.Z, raio)
				)
			end
			if tipo == "estacao" then
				rotulo(
					string.format("%s (%.0f, %.0f)", obj.Name, cf.Position.X, cf.Position.Z),
					px(cf.Position.Z) + d / 2 + 3,
					py(cf.Position.X) - 7,
					10,
					Color3.fromRGB(255, 225, 140)
				)
			end
		end
	end
end

-- Rodapé com o veredito.
local veredito = Instance.new("TextLabel")
veredito.Size = UDim2.new(1, -120, 0, 60)
veredito.Position = UDim2.new(0, 60, 1, -80)
veredito.BackgroundTransparency = 1
veredito.Font = Enum.Font.GothamBold
veredito.TextSize = 18
veredito.TextXAlignment = Enum.TextXAlignment.Left
veredito.Parent = fundo
if #conflitos == 0 then
	veredito.Text = "[PLANTA OK] nenhum objeto invade os corredores das pontes"
	veredito.TextColor3 = Color3.fromRGB(120, 235, 160)
else
	veredito.Text = string.format("[PLANTA ERRO] %d conflito(s) nos corredores", #conflitos)
	veredito.TextColor3 = Color3.fromRGB(255, 100, 100)
end

print(veredito.Text)
for _, linha in ipairs(conflitos) do
	print("[PLANTA CONFLITO] " .. linha)
end
print(string.format("[PLANTA] objetos desenhados=%d", desenhados))
