--!strict
-- Efeitos de tela e mundo: números 3D com pool, crítico, tremor decrescente, squash, faíscas e ímã.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Preferencias = require(script.Parent.Preferencias)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Juice = require(ReplicatedStorage.Shared.Juice)

local Effects = {}
local gui: ScreenGui
local jogador = Players.LocalPlayer

-- Pool de textos de tela (números flutuantes): evita criar/destruir a cada golpe.
local poolTela: { { label: TextLabel, livre: boolean } } = {}
-- Pool de popups 3D (BillboardGui): reutiliza Parte + rótulo.
local pool3d: { { parte: Part, bg: BillboardGui, label: TextLabel, livre: boolean } } = {}
-- Pool do flash de tela e das faíscas/ímã.
local poolFlash: { { frame: Frame, livre: boolean } } = {}
local poolFaisca: { { parte: Part, emissor: ParticleEmitter, livre: boolean } } = {}
local poolIma: { { parte: Part, livre: boolean } } = {}
local cursorIma = 0

-- Tremor único da câmera: um só RenderStepped, decaindo até o fim do tempo.
local shakeConexao: RBXScriptConnection? = nil
local shakeOriginal: CFrame? = nil
local shakeInicio = 0
local shakeFim = 0
local shakeAmplitude = 0

local function garantirGui(): ScreenGui
	if not gui or not gui.Parent then
		local nova = Instance.new("ScreenGui") :: ScreenGui
		nova.Name = "AetherFx"
		nova.ResetOnSpawn = false
		nova.Parent = jogador:WaitForChild("PlayerGui")
		gui = nova
	end
	return gui :: ScreenGui
end

function Effects.iniciar()
	garantirGui()
	-- Câmera levemente mais aberta, com intro suave de FOV.
	local cam = workspace.CurrentCamera
	if cam then
		cam.FieldOfView = 78
		TweenService
			:Create(cam, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = 72 })
			:Play()
	end
end

local function receberTela(): TextLabel
	for _, item in pairs(poolTela) do
		if item.livre and item.label.Parent then
			item.livre = false
			return item.label
		end
	end
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextSize = 22
	l.Font = Enum.Font.GothamBold
	l.TextStrokeTransparency = 0.3
	l.Size = UDim2.new(0, 300, 0, 40)
	l.Parent = garantirGui()
	table.insert(poolTela, { label = l, livre = false })
	return l
end

local function devolverTela(l: TextLabel)
	l.Visible = false
	for _, slot in pairs(poolTela) do
		if slot.label == l then
			slot.livre = true
			return
		end
	end
end

-- Explosão de partículas num ponto do mundo (usada na forja/crítico).
function Effects.burst(pos: Vector3, cor: Color3)
	if not Preferencias.Particulas then
		return
	end
	local parte = Instance.new("Part")
	parte.Anchored, parte.CanCollide, parte.CanTouch, parte.CanQuery, parte.Transparency, parte.Size =
		true, false, false, false, 1, Vector3.new(0.2, 0.2, 0.2)
	parte.Position = pos
	parte.Parent = workspace
	local p = Instance.new("ParticleEmitter")
	p.Color = ColorSequence.new(cor)
	p.Rate = 0
	p.Lifetime = NumberRange.new(0.4, 0.9)
	p.Speed = NumberRange.new(8, 16)
	p.SpreadAngle = Vector2.new(180, 180)
	p.Size = NumberSequence.new(0.6)
	p.Parent = parte
	p:Emit(40)
	task.delay(1, function()
		parte:Destroy()
	end)
end

-- Faíscas curtas no impacto (pool; respeita Partículas e volume de efeitos).
local function faiscas(pos: Vector3, quantidade: number, cor: Color3)
	local item: any = nil
	for _, slot in pairs(poolFaisca) do
		if slot.livre and slot.parte.Parent then
			item = slot
			break
		end
	end
	if not item then
		local parte = Instance.new("Part")
		parte.Name = "AetherFaisca"
		parte.Anchored, parte.CanCollide, parte.CanTouch, parte.CanQuery, parte.Transparency, parte.Size =
			true, false, false, false, 1, Vector3.new(0.2, 0.2, 0.2)
		parte.Parent = workspace
		local emissor = Instance.new("ParticleEmitter")
		emissor.Rate = 0
		emissor.Lifetime = NumberRange.new(0.18, 0.42)
		emissor.Speed = NumberRange.new(6, 13)
		emissor.SpreadAngle = Vector2.new(160, 160)
		emissor.Size = NumberSequence.new(0.32)
		emissor.Parent = parte
		item = { parte = parte, emissor = emissor, livre = true }
		table.insert(poolFaisca, item)
	end
	local slot: any = item
	slot.parte.Position = pos
	slot.emissor.Color = ColorSequence.new(cor)
	slot.livre = false
	slot.emissor:Emit(math.clamp(math.floor(quantidade), 1, 24))
	task.delay(0.55, function()
		slot.livre = true
	end)
end

-- Flash curto de tela (pool; só com Partículas ligadas).
function Effects.flash(cor: Color3, forca: number)
	if not Preferencias.Particulas then
		return
	end
	local frame: Frame? = nil
	for _, slot in pairs(poolFlash) do
		if slot.livre and slot.frame.Parent then
			slot.livre = false
			frame = slot.frame
			break
		end
	end
	if not frame then
		local f = Instance.new("Frame")
		f.Name = "AetherFlash"
		f.Size = UDim2.fromScale(1, 1)
		f.Position = UDim2.fromScale(0, 0)
		f.BorderSizePixel = 0
		f.Active = false
		f.ZIndex = 40
		f.Parent = garantirGui()
		table.insert(poolFlash, { frame = f, livre = false })
		frame = f
	end
	local alvo = frame :: Frame
	alvo.BackgroundColor3 = cor
	alvo.BackgroundTransparency = 1 - math.clamp(forca, 0.05, 0.5)
	local tween = TweenService:Create(alvo, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		for _, slot in pairs(poolFlash) do
			if slot.frame == alvo then
				slot.livre = true
				break
			end
		end
	end)
end

-- Texto flutuante na tela (venda, ouro etc.) com pool.
function Effects.flutuante(carga: any)
	if not Preferencias.Popups then
		return
	end
	local texto = if type(carga) == "table" then tostring(carga.Texto or "") else tostring(carga)
	-- Venda de ouro: faísca dourada no ponto da forja.
	if type(carga) == "table" and typeof(carga.Posicao) == "Vector3" and string.find(texto, "Ouro") then
		Effects.burst(carga.Posicao, Color3.fromRGB(255, 205, 90))
	end
	if texto == "" then
		return
	end
	local l = receberTela()
	l.Text = texto
	l.TextColor3 = if string.find(texto, "ouro", 1, true) or string.find(texto, "Ouro", 1, true)
		then Color3.fromRGB(255, 220, 110)
		else Color3.fromRGB(210, 240, 255)
	l.Position = UDim2.new(0.5, -150 + math.random(-18, 18), 0.42, 0)
	l.TextTransparency = 0
	l.Visible = true
	local t = TweenService:Create(
		l,
		TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, l.Position.X.Offset, 0.31, 0), TextTransparency = 1 }
	)
	t:Play()
	t.Completed:Connect(function()
		devolverTela(l)
	end)
end

local function receber3d(): { parte: Part, bg: BillboardGui, label: TextLabel, livre: boolean }
	for _, item in pairs(pool3d) do
		if item.livre and item.parte.Parent then
			item.livre = false
			return item
		end
	end
	local parte = Instance.new("Part")
	parte.Shape, parte.Size, parte.Transparency, parte.CanCollide, parte.Anchored =
		Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2), 1, false, true
	parte.Parent = workspace
	local bg = Instance.new("BillboardGui")
	bg.Size, bg.StudsOffset, bg.AlwaysOnTop = UDim2.new(0, 300, 0, 70), Vector3.new(0, 3, 0), true
	bg.Parent = parte
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency, label.TextSize, label.Font, label.TextStrokeTransparency =
		UDim2.new(1, 0, 1, 0), 1, 26, Enum.Font.GothamBold, 0.4
	label.Parent = bg
	local item = { parte = parte, bg = bg, label = label, livre = false }
	table.insert(pool3d, item)
	return item
end

-- Pop-up 3D no ponto de impacto (pool): sobe e desaparece.
function Effects.popup3d(carga: any)
	if not Preferencias.Popups then
		return
	end
	local texto = if type(carga) == "table" then tostring(carga.Texto or "") else tostring(carga)
	if texto == "" then
		return
	end
	local pos: Vector3
	if type(carga) == "table" and typeof(carga.Posicao) == "Vector3" then
		pos = carga.Posicao
	else
		local personagem = jogador.Character
		local hrp = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
		pos = if hrp then hrp.Position + Vector3.new(0, 3, 0) else Vector3.new(0, 5, 0)
	end
	local critico = type(carga) == "table"
		and (carga.Critico == true or carga.Quebrou == true or (type(carga.Combo) == "number" and carga.Combo > 1))
	local item = receber3d()
	item.parte.Position = pos
	item.label.Text = texto
	item.label.TextColor3 = if critico then Color3.fromRGB(255, 215, 80) else Color3.new(1, 1, 1)
	item.label.TextTransparency = 0
	-- Acima da barra de HP do cristal (BarraCristal fica em 4.4 studs).
	item.bg.StudsOffset = Vector3.new(0, 7, 0)
	item.bg.Enabled = true
	local t = TweenService:Create(item.bg, TweenInfo.new(0.9), { StudsOffset = Vector3.new(0, 13, 0) })
	t:Play()
	TweenService:Create(item.label, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
	t.Completed:Connect(function()
		if item.livre then
			return
		end
		item.bg.Enabled = false
		item.livre = true
	end)
end

-- Sufoca (squash) o cristal alvo e devolve ao tamanho original (respeita Partículas).
local function squashAlvo(alvo: BasePart, impacto: Juice.Impacto)
	local original = alvo:GetAttribute("__AetherTamanho0")
	if typeof(original) ~= "Vector3" then
		original = alvo.Size
		alvo:SetAttribute("__AetherTamanho0", original)
	end
	local base = original :: Vector3
	local alvoTam = Juice.TamanhoSquash(base, impacto)
	local info = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(alvo, info, { Size = alvoTam }):Play()
	task.delay(0.09, function()
		if alvo.Parent then
			TweenService:Create(alvo, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = base,
			}):Play()
		end
	end)
end

-- Ímã visual: bolinhas azuis voam do ponto do impacto até o jogador (pool).
function Effects.magnet(pos: Vector3)
	if not Preferencias.Particulas then
		return
	end
	local personagem = jogador.Character
	local hrp = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	local alvo = hrp.Position + Vector3.new(0, 1, 0)
	for _ = 1, 4 do
		cursorIma += 1
		local indice = ((cursorIma - 1) % 8) + 1
		local item = poolIma[indice]
		if not item then
			local parte = Instance.new("Part")
			parte.Name = "AetherIma"
			parte.Shape = Enum.PartType.Ball
			parte.Size = Vector3.new(0.42, 0.42, 0.42)
			parte.Color = Color3.fromRGB(170, 235, 255)
			parte.Material = Enum.Material.Neon
			parte.Anchored, parte.CanCollide, parte.CanTouch, parte.CanQuery = true, false, false, false
			parte.Parent = workspace
			item = { parte = parte, livre = true }
			poolIma[indice] = item
		end
		local p = item.parte
		p.Position = pos + Vector3.new(math.random(-8, 8) / 10, math.random(4, 12) / 10, math.random(-8, 8) / 10)
		p.Transparency = 0.15
		TweenService:Create(p, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = alvo,
			Transparency = 1,
		}):Play()
	end
end

-- Tremor de câmera decrescente, com uma única conexão e respeito ao toggle.
function Effects.shake(forcaOuCarga: any)
	if not Preferencias.Tremor then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local amp: number
	if type(forcaOuCarga) == "number" then
		amp = math.clamp(forcaOuCarga, 0.1, 1.6) * 0.16
	elseif type(forcaOuCarga) == "table" then
		local cargaTabela: any = forcaOuCarga
		local critico = cargaTabela.Critico == true or cargaTabela.Quebrou == true
		amp = Juice.AmplitudeTremor(Juice.Impacto(cargaTabela.Combo, critico, cargaTabela.Quebrou == true))
	else
		amp = Juice.AmplitudeTremor(Juice.Impacto(0, false, false))
	end
	local agora = os.clock()
	local duracao = if type(forcaOuCarga) == "table" then Juice.Impacto(forcaOuCarga.Combo, false).Duracao else 0.18
	shakeAmplitude = math.max(if agora < shakeFim then shakeAmplitude else 0, amp)
	shakeInicio = agora
	shakeFim = agora + duracao
	if not shakeConexao then
		shakeOriginal = cam.CFrame
		shakeConexao = RunService.RenderStepped:Connect(function()
			local camAtual = workspace.CurrentCamera
			local original = shakeOriginal
			local agoraAgora = os.clock()
			if not camAtual or not original or agoraAgora >= shakeFim then
				if shakeConexao then
					shakeConexao:Disconnect()
					shakeConexao = nil
				end
				if camAtual and original then
					camAtual.CFrame = original
				end
				shakeOriginal = nil
				shakeAmplitude = 0
				return
			end
			local total = math.max(0.01, shakeFim - shakeInicio)
			local fator = math.clamp((shakeFim - agoraAgora) / total, 0, 1)
			local a = shakeAmplitude * fator
			camAtual.CFrame = original * CFrame.new((math.random() - 0.5) * 2 * a, (math.random() - 0.5) * 2 * a, 0)
		end)
	end
end

-- Aplica o impacto de um golpe (squash, faíscas, flash, ímã e tremor).
function Effects.impacto(carga: any)
	if type(carga) ~= "table" then
		return
	end
	local texto = string.upper(tostring(carga.Texto or ""))
	local critico = carga.Critico == true
		or string.find(texto, "CRITICO", 1, true) ~= nil
		or string.find(texto, "CRÍTICO", 1, true) ~= nil
	local quebrou = carga.Quebrou == true or string.find(texto, "QUEBROU", 1, true) ~= nil
	local combo = tonumber(carga.Combo) or 0
	local impacto = Juice.Impacto(combo, critico, quebrou)
	local pos = if typeof(carga.Posicao) == "Vector3" then carga.Posicao else nil
	local alvo = carga.Alvo
	if Preferencias.Particulas then
		if alvo and typeof(alvo) == "Instance" and alvo:IsA("BasePart") then
			squashAlvo(alvo, impacto)
		end
		if pos then
			faiscas(
				pos,
				impacto.Faiscas,
				if critico then Color3.fromRGB(255, 220, 110) else Color3.fromRGB(170, 230, 255)
			)
			if quebrou then
				Effects.burst(pos, Color3.fromRGB(160, 235, 255))
				Effects.magnet(pos)
			end
		end
		if impacto.Flash > 0 then
			Effects.flash(
				if quebrou then Color3.fromRGB(180, 240, 255) else Color3.fromRGB(255, 232, 170),
				impacto.Flash
			)
		end
	end
	if critico or quebrou or combo >= 5 then
		Effects.shake({ Combo = combo, Critico = critico, Quebrou = quebrou })
	end
end

-- Balanço da ferramenta na mão, sem AnimationId externo.
function Effects.swing()
	local personagem = jogador.Character
	if not personagem then
		return
	end
	local tool = personagem:FindFirstChildOfClass("Tool") or jogador.Backpack:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart?
	if not handle then
		return
	end
	local original = handle.CFrame
	local alvo = original * CFrame.Angles(math.rad(-35), math.rad(12), 0)
	TweenService:Create(handle, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = alvo })
		:Play()
	task.delay(0.12, function()
		TweenService:Create(handle, TweenInfo.new(0.16, Enum.EasingStyle.Back), { CFrame = original }):Play()
	end)
end

-- Crítico: pop-up dourado, tremor e destaque do combo.
function Effects.critico(carga: any)
	Effects.popup3d(carga)
	Effects.shake(carga)
	local combo = type(carga) == "table" and carga.Combo or 0
	if combo > 1 and Preferencias.Popups then
		local l = receberTela()
		l.Text = "COMBO x" .. combo
		l.TextColor3 = Color3.fromRGB(255, 160, 70)
		l.TextSize = 26
		-- Faixa própria acima do rodapé e abaixo da BarraTopo/pilha de alertas.
		l.Position = UDim2.new(0.5, -150, 0.58, 0)
		l.TextTransparency = 0
		l.Visible = true
		local t = TweenService:Create(l, TweenInfo.new(0.8), { TextTransparency = 1 })
		t:Play()
		t.Completed:Connect(function()
			devolverTela(l)
		end)
	end
end

-- Rótulo auxiliar das janelas de eclosão.
local function rotuloLocal(pai: Instance, texto: string, pos: UDim2, cor: Color3, tamanho: number)
	local l = Instance.new("TextLabel")
	l.Size, l.Position, l.BackgroundTransparency, l.Text, l.TextColor3, l.TextSize, l.Font, l.Parent =
		UDim2.new(1, -20, 0, 34), pos, 1, texto, cor, tamanho, Enum.Font.GothamBold, pai
end

-- Eclosão do ovo com nome e raridade do pet.
function Effects.eclosao(d: { [string]: any })
	local painel = Instance.new("Frame")
	painel.Size, painel.Position, painel.BackgroundColor3, painel.BackgroundTransparency, painel.Parent =
		UDim2.new(0, 380, 0, 120), UDim2.new(0.5, -190, 0.38, 0), Color3.fromRGB(20, 24, 36), 0.2, garantirGui()
	rotuloLocal(painel, "OVO ABERTO!", UDim2.new(0, 10, 0, 10), Color3.fromRGB(255, 230, 130), 24)
	rotuloLocal(
		painel,
		tostring(d.Nome) .. " (" .. tostring(d.Raridade) .. ")",
		UDim2.new(0, 10, 0, 48),
		Color3.new(1, 1, 1),
		24
	)
	painel.Size = UDim2.new(0, 20, 0, 20)
	-- Flash quente cobrindo a tela antes do painel abrir (respeita Partículas).
	if Preferencias.Particulas then
		local flash = Instance.new("Frame")
		flash.Size, flash.Position, flash.BackgroundColor3, flash.BackgroundTransparency, flash.BorderSizePixel =
			UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), Color3.fromRGB(255, 240, 180), 0.2, 0
		flash.ZIndex = 50
		flash.Parent = garantirGui()
		TweenService:Create(flash, TweenInfo.new(0.5, Enum.EasingStyle.Quart), {
			BackgroundTransparency = 1,
		}):Play()
		task.delay(0.6, function()
			flash:Destroy()
		end)
	end
	TweenService:Create(
		painel,
		TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.new(0, 380, 0, 120) }
	):Play()
	task.delay(2, function()
		local t = TweenService:Create(painel, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
		t:Play()
		t.Completed:Connect(function()
			painel:Destroy()
		end)
	end)
end

-- Aviso de evolução de gear, fusão ou rebirth.
function Effects.evolucao(nome: string)
	local l = Instance.new("TextLabel")
	l.Size, l.Position, l.BackgroundTransparency, l.Text, l.TextColor3, l.TextSize, l.Font, l.TextStrokeTransparency, l.Parent =
		UDim2.new(0, 620, 0, 70),
		UDim2.new(0.5, -310, 0.28, 0),
		1,
		nome,
		Color3.fromRGB(160, 240, 255),
		28,
		Enum.Font.GothamBold,
		0.3,
		garantirGui()
	TweenService:Create(l, TweenInfo.new(1.8), { TextTransparency = 1 }):Play()
	task.delay(1.9, function()
		l:Destroy()
	end)
end

return Effects
