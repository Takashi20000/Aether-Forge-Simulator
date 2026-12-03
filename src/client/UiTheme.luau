--!strict
-- Tema visual glossy RPG: cores, gradientes e animações reutilizáveis da UI.
local TweenService = game:GetService("TweenService")

local UiTheme = {
	Fundo = Color3.fromRGB(18, 22, 32),
	Cartao = Color3.fromRGB(28, 34, 48),
	Dourado = Color3.fromRGB(255, 205, 90),
	Ciano = Color3.fromRGB(100, 225, 255),
	Roxo = Color3.fromRGB(190, 120, 255),
	Verde = Color3.fromRGB(110, 230, 150),
	Vermelho = Color3.fromRGB(255, 100, 100),
	Texto = Color3.new(1, 1, 1),
	Titulo = Enum.Font.FredokaOne,
	Corpo = Enum.Font.Gotham,
}

-- Aplica sombra, gradiente e borda a um botão ou painel.
function UiTheme.glossy(objeto: GuiObject, cor: Color3): UIStroke
	local sombra = Instance.new("Frame")
	sombra.Size = UDim2.new(1, 0, 1, 0)
	sombra.Position = UDim2.new(0, 4, 0, 4)
	sombra.BackgroundColor3 = Color3.new(0, 0, 0)
	sombra.BackgroundTransparency = 0.5
	sombra.Parent = objeto
	local gradiente = Instance.new("UIGradient")
	gradiente.Color = ColorSequence.new(Color3.new(1, 1, 1), cor)
	gradiente.Parent = objeto
	local borda = Instance.new("UIStroke")
	borda.Color = cor
	borda.Thickness = 2.5
	borda.Parent = objeto
	return borda
end

-- Anima hover e clique do botão.
function UiTheme.animar(botao: GuiButton)
	local original = botao.Size
	botao.MouseEnter:Connect(function()
		-- Back/Out: o botão "salta" um pouco ao entrar, dando peso de botão físico.
		TweenService:Create(botao, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.new(
				original.X.Scale * 1.06,
				original.X.Offset * 1.06,
				original.Y.Scale * 1.06,
				original.Y.Offset * 1.06
			),
		}):Play()
	end)
	botao.MouseLeave:Connect(function()
		-- Quart/Out: volta rápida e sem quique, para não parecer travada.
		TweenService:Create(botao, TweenInfo.new(0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = original,
		}):Play()
	end)
end

-- Formata números grandes como 12.5K / 1.4M / 2.4T (até ~2 decimais).
local SUFIXOS = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

function UiTheme.numero(valor: number): string
	if valor ~= valor then
		return "0"
	end
	if valor == math.huge then
		return "∞"
	end
	local sinal = if valor < 0 then "-" else ""
	local n = math.abs(valor)
	local i = 0
	-- Cada degrau divide por 1000 até caber em 3 dígitos ou esgotar os sufixos.
	while n >= 1000 and i < #SUFIXOS - 1 do
		n /= 1000
		i += 1
	end
	if i == 0 then
		return sinal .. tostring(math.floor(n))
	end
	-- 2 decimais quando < 10, 1 quando < 100: mantém a pílula curta.
	local casas = if n < 10 then 2 elseif n < 100 then 1 else 0
	local texto = string.format("%." .. casas .. "f", n)
	-- Remove zeros à direita ("1.50" vira "1.5", "12.0" vira "12").
	if casas > 0 then
		texto = string.gsub(texto, "0+$", "")
		texto = string.gsub(texto, "%.$", "")
	end
	return sinal .. texto .. SUFIXOS[i + 1]
end

return UiTheme
