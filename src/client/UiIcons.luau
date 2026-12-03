--!strict
-- Ícones gráficos em camadas, sem depender de assets externos.
local UiTheme = require(script.Parent.UiTheme)

local UiIcons = {}

local function base(pai: Instance, nome: string, cor: Color3, x: number, y: number, tamanho: number): Frame
	local f = Instance.new("Frame")
	f.Name, f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel, f.Parent =
		nome, UDim2.new(0, tamanho, 0, tamanho), UDim2.new(0, x, 0, y), cor, 0, pai
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), cor)
	g.Parent = f
	return f
end

function UiIcons.ouro(pai: Instance, x: number, y: number): Frame
	local f = base(pai, "IconeOuro", UiTheme.Dourado, x, y, 28)
	local brilho = base(f, "Brilho", Color3.new(1, 1, 1), 4, 4, 8)
	brilho.BackgroundTransparency = 0.4
	return f
end

function UiIcons.gemas(pai: Instance, x: number, y: number): Frame
	local f = base(pai, "IconeGemas", UiTheme.Ciano, x, y, 28)
	f.Rotation = 45
	return f
end

function UiIcons.fragmentos(pai: Instance, x: number, y: number): Frame
	local f = base(pai, "IconeFragmentos", UiTheme.Roxo, x, y, 28)
	f.Rotation = 30
	return f
end

function UiIcons.xp(pai: Instance, x: number, y: number): Frame
	return base(pai, "IconeXP", UiTheme.Verde, x, y, 28)
end

function UiIcons.pets(pai: Instance, x: number, y: number): Frame
	return base(pai, "IconePets", UiTheme.Roxo, x, y, 28)
end

function UiIcons.gear(pai: Instance, x: number, y: number): Frame
	return base(pai, "IconeGear", UiTheme.Ciano, x, y, 28)
end

function UiIcons.rebirth(pai: Instance, x: number, y: number): Frame
	return base(pai, "IconeRebirth", UiTheme.Dourado, x, y, 28)
end

function UiIcons.missoes(pai: Instance, x: number, y: number): Frame
	return base(pai, "IconeMissoes", UiTheme.Verde, x, y, 28)
end

function UiIcons.presentes(pai: Instance, x: number, y: number): Frame
	return base(pai, "IconePresentes", UiTheme.Vermelho, x, y, 28)
end

function UiIcons.loja(pai: Instance, x: number, y: number): Frame
	return base(pai, "IconeLoja", UiTheme.Dourado, x, y, 28)
end

return UiIcons
