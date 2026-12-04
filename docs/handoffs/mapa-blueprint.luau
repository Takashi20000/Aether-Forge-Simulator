--!strict
-- Planta baixa top-down do Aether Forge, desenhada a partir do MODULO Blueprint.
-- Rode como LocalScript em StarterPlayerScripts durante o Play e capture com shot.ps1.
-- Nao le o Workspace: a imagem acompanha o modulo, mesmo antes do mundo ser reconstruido.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Blueprint = require(Shared:WaitForChild("world"):WaitForChild("Blueprint"))
local Config = require(Shared:WaitForChild("GameConfig"))

local plr = Players.LocalPlayer
local antigo = plr:FindFirstChild("PlayerGui") and (plr :: any).PlayerGui:FindFirstChild("MapaBlueprint")
if antigo then
	antigo:Destroy()
end

-- Enquadramento: as tres ilhas vao de -110 a 560 no eixo Z.
local ZMIN, ZMAX = -110, 560
local XMIN, XMAX = -105, 105
local LARGURA, ALTURA = 1400, 800
local MARGEM = 70

-- Escala unica: garante que a largura e a altura caibam no quadro.
local ESCALA_Z = (LARGURA - MARGEM * 2) / (ZMAX - ZMIN)
local ESCALA_X = (ALTURA - MARGEM * 2) / (XMAX - XMIN)
local ESCALA = math.min(ESCALA_Z, ESCALA_X)
local OX = (LARGURA - (ZMAX - ZMIN) * ESCALA) / 2
local OY = (ALTURA - (XMAX - XMIN) * ESCALA) / 2

-- Converte studs para pixels da tela (Z horizontal, X vertical).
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
gui.IgnoreGuiInset = true
gui.Parent = (plr :: any).PlayerGui

local fundo = Instance.new("Frame")
fundo.AnchorPoint = Vector2.new(0.5, 0.5)
fundo.Size = UDim2.fromOffset(LARGURA, ALTURA)
fundo.Position = UDim2.fromScale(0.5, 0.5)
fundo.BackgroundColor3 = Color3.fromRGB(10, 13, 20)
fundo.BorderSizePixel = 0
fundo.Parent = gui

-- O canvas encolhe junto com a janela: nada sai do quadro em viewport pequeno.
local escalaGui = Instance.new("UIScale")
escalaGui.Parent = fundo
task.defer(function()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(LARGURA, ALTURA)
	local fator = math.min(vp.X / LARGURA, vp.Y / ALTURA)
	escalaGui.Scale = math.clamp(fator, 0.35, 1)
end)

local function texto(pai: Instance, txt: string, x: number, y: number, largura: number, altura: number, cor: Color3, tamanho: number, negrito: boolean)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(largura, altura)
	t.Text = txt
	t.TextColor3 = cor
	t.TextSize = tamanho
	t.Font = if negrito then Enum.Font.GothamBold else Enum.Font.Gotham
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Parent = pai
	return t
end

texto(fundo, "AETHER FORGE — PLANTA BAIXA (modulo Blueprint)", 30, 18, 900, 34, Color3.fromRGB(255, 214, 120), 26, true)
texto(
	fundo,
	"estacoes = quadrado | cristais = circulo da zona | obeliscos = losango | pontes = faixa | anel = limite da ilha",
	30,
	54,
	1200,
	22,
	Color3.fromRGB(170, 186, 210),
	15,
	true
)

-- Anel do limite de cada ilha + nome grande da zona.
for i, centro in ipairs(Blueprint.CentroZona) do
	local zona = Config.Zonas[i]
	local diametro = Blueprint.RaioIlha * 2 * ESCALA
	local anel = Instance.new("Frame")
	anel.AnchorPoint = Vector2.new(0.5, 0.5)
	anel.Position = UDim2.fromOffset(px(centro.Z), py(centro.X))
	anel.Size = UDim2.fromOffset(diametro, diametro)
	anel.BackgroundTransparency = 1
	anel.Parent = fundo
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0.5, 0)
	canto.Parent = anel
	local borda = Instance.new("UIStroke")
	borda.Color = zona.Cor
	borda.Thickness = 2
	borda.Transparency = 0.15
	borda.Parent = anel
	texto(
		fundo,
		"Z" .. i .. " — " .. zona.Nome,
		px(centro.Z) - 150,
		py(centro.X) - Blueprint.RaioIlha * ESCALA - 34,
		300,
		28,
		zona.Cor,
		22,
		true
	)
end

-- Pontes: faixa azulada no vao entre as ilhas.
for _, p in ipairs(Blueprint.Pontos) do
	if p.Tipo == "ponte" then
		local faixa = Instance.new("Frame")
		faixa.AnchorPoint = Vector2.new(0.5, 0.5)
		faixa.Position = UDim2.fromOffset(px(p.Z), py(p.X))
		faixa.Size = UDim2.fromOffset(Blueprint.PonteLargura * ESCALA, Blueprint.PonteComprimento * ESCALA)
		faixa.BackgroundColor3 = Color3.fromRGB(74, 92, 130)
		faixa.BackgroundTransparency = 0.35
		faixa.BorderSizePixel = 0
		faixa.Parent = fundo
	end
end

-- Estacoes, casas, cristais e obeliscos.
local indice = 0
for _, p in ipairs(Blueprint.Pontos) do
	if p.Tipo ~= "ponte" then
		indice += 1
		local cor = Blueprint.Cor(p.Tipo)
		local marcador: Frame = Instance.new("Frame")
		marcador.AnchorPoint = Vector2.new(0.5, 0.5)
		marcador.Position = UDim2.fromOffset(px(p.Z), py(p.X))
		marcador.BorderSizePixel = 0
		marcador.Parent = fundo
		if p.Tipo == "cristal" then
			marcador.Size = UDim2.fromOffset(8, 8)
			-- Cor da zona do cristal (o modulo so mapeia tipos, nao "zonaN").
			marcador.BackgroundColor3 = Config.Zonas[Blueprint.ZonaDe(p)].Cor
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = marcador
		elseif p.Tipo == "obelisco" then
			marcador.Size = UDim2.fromOffset(10, 10)
			marcador.BackgroundColor3 = cor
			marcador.Rotation = 45
		else
			marcador.Size = UDim2.fromOffset(14, 14)
			marcador.BackgroundColor3 = cor
			marcador.BorderSizePixel = 1
			marcador.BorderColor3 = Color3.new(0, 0, 0)
			-- Rotulos alternam acima/abaixo para nao se sobreporem.
			local acima = indice % 2 == 0
			texto(
				fundo,
				p.Nome,
				px(p.Z) - 110,
				py(p.X) + (if acima then -30 else 12),
				220,
				18,
				Color3.fromRGB(236, 242, 252),
				13,
				false
			)
		end
	end
end

local valido, conflitos = Blueprint.Validar()
local rodape = texto(
	fundo,
	"[PLANTA OK] " .. #Blueprint.Pontos .. " pontos · Validar = " .. tostring(valido) .. " · Conflitos = " .. tostring(#conflitos),
	30,
	ALTURA - 46,
	1300,
	26,
	if valido then Color3.fromRGB(120, 235, 160) else Color3.fromRGB(255, 120, 120),
	18,
	true
)
rodape.TextXAlignment = Enum.TextXAlignment.Left

print("[PLANTA OK] pontos=" .. #Blueprint.Pontos .. " validar=" .. tostring(valido))
if #conflitos > 0 then
	print("[CONFLITOS] " .. table.concat(conflitos, " | "))
else
	print("[CONFLITOS] nenhum")
end
