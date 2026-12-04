--!strict
-- Banner de alerta no topo-centro: uma única superfície reutilizada para todo bloqueio.
local TweenService = game:GetService("TweenService")
local UiTheme = require(script.Parent.Parent.UiTheme)

local AlertPopupController = {}

-- Constantes de layout: alvo final e ponto de partida da animação de entrada.
local NOME = "AlertaPopup"
local Y_ALVO = 154
local Y_FORA = -60
-- Largura elástica: 480 px a menos que a tela, mas presa pelo UISizeConstraint.
local LARGURA = UDim2.new(1, -480, 0, 44)

-- Versão e tweens: cada mensagem invalida a animação anterior.
local versao = 0
local entrada: Tween? = nil
local saida: Tween? = nil
-- Frame criado uma vez; mostrar/limpar sempre falam com esta instância.
local atual: Frame? = nil

-- Ícone de cada tipo de alerta.
local ICONES: { [string]: string } = {
	erro = "⚠️",
	aviso = "ℹ️",
	sucesso = "✅",
}

-- Cor da borda e do ícone por tipo; cai no dourado quando o tipo é desconhecido.
local function corDoTipo(tipo: string): Color3
	if tipo == "erro" then
		return UiTheme.Vermelho or Color3.fromRGB(255, 96, 96)
	elseif tipo == "sucesso" then
		return UiTheme.Verde
	end
	return UiTheme.Dourado
end

-- Deduz o tipo pelo texto quando o chamador não informa explicitamente.
local function inferir(texto: string): string
	local minusculo = string.lower(texto)
	-- Bloqueios: preço, falta de recurso, mochila/noites cheias.
	for _, chave in ipairs({ "requer", "faltam", "bloquead", "cheia", "apenas" }) do
		if string.find(minusculo, chave, 1, true) then
			return "erro"
		end
	end
	-- Conquistas: nível novo, rebirth e recompensas com "+".
	for _, chave in ipairs({ "nível", "nivel", "rebirth" }) do
		if string.sub(minusculo, 1, #chave) == chave then
			return "sucesso"
		end
	end
	if string.sub(minusculo, 1, 1) == "+" then
		return "sucesso"
	end
	return "aviso"
end

-- Monta o banner uma única vez: chamadas seguintes só reaproveitam o frame.
function AlertPopupController.criar(parent: Instance): ()
	local existente = parent:FindFirstChild(NOME)
	if existente and existente:IsA("Frame") then
		atual = existente
		return
	end

	local frame = Instance.new("Frame")
	frame.Name = NOME
	-- Topo-centro: desliza de Y_FORA até Y_ALVO, sem tocar a PlayerList.
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, Y_FORA)
	frame.Size = LARGURA
	frame.BackgroundColor3 = UiTheme.Fundo
	frame.BackgroundTransparency = 0.06
	frame.BorderSizePixel = 0
	-- Acima das janelas (10) e abaixo do ✕ delas (12).
	frame.ZIndex = 11
	frame.Visible = false
	frame.Parent = parent
	-- Piso e teto de largura: nunca vaza em telas estreitas nem se estica demais.
	local limite = Instance.new("UISizeConstraint")
	limite.MinSize = Vector2.new(240, 44)
	limite.MaxSize = Vector2.new(620, 44)
	limite.Parent = frame
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 10)
	canto.Parent = frame
	local borda = Instance.new("UIStroke")
	borda.Name = "Borda"
	borda.Color = UiTheme.Dourado
	borda.Thickness = 2
	borda.Transparency = 0.1
	borda.Parent = frame

	-- Ícone à esquerda: muda junto com o tipo da mensagem.
	local icone = Instance.new("TextLabel")
	icone.Name = "Icone"
	icone.Size = UDim2.new(0, 26, 0, 26)
	icone.Position = UDim2.new(0, 10, 0.5, -13)
	icone.BackgroundTransparency = 1
	icone.Text = ICONES.aviso
	icone.TextColor3 = UiTheme.Dourado
	icone.TextScaled = true
	icone.Font = Enum.Font.GothamBold
	icone.ZIndex = 12
	icone.Parent = frame
	local limiteIcone = Instance.new("UITextSizeConstraint")
	limiteIcone.MinTextSize = 12
	limiteIcone.MaxTextSize = 22
	limiteIcone.Parent = icone

	-- Texto: GothamBold com contorno, uma linha e reticências no fim.
	local textoLabel = Instance.new("TextLabel")
	textoLabel.Name = "Texto"
	textoLabel.Size = UDim2.new(1, -58, 1, 0)
	textoLabel.Position = UDim2.new(0, 46, 0, 0)
	textoLabel.BackgroundTransparency = 1
	textoLabel.Text = ""
	textoLabel.TextColor3 = UiTheme.Texto
	textoLabel.TextScaled = true
	textoLabel.TextStrokeTransparency = 0.35
	textoLabel.Font = Enum.Font.GothamBold
	textoLabel.TextXAlignment = Enum.TextXAlignment.Left
	textoLabel.TextWrapped = false
	textoLabel.TextTruncate = Enum.TextTruncate.AtEnd
	textoLabel.ZIndex = 12
	textoLabel.Parent = frame
	local limiteTexto = Instance.new("UITextSizeConstraint")
	limiteTexto.MinTextSize = 11
	limiteTexto.MaxTextSize = 18
	limiteTexto.Parent = textoLabel

	atual = frame
end

-- Mostra (ou reinicia) o banner: nada empilha, no máximo um fica visível.
function AlertPopupController.mostrar(texto: string, tipo: string?)
	local frame = atual
	if not frame or not frame.Parent then
		return
	end
	local etiqueta = frame:FindFirstChild("Texto")
	local icone = frame:FindFirstChild("Icone")
	local borda = frame:FindFirstChild("Borda")
	if not (etiqueta and etiqueta:IsA("TextLabel") and icone and icone:IsA("TextLabel")) then
		return
	end
	-- Texto sem conteúdo real apenas limpa o banner.
	if not string.match(texto, "%S") then
		AlertPopupController.limpar()
		return
	end

	local tipoFinal: string
	if tipo == "erro" or tipo == "aviso" or tipo == "sucesso" then
		tipoFinal = tipo
	else
		tipoFinal = inferir(texto)
	end
	local cor = corDoTipo(tipoFinal)
	if borda and borda:IsA("UIStroke") then
		borda.Color = cor
	end
	icone.Text = ICONES[tipoFinal] or ICONES.aviso
	icone.TextColor3 = cor
	etiqueta.Text = texto

	-- Token de versão: a mensagem nova cancela a saída da anterior.
	versao += 1
	local v = versao
	-- Cópia local: upvalue não é estreitado pelo `if`, mas o local é.
	local entradaAtual = entrada
	if entradaAtual then
		entradaAtual:Cancel()
	end
	local saidaAtual = saida
	if saidaAtual then
		saidaAtual:Cancel()
	end

	frame.Visible = true
	frame.Position = UDim2.new(0.5, 0, 0, Y_FORA)
	frame.BackgroundTransparency = 0.3
	etiqueta.TextTransparency = 1
	icone.TextTransparency = 1
	local entradaTween =
		TweenService:Create(frame, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 0, Y_ALVO),
			BackgroundTransparency = 0.06,
		})
	entrada = entradaTween
	entradaTween:Play()
	TweenService:Create(etiqueta, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
	TweenService:Create(icone, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()

	-- Fica 3 s e sai em 0,22 s; a versão impede uma saída atrasada de matar a nova.
	task.delay(0.28 + 3, function()
		if v ~= versao or not frame.Parent then
			return
		end
		local saidaTween =
			TweenService:Create(frame, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, 0, 0, Y_FORA),
				BackgroundTransparency = 0.4,
			})
		saida = saidaTween
		saidaTween:Play()
		saidaTween.Completed:Once(function()
			if v == versao then
				frame.Visible = false
			end
		end)
	end)
end

-- Esconde na hora, sem esperar o cronômetro da mensagem atual.
function AlertPopupController.limpar(): ()
	versao += 1
	local entradaAtual = entrada
	if entradaAtual then
		entradaAtual:Cancel()
	end
	local saidaAtual = saida
	if saidaAtual then
		saidaAtual:Cancel()
	end
	local frame = atual
	if not frame then
		return
	end
	frame.Visible = false
	local etiqueta = frame:FindFirstChild("Texto")
	if etiqueta and etiqueta:IsA("TextLabel") then
		etiqueta.Text = ""
	end
end

return AlertPopupController
