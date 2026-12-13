--!strict
-- Badge do buff "Éter Instável": tempo restante e multiplicador do evento da Z2.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local IconeTexto = require(script.Parent.Parent.ui.IconeTexto)

local EterController = {}

local jogador = Players.LocalPlayer
local painel: Frame? = nil
local barra: Frame? = nil
local contagem: TextLabel? = nil
local subtitulo: TextLabel? = nil
local fim = 0
local duracao = 1
local ultimoSegundo = -1

-- Monta a UI uma única vez; fica no canto inferior esquerdo, longe da hotbar.
local function garantirPainel(): Frame
	if painel and painel.Parent then
		return painel
	end

	local playerGui = jogador:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "AetherEter"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 3
	gui.Parent = playerGui

	local frame = Instance.new("Frame")
	frame.Name = "BadgeEter"
	frame.AnchorPoint = Vector2.new(0, 1)
	frame.Position = UDim2.new(0, 16, 1, -104)
	frame.Size = UDim2.new(0, 296, 0, 56)
	frame.BackgroundColor3 = Color3.fromRGB(16, 24, 34)
	frame.BackgroundTransparency = 0.12
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = gui

	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 12)
	canto.Parent = frame

	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(96, 242, 212)
	borda.Thickness = 2
	borda.Transparency = 0.15
	borda.Parent = frame

	local titulo = Instance.new("TextLabel")
	titulo.Name = "Titulo"
	titulo.BackgroundTransparency = 1
	titulo.Position = UDim2.new(0, 14, 0, 6)
	titulo.Size = UDim2.new(1, -28, 0, 18)
	titulo.Font = Enum.Font.GothamBold
	titulo.Text = "💠 ÉTER INSTÁVEL"
	titulo.TextColor3 = Color3.fromRGB(180, 255, 236)
	titulo.TextSize = 15
	titulo.TextXAlignment = Enum.TextXAlignment.Left
	titulo.Parent = frame

	local tempo = Instance.new("TextLabel")
	tempo.Name = "Contagem"
	tempo.AnchorPoint = Vector2.new(1, 0)
	tempo.BackgroundTransparency = 1
	tempo.Position = UDim2.new(1, -14, 0, 6)
	tempo.Size = UDim2.new(0, 48, 0, 18)
	tempo.Font = Enum.Font.GothamBold
	tempo.Text = "0s"
	tempo.TextColor3 = Color3.fromRGB(255, 255, 255)
	tempo.TextSize = 15
	tempo.TextXAlignment = Enum.TextXAlignment.Right
	tempo.Parent = frame

	local descricao = Instance.new("TextLabel")
	descricao.Name = "Subtitulo"
	descricao.BackgroundTransparency = 1
	descricao.Position = UDim2.new(0, 14, 0, 24)
	descricao.Size = UDim2.new(1, -28, 0, 14)
	descricao.Font = Enum.Font.Gotham
	descricao.Text = "Dano de extração x1,5"
	descricao.TextColor3 = Color3.fromRGB(196, 226, 236)
	descricao.TextSize = 12
	descricao.TextXAlignment = Enum.TextXAlignment.Left
	descricao.Parent = frame

	local fundoBarra = Instance.new("Frame")
	fundoBarra.Name = "BarraFundo"
	fundoBarra.Position = UDim2.new(0, 14, 1, -12)
	fundoBarra.Size = UDim2.new(1, -28, 0, 5)
	fundoBarra.BackgroundColor3 = Color3.fromRGB(8, 12, 18)
	fundoBarra.BorderSizePixel = 0
	fundoBarra.ClipsDescendants = true
	fundoBarra.Parent = frame

	local cantoBarra = Instance.new("UICorner")
	cantoBarra.CornerRadius = UDim.new(1, 0)
	cantoBarra.Parent = fundoBarra

	local fill = Instance.new("Frame")
	fill.Name = "BarraFill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(96, 242, 212)
	fill.BorderSizePixel = 0
	fill.Parent = fundoBarra

	painel = frame
	barra = fill
	contagem = tempo
	subtitulo = descricao
	-- Título com emoji vira ImageLabel do IconsConfig.
	IconeTexto.aplicar(gui)

	return frame
end

-- Recebe o evento do servidor e reinicia a contagem local.
function EterController.ativar(carga: any)
	if type(carga) ~= "table" then
		return
	end
	local dur = tonumber(carga.Duracao) or 45
	local mult = tonumber(carga.Multiplicador) or 1.5
	duracao = math.max(1, dur)
	fim = os.clock() + duracao
	ultimoSegundo = -1

	local frame = garantirPainel()
	frame.Visible = true
	if subtitulo then
		subtitulo.Text = "Dano de extração x" .. string.gsub(string.format("%.1f", mult), "%.", ",")
	end
	if barra then
		barra.Size = UDim2.fromScale(1, 1)
	end
end

function EterController.iniciar()
	RunService.RenderStepped:Connect(function()
		if not painel or not painel.Visible then
			return
		end
		local restante = fim - os.clock()
		if restante <= 0 then
			painel.Visible = false
			return
		end
		if barra then
			barra.Size = UDim2.fromScale(math.clamp(restante / duracao, 0, 1), 1)
		end
		local segundo = math.ceil(restante)
		if segundo ~= ultimoSegundo then
			ultimoSegundo = segundo
			if contagem then
				contagem.Text = segundo .. "s"
			end
		end
	end)
end

return EterController
