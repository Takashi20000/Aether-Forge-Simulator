--!strict
-- Banner de alerta no topo-centro: uma única superfície reutilizada para todo bloqueio.
local TweenService = game:GetService("TweenService")
local UiTheme = require(script.Parent.Parent.UiTheme)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local IconsConfig = require(ReplicatedStorage.Shared.config.IconsConfig)

local AlertPopupController = {}

-- Constantes de layout: alvo final e ponto de partida da animação de entrada.
local NOME = "AlertaPopup"
-- A pilha do topo (BarraTopo -> Anuncio -> Guia -> Chips) termina em ~178 px;
-- o Hud reposiciona este alvo com AlertPopupController.definirY quando muda.
local Y_ALVO = 180
local Y_FORA = -60
-- Largura elástica: faixa central abaixo da pilha do topo, presa pelo UISizeConstraint.
local LARGURA = UDim2.new(0, 380, 0, 46)
-- Alvo dinâmico: a última linha da pilha de topo define onde o alerta para.
local yAlvo = Y_ALVO

-- Versão e tweens: cada mensagem invalida a animação anterior.
local versao = 0
local entrada: Tween? = nil
local saida: Tween? = nil
-- Frame criado uma vez; mostrar/limpar sempre falam com esta instância.
local atual: Frame? = nil

-- Ícone de cada tipo de alerta.
local ICONES: { [string]: string } = {
	erro = "AlertaAviso",
	aviso = "AlertaInfo",
	sucesso = "AlertaOk",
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
	-- Topo-centro: desliza de Y_FORA até Y_ALVO, longe da PlayerList e do cluster direito.
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, Y_FORA)
	frame.Size = LARGURA
	frame.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	frame.BackgroundTransparency = 0.04
	frame.BorderSizePixel = 0
	-- Acima das janelas (10) e abaixo do ✕ delas (12).
	frame.ZIndex = 11
	frame.Visible = false
	frame.Parent = parent
	-- Piso e teto de largura/altura: nunca vaza em telas estreitas nem se estica demais.
	local limite = Instance.new("UISizeConstraint")
	limite.MinSize = Vector2.new(240, 42)
	limite.MaxSize = Vector2.new(440, 64)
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
	local icone = Instance.new("ImageLabel")
	icone.Name = "Icone"
	icone.Size = UDim2.new(0, 24, 0, 24)
	icone.Position = UDim2.new(0, 12, 0.5, -12)
	icone.BackgroundTransparency = 1
	icone.Image = IconsConfig.url(ICONES.aviso)
	icone.ZIndex = 12
	icone.Parent = frame

	-- Texto: GothamBold em até duas linhas, sem reticências e com respiro do ícone.
	local textoLabel = Instance.new("TextLabel")
	textoLabel.Name = "Texto"
	textoLabel.Size = UDim2.new(1, -58, 1, -6)
	textoLabel.Position = UDim2.new(0, 46, 0, 3)
	textoLabel.BackgroundTransparency = 1
	textoLabel.Text = ""
	textoLabel.TextColor3 = UiTheme.Texto
	textoLabel.TextScaled = false
	textoLabel.TextSize = 16
	textoLabel.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	textoLabel.TextStrokeTransparency = 0.15
	textoLabel:SetAttribute("Contorno", true)
	textoLabel.Font = Enum.Font.GothamBold
	textoLabel.TextXAlignment = Enum.TextXAlignment.Left
	textoLabel.TextYAlignment = Enum.TextYAlignment.Center
	textoLabel.TextWrapped = true
	textoLabel.TextTruncate = Enum.TextTruncate.None
	textoLabel.ZIndex = 12
	textoLabel.Parent = frame

	atual = frame
end

-- Mostra (ou reinicia) o banner: nada empilha, no máximo um fica visível.
-- Mostra (ou reinicia) o banner: nada empilha, no maximo um visivel.
function AlertPopupController.mostrar(texto: string, tipo: string?)
	local frame = atual
	if not frame or not frame.Parent then
		return
	end
	local etiqueta = frame:FindFirstChild("Texto")
	local icone = frame:FindFirstChild("Icone")
	local borda = frame:FindFirstChild("Borda")
	if not (etiqueta and etiqueta:IsA("TextLabel") and icone and icone:IsA("ImageLabel")) then
		return
	end
	-- Texto sem conteudo real apenas limpa o banner.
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
	icone.Image = IconsConfig.url(ICONES[tipoFinal] or ICONES.aviso)
	etiqueta.Text = texto

	-- Token de versao: mensagem nova cancela qualquer tween/saida anterior.
	versao += 1
	local v = versao
	local entradaAtual = entrada
	if entradaAtual then
		entradaAtual:Cancel()
		entrada = nil
	end
	local saidaAtual = saida
	if saidaAtual then
		saidaAtual:Cancel()
		saida = nil
	end
	-- Garante estado unico (sem dois labels/tweens ativos no mesmo slot).
	-- Se o alerta ja esta parado no lugar, so troca o conteudo (sem piscar/pular).
	local jaNoLugar = frame.Visible and math.abs(frame.Position.Y.Offset - yAlvo) < 4
	frame.Visible = true
	frame.BackgroundTransparency = 0.08
	etiqueta.TextTransparency = 0
	etiqueta.Text = texto
	icone.ImageTransparency = 0
	if jaNoLugar then
		-- Refresh no mesmo lugar: micro pulso de fundo, sem sair da faixa.
		frame.Position = UDim2.new(0.5, 0, 0, yAlvo)
		local pulsoFundo =
			TweenService:Create(frame, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 0.04,
			})
		entrada = pulsoFundo
		pulsoFundo:Play()
	else
		-- Entra por baixo do alvo e sobe 10 px: nunca atravessa a BarraTopo no caminho.
		frame.Position = UDim2.new(0.5, 0, 0, yAlvo + 10)
		local entradaTween =
			TweenService:Create(frame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(0.5, 0, 0, yAlvo),
				BackgroundTransparency = 0.04,
			})
		entrada = entradaTween
		entradaTween:Play()
	end

	-- Fica 2.8s e sai; versao impede saida atrasada de afetar mensagem nova.
	task.delay(0.22 + 2.8, function()
		if v ~= versao or not frame.Parent then
			return
		end
		local frameAtual = frame
		local txt = frameAtual:FindFirstChild("Texto")
		local ic = frameAtual:FindFirstChild("Icone")
		local saidaTween =
			TweenService:Create(frameAtual, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, 0, 0, yAlvo + 8),
				BackgroundTransparency = 0.35,
			})
		saida = saidaTween
		if txt and txt:IsA("TextLabel") then
			TweenService:Create(txt, TweenInfo.new(0.14), { TextTransparency = 1 }):Play()
		end
		if ic and ic:IsA("ImageLabel") then
			TweenService:Create(ic, TweenInfo.new(0.14), { ImageTransparency = 1 }):Play()
		end
		saidaTween:Play()
		saidaTween.Completed:Once(function()
			if v == versao and frameAtual.Parent then
				frameAtual.Visible = false
				local t = frameAtual:FindFirstChild("Texto")
				if t and t:IsA("TextLabel") then
					t.Text = ""
					t.TextTransparency = 0
				end
				local i2 = frameAtual:FindFirstChild("Icone")
				if i2 and i2:IsA("ImageLabel") then
					i2.ImageTransparency = 0
				end
			end
		end)
	end)
end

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

-- Recalcula o alvo do alerta quando a pilha do topo muda de altura.
function AlertPopupController.definirY(y: number): ()
	yAlvo = math.max(8, y)
	local frame = atual
	if frame and frame.Visible then
		frame.Position = UDim2.new(0.5, 0, 0, yAlvo)
	end
end

return AlertPopupController
