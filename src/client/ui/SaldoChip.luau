--!strict
-- Chip compacto de saldo exibido no topo de cada modal: Ouro, Gemas e Mochila.
-- Atualiza em tempo real via SaldoChip.atualizarTodos(estado) chamado pelo HUD.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiTheme = require(script.Parent.Parent.UiTheme)
local HudLayout = require(ReplicatedStorage.Shared.HudLayout)

local SaldoChip = {}

local ALTURA = 34
local LARGURA_PADRAO = 208

local chips: { Frame } = {}

-- Cria uma coluna do chip com rótulo pequeno e valor em destaque.
local function criarColuna(
	pai: Frame,
	nome: string,
	rotulo: string,
	x: number,
	largura: number,
	corValor: Color3,
	z: number
)
	local coluna = Instance.new("Frame")
	coluna.Name = "Coluna" .. nome
	coluna.BackgroundTransparency = 1
	coluna.BorderSizePixel = 0
	coluna.Position = UDim2.new(0, x, 0, 0)
	coluna.Size = UDim2.new(0, largura, 1, 0)
	coluna.ZIndex = z
	coluna.Parent = pai

	local titulo = Instance.new("TextLabel")
	titulo.Name = "Rotulo"
	titulo.BackgroundTransparency = 1
	titulo.Position = UDim2.new(0, 0, 0, 1)
	titulo.Size = UDim2.new(1, 0, 0, 14)
	titulo.Font = UiTheme.CorpoBold
	titulo.Text = rotulo
	-- Piso de tipografia do projeto: 12 px (auditar_projeto.py).
	titulo.TextSize = 12
	titulo.TextColor3 = Color3.fromRGB(176, 188, 208)
	titulo.TextXAlignment = Enum.TextXAlignment.Center
	titulo.TextYAlignment = Enum.TextYAlignment.Center
	titulo.TextStrokeTransparency = 0.4
	titulo.ZIndex = z + 1
	titulo.Parent = coluna

	local valor = Instance.new("TextLabel")
	valor.Name = "Valor"
	valor.BackgroundTransparency = 1
	valor.Position = UDim2.new(0, 0, 0, 15)
	valor.Size = UDim2.new(1, 0, 0, 18)
	valor.Font = UiTheme.CorpoBold
	valor.Text = "0"
	valor.TextSize = 13
	valor.TextColor3 = corValor
	valor.TextXAlignment = Enum.TextXAlignment.Center
	valor.TextYAlignment = Enum.TextYAlignment.Center
	valor.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	valor.TextStrokeTransparency = 0.2
	valor.TextTruncate = Enum.TextTruncate.AtEnd
	valor.ZIndex = z + 1
	valor.Parent = coluna
end

-- Monta o chip dentro do pai (ou devolve o já existente quando pedido).
function SaldoChip.criar(pai: Instance, posicao: UDim2?, zIndice: number?, largura: number?): Frame
	local z = zIndice or 30
	local w = largura or LARGURA_PADRAO
	local chip = Instance.new("Frame")
	chip.Name = "ChipSaldo"
	chip.AnchorPoint = Vector2.new(1, 0)
	chip.Position = posicao or UDim2.new(1, -72, 0, 10)
	chip.Size = UDim2.fromOffset(w, ALTURA)
	chip.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	chip.BackgroundTransparency = 0.08
	chip.BorderSizePixel = 0
	chip.ZIndex = z
	chip:SetAttribute("Largura", w)
	chip.Parent = pai

	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 10)
	canto.Parent = chip

	local borda = Instance.new("UIStroke")
	borda.Name = "Borda"
	borda.Color = Color3.fromRGB(100, 130, 180)
	borda.Thickness = 1
	borda.Transparency = 0.3
	borda.Parent = chip

	local colunaLargura = (w - 8) / 3
	criarColuna(chip, "Ouro", "OURO", 4, colunaLargura, UiTheme.Dourado, z)
	criarColuna(chip, "Gemas", "GEMAS", 4 + colunaLargura, colunaLargura, UiTheme.Ciano, z)
	criarColuna(chip, "Mochila", "MOCHILA", 4 + colunaLargura * 2, colunaLargura, UiTheme.Verde, z)

	table.insert(chips, chip)
	return chip
end

-- Reaproveita o ChipSaldo existente no pai; evita duplicar ao reabrir janelas.
function SaldoChip.garantir(pai: Instance, posicao: UDim2?, zIndice: number?, largura: number?): Frame
	local existente = pai:FindFirstChild("ChipSaldo")
	if existente and existente:IsA("Frame") then
		if posicao then
			existente.Position = posicao
		end
		if zIndice then
			existente.ZIndex = zIndice
			for _, filho in ipairs(existente:GetDescendants()) do
				if filho:IsA("GuiObject") then
					filho.ZIndex = zIndice + 1
				end
			end
		end
		local jaRegistrado = false
		for _, chip in ipairs(chips) do
			if chip == existente then
				jaRegistrado = true
				break
			end
		end
		if not jaRegistrado then
			table.insert(chips, existente)
		end
		return existente
	end
	return SaldoChip.criar(pai, posicao, zIndice, largura)
end

-- Atualiza os três valores do chip; mochila fica vermelha a partir de 90%.
function SaldoChip.atualizar(chip: Frame, d: { [string]: any }?)
	if not chip or not chip.Parent then
		return
	end
	local ouro = if d then tonumber(d.Ouro) or 0 else 0
	local gemas = if d then tonumber(d.Gemas) or 0 else 0
	local capacidade = if d then math.max(1, tonumber(d.Capacidade) or 1) else 1
	local fragmentos = if d then math.clamp(tonumber(d.Fragmentos) or 0, 0, capacidade) else 0
	local estado = HudLayout.estadoMochila(fragmentos, capacidade)
	local corMochila = Color3.fromRGB(estado.cor[1], estado.cor[2], estado.cor[3])

	local colunaOuro = chip:FindFirstChild("ColunaOuro")
	local colunaGemas = chip:FindFirstChild("ColunaGemas")
	local colunaMochila = chip:FindFirstChild("ColunaMochila")
	local valorOuro = colunaOuro and colunaOuro:FindFirstChild("Valor")
	local valorGemas = colunaGemas and colunaGemas:FindFirstChild("Valor")
	local valorMochila = colunaMochila and colunaMochila:FindFirstChild("Valor")
	if valorOuro and valorOuro:IsA("TextLabel") then
		valorOuro.Text = UiTheme.numero(ouro)
	end
	if valorGemas and valorGemas:IsA("TextLabel") then
		valorGemas.Text = UiTheme.numero(gemas)
	end
	if valorMochila and valorMochila:IsA("TextLabel") then
		valorMochila.Text = UiTheme.numero(fragmentos) .. "/" .. UiTheme.numero(capacidade)
		valorMochila.TextColor3 = corMochila
	end
	local borda = chip:FindFirstChild("Borda")
	if borda and borda:IsA("UIStroke") then
		borda.Color = Color3.fromRGB(estado.corBorda[1], estado.corBorda[2], estado.corBorda[3])
		borda.Thickness = if estado.alerta then 2 else 1
		borda.Transparency = if estado.alerta then 0.05 elseif estado.nivel == "atencao" then 0.15 else 0.3
	end
end

-- Atualiza todos os chips vivos de uma vez (HUD chama a cada estado novo).
function SaldoChip.atualizarTodos(d: { [string]: any }?)
	for i = #chips, 1, -1 do
		local chip = chips[i]
		if chip.Parent then
			SaldoChip.atualizar(chip, d)
		else
			table.remove(chips, i)
		end
	end
end

return SaldoChip
