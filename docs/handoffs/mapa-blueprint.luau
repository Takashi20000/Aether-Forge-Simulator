--!strict
-- Planta baixa top-down do Aether Forge V2, desenhada a partir do MODULO Blueprint.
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

-- Enquadramento: Z1 em 0, Z3 em 448, satelite ao norte em 612, VIP em -124.
local ZMIN, ZMAX = -170, 650
local XMIN, XMAX = -300, 300
local LARGURA, ALTURA = 1500, 860
local MARGEM = 64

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
	escalaGui.Scale = math.clamp(fator, 0.3, 1)
end)

local function texto(
	pai: Instance,
	txt: string,
	x: number,
	y: number,
	largura: number,
	altura: number,
	cor: Color3,
	tamanho: number,
	negrito: boolean
): TextLabel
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

-- Linha de 2 px entre dois pontos da tela: serve para arestas de poligono.
local function linha(x1: number, y1: number, x2: number, y2: number, cor: Color3, espessura: number, transparencia: number)
	local dx, dy = x2 - x1, y2 - y1
	local comprimento = math.sqrt(dx * dx + dy * dy)
	if comprimento < 0.5 then
		return
	end
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
	f.Size = UDim2.fromOffset(comprimento, espessura)
	f.Rotation = math.deg(math.atan2(dy, dx))
	f.BackgroundColor3 = cor
	f.BackgroundTransparency = transparencia
	f.BorderSizePixel = 0
	f.Parent = fundo
end

texto(fundo, "AETHER FORGE — PLANTA BAIXA V2 (modulo Blueprint)", 28, 14, 1000, 34, Color3.fromRGB(255, 214, 120), 26, true)
texto(
	fundo,
	"ilhas = contorno (24/6/8 lados) | estacoes = quadrado | cristais = circulo | jazidas = hexagono verde | meteoros = anel vermelho | satelites = disco cinza",
	28,
	48,
	1420,
	22,
	Color3.fromRGB(170, 186, 210),
	15,
	true
)

-- Poligono de uma ilha: arestas desenhadas a partir de Lados/AnguloInicial/Raio.
local function poligono(cx: number, cz: number, raio: number, lados: number, anguloInicial: number, cor: Color3, espessura: number)
	local anteriorX = cx + math.cos(math.rad(anguloInicial)) * raio
	local anteriorZ = cz + math.sin(math.rad(anguloInicial)) * raio
	for i = 1, lados do
		local angulo = math.rad(anguloInicial + i * 360 / lados)
		local atualX = cx + math.cos(angulo) * raio
		local atualZ = cz + math.sin(angulo) * raio
		linha(px(anteriorZ), py(anteriorX), px(atualZ), py(atualX), cor, espessura, 0.1)
		anteriorX, anteriorZ = atualX, atualZ
	end
end

-- Ilhas principais e nomes de zona.
for i, ilha in ipairs(Blueprint.Ilhas) do
	local zona = Config.Zonas[i]
	poligono(ilha.Centro.X, ilha.Centro.Z, ilha.Raio, ilha.Lados, ilha.AnguloInicial, zona.Cor, 3)
	texto(
		fundo,
		"Z" .. i .. " — " .. zona.Nome .. " (" .. ilha.Forma .. ")",
		px(ilha.Centro.Z) - 120,
		py(ilha.Centro.X) - ilha.Raio * ESCALA - 28,
		240,
		22,
		zona.Cor,
		17,
		true
	)
end

-- Anexo VIP + colo (poligono octogonal fora do raio 95).
local anexo = Blueprint.AnexoVIP
poligono(anexo.Centro.X, anexo.Centro.Z, anexo.Raio, anexo.Lados, anexo.AnguloInicial, Color3.fromRGB(255, 215, 110), 2)
local coloLargura = anexo.Colo.Largura
local coloComprimento = anexo.Colo.Comprimento
linha(
	px(anexo.Colo.Centro.Z - coloComprimento / 2),
	py(anexo.Colo.Centro.X - coloLargura / 2),
	px(anexo.Colo.Centro.Z + coloComprimento / 2),
	py(anexo.Colo.Centro.X - coloLargura / 2),
	Color3.fromRGB(255, 215, 110),
	2,
	0.1
)
linha(
	px(anexo.Colo.Centro.Z - coloComprimento / 2),
	py(anexo.Colo.Centro.X + coloLargura / 2),
	px(anexo.Colo.Centro.Z + coloComprimento / 2),
	py(anexo.Colo.Centro.X + coloLargura / 2),
	Color3.fromRGB(255, 215, 110),
	2,
	0.1
)
texto(fundo, "Sala VIP", px(anexo.Centro.Z) - 60, py(anexo.Centro.X) - anexo.Raio * ESCALA - 24, 180, 20, Color3.fromRGB(255, 215, 110), 15, true)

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

-- Meteoros: anel vermelho no disco de risco.
for i, m in ipairs(Blueprint.Meteoros) do
	local anel = Instance.new("Frame")
	anel.AnchorPoint = Vector2.new(0.5, 0.5)
	anel.Position = UDim2.fromOffset(px(m.Z), py(m.X))
	anel.Size = UDim2.fromOffset(m.Raio * 2 * ESCALA, m.Raio * 2 * ESCALA)
	anel.BackgroundTransparency = 1
	anel.Parent = fundo
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0.5, 0)
	canto.Parent = anel
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(255, 110, 110)
	borda.Thickness = 2
	borda.Transparency = 0.25
	borda.Parent = anel
	texto(fundo, "M" .. i, px(m.Z) - 10, py(m.X) - 10, 30, 20, Color3.fromRGB(255, 140, 140), 14, true)
end

-- Satelites: disco cinza com o nome.
for i, s in ipairs(Blueprint.Satelites) do
	local disco = Instance.new("Frame")
	disco.AnchorPoint = Vector2.new(0.5, 0.5)
	disco.Position = UDim2.fromOffset(px(s.Z), py(s.X))
	disco.Size = UDim2.fromOffset(s.Raio * 2 * ESCALA, s.Raio * 2 * ESCALA)
	disco.BackgroundColor3 = Color3.fromRGB(120, 126, 140)
	disco.BackgroundTransparency = 0.55
	disco.BorderSizePixel = 0
	disco.Parent = fundo
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0.5, 0)
	canto.Parent = disco
	texto(fundo, "S" .. i, px(s.Z) - 8, py(s.X) - 8, 30, 18, Color3.fromRGB(200, 206, 220), 12, true)
end

-- Estacoes, casas, cristais, jazidas e obeliscos.
local rotulos = 0
for _, p in ipairs(Blueprint.Pontos) do
	if p.Tipo ~= "ponte" then
		local cor = Blueprint.Cor(p.Tipo)
		local marcador = Instance.new("Frame")
		marcador.AnchorPoint = Vector2.new(0.5, 0.5)
		marcador.Position = UDim2.fromOffset(px(p.Z), py(p.X))
		marcador.BorderSizePixel = 0
		marcador.Parent = fundo
		if p.Tipo == "cristal" then
			marcador.Size = UDim2.fromOffset(7, 7)
			marcador.BackgroundColor3 = Config.Zonas[Blueprint.ZonaDe(p)].Cor
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = marcador
		elseif p.Tipo == "obelisco" then
			marcador.Size = UDim2.fromOffset(10, 10)
			marcador.BackgroundColor3 = cor
			marcador.Rotation = 45
		elseif p.Tipo == "jazida" then
			marcador.Size = UDim2.fromOffset(12, 12)
			marcador.BackgroundColor3 = cor
			marcador.Rotation = 30
			texto(fundo, p.Nome, px(p.Z) + 8, py(p.X) - 8, 110, 18, cor, 12, true)
		else
			marcador.Size = UDim2.fromOffset(14, 14)
			marcador.BackgroundColor3 = cor
			marcador.BorderSizePixel = 1
			marcador.BorderColor3 = Color3.new(0, 0, 0)
			-- Rotulos alternam acima/abaixo para nao se sobreporem.
			rotulos += 1
			local acima = rotulos % 2 == 0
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

-- Rodape: validacao + resumo do modulo.
local valido, conflitos = Blueprint.Validar()
local linhas = Blueprint.Resumo()
local resumo = string.format(
	"[PLANTA %s] %d pontos · %s",
	if valido then "OK" else "FALHOU",
	#Blueprint.Pontos,
	table.concat(linhas, " · ")
)
local rodape = texto(
	fundo,
	resumo,
	28,
	ALTURA - 64,
	1440,
	40,
	if valido then Color3.fromRGB(120, 235, 160) else Color3.fromRGB(255, 120, 120),
	15,
	true
)
rodape.TextXAlignment = Enum.TextXAlignment.Left
rodape.TextWrapped = true

print("[PLANTA OK] pontos=" .. #Blueprint.Pontos .. " validar=" .. tostring(valido))
print("[RESUMO] " .. table.concat(linhas, " | "))
if #conflitos > 0 then
	print("[CONFLITOS] " .. table.concat(conflitos, " | "))
else
	print("[CONFLITOS] nenhum")
end
