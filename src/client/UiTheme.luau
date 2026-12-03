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
		TweenService:Create(botao, TweenInfo.new(0.15), {
			Size = UDim2.new(
				original.X.Scale * 1.06,
				original.X.Offset * 1.06,
				original.Y.Scale * 1.06,
				original.Y.Offset * 1.06
			),
		}):Play()
	end)
	botao.MouseLeave:Connect(function()
		TweenService:Create(botao, TweenInfo.new(0.15), { Size = original }):Play()
	end)
end

-- Formata números grandes como 12.5K / 1.4M.
function UiTheme.numero(valor: number): string
	if valor >= 1000000 then
		return string.format("%.1fM", valor / 1000000)
	end
	if valor >= 1000 then
		return string.format("%.1fK", valor / 1000)
	end
	return tostring(math.floor(valor))
end

return UiTheme
