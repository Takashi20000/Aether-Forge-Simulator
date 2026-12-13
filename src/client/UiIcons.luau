--!strict
-- Ícones da HUD: usa o ImageLabel oficial do IconsConfig quando o PNG já subiu
-- para a nuvem; enquanto a chave está vazia, desenha o ícone em camadas antigo.
-- Nenhum caminho fica em branco: a HUD nunca quebra por falta de asset.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiTheme = require(script.Parent.UiTheme)
local IconsConfig = require(ReplicatedStorage.Shared.config.IconsConfig)

local UiIcons = {}

-- Tamanho padrão dos ícones de recurso (igual ao desenho antigo).
local TAMANHO = 28

-- ImageLabel: quadrado, sem fundo e sem borda, alinhado ao canto pedido.
local function imagem(pai: Instance, nome: string, chave: string, x: number, y: number): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = nome
	img.Size = UDim2.new(0, TAMANHO, 0, TAMANHO)
	img.Position = UDim2.new(0, x, 0, y)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.Image = IconsConfig.url(chave)
	img.ScaleType = Enum.ScaleType.Fit
	img.Parent = pai
	return img
end

-- Fallback: quadrado com gradiente, base de todos os desenhos em camadas.
local function base(pai: Instance, nome: string, cor: Color3, x: number, y: number, tamanho: number): Frame
	local f = Instance.new("Frame")
	f.Name, f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel, f.Parent =
		nome, UDim2.new(0, tamanho, 0, tamanho), UDim2.new(0, x, 0, y), cor, 0, pai
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), cor)
	g.Parent = f
	return f
end

-- Tenta o asset real; se ainda não existe, executa o desenho local.
local function escolher(
	pai: Instance,
	nome: string,
	chave: string,
	x: number,
	y: number,
	desenho: () -> Frame
): GuiObject
	if IconsConfig.url(chave) ~= "" then
		return imagem(pai, nome, chave, x, y)
	end
	return desenho()
end

function UiIcons.ouro(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconeOuro", "Ouro", x, y, function(): Frame
		local f = base(pai, "IconeOuro", UiTheme.Dourado, x, y, TAMANHO)
		local brilho = base(f, "Brilho", Color3.new(1, 1, 1), 4, 4, 8)
		brilho.BackgroundTransparency = 0.4
		return f
	end)
end

function UiIcons.gemas(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconeGemas", "Gemas", x, y, function(): Frame
		local f = base(pai, "IconeGemas", UiTheme.Ciano, x, y, TAMANHO)
		f.Rotation = 45
		return f
	end)
end

function UiIcons.fragmentos(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconeFragmentos", "Fragmentos", x, y, function(): Frame
		local f = base(pai, "IconeFragmentos", UiTheme.Roxo, x, y, TAMANHO)
		f.Rotation = 30
		return f
	end)
end

function UiIcons.xp(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconeXP", "XP", x, y, function(): Frame
		return base(pai, "IconeXP", UiTheme.Verde, x, y, TAMANHO)
	end)
end

-- Pets usa a arte do atalho de Pets: é o mesmo desenho de pata.
function UiIcons.pets(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconePets", "BtnPets", x, y, function(): Frame
		return base(pai, "IconePets", UiTheme.Roxo, x, y, TAMANHO)
	end)
end

-- Gear usa a arte do primeiro extrator: picareta de ferro.
function UiIcons.gear(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconeGear", "GearNormal", x, y, function(): Frame
		return base(pai, "IconeGear", UiTheme.Ciano, x, y, TAMANHO)
	end)
end

function UiIcons.rebirth(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconeRebirth", "Rebirth", x, y, function(): Frame
		return base(pai, "IconeRebirth", UiTheme.Dourado, x, y, TAMANHO)
	end)
end

function UiIcons.missoes(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconeMissoes", "Missoes", x, y, function(): Frame
		return base(pai, "IconeMissoes", UiTheme.Verde, x, y, TAMANHO)
	end)
end

function UiIcons.presentes(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconePresentes", "Presentes", x, y, function(): Frame
		return base(pai, "IconePresentes", UiTheme.Vermelho, x, y, TAMANHO)
	end)
end

function UiIcons.loja(pai: Instance, x: number, y: number): GuiObject
	return escolher(pai, "IconeLoja", "Loja", x, y, function(): Frame
		return base(pai, "IconeLoja", UiTheme.Dourado, x, y, TAMANHO)
	end)
end

return UiIcons
