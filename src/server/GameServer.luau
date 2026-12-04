--!strict
-- Servidor autoritativo do Aether Forge: todas as regras e validações vivem aqui.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("GameConfig"))
local Economy = require(Shared:WaitForChild("Economy"))
local Builder = require(script.Parent.WorldBuilder)
local DataManager = require(script.Parent.DataManager)
local Monetization = require(script.Parent.MonetizationServer)

-- O código é a fonte da verdade: reconstrói sempre para não herdar mapa salvo antigo.
Builder.build()
local root = workspace:WaitForChild("AetherForge") :: Folder
local cristaisFolder = root:WaitForChild("Cristais") :: Folder
local estacoes = root:WaitForChild("Estacoes") :: Folder

local petsFolder = Instance.new("Folder")
petsFolder.Name = "Pets"
petsFolder.Parent = root

local AetherEvent = Instance.new("RemoteEvent")
AetherEvent.Name = "AetherEvent"
AetherEvent.Parent = ReplicatedStorage
local AetherNotify = Instance.new("RemoteEvent")
AetherNotify.Name = "AetherNotify"
AetherNotify.Parent = ReplicatedStorage
local AetherFx = Instance.new("RemoteEvent")
AetherFx.Name = "AetherFx"
AetherFx.Parent = ReplicatedStorage

local dadosJogador: { [number]: DataManager.Dados } = {}
local cooldowns: { [number]: number } = {}
local ultimoPortal: { [number]: number } = {}
local petCorpos: { [number]: { [string]: Part } } = {}
local combos: { [number]: { [number]: number } } = {}
local sessaoInicio: { [number]: number } = {}
local contribuidores: { [number]: boolean } = {}
local meteorAtual: Part? = nil
local buffMeteoro: { [number]: number } = {}
-- Frenesi Etéreo: x2 por 15 s, recarga de 120 s por jogador.
local FRENESI = { Duracao = 15, Multiplicador = 2, Cooldown = 120 }
local frenesiAtivo: { [number]: number } = {}
local frenesiCooldown: { [number]: number } = {}

local function notificar(jogador: Player, acao: string, carga: any)
	AetherNotify:FireClient(jogador, acao, carga)
end

-- Capacidade da mochila de fragmentos (extracao), com sanitizacao.
local function capacidade(jogador: Player, d: DataManager.Dados): number
	local base = Config.CapacidadeInicial + d.Upgrades.Mochila * Config.CapacidadePorUpgrade
	return math.floor(Economy.SanitizeNumber(base, Config.LimiteGlobal) * Monetization.capacidadeMult(jogador))
end

-- Capacidade de pets: formula pura da Economy + multiplicador do passe, com teto.
local function capacidadePets(jogador: Player, d: DataManager.Dados): number
	local base = Economy.Capacidade(d)
	return math.clamp(math.floor(base * Monetization.capacidadeMult(jogador)), 0, Config.MAX_PET_INVENTORY_COM_PASS)
end

-- Slots equipados: mesma regra da config, sem duplicar numeros.
local function slots(jogador: Player, d: DataManager.Dados): number
	return Economy.SlotsEquipados(d, Monetization.slotsBonus(jogador))
end

-- Velocidade autoritativa: upgrade + passe, sempre dentro do teto absoluto.
local function velocidade(jogador: Player, d: DataManager.Dados): number
	local base = Config.Velocidade.Base + d.Upgrades.Velocidade * Config.Velocidade.PorNivel
	local pass = Monetization.possui(jogador, "PassoVeloz") and 1.3 or 1
	return math.clamp(
		Economy.SanitizeNumber(base * pass, Config.LimiteGlobal),
		Config.Velocidade.Base,
		Config.Velocidade.Absoluto
	)
end

local function darFerramenta(jogador: Player, tier: number)
	-- Em Play solo o Backpack pode não existir no instante do PlayerAdded.
	local backpack = jogador:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local alvos: { Instance } = {}
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") and item.Name == "Extrator Etéreo" then
			table.insert(alvos, item)
		end
	end
	if jogador.Character then
		for _, item in ipairs(jogador.Character:GetChildren()) do
			if item:IsA("Tool") and item.Name == "Extrator Etéreo" then
				table.insert(alvos, item)
			end
		end
	end
	for _, item in ipairs(alvos) do
		item:Destroy()
	end

	local gear = Config.Gear[tier]
	local tool = Instance.new("Tool")
	tool.Name = "Extrator Etéreo"
	tool.RequiresHandle = true
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1, 1.5 + tier * 0.3, 1)
	handle.Shape = Enum.PartType.Cylinder
	handle.Color = gear.Cor
	handle.Material = if tier >= 2 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Parent = tool
	if tier >= 3 then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = gear.Cor, 14, 3, handle
	end
	if tier >= 4 then
		local p = Instance.new("ParticleEmitter")
		p.Color, p.Rate, p.Lifetime, p.Speed, p.Size, p.Parent =
			ColorSequence.new(gear.Cor),
			25,
			NumberRange.new(0.6, 1.2),
			NumberRange.new(2, 4),
			NumberSequence.new(0.5),
			handle
	end
	if tier >= 5 then
		local orbe = Instance.new("Part")
		orbe.Shape, orbe.Size, orbe.Color, orbe.Material, orbe.Position, orbe.Parent =
			Enum.PartType.Ball,
			Vector3.new(0.8, 0.8, 0.8),
			Color3.new(1, 1, 1),
			Enum.Material.Neon,
			Vector3.new(1.4, 0, 0),
			handle
	end
	tool.Parent = backpack
end

local function atualizarPatente(jogador: Player, personagem: Model)
	local hrp = personagem:FindFirstChild("HumanoidRootPart")
	-- Busca a placa sem indexar propriedade inexistente.
	local patente = hrp and hrp:FindFirstChild("Patente")
	local texto = patente and patente:FindFirstChild("Texto")
	local d = dadosJogador[jogador.UserId]
	if texto and texto:IsA("TextLabel") and d then
		texto.Text = "Nv." .. d.Nivel .. " - " .. Economy.Patente(d.Nivel)
	end
end

local function adicionarXP(jogador: Player, quantia: number)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	d.XP += quantia * Monetization.multXP(jogador)
	while d.XP >= Economy.XpNecessario(d.Nivel) do
		d.XP -= Economy.XpNecessario(d.Nivel)
		d.Nivel += 1
		if jogador.Character then
			atualizarPatente(jogador, jogador.Character)
		end
		notificar(jogador, "Nivel", { Nivel = d.Nivel, Patente = Economy.Patente(d.Nivel) })
	end
end

local function sincronizar(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	local stats = jogador:FindFirstChild("leaderstats") :: Folder?
	if stats then
		local ouro = stats:FindFirstChild("Ouro") :: IntValue?
		local frag = stats:FindFirstChild("Fragmentos") :: IntValue?
		local nivel = stats:FindFirstChild("Nivel") :: IntValue?
		local gemas = stats:FindFirstChild("Gemas") :: IntValue?
		if ouro then
			ouro.Value = d.Ouro
		end
		if frag then
			frag.Value = d.Fragmentos
		end
		if nivel then
			nivel.Value = d.Nivel
		end
		if gemas then
			gemas.Value = d.Gemas
		end
	end
	local multOuro, multXp = Economy.Multiplicadores(d.Nivel, d.PetsEquipados, d.Rebirths)
	multOuro *= Monetization.multOuro(jogador)
	multXp *= Monetization.multXP(jogador)
	local combo = combos[jogador.UserId]
	notificar(jogador, "Estado", {
		Ouro = d.Ouro,
		Fragmentos = d.Fragmentos,
		Nivel = d.Nivel,
		XP = d.XP,
		XpNecessario = Economy.XpNecessario(d.Nivel),
		Patente = Economy.Patente(d.Nivel),
		GearTier = d.GearTier,
		GearNome = Config.Gear[d.GearTier].Nome,
		Gemas = d.Gemas,
		Rebirths = d.Rebirths,
		Runas = d.Runas,
		Upgrades = d.Upgrades,
		InventarioPets = d.InventarioPets,
		PetsEquipados = d.PetsEquipados,
		Missoes = d.Missoes,
		GiftsColetados = d.GiftsColetados,
		CodigosResgatados = d.CodigosResgatados,
		Capacidade = capacidade(jogador, d),
		Slots = slots(jogador, d),
		MultOuro = multOuro,
		MultXp = multXp,
		Passes = {},
		Combo = combo and combo[1] or 0,
		EmMemoria = DataManager.estaEmMemoria(),
	})
end

local function criarPetModelo(jogador: Player, chave: string)
	local nome, estagio = Economy.SepararChave(chave)
	local def = Economy.Pet(nome)
	if not def then
		return
	end
	local cor = if estagio == "Dourado"
		then Color3.fromRGB(255, 215, 80)
		elseif estagio == "Etereo" then Color3.fromRGB(180, 120, 255)
		elseif def.Raridade == "Lendario" then Color3.fromRGB(255, 200, 60)
		elseif def.Raridade == "Epico" then Color3.fromRGB(200, 90, 255)
		elseif def.Raridade == "Raro" then Color3.fromRGB(80, 200, 255)
		else Color3.fromRGB(190, 200, 210)
	local modelo = Instance.new("Model")
	modelo.Name = "Pet_" .. nome .. "_" .. estagio
	local corpo = Instance.new("Part")
	corpo.Name = "Corpo"
	corpo.Shape, corpo.Size, corpo.Color, corpo.Material =
		Enum.PartType.Ball, Vector3.new(2, 2, 2), cor, Enum.Material.Neon
	-- Pet não empurra nada nem é alvo de raycast; Massless evita inércia.
	corpo.CanCollide = false
	corpo.CanTouch = false
	corpo.CanQuery = false
	corpo.Massless = true
	corpo.Parent = modelo
	modelo.PrimaryPart = corpo
	for _, x in ipairs({ -0.55, 0.55 }) do
		local olho = Instance.new("Part")
		olho.Shape, olho.Size, olho.Color, olho.Material, olho.Position, olho.Parent =
			Enum.PartType.Ball,
			Vector3.new(0.35, 0.35, 0.35),
			Color3.new(1, 1, 1),
			Enum.Material.Neon,
			Vector3.new(x, 0.3, -0.95),
			corpo
		olho.CanCollide = false
		olho.CanTouch = false
		olho.CanQuery = false
		olho.Massless = true
	end
	if estagio ~= "Normal" then
		local p = Instance.new("ParticleEmitter")
		p.Color, p.Rate, p.Lifetime, p.Speed, p.Size, p.Parent =
			ColorSequence.new(cor), 30, NumberRange.new(0.5, 1.2), NumberRange.new(2, 5), NumberSequence.new(0.4), corpo
	end
	local bg = Instance.new("BillboardGui")
	-- Size em studs (scale) para o rótulo não crescer com a distância.
	bg.Size = UDim2.fromScale(6, 1.4)
	-- 1,6 stud acima da bounding box (topo do corpo em Size.Y/2).
	bg.StudsOffsetWorldSpace = Vector3.new(0, corpo.Size.Y / 2 + 1.6, 0)
	bg.AlwaysOnTop = false
	bg.LightInfluence = 0.2
	bg.MaxDistance = 38
	local multPet = Economy.MultiplicadorPet(def) * Economy.MultiplicadorEstagio(estagio)
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency, label.Text, label.TextColor3, label.TextScaled, label.Font, label.TextStrokeTransparency, label.Parent =
		UDim2.new(1, 0, 1, 0),
		1,
		nome .. " [" .. estagio .. "] x" .. string.format("%.1f", multPet),
		cor,
		true,
		Enum.Font.GothamBold,
		0.4,
		bg
	bg.Parent = corpo
	modelo.Parent = petsFolder
	if not petCorpos[jogador.UserId] then
		petCorpos[jogador.UserId] = {}
	end
	petCorpos[jogador.UserId][chave] = corpo
end

local function removerPetModelo(jogador: Player, chave: string)
	local corpos = petCorpos[jogador.UserId]
	if not corpos then
		return
	end
	local corpo = corpos[chave]
	if corpo then
		-- Parent pode ser nil se o modelo já saiu do jogo.
		local pai = corpo.Parent
		if pai then
			pai:Destroy()
		end
		corpos[chave] = nil
	end
end

local function reconstruirPets(jogador: Player)
	for chave, _ in pairs(petCorpos[jogador.UserId] or {}) do
		removerPetModelo(jogador, chave)
	end
	for _, chave in ipairs(dadosJogador[jogador.UserId].PetsEquipados) do
		criarPetModelo(jogador, chave)
	end
end

-- Missões: acumula progresso conforme o tipo de ação do jogador.
local function atualizarMissoes(jogador: Player, tipo: string, quantia: number)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	for _, m in ipairs(d.Missoes) do
		local info = Config.Missoes[m.Tipo]
		if info and info.Tipo == tipo then
			m.Progresso += quantia
		end
	end
end

-- Estilhaços magnéticos: pedras que saltam e voltam ao tronco do jogador.
local function estilhacos(jogador: Player, pos: Vector3, combo: number)
	local hrp = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	for _ = 1, math.random(2, 4) do
		local p = Instance.new("Part")
		p.Shape, p.Size, p.Color, p.Material, p.CanCollide, p.Anchored =
			Enum.PartType.Ball,
			Vector3.new(0.45, 0.45, 0.45),
			Color3.fromRGB(180, 240, 255),
			Enum.Material.Neon,
			false,
			true
		p.Position = pos + Vector3.new(math.random(-15, 15) / 10, math.random(5, 20) / 10, math.random(-15, 15) / 10)
		p.Parent = workspace
		local alvo = hrp.Position + Vector3.new(0, 1, 0)
		local t = TweenService:Create(
			p,
			TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = alvo }
		)
		t:Play()
		t.Completed:Connect(function()
			p:Destroy()
		end)
	end
	local som = Instance.new("Sound")
	som.PlaybackSpeed = 1 + combo * 0.12
	som.Volume = 0.25
	som.Parent = hrp
	som:Play()
	task.delay(1, function()
		som:Destroy()
	end)
end

-- Debounce por jogador usando o cooldown já reduzido.
local function agoraCooldown(jogador: Player, cooldown: number): boolean
	local agora = os.clock()
	if agora - (cooldowns[jogador.UserId] or 0) < cooldown then
		return true
	end
	cooldowns[jogador.UserId] = agora
	return false
end

-- Esconde o cluster inteiro do cristal e desliga qualquer interação.
local function esconderCristal(cristal: BasePart)
	cristal:SetAttribute("Depleted", true)
	local raiz: Instance = cristal.Parent or cristal
	local pecas: { BasePart } = {}
	if raiz:IsA("Model") then
		for _, item in ipairs(raiz:GetDescendants()) do
			if item:IsA("BasePart") then
				table.insert(pecas, item)
			elseif
				item:IsA("PointLight")
				or item:IsA("ParticleEmitter")
				or item:IsA("BillboardGui")
				or item:IsA("ProximityPrompt")
			then
				-- Cast: o narrowing por 'or' nao cobre a propriedade Enabled.
				(item :: any).Enabled = false
			elseif item:IsA("ClickDetector") then
				item.MaxActivationDistance = 0
			end
		end
	else
		table.insert(pecas, cristal)
	end
	for _, p in ipairs(pecas) do
		p:SetAttribute("TransparenciaBase", p.Transparency)
		p.Transparency = 1
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
	end
end

-- Restaura o cluster com fade suave e reativa prompt, luz e billboard.
local function mostrarCristal(cristal: BasePart)
	cristal:SetAttribute("Vida", Config.CristalVida)
	cristal:SetAttribute("Depleted", false)
	local raiz: Instance = cristal.Parent or cristal
	local pecas: { BasePart } = {}
	if raiz:IsA("Model") then
		for _, item in ipairs(raiz:GetDescendants()) do
			if item:IsA("BasePart") then
				table.insert(pecas, item)
			elseif
				item:IsA("PointLight")
				or item:IsA("ParticleEmitter")
				or item:IsA("BillboardGui")
				or item:IsA("ProximityPrompt")
			then
				(item :: any).Enabled = true
			elseif item:IsA("ClickDetector") then
				item.MaxActivationDistance = Config.Extrator.Raio
			end
		end
	else
		table.insert(pecas, cristal)
	end
	for _, p in ipairs(pecas) do
		local base = p:GetAttribute("TransparenciaBase")
		local alvo = if type(base) == "number" then base else 0.1
		p.CanCollide, p.CanTouch, p.CanQuery = true, true, true
		TweenService:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Transparency = alvo }):Play()
	end
end

-- Extração validada: distância, cooldown, combo, crítico e ponto fraco.
local function extrair(jogador: Player, cristal: Instance, noRitmo: boolean?, automatico: boolean?)
	local d = dadosJogador[jogador.UserId]
	if not d or not cristal:IsA("BasePart") then
		return
	end
	if string.sub(cristal.Name, 1, 7) ~= "Cristal" then
		return
	end
	local vida = cristal:GetAttribute("Vida") :: number?
	if not vida or vida <= 0 then
		return
	end
	if cristal:GetAttribute("Depleted") == true then
		return
	end
	local hrp = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	local alcance = d.Runas.Magnetica and Config.Runas.Magnetica.Alcance or Config.AlcanceExtracao
	if Monetization.raioIma(jogador) > alcance then
		alcance = Monetization.raioIma(jogador)
	end
	-- Extrator Etéreo na mão: alcance 24, +50% fragmentos e +15% de crítico.
	local segurandoExtrator = false
	if jogador.Character then
		for _, item in ipairs(jogador.Character:GetChildren()) do
			if item:IsA("Tool") and item.Name == "Extrator Etéreo" then
				segurandoExtrator = true
				break
			end
		end
	end
	if segurandoExtrator then
		alcance = math.max(alcance, Config.Extrator.Raio)
	end
	local bonusFrag = if segurandoExtrator then Config.Extrator.BonusFragmentos else 0
	local bonusCrit = if segurandoExtrator then Config.Extrator.BonusCritico else 0
	if string.sub(cristal.Name, 1, 11) == "CristalReal" and not Monetization.possui(jogador, "ImperadorVIP") then
		return
	end
	if (hrp.Position - cristal.Position).Magnitude > alcance then
		return
	end

	local gear = Config.Gear[d.GearTier]
	local atual = combos[jogador.UserId] or { 0, 0 }
	if os.clock() - atual[2] <= Config.Combo.Janela then
		atual[1] = math.min(atual[1] + 1, Config.Combo.Maximo)
	else
		atual[1] = 1
	end
	atual[2] = os.clock()
	combos[jogador.UserId] = atual

	local cooldown = gear.Cooldown * (1 - (atual[1] - 1) * Config.Combo.ReducaoPorCombo)
	if d.Runas.Velocidade then
		cooldown *= (1 - Config.Runas.Velocidade.Bonus)
	end
	if agoraCooldown(jogador, cooldown) then
		return
	end

	local fase = (os.clock() % Config.Critico.PeriodoPontoFraco) / Config.Critico.PeriodoPontoFraco
	local noAlvo = fase < 0.2 or fase > 0.8
	local critico = (not automatico and noRitmo == true and noAlvo)
		or math.random() < (Config.Critico.Chance + Monetization.criticoBonus(jogador) + bonusCrit)

	local zi = cristal:GetAttribute("Zona") :: number?
	local mult = zi and Config.Zonas[zi] and Config.Zonas[zi].Multiplicador or 1
	if string.sub(cristal.Name, 1, 11) == "CristalReal" then
		mult = 3
	end
	-- Buff do meteoro: x2 por 60 s.
	local buffMult = 1
	local expiraBuff = buffMeteoro[jogador.UserId]
	if expiraBuff and os.clock() < expiraBuff then
		buffMult = Config.Meteoro.BuffMultiplicador
	end
	-- Frenesi curto empilha com o buff do meteoro (x4 no pico).
	if (frenesiAtivo[jogador.UserId] or 0) > os.clock() then
		buffMult *= FRENESI.Multiplicador
	end
	local poder = gear.Poder * Monetization.poderMult(jogador) * buffMult
	local quantidade = math.floor(
		poder
			* mult
			* (critico and Config.Critico.Multiplicador or 1)
			* Monetization.bonusFragmentos(jogador)
			* (1 + bonusFrag)
	)
	local livre = capacidade(jogador, d) - d.Fragmentos
	if livre <= 0 then
		notificar(jogador, "Aviso", "Mochila cheia! Venda na Forja.")
		return
	end
	quantidade = math.min(quantidade, livre)
	d.Fragmentos += quantidade

	cristal:SetAttribute("Vida", vida - 1)
	if vida - 1 <= 0 then
		-- Some por completo e volta sozinho depois do respawn.
		esconderCristal(cristal)
		task.delay(Config.CristalRegen, function()
			if cristal.Parent then
				mostrarCristal(cristal)
			end
		end)
	end

	adicionarXP(jogador, quantidade * Config.XpPorFragmento)
	atualizarMissoes(jogador, "Extrair", 1)
	estilhacos(jogador, cristal.Position, atual[1])
	AetherFx:FireClient(jogador, critico and "Critico" or "FloatText", {
		Texto = (critico and "CRITICO +" or "+") .. quantidade .. (critico and "!" or " Fragmentos"),
		Posicao = cristal.Position,
		Combo = atual[1],
	})
	sincronizar(jogador)
end

local function vender(jogador: Player, forja: BasePart?)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	local frag = d.Fragmentos
	if frag <= 0 then
		notificar(jogador, "Aviso", "Mochila vazia!")
		return
	end
	local multOuro, multXp = Economy.Multiplicadores(d.Nivel, d.PetsEquipados, d.Rebirths)
	-- Bônus da forja da zona: Z2 +10%, Z3 +25%.
	local multZona = 1
	if forja then
		multZona = (forja:GetAttribute("MultiplicadorVenda") :: number?) or 1
	end
	local ganho = math.floor(frag * multOuro * multZona)
	d.Ouro += ganho
	d.Fragmentos = 0
	adicionarXP(jogador, math.floor(frag * multXp * Config.XpBonusForja))
	atualizarMissoes(jogador, "Vender", ganho)
	local posicao = if forja then forja.Position else Vector3.new(0, 0, 0)
	AetherFx:FireClient(jogador, "FloatText", { Texto = "+" .. ganho .. " Ouro!", Posicao = posicao })
	notificar(jogador, "Aviso", "Vendido: +" .. ganho .. " ouro")
	sincronizar(jogador)
end

local function evoluirGear(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d or d.GearTier >= #Config.Gear then
		notificar(jogador, "Aviso", "Gear no maximo!")
		return
	end
	local custo = Config.Gear[d.GearTier + 1].Custo
	if d.Ouro < custo then
		notificar(jogador, "Aviso", "Faltam " .. (custo - d.Ouro) .. " ouro")
		return
	end
	d.Ouro -= custo
	d.GearTier += 1
	darFerramenta(jogador, d.GearTier)
	AetherFx:FireClient(jogador, "Evolucao", Config.Gear[d.GearTier].Nome)
	notificar(jogador, "Aviso", "Gear agora e " .. Config.Gear[d.GearTier].Nome)
	sincronizar(jogador)
end

local function comprarOvo(jogador: Player, chave: string)
	local d = dadosJogador[jogador.UserId]
	local ovo = Config.Ovos[chave]
	if not d or not ovo then
		return
	end
	if d.Ouro < ovo.Preco then
		notificar(jogador, "Aviso", "Faltam " .. (ovo.Preco - d.Ouro) .. " ouro")
		return
	end
	-- Blindagem: soma o inventario inteiro antes de cobrar qualquer coisa.
	local totalPets = 0
	for _, qtd in pairs(d.InventarioPets) do
		totalPets += qtd
	end
	if totalPets >= capacidadePets(jogador, d) then
		notificar(jogador, "Aviso", "Inventario cheio - compre mais vagas")
		return
	end
	d.Ouro -= ovo.Preco
	local pet = Economy.RolarPet(chave, d.Runas.Sorte == true or Monetization.sorteDivina(jogador))
	if not pet then
		return
	end
	local chavePet = Economy.ChavePet(pet.Nome)
	d.InventarioPets[chavePet] = (d.InventarioPets[chavePet] or 0) + 1
	atualizarMissoes(jogador, "Ovos", 1)
	AetherFx:FireClient(jogador, "Eclosao", { Nome = pet.Nome, Raridade = pet.Raridade })
	notificar(jogador, "Aviso", "Ganhou: " .. pet.Nome .. " (" .. pet.Raridade .. ")")
	sincronizar(jogador)
end

local function acaoPet(jogador: Player, carga: any)
	local d = dadosJogador[jogador.UserId]
	if not d or type(carga) ~= "table" then
		return
	end
	if carga.Acao == "Equipar" and type(carga.Nome) == "string" then
		local chave = carga.Nome
		if (d.InventarioPets[chave] or 0) <= 0 then
			return
		end
		for i, atual in ipairs(d.PetsEquipados) do
			if atual == chave then
				table.remove(d.PetsEquipados, i)
				removerPetModelo(jogador, chave)
				sincronizar(jogador)
				return
			end
		end
		if #d.PetsEquipados >= slots(jogador, d) then
			notificar(jogador, "Aviso", "Slots cheios!")
			return
		end
		table.insert(d.PetsEquipados, chave)
		criarPetModelo(jogador, chave)
	elseif carga.Acao == "Melhores" then
		local lista = {}
		for chave, qtd in pairs(d.InventarioPets) do
			if qtd > 0 then
				local nome, estagio = Economy.SepararChave(chave)
				local pet = Economy.Pet(nome)
				table.insert(
					lista,
					{ Chave = chave, Forca = (pet and pet.Ouro or 1) * Economy.MultiplicadorEstagio(estagio) }
				)
			end
		end
		table.sort(lista, function(a, b)
			return a.Forca > b.Forca
		end)
		d.PetsEquipados = {}
		for _, item in ipairs(lista) do
			if #d.PetsEquipados >= slots(jogador, d) then
				break
			end
			table.insert(d.PetsEquipados, item.Chave)
		end
		reconstruirPets(jogador)
	elseif carga.Acao == "Limpar" or carga.Acao == "LimparComuns" then
		local vistos: { [string]: boolean } = {}
		for chave, qtd in pairs(d.InventarioPets) do
			local nome = Economy.SepararChave(chave)
			if carga.Acao == "LimparComuns" then
				local pet = Economy.Pet(nome)
				if pet and pet.Raridade == "Comum" and qtd > 1 then
					d.InventarioPets[chave] = 1
				end
			elseif vistos[chave] then
				d.InventarioPets[chave] = nil
			else
				vistos[chave] = true
			end
		end
		notificar(jogador, "Aviso", "Inventario limpo")
	end
	sincronizar(jogador)
end

local function fundirPet(jogador: Player, chave: string)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	local qtd = d.InventarioPets[chave] or 0
	if qtd < Config.Fusao.Necessario then
		notificar(jogador, "Aviso", "Precisa de 3 pets iguais")
		return
	end
	local nome, estagio = Economy.SepararChave(chave)
	local proximo = Economy.ProximoEstagio(estagio)
	if not proximo then
		notificar(jogador, "Aviso", "Pet ja e Etereo")
		return
	end
	d.InventarioPets[chave] -= Config.Fusao.Necessario
	if d.InventarioPets[chave] <= 0 then
		d.InventarioPets[chave] = nil
	end
	local novaChave = Economy.ChavePet(nome, proximo)
	d.InventarioPets[novaChave] = (d.InventarioPets[novaChave] or 0) + 1
	for i, equipado in ipairs(d.PetsEquipados) do
		if equipado == chave then
			d.PetsEquipados[i] = novaChave
			removerPetModelo(jogador, chave)
			criarPetModelo(jogador, novaChave)
		end
	end
	AetherFx:FireClient(jogador, "Evolucao", nome .. " -> " .. proximo)
	notificar(jogador, "Aviso", "Fusao concluida: " .. proximo)
	sincronizar(jogador)
end

local function rebirth(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	-- Teto de rebirth antes de qualquer debito; custo so no servidor.
	if d.Rebirths >= Config.Rebirth.MaxRebirths then
		notificar(jogador, "Aviso", "Rebirth maximo atingido")
		return
	end
	local custo = Economy.CustoRebirth(d.Rebirths)
	if d.Nivel < Config.Rebirth.Nivel or d.Ouro < custo then
		notificar(jogador, "Aviso", "Rebirth exige Nv." .. Config.Rebirth.Nivel .. " e " .. custo .. " ouro")
		return
	end
	d.Ouro, d.Fragmentos, d.GearTier, d.Nivel, d.XP = 0, 0, 1, 1, 0
	d.Rebirths += 1
	d.Gemas += Config.Rebirth.Gemas
	darFerramenta(jogador, 1)
	if jogador.Character then
		atualizarPatente(jogador, jogador.Character)
	end
	AetherFx:FireClient(jogador, "Evolucao", "REBIRTH " .. d.Rebirths)
	notificar(jogador, "Aviso", "Rebirth " .. d.Rebirths .. ": +35% permanente!")
	sincronizar(jogador)
end

local function comprarRuna(jogador: Player, chave: string)
	local d = dadosJogador[jogador.UserId]
	local runa = Config.Runas[chave]
	if not d or not runa or d.Runas[chave] then
		return
	end
	if d.Gemas < runa.Preco then
		notificar(jogador, "Aviso", "Faltam gemas")
		return
	end
	d.Gemas -= runa.Preco
	d.Runas[chave] = true
	notificar(jogador, "Aviso", runa.Nome .. " ativada!")
	sincronizar(jogador)
end

local function resgatarCodigo(jogador: Player, codigo: string)
	local d = dadosJogador[jogador.UserId]
	local info = Config.Codigos[codigo]
	if not d or not info then
		notificar(jogador, "Aviso", "Codigo invalido")
		return
	end
	if d.CodigosResgatados[codigo] then
		notificar(jogador, "Aviso", "Codigo ja resgatado")
		return
	end
	d.CodigosResgatados[codigo] = true
	d.Ouro += info.Ouro
	d.Gemas += info.Gemas
	notificar(jogador, "Aviso", "Codigo resgatado!")
	sincronizar(jogador)
end

local function resgatarPresente(jogador: Player, indice: number)
	local d = dadosJogador[jogador.UserId]
	local info = Config.Presentes[indice]
	if not d or not info then
		return
	end
	if d.GiftsColetados[indice] then
		notificar(jogador, "Aviso", "Presente ja coletado")
		return
	end
	if os.time() - (sessaoInicio[jogador.UserId] or os.time()) < info.Tempo then
		notificar(jogador, "Aviso", "Ainda nao desbloqueado")
		return
	end
	d.GiftsColetados[indice] = true
	d.Ouro += info.Ouro
	d.Gemas += info.Gemas
	notificar(jogador, "Aviso", "Presente " .. indice .. " coletado!")
	sincronizar(jogador)
end

local function resgatarMissao(jogador: Player, indice: number)
	local d = dadosJogador[jogador.UserId]
	local m = d and d.Missoes[indice]
	if not m then
		return
	end
	local info = Config.Missoes[m.Tipo]
	if not info or m.Progresso < info.Meta then
		notificar(jogador, "Aviso", "Missao incompleta")
		return
	end
	d.Ouro += info.Ouro
	d.Gemas += info.Gemas
	m.Tipo = math.random(1, #Config.Missoes)
	m.Progresso = 0
	notificar(jogador, "Aviso", "Missao concluida!")
	sincronizar(jogador)
end

-- Meteoro colossal com HP compartilhado e recompensas.
local function danificarMeteoro(jogador: Player, dano: number)
	local m = meteorAtual
	if not m then
		return
	end
	local hp = m:GetAttribute("HP") :: number?
	if not hp or hp <= 0 then
		return
	end
	local d = dadosJogador[jogador.UserId]
	local poder = d and Config.Gear[d.GearTier].Poder or 1
	-- Poder entra limitado (1..3): 10 a 30 golpes, sem one-shot no tier 5.
	hp -= dano * math.clamp(poder, 1, 3) * 100
	m:SetAttribute("HP", math.max(0, hp))
	contribuidores[jogador.UserId] = true
	local etiqueta = m:FindFirstChild("Etiqueta")
	local texto = etiqueta and etiqueta:FindFirstChild("Texto")
	if texto and texto:IsA("TextLabel") then
		texto.Text = "METEORO ETÉREO  " .. math.ceil(math.max(0, hp)) .. " / " .. Config.Meteoro.Vida
	end
	if hp <= 0 then
		for userId, _ in pairs(contribuidores) do
			local alvo = Players:GetPlayerByUserId(userId)
			local dados = dadosJogador[userId]
			if alvo and dados then
				local poderGear = Config.Gear[dados.GearTier].Poder
				local ganho = math.floor(Config.Meteoro.BonusFragmentos * poderGear * 5)
				local livre = capacidade(alvo, dados) - dados.Fragmentos
				local recebido = math.max(0, math.min(ganho, livre))
				dados.Fragmentos += recebido
				dados.Gemas += Config.Meteoro.Gemas
				buffMeteoro[userId] = os.clock() + Config.Meteoro.BuffDuracao
				if math.random() < Config.Meteoro.ChancePet then
					local chave = Economy.ChavePet(Config.PetExclusivo.Nome)
					dados.InventarioPets[chave] = (dados.InventarioPets[chave] or 0) + 1
					notificar(alvo, "Aviso", "Pet exclusivo: Fragmento Estelar!")
				end
				notificar(
					alvo,
					"Aviso",
					"+"
						.. recebido
						.. " fragmentos e x"
						.. Config.Meteoro.BuffMultiplicador
						.. " por "
						.. Config.Meteoro.BuffDuracao
						.. "s"
				)
				-- Mochila lotada: a recompensa é clampada e o jogador precisa saber.
				if recebido < ganho then
					notificar(alvo, "Aviso", "Mochila cheia! Venda na Forja.")
				end
				sincronizar(alvo)
			end
		end
		contribuidores = {}
		AetherNotify:FireAllClients("Anuncio", "O meteoro se desfez! Recompensas distribuidas.")
		m:Destroy()
		meteorAtual = nil
	end
end

local function spawnMeteor()
	if meteorAtual then
		return
	end
	-- Círculo de alerta no chão, 3 s antes da queda.
	local centro = Vector3.new(math.random(-70, 70), 0, math.random(-70, 70))
	local raio = Config.Meteoro.RaioQueda
	local alerta = Instance.new("Part")
	alerta.Name = "AlertaMeteoro"
	alerta.Shape = Enum.PartType.Cylinder
	alerta.Size = Vector3.new(0.4, raio * 2, raio * 2)
	alerta.CFrame = CFrame.new(centro.X, 1.3, centro.Z) * CFrame.Angles(0, 0, math.rad(90))
	alerta.Color = Color3.fromRGB(255, 70, 70)
	alerta.Material = Enum.Material.Neon
	alerta.Transparency = 0.35
	alerta.Anchored = true
	alerta.CanCollide = false
	alerta.CanTouch = false
	alerta.CanQuery = false
	alerta.Parent = workspace
	AetherNotify:FireAllClients("Anuncio", "☄️ METEORO A CAMINHO! Saia do círculo vermelho.")
	task.delay(Config.Meteoro.Alerta, function()
		if alerta.Parent then
			alerta:Destroy()
		end
	end)

	-- Rocha minerável: 7–9 studs, cai do alto e assenta no chão.
	local tam = math.random(Config.Meteoro.TamanhoMin + 1, Config.Meteoro.TamanhoMax + 1)
	local m = Instance.new("Part")
	m.Name = "MeteoroColossal"
	m.Shape = Enum.PartType.Ball
	m.Size = Vector3.new(tam, tam, tam)
	m.Position = Vector3.new(centro.X, 60, centro.Z)
	m.Color = Color3.fromRGB(58, 50, 48)
	m.Material = Enum.Material.Slate
	m.Anchored = true
	m.CanCollide = false
	m:SetAttribute("HP", Config.Meteoro.Vida)
	m.Parent = workspace
	meteorAtual = m
	-- Brasa interna: luz curta e fumaça, sem tingir a rocha inteira de amarelo.
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness, luz.Parent = Color3.fromRGB(255, 120, 40), 34, 3, m
	local brasa = Instance.new("ParticleEmitter")
	brasa.Color, brasa.Rate, brasa.Lifetime, brasa.Speed, brasa.Size, brasa.Parent =
		ColorSequence.new(Color3.fromRGB(255, 110, 30)),
		14,
		NumberRange.new(0.4, 0.9),
		NumberRange.new(1, 3),
		NumberSequence.new(0.3),
		m
	local fumaca = Instance.new("ParticleEmitter")
	fumaca.Color, fumaca.Rate, fumaca.Lifetime, fumaca.Speed, fumaca.Size, fumaca.Parent =
		ColorSequence.new(Color3.fromRGB(70, 62, 58)),
		10,
		NumberRange.new(2, 4),
		NumberRange.new(1, 3),
		NumberSequence.new(2),
		m
	local bg = Instance.new("BillboardGui")
	bg.Name, bg.Size, bg.StudsOffsetWorldSpace, bg.AlwaysOnTop, bg.LightInfluence, bg.MaxDistance =
		"Etiqueta", UDim2.fromScale(12, 2.4), Vector3.new(0, tam / 2 + 3, 0), false, 0.2, 38
	local label = Instance.new("TextLabel")
	label.Name, label.Size, label.BackgroundTransparency, label.Text, label.TextColor3, label.TextScaled, label.Font, label.TextStrokeTransparency, label.Parent =
		"Texto",
		UDim2.new(1, 0, 1, 0),
		1,
		"METEORO ETÉREO  " .. Config.Meteoro.Vida .. " / " .. Config.Meteoro.Vida,
		Color3.new(1, 1, 1),
		true,
		Enum.Font.GothamBold,
		0.4,
		bg
	bg.Parent = m

	local queda = TweenService:Create(
		m,
		TweenInfo.new(0.7, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
		{ Position = Vector3.new(centro.X, tam / 2 + 1, centro.Z) }
	)
	task.delay(Config.Meteoro.Alerta, function()
		if meteorAtual ~= m then
			return
		end
		queda:Play()
		queda.Completed:Wait()
		if meteorAtual ~= m then
			return
		end
		m.CanCollide = true
		-- Crosta: lascas de basalto em volta do núcleo, só depois de assentar.
		for i = 1, 5 do
			local angulo = i * (math.pi * 2 / 5) + 0.4
			local lasca = Instance.new("Part")
			lasca.Name = "CrostaMeteoro"
			lasca.Size = Vector3.new(1.6, 1.2, 1.4)
			lasca.CFrame = CFrame.new(
				m.Position + Vector3.new(math.cos(angulo) * (tam * 0.62), -tam * 0.2, math.sin(angulo) * (tam * 0.62))
			) * CFrame.Angles(angulo, i * 0.7, angulo * 0.4)
			lasca.Color = Color3.fromRGB(48, 41, 39)
			lasca.Material = Enum.Material.Slate
			lasca.Anchored = true
			lasca.CanCollide = false
			lasca.CanTouch = false
			lasca.CanQuery = false
			lasca.Parent = m
		end
		local cd = Instance.new("ClickDetector")
		cd.MaxActivationDistance = 40
		cd.Parent = m
		cd.MouseClick:Connect(function(jogador)
			danificarMeteoro(jogador, 1)
		end)
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Minerar Meteoro"
		pp.ObjectText = "Meteoro Etéreo"
		pp.MaxActivationDistance = 14
		pp.HoldDuration = 0
		pp.RequiresLineOfSight = false
		pp.Enabled = true
		pp.Parent = m
		pp.Triggered:Connect(function(jogador)
			danificarMeteoro(jogador, 1)
		end)
	end)
	task.delay(Config.Meteoro.Alerta + 60, function()
		if meteorAtual == m then
			contribuidores = {}
			m:Destroy()
			meteorAtual = nil
		end
	end)
end

-- Frenesi Etéreo: ativa o x2 curto com recarga por jogador.
local function ativarFrenesi(jogador: Player)
	local agora = os.clock()
	if agora - (frenesiCooldown[jogador.UserId] or 0) < FRENESI.Cooldown then
		notificar(jogador, "Aviso", "Frenesi em recarga")
		return
	end
	frenesiCooldown[jogador.UserId] = agora
	frenesiAtivo[jogador.UserId] = agora + FRENESI.Duracao
	notificar(jogador, "Aviso", "FRENESI ETEREO! x" .. FRENESI.Multiplicador .. " por " .. FRENESI.Duracao .. "s")
end

-- Upgrade de inventário: desconta só o custo, nunca reescreve o saldo.
local function comprarUpgrade(jogador: Player, chave: string)
	local d = dadosJogador[jogador.UserId]
	local info = Config.Upgrades[chave]
	if not d or not info then
		return
	end
	local nivel = math.floor(d.Upgrades[chave] or 0)
	if nivel >= info.MaxLevel then
		notificar(jogador, "Aviso", "NIVEL MAXIMO")
		return
	end
	local custo = Economy.CustoUpgrade(chave, nivel)
	if custo ~= custo or custo == math.huge or custo < 0 then
		return
	end
	-- Saldo bruto: o sanitize só entra para barrar NaN/inf/negativo.
	local saldo = if d.Ouro ~= d.Ouro or d.Ouro < 0 then 0 else d.Ouro
	if saldo < custo then
		notificar(jogador, "Aviso", "Faltam " .. (custo - saldo) .. " ouro")
		return
	end
	d.Ouro = saldo - custo
	d.Upgrades[chave] = nivel + 1
	if chave == "Velocidade" and jogador.Character then
		local h = jogador.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.WalkSpeed = velocidade(jogador, d)
		end
	end
	notificar(jogador, "Aviso", info.Nome .. " Nv." .. (nivel + 1) .. " por " .. custo .. " ouro")
	sincronizar(jogador)
end

-- Comandos validados do cliente.
AetherEvent.OnServerEvent:Connect(function(jogador, acao, carga, extra)
	if type(acao) ~= "string" or not dadosJogador[jogador.UserId] then
		return
	end
	if acao == "Extrair" and typeof(carga) == "Instance" then
		extrair(jogador, carga, extra == true)
	elseif acao == "Vender" then
		vender(jogador)
	elseif acao == "EvoluirGear" then
		evoluirGear(jogador)
	elseif acao == "ComprarOvo" and type(carga) == "string" then
		comprarOvo(jogador, carga)
	elseif acao == "Pet" then
		acaoPet(jogador, carga)
	elseif acao == "Fusao" and type(carga) == "string" then
		fundirPet(jogador, carga)
	elseif acao == "Rebirth" then
		rebirth(jogador)
	elseif acao == "Runa" and type(carga) == "string" then
		comprarRuna(jogador, carga)
	elseif acao == "Codigo" and type(carga) == "string" then
		resgatarCodigo(jogador, carga)
	elseif acao == "Presente" and type(carga) == "number" then
		resgatarPresente(jogador, carga)
	elseif acao == "Missao" and type(carga) == "number" then
		resgatarMissao(jogador, carga)
	elseif acao == "Upgrade" and type(carga) == "string" then
		comprarUpgrade(jogador, carga)
	elseif acao == "DispararMeteoro" then
		spawnMeteor()
	elseif acao == "Frenesi" then
		ativarFrenesi(jogador)
	end
end)

-- Resolve o BasePart real de um cristal (Model cluster ou Part direto).
local function parteDoCristal(c: Instance): BasePart?
	if c:IsA("BasePart") then
		return c
	end
	local interno = c:FindFirstChild(c.Name)
	if interno and interno:IsA("BasePart") then
		return interno
	end
	if c:IsA("Model") and c.PrimaryPart then
		return c.PrimaryPart
	end
	return nil
end

-- Liga prompts e cliques das estações e cristais.
for _, c in ipairs(cristaisFolder:GetChildren()) do
	local alvo = parteDoCristal(c)
	if alvo then
		local cd = alvo:FindFirstChildOfClass("ClickDetector")
		local pp = alvo:FindFirstChildOfClass("ProximityPrompt")
		if cd then
			cd.MouseClick:Connect(function(j)
				extrair(j, alvo, false)
			end)
		end
		if pp then
			pp.Triggered:Connect(function(j)
				extrair(j, alvo, false)
			end)
		end
	end
end
-- Prompts das estações: busca tolerante a nomes ausentes.
for _, nomeForja in ipairs({ "Forja", "ForjaZ2", "ForjaZ3" }) do
	local estacaoForja = estacoes:FindFirstChild(nomeForja)
	local forjaParte: BasePart? = if estacaoForja and estacaoForja:IsA("BasePart") then estacaoForja else nil
	local ppForja = forjaParte and forjaParte:FindFirstChildOfClass("ProximityPrompt")
	if ppForja then
		ppForja.Triggered:Connect(function(j)
			vender(j, forjaParte)
		end)
	end
end
local estacaoBancada = estacoes:FindFirstChild("BancadaGear")
local ppBancada = estacaoBancada and estacaoBancada:FindFirstChildOfClass("ProximityPrompt")
if ppBancada then
	ppBancada.Triggered:Connect(function(j)
		notificar(j, "AbrirBancada", true)
	end)
end
local estacaoFusao = estacoes:FindFirstChild("MaquinaFusao")
local ppFusao = estacaoFusao and estacaoFusao:FindFirstChildOfClass("ProximityPrompt")
if ppFusao then
	ppFusao.Triggered:Connect(function(j)
		notificar(j, "AbrirFusao", true)
	end)
end
local estacaoAltar = estacoes:FindFirstChild("AltarRebirth")
local ppAltar = estacaoAltar and estacaoAltar:FindFirstChildOfClass("ProximityPrompt")
if ppAltar then
	ppAltar.Triggered:Connect(function(j)
		notificar(j, "AbrirRebirth", true)
	end)
end
local estacaoBau = estacoes:FindFirstChild("BauVIP")
local ppBau = estacaoBau and estacaoBau:FindFirstChildOfClass("ProximityPrompt")
if ppBau then
	ppBau.Triggered:Connect(function(j)
		if not Monetization.possui(j, "ImperadorVIP") then
			notificar(j, "Aviso", "Apenas Imperador VIP")
			return
		end
		local d = dadosJogador[j.UserId]
		if d then
			d.Gemas += 15
		end
		notificar(j, "Aviso", "Baú VIP: +15 Gemas")
		sincronizar(j)
	end)
end

local barreira = estacoes:FindFirstChild("BarreiraVIP")
-- Só conecta Touched se a barreira for mesmo uma BasePart.
local barreiraParte: BasePart? = if barreira and barreira:IsA("BasePart") then barreira else nil
if barreiraParte then
	barreiraParte.Touched:Connect(function(outro)
		local humanoide = outro.Parent and outro.Parent:FindFirstChildOfClass("Humanoid")
		if not humanoide then
			return
		end
		local j = Players:GetPlayerFromCharacter(humanoide.Parent)
		if not j then
			return
		end
		if not Monetization.possui(j, "ImperadorVIP") then
			local hrp = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				hrp.CFrame = CFrame.new(Config.Zonas[1].Centro + Vector3.new(0, 4, -28))
			end
			notificar(j, "Aviso", "Sala VIP: requer Imperador VIP")
		end
	end)
end
for _, chave in ipairs({ "Pedra", "Cristalino", "Cosmico" }) do
	local ped = estacoes:FindFirstChild("Ovo_" .. chave)
	local alvo = ped
	if ped and not ped:IsA("BasePart") then
		alvo = ped:FindFirstChild("Pedestal") or ped:FindFirstChildOfClass("BasePart")
	end
	local pp = alvo and alvo:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		pp.Triggered:Connect(function(j)
			comprarOvo(j, chave)
		end)
	end
end

-- Piso de resgate: quem cair no vazio volta ao spawn.
local pisoResgate = root:FindFirstChild("PisoResgate")
if pisoResgate and pisoResgate:IsA("BasePart") then
	pisoResgate.Touched:Connect(function(outro)
		local humanoide = outro.Parent and outro.Parent:FindFirstChildOfClass("Humanoid")
		if not humanoide then
			return
		end
		local j = Players:GetPlayerFromCharacter(humanoide.Parent)
		if not j then
			return
		end
		local hrp = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			hrp.CFrame = CFrame.new(Config.Zonas[1].Centro + Vector3.new(0, 4, -28))
		end
	end)
end

-- Portais com bloqueio por nível.
for _, portal in ipairs(estacoes:GetChildren()) do
	if portal:IsA("BasePart") and string.sub(portal.Name, 1, 6) == "Portal" then
		portal.Touched:Connect(function(outro)
			local humanoide = outro.Parent and outro.Parent:FindFirstChildOfClass("Humanoid")
			if not humanoide then
				return
			end
			local j = Players:GetPlayerFromCharacter(humanoide.Parent)
			local d = j and dadosJogador[j.UserId]
			if not d or not j then
				return
			end
			if os.clock() - (ultimoPortal[j.UserId] or 0) < 3 then
				return
			end
			ultimoPortal[j.UserId] = os.clock()
			local hrp = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not hrp then
				return
			end
			local req = portal:GetAttribute("NivelRequerido") :: number?
			local reqOuro = portal:GetAttribute("OuroRequerido") :: number?
			local reqRebirth = portal:GetAttribute("RebirthRequerido") :: number?
			local falta: string? = nil
			if req and d.Nivel < req then
				falta = "Nivel " .. req
			elseif reqOuro and reqOuro > 0 and d.Ouro < reqOuro then
				falta = reqOuro .. " ouro"
			elseif reqRebirth and reqRebirth > 0 and d.Rebirths < reqRebirth then
				falta = reqRebirth .. " rebirth"
			end
			if falta then
				hrp.CFrame = CFrame.new(Config.Zonas[1].Centro + Vector3.new(0, 4, -28))
				notificar(j, "Aviso", "Requer " .. falta .. "!")
			else
				local zi = portal:GetAttribute("Zona") :: number?
				local z = zi and Config.Zonas[zi]
				if z then
					-- Chega ao lado da forja central, nunca em cima dela.
					hrp.CFrame = CFrame.new(z.Centro + Vector3.new(16, 4, 0))
					notificar(j, "Aviso", "Bem-vindo a " .. z.Nome .. "!")
				end
			end
		end)
	end
end

-- Animação contínua: pets em arco, núcleo de fusão e meteoro girando.
local anguloMundo = 0
RunService.Heartbeat:Connect(function(dt)
	anguloMundo += dt
	local nucleo = estacoes:FindFirstChild("NucleoFusao")
	if nucleo and nucleo:IsA("BasePart") then
		nucleo.Rotation = Vector3.new(0, anguloMundo * 60, 0)
	end
	if meteorAtual then
		meteorAtual.Rotation = Vector3.new(anguloMundo * 20, anguloMundo * 35, 0)
	end
	for userId, corpos in pairs(petCorpos) do
		local j = Players:GetPlayerByUserId(userId)
		local hrp = j and j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			local total = 0
			for _, _ in pairs(corpos) do
				total += 1
			end
			local i = 0
			for _, corpo in pairs(corpos) do
				i += 1
				local x = (i - 1) * 2.6 - (total - 1) * 1.3
				corpo.CFrame =
					corpo.CFrame:Lerp(hrp.CFrame * CFrame.new(x, 3 + math.sin(anguloMundo * 2 + i) * 0.4, -4), 0.12)
			end
		end
	end
end)

-- Runa Magnetica: extrai automaticamente o cristal mais próximo.
task.spawn(function()
	while true do
		task.wait(1)
		for userId, d in pairs(dadosJogador) do
			if d.Runas.Magnetica then
				local j = Players:GetPlayerByUserId(userId)
				local hrp = j and j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp then
					local melhor, menor = nil, Config.Runas.Magnetica.Alcance
					for _, c in ipairs(cristaisFolder:GetChildren()) do
						local alvo = parteDoCristal(c)
						if alvo and (alvo:GetAttribute("Vida") or 0) > 0 then
							local dist = (hrp.Position - alvo.Position).Magnitude
							if dist < menor then
								melhor, menor = alvo, dist
							end
						end
					end
					if melhor then
						extrair(j, melhor, false, true)
					end
				end
			end
		end
	end
end)

-- Meteoro periódico.
task.spawn(function()
	while true do
		task.wait(Config.Meteoro.Intervalo)
		spawnMeteor()
	end
end)

-- Comandos exclusivos de Game Passes, todos validados no servidor.
Monetization.registrar("VenderAgora", function(jogador)
	if not Monetization.possui(jogador, "MestreForja") then
		notificar(jogador, "Aviso", "Requer Mestre Forja (10 R$)")
		return
	end
	vender(jogador)
end)

Monetization.registrar("Abrir3x", function(jogador, carga)
	if not Monetization.possui(jogador, "TriploOvoAuto") or type(carga) ~= "string" then
		return
	end
	local ovo = Config.Ovos[carga]
	local d = dadosJogador[jogador.UserId]
	if not ovo or not d then
		return
	end
	local custo = ovo.Preco * 3
	if d.Ouro < custo then
		notificar(jogador, "Aviso", "Faltam " .. (custo - d.Ouro) .. " ouro")
		return
	end
	d.Ouro -= custo
	for _ = 1, 3 do
		local pet = Economy.RolarPet(carga, d.Runas.Sorte == true or Monetization.sorteDivina(jogador))
		if pet then
			local chave = Economy.ChavePet(pet.Nome)
			d.InventarioPets[chave] = (d.InventarioPets[chave] or 0) + 1
			atualizarMissoes(jogador, "Ovos", 1)
		end
	end
	AetherFx:FireClient(jogador, "Eclosao", { Nome = "3 pets!", Raridade = "Triplo" })
	sincronizar(jogador)
end)

Monetization.registrar("BauVIP", function(jogador)
	if not Monetization.possui(jogador, "ImperadorVIP") then
		notificar(jogador, "Aviso", "Apenas Imperador VIP")
		return
	end
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	d.Gemas += 15
	notificar(jogador, "Aviso", "Baú VIP: +15 Gemas")
	sincronizar(jogador)
end)

Players.PlayerAdded:Connect(function(jogador)
	local d = DataManager.carregar(jogador.UserId)
	dadosJogador[jogador.UserId] = d
	petCorpos[jogador.UserId] = {}
	sessaoInicio[jogador.UserId] = os.time()
	Monetization.carregar(jogador)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = jogador
	for _, nome in ipairs({ "Ouro", "Fragmentos", "Nivel", "Gemas" }) do
		local v = Instance.new("IntValue")
		v.Name = nome
		v.Value = if nome == "Ouro"
			then d.Ouro
			elseif nome == "Fragmentos" then d.Fragmentos
			elseif nome == "Gemas" then d.Gemas
			else d.Nivel
		v.Parent = stats
	end

	-- Entrega a Tool mesmo quando o personagem já existe (Play solo).
	task.spawn(function()
		if jogador:WaitForChild("Backpack", 15) then
			darFerramenta(jogador, d.GearTier)
		end
	end)

	jogador.CharacterAdded:Connect(function(personagem)
		local hrp = personagem:WaitForChild("HumanoidRootPart") :: BasePart
		local bg = Instance.new("BillboardGui")
		-- Patente em studs, visível só de perto.
		bg.Name, bg.Size, bg.StudsOffsetWorldSpace, bg.AlwaysOnTop, bg.LightInfluence, bg.MaxDistance =
			"Patente", UDim2.fromScale(6.5, 1.2), Vector3.new(0, 2.8, 0), false, 0.2, 45
		local label = Instance.new("TextLabel")
		label.Name, label.Size, label.BackgroundTransparency, label.TextScaled, label.Font, label.TextColor3, label.TextStrokeTransparency, label.Parent =
			"Texto", UDim2.new(1, 0, 1, 0), 1, true, Enum.Font.GothamBold, Color3.fromRGB(255, 220, 120), 0.4, bg
		bg.Parent = hrp
		atualizarPatente(jogador, personagem)
		local humanoide = personagem:WaitForChild("Humanoid") :: Humanoid
		humanoide.WalkSpeed = velocidade(jogador, d)
		if Monetization.possui(jogador, "PassoVeloz") then
			local rastro = Instance.new("ParticleEmitter")
			rastro.Color = ColorSequence.new(Color3.fromRGB(120, 220, 255))
			rastro.Rate, rastro.Lifetime, rastro.Size, rastro.Parent =
				20, NumberRange.new(0.3, 0.7), NumberSequence.new(0.3), hrp
		end
		if Monetization.possui(jogador, "ImperadorVIP") then
			label.Text = "[VIP] " .. label.Text
			label.TextColor3 = Color3.fromRGB(255, 215, 80)
			local aura = Instance.new("ParticleEmitter")
			aura.Color = ColorSequence.new(Color3.fromRGB(190, 120, 255))
			aura.Rate, aura.Lifetime, aura.Speed, aura.Size, aura.Parent =
				40, NumberRange.new(1, 2), NumberRange.new(2, 5), NumberSequence.new(0.6), hrp
		end
		darFerramenta(jogador, d.GearTier)
		reconstruirPets(jogador)
	end)
	sincronizar(jogador)
end)

Players.PlayerRemoving:Connect(function(jogador)
	local d = dadosJogador[jogador.UserId]
	if d then
		DataManager.salvar(jogador.UserId, d)
	end
	for chave, _ in pairs(petCorpos[jogador.UserId] or {}) do
		removerPetModelo(jogador, chave)
	end
	dadosJogador[jogador.UserId] = nil
	petCorpos[jogador.UserId] = nil
	combos[jogador.UserId] = nil
	contribuidores[jogador.UserId] = nil
end)

task.spawn(function()
	while true do
		task.wait(60)
		for userId, dados in pairs(dadosJogador) do
			DataManager.salvar(userId, dados)
		end
	end
end)
game:BindToClose(function()
	for userId, dados in pairs(dadosJogador) do
		DataManager.salvar(userId, dados)
	end
end)

-- API de teste: só existe no Studio e nunca é criada em produção.
if RunService:IsStudio() then
	local Setores: { [string]: (DataManager.Dados, any) -> () } = {
		Ouro = function(d, v)
			d.Ouro = tonumber(v) or d.Ouro
		end,
		Nivel = function(d, v)
			d.Nivel = tonumber(v) or d.Nivel
		end,
		XP = function(d, v)
			d.XP = tonumber(v) or d.XP
		end,
		Gemas = function(d, v)
			d.Gemas = tonumber(v) or d.Gemas
		end,
		Fragmentos = function(d, v)
			d.Fragmentos = tonumber(v) or d.Fragmentos
		end,
		Rebirths = function(d, v)
			local n = tonumber(v)
			if n then
				d.Rebirths = math.floor(
					math.clamp(Economy.SanitizeNumber(n, Config.Rebirth.MaxRebirths), 0, Config.Rebirth.MaxRebirths)
				)
			end
		end,
		GearTier = function(d, v)
			local n = tonumber(v)
			if n then
				d.GearTier = math.floor(math.clamp(Economy.SanitizeNumber(n, #Config.Gear), 1, #Config.Gear))
			end
		end,
		Upgrades = function(d, v)
			-- Payload de teste: cada chave respeita o MaxLevel da config.
			if type(v) ~= "table" then
				return
			end
			local t = v :: { [any]: any }
			-- Sem escrita dinâmica: enumera as 4 chaves explicitamente.
			local function limitar(chave: string, atual: number): number
				local info = Config.Upgrades[chave]
				if type(t[chave]) ~= "number" or not info then
					return atual
				end
				return math.clamp(
					math.floor(Economy.SanitizeNumber(t[chave] :: number, info.MaxLevel)),
					0,
					info.MaxLevel
				)
			end
			d.Upgrades.Mochila = limitar("Mochila", d.Upgrades.Mochila)
			d.Upgrades.Inventario = limitar("Inventario", d.Upgrades.Inventario)
			d.Upgrades.Velocidade = limitar("Velocidade", d.Upgrades.Velocidade)
			d.Upgrades.SlotPet = limitar("SlotPet", d.Upgrades.SlotPet)
		end,
		InventarioPets = function(d, v)
			if type(v) ~= "table" then
				return
			end
			-- Reconstrói o inventário validando chave e quantidade.
			local t = v :: { [any]: any }
			local novo: { [string]: number } = {}
			for chave, valor in pairs(t) do
				if type(chave) == "string" and type(valor) == "number" then
					novo[chave] = valor
				end
			end
			d.InventarioPets = novo
		end,
	}

	local teste = Instance.new("RemoteFunction")
	teste.Name = "AetherTeste"
	teste.Parent = ReplicatedStorage
	teste.OnServerInvoke = function(jogador: Player, acao: string, carga: any)
		local d = dadosJogador[jogador.UserId]
		if not d then
			return nil
		end
		if acao == "seed" and type(carga) == "table" then
			for chave, valor in pairs(carga) do
				local setor = Setores[chave]
				if setor then
					setor(d, valor)
				end
			end
			if jogador.Character then
				atualizarPatente(jogador, jogador.Character)
			end
			sincronizar(jogador)
			return true
		elseif acao == "meteoro" then
			-- Gancho de teste: aplica um golpe e devolve o HP restante.
			danificarMeteoro(jogador, 1)
			local m = meteorAtual
			return if m then m:GetAttribute("HP") else nil
		elseif acao == "estado" then
			local humanoide = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
			return {
				Ouro = d.Ouro,
				Nivel = d.Nivel,
				XP = d.XP,
				Gemas = d.Gemas,
				Fragmentos = d.Fragmentos,
				Rebirths = d.Rebirths,
				GearTier = d.GearTier,
				Upgrades = d.Upgrades,
				InventarioPets = d.InventarioPets,
				WalkSpeed = if humanoide then humanoide.WalkSpeed else 0,
			}
		end
		return nil
	end
end

return true
