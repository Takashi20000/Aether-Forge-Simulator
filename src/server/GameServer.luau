--!strict
-- Sync Rojo: 2026-12-04 Fase 1 (boot GetPlayers + admin)
-- Servidor autoritativo do Aether Forge: todas as regras e validações vivem aqui.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local PhysicsService = game:GetService("PhysicsService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("GameConfig"))
local Economy = require(Shared:WaitForChild("Economy"))
local Builder = require(script.Parent.WorldBuilder)
local DataManager = require(script.Parent.DataManager)
local RebirthService = require(script.Parent.core.RebirthService)
local BoostService = require(script.Parent.core.BoostService)
local ProcessReceiptService = require(script.Parent.core.ProcessReceiptService)
local Monetization = require(script.Parent.MonetizationServer)
local QuestService = require(script.Parent.core.QuestService)
local RoletaService = require(script.Parent.core.RoletaService)
local AdminService = require(script.Parent.core.AdminService)
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local RoletaConfig = require(Shared:WaitForChild("config"):WaitForChild("RoletaConfig"))
local DiarioConfig = require(Shared:WaitForChild("config"):WaitForChild("DiarioConfig"))
local Retencao = require(Shared:WaitForChild("Retencao"))
local Validadores = require(Shared:WaitForChild("Validadores"))
local RateLimit = require(Shared:WaitForChild("RateLimit"))
local ModelFactory = require(Shared:WaitForChild("ModelFactory"))
local ValidacaoMineracao = require(Shared:WaitForChild("ValidacaoMineracao"))
local Analytics = require(script.Parent.AnalyticsService)

-- Whitelist de admin carregada uma única vez no boot do servidor.
AdminService.Iniciar()
-- F8: cota de analytics e flush periodico (no-op em Studio/Lune, sem loop).
Analytics.Iniciar()

-- O código é a fonte da verdade: reconstrói o runtime sem duplicar o mapa fixo.
Builder.build()
local root = workspace:WaitForChild("AetherForge") :: Folder
local cristaisFolder = root:WaitForChild("Cristais") :: Folder
-- Mapa híbrido: as estações vêm do cenário fixo; no modo antigo, do runtime.
local mapaFixo = workspace:FindFirstChild("MapaFixo")
-- No modo híbrido o runtime não cria Estacoes: elas vêm do cenário fixo.
local estacoesDoMapa = if mapaFixo then mapaFixo:FindFirstChild("Estacoes") else nil
local baseEstacoes = estacoesDoMapa or root:FindFirstChild("Estacoes", true)
assert(baseEstacoes and baseEstacoes:IsA("Folder"), "Estacoes ausente no mapa")
local estacoes = baseEstacoes :: Folder

local pastaPets = root:FindFirstChild("Pets") :: Folder?
local petsFolder: Folder
if pastaPets then
	petsFolder = pastaPets
else
	petsFolder = Instance.new("Folder")
	petsFolder.Name = "Pets"
	petsFolder.Parent = root
end

-- Moeda gigante do hub: o visual 3D nasce aqui; o giro é local no cliente.
task.spawn(function()
	local moeda = ModelFactory.moeda()
	if not moeda then
		return
	end
	local praca = mapaFixo and mapaFixo:FindFirstChild("PracaCentral")
	local centro = Vector3.new(0, 0, 0)
	if praca and praca:IsA("BasePart") then
		centro = praca.Position
	elseif praca and praca:IsA("Model") then
		centro = praca:GetPivot().Position
	end
	-- Marco decorativo lateral: pequeno e assentado no chao (sem flutuar gigante no spawn).
	moeda:ScaleTo(1)
	local cf, size = moeda:GetBoundingBox()
	local maior = math.max(size.X, size.Y, size.Z, 0.001)
	local alvoStuds = 2.0
	moeda:ScaleTo(alvoStuds / maior)
	cf, size = moeda:GetBoundingBox()
	local yBase = 1
	local alvo = CFrame.new(centro + Vector3.new(22, 0, -10))
	local offsetY = yBase - (cf.Position.Y - size.Y / 2)
	moeda:PivotTo(alvo * CFrame.new(0, offsetY + size.Y / 2, 0))
	for _, d in ipairs(moeda:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	local pasta = root:FindFirstChild("Moedas")
	moeda.Parent = if pasta then pasta else root
end)

local AetherEvent = Instance.new("RemoteEvent")
AetherEvent.Name = "AetherEvent"
AetherEvent.Parent = ReplicatedStorage
local AetherNotify = Instance.new("RemoteEvent")
AetherNotify.Name = "AetherNotify"
AetherNotify.Parent = ReplicatedStorage
local AetherFx = Instance.new("RemoteEvent")
AetherFx.Name = "AetherFx"
AetherFx.Parent = ReplicatedStorage
-- Status público do evento de Éter para o menu do Santuário (atributos replicam).
local EterStatus = Instance.new("Folder")
EterStatus.Name = "EterStatus"
EterStatus:SetAttribute("Ativo", false)
EterStatus:SetAttribute("Restante", Config.Eter.PrimeiroAtraso)
EterStatus:SetAttribute("Vida", Config.Eter.MaxHP)
EterStatus:SetAttribute("MaxVida", Config.Eter.MaxHP)
EterStatus:SetAttribute("Zona", Config.Eter.Zona)
EterStatus.Parent = ReplicatedStorage

local dadosJogador: { [number]: DataManager.Dados } = {}
local cooldowns: { [number]: number } = {}
-- Lista por índice: permite várias cópias do mesmo pet equipadas.
local petCorpos: { [number]: { BasePart } } = {}
local combos: { [number]: { [number]: number } } = {}
local sessaoInicio: { [number]: number } = {}
local contribuidores: { [number]: boolean } = {}
local meteorAtual: BasePart? = nil
local meteorModelo: Model? = nil
local buffMeteoro: { [number]: number } = {}
-- Cristal de Éter Instável: instância única do evento e buff de dano por jogador.
local eterAtual: Model? = nil
local buffEter: { [number]: number } = {}
-- Agenda do evento: quebrar o cristal adia o próximo ciclo em vez de ressuscitar na hora.
local proximoEter = os.clock() + Config.Eter.PrimeiroAtraso
-- Frenesi Etéreo: x2 por 15 s, recarga de 120 s por jogador.
local FRENESI = { Duracao = 15, Multiplicador = 2, Cooldown = 120 }
local frenesiAtivo: { [number]: number } = {}
-- Frenesi global de admin: multiplicador de ouro por N minutos (não mexe no normal).
local frenesiAdmin: { Multiplicador: number, Expira: number }? = nil

local function multFrenesiAdmin(): number
	local f = frenesiAdmin
	if f and os.clock() < f.Expira then
		return f.Multiplicador
	end
	return 1
end
-- Cooldown de abertura de ovos (memoria de servidor; nao vai para o save).
local ultimaAbertura: { [number]: number } = {}
local frenesiCooldown: { [number]: number } = {}
-- Hardening de rede: rate limit por jogador, cooldowns de evento e single-flight VIP.
local janelaEventos: { [number]: { Inicio: number, Contagem: number } } = {}
local cooldownMeteoro: { [number]: number } = {}
local cooldownSantuario: { [number]: number } = {}
local vipEmAndamento: { [number]: boolean } = {}
local vipAgendado: { [number]: boolean } = {}
local vipUltimo: { [number]: number } = {}
local filtrosPet: { [number]: { Filtro: RaycastParams, Char: Model? } } = {}
-- F8: rate limit granular por jogador/acao (10 buckets) e fila de analytics.
local rateLimites: { [number]: RateLimit.Estado } = {}
local LIMITE_EVENTOS_POR_SEGUNDO = 20
-- Extrator na mão: 15% mais rápido, além do +50% de rendimento.
local VELOCIDADE_EXTRATOR = 0.15
-- Preenchida na seção VIP, mas usada pelo AetherEvent e pelo respawn.
local atualizarVIP: (Player) -> () = function() end

-- Junta recompensas em texto natural: "A, B e C".
local function listaRecompensas(partes: { string }): string
	if #partes == 0 then
		return ""
	end
	if #partes == 1 then
		return partes[1]
	end
	return table.concat(partes, ", ", 1, #partes - 1) .. " e " .. partes[#partes]
end

local function notificar(jogador: Player, acao: string, carga: any)
	AetherNotify:FireClient(jogador, acao, carga)
end

-- Aviso unico de extrator ausente: alimenta o toast e a seta do HUD, sem FX de mineracao.
local function alertarSemExtrator(jogador: Player, texto: string)
	notificar(jogador, "Aviso", texto)
	AetherFx:FireClient(jogador, "Alerta", { Texto = texto, Motivo = "SemExtrator" })
end

-- Jogador vivo: personagem e Humanoid com vida positiva.
local function jogadorVivo(jogador: Player): boolean
	local personagem = jogador.Character
	if not personagem then
		return false
	end
	local humanoid = personagem:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- Snapshot das Tools: a mao equipada (Character) decide; a mochila (Backpack) e ignorada.
local function snapshotFerramenta(instancia: Instance): ValidacaoMineracao.FerramentaSnapshot
	return {
		AetherTool = instancia:GetAttribute("AetherTool") == true,
		Tier = instancia:GetAttribute("Tier") :: number?,
	}
end

local function ferramentaNaMao(jogador: Player): ValidacaoMineracao.FerramentaSnapshot?
	local personagem = jogador.Character
	if not personagem then
		return nil
	end
	local naMao: { ValidacaoMineracao.FerramentaSnapshot } = {}
	for _, item in ipairs(personagem:GetChildren()) do
		if item:IsA("Tool") then
			table.insert(naMao, snapshotFerramenta(item))
		end
	end
	local naMochila: { ValidacaoMineracao.FerramentaSnapshot } = {}
	local backpack = jogador:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") then
				table.insert(naMochila, snapshotFerramenta(item))
			end
		end
	end
	return ValidacaoMineracao.SelecionarFerramenta(naMao, naMochila)
end

-- Tempo desde o ultimo golpe; sem registro conta como infinito (liberado).
local function tempoDesdeUltimo(mapa: { [number]: number }, userId: number, agora: number): number
	local ultimo = mapa[userId]
	if ultimo == nil then
		return math.huge
	end
	return agora - ultimo
end

-- Missões novas: o serviço reenvia o estado após progresso ou resgate.
QuestService.DefinirAoAtualizar(function(jogador)
	notificar(jogador, "Missoes", QuestService.Estado(jogador))
end)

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

local function chavesEquipadas(d: DataManager.Dados): { string }
	local chaves: { string } = {}
	for _, id in ipairs(d.PetsEquipados) do
		local pet = d.Pets[id]
		if pet then
			table.insert(chaves, Economy.ChaveDePet(pet))
		end
	end
	return chaves
end

local function contarInventario(d: DataManager.Dados): { [string]: number }
	return Economy.ContarPorChave(d.Pets)
end

local function DarPet(d: DataManager.Dados, nome: string, estagio: string?): string
	local id = HttpService:GenerateGUID(false)
	local estagioFinal = estagio or "Normal"
	d.Pets[id] = { Nome = nome, Estagio = estagioFinal }
	-- B4: registra descoberta no diário (idempotente) para toda entrada de pet.
	if type(nome) == "string" and nome ~= "" and d.PetsDescobertos then
		d.PetsDescobertos[nome] = true
	end
	return id
end

-- Conta pets vivos no perfil (usado por capacidade em ovos, roleta, admin e evento).
local function contarPetsPerfil(d: DataManager.Dados): number
	local n = 0
	for _ in pairs(d.Pets) do
		n += 1
	end
	return n
end

local function idEquipado(d: DataManager.Dados, id: string): boolean
	for _, atual in ipairs(d.PetsEquipados) do
		if atual == id then
			return true
		end
	end
	return false
end

local function desequiparId(d: DataManager.Dados, id: string): boolean
	for i, atual in ipairs(d.PetsEquipados) do
		if atual == id then
			table.remove(d.PetsEquipados, i)
			return true
		end
	end
	return false
end

-- Velocidade derivada do perfil inteiro (upgrades + pocao + PassoVeloz), nunca multiplicada duas vezes.
local function aplicarVelocidade(jogador: Player)
	if jogador.Parent == nil or not dadosJogador[jogador.UserId] then
		return
	end
	DataManager.AplicarStats(jogador, Monetization.possui(jogador, "PassoVeloz"))
end

-- Nomes legados: saves de sessão antiga ainda podem ter a Tool com nome fixo.
local NOMES_GEAR: { [string]: boolean } = {}
for _, g in ipairs(Config.Gear) do
	NOMES_GEAR[g.Nome] = true
end

-- Ferramenta identificada por atributo, nunca por nome fixo.
local function ehFerramenta(item: Instance): boolean
	return item:IsA("Tool") and (item:GetAttribute("AetherTool") == true or NOMES_GEAR[item.Name] == true)
end

local function darFerramenta(jogador: Player, tier: number)
	-- Em Play solo o Backpack pode não existir no instante do PlayerAdded.
	local backpack = jogador:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local alvos: { Instance } = {}
	for _, item in ipairs(backpack:GetChildren()) do
		if ehFerramenta(item) then
			table.insert(alvos, item)
		end
	end
	if jogador.Character then
		for _, item in ipairs(jogador.Character:GetChildren()) do
			if ehFerramenta(item) then
				table.insert(alvos, item)
			end
		end
	end
	for _, item in ipairs(alvos) do
		item:Destroy()
	end

	local modelo = ModelFactory.ferramenta(math.clamp(tier, 1, #Config.Gear))
	local handle = modelo:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then
		modelo:Destroy()
		return
	end
	local seguro = math.clamp(tier, 1, #Config.Gear)
	local gear = Config.Gear[seguro]
	local tool = Instance.new("Tool")
	-- Nome curto para hotbar mobile (sem quebrar palavra no meio); nome completo no atributo.
	tool.Name = (gear :: any).NomeHotbar or gear.Nome
	-- Atributos substituem o nome fixo como identidade da Tool.
	tool:SetAttribute("AetherTool", true)
	tool:SetAttribute("Tier", seguro)
	tool:SetAttribute("Dano", gear.Dano)
	tool:SetAttribute("NomeCompleto", gear.Nome)
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	-- Grip calibrado por tier: a manopla envolve a mão; as armas apontam à frente.
	tool.Grip = gear.Grip or CFrame.new()
	-- O Handle precisa ser filho direto da Tool e não pode estar ancorado.
	handle.Anchored = false
	handle.Parent = tool
	for _, peca in ipairs(modelo:GetChildren()) do
		if peca:IsA("BasePart") then
			peca.Anchored = false
			peca.Parent = tool
			local solda = Instance.new("WeldConstraint")
			solda.Part0, solda.Part1 = handle, peca
			solda.Parent = peca
		end
	end
	modelo:Destroy()
	-- Feixe e partículas assinatura: ligados por 0,2 s a cada golpe.
	local alvoGear = Config.Gear[math.clamp(tier, 1, #Config.Gear)]
	local inicioBeam = Instance.new("Attachment")
	inicioBeam.Name = "PontaInicio"
	inicioBeam.Position = Vector3.new(-0.8, 0, 0)
	inicioBeam.Parent = handle
	local fimBeam = Instance.new("Attachment")
	fimBeam.Name = "PontaFim"
	fimBeam.Position = Vector3.new(0.8, 0, 0)
	fimBeam.Parent = handle
	local feixe = Instance.new("Beam")
	feixe.Name = "Feixe"
	feixe.Attachment0 = inicioBeam
	feixe.Attachment1 = fimBeam
	feixe.Width0, feixe.Width1 = 0.35, 0.35
	feixe.LightEmission = 1
	feixe.Color = ColorSequence.new(alvoGear.Cor)
	feixe.Enabled = false
	feixe.Parent = handle
	local particulas = Instance.new("ParticleEmitter")
	particulas.Name = "Particulas"
	particulas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particulas.Rate = 40
	particulas.Lifetime = NumberRange.new(0.4)
	particulas.Speed = NumberRange.new(5)
	particulas.Size = NumberSequence.new(0.35)
	particulas.LightEmission = 1
	particulas.Color = ColorSequence.new(alvoGear.Cor)
	particulas.Enabled = false
	particulas.Parent = handle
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
	-- Boost de XP: aplica no ganho final (stacka com passes/rebirth existentes).
	local ganho =
		math.floor(Economy.SanitizeNumber(quantia, 9e15) * Monetization.multXP(jogador) * (1 + BoostService.BonusXP(d)))
	if ganho <= 0 or d.Nivel >= 1000 then
		return
	end
	d.XP = math.min(9e15, Economy.SanitizeNumber(d.XP, 9e15) + ganho)
	while d.Nivel < 1000 and d.XP >= Economy.XpNecessario(d.Nivel) do
		d.XP -= Economy.XpNecessario(d.Nivel)
		d.Nivel += 1
		if jogador.Character then
			atualizarPatente(jogador, jogador.Character)
		end
		notificar(jogador, "Nivel", { Nivel = d.Nivel, Patente = Economy.Patente(d.Nivel) })
		QuestService.Registrar(jogador, "Nivel", nil, 1)
	end
	-- Teto de nível: XP excedente não fica preso em loop nem cresce o save.
	if d.Nivel >= 1000 then
		d.Nivel = 1000
		d.XP = 0
	end
end

local function sincronizar(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	-- FTUE encerra sozinho após 60 s e persiste na próxima sincronização.
	if Retencao.ConcluirFTUE(d, os.time()) then
		d.FTUEConcluido = true
		Analytics.Onboarding(jogador, 8)
		Analytics.Evento(jogador, "TutorialConcluido", 1)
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
	local multOuro, multXp = Economy.Multiplicadores(d.Nivel, chavesEquipadas(d), d.Rebirths)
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
		InventarioPets = contarInventario(d),
		PetsEquipados = chavesEquipadas(d),
		Pets = d.Pets,
		Missoes = QuestService.Estado(jogador),
		GiftsColetados = d.GiftsColetados,
		-- Cronômetro de sessão: a UI deriva quanto falta para cada presente.
		TempoSessao = os.time() - (sessaoInicio[jogador.UserId] or os.time()),
		CodigosResgatados = d.CodigosResgatados,
		-- Timestamp do próximo baú VIP: o HUD conta o tempo por jogador.
		VipProntoEm = (d.LastVipChestClaim or 0) + Config.VIP.INTERVALO,
		Capacidade = capacidade(jogador, d),
		Slots = slots(jogador, d),
		-- Roleta: timestamp do próximo giro grátis e giros extras pagos.
		RoletaGratisEm = (d.LastFreeSpinTime or 0) + RoletaConfig.IntervaloGratis,
		BonusSpins = d.BonusSpins or 0,
		-- Preferências: a UI reflete o que está salvo no perfil.
		Preferencias = d.Preferencias,
		MultOuro = multOuro,
		MultXp = multXp,
		Passes = {},
		Combo = combo and combo[1] or 0,
		-- Boosts: inventário de frascos e buffs ativos (a UI conta o tempo).
		BoostInventory = d.BoostInventory,
		ActiveBoosts = d.ActiveBoosts,
		PetsDescobertos = d.PetsDescobertos,
		DiarioMarcosResgatados = d.DiarioMarcosResgatados,
		-- Retenção (F7): streak, bônus de coleção e onboarding de 60 s.
		StreakDias = d.StreakDias,
		BonusColecao = Retencao.BonusColecao(DiarioConfig.ContarDescobertos(d.PetsDescobertos)),
		FTUERestante = Retencao.RestanteFTUE(d, os.time()),
		FTUEPasso = Retencao.PassoFTUE(d),
		FTUEConcluido = d.FTUEConcluido,
		EmMemoria = DataManager.estaEmMemoria(),
	})
end

-- Ferramenta atual confere com o tier do perfil (evita tool antiga após comando admin).
local function ferramentaValida(jogador: Player, tier: number): boolean
	local alvos: { Instance } = {}
	local backpack = jogador:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			table.insert(alvos, item)
		end
	end
	if jogador.Character then
		for _, item in ipairs(jogador.Character:GetChildren()) do
			table.insert(alvos, item)
		end
	end
	for _, item in ipairs(alvos) do
		if ehFerramenta(item) and item:GetAttribute("Tier") == tier then
			return true
		end
	end
	return false
end

-- Depois de alterar o perfil pela bancada admin: stats, patente, tool e Estado no cliente.
local function reconciliarAdmin(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	aplicarVelocidade(jogador)
	local char = jogador.Character
	if char then
		atualizarPatente(jogador, char)
		if not ferramentaValida(jogador, d.GearTier) then
			darFerramenta(jogador, d.GearTier)
		end
	end
	sincronizar(jogador)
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
	-- Caminho novo: o pet é o modelo 3D rigado; o servidor move o PrimaryPart.
	local modelo3D = ModelFactory.petVisual(nome)
	if modelo3D then
		local corpo3D = modelo3D.PrimaryPart
		if corpo3D then
			modelo3D.Name = "Pet_" .. nome .. "_" .. estagio
			-- Pets do catálogo têm 2 studs: 2.2x deixa ~4,4 studs, legível ao lado do jogador.
			modelo3D:ScaleTo(2.2)
			for _, peca in ipairs(modelo3D:GetDescendants()) do
				if peca:IsA("BasePart") then
					peca.Anchored = true
					peca.CanCollide = false
					peca.CanTouch = false
					peca.CanQuery = false
					peca.Massless = true
				end
			end
			if estagio ~= "Normal" then
				local brilho = Instance.new("ParticleEmitter")
				brilho.Color = ColorSequence.new(cor)
				brilho.Rate = 30
				brilho.Lifetime = NumberRange.new(0.5, 1.2)
				brilho.Speed = NumberRange.new(2, 5)
				brilho.Size = NumberSequence.new(0.4)
				brilho.LightEmission = 1
				brilho.Parent = corpo3D
			end
			modelo3D.Parent = petsFolder
			if not petCorpos[jogador.UserId] then
				petCorpos[jogador.UserId] = {}
			end
			table.insert(petCorpos[jogador.UserId] :: { BasePart }, corpo3D)
			return
		end
		modelo3D:Destroy()
	end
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
	-- Ancorado: a física não derruba o pet entre dois Heartbeats.
	corpo.Anchored = true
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
		olho.Anchored = true
	end
	if estagio ~= "Normal" then
		local p = Instance.new("ParticleEmitter")
		p.Color, p.Rate, p.Lifetime, p.Speed, p.Size, p.Parent =
			ColorSequence.new(cor), 30, NumberRange.new(0.5, 1.2), NumberRange.new(2, 5), NumberSequence.new(0.4), corpo
	end
	-- Opção A: sem BillboardGui no pet do mundo. Nome/estágio/multiplicador
	-- já aparecem no card da janela de Pets; rótulos empilhados ficavam ilegíveis.
	modelo.Parent = petsFolder
	if not petCorpos[jogador.UserId] then
		petCorpos[jogador.UserId] = {}
	end
	table.insert(petCorpos[jogador.UserId] :: { BasePart }, corpo)
end

-- Destrói todos os modelos de pet do jogador (o Heartbeat reconstrói a posição).
local function limparPets(jogador: Player)
	local corpos = petCorpos[jogador.UserId]
	if not corpos then
		return
	end
	for _, corpo in ipairs(corpos) do
		local pai = corpo.Parent
		if pai then
			pai:Destroy()
		end
	end
	petCorpos[jogador.UserId] = nil
end

local function reconstruirPets(jogador: Player)
	limparPets(jogador)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	for _, id in ipairs(d.PetsEquipados) do
		local pet = d.Pets[id]
		if pet then
			criarPetModelo(jogador, Economy.ChaveDePet(pet))
		end
	end
end

-- Reconciliacao idempotente: limpa todos os modelos e recria so os PetsEquipados salvos.
-- Lista vazia continua vazia (respeita "Desequipar Todos"); nunca forca auto-equipar no join.
local function sincronizarPetsEquipados(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d or jogador.Parent == nil then
		return
	end
	d.PetsEquipados = Economy.ReconciliarPetsEquipados(d.Pets, d.PetsEquipados)
	reconstruirPets(jogador)
end

-- Estilhaços magnéticos: pedras que saltam e voltam ao tronco do jogador.
local function estilhacos(jogador: Player, pos: Vector3, _combo: number)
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
	-- ADR-006: pitch aleatório na faixa 0,92–1,08 (nunca cresce com o combo).
	som.PlaybackSpeed = 0.92 + math.random() * 0.16
	som.Volume = 0.25
	som.Parent = hrp
	som:Play()
	task.delay(1, function()
		som:Destroy()
	end)
end

-- Pulso de impacto no cristal: brilho curto + emissão das partículas do modelo.
local function pulsoImpacto(parte: BasePart, forca: number?)
	local luz = parte:FindFirstChildWhichIsA("PointLight") :: PointLight?
	if luz then
		local brilhoBase = luz.Brightness
		luz.Brightness = math.min(3, brilhoBase + 1.2)
		task.delay(0.12, function()
			if luz.Parent then
				luz.Brightness = brilhoBase
			end
		end)
	end
	local emissor = parte:FindFirstChildWhichIsA("ParticleEmitter", true) :: ParticleEmitter?
	if emissor then
		emissor:Emit(math.clamp(math.floor(forca or 6), 1, 24))
	end
end

-- Pisca o feixe e as partículas do Extrator por 0,2 s a cada golpe.
local function pulsarExtrator(jogador: Player)
	local char = jogador.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool or tool:GetAttribute("AetherTool") ~= true then
		return
	end
	local feixe = tool:FindFirstChild("Feixe", true)
	local particulas = tool:FindFirstChild("Particulas", true)
	local f: Beam? = if feixe and feixe:IsA("Beam") then feixe else nil
	local p: ParticleEmitter? = if particulas and particulas:IsA("ParticleEmitter") then particulas else nil
	if f then
		f.Enabled = true
	end
	if p then
		p.Enabled = true
	end
	task.delay(0.2, function()
		if f and f.Parent then
			f.Enabled = false
		end
		if p and p.Parent then
			p.Enabled = false
		end
	end)
end

-- Rótulos legíveis e cores por raridade (BillboardGui do cristal).
local RARIDADE_ROTULO: { [string]: string } = {
	Comum = "Comum",
	Raro = "Raro",
	Epico = "Épico",
	Lendario = "Lendário",
}

local COR_RARIDADE: { [string]: Color3 } = {
	Comum = Color3.fromRGB(120, 230, 255),
	Raro = Color3.fromRGB(80, 160, 255),
	Epico = Color3.fromRGB(190, 110, 255),
	Lendario = Color3.fromRGB(255, 200, 70),
}

-- Hash estável do nome: mesma semente em todas as execuções do servidor.
local function hashNome(nome: string): number
	local h = 5381
	for i = 1, #nome do
		local b = string.byte(nome, i) or 0
		h = (h * 33 + b) % 2147483647
	end
	return h + 1
end

-- Sorteio determinístico da raridade (Comum 60, Raro 25, Épico 12, Lendário 3).
local function sortearRaridade(nome: string): string
	local sorteio = Random.new(hashNome(nome)):NextNumber()
	if sorteio <= 0.60 then
		return "Comum"
	elseif sorteio <= 0.85 then
		return "Raro"
	elseif sorteio <= 0.97 then
		return "Epico"
	end
	return "Lendario"
end

-- Model que envolve a parte clicável (pode não existir em cristal solto).
local function modeloDoCristal(parte: BasePart): Model?
	local pai = parte.Parent
	if pai and pai:IsA("Model") then
		return pai
	end
	return nil
end

-- Todas as partes visíveis do cluster, incluindo a parte clicável.
local function partesDoCristal(parte: BasePart): { BasePart }
	local lista: { BasePart } = { parte }
	local modelo = modeloDoCristal(parte)
	if modelo then
		for _, item in ipairs(modelo:GetDescendants()) do
			if item:IsA("BasePart") and item ~= parte then
				table.insert(lista, item)
			end
		end
	end
	return lista
end

-- Mantém a base do cristal apoiada no chão após qualquer mudança de escala.
-- Usa o centro real do bounding box: nem todo modelo tem pivô no centro.
local function fixarBaseCristal(modelo: Model)
	local cf, ext = modelo:GetBoundingBox()
	local pivo = modelo:GetPivot()
	local groundY = (modelo:GetAttribute("GroundY") :: number?) or (cf.Position.Y - ext.Y * 0.5)
	if not modelo:GetAttribute("GroundY") then
		modelo:SetAttribute("GroundY", groundY)
	end
	-- Translada o modelo inteiro; preserva rotação, X/Z e o pivô original.
	local delta = (groundY + ext.Y * 0.5) - cf.Position.Y
	if math.abs(delta) > 0.001 then
		modelo:PivotTo(pivo + Vector3.new(0, delta, 0))
	end
end

-- Grava o mesmo dado no Model e na parte clicável.
local function gravar(parte: BasePart, chave: string, valor: any)
	parte:SetAttribute(chave, valor)
	local modelo = modeloDoCristal(parte)
	if modelo then
		modelo:SetAttribute(chave, valor)
	end
end

-- Cria a barra limpa acima do cristal (remove billboards antigos).
local function criarBarraCristal(parte: BasePart)
	for _, item in ipairs(parte:GetDescendants()) do
		if item:IsA("BillboardGui") then
			item:Destroy()
		end
	end
	local modelo = modeloDoCristal(parte)
	if modelo then
		for _, item in ipairs(modelo:GetDescendants()) do
			if item:IsA("BillboardGui") and item.Parent ~= parte then
				item:Destroy()
			end
		end
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "BarraCristal"
	gui.Size = UDim2.fromScale(2.8, 0.95)
	-- Não fica por cima dos ícones nativos do HUD (topo-esquerdo mobile).
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = 20
	gui.StudsOffset = Vector3.new(0, 4.4, 0) -- acima do prompt nativo [E]
	gui.Adornee = parte
	gui.Parent = parte

	-- Placa escura atrás de tudo: Tier e HP ficam legíveis contra o cenário.
	local placa = Instance.new("Frame")
	placa.Name = "Placa"
	placa.Size = UDim2.fromScale(1, 1)
	placa.BackgroundColor3 = Color3.fromRGB(8, 12, 20)
	placa.BackgroundTransparency = 0.22
	placa.BorderSizePixel = 0
	placa.Parent = gui
	local cantoPlaca = Instance.new("UICorner")
	cantoPlaca.CornerRadius = UDim.new(0, 8)
	cantoPlaca.Parent = placa
	local bordaPlaca = Instance.new("UIStroke")
	bordaPlaca.Color = Color3.fromRGB(70, 92, 130)
	bordaPlaca.Thickness = 1
	bordaPlaca.Transparency = 0.35
	bordaPlaca.Parent = placa

	local nome = (parte:GetAttribute("NomeExibicao") :: string?) or ((modelo and modelo.Name) or parte.Name)
	local raridade = (parte:GetAttribute("Raridade") :: string?) or "Comum"
	local titulo = Instance.new("TextLabel")
	titulo.Name = "Titulo"
	titulo.BackgroundTransparency = 1
	titulo.Size = UDim2.fromScale(1, 0.3)
	titulo.Font = Enum.Font.GothamBold
	titulo.TextScaled = true
	titulo.TextColor3 = Color3.fromRGB(240, 248, 255)
	titulo.TextStrokeColor3 = Color3.fromRGB(6, 9, 14)
	titulo.TextStrokeTransparency = 0.15
	titulo.Text = string.gsub(nome, "_", " ") .. " · " .. (RARIDADE_ROTULO[raridade] or raridade)
	titulo.Parent = gui

	local tier = Instance.new("TextLabel")
	tier.Name = "TierLabel"
	tier.BackgroundTransparency = 1
	tier.Position = UDim2.fromScale(0, 0.27)
	tier.Size = UDim2.fromScale(1, 0.2)
	tier.Font = Enum.Font.GothamBold
	tier.TextScaled = true
	tier.TextColor3 = Color3.fromRGB(228, 240, 255)
	tier.TextStrokeColor3 = Color3.fromRGB(6, 9, 14)
	tier.TextStrokeTransparency = 0.25
	tier.Text = "Tier " .. ((parte:GetAttribute("RequiredTier") :: number?) or 1) .. "+"
	tier.Parent = gui

	local fundo = Instance.new("Frame")
	fundo.Name = "BarraFundo"
	fundo.Position = UDim2.fromScale(0.05, 0.55)
	fundo.Size = UDim2.fromScale(0.9, 0.13)
	fundo.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
	fundo.BackgroundTransparency = 0.15
	fundo.BorderSizePixel = 0
	fundo.ClipsDescendants = true
	fundo.Parent = gui

	local fill = Instance.new("Frame")
	fill.Name = "BarraFill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = COR_RARIDADE[raridade] or Color3.fromRGB(120, 230, 255)
	fill.BorderSizePixel = 0
	fill.Parent = fundo

	local hp = Instance.new("TextLabel")
	hp.Name = "HpLabel"
	hp.BackgroundTransparency = 1
	hp.Position = UDim2.fromScale(0, 0.7)
	hp.Size = UDim2.fromScale(1, 0.26)
	hp.Font = Enum.Font.GothamBold
	hp.TextScaled = true
	hp.TextColor3 = Color3.fromRGB(235, 245, 255)
	hp.TextStrokeColor3 = Color3.fromRGB(6, 9, 14)
	hp.TextStrokeTransparency = 0.2
	hp.Text = "HP: 0 / 0"
	hp.Parent = gui
end

-- Esconde as barras de cristal perto do meteoro: o card do evento tem prioridade.
local function ocultarBarrasCristal(centro: Vector3, raio: number, ocultar: boolean)
	for _, gui in ipairs(cristaisFolder:GetDescendants()) do
		if gui:IsA("BillboardGui") and gui.Name == "BarraCristal" then
			local adornee = gui.Adornee
			local parte: Instance? = if adornee and adornee:IsA("BasePart") then adornee else gui.Parent
			if parte and parte:IsA("BasePart") and (parte.Position - centro).Magnitude <= raio then
				gui.Enabled = not ocultar
			end
		end
	end
end

-- Atualiza textos e barra (nunca altera estado de jogo).
local function atualizarBarra(parte: BasePart)
	local maxHP = math.max(1, (parte:GetAttribute("MaxHP") :: number?) or 1)
	local vida = math.clamp((parte:GetAttribute("Vida") :: number?) or 0, 0, maxHP)
	local ratio = vida / maxHP
	local gui = parte:FindFirstChild("BarraCristal")
	if not (gui and gui:IsA("BillboardGui")) then
		return
	end
	local fundo = gui:FindFirstChild("BarraFundo")
	local fill = fundo and fundo:FindFirstChild("BarraFill")
	if fill and fill:IsA("Frame") then
		fill.Size = UDim2.fromScale(ratio, 1)
		local cor = COR_RARIDADE[(parte:GetAttribute("Raridade") :: string?) or "Comum"]
		fill.BackgroundColor3 = if ratio <= 0.3
			then Color3.fromRGB(255, 80, 70)
			else (cor or Color3.fromRGB(120, 230, 255))
	end
	local hp = gui:FindFirstChild("HpLabel")
	if hp and hp:IsA("TextLabel") then
		hp.Text = "HP: " .. math.ceil(vida) .. " / " .. maxHP
	end
	local tier = gui:FindFirstChild("TierLabel")
	if tier and tier:IsA("TextLabel") then
		if parte:GetAttribute("Eter") == true then
			local tempo = (parte:GetAttribute("Tempo") :: number?) or 0
			tier.Text = "Instável · " .. tempo .. "s"
		else
			tier.Text = "Tier " .. ((parte:GetAttribute("RequiredTier") :: number?) or 1) .. "+"
		end
	end
end

-- Encolhe e esmaece conforme o HP cai; usa EscalaBase para não compor.
local function atualizarVisualCristal(parte: BasePart)
	local maxHP = math.max(1, (parte:GetAttribute("MaxHP") :: number?) or 1)
	local vida = math.clamp((parte:GetAttribute("Vida") :: number?) or maxHP, 0, maxHP)
	local ratio = vida / maxHP
	local modelo = modeloDoCristal(parte)
	if modelo then
		local base = (modelo:GetAttribute("EscalaBase") :: number?) or 1
		local alvo = base * (Config.Cristais.EncolhimentoMinimo + (1 - Config.Cristais.EncolhimentoMinimo) * ratio)
		modelo:SetAttribute("EscalaAtual", alvo)
		modelo:ScaleTo(alvo)
		fixarBaseCristal(modelo)
	end
	for _, p in ipairs(partesDoCristal(parte)) do
		local baseTr = p:GetAttribute("TransparenciaBase")
		local b = if type(baseTr) == "number" then baseTr else p.Transparency
		p.Transparency = math.clamp(b + 0.25 * (1 - ratio), 0, 1)
	end
	atualizarBarra(parte)
end

-- E1: grava raridade, escala, HP e recompensa no boot do servidor.
local function prepararCristal(parte: BasePart)
	local zona = (parte:GetAttribute("Zona") :: number?) or 1
	local modelo = modeloDoCristal(parte)
	local nome = (modelo and modelo.Name) or parte.Name
	local raridade = sortearRaridade(nome)
	local escala = Economy.RolarEscala(raridade)
	local maxHP = Economy.MaxHP(zona, raridade, escala)
	local recompensa = Economy.RecompensaFragmentos(zona, raridade, escala)
	local porRaridade: any = Config.Cristais.RequiredTier[zona]
	local tier = (porRaridade and porRaridade[raridade]) or 1

	local alvos: { Instance } = { parte }
	if modelo then
		table.insert(alvos, modelo)
	end
	for _, alvo in ipairs(alvos) do
		alvo:SetAttribute("Raridade", raridade)
		alvo:SetAttribute("Escala", escala)
		alvo:SetAttribute("MaxHP", maxHP)
		alvo:SetAttribute("MaxVida", maxHP)
		alvo:SetAttribute("Vida", maxHP)
		alvo:SetAttribute("Recompensa", recompensa)
		alvo:SetAttribute("RequiredTier", tier)
		alvo:SetAttribute("Zona", zona)
		alvo:SetAttribute("Depleted", false)
	end
	if modelo then
		modelo:SetAttribute("EscalaBase", escala)
		modelo:SetAttribute("EscalaAtual", escala)
		-- Escala absoluta aplicada uma única vez, sem flutuar.
		modelo:ScaleTo(escala)
		fixarBaseCristal(modelo)
	end
	for _, p in ipairs(partesDoCristal(parte)) do
		p:SetAttribute("TransparenciaBase", p.Transparency)
	end
	criarBarraCristal(parte)
	atualizarVisualCristal(parte)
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
		-- Só grava a transparência original na primeira vez.
		if p:GetAttribute("TransparenciaBase") == nil then
			p:SetAttribute("TransparenciaBase", p.Transparency)
		end
		p.Transparency = 1
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
	end
end

-- Restaura o cluster com fade suave e reativa prompt, luz e billboard.
local function mostrarCristal(cristal: BasePart)
	local maxVida = (cristal:GetAttribute("MaxVida") :: number?) or Config.CristalVida
	local vida = (cristal:GetAttribute("Vida") :: number?) or maxVida
	if vida <= 0 then
		vida = maxVida
	end
	cristal:SetAttribute("Vida", vida)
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
	atualizarBarra(cristal)
end

-- ===== Cristal de Éter Instável (evento da Zona 2) =====
-- Surge no Santuário de Éter, tem HP fixo e vive por tempo limitado.

-- Declaração antecipada: o prompt do Éter chama extrair(), definida abaixo.
local extrair: (Player, Instance, boolean?, boolean?) -> ()

local function anunciarEter(texto: string)
	AetherNotify:FireAllClients("Anuncio", texto)
end

-- Atributos fixos do evento: não sorteia raridade nem escala.
local function prepararEter(modelo: Model): BasePart?
	local parte = modelo.PrimaryPart
	if not parte then
		return nil
	end
	local baseY = (modelo:GetAttribute("GroundY") :: number?) or parte.Position.Y
	local alvos: { Instance } = { modelo, parte }
	for _, alvo in ipairs(alvos) do
		alvo:SetAttribute("NomeExibicao", Config.Eter.Nome)
		alvo:SetAttribute("Eter", true)
		alvo:SetAttribute("Raridade", "Lendario")
		alvo:SetAttribute("Escala", 1)
		alvo:SetAttribute("MaxHP", Config.Eter.MaxHP)
		alvo:SetAttribute("MaxVida", Config.Eter.MaxHP)
		alvo:SetAttribute("Vida", Config.Eter.MaxHP)
		alvo:SetAttribute("Recompensa", Config.Eter.Recompensa)
		alvo:SetAttribute("RequiredTier", Config.Eter.RequiredTier)
		alvo:SetAttribute("Zona", Config.Eter.Zona)
		alvo:SetAttribute("Depleted", false)
		alvo:SetAttribute("Tempo", Config.Eter.Duracao)
		alvo:SetAttribute("GroundY", baseY)
	end
	modelo:SetAttribute("EscalaBase", 1)
	modelo:SetAttribute("EscalaAtual", 1)
	for _, p in ipairs(partesDoCristal(parte)) do
		p:SetAttribute("TransparenciaBase", p.Transparency)
	end

	local clique = Instance.new("ClickDetector")
	clique.MaxActivationDistance = Config.Extrator.Raio
	clique.Parent = parte
	clique.MouseClick:Connect(function(jogador)
		extrair(jogador, parte, false)
	end)

	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Extrair Éter"
	pp.ObjectText = Config.Eter.Nome
	pp.MaxActivationDistance = Config.Extrator.Raio
	pp.HoldDuration = 0
	pp.Parent = parte
	pp.Triggered:Connect(function(jogador)
		extrair(jogador, parte, false)
	end)

	criarBarraCristal(parte)
	atualizarVisualCristal(parte)
	return parte
end

-- Cria o cristal no Santuário. Devolve nil se o ancoradouro não existir.
local function spawnEter(): Model?
	if eterAtual and eterAtual.Parent then
		return eterAtual
	end
	local ancora = estacoes:FindFirstChild("AncoraEter")
	local base = if ancora and ancora:IsA("BasePart") then ancora.Position else Config.Eter.Posicao
	local modelo = ModelFactory.cristalEter()
	ModelFactory.assentar(modelo, base, 0)
	-- O assentar já pousa a base geométrica; fixarBaseCristal refina depois.
	modelo:SetAttribute("GroundY", base.Y)
	modelo.Parent = cristaisFolder
	eterAtual = modelo
	local parte = prepararEter(modelo)
	if not parte then
		modelo:Destroy()
		eterAtual = nil
		return nil
	end
	-- Feixe de aviso do Éter (filho do modelo: some junto no colapso/quebra).
	local beaconEter = Instance.new("Part")
	beaconEter.Name = "BeaconEter"
	beaconEter.Anchored, beaconEter.CanCollide, beaconEter.CanTouch, beaconEter.CanQuery = true, false, false, false
	beaconEter.Size = Vector3.new(0.8, 32, 0.8)
	beaconEter.Material = Enum.Material.Neon
	beaconEter.Color = Color3.fromRGB(120, 235, 255)
	beaconEter.Transparency = 0.62
	beaconEter.CFrame = CFrame.new(base + Vector3.new(0, 16, 0))
	beaconEter.Parent = modelo
	local luzBeaconEter = Instance.new("PointLight")
	luzBeaconEter.Color = Color3.fromRGB(120, 235, 255)
	luzBeaconEter.Range = 26
	luzBeaconEter.Brightness = 2
	luzBeaconEter.Parent = beaconEter

	-- Contagem regressiva visível no billboard; colapso destrói o modelo.
	task.spawn(function()
		for t = Config.Eter.Duracao, 0, -1 do
			if not modelo.Parent or parte:GetAttribute("Depleted") == true then
				return
			end
			parte:SetAttribute("Tempo", t)
			modelo:SetAttribute("Tempo", t)
			atualizarBarra(parte)
			if t == Config.Eter.AvisoQueda then
				anunciarEter("Atenção: o Cristal de Éter vai colapsar em " .. t .. " s!")
			end
			task.wait(1)
		end
		if modelo.Parent then
			modelo:Destroy()
			if eterAtual == modelo then
				eterAtual = nil
			end
			anunciarEter("O Cristal de Éter colapsou sem ser quebrado.")
		end
	end)
	return modelo
end

-- Recompensa extra do evento: ouro direto e buff de dano por 45 s.
local function quebrarEter(parte: BasePart, jogador: Player, quantidade: number)
	local d = dadosJogador[jogador.UserId]
	if d then
		d.Ouro += Config.Eter.OuroBonus
		buffEter[jogador.UserId] = os.clock() + Config.Eter.BuffDuracao
		sincronizar(jogador)
		AetherFx:FireClient(jogador, "EterBuff", {
			Duracao = Config.Eter.BuffDuracao,
			Multiplicador = Config.Eter.BuffDano,
		})
		notificar(
			jogador,
			"Aviso",
			"Éter quebrado! +"
				.. quantidade
				.. " fragmentos, +"
				.. Economy.Formatar(Config.Eter.OuroBonus)
				.. " ouro e dano x"
				.. Config.Eter.BuffDano
				.. " por "
				.. Config.Eter.BuffDuracao
				.. " s"
		)
	end
	anunciarEter(jogador.DisplayName .. " quebrou o Cristal de Éter Instável!")
	local modelo = modeloDoCristal(parte)
	if modelo then
		modelo:Destroy()
	else
		parte:Destroy()
	end
	if eterAtual and not eterAtual.Parent then
		eterAtual = nil
	end
	-- Adia o próximo ciclo: o evento não renasce no mesmo instante da quebra.
	proximoEter = os.clock() + Config.Eter.Intervalo
end

-- Publica o estado ao vivo para o menu do Santuário de Éter (atributos replicam).
local function publicarEter()
	local ativo = eterAtual ~= nil and eterAtual.Parent ~= nil
	EterStatus:SetAttribute("Ativo", ativo)
	if ativo and eterAtual then
		local parte = eterAtual.PrimaryPart
		local vida = if parte then parte:GetAttribute("Vida") :: number? else nil
		local tempo = if parte then parte:GetAttribute("Tempo") :: number? else nil
		EterStatus:SetAttribute("Vida", vida or Config.Eter.MaxHP)
		EterStatus:SetAttribute("MaxVida", Config.Eter.MaxHP)
		EterStatus:SetAttribute("Restante", tempo or Config.Eter.Duracao)
	else
		EterStatus:SetAttribute("Restante", math.max(0, math.ceil(proximoEter - os.clock())))
	end
end

-- Extração autoritativa: trava de tier, dano real e recompensa só na quebra.
extrair = function(jogador: Player, cristal: Instance, noRitmo: boolean?, automatico: boolean?)
	local d = dadosJogador[jogador.UserId]
	if not d or not cristal:IsA("BasePart") then
		return
	end
	if string.sub(cristal.Name, 1, 7) ~= "Cristal" then
		return
	end
	local parte = cristal :: BasePart
	-- Só cristais do mapa: instâncias forjadas pelo cliente não contam.
	if not parte:IsDescendantOf(cristaisFolder) then
		return
	end
	-- Cristal sem preparo (CristalReal): atributos criados no primeiro toque.
	if parte:GetAttribute("MaxHP") == nil then
		prepararCristal(parte)
	end
	local personagem = jogador.Character
	local hrp = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	-- Extrator na mão: alcance ampliado e bônus de rendimento/crítico.
	local zonaCristal = parte:GetAttribute("Zona") :: number?
	local ferramentaSnap = ferramentaNaMao(jogador)
	local segurandoExtrator = ValidacaoMineracao.EhExtrator(ferramentaSnap, d.GearTier)
	local alcance = math.max(Config.AlcanceExtracao, Monetization.raioIma(jogador), Config.Extrator.Raio)
	local gear = Config.Gear[d.GearTier]
	local atual = combos[jogador.UserId] or { 0, 0 }
	local agoraExtracao = os.clock()
	local dentroJanela = agoraExtracao - atual[2] <= Config.Combo.Janela
	-- Combo prospectivo só calcula o desconto; só é confirmado depois dos gates.
	local comboAgora = Economy.AvancarCombo(atual[1], dentroJanela, Config.Combo.Maximo)

	-- Cooldown do tier com descontos e piso autoritativo de 0,55 s.
	local desconto = math.min((comboAgora - 1) * Config.Combo.ReducaoPorCombo, Config.Combo.ReducaoMaxima)
	local cooldown = gear.Cooldown * (1 - desconto)
	if d.Runas.Velocidade then
		cooldown *= (1 - Config.Runas.Velocidade.Bonus)
	end
	if segurandoExtrator then
		cooldown *= (1 - VELOCIDADE_EXTRATOR)
	end
	-- Boost de Velocidade reduz o intervalo; piso de 0,55 s continua soberano.
	cooldown = math.max(0.55, cooldown / (1 + BoostService.BonusVelocidade(d)))

	-- Fonte única: extrator na mão, vivo, alvo ativo (inclui Tempo do Éter), alcance e cooldown.
	local vida = (parte:GetAttribute("Vida") :: number?) or 0
	local tempoRestante = parte:GetAttribute("Tempo") :: number?
	local alvoAtivo = parte.Parent ~= nil
		and parte:GetAttribute("Depleted") ~= true
		and parte:GetAttribute("Vida") ~= nil
	local valido, motivo = ValidacaoMineracao.Validar({
		TemPerfil = true,
		JogadorVivo = jogadorVivo(jogador),
		Ferramenta = ferramentaSnap,
		GearTier = d.GearTier,
		Distancia = (hrp.Position - parte.Position).Magnitude,
		AlcanceMaximo = alcance,
		AlvoAtivo = alvoAtivo,
		VidaAlvo = vida,
		TempoRestante = tempoRestante,
		TempoDesdeUltimo = tempoDesdeUltimo(cooldowns, jogador.UserId, agoraExtracao),
		CooldownMinimo = cooldown,
	})
	if not valido then
		if motivo == "sem_extrator" or motivo == "extrator_invalido" then
			alertarSemExtrator(jogador, "Equipe o seu Extrator na mão para minerar cristais!")
		end
		return
	end

	-- Modo etéreo: só nos cristais da Zona 2 e com a zona já liberada (Nv.5).
	local noEtereo = zonaCristal == Config.Extrator.ZonaBonus
		and d.Nivel >= Config.Zonas[Config.Extrator.ZonaBonus].Nivel
	local bonusFrag = if noEtereo then Config.Extrator.BonusFragmentos else 0
	local bonusCrit = if noEtereo then Config.Extrator.BonusCritico else 0
	if string.sub(parte.Name, 1, 11) == "CristalReal" and not Monetization.possui(jogador, "ImperadorVIP") then
		return
	end

	-- Trava de raridade: Éter usa o RequiredTier do config; cristais seguem a tabela.
	local zona = zonaCristal or 1
	local raridade = (parte:GetAttribute("Raridade") :: string?) or "Comum"
	local required = (parte:GetAttribute("RequiredTier") :: number?) or 1
	local ehEter = parte:GetAttribute("Eter") == true
	if not Economy.PodeQuebrarAlvo(d.GearTier, zona, raridade, ehEter, required) then
		notificar(jogador, "Aviso", "Requer Extrator Tier " .. required .. "!")
		AetherFx:FireClient(jogador, "Alerta", {
			Texto = "Requer Extrator Tier " .. required .. "!",
			Posicao = parte.Position,
			Motivo = raridade,
		})
		return
	end

	-- Gate vencido: confirma cooldown, combo e paga o marco (nunca em spam).
	cooldowns[jogador.UserId] = agoraExtracao
	local comboAnterior = atual[1]
	atual[1] = comboAgora
	atual[2] = agoraExtracao
	combos[jogador.UserId] = atual
	-- Marco de combo (ex.: 10): pago só quando o combo avança, escalado pela zona.
	local ganhoMarco = Economy.BonusMarcoCombo(comboAnterior, atual[1], (parte:GetAttribute("Zona") :: number?) or 1)
	if ganhoMarco > 0 then
		local teto = capacidade(jogador, d)
		d.Fragmentos = math.min(teto, d.Fragmentos + ganhoMarco)
		notificar(jogador, "Combo", { Nivel = atual[1], Fragmentos = ganhoMarco })
	end

	local fase = (os.clock() % Config.Critico.PeriodoPontoFraco) / Config.Critico.PeriodoPontoFraco
	local noAlvo = fase < 0.2 or fase > 0.8
	local critico = (not automatico and noRitmo == true and noAlvo)
		or math.random() < (Config.Critico.Chance + Monetization.criticoBonus(jogador) + bonusCrit)

	-- Buff do meteoro (x2) e frenesi curto empilham no dano.
	local buffMult = 1
	local expiraBuff = buffMeteoro[jogador.UserId]
	if expiraBuff and os.clock() < expiraBuff then
		buffMult = Config.Meteoro.BuffMultiplicador
	end
	if (frenesiAtivo[jogador.UserId] or 0) > os.clock() then
		buffMult *= FRENESI.Multiplicador
	end
	-- Buff do Cristal de Éter: x1,5 só no dano de extração.
	local buffEterAtivo = (buffEter[jogador.UserId] or 0) > os.clock()
	if buffEterAtivo then
		buffMult *= Config.Eter.BuffDano
	end

	local danoBase = gear.Dano * Monetization.poderMult(jogador) * buffMult
	if critico then
		danoBase *= Config.Critico.Multiplicador
	end
	-- Boost de Dano multiplica o golpe final; crítico e escala seguem intactos.
	local dano = math.max(1, math.floor(danoBase * (1 + BoostService.BonusDano(d))))
	local novoHP = math.max(0, vida - dano)

	-- Nada de fragmentos por golpe: só dano, barra e encolhimento.
	gravar(parte, "Vida", novoHP)
	atualizarVisualCristal(parte)
	Analytics.Onboarding(jogador, 2)

	if novoHP > 0 then
		estilhacos(jogador, parte.Position, atual[1])
		pulsoImpacto(parte, if critico then 12 else 6)
		pulsarExtrator(jogador)
		AetherFx:FireClient(jogador, critico and "Critico" or "FloatText", {
			Texto = (critico and "CRITICO -" or "-") .. dano .. (if buffEterAtivo then " · x1,5" else ""),
			Posicao = parte.Position,
			Combo = atual[1],
			Alvo = parte,
			Critico = critico,
			Quebrou = false,
		})
		sincronizar(jogador)
		return
	end

	-- Quebra: recompensa única, limitada pela mochila.
	local livre = math.max(0, capacidade(jogador, d) - d.Fragmentos)
	if livre <= 0 then
		-- Mochila cheia: segura o cristal com 1 de HP para não perder a recompensa.
		gravar(parte, "Vida", 1)
		atualizarVisualCristal(parte)
		notificar(jogador, "Aviso", "Mochila cheia! Venda na Forja.")
		return
	end
	local base = ((parte:GetAttribute("Recompensa") :: number?) or 0)
		* buffMult
		* Monetization.bonusFragmentos(jogador)
		* (1 + bonusFrag)
		* (1 + Retencao.BonusColecao(DiarioConfig.ContarDescobertos(d.PetsDescobertos)))
	if critico then
		base *= Config.Critico.Multiplicador
	end
	if string.sub(parte.Name, 1, 11) == "CristalReal" then
		base *= 3
	end
	local quantidade = math.min(math.floor(base), livre)
	d.Fragmentos += quantidade
	adicionarXP(jogador, quantidade * Config.XpPorFragmento)
	QuestService.Registrar(jogador, "Extrair", nil, 1)
	-- Cristais raros ou melhores contam para a diária de raridade.
	if raridade == "Raro" or raridade == "Epico" or raridade == "Lendario" then
		QuestService.Registrar(jogador, "CristalRaro", nil, 1)
	end

	gravar(parte, "Vida", 0)
	esconderCristal(parte)
	estilhacos(jogador, parte.Position, atual[1])
	pulsoImpacto(parte, 20)
	task.delay(0.08, function()
		estilhacos(jogador, parte.Position, atual[1] + 2)
	end)
	pulsarExtrator(jogador)
	AetherFx:FireClient(jogador, "Critico", {
		Texto = "QUEBROU! +" .. quantidade .. " Fragmentos" .. (if buffEterAtivo then " · x1,5" else ""),
		Posicao = parte.Position,
		Combo = atual[1],
		Alvo = parte,
		Critico = true,
		Quebrou = true,
	})
	notificar(jogador, "Aviso", "Cristal quebrado: +" .. quantidade .. " fragmentos")

	-- Evento de Éter: recompensa extra e buff, sem respawn automático.
	if parte:GetAttribute("Eter") == true then
		quebrarEter(parte, jogador, quantidade)
		return
	end

	-- Respawn: raridade fixa, escala e HP re-sorteados.
	task.delay(Config.Cristais.Respawn, function()
		if not parte.Parent then
			return
		end
		local escala = Economy.RolarEscala(raridade)
		local novoMax = Economy.MaxHP(zona, raridade, escala)
		local novaRecompensa = Economy.RecompensaFragmentos(zona, raridade, escala)
		local modelo = modeloDoCristal(parte)
		local alvos: { Instance } = { parte }
		if modelo then
			table.insert(alvos, modelo)
		end
		for _, alvo in ipairs(alvos) do
			alvo:SetAttribute("Escala", escala)
			alvo:SetAttribute("MaxHP", novoMax)
			alvo:SetAttribute("MaxVida", novoMax)
			alvo:SetAttribute("Vida", novoMax)
			alvo:SetAttribute("Recompensa", novaRecompensa)
		end
		if modelo then
			modelo:SetAttribute("EscalaBase", escala)
			modelo:SetAttribute("EscalaAtual", escala)
			modelo:ScaleTo(escala)
			-- Respawn também reapoia a base (vale para escala 1).
			fixarBaseCristal(modelo)
		end
		-- Respawn em ponto novo da mesma zona; o Cristal Real fica no santuário VIP.
		if string.sub(parte.Name, 1, 11) ~= "CristalReal" then
			local novaPosicao = Builder.posicaoAleatoriaCristal(zona)
			if novaPosicao and modelo then
				ModelFactory.assentar(modelo, novaPosicao, math.rad(math.random() * 360))
				-- Chão antigo não vale mais: recalcula a base no ponto novo.
				modelo:SetAttribute("GroundY", nil)
				fixarBaseCristal(modelo)
			end
		end
		-- Respawn: base volta ao GroundY (não herda o Y de quando encolheu).
		if modelo then
			fixarBaseCristal(modelo)
		end
		for _, p in ipairs(partesDoCristal(parte)) do
			local baseTr = p:GetAttribute("TransparenciaBase")
			p.Transparency = if type(baseTr) == "number" then baseTr else p.Transparency
		end
		mostrarCristal(parte)
		atualizarVisualCristal(parte)
	end)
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
	local multOuro, multXp = Economy.Multiplicadores(d.Nivel, chavesEquipadas(d), d.Rebirths)
	-- Bônus da forja da zona: Z2 +10%, Z3 +25%.
	local multZona = 1
	if forja then
		multZona = (forja:GetAttribute("MultiplicadorVenda") :: number?) or 1
	end
	-- Boost de Ouro só na venda; passe e extras entram no helper puro (teto do save).
	local ganho = Economy.OuroVenda(
		frag,
		multOuro,
		multZona,
		Monetization.multOuro(jogador),
		multFrenesiAdmin() * (1 + BoostService.BonusOuro(d))
	)
	d.Ouro += ganho
	d.Fragmentos = 0
	Analytics.Onboarding(jogador, 3)
	Analytics.Evento(jogador, "VendaRealizada", ganho)
	Analytics.Economia(jogador, "Source", "Ouro", ganho, d.Ouro, "Gameplay", "Venda")
	adicionarXP(jogador, math.floor(frag * multXp * Config.XpBonusForja))
	QuestService.Registrar(jogador, "Vender", nil, frag)
	QuestService.Registrar(jogador, "OuroGanho", nil, ganho)
	local posicao = if forja then forja.Position else Vector3.new(0, 0, 0)
	AetherFx:FireClient(jogador, "FloatText", { Texto = "+" .. ganho .. " Ouro!", Posicao = posicao })
	notificar(jogador, "Aviso", "Vendido: +" .. ganho .. " ouro")
	sincronizar(jogador)
end

local function evoluirGear(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d or d.GearTier >= #Config.Gear then
		notificar(jogador, "Aviso", "Gear no máximo!")
		return
	end
	-- Upgrade exige nível e ouro: confere os dois antes de cobrar.
	local destino = Config.Gear[d.GearTier + 1]
	if d.Nivel < destino.Nivel then
		notificar(jogador, "Aviso", "Extrator exige Nível " .. destino.Nivel)
		return
	end
	if d.Ouro < destino.Custo then
		notificar(jogador, "Aviso", "Faltam " .. (destino.Custo - d.Ouro) .. " de ouro")
		return
	end
	d.Ouro -= destino.Custo
	d.GearTier += 1
	Analytics.Onboarding(jogador, 6)
	Analytics.Economia(jogador, "Sink", "Ouro", destino.Custo, d.Ouro, "Shop", "Extrator" .. d.GearTier)
	Analytics.Evento(jogador, "GearEvoluido", d.GearTier, { Tier = d.GearTier })
	darFerramenta(jogador, d.GearTier)
	AetherFx:FireClient(jogador, "Evolucao", Config.Gear[d.GearTier].Nome)
	notificar(jogador, "Aviso", "Gear agora é " .. Config.Gear[d.GearTier].Nome)
	sincronizar(jogador)
end

-- Abertura de ovo autoritativa: 1x normal, 3x so com o passe e 3 vagas.
local function comprarOvo(jogador: Player, chave: string, count: number?)
	local n = if count == 3 then 3 else 1
	local d = dadosJogador[jogador.UserId]
	local ovo = Config.Ovos[chave]
	if not d or not ovo then
		return
	end
	Analytics.PassoLoja(jogador, 3)
	-- Cooldown antes de cobrar: o cliente nao dita o ritmo.
	local agora = os.clock()
	local espera = if n == 3 then 3.0 else 2.4
	local ultima = ultimaAbertura[jogador.UserId] or 0
	if agora - ultima < espera then
		notificar(jogador, "Aviso", "Aguarde a abertura terminar")
		return
	end
	if n == 3 and not Monetization.possui(jogador, "TriploOvoAuto") then
		notificar(jogador, "Aviso", "Requer Game Pass Ovo Triplo & Auto")
		return
	end
	local custo = ovo.Preco * n
	if d.Ouro < custo then
		notificar(jogador, "Aviso", "Faltam " .. (custo - d.Ouro) .. " de ouro")
		return
	end
	-- Blindagem: conta as instancias e exige as vagas do lote inteiro.
	local totalPets = 0
	for _ in pairs(d.Pets) do
		totalPets += 1
	end
	if capacidadePets(jogador, d) - totalPets < n then
		notificar(
			jogador,
			"Aviso",
			if n == 3 then "Precisa de 3 vagas livres" else "Inventário cheio — compre mais vagas"
		)
		return
	end
	-- Eclosão: o cliente anima o visual 3D do ovo enquanto o prêmio é sorteado.
	local pedestal = estacoes:FindFirstChild("Ovo_" .. chave)
	local visualOvo = pedestal and pedestal:FindFirstChild("VisualOvo")
	if visualOvo then
		visualOvo:SetAttribute("Eclodindo", workspace:GetServerTimeNow())
	end
	-- Validacoes concluidas: so agora grava o cooldown e cobra.
	ultimaAbertura[jogador.UserId] = agora
	d.Ouro -= custo
	local nomes: { string } = {}
	for _ = 1, n do
		local bonusSorte = BoostService.BonusSorte(d) > 0
		local pet = Economy.RolarPet(chave, d.Runas.Sorte == true or Monetization.sorteDivina(jogador) or bonusSorte)
		if pet then
			DarPet(d, pet.Nome, "Normal")
			QuestService.Registrar(jogador, "AbrirOvo", chave, 1)
			QuestService.Registrar(jogador, "AbrirOvoTotal", nil, 1)
			AetherFx:FireClient(jogador, "Eclosao", { Nome = pet.Nome, Raridade = pet.Raridade })
			table.insert(nomes, pet.Nome .. " (" .. pet.Raridade .. ")")
		end
	end
	if n == 3 then
		notificar(jogador, "Aviso", "3 pets: " .. table.concat(nomes, ", "))
	else
		notificar(jogador, "Aviso", "Ganhou: " .. (nomes[1] or "?"))
	end
	Analytics.Onboarding(jogador, 4)
	Analytics.PassoLoja(jogador, 4)
	Analytics.Evento(jogador, "OvoAberto", n, { Ovo = chave })
	Analytics.Economia(jogador, "Sink", "Ouro", custo, d.Ouro, "Shop", chave)
	sincronizar(jogador)
end

local function acaoPet(jogador: Player, carga: any)
	local d = dadosJogador[jogador.UserId]
	if not d or type(carga) ~= "table" then
		return
	end
	if carga.Acao == "Equipar" and type(carga.Id) == "string" then
		local id = carga.Id
		local pet = d.Pets[id]
		if not pet then
			return
		end
		-- Segundo clique no mesmo pet desequipa (comportamento clássico).
		if idEquipado(d, id) then
			desequiparId(d, id)
			reconstruirPets(jogador)
			notificar(jogador, "Aviso", "Pet desequipado")
			sincronizar(jogador)
			return
		end
		if #d.PetsEquipados >= slots(jogador, d) then
			notificar(jogador, "Aviso", "Slots cheios!")
			return
		end
		table.insert(d.PetsEquipados, id)
		reconstruirPets(jogador)
		notificar(jogador, "Aviso", pet.Nome .. " equipado")
		Analytics.Onboarding(jogador, 5)
		Analytics.Evento(jogador, "PetEquipado", 1)
	elseif carga.Acao == "Equipar" and type(carga.Nome) == "string" then
		-- Compatibilidade: chave antiga "Nome|Estagio" escolhe uma instância livre.
		local alvo: string? = nil
		for id, pet in pairs(d.Pets) do
			if Economy.ChaveDePet(pet) == carga.Nome and not idEquipado(d, id) then
				alvo = id
				break
			end
		end
		if not alvo then
			-- Todas as cópias já equipadas: clique desequipa uma delas.
			for id, pet in pairs(d.Pets) do
				if Economy.ChaveDePet(pet) == carga.Nome and idEquipado(d, id) then
					desequiparId(d, id)
					reconstruirPets(jogador)
					notificar(jogador, "Aviso", "Pet desequipado")
					sincronizar(jogador)
					return
				end
			end
			return
		end
		if #d.PetsEquipados >= slots(jogador, d) then
			notificar(jogador, "Aviso", "Slots cheios!")
			return
		end
		table.insert(d.PetsEquipados, alvo)
		reconstruirPets(jogador)
		notificar(jogador, "Aviso", "Pet equipado")
		Analytics.Onboarding(jogador, 5)
		Analytics.Evento(jogador, "PetEquipado", 1)
	elseif carga.Acao == "DesequiparTodos" then
		-- Desequipa tudo de uma vez: um modelo por pet é reconstruído depois.
		d.PetsEquipados = {}
		limparPets(jogador)
		notificar(jogador, "Aviso", "Todos os pets foram desequipados")
	elseif carga.Acao == "ExcluirSelecionados" and type(carga.Nomes) == "table" then
		-- Apaga só instâncias livres das chaves pedidas; equipadas ficam.
		local removidos = 0
		for _, chave in ipairs(carga.Nomes) do
			if type(chave) == "string" then
				for id, pet in pairs(d.Pets) do
					if Economy.ChaveDePet(pet) == chave and not idEquipado(d, id) then
						d.Pets[id] = nil
						removidos += 1
					end
				end
			end
		end
		d.PetsEquipados = Economy.IdsValidos(d.Pets, d.PetsEquipados)
		reconstruirPets(jogador)
		notificar(jogador, "Aviso", removidos .. " pet(s) excluído(s)")
	elseif carga.Acao == "Melhores" then
		-- Ranking por força do pet; empate resolvido pelo id (determinístico).
		local lista: { { Id: string, Forca: number } } = {}
		for id, pet in pairs(d.Pets) do
			local def = Economy.Pet(pet.Nome)
			local forca = (def and Economy.MultiplicadorPet(def) or 1) * Economy.MultiplicadorEstagio(pet.Estagio)
			table.insert(lista, { Id = id, Forca = forca })
		end
		table.sort(lista, function(a, b)
			if a.Forca == b.Forca then
				return a.Id < b.Id
			end
			return a.Forca > b.Forca
		end)
		d.PetsEquipados = {}
		for _, item in ipairs(lista) do
			if #d.PetsEquipados >= slots(jogador, d) then
				break
			end
			table.insert(d.PetsEquipados, item.Id)
		end
		reconstruirPets(jogador)
	elseif carga.Acao == "Limpar" or carga.Acao == "LimparComuns" then
		-- Agrupa por chave e preserva um (o equipado, senão o primeiro).
		local grupos: { [string]: { string } } = {}
		for id, pet in pairs(d.Pets) do
			local chave = Economy.ChaveDePet(pet)
			local lista = grupos[chave]
			if lista then
				table.insert(lista, id)
			else
				grupos[chave] = { id }
			end
		end
		for chave, ids in pairs(grupos) do
			local def = Economy.Pet((Economy.SepararChave(chave)))
			local limparGrupo = carga.Acao == "Limpar" or (def ~= nil and def.Raridade == "Comum")
			if limparGrupo then
				local manter: string? = nil
				for _, id in ipairs(ids) do
					if idEquipado(d, id) then
						manter = id
						break
					end
				end
				manter = manter or ids[1]
				for _, id in ipairs(ids) do
					if id ~= manter then
						d.Pets[id] = nil
					end
				end
			end
		end
		d.PetsEquipados = Economy.IdsValidos(d.Pets, d.PetsEquipados)
		reconstruirPets(jogador)
		notificar(jogador, "Aviso", "Inventário limpo")
	end
	sincronizar(jogador)
end

local function fundirPet(jogador: Player, chave: string)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	if type(chave) ~= "string" then
		return
	end
	local nome, estagio = Economy.SepararChave(chave)
	local proximo = Economy.ProximoEstagio(estagio)
	-- Separa as instâncias da chave em livres e equipadas.
	local livres: { string } = {}
	local equipados: { string } = {}
	for id, pet in pairs(d.Pets) do
		if Economy.ChaveDePet(pet) == chave then
			if idEquipado(d, id) then
				table.insert(equipados, id)
			else
				table.insert(livres, id)
			end
		end
	end
	if #livres + #equipados < Config.Fusao.Necessario then
		notificar(jogador, "Aviso", "Precisa de " .. Config.Fusao.Necessario .. " pets iguais")
		return
	end
	if not proximo then
		notificar(jogador, "Aviso", "Pet já é Etéreo")
		return
	end
	-- Ordem determinística antes de consumir.
	table.sort(livres)
	table.sort(equipados)
	local consumir: { string } = {}
	for _, id in ipairs(livres) do
		if #consumir < Config.Fusao.Necessario then
			table.insert(consumir, id)
		end
	end
	-- Faltando livres, consome equipados a partir do fim da lista.
	local i = #equipados
	while #consumir < Config.Fusao.Necessario and i >= 1 do
		table.insert(consumir, equipados[i])
		i -= 1
	end
	for _, id in ipairs(consumir) do
		d.Pets[id] = nil
		desequiparId(d, id)
	end
	DarPet(d, nome, proximo)
	reconstruirPets(jogador)
	AetherFx:FireClient(jogador, "Evolucao", nome .. " -> " .. proximo)
	notificar(jogador, "Aviso", "Fusão concluída: " .. proximo)
	Analytics.Evento(jogador, "PetFundido", 1, { Pet = nome })
	QuestService.Registrar(jogador, "Fusao", nil, 1)
	sincronizar(jogador)
end

local function rebirth(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	-- Requisitos e reset vêm do serviço único (mesma regra exibida no HUD).
	local pode, motivo = RebirthService.PodeExecutar(d)
	if not pode then
		local req = RebirthService.Requisitos(d.Rebirths)
		if motivo == "Ouro" then
			local falta = math.max(0, math.floor(req.Ouro - d.Ouro))
			notificar(jogador, "Aviso", "Faltam " .. falta .. " Ouro")
		else
			notificar(jogador, "Aviso", "Rebirth exige Nível " .. req.Nivel)
		end
		return
	end
	-- Captura a recompensa antes do reset para formatar a mensagem.
	local recompensa = Economy.RecompensasRebirth(d.Rebirths)
	local ok, novo = RebirthService.Executar(d)
	if not ok or not novo then
		return
	end
	Analytics.Evento(jogador, "Rebirth", novo.Rebirths)
	QuestService.Registrar(jogador, "Rebirths", nil, 1)
	darFerramenta(jogador, 1)
	if jogador.Character then
		atualizarPatente(jogador, jogador.Character)
	end
	AetherFx:FireClient(jogador, "Evolucao", "REBIRTH " .. novo.Rebirths)
	local texto =
		string.format("Rebirth %d: +%.2fx permanente e +%d Gemas", novo.Rebirths, recompensa.Ganho, recompensa.Gemas)
	notificar(jogador, "Aviso", texto)
	-- Velocidade derivada do perfil continua valendo após o reset.
	aplicarVelocidade(jogador)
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
	Analytics.Economia(jogador, "Sink", "Gemas", runa.Preco, d.Gemas, "Shop", chave)
	Analytics.Evento(jogador, "RunaComprada", 1, { Runa = chave })
	notificar(jogador, "Aviso", runa.Nome .. " ativada!")
	sincronizar(jogador)
end

local function resgatarCodigo(jogador: Player, codigo: string)
	local d = dadosJogador[jogador.UserId]
	local info = Config.Codigos[codigo]
	-- Hub cartoon: o cliente usa o motivo para tremer o campo com precisão.
	if not d or not info then
		AetherNotify:FireClient(jogador, "CodigoErro", { Motivo = "invalido" })
		return
	end
	if d.CodigosResgatados[codigo] then
		AetherNotify:FireClient(jogador, "CodigoErro", { Motivo = "usado" })
		return
	end
	d.CodigosResgatados[codigo] = true
	d.Ouro += info.Ouro
	d.Gemas += info.Gemas
	Analytics.Evento(jogador, "CodigoResgatado", 1, { Codigo = codigo })
	if info.Ouro > 0 then
		Analytics.Economia(jogador, "Source", "Ouro", info.Ouro, d.Ouro, "Gameplay", "Codigo")
	end
	if info.Gemas > 0 then
		Analytics.Economia(jogador, "Source", "Gemas", info.Gemas, d.Gemas, "Gameplay", "Codigo")
	end
	QuestService.Registrar(jogador, "OuroGanho", nil, info.Ouro)
	-- Recompensa exata volta no evento: o modal mostra o prêmio e a animação.
	AetherNotify:FireClient(jogador, "CodigoOk", { Codigo = codigo, Ouro = info.Ouro, Gemas = info.Gemas })
	sincronizar(jogador)
end

local function resgatarPresente(jogador: Player, indice: number)
	local d = dadosJogador[jogador.UserId]
	local info = Config.Presentes[indice]
	if not d or not info then
		return
	end
	if d.GiftsColetados[indice] then
		notificar(jogador, "Aviso", "Presente já coletado")
		return
	end
	if os.time() - (sessaoInicio[jogador.UserId] or os.time()) < info.Tempo then
		notificar(jogador, "Aviso", "Ainda não desbloqueado")
		return
	end
	d.GiftsColetados[indice] = true
	d.Ouro += info.Ouro
	d.Gemas += info.Gemas
	Analytics.Evento(jogador, "PresenteColetado", 1, { Indice = indice })
	if info.Ouro > 0 then
		Analytics.Economia(jogador, "Source", "Ouro", info.Ouro, d.Ouro, "TimedReward", "Presente")
	end
	if info.Gemas > 0 then
		Analytics.Economia(jogador, "Source", "Gemas", info.Gemas, d.Gemas, "TimedReward", "Presente")
	end
	QuestService.Registrar(jogador, "Presente", nil, 1)
	QuestService.Registrar(jogador, "OuroGanho", nil, info.Ouro)
	notificar(jogador, "Aviso", "Presente " .. indice .. " coletado!")
	sincronizar(jogador)
end

-- Resgate de missão pelo id novo (capítulo ou diária).
local function resgatarMissao(jogador: Player, missaoId: string)
	local ok, msg = QuestService.Resgatar(jogador, missaoId)
	notificar(jogador, "Aviso", msg)
	if ok then
		Analytics.Evento(jogador, "MissaoResgatada", 1)
		sincronizar(jogador)
	end
end

-- Meteoro colossal com HP compartilhado e recompensas.
local function danificarMeteoro(jogador: Player, dano: number)
	local m = meteorAtual
	if not m or m.Parent == nil then
		return
	end
	local d = dadosJogador[jogador.UserId]
	local personagem = jogador.Character
	local hrpMeteoro = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrpMeteoro then
		return
	end
	local hp = m:GetAttribute("HP") :: number?
	if not hp or hp <= 0 then
		return
	end
	local agoraMeteoro = os.clock()
	-- Mesmo validador dos cristais: sem extrator valido na mao o HP nem e tocado.
	local valido, motivo = ValidacaoMineracao.Validar({
		TemPerfil = d ~= nil,
		JogadorVivo = jogadorVivo(jogador),
		Ferramenta = ferramentaNaMao(jogador),
		GearTier = if d then d.GearTier else 1,
		Distancia = (hrpMeteoro.Position - m.Position).Magnitude,
		AlcanceMaximo = 24,
		AlvoAtivo = hp > 0,
		VidaAlvo = hp,
		TempoRestante = nil,
		TempoDesdeUltimo = tempoDesdeUltimo(cooldownMeteoro, jogador.UserId, agoraMeteoro),
		CooldownMinimo = 0.3,
	})
	if not valido then
		if motivo == "sem_extrator" or motivo == "extrator_invalido" then
			alertarSemExtrator(jogador, "Equipe seu Extrator na mão para minerar o meteoro!")
		end
		return
	end
	cooldownMeteoro[jogador.UserId] = agoraMeteoro
	-- Poder 1..3 vale para dano E recompensa: sem inflar pelo Poder cru do gear.
	local poder = Economy.PoderMeteoro(if d then d.GearTier else 1)
	hp -= dano * poder * 100
	m:SetAttribute("HP", math.max(0, hp))
	contribuidores[jogador.UserId] = true
	local etiqueta = m:FindFirstChild("Etiqueta")
	local texto = etiqueta and etiqueta:FindFirstChild("Texto")
	if texto and texto:IsA("TextLabel") then
		texto.Text = "METEORO ETÉREO\n" .. math.ceil(math.max(0, hp)) .. " / " .. Config.Meteoro.Vida
	end
	if hp <= 0 then
		local zonaM = (m:GetAttribute("Zona") :: number?) or 1
		local multZona = Config.Meteoro.MultiplicadorZona[zonaM] or 1
		for userId, _ in pairs(contribuidores) do
			local alvo = Players:GetPlayerByUserId(userId)
			local dados = dadosJogador[userId]
			if alvo and dados then
				local rec = Economy.RecompensaMeteoro(dados.GearTier, multZona)
				local ganho = rec.Fragmentos
				local livre = capacidade(alvo, dados) - dados.Fragmentos
				local recebido = math.max(0, math.min(ganho, livre))
				local ouro = rec.Ouro
				local gemas = rec.Gemas
				local xp = rec.XP
				dados.Fragmentos += recebido
				dados.Gemas += gemas
				dados.Ouro += ouro
				adicionarXP(alvo, xp)
				QuestService.Registrar(alvo, "OuroGanho", nil, ouro)
				buffMeteoro[userId] = os.clock() + Config.Meteoro.BuffDuracao
				if math.random() < Config.Meteoro.ChancePet then
					if contarPetsPerfil(dados) < capacidadePets(alvo, dados) then
						DarPet(dados, Config.PetExclusivo.Nome, "Normal")
						notificar(alvo, "Aviso", "Pet exclusivo: Fragmento Estelar!")
					else
						-- Inventário cheio: converte o pet em ouro em vez de estourar a capacidade.
						local conversao = math.floor(math.max(0, ouro) * 0.5)
						dados.Ouro += conversao
						QuestService.Registrar(alvo, "OuroGanho", nil, conversao)
						notificar(
							alvo,
							"Aviso",
							"Inventário de pets cheio: Fragmento Estelar virou +"
								.. Economy.Formatar(conversao)
								.. " Ouro"
						)
					end
				end
				-- Mensagem exata do que foi creditado, com BigNum formatado.
				local resumo = listaRecompensas({
					"+" .. Economy.Formatar(ouro) .. " Ouro",
					"+" .. Economy.Formatar(gemas) .. " Gemas",
					"+" .. Economy.Formatar(xp) .. " XP",
					"+" .. Economy.Formatar(recebido) .. " Fragmentos",
				})
				notificar(alvo, "Aviso", "Meteoro quebrado! Você recebeu: " .. resumo)
				-- Mochila lotada: a recompensa é clampada e o jogador precisa saber.
				if recebido < ganho then
					notificar(alvo, "Aviso", "Mochila cheia! Venda na Forja.")
				end
				sincronizar(alvo)
			end
		end
		contribuidores = {}
		AetherNotify:FireAllClients("Anuncio", "O meteoro foi destruído pelos mineradores!")
		-- O evento acabou: as barras de cristal da cratera voltam a aparecer.
		ocultarBarrasCristal(m.Position, 55, false)
		if meteorModelo then
			meteorModelo:Destroy()
			meteorModelo = nil
		else
			m:Destroy()
		end
		meteorAtual = nil
	end
end

local function spawnMeteor(zonaForcada: number?)
	if meteorAtual then
		return
	end
	-- Sorteia uma das 3 ilhas e um ponto terrestre livre dentro dela.
	local indiceZona = math.clamp(math.floor(zonaForcada or math.random(1, #Config.Zonas)), 1, #Config.Zonas)
	local zonaSorteada = Config.Zonas[indiceZona]
	local anguloQueda = math.random() * math.pi * 2
	local distancia = math.random(28, Config.Meteoro.RaioZona)
	local centro = zonaSorteada.Centro
		+ Vector3.new(math.cos(anguloQueda) * distancia, 0, math.sin(anguloQueda) * distancia)
	-- Raio real do chão sob o impacto (ignora personagens, pets, cristais e o meteoro).
	local filtroSolo = RaycastParams.new()
	filtroSolo.FilterType = Enum.RaycastFilterType.Exclude
	local ignorarSolo: { Instance } = { cristaisFolder, petsFolder }
	for _, j in ipairs(Players:GetPlayers()) do
		if j.Character then
			table.insert(ignorarSolo, j.Character)
		end
	end
	filtroSolo.FilterDescendantsInstances = ignorarSolo
	local hitSolo = workspace:Raycast(Vector3.new(centro.X, 200, centro.Z), Vector3.new(0, -400, 0), filtroSolo)
	local chaoY = if hitSolo then hitSolo.Position.Y else 1
	-- Círculo de alerta no chão real, 3 s antes da queda.
	local raio = Config.Meteoro.RaioQueda
	local alerta = Instance.new("Part")
	alerta.Name = "AlertaMeteoro"
	alerta.Shape = Enum.PartType.Cylinder
	alerta.Size = Vector3.new(0.4, raio * 2, raio * 2)
	alerta.CFrame = CFrame.new(centro.X, chaoY + 0.12, centro.Z) * CFrame.Angles(0, 0, math.rad(90))
	alerta.Color = Color3.fromRGB(255, 70, 70)
	alerta.Material = Enum.Material.Neon
	alerta.Transparency = 0.35
	alerta.Anchored = true
	alerta.CanCollide = false
	alerta.CanTouch = false
	alerta.CanQuery = false
	alerta.Parent = workspace
	-- Feixe vertical do meteoro durante os 3 s de alerta (some na queda).
	local beaconMeteoro = Instance.new("Part")
	beaconMeteoro.Name = "BeaconMeteoro"
	beaconMeteoro.Anchored, beaconMeteoro.CanCollide, beaconMeteoro.CanTouch, beaconMeteoro.CanQuery =
		true, false, false, false
	beaconMeteoro.Size = Vector3.new(1.2, 36, 1.2)
	beaconMeteoro.Material = Enum.Material.Neon
	beaconMeteoro.Color = Color3.fromRGB(255, 110, 70)
	beaconMeteoro.Transparency = 0.55
	beaconMeteoro.CFrame = CFrame.new(centro.X, chaoY + 18, centro.Z)
	beaconMeteoro.Parent = workspace
	local luzBeaconMeteoro = Instance.new("PointLight")
	luzBeaconMeteoro.Color = Color3.fromRGB(255, 120, 70)
	luzBeaconMeteoro.Range = 30
	luzBeaconMeteoro.Brightness = 2
	luzBeaconMeteoro.Parent = beaconMeteoro
	AetherNotify:FireAllClients("Anuncio", "METEORO A CAMINHO! Saia da área de impacto.")
	task.delay(Config.Meteoro.Alerta, function()
		if alerta.Parent then
			alerta:Destroy()
		end
		if beaconMeteoro.Parent then
			beaconMeteoro:Destroy()
		end
	end)

	-- Rocha minerável: 7–9 studs, cai do alto e assenta no chão.
	local tam = math.random(Config.Meteoro.TamanhoMin + 1, Config.Meteoro.TamanhoMax + 1)
	local modeloMeteoro = ModelFactory.meteorito()
	if not modeloMeteoro then
		return
	end
	modeloMeteoro.Name = "MeteoroColossal"
	local m = modeloMeteoro.PrimaryPart
	if not m then
		modeloMeteoro:Destroy()
		return
	end
	-- O asset tem 2 studs; escala para o tamanho sorteado (7–9 studs).
	modeloMeteoro:ScaleTo(tam / 2.0)
	local cfCaixa, tamCaixa = modeloMeteoro:GetBoundingBox()
	local pivoInicial = modeloMeteoro:GetPivot()
	-- Pivô alvo: base geométrica (minY da caixa) exatamente no chão real.
	local alvoQueda = pivoInicial
		+ Vector3.new(
			centro.X - cfCaixa.Position.X,
			(chaoY + tamCaixa.Y * 0.5) - cfCaixa.Position.Y,
			centro.Z - cfCaixa.Position.Z
		)
	-- Fica oculto durante o alerta (nunca suspenso no céu); só entra no Workspace na queda.
	m:SetAttribute("HP", Config.Meteoro.Vida)
	m:SetAttribute("Zona", indiceZona)
	for _, peca in ipairs(modeloMeteoro:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.Anchored = true
			peca.CanCollide = false
			peca.CanTouch = false
			peca.CanQuery = false
		end
	end
	modeloMeteoro.Parent = nil
	meteorAtual = m
	meteorModelo = modeloMeteoro
	-- Brasa interna: luz curta e fumaca, sem tingir a rocha inteira de amarelo.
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
	-- Pedras/detritos só nascem depois do pouso, já no chão real (nunca no céu).
	local bg = Instance.new("BillboardGui")
	-- Etiqueta menor e mais perto do topo da rocha; o fundo escuro leve separa o texto do fogo.
	bg.Name, bg.Size, bg.StudsOffsetWorldSpace, bg.AlwaysOnTop, bg.LightInfluence, bg.MaxDistance =
		"Etiqueta",
		UDim2.fromOffset(236, 62),
		-- +3.2 studs acima da altura da rocha: o personagem nunca cobre a etiqueta.
		Vector3.new(0, (chaoY + tamCaixa.Y) - alvoQueda.Position.Y + 1.6, 0),
		true,
		0.1,
		42
	local fundo = Instance.new("Frame")
	fundo.Name, fundo.Size, fundo.BackgroundColor3, fundo.BackgroundTransparency, fundo.BorderSizePixel =
		"Fundo", UDim2.new(1, 0, 1, 0), Color3.fromRGB(10, 14, 22), 0.12, 0
	fundo.Parent = bg
	local cantoFundo = Instance.new("UICorner")
	cantoFundo.CornerRadius = UDim.new(0, 8)
	cantoFundo.Parent = fundo
	local label = Instance.new("TextLabel")
	-- TextScaled exige TextWrapped=true neste Roblox; as duas linhas já são explícitas.
	label.Name, label.Size, label.BackgroundTransparency, label.Text, label.TextColor3, label.TextScaled, label.TextWrapped, label.Font, label.TextStrokeTransparency, label.Parent =
		"Texto",
		UDim2.new(1, 0, 1, 0),
		1,
		"METEORO ETÉREO\n" .. Config.Meteoro.Vida .. " / " .. Config.Meteoro.Vida,
		Color3.new(1, 1, 1),
		true,
		true,
		Enum.Font.GothamBold,
		0.1,
		bg
	bg.Parent = m

	local valorQueda = Instance.new("CFrameValue")
	valorQueda.Value = modeloMeteoro:GetPivot()
	local conexaoQueda = valorQueda:GetPropertyChangedSignal("Value"):Connect(function()
		if meteorAtual == m then
			modeloMeteoro:PivotTo(valorQueda.Value)
		end
	end)
	local queda = TweenService:Create(
		valorQueda,
		TweenInfo.new(0.65, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
		{ Value = alvoQueda }
	)
	local pousou = false
	local function pousar()
		if pousou or meteorAtual ~= m then
			return
		end
		pousou = true
		conexaoQueda:Disconnect()
		if valorQueda.Parent then
			valorQueda:Destroy()
		end
		-- Garantia final: assenta a base no chão mesmo se o tween atrasar.
		modeloMeteoro:PivotTo(alvoQueda)
		if meteorAtual ~= m then
			return
		end
		-- Prioridade do card do evento: some com barras de cristal no raio da cratera.
		ocultarBarrasCristal(alvoQueda.Position, 55, true)
		-- Rocha visual: sempre âncora, sem empurrar/carregar o jogador.
		for _, peca in ipairs(modeloMeteoro:GetDescendants()) do
			if peca:IsA("BasePart") then
				peca.Anchored = true
				peca.CanCollide = false
				peca.CanTouch = false
				peca.CanQuery = true
			end
		end
		m.CanCollide = false
		m.CanTouch = false
		m.CanQuery = true
		-- Cratera + anel de 8–14 pedras queimadas no Y real do chão.
		local impacto = Instance.new("Folder")
		impacto.Name = "ImpactoMeteoro"
		impacto.Parent = modeloMeteoro
		local cratera = Instance.new("Part")
		cratera.Name = "CrateraMeteoro"
		cratera.Shape = Enum.PartType.Cylinder
		cratera.Size = Vector3.new(0.16, raio * 1.7, raio * 1.7)
		cratera.CFrame = CFrame.new(centro.X, chaoY + 0.09, centro.Z) * CFrame.Angles(0, 0, math.rad(90))
		cratera.Color = Color3.fromRGB(30, 25, 23)
		cratera.Material = Enum.Material.Slate
		cratera.Transparency = 0.12
		cratera.Anchored = true
		cratera.CanCollide = false
		cratera.CanTouch = false
		cratera.CanQuery = false
		cratera.CastShadow = false
		cratera.Parent = impacto
		local queimado = Instance.new("Part")
		queimado.Name = "MarcaQueimado"
		queimado.Shape = Enum.PartType.Cylinder
		queimado.Size = Vector3.new(0.1, raio * 2.15, raio * 2.15)
		queimado.CFrame = CFrame.new(centro.X, chaoY + 0.14, centro.Z) * CFrame.Angles(0, 0, math.rad(90))
		queimado.Color = Color3.fromRGB(58, 42, 34)
		queimado.Material = Enum.Material.Slate
		queimado.Transparency = 0.55
		queimado.Anchored = true
		queimado.CanCollide = false
		queimado.CanTouch = false
		queimado.CanQuery = false
		queimado.CastShadow = false
		queimado.Parent = impacto
		local rng = Random.new(os.clock())
		local qtdPedras = rng:NextInteger(8, 14)
		for i = 1, qtdPedras do
			local ang = (math.pi * 2 / qtdPedras) * i + rng:NextNumber(-0.22, 0.22)
			local dist = (tam * 0.52) + rng:NextNumber(0.4, 2.6)
			local sx = rng:NextNumber(0.7, 1.9)
			local sy = rng:NextNumber(0.45, 1.15)
			local sz = rng:NextNumber(0.7, 1.7)
			local pedra = Instance.new("Part")
			pedra.Name = "PedraImpacto" .. i
			pedra.Size = Vector3.new(sx, sy, sz)
			pedra.CFrame = CFrame.new(
				centro.X + math.cos(ang) * dist,
				chaoY + sy * 0.38 + 0.04,
				centro.Z + math.sin(ang) * dist
			) * CFrame.Angles(
				math.rad(rng:NextNumber(-38, 38)),
				rng:NextNumber(0, math.pi * 2),
				math.rad(rng:NextNumber(-38, 38))
			)
			pedra.Material = Enum.Material.Slate
			pedra.Color = Color3.fromRGB(44, 38, 35):Lerp(Color3.fromRGB(96, 58, 38), rng:NextNumber())
			pedra.Anchored = true
			pedra.CanCollide = false
			pedra.CanTouch = false
			pedra.CanQuery = false
			pedra.Parent = impacto
		end
		for i = 1, 4 do
			local ang = (math.pi * 2 / 4) * i + 0.6
			local brasaPeca = Instance.new("Part")
			brasaPeca.Name = "BrasaImpacto" .. i
			brasaPeca.Size = Vector3.new(0.34, 0.18, 0.34)
			brasaPeca.CFrame = CFrame.new(
				centro.X + math.cos(ang) * (tam * 0.46),
				chaoY + 0.16,
				centro.Z + math.sin(ang) * (tam * 0.46)
			)
			brasaPeca.Color = Color3.fromRGB(255, 104, 36)
			brasaPeca.Material = Enum.Material.Neon
			brasaPeca.Anchored = true
			brasaPeca.CanCollide = false
			brasaPeca.CanTouch = false
			brasaPeca.CanQuery = false
			brasaPeca.Parent = impacto
			if i <= 2 then
				local brilho = Instance.new("PointLight")
				brilho.Color = Color3.fromRGB(255, 118, 48)
				brilho.Brightness = 0.55
				brilho.Range = 6
				brilho.Parent = brasaPeca
			end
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
	end
	queda.Completed:Connect(pousar)
	task.delay(Config.Meteoro.Alerta, function()
		if meteorAtual ~= m then
			return
		end
		if not pousou then
			modeloMeteoro:PivotTo(alvoQueda + Vector3.new(0, 55, 0))
			modeloMeteoro.Parent = workspace
			queda:Play()
		end
		-- Timeout garantido de pouso (nunca fica preso no céu).
		task.delay(0.85, pousar)
	end)
	task.delay(Config.Meteoro.Alerta + 60.7, function()
		if meteorAtual == m then
			contribuidores = {}
			ocultarBarrasCristal(m.Position, 55, false)
			if meteorModelo then
				meteorModelo:Destroy()
				meteorModelo = nil
			else
				m:Destroy()
			end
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
	notificar(jogador, "Aviso", "FRENESI ETÉREO! x" .. FRENESI.Multiplicador .. " por " .. FRENESI.Duracao .. "s")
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
		notificar(jogador, "Aviso", "NÍVEL MÁXIMO")
		return
	end
	local custo = Economy.CustoUpgrade(chave, nivel)
	if custo ~= custo or custo == math.huge or custo < 0 then
		return
	end
	-- Saldo bruto: o sanitize só entra para barrar NaN/inf/negativo.
	local saldo = if d.Ouro ~= d.Ouro or d.Ouro < 0 then 0 else d.Ouro
	if saldo < custo then
		notificar(jogador, "Aviso", "Faltam " .. (custo - saldo) .. " de ouro")
		return
	end
	d.Ouro = saldo - custo
	d.Upgrades[chave] = nivel + 1
	Analytics.Economia(jogador, "Sink", "Ouro", custo, d.Ouro, "Shop", "Upgrade_" .. chave)
	Analytics.Evento(jogador, "UpgradeComprado", nivel + 1, { Upgrade = chave })
	if chave == "Velocidade" then
		-- Fonte única: perfil carregado define a velocidade no Humanoid.
		aplicarVelocidade(jogador)
	end
	notificar(jogador, "Aviso", info.Nome .. " Nv." .. (nivel + 1) .. " por " .. custo .. " ouro")
	sincronizar(jogador)
end

-- Zona mais alta liberada: escala o prêmio de ouro da roleta.
local function zonaMaisAlta(d: DataManager.Dados): number
	local maior = 1
	for zona, liberada in pairs(d.UnlockedZones) do
		if liberada == true and zona > maior then
			maior = zona
		end
	end
	return maior
end

-- B4: resgata marco do Diário (descoberta de pets). Idempotente e validado no servidor.
local function resgatarMarcoDiario(jogador: Player, idMarco: string)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	local alvo: any = nil
	for _, marco in ipairs(DiarioConfig.Marcos) do
		if marco.Id == idMarco then
			alvo = marco
			break
		end
	end
	if not alvo then
		return
	end
	if d.DiarioMarcosResgatados[idMarco] == true then
		notificar(jogador, "Aviso", "Marco já resgatado.")
		return
	end
	local descobertos = DiarioConfig.ContarDescobertos(d.PetsDescobertos)
	if descobertos < alvo.Quantidade then
		notificar(jogador, "Aviso", "Você ainda não atingiu esse marco do Diário.")
		return
	end
	-- Marca antes de conceder para evitar dupla concessão em chamadas repetidas.
	d.DiarioMarcosResgatados[idMarco] = true
	if alvo.RecompensaTipo == "Ouro" then
		d.Ouro += math.max(0, math.floor(alvo.Valor or 0))
	elseif alvo.RecompensaTipo == "Gemas" then
		d.Gemas += math.max(0, math.floor(alvo.Valor or 0))
	elseif alvo.RecompensaTipo == "Pocao" and type(alvo.RecompensaId) == "string" then
		d.BoostInventory[alvo.RecompensaId] = (d.BoostInventory[alvo.RecompensaId] or 0)
			+ math.max(0, math.floor(alvo.Valor or 1))
	end
	notificar(jogador, "Sucesso", "Marco do Diário resgatado: " .. tostring(alvo.Texto))
	Analytics.Evento(jogador, "ConquistaResgatada", 1, { Marco = idMarco })
	sincronizar(jogador)
end

-- Roleta da Sorte: cobra, sorteia e entrega tudo no servidor.
-- O cliente recebe apenas o índice sorteado para animar o disco.
local function girarRoleta(jogador: Player, carga: any)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	local modo = if type(carga) == "table" and type(carga.Modo) == "string" then carga.Modo else "Gratis"
	local agora = os.time()
	local giros = 1

	if modo == "Gratis" then
		if agora - (d.LastFreeSpinTime or 0) < RoletaConfig.IntervaloGratis then
			notificar(jogador, "RoletaErro", { Motivo = "espera" })
			return
		end
	elseif modo == "Gemas" or modo == "Robux" then
		local pedido = 1
		if type(carga) == "table" and Validadores.NumeroFinito(carga.Giros) then
			pedido = Validadores.Inteiro(carga.Giros, 1, 100, 1)
		end
		local preco = RoletaService.PrecoPorGiros(pedido)
		if not preco then
			notificar(jogador, "RoletaErro", { Motivo = "invalido" })
			return
		end
		if modo == "Robux" then
			-- Sem produto publicado, o servidor nunca credita giro de graça.
			notificar(jogador, "RoletaErro", { Motivo = "robux" })
			return
		end
		if (d.Gemas or 0) < preco.Gemas then
			notificar(jogador, "RoletaErro", { Motivo = "gemas" })
			return
		end
		giros = preco.Giros
	else
		return
	end

	-- Inventário cheio: recusa antes de cobrar ou consumir o giro grátis.
	if contarPetsPerfil(d) >= capacidadePets(jogador, d) then
		notificar(jogador, "RoletaErro", { Motivo = "pets" })
		return
	end

	if modo == "Gratis" then
		d.LastFreeSpinTime = agora
	elseif modo == "Gemas" then
		local preco = RoletaService.PrecoPorGiros(giros)
		if preco then
			d.Gemas -= preco.Gemas
		end
	end

	local zona = zonaMaisAlta(d)
	local resultados: { { Indice: number, Texto: string, Icone: string, Cor: Color3 } } = {}
	for _ = 1, giros do
		local indice = RoletaService.Sortear()
		local fatia = RoletaService.Fatia(indice)
		if fatia then
			if fatia.Tipo == "Ouro" then
				local ouro = RoletaService.OuroDaZona(fatia.OuroBase or 0, zona)
				d.Ouro += ouro
				table.insert(resultados, {
					Indice = indice,
					Texto = "+" .. Economy.Formatar(ouro) .. " Ouro",
					Icone = fatia.Icone,
					Cor = fatia.Cor,
				})
			elseif fatia.Tipo == "Gemas" then
				local gemas = fatia.Gemas or 0
				d.Gemas += gemas
				table.insert(resultados, {
					Indice = indice,
					Texto = "+" .. gemas .. " Gemas",
					Icone = fatia.Icone,
					Cor = fatia.Cor,
				})
			elseif fatia.Tipo == "Boost" and fatia.Boost then
				d.BoostInventory[fatia.Boost] = (d.BoostInventory[fatia.Boost] or 0) + 1
				table.insert(resultados, {
					Indice = indice,
					Texto = fatia.Nome .. " (15 min)",
					Icone = fatia.Icone,
					Cor = fatia.Cor,
				})
			elseif fatia.Tipo == "Pet" and fatia.Pet then
				if contarPetsPerfil(d) < capacidadePets(jogador, d) then
					DarPet(d, fatia.Pet)
					table.insert(resultados, {
						Indice = indice,
						Texto = fatia.Nome .. " Lendário",
						Icone = fatia.Icone,
						Cor = fatia.Cor,
					})
				else
					-- Inventário cheio: converte em ouro padrão da zona sem estourar o teto.
					local ouro = RoletaService.OuroDaZona(RoletaConfig.Fatias[1].OuroBase or 750, zona)
					d.Ouro += ouro
					table.insert(resultados, {
						Indice = indice,
						Texto = "+" .. Economy.Formatar(ouro) .. " Ouro (inventário cheio)",
						Icone = fatia.Icone,
						Cor = fatia.Cor,
					})
				end
			end
		end
	end

	Analytics.Evento(jogador, "RoletaGiro", giros, { Modo = modo })
	Analytics.PassoLoja(jogador, 3)
	Analytics.PassoLoja(jogador, 4)
	notificar(jogador, "RoletaResultado", {
		Modo = modo,
		Giros = giros,
		Resultados = resultados,
		GratisEm = agora + RoletaConfig.IntervaloGratis,
		Gemas = d.Gemas,
		Ouro = d.Ouro,
	})
	sincronizar(jogador)
end

-- Comandos validados do cliente.
AetherEvent.OnServerEvent:Connect(function(jogador, acao, carga, extra)
	if type(acao) ~= "string" or not dadosJogador[jogador.UserId] then
		return
	end
	-- Rate limit global: 20 eventos por segundo por jogador evita spam de rede/CPU.
	local agoraRede = os.clock()
	local janela = janelaEventos[jogador.UserId]
	if not janela or agoraRede - janela.Inicio >= 1 then
		janelaEventos[jogador.UserId] = { Inicio = agoraRede, Contagem = 1 }
	else
		janela.Contagem += 1
		if janela.Contagem > LIMITE_EVENTOS_POR_SEGUNDO then
			return
		end
	end
	-- F8: rate limit granular por acao (Mine/Sell/Buy/Hatch/Fuse/Spin/Code/Claim/Admin/Teleport).
	local bucketAcao = RateLimit.MapearEvento(acao)
	local estadoRede = rateLimites[jogador.UserId]
	if not bucketAcao or not estadoRede or not RateLimit.Permitir(estadoRede, bucketAcao, agoraRede) then
		return
	end
	if acao == "Extrair" and typeof(carga) == "Instance" then
		-- Remoto do meteoro passa pelo mesmo validador; instancia forjada nao fura nada.
		local alvoMeteoro = meteorAtual
		if alvoMeteoro and (carga == alvoMeteoro or carga:IsDescendantOf(alvoMeteoro)) then
			danificarMeteoro(jogador, 1)
		else
			-- Crítico de ritmo exige janela de tempo do servidor, nunca flag do cliente.
			extrair(jogador, carga, false)
		end
	elseif acao == "Vender" then
		vender(jogador)
	elseif acao == "EvoluirGear" then
		evoluirGear(jogador)
	elseif acao == "ComprarOvo" then
		-- Aceita a chave antiga (1x) e a tabela nova com Count opcional.
		if type(carga) == "string" then
			local chave = Validadores.Texto(carga, 40)
			if chave then
				comprarOvo(jogador, chave)
			end
		elseif type(carga) == "table" then
			local chave = Validadores.Texto(carga.Ovo, 40)
			if chave then
				comprarOvo(jogador, chave, Validadores.Inteiro(carga.Count, 1, 3, 1))
			end
		end
	elseif acao == "Pet" and Validadores.Tabela(carga) and type(carga.Acao) == "string" then
		acaoPet(jogador, carga)
	elseif acao == "Fusao" then
		local chave = Validadores.Texto(carga, 48)
		if chave then
			fundirPet(jogador, chave)
		end
	elseif acao == "Rebirth" then
		rebirth(jogador)
	elseif acao == "Runa" then
		local chave = Validadores.Texto(carga, 32)
		if chave then
			comprarRuna(jogador, chave)
		end
	elseif acao == "Codigo" then
		local codigo = Validadores.Texto(carga, 32)
		if codigo then
			resgatarCodigo(jogador, codigo)
		end
	elseif acao == "Presente" then
		local indice = Validadores.Id(carga, 1, 20)
		if indice then
			resgatarPresente(jogador, indice)
		end
	elseif acao == "Roleta" then
		girarRoleta(jogador, carga)
	elseif acao == "Preferencias" and type(carga) == "table" then
		local d = dadosJogador[jogador.UserId]
		if d then
			-- Só chaves conhecidas; booleanos e Volume sanitizado: nada estranho entra no save.
			local volume = Validadores.Numero(carga.Volume, 0, 1, 1)
			d.Preferencias = {
				Som = carga.Som ~= false,
				Popups = carga.Popups ~= false,
				Guia = carga.Guia ~= false,
				Tremor = carga.Tremor ~= false,
				Particulas = carga.Particulas ~= false,
				Feedback = carga.Feedback ~= false,
				Volume = math.clamp(volume, 0, 1),
			}
			sincronizar(jogador)
		end
	elseif acao == "ResgatarMissao" then
		local missaoId = Validadores.Texto(carga, 64)
		if missaoId then
			resgatarMissao(jogador, missaoId)
		end
	elseif acao == "ResgatarMarcoDiario" then
		local marcoId = Validadores.Texto(carga, 64)
		if marcoId then
			resgatarMarcoDiario(jogador, marcoId)
		end
	elseif acao == "IrSantuarioEter" then
		-- Santuário fica na Zona 2: exige nível e portal liberado, com cooldown curto.
		local d = dadosJogador[jogador.UserId]
		local zonaEter = Config.Zonas[Config.Eter.Zona]
		if not d or d.Nivel < zonaEter.Nivel or not DataManager.zonaLiberada(jogador, Config.Eter.Zona) then
			notificar(jogador, "Aviso", "Libere o portal do Vale Esmeralda primeiro!")
			return
		end
		local agoraSantuario = os.clock()
		if agoraSantuario - (cooldownSantuario[jogador.UserId] or 0) < 2 then
			return
		end
		local ancora = estacoes:FindFirstChild("AncoraEter") or estacoes:FindFirstChild("SantuarioEter")
		local char = jogador.Character
		if ancora and ancora:IsA("BasePart") and char then
			cooldownSantuario[jogador.UserId] = agoraSantuario
			local destino = ancora.Position + Vector3.new(10, 4, 10)
			char:PivotTo(CFrame.new(destino))
			notificar(jogador, "Aviso", "Você chegou ao Santuário de Éter!")
		end
	elseif acao == "VIPComprado" then
		-- O cliente avisa após a compra; quem decide é o servidor.
		task.spawn(atualizarVIP, jogador)
	elseif acao == "Upgrade" then
		local chave = Validadores.Texto(carga, 32)
		if chave then
			comprarUpgrade(jogador, chave)
		end
	elseif acao == "LojaAberta" then
		-- Funil da Loja (F8): abre sessao nova com GUID e marca o passo 7 do onboarding.
		Analytics.Onboarding(jogador, 7)
		Analytics.Evento(jogador, "LojaAberta", 1)
		Analytics.IniciarSessaoLoja(jogador)
	elseif acao == "LojaAba" and type(carga) == "table" then
		local aba = Validadores.Texto(carga.Aba, 24)
		if aba == "Gamepasses" or aba == "Pocoes" or aba == "Moedas" then
			Analytics.PassoLoja(jogador, 2)
		end
	elseif acao == "DispararMeteoro" then
		-- B7: acao admin legada, sempre validada por whitelist.
		if not AdminService.PodeAdmin(jogador) then
			notificar(jogador, "Aviso", "Sem permissao de admin")
			return
		end
		spawnMeteor()
		notificar(jogador, "Aviso", "Meteoro disparado")
	elseif acao == "Frenesi" then
		-- B7: acao admin legada, sempre validada por whitelist.
		if not AdminService.PodeAdmin(jogador) then
			notificar(jogador, "Aviso", "Sem permissao de admin")
			return
		end
		ativarFrenesi(jogador)
	elseif acao == "BuyBoostPotion" then
		local chave = Validadores.Texto(carga, 32)
		if chave then
			local ok, msg = BoostService.Comprar(dadosJogador[jogador.UserId], chave)
			notificar(jogador, "Aviso", msg)
			if ok then
				Analytics.Evento(jogador, "BoostPotionUsado", 1, { Pocao = chave })
				sincronizar(jogador)
			end
		end
	elseif acao == "ActivateBoostPotion" then
		local chave = Validadores.Texto(carga, 32)
		if chave then
			local ok, msg = BoostService.Ativar(dadosJogador[jogador.UserId], chave)
			notificar(jogador, "Aviso", msg)
			if ok then
				Analytics.Evento(jogador, "BoostPotionUsado", 1, { Pocao = chave })
				QuestService.Registrar(jogador, "Pocao", nil, 1)
				aplicarVelocidade(jogador)
				sincronizar(jogador)
			end
		end
	elseif acao == "AdminComando" then
		-- Payload aceito: string + tabela extra, ou tabela {Comando, Args}.
		local comandoBruto: string? = if type(carga) == "string" then carga else nil
		local argumentos: any = extra
		if type(carga) == "table" then
			comandoBruto = if type(carga.Comando) == "string" then carga.Comando else nil
			argumentos = carga.Args
		end
		local comando = if comandoBruto then Validadores.Texto(comandoBruto, 32) else nil
		if not comando or comando == "" then
			notificar(jogador, "AdminResultado", { ok = false, mensagem = "Comando de admin inválido" })
			return
		end
		if not AdminService.PodeAdmin(jogador) then
			notificar(jogador, "AdminResultado", { ok = false, mensagem = "Sem permissão de admin" })
			return
		end
		local chamou, ok, resultado = pcall(AdminService.Executar, jogador, comando, argumentos)
		if not chamou then
			ok, resultado = false, "Erro interno no comando"
		end
		-- Recurso/pocao mudam o perfil sem reenviar Estado: aplica stats/tool e sincroniza.
		if ok and (comando == "recurso" or comando == "dar" or comando == "pocao") then
			reconciliarAdmin(jogador)
		end
		local mensagem = if type(resultado) == "string"
			then resultado
			else (if ok then "Comando executado" else "Falha ao executar")
		notificar(jogador, "AdminResultado", {
			ok = ok,
			mensagem = mensagem,
			Comando = comando,
			Dados = if type(resultado) == "table" then resultado else nil,
		})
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

-- E1: prepara raridade, HP e barra de cada cristal antes de ligar os cliques.
for _, c in ipairs(cristaisFolder:GetChildren()) do
	local parte = parteDoCristal(c)
	if parte then
		prepararCristal(parte)
	end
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
-- Uma bancada por zona: todas abrem a mesma janela de Gear.
for _, nome in ipairs({ "BancadaGear", "BancadaGearZ2", "BancadaGearZ3" }) do
	local estacao = estacoes:FindFirstChild(nome)
	local alvo: BasePart? = if estacao and estacao:IsA("BasePart") then estacao else nil
	local pp = alvo and alvo:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		pp.Triggered:Connect(function(j)
			notificar(j, "AbrirBancada", true)
		end)
	end
end
-- Uma máquina de fusão por zona.
for _, nome in ipairs({ "MaquinaFusao", "MaquinaFusaoZ2", "MaquinaFusaoZ3" }) do
	local estacao = estacoes:FindFirstChild(nome)
	local alvo: BasePart? = if estacao and estacao:IsA("BasePart") then estacao else nil
	local pp = alvo and alvo:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		pp.Triggered:Connect(function(j)
			notificar(j, "AbrirFusao", true)
		end)
	end
end
-- Um altar de rebirth por zona.
for _, nome in ipairs({ "AltarRebirth", "AltarZ2", "AltarZ3" }) do
	local estacao = estacoes:FindFirstChild(nome)
	local alvo: BasePart? = if estacao and estacao:IsA("BasePart") then estacao else nil
	local pp = alvo and alvo:FindFirstChildOfClass("ProximityPrompt")
	if pp then
		pp.Triggered:Connect(function(j)
			notificar(j, "AbrirRebirth", true)
		end)
	end
end
-- Baú VIP: 1 resgate a cada 3 h por jogador; saldo e carimbo só no servidor.
local function reclamarBauVIP(jogador: Player)
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	if not Monetization.possui(jogador, "ImperadorVIP") then
		notificar(jogador, "Aviso", "Apenas Imperador VIP")
		return
	end
	local pronto = (d.LastVipChestClaim or 0) + Config.VIP.INTERVALO
	local restante = pronto - os.time()
	if restante > 0 then
		-- Em recarga: informa o tempo e não credita nenhuma gema.
		local h = math.floor(restante / 3600)
		local m = math.floor((restante % 3600) / 60)
		local s = restante % 60
		notificar(jogador, "Aviso", string.format("Baú VIP em recarga: %02d:%02d:%02d", h, m, s))
		return
	end
	d.LastVipChestClaim = os.time()
	d.Gemas += Config.VIP.GEMAS
	-- O cliente abre a tampa (osso Lid) ao ver o atributo.
	local bau = estacoes:FindFirstChild("BauVIP")
	local visualBau = bau and bau:FindFirstChild("Visual_3d_09_BauVIP")
	if visualBau then
		visualBau:SetAttribute("Aberto", os.clock())
	end
	AetherFx:FireClient(jogador, "Evolucao", "BAÚ VIP +" .. Config.VIP.GEMAS .. " GEMAS")
	notificar(jogador, "Aviso", "Baú VIP: +" .. Config.VIP.GEMAS .. " Gemas")
	sincronizar(jogador)
end

local estacaoBau = estacoes:FindFirstChild("BauVIP")
local ppBau = estacaoBau and estacaoBau:FindFirstChildOfClass("ProximityPrompt")
if ppBau then
	ppBau.Triggered:Connect(function(j)
		reclamarBauVIP(j)
	end)
end

-- Grupos de colisão: cada jogador ganha um grupo; cada véu de portal ganha outro.
-- Liberar = marcar o par (jogador, véu) como NÃO colidível — só para aquele jogador.
local gruposProntos: { [string]: boolean } = {}
local function garantirGrupo(nome: string)
	if gruposProntos[nome] then
		return
	end
	-- RegisterCollisionGroup erra se o grupo já existir (ex.: hot reload).
	pcall(function()
		PhysicsService:RegisterCollisionGroup(nome)
	end)
	gruposProntos[nome] = true
end

local portaisLiberados: { [number]: { [number]: boolean } } = {}

local function grupoJogador(userId: number): string
	return "Jogador" .. userId
end

-- Barreira VIP: colisão por jogador, decidida pelo servidor.
local function definirColisaoVIP(jogador: Player, liberar: boolean)
	local nome = grupoJogador(jogador.UserId)
	garantirGrupo(nome)
	garantirGrupo("BarreiraVIPGrupo")
	PhysicsService:CollisionGroupSetCollidable(nome, "BarreiraVIPGrupo", not liberar)
end

-- Consulta o passe com pcall e teto de 4 s: API fora do ar não trava o spawn.
local function consultarVIP(jogador: Player): boolean
	local pass = MonetizationConfig.PorChave.ImperadorVIP
	if not pass or pass.GamePassId <= 0 then
		return false
	end
	local pronto, resultado = false, false
	task.spawn(function()
		local ok, owned = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(jogador.UserId, pass.GamePassId)
		end)
		resultado = ok and owned == true
		pronto = true
	end)
	local inicio = os.clock()
	while not pronto and os.clock() - inicio < 4 do
		task.wait(0.1)
	end
	return pronto and resultado
end

-- Atualiza atributo, colisão e HUD; nunca confia no cliente.
atualizarVIP = function(jogador: Player)
	-- Single-flight + cooldown: spam de VIPComprado não abre várias consultas web.
	if vipEmAndamento[jogador.UserId] then
		if not vipAgendado[jogador.UserId] then
			vipAgendado[jogador.UserId] = true
			task.delay(0.2, function()
				vipAgendado[jogador.UserId] = nil
				if dadosJogador[jogador.UserId] then
					atualizarVIP(jogador)
				end
			end)
		end
		return
	end
	local agoraVip = os.clock()
	local restante = 3 - (agoraVip - (vipUltimo[jogador.UserId] or -math.huge))
	if restante > 0 then
		if not vipAgendado[jogador.UserId] then
			vipAgendado[jogador.UserId] = true
			task.delay(restante, function()
				vipAgendado[jogador.UserId] = nil
				if dadosJogador[jogador.UserId] then
					atualizarVIP(jogador)
				end
			end)
		end
		return
	end
	vipEmAndamento[jogador.UserId] = true
	vipUltimo[jogador.UserId] = agoraVip
	local okVip, tem = pcall(consultarVIP, jogador)
	vipEmAndamento[jogador.UserId] = nil
	local presente = okVip and tem == true
	if not presente and Monetization.possui(jogador, "ImperadorVIP") then
		presente = true
	end
	jogador:SetAttribute("HasVIP", presente)
	definirColisaoVIP(jogador, presente)
	notificar(jogador, "VIPAtivo", presente)
end

local barreiraVIP = estacoes:FindFirstChild("BarreiraVIP")
if barreiraVIP and barreiraVIP:IsA("BasePart") then
	garantirGrupo("BarreiraVIPGrupo")
	barreiraVIP.CollisionGroup = "BarreiraVIPGrupo"
	barreiraVIP.Touched:Connect(function(outro)
		local humanoide = outro.Parent and outro.Parent:FindFirstChildOfClass("Humanoid")
		if not humanoide then
			return
		end
		local j = Players:GetPlayerFromCharacter(humanoide.Parent)
		if not j then
			return
		end
		if j:GetAttribute("HasVIP") == true or Monetization.possui(j, "ImperadorVIP") then
			definirColisaoVIP(j, true)
		else
			-- Sem passe: colisão permanece e o cliente abre a compra.
			definirColisaoVIP(j, false)
			notificar(j, "VIPComprar", true)
		end
	end)
end
for _, chave in ipairs({ "Pedra", "Cristalino", "Cosmico" }) do
	local ped = estacoes:FindFirstChild("Ovo_" .. chave)
	if ped then
		-- O prompt pode viver no Pedestal, no PontoOvo ou no visual 3D.
		for _, item in ipairs(ped:GetDescendants()) do
			if item:IsA("ProximityPrompt") then
				item.Triggered:Connect(function(j)
					notificar(j, "AbrirOvo", chave)
				end)
			end
		end
	end
end

-- Piso de resgate: quem cair no vazio volta ao spawn.
local mapaFixoAtual = workspace:FindFirstChild("MapaFixo")
local pisoResgate = (mapaFixoAtual and mapaFixoAtual:FindFirstChild("PisoResgate"))
	or root:FindFirstChild("PisoResgate")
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
-- Rede de segurança: o piso é invisível e não colide, então também vigia o Y.
task.spawn(function()
	while true do
		task.wait(1)
		for _, j in ipairs(Players:GetPlayers()) do
			local char = j.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and hrp.Position.Y < -40 then
				hrp.CFrame = CFrame.new(Config.Zonas[1].Centro + Vector3.new(0, 4, -28))
			end
		end
	end
end)

-- Aplica o grupo do jogador em todas as peças do personagem.
local function aplicarGrupo(jogador: Player)
	local char = jogador.Character
	if not char then
		return
	end
	local nome = grupoJogador(jogador.UserId)
	garantirGrupo(nome)
	for _, peca in ipairs(char:GetDescendants()) do
		if peca:IsA("BasePart") then
			peca.CollisionGroup = nome
		end
	end
end

-- Estado persistente das zonas para o HUD (sempre lido do save).
local function notificarZonas(jogador: Player)
	notificar(jogador, "Zonas", {
		[1] = true,
		[2] = DataManager.zonaLiberada(jogador, 2),
		[3] = DataManager.zonaLiberada(jogador, 3),
	})
end

-- Abre o véu só para este jogador e reaplica se ele morrer.
local function liberarPortal(jogador: Player, indice: number, zonaDestino: number)
	local grupos = portaisLiberados[jogador.UserId] or {}
	if grupos[indice] then
		return
	end
	grupos[indice] = true
	portaisLiberados[jogador.UserId] = grupos
	aplicarGrupo(jogador)
	local nomePortal = "BarreiraP" .. indice
	garantirGrupo(nomePortal)
	PhysicsService:CollisionGroupSetCollidable(grupoJogador(jogador.UserId), nomePortal, false)
	-- Zona é permanente: grava no save e registra a missão de liberação.
	DataManager.marcarZona(jogador, zonaDestino)
	QuestService.Registrar(jogador, "ZonaLiberada", tostring(zonaDestino), 1)
	notificarZonas(jogador)
	notificar(jogador, "Aviso", "Portal liberado: " .. Config.Zonas[zonaDestino].Nome .. "!")
end

-- Registra cada véu e valida requisitos no toque; liberação física, sem teleporte.
for i, info in ipairs(Config.Portais) do
	local barreiraPortal = estacoes:FindFirstChild("BarreiraPortal_" .. i)
	local veio: BasePart? = nil
	if barreiraPortal then
		local filho = barreiraPortal:FindFirstChild("VeioPortal" .. i)
		if filho and filho:IsA("BasePart") then
			veio = filho
		end
	end
	if veio then
		local nomeGrupo = "BarreiraP" .. i
		garantirGrupo(nomeGrupo)
		veio.CollisionGroup = nomeGrupo
		local zonaDestino = info.Zona
		local nivel = info.Nivel
		local ouro = info.Ouro
		local rebirthReq = info.Rebirth
		veio.Touched:Connect(function(outro)
			local humanoide = outro.Parent and outro.Parent:FindFirstChildOfClass("Humanoid")
			if not humanoide then
				return
			end
			local j = Players:GetPlayerFromCharacter(humanoide.Parent)
			local d = j and dadosJogador[j.UserId]
			if not j or not d then
				return
			end
			-- Já liberado: nada a fazer, a passagem é livre.
			if portaisLiberados[j.UserId] and portaisLiberados[j.UserId][i] then
				return
			end
			local falta: string? = nil
			if d.Nivel < nivel then
				falta = "Nível " .. nivel
			elseif ouro > 0 and d.Ouro < ouro then
				falta = ouro .. " ouro"
			elseif rebirthReq > 0 and d.Rebirths < rebirthReq then
				falta = rebirthReq .. " rebirth"
			end
			if falta then
				notificar(j, "Aviso", "Portal bloqueado: requer " .. falta)
				return
			end
			liberarPortal(j, i, zonaDestino)
		end)
	end
end

-- Reaplica o grupo e reativa portais já liberados em cada spawn.
local function aposPersonagem(jogador: Player)
	aplicarGrupo(jogador)
	-- Zonas salvas voltam livres em todo respawn, mesmo após gastar ouro.
	local grupos = portaisLiberados[jogador.UserId] or {}
	for indice, info in ipairs(Config.Portais) do
		if DataManager.zonaLiberada(jogador, info.Zona) then
			grupos[indice] = true
		end
	end
	portaisLiberados[jogador.UserId] = grupos
	for indice in pairs(grupos) do
		garantirGrupo("BarreiraP" .. indice)
		PhysicsService:CollisionGroupSetCollidable(grupoJogador(jogador.UserId), "BarreiraP" .. indice, false)
	end
	notificarZonas(jogador)
	-- VIP: revalida no respawn, sem bloquear o personagem.
	task.spawn(atualizarVIP, jogador)
end

-- Altura do chão sob uma posição: raycast curto para o pet não afundar nem voar.
local function alturaDoChao(pos: Vector3, filtro: RaycastParams?): number
	local params = filtro or RaycastParams.new()
	local origem = pos + Vector3.new(0, 10, 0)
	local resultado = workspace:Raycast(origem, Vector3.new(0, -80, 0), params)
	if resultado then
		return resultado.Position.Y
	end
	-- Sem chão detectado: usa referência segura para evitar queda no void.
	return pos.Y - 4
end

-- Animação contínua: pets em arco, núcleo de fusão e meteoro girando.
local nucleosFusao: { BasePart } = {}
for _, nome in ipairs({ "NucleoFusao", "NucleoFusaoZ2", "NucleoFusaoZ3" }) do
	local nucleo = estacoes:FindFirstChild(nome)
	if nucleo and nucleo:IsA("BasePart") then
		table.insert(nucleosFusao, nucleo)
	end
end
local anguloMundo = 0
RunService.Heartbeat:Connect(function(dt)
	anguloMundo += dt
	for _, nucleo in ipairs(nucleosFusao) do
		if nucleo.Parent then
			nucleo.Rotation = Vector3.new(0, anguloMundo * 60, 0)
		end
	end
	for userId, corpos in pairs(petCorpos) do
		local j = Players:GetPlayerByUserId(userId)
		local hrp = j and j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			local total = #corpos
			-- Um filtro em cache por jogador: recriado só quando o personagem muda.
			local char = j.Character
			local cacheFiltro = filtrosPet[userId]
			if not cacheFiltro or cacheFiltro.Char ~= char then
				local novo = RaycastParams.new()
				novo.FilterType = Enum.RaycastFilterType.Exclude
				local ignorar: { Instance } = { petsFolder }
				if char then
					table.insert(ignorar, char)
				end
				novo.FilterDescendantsInstances = ignorar
				local criado: { Filtro: RaycastParams, Char: Model? } = { Filtro = novo, Char = char }
				filtrosPet[userId] = criado
				cacheFiltro = criado
			end
			local filtro = (cacheFiltro :: { Filtro: RaycastParams, Char: Model? }).Filtro
			-- Amortecimento por dt: suave e sem trancos em FPS diferente.
			local alpha = 1 - math.exp(-math.clamp(dt, 0, 0.1) * 10)
			local i = 0
			for _, corpo in ipairs(corpos) do
				i += 1
				local x = (i - 1) * 2.6 - (total - 1) * 1.3
				local alvo = hrp.CFrame * CFrame.new(x, 0, -4)
				-- Base do pet no chão encontrado: metade da altura + flutuação suave.
				local chao = alturaDoChao(alvo.Position, filtro)
				local flutuacao = corpo.Size.Y * 0.5 + 0.8 + math.sin(anguloMundo * 2.2 + i) * 0.28
				local ySeguro = math.max(chao + flutuacao, hrp.Position.Y - 10)
				local destinoPos = Vector3.new(alvo.Position.X, ySeguro, alvo.Position.Z)
				-- Mantém a orientação do jogador, sem herdar o pitch do pulo.
				local yaw = math.atan2(-hrp.CFrame.LookVector.X, -hrp.CFrame.LookVector.Z)
				local destino = CFrame.new(destinoPos) * CFrame.Angles(0, yaw, 0)
				corpo.CFrame = corpo.CFrame:Lerp(destino, alpha)
			end
		end
	end
end)

-- Runa Magnetica removida: extração automática desbalanceava o loop.

-- Meteoro periódico.
task.spawn(function()
	while true do
		task.wait(Config.Meteoro.Intervalo)
		spawnMeteor()
	end
end)

-- Status ao vivo do evento de Éter (0,5 s) para o menu do Santuário.
task.spawn(function()
	while true do
		publicarEter()
		task.wait(0.5)
	end
end)

-- Cristal de Éter Instável: agenda própria; ciclo de 150 s após cada surgimento.
task.spawn(function()
	while true do
		local espera = proximoEter - os.clock()
		if espera > 0 then
			task.wait(espera)
		end
		if not (eterAtual and eterAtual.Parent) then
			local modelo = spawnEter()
			if modelo then
				anunciarEter("O Cristal de Éter Instável surgiu no Vale Cristalino!")
			end
		end
		proximoEter = os.clock() + Config.Eter.Intervalo
	end
end)

-- Prompt do Santuário de Éter: abre o menu explicativo do evento no cliente.
task.spawn(function()
	local sant = estacoes:FindFirstChild("SantuarioEter")
	if sant and sant:IsA("BasePart") then
		local pp: ProximityPrompt = sant:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
		pp.Parent = sant
		pp.ActionText = "Ver Evento"
		pp.ObjectText = "Santuário de Éter"
		pp.MaxActivationDistance = 16
		pp.RequiresLineOfSight = false
		pp.Enabled = true
		pp.Triggered:Connect(function(jogador)
			notificar(jogador, "AbrirSantuarioEter", true)
		end)
	end
end)

-- Baú de Códigos do Hub Central: o prompt do mapa abre o modal no cliente.
task.spawn(function()
	local bau = estacoes:WaitForChild("BauCodigos", 20)
	local corpo: BasePart? = if bau and bau:IsA("Model") then bau.PrimaryPart else nil
	local pp = if corpo then corpo:FindFirstChildOfClass("ProximityPrompt") else nil
	if pp then
		pp.Triggered:Connect(function(jogador)
			AetherNotify:FireClient(jogador, "AbrirCodigos")
			local visual = if bau then bau:FindFirstChild("Visual_3d_27_BauCodigos") else nil
			if visual then
				visual:SetAttribute("Aberto", os.clock())
			end
		end)
	end
end)

-- Comandos exclusivos de Game Passes, todos validados no servidor.
Monetization.registrar("VenderAgora", function(jogador)
	if not Monetization.possui(jogador, "MestreForja") then
		notificar(jogador, "Aviso", "Requer Mestre Forja (10 Robux)")
		return
	end
	vender(jogador)
end)

Monetization.registrar("Abrir3x", function(jogador, carga)
	if type(carga) ~= "string" then
		return
	end
	-- Sem logica duplicada: o passe e as vagas sao checados dentro de comprarOvo.
	comprarOvo(jogador, carga, 3)
end)

Monetization.registrar("BauVIP", function(jogador)
	reclamarBauVIP(jogador)
end)

-- Ações de admin registradas no serviço (mundo, buffs, cristais e pets).
AdminService.RegistrarAcao("meteoro", function(_jogador, carga)
	if meteorAtual then
		return false, "Já existe um meteoro ativo"
	end
	local brutoZona = tonumber(carga.Zona)
	local zona: number? = nil
	if brutoZona and brutoZona == brutoZona and brutoZona ~= math.huge and brutoZona ~= -math.huge then
		zona = math.clamp(math.floor(brutoZona), 1, 3)
	end
	spawnMeteor(zona)
	if zona then
		return true, "Meteoro disparado na Zona " .. zona
	end
	return true, "Meteoro disparado"
end)

AdminService.RegistrarAcao("frenesi", function(_jogador, carga)
	-- Sem `number?` vazando: valor bruto cai no padrão x2.
	local mult: number = tonumber(carga.Multiplicador) or 2
	if mult ~= 2 and mult ~= 5 then
		return false, "Multiplicador inválido: use 2 ou 5"
	end
	local brutoMin = tonumber(carga.Minutos)
	local minutos = 5
	if brutoMin and brutoMin == brutoMin and brutoMin ~= math.huge and brutoMin ~= -math.huge then
		minutos = math.clamp(math.floor(brutoMin), 1, 30)
	end
	frenesiAdmin = { Multiplicador = mult, Expira = os.clock() + minutos * 60 }
	AetherNotify:FireAllClients(
		"Anuncio",
		"FRENESI ETÉREO x" .. Economy.Formatar(mult) .. " por " .. minutos .. " min! Ouro das vendas turbinado."
	)
	return true, "Frenesi x" .. Economy.Formatar(mult) .. " ativo por " .. minutos .. " min"
end)

AdminService.RegistrarAcao("cristais", function(_jogador, carga)
	local acao = tostring(carga.Acao or "")
	if acao ~= "Quebrar" and acao ~= "Respawnar" then
		return false, "Ação inválida: use Quebrar ou Respawnar"
	end
	local brutoZona = tonumber(carga.Zona)
	local zona: number? = nil
	if brutoZona and brutoZona == brutoZona and brutoZona ~= math.huge and brutoZona ~= -math.huge then
		zona = math.floor(brutoZona)
	end
	local total = 0
	for _, c in ipairs(cristaisFolder:GetChildren()) do
		local parte = parteDoCristal(c)
		if parte then
			local zonaCristal = (parte:GetAttribute("Zona") :: number?) or 1
			if not zona or zonaCristal == math.floor(zona) then
				total += 1
				if acao == "Quebrar" then
					if parte:GetAttribute("MaxHP") == nil then
						prepararCristal(parte)
					end
					gravar(parte, "Vida", 0)
					esconderCristal(parte)
				else
					local maxVida = (parte:GetAttribute("MaxVida") :: number?) or Config.CristalVida
					gravar(parte, "Vida", maxVida)
					mostrarCristal(parte)
					atualizarVisualCristal(parte)
				end
			end
		end
	end
	if total == 0 then
		return false, "Nenhum cristal encontrado nessa zona"
	end
	if acao == "Quebrar" then
		return true, "Cristais quebrados: " .. total
	end
	return true, "Cristais respawnados: " .. total
end)

AdminService.RegistrarAcao("pet", function(jogador, carga)
	local nome = tostring(carga.Nome or "")
	local def = Economy.Pet(nome)
	if not def then
		return false, "Pet inexistente: confira Config.Pets"
	end
	local estagio = tostring(carga.Estagio or "Normal")
	if estagio ~= "Normal" and estagio ~= "Dourado" and estagio ~= "Etereo" then
		return false, "Estágio inválido: use Normal, Dourado ou Etereo"
	end
	local alvo = jogador
	if type(carga.Jogador) == "string" and carga.Jogador ~= "" then
		local procurado = string.lower(carga.Jogador)
		local achado: Player? = nil
		for _, j in ipairs(Players:GetPlayers()) do
			if string.lower(j.Name) == procurado then
				achado = j
				break
			end
		end
		if not achado then
			return false, "Jogador não encontrado"
		end
		alvo = achado
	end
	local d = dadosJogador[alvo.UserId]
	if not d then
		return false, "Dados do alvo ainda não carregados"
	end
	if contarPetsPerfil(d) >= capacidadePets(alvo, d) then
		return false, "Inventário de pets cheio"
	end
	DarPet(d, nome, estagio)
	sincronizar(alvo)
	return true, "Pet " .. nome .. " (" .. estagio .. ") entregue a " .. alvo.Name
end)

-- Presets de teste: cada um é uma ação curta, auditada e sincronizada.
AdminService.RegistrarAcao("preset", function(jogador, carga)
	local id = tostring(carga.Id or "")
	local d = dadosJogador[jogador.UserId]
	if not d then
		return false, "Dados ainda não carregados"
	end
	if id == "EncherMochila" then
		d.Fragmentos = capacidade(jogador, d)
		sincronizar(jogador)
		return true, "Mochila cheia: " .. Economy.Formatar(d.Fragmentos) .. " fragmentos"
	elseif id == "EsvaziarMochila" then
		d.Fragmentos = 0
		sincronizar(jogador)
		return true, "Mochila esvaziada"
	elseif id == "ResetarCooldowns" then
		-- Zera os relógios por jogador: VIP, giro grátis e combo de extração.
		d.LastVipChestClaim = 0
		d.LastFreeSpinTime = 0
		combos[jogador.UserId] = nil
		sincronizar(jogador)
		return true, "Cooldowns zerados (VIP, roleta e combo)"
	elseif id == "Curar" then
		local personagem = jogador.Character
		local humanoide = personagem and personagem:FindFirstChildOfClass("Humanoid")
		if not (humanoide and humanoide:IsA("Humanoid")) then
			return false, "Personagem indisponível"
		end
		humanoide.Health = humanoide.MaxHealth
		return true, "Vida restaurada"
	elseif id == "LiberarZonas" then
		local zona2 = DataManager.marcarZona(jogador, 2)
		local zona3 = DataManager.marcarZona(jogador, 3)
		if not (zona2 and zona3) then
			return false, "Dados ainda não carregados"
		end
		notificarZonas(jogador)
		return true, "Zonas 2 e 3 liberadas"
	elseif id == "Inspecionar" then
		return AdminService.Executar(jogador, "inspecionar", {})
	end
	return false, "Preset desconhecido: " .. id
end)

-- CharacterAdded pode disparar antes de o modelo entrar no Workspace: espera curto e seguro.
local function aguardarPersonagemNoMundo(jogador: Player, personagem: Model, timeout: number): boolean
	local limite = os.clock() + timeout
	while not personagem:IsDescendantOf(workspace) do
		if jogador.Parent == nil or os.clock() >= limite then
			return false
		end
		task.wait(0.03)
	end
	return jogador.Parent ~= nil and jogador.Character == personagem
end

-- Prepara um personagem recém-nascido: patente, efeitos, tool, velocidade e pets salvos.
local function prepararPersonagem(jogador: Player, personagem: Model)
	if jogador.Parent == nil then
		return
	end
	local d = dadosJogador[jogador.UserId]
	if not d then
		return
	end
	if not aguardarPersonagemNoMundo(jogador, personagem, 10) then
		return
	end
	if personagem:GetAttribute("AetherPreparado") ~= true then
		-- Marca antes de aguardar: chamadas concorrentes não duplicam efeitos nem conexões.
		personagem:SetAttribute("AetherPreparado", true)
		local hrpInst = personagem:WaitForChild("HumanoidRootPart", 10)
		if not hrpInst or not hrpInst:IsA("BasePart") then
			return
		end
		local humanoidInst = personagem:WaitForChild("Humanoid", 10)
		if not humanoidInst or not humanoidInst:IsA("Humanoid") then
			return
		end
		if
			Players:GetPlayerByUserId(jogador.UserId) ~= jogador
			or jogador.Character ~= personagem
			or not personagem:IsDescendantOf(workspace)
		then
			return
		end
		local hrp = hrpInst :: BasePart
		local patente = hrp:FindFirstChild("Patente")
		if not (patente and patente:IsA("BillboardGui")) then
			local bg = Instance.new("BillboardGui")
			-- Patente em studs, visível só de perto.
			bg.Name, bg.Size, bg.StudsOffsetWorldSpace, bg.AlwaysOnTop, bg.LightInfluence, bg.MaxDistance =
				"Patente", UDim2.fromScale(6.5, 1.2), Vector3.new(0, 2.8, 0), false, 0.2, 45
			local label = Instance.new("TextLabel")
			label.Name, label.Size, label.BackgroundTransparency, label.TextScaled, label.Font, label.TextColor3, label.TextStrokeTransparency, label.Parent =
				"Texto", UDim2.new(1, 0, 1, 0), 1, true, Enum.Font.GothamBold, Color3.fromRGB(255, 220, 120), 0.4, bg
			bg.Parent = hrp
		end
		atualizarPatente(jogador, personagem)
		if Monetization.possui(jogador, "PassoVeloz") and not hrp:FindFirstChild("RastroPassoVeloz") then
			local rastro = Instance.new("ParticleEmitter")
			rastro.Name = "RastroPassoVeloz"
			rastro.Color = ColorSequence.new(Color3.fromRGB(120, 220, 255))
			rastro.Rate, rastro.Lifetime, rastro.Size, rastro.Parent =
				20, NumberRange.new(0.3, 0.7), NumberSequence.new(0.3), hrp
		end
		if jogador:GetAttribute("HasVIP") == true or Monetization.possui(jogador, "ImperadorVIP") then
			local patenteAtual = hrp:FindFirstChild("Patente")
			local label = patenteAtual and patenteAtual:FindFirstChild("Texto")
			if label and label:IsA("TextLabel") then
				if string.sub(label.Text, 1, 5) ~= "[VIP]" then
					label.Text = "[VIP] " .. label.Text
				end
				label.TextColor3 = Color3.fromRGB(255, 215, 80)
			end
			if not hrp:FindFirstChild("AuraVIP") then
				local aura = Instance.new("ParticleEmitter")
				aura.Name = "AuraVIP"
				aura.Color = ColorSequence.new(Color3.fromRGB(190, 120, 255))
				aura.Rate, aura.Lifetime, aura.Speed, aura.Size, aura.Parent =
					40, NumberRange.new(1, 2), NumberRange.new(2, 5), NumberSequence.new(0.6), hrp
			end
		end
		if not ferramentaValida(jogador, d.GearTier) then
			task.spawn(function()
				if jogador.Parent and jogador:WaitForChild("Backpack", 10) and dadosJogador[jogador.UserId] then
					darFerramenta(jogador, d.GearTier)
				end
			end)
		end
	end
	aplicarVelocidade(jogador)
	sincronizarPetsEquipados(jogador)
	sincronizar(jogador)
end

-- Handler único do join: usado pelo evento e pela varredura inicial.
local entrando: { [number]: Player? } = {}
local function aoEntrar(jogador: Player)
	-- Idempotência: carga em andamento ou perfil pronto bloqueiam duplicatas.
	local userId = jogador.UserId
	if dadosJogador[userId] ~= nil or entrando[userId] ~= nil then
		return
	end
	entrando[userId] = jogador

	local d = DataManager.carregar(userId)
	if entrando[userId] == jogador then
		entrando[userId] = nil
	end
	if not jogador:IsDescendantOf(game) or dadosJogador[userId] ~= nil then
		return
	end
	dadosJogador[userId] = d
	-- F8: estado de rate limit por jogador e onboarding step 1 (entrou no jogo).
	rateLimites[jogador.UserId] = RateLimit.CriarEstado()
	Analytics.AtualizarCota(#Players:GetPlayers())
	Analytics.Onboarding(jogador, 1)
	Analytics.Evento(jogador, "SessaoIniciada")
	petCorpos[jogador.UserId] = {}
	-- Perfil chegou depois do personagem: aplica velocidade e pets salvos sem esperar reset.
	if jogador.Character then
		task.defer(function()
			if jogador.Parent == nil or not dadosJogador[jogador.UserId] or not jogador.Character then
				return
			end
			aplicarVelocidade(jogador)
			sincronizarPetsEquipados(jogador)
			sincronizar(jogador)
		end)
	end
	-- Presentes são por sessão: zera o marcador ao entrar para o ciclo diário valer de novo.
	d.GiftsColetados = {}
	sessaoInicio[jogador.UserId] = os.time()
	-- Retenção (F7): inicia o FTUE de 60 s e paga o streak diário só uma vez por dia.
	if not d.FTUEConcluido then
		if Retencao.PrecisaOnboarding(d) then
			if d.FTUEInicio <= 0 then
				d.FTUEInicio = os.time()
			end
		else
			-- Veterano com progresso não passa pelo tutorial.
			d.FTUEConcluido = true
		end
	end
	-- Fim do FTUE de 60 s mesmo sem novas ações: fecha o passo 8 do onboarding.
	if not d.FTUEConcluido and d.FTUEInicio > 0 then
		task.delay(Retencao.DuracaoFTUE + 1, function()
			local atual = dadosJogador[jogador.UserId]
			if atual and not atual.FTUEConcluido and Retencao.ConcluirFTUE(atual, os.time()) then
				atual.FTUEConcluido = true
				Analytics.Onboarding(jogador, 8)
				Analytics.Evento(jogador, "TutorialConcluido", 1)
				sincronizar(jogador)
			end
		end)
	end
	local agoraEntrada = os.time()
	local diaHoje = Retencao.DiaAtual(agoraEntrada)
	local novoStreak, streakMudou, premioStreak = Retencao.ProximoEstado(d.StreakDias, d.UltimoStreakDia, diaHoje)
	if streakMudou and premioStreak then
		d.StreakDias = novoStreak
		d.UltimoStreakDia = diaHoje
		if type(premioStreak.Ouro) == "number" and premioStreak.Ouro > 0 then
			d.Ouro += premioStreak.Ouro
			d.OuroGanho += premioStreak.Ouro
		end
		if type(premioStreak.Gemas) == "number" and premioStreak.Gemas > 0 then
			d.Gemas += premioStreak.Gemas
		end
		local textoPremio = Retencao.DescricaoPremio(premioStreak)
		task.delay(2, function()
			if jogador.Parent then
				notificar(jogador, "Aviso", "Streak dia " .. novoStreak .. "/7: " .. textoPremio)
				DataManager.salvar(jogador)
			end
		end)
	end
	Monetization.carregar(jogador)
	-- Zonas salvas e VIP: entrega o estado e revalida no servidor.
	notificarZonas(jogador)
	task.spawn(atualizarVIP, jogador)
	-- Admin: entrega o estado só para quem tem permissão.
	if AdminService.PodeAdmin(jogador) then
		notificar(jogador, "AdminEstado", AdminService.Estado(jogador))
	end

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

	-- Um único ouvinte de spawn: portal/VIP, patente, velocidade, efeitos, tool e pets.
	jogador.CharacterAdded:Connect(function(personagem)
		if jogador.Parent == nil then
			return
		end
		task.spawn(function()
			-- Só prepara depois que o personagem entra no Workspace (CharacterAdded antecipa).
			if not aguardarPersonagemNoMundo(jogador, personagem, 10) then
				return
			end
			aposPersonagem(jogador)
			prepararPersonagem(jogador, personagem)
		end)
	end)
	if jogador.Character then
		aposPersonagem(jogador)
		local personagemAtual = jogador.Character
		task.spawn(function()
			if jogador.Parent and jogador.Character == personagemAtual then
				prepararPersonagem(jogador, personagemAtual)
			end
		end)
	end
	sincronizar(jogador)
end

-- Cache de Game Passes mudou (join, compra ou simulação): reaplica velocidade, slots e pets.
Monetization.aoMudar(function(jogador)
	if jogador.Parent == nil or dadosJogador[jogador.UserId] == nil then
		return
	end
	aplicarVelocidade(jogador)
	sincronizarPetsEquipados(jogador)
	sincronizar(jogador)
end)

Players.PlayerAdded:Connect(aoEntrar)
-- Jogadores já presentes (Play solo/Rojo) nunca disparam PlayerAdded.
for _, j in ipairs(Players:GetPlayers()) do
	task.spawn(aoEntrar, j)
end

Players.PlayerRemoving:Connect(function(jogador)
	local d = dadosJogador[jogador.UserId]
	if d then
		DataManager.descarregar(jogador)
	end
	limparPets(jogador)
	if entrando[jogador.UserId] == jogador then
		entrando[jogador.UserId] = nil
	end
	dadosJogador[jogador.UserId] = nil
	petCorpos[jogador.UserId] = nil
	combos[jogador.UserId] = nil
	contribuidores[jogador.UserId] = nil
	portaisLiberados[jogador.UserId] = nil
	cooldowns[jogador.UserId] = nil
	sessaoInicio[jogador.UserId] = nil
	buffMeteoro[jogador.UserId] = nil
	buffEter[jogador.UserId] = nil
	frenesiAtivo[jogador.UserId] = nil
	frenesiCooldown[jogador.UserId] = nil
	ultimaAbertura[jogador.UserId] = nil
	janelaEventos[jogador.UserId] = nil
	cooldownMeteoro[jogador.UserId] = nil
	cooldownSantuario[jogador.UserId] = nil
	vipEmAndamento[jogador.UserId] = nil
	vipAgendado[jogador.UserId] = nil
	vipUltimo[jogador.UserId] = nil
	filtrosPet[jogador.UserId] = nil
	rateLimites[jogador.UserId] = nil
	Analytics.LimparJogador(jogador.UserId)
	Analytics.AtualizarCota(#Players:GetPlayers())
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, entrada in ipairs(DataManager.perfisPendentes()) do
			-- Inclui perfis retidos após falha ao sair: o autosave tenta de novo a cada ciclo.
			DataManager.salvarAutosave(entrada.UserId)
		end
		-- F8: limpa buckets de rate limit inativos para manter a memoria enxuta.
		local agoraLoop = os.clock()
		for _, estadoRede in pairs(rateLimites) do
			RateLimit.Limpar(estadoRede, agoraLoop, 30)
		end
	end
end)
game:BindToClose(function()
	local pendentes = 0
	local fila = DataManager.perfisPendentes()
	for _ in ipairs(fila) do
		pendentes += 1
	end
	if pendentes == 0 then
		return
	end
	-- Salva em paralelo e espera até 25 s dentro da janela de 30 s do Roblox.
	for _, entrada in ipairs(fila) do
		task.spawn(function()
			DataManager.salvar(entrada.UserId, entrada.Dados)
			pendentes -= 1
		end)
	end
	local inicio = os.clock()
	while pendentes > 0 and os.clock() - inicio < 25 do
		task.wait(0.1)
	end
end)

-- API de teste: só existe no Studio e nunca é criada em produção.
if RunService:IsStudio() then
	local Setores: { [string]: (DataManager.Dados, any) -> () } = {
		Ouro = function(d, v)
			d.Ouro = math.floor(Economy.SanitizeNumber(tonumber(v) or d.Ouro, 9e15))
		end,
		Nivel = function(d, v)
			d.Nivel = math.clamp(math.floor(Economy.SanitizeNumber(tonumber(v) or d.Nivel, 1000)), 1, 1000)
		end,
		XP = function(d, v)
			d.XP = math.floor(Economy.SanitizeNumber(tonumber(v) or d.XP, 9e15))
		end,
		Gemas = function(d, v)
			d.Gemas = math.floor(Economy.SanitizeNumber(tonumber(v) or d.Gemas, 9e15))
		end,
		Fragmentos = function(d, v)
			d.Fragmentos = math.floor(Economy.SanitizeNumber(tonumber(v) or d.Fragmentos, 9e15))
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
			-- Formato legado {["Nome|Estagio"]=qtd}: expande cada unidade até o teto.
			if type(v) ~= "table" then
				return
			end
			local t = v :: { [any]: any }
			local total = 0
			for _ in pairs(d.Pets) do
				total += 1
			end
			for chave, valor in pairs(t) do
				if total >= Config.MAX_PET_INVENTORY_COM_PASS then
					break
				end
				if
					type(chave) == "string"
					and type(valor) == "number"
					and valor == valor
					and valor ~= math.huge
					and valor > 0
				then
					local nome, estagio = Economy.SepararChave(chave)
					if Economy.Pet(nome) and Economy.EstagioValido(estagio) then
						local qtd = math.min(math.floor(valor), Config.MAX_PET_INVENTORY_COM_PASS - total)
						for _ = 1, qtd do
							DarPet(d, nome, estagio)
							total += 1
						end
					end
				end
			end
		end,
		Pets = function(d, v)
			-- Formato novo {[id]={Nome,Estagio}}: valida pet/estágio e respeita o teto.
			if type(v) ~= "table" then
				return
			end
			local t = v :: { [any]: any }
			local total = 0
			for _ in pairs(d.Pets) do
				total += 1
			end
			for id, pet in pairs(t) do
				if type(id) == "string" and type(pet) == "table" and total < Config.MAX_PET_INVENTORY_COM_PASS then
					local info = pet :: { [any]: any }
					if type(info.Nome) == "string" and Economy.Pet(info.Nome) then
						local estagio = if type(info.Estagio) == "string" and Economy.EstagioValido(info.Estagio)
							then info.Estagio
							else "Normal"
						if not d.Pets[id] then
							total += 1
						end
						d.Pets[id] = { Nome = info.Nome, Estagio = estagio }
					end
				end
			end
		end,
		PetsEquipados = function(d, v)
			-- QA: lista de ids equipados; a reconciliacao no fim do seed remove orfaos/repetidos.
			if type(v) ~= "table" then
				return
			end
			local ids: { string } = {}
			for _, id in ipairs(v :: { any }) do
				if type(id) == "string" then
					table.insert(ids, id)
				end
			end
			d.PetsEquipados = ids
		end,
		Runas = function(d, v)
			if type(v) ~= "table" then
				return
			end
			local t = v :: { [any]: any }
			d.Runas.Velocidade = t.Velocidade == true
			d.Runas.Sorte = t.Sorte == true
		end,
	}

	local teste = Instance.new("RemoteFunction")
	teste.Name = "AetherTeste"
	teste.Parent = ReplicatedStorage
	teste.OnServerInvoke = function(jogador: Player, acao: string, carga: any)
		-- Trava extra (F8): alem do bloco Studio, o gancho nunca responde fora do Studio.
		if not RunService:IsStudio() or type(acao) ~= "string" then
			return nil
		end
		local d = dadosJogador[jogador.UserId]
		if not d then
			return nil
		end
		if acao == "seed" and type(carga) == "table" then
			-- Limpeza opcional de pets e boosts antes do seed.
			if carga.LimparPets == true then
				d.Pets = {}
				d.PetsEquipados = {}
			end
			if carga.LimparBoosts == true then
				d.BoostInventory = {}
				d.ActiveBoosts = {}
			end
			-- Seed de Game Passes usa a mesma regra do servidor de monetização.
			if type(carga.Passes) == "table" then
				for chave, ligado in pairs(carga.Passes) do
					if type(chave) == "string" and type(ligado) == "boolean" then
						Monetization.ativar(jogador, chave, ligado)
					end
				end
			end
			for chave, valor in pairs(carga) do
				local setor = Setores[chave]
				if setor then
					setor(d, valor)
				end
			end
			-- Ids órfãos e repetidos nunca sobrevivem ao seed.
			d.PetsEquipados = Economy.ReconciliarPetsEquipados(d.Pets, d.PetsEquipados)
			-- Seed de tier exige reconstruir a Tool; adia até o Backpack existir.
			if type(carga.GearTier) == "number" then
				task.defer(function()
					if jogador:FindFirstChildOfClass("Backpack") then
						darFerramenta(jogador, d.GearTier)
					end
				end)
			end
			if jogador.Character then
				atualizarPatente(jogador, jogador.Character)
			end
			-- Seed e hook de QA: reaplica o perfil inteiro (velocidade + pets) sem reset.
			aplicarVelocidade(jogador)
			sincronizarPetsEquipados(jogador)
			sincronizar(jogador)
			return true
		elseif acao == "meteoro" then
			-- Gancho de teste: cria o meteoro se preciso e espera a rocha existir.
			if not meteorAtual then
				local bruta: any = (d :: any).Zona
				spawnMeteor(if type(bruta) == "number" then bruta else nil)
				task.wait((Config.Meteoro.Alerta or 3) + 0.35)
			end
			if not meteorAtual then
				return nil
			end
			danificarMeteoro(jogador, 1)
			local m = meteorAtual
			return if m then m:GetAttribute("HP") else 0
		elseif acao == "pet" and type(carga) == "table" then
			-- Espelho do comando do cliente: o QA valida a regra real, não uma cópia.
			acaoPet(jogador, carga)
			-- Devolve contagem e ids para provar que são slots distintos.
			return { Equipados = #d.PetsEquipados, Ids = d.PetsEquipados }
		elseif acao == "irPara" and type(carga) == "table" then
			local c = carga :: { X: any, Y: any, Z: any }
			local hrp = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local cx, cy, cz = tonumber(c.X), tonumber(c.Y), tonumber(c.Z)
			local function finito(n: number?): boolean
				return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
			end
			if not hrp or not finito(cx) or not finito(cz) then
				return false
			end
			local xFinal = math.clamp(cx :: number, -700, 700)
			local yFinal = if finito(cy) then math.clamp(cy :: number, -500, 500) else 5
			local zFinal = math.clamp(cz :: number, -700, 700)
			hrp.CFrame = CFrame.new(xFinal, yFinal, zFinal)
			return true
		elseif acao == "extrair" then
			-- Extrai o cristal mais próximo (respeita alcance, cooldown e zona).
			local hrp = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not hrp then
				return nil
			end
			local alvo: BasePart? = nil
			local menor = 30
			for _, c in ipairs(cristaisFolder:GetChildren()) do
				local parte = parteDoCristal(c)
				if parte then
					local dist = (hrp.Position - parte.Position).Magnitude
					if dist < menor then
						alvo, menor = parte, dist
					end
				end
			end
			if not alvo then
				return nil
			end
			extrair(jogador, alvo, false)
			return {
				Vida = alvo:GetAttribute("Vida"),
				Nome = alvo.Name,
				Zona = alvo:GetAttribute("Zona"),
				Raridade = alvo:GetAttribute("Raridade"),
				MaxHP = alvo:GetAttribute("MaxHP"),
				Escala = alvo:GetAttribute("Escala"),
				HP = alvo:GetAttribute("Vida"),
				RequiredTier = alvo:GetAttribute("RequiredTier"),
			}
		elseif acao == "eter" then
			-- Gancho de QA: força o evento e devolve o estado do cristal.
			local modelo = spawnEter()
			if not modelo then
				return nil
			end
			local parte = modelo.PrimaryPart :: BasePart
			return {
				Nome = modelo.Name,
				HP = parte:GetAttribute("Vida"),
				MaxHP = parte:GetAttribute("MaxHP"),
				Tempo = parte:GetAttribute("Tempo"),
				Zona = parte:GetAttribute("Zona"),
				RequiredTier = parte:GetAttribute("RequiredTier"),
				Posicao = { X = parte.Position.X, Y = parte.Position.Y, Z = parte.Position.Z },
				BuffAtivo = (buffEter[jogador.UserId] or 0) > os.clock(),
			}
		elseif acao == "eterQuebrar" then
			-- Gancho de QA: simula o último golpe (fragmentos + XP + prêmio do evento).
			local modelo = spawnEter()
			if not modelo then
				return nil
			end
			local parte = modelo.PrimaryPart :: BasePart
			local perfil = dadosJogador[jogador.UserId]
			if not perfil then
				return nil
			end
			local qtd = Config.Eter.Recompensa
			perfil.Fragmentos += qtd
			adicionarXP(jogador, qtd * Config.XpPorFragmento)
			parte:SetAttribute("Vida", 0)
			quebrarEter(parte, jogador, qtd)
			return {
				Ouro = perfil.Ouro,
				Fragmentos = perfil.Fragmentos,
				BuffSegundos = math.max(0, (buffEter[jogador.UserId] or 0) - os.clock()),
				CristalNoMapa = eterAtual ~= nil,
			}
		elseif acao == "cristalBase" then
			-- Gancho de QA: prova que a base ficou no chão após escalar.
			local hrp = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not hrp then
				return nil
			end
			local alvo: BasePart? = nil
			local menor = 30
			for _, c in ipairs(cristaisFolder:GetChildren()) do
				local parte = parteDoCristal(c)
				if parte then
					local dist = (hrp.Position - parte.Position).Magnitude
					if dist < menor then
						alvo, menor = parte, dist
					end
				end
			end
			if not alvo then
				return nil
			end
			local modelo = modeloDoCristal(alvo)
			if not modelo then
				return nil
			end
			local ext = modelo:GetExtentsSize()
			return {
				Nome = alvo.Name,
				GroundY = modelo:GetAttribute("GroundY"),
				ExtY = ext.Y,
				PivoY = modelo:GetPivot().Position.Y,
				HP = alvo:GetAttribute("Vida"),
				Escala = alvo:GetAttribute("Escala"),
			}
		elseif acao == "ovo" and type(carga) == "table" then
			-- Gancho de QA: mesma funcao do cliente, sem copia de regra.
			local c = carga :: { Ovo: string?, Count: number? }
			if type(c.Ovo) ~= "string" then
				return nil
			end
			comprarOvo(jogador, c.Ovo, c.Count)
			return { Pets = contarInventario(d), Ouro = d.Ouro }
		elseif acao == "cristais" then
			-- Amostra de 5 cristais por zona para o QA conferir atributos.
			local lista: { { [string]: any } } = {}
			local porZona: { [number]: number } = {}
			for _, c in ipairs(cristaisFolder:GetChildren()) do
				local parte = parteDoCristal(c)
				if parte then
					local zona = (parte:GetAttribute("Zona") :: number?) or 1
					local vistos = porZona[zona] or 0
					if vistos < 5 then
						porZona[zona] = vistos + 1
						table.insert(lista, {
							Nome = parte.Name,
							Zona = zona,
							Raridade = parte:GetAttribute("Raridade"),
							MaxHP = parte:GetAttribute("MaxHP"),
							Vida = parte:GetAttribute("Vida"),
							RequiredTier = parte:GetAttribute("RequiredTier"),
						})
					end
				end
			end
			return lista
		elseif acao == "gear" then
			-- Estado do extrator para o QA.
			local gearAtual = Config.Gear[d.GearTier]
			return {
				GearTier = d.GearTier,
				Nome = gearAtual.Nome,
				Dano = gearAtual.Dano,
				Nivel = d.Nivel,
				Ouro = d.Ouro,
			}
		elseif acao == "evoluir" then
			evoluirGear(jogador)
			return d.GearTier
		elseif acao == "rebirth" then
			-- Executa a mesma função do cliente e devolve o novo total.
			rebirth(jogador)
			return d.Rebirths
		elseif acao == "vip" then
			reclamarBauVIP(jogador)
			return { Gemas = d.Gemas, LastVipChestClaim = d.LastVipChestClaim }
		elseif acao == "fundir" and type(carga) == "string" then
			fundirPet(jogador, carga)
			return contarInventario(d)[carga] or 0
		elseif acao == "comprarBoost" and type(carga) == "string" then
			-- Compra real de poção: QA confere gemas e inventário.
			local ok, msg = BoostService.Comprar(d, carga)
			return { Ok = ok, Msg = msg, Gemas = d.Gemas }
		elseif acao == "ativarBoost" and type(carga) == "string" then
			-- Ativação real: mesmas regras do RemoteEvent, sem cópia de lógica.
			local ok, msg = BoostService.Ativar(d, carga)
			if ok then
				aplicarVelocidade(jogador)
				sincronizar(jogador)
			end
			return { Ok = ok, Msg = msg, ActiveBoosts = d.ActiveBoosts }
		elseif acao == "boosts" then
			-- Limpa expirados antes de fotografar inventário e bônus.
			BoostService.Normalizar(d)
			return {
				Inventario = d.BoostInventory,
				Ativos = d.ActiveBoosts,
				Bonus = {
					Dano = BoostService.BonusDano(d),
					Ouro = BoostService.BonusOuro(d),
					Velocidade = BoostService.BonusVelocidade(d),
				},
			}
		elseif acao == "passe" and type(carga) == "table" then
			-- Liga/desliga um Game Pass simulado (só funciona no Studio).
			local c = carga :: { Chave: string?, Ligado: boolean? }
			if type(c.Chave) ~= "string" then
				return false
			end
			Monetization.ativar(jogador, c.Chave, c.Ligado == true)
			return Monetization.possui(jogador, c.Chave)
		elseif acao == "estado" then
			local humanoide = jogador.Character and jogador.Character:FindFirstChildOfClass("Humanoid")
			-- Multiplicadores e contagem de pets medidos na hora.
			local equipadas = chavesEquipadas(d)
			local multOuro, multXp = Economy.Multiplicadores(d.Nivel, equipadas, d.Rebirths)
			local totalPets = 0
			for _ in pairs(d.Pets) do
				totalPets += 1
			end
			return {
				Ouro = d.Ouro,
				Nivel = d.Nivel,
				XP = d.XP,
				Gemas = d.Gemas,
				Fragmentos = d.Fragmentos,
				Rebirths = d.Rebirths,
				GearTier = d.GearTier,
				Upgrades = d.Upgrades,
				InventarioPets = contarInventario(d),
				PetsEquipados = equipadas,
				Pets = d.Pets,
				-- Dados extras para auditoria do QA.
				Schema = d.Schema,
				PetsTotal = totalPets,
				PetsEquipadosIds = d.PetsEquipados,
				BoostInventory = d.BoostInventory,
				ActiveBoosts = d.ActiveBoosts,
				MultOuro = multOuro,
				MultXp = multXp,
				Bonus = {
					Dano = BoostService.BonusDano(d),
					Ouro = BoostService.BonusOuro(d),
					Velocidade = BoostService.BonusVelocidade(d),
				},
				-- Cronômetro de sessão, mesma conta usada pela UI.
				TempoSessao = os.time() - (sessaoInicio[jogador.UserId] or os.time()),
				-- Timestamp do próximo baú VIP e runas para o QA medir.
				VipProntoEm = (d.LastVipChestClaim or 0) + Config.VIP.INTERVALO,
				Runas = d.Runas,
				WalkSpeed = if humanoide then humanoide.WalkSpeed else 0,
			}
		elseif acao == "zonas" then
			-- Mapa persistente de zonas liberadas.
			return d.UnlockedZones
		elseif acao == "missoes" then
			-- Estado completo do QuestService (capítulos + diárias).
			return QuestService.Estado(jogador)
		elseif acao == "resgatarMissao" and type(carga) == "string" then
			resgatarMissao(jogador, carga)
			return QuestService.Estado(jogador)
		elseif acao == "liberarZona" and type(carga) == "number" then
			-- QA: libera a zona no save e abre o véu do portal correspondente.
			local zona = math.floor(carga)
			if zona ~= 2 and zona ~= 3 then
				return nil
			end
			DataManager.marcarZona(jogador, zona)
			for indice, info in ipairs(Config.Portais) do
				if info.Zona == zona then
					local grupos = portaisLiberados[jogador.UserId] or {}
					grupos[indice] = true
					portaisLiberados[jogador.UserId] = grupos
					aplicarGrupo(jogador)
					garantirGrupo("BarreiraP" .. indice)
					PhysicsService:CollisionGroupSetCollidable(
						grupoJogador(jogador.UserId),
						"BarreiraP" .. indice,
						false
					)
				end
			end
			notificarZonas(jogador)
			return {
				[1] = true,
				[2] = DataManager.zonaLiberada(jogador, 2),
				[3] = DataManager.zonaLiberada(jogador, 3),
			}
		elseif acao == "questSeed" and type(carga) == "table" then
			-- QA: registra progresso pela mesma regra usada no jogo.
			local c = carga :: { Tipo: string?, Alvo: string?, Quantidade: number? }
			if type(c.Tipo) == "string" then
				QuestService.Registrar(jogador, c.Tipo, c.Alvo, c.Quantidade)
			end
			return QuestService.Estado(jogador)
		elseif acao == "questReset" then
			-- QA: zera o capítulo atual para repetir o teste do zero.
			d.Missoes.Progresso = {}
			d.Missoes.Resgatadas = {}
			DataManager.salvar(jogador.UserId, d)
			sincronizar(jogador)
			return QuestService.Estado(jogador)
		elseif acao == "adminCheck" and type(carga) == "table" then
			-- QA: permissões de um UserId; a lista só sai para admin.
			local alvoId = tonumber(carga.UserId) or jogador.UserId
			local chamadorAdmin = AdminService.PodeAdmin(jogador)
			return {
				Admin = AdminService.PodeAdmin(alvoId),
				OP = AdminService.EhOP(alvoId),
				Lista = if chamadorAdmin then AdminService.Lista() else {},
			}
		elseif acao == "vipEstado" then
			-- Atributo + colisão real da barreira para o QA.
			local ok, colide = pcall(function()
				return PhysicsService:CollisionGroupsAreCollidable(grupoJogador(jogador.UserId), "BarreiraVIPGrupo")
			end)
			return {
				HasVIP = jogador:GetAttribute("HasVIP") == true,
				ColisaoBarreira = ok and colide == true,
				Passe = Monetization.possui(jogador, "ImperadorVIP"),
			}
		end
		return nil
	end
end

-- ProcessReceipt idempotente: fica inerte enquanto os pacotes estão EM BREVE (id=0/ativo=false).
local function processarRecibo(receiptInfo: { [string]: any }): Enum.ProductPurchaseDecision
	if type(receiptInfo) ~= "table" then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local userId = tonumber(receiptInfo.PlayerId) or 0
	local jogadorRecibo = Players:GetPlayerByUserId(userId)
	if not jogadorRecibo then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local perfil = DataManager.obter(jogadorRecibo)
	if not perfil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local resultado = ProcessReceiptService.processar({
		produtoId = tonumber(receiptInfo.ProductId) or 0,
		purchaseId = receiptInfo.PurchaseId,
		perfil = perfil,
		persistir = function(ouro: number, purchaseId: string, historico: { string }): string
			return DataManager.persistirCompra(jogadorRecibo, ouro, purchaseId, historico)
		end,
	})
	if resultado.Decisao == "PurchaseGranted" then
		if resultado.Ouro > 0 then
			Analytics.Economia(jogadorRecibo, "Source", "Ouro", resultado.Ouro, perfil.Ouro, "IAP", "PacoteMoeda")
			sincronizar(jogadorRecibo)
			notificar(jogadorRecibo, "Aviso", "Compra recebida: +" .. Economy.Formatar(resultado.Ouro) .. " Ouro")
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local okRecibo, erroRecibo = pcall(function()
	MarketplaceService.ProcessReceipt = processarRecibo
end)
if not okRecibo then
	warn("[ProcessReceipt] não foi possível registrar o callback: " .. tostring(erroRecibo))
end

return true
