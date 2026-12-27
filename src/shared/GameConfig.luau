--!strict
-- Configuração central do Aether Forge Simulator: todos os números vivem aqui.
local Config = {
	NomeJogo = "Aether Forge Simulator",
	Versao = "2.5.5",
	-- Rotulo exibido no modal de Configuracoes (branch pre-publish, sem inventar versao publicada).
	VersaoExibicao = "Aether Forge · v265 (pré-publish)",

	-- Tetos globais: barreira anti-inf/NaN para toda economia.
	LimiteGlobal = 1000000,

	-- Legado da mochila de fragmentos: mantido para compatibilidade.
	CapacidadeInicial = 100,
	CapacidadePorUpgrade = 100,
	XpBase = 100,
	ExpoenteXp = 1.5,
	BonusOuroPorNivel = 0.05,
	XpPorFragmento = 2,
	XpBonusForja = 0.5,

	-- Slots de pet equipados: base, teto normal e teto com passe.
	SlotsPetBase = 3,
	MAX_EQUIPPED_SLOTS = 6,
	MAX_EQUIPPED_SLOTS_COM_PASS = 8,

	-- Inventário de pets: base, pacote por upgrade e tetos.
	INVENTARIO_BASE = 25,
	INVENTARIO_PACOTE = 5,
	MAX_PET_INVENTORY = 100,
	MAX_PET_INVENTORY_COM_PASS = 200,

	-- Velocidade do personagem: base, ganho por nível e teto absoluto.
	Velocidade = { Base = 16, PorNivel = 2, Absoluto = 44 },
	-- Aliases planos consumidos por PlayerStats (mesmos números acima).
	WalkSpeedBase = 16,
	WalkSpeedPorNivel = 2,

	Patentes = {
		{ Nivel = 1, Nome = "Aprendiz" },
		{ Nivel = 3, Nome = "Minerador" },
		{ Nivel = 6, Nome = "Forjador" },
		{ Nivel = 10, Nome = "Mestre Etéreo" },
	},

	Zonas = {
		{
			Nome = "Clareira Inicial",
			Nivel = 1,
			Ouro = 0,
			Rebirth = 0,
			Centro = Vector3.new(0, 0, 0),
			Cor = Color3.fromRGB(90, 180, 120),
			Multiplicador = 1,
			Cristais = 18,
		},
		{
			Nome = "Vale Esmeralda",
			Nivel = 5,
			Ouro = 2500,
			Rebirth = 0,
			Centro = Vector3.new(0, 0, 300),
			Cor = Color3.fromRGB(60, 220, 160),
			Multiplicador = 4,
			Cristais = 16,
		},
		{
			Nome = "Núcleo Abissal",
			Nivel = 15,
			Ouro = 50000,
			Rebirth = 1,
			Centro = Vector3.new(0, 0, 600),
			Cor = Color3.fromRGB(150, 70, 220),
			Multiplicador = 15,
			Cristais = 18,
		},
	},

	-- Lado da plataforma de cada ilha (190 studs = +60% de área sobre 150).
	RaioIlha = 190,

	Portais = {
		{ Nome = "Portal do Vale", Nivel = 5, Ouro = 2500, Rebirth = 0, Posicao = Vector3.new(0, 7, 150), Zona = 2 },
		{ Nome = "Portal Abissal", Nivel = 15, Ouro = 50000, Rebirth = 1, Posicao = Vector3.new(0, 7, 450), Zona = 3 },
	},

	-- Cristais com HP real: recompensa única na quebra (Fase 2).
	-- Escalas: {scaleFactor, chance}; cada linha soma 1.0.
	Cristais = {
		Zonas = {
			[1] = { BaseHP = 90, BaseShards = 5 },
			[2] = { BaseHP = 300, BaseShards = 45 },
			[3] = { BaseHP = 1400, BaseShards = 380 },
		},
		RaridadeMult = { Comum = 1.0, Raro = 1.8, Epico = 3.0, Lendario = 4.5 },
		Escalas = {
			Comum = { { 0.75, 0.40 }, { 0.95, 0.35 }, { 1.15, 0.20 }, { 1.35, 0.05 } },
			Raro = { { 0.75, 0.30 }, { 0.95, 0.35 }, { 1.15, 0.25 }, { 1.35, 0.08 }, { 1.45, 0.02 } },
			Epico = { { 0.75, 0.20 }, { 0.95, 0.30 }, { 1.15, 0.30 }, { 1.35, 0.15 }, { 1.45, 0.05 } },
			Lendario = { { 0.75, 0.10 }, { 0.95, 0.25 }, { 1.15, 0.35 }, { 1.35, 0.20 }, { 1.45, 0.10 } },
		},
		-- Tier mínimo do extrator por zona/raridade (menor não causa dano).
		RequiredTier = {
			[1] = { Comum = 1, Raro = 2, Epico = 2, Lendario = 3 },
			[2] = { Comum = 2, Raro = 3, Epico = 3, Lendario = 4 },
			[3] = { Comum = 4, Raro = 4, Epico = 5, Lendario = 5 },
		},
		Respawn = 12,
		EncolhimentoMinimo = 0.25,
	},

	-- Os 5 extratores: array fixo 1..5 (tier = índice).
	-- Poder fica como alias legado de Dano até o gameplay migrar.
	Gear = {
		{
			Tier = 1,
			Nome = "Extrator Enferrujado",
			Dano = 8,
			Cooldown = 0.90,
			Nivel = 1,
			Custo = 0,
			Poder = 8,
			Cor = Color3.fromRGB(140, 120, 100),
			-- Cabo apoiado na palma; broca (-X local) para frente e leve para cima.
			Escala = 1.2,
			Grip = CFrame.new(0, -0.25, -0.3) * CFrame.Angles(0, math.rad(97), 0) * CFrame.Angles(math.rad(-12), 0, 0),
		},
		{
			Tier = 2,
			Nome = "Broca de Quartzo",
			Dano = 18,
			Cooldown = 0.80,
			Nivel = 3,
			Custo = 400,
			Poder = 18,
			Cor = Color3.fromRGB(80, 230, 255),
			-- Broca quase horizontal apontando para frente e um pouco acima.
			Escala = 1.2,
			Grip = CFrame.new(0, -0.3, -0.32) * CFrame.Angles(0, math.rad(97), 0) * CFrame.Angles(math.rad(-10), 0, 0),
		},
		{
			Tier = 3,
			Nome = "Lança de Plasma",
			Dano = 42,
			Cooldown = 0.70,
			Nivel = 5,
			Custo = 3000,
			Poder = 42,
			Cor = Color3.fromRGB(255, 130, 50),
			-- Lança firme na palma, lâmina para frente e levemente para cima.
			Escala = 1.2,
			Grip = CFrame.new(0, -0.4, -0.3) * CFrame.Angles(0, math.rad(97), 0) * CFrame.Angles(math.rad(-16), 0, 0),
		},
		{
			Tier = 4,
			Nome = "Manopla Estelar",
			Dano = 100,
			Cooldown = 0.62,
			Nivel = 10,
			Custo = 12000,
			Poder = 100,
			Cor = Color3.fromRGB(190, 90, 255),
			-- Manopla abraça a mão, garras levemente para frente/cima.
			Escala = 0.95,
			Grip = CFrame.new(0, -0.1, -0.24) * CFrame.Angles(0, math.rad(97), 0) * CFrame.Angles(math.rad(-8), 0, 0),
		},
		{
			Tier = 5,
			Nome = "Núcleo Singularidade",
			NomeHotbar = "Núcleo Máx",
			Dano = 240,
			Cooldown = 0.55,
			Nivel = 15,
			Custo = 50000,
			Poder = 240,
			Cor = Color3.fromRGB(255, 215, 80),
			Escala = 1.6,
			-- Cetro inclinado para frente/cima com o núcleo visível.
			Grip = CFrame.new(0, -0.45, -0.36) * CFrame.Angles(0, math.rad(97), 0) * CFrame.Angles(math.rad(-20), 0, 0),
		},
	},

	Ovos = {
		Pedra = {
			Nome = "Ovo de Pedra",
			Preco = 100,
			Cor = Color3.fromRGB(160, 150, 130),
			-- Ouro alinhado à faixa da raridade (Economy.MultiplicadorPet aplica o mesmo valor).
			Pets = {
				{ Nome = "Golem de Rocha", Raridade = "Comum", Chance = 0.65, Ouro = 1.2, XP = 1 },
				{ Nome = "Cristalito", Raridade = "Raro", Chance = 0.25, Ouro = 1.9, XP = 1 },
				{ Nome = "Guardião de Magma", Raridade = "Epico", Chance = 0.08, Ouro = 2.6, XP = 1 },
				{ Nome = "Tita Ancestral", Raridade = "Lendario", Chance = 0.02, Ouro = 3.8, XP = 1 },
			},
		},
		Cristalino = {
			Nome = "Ovo Cristalino",
			Preco = 1000,
			Cor = Color3.fromRGB(90, 220, 255),
			Pets = {
				{ Nome = "Sprite Azul", Raridade = "Comum", Chance = 0.60, Ouro = 1.35, XP = 1.2 },
				{ Nome = "Prisma Vivo", Raridade = "Raro", Chance = 0.28, Ouro = 2.4, XP = 1.4 },
				{ Nome = "Fenix de Quartzo", Raridade = "Epico", Chance = 0.10, Ouro = 3.5, XP = 1.7 },
				{ Nome = "Dragao Prismatico", Raridade = "Lendario", Chance = 0.02, Ouro = 5.2, XP = 2.2 },
			},
		},
		Cosmico = {
			Nome = "Ovo Cósmico",
			Preco = 10000,
			Cor = Color3.fromRGB(180, 120, 255),
			Pets = {
				{ Nome = "Orbe Astral", Raridade = "Comum", Chance = 0.55, Ouro = 1.35, XP = 1.8 },
				{ Nome = "Cometa", Raridade = "Raro", Chance = 0.30, Ouro = 2.4, XP = 2.3 },
				{ Nome = "Nebulosa", Raridade = "Epico", Chance = 0.12, Ouro = 3.5, XP = 3.0 },
				{ Nome = "Entidade Celestial", Raridade = "Lendario", Chance = 0.03, Ouro = 5.2, XP = 4.5 },
			},
		},
	},

	PetExclusivo = { Nome = "Fragmento Estelar", Raridade = "Lendario", Ouro = 5.2, XP = 5 },

	-- Upgrades com custo geométrico: Preco * Crescimento ^ nivelAtual.
	Upgrades = {
		Mochila = { Nome = "Capacidade de Mochila", Preco = 200, Crescimento = 1.85, MaxLevel = 20 },
		Inventario = { Nome = "Espaço do Inventário", Preco = 300, Crescimento = 2.3, MaxLevel = 15 },
		Velocidade = { Nome = "Velocidade de Movimento", Preco = 150, Crescimento = 2.45, MaxLevel = 10 },
		SlotPet = { Nome = "+1 Slot de Pet", Preco = 1500, Crescimento = 10, MaxLevel = 3 },
	},

	-- Intervalos de multiplicador por raridade: chave usada em PetInfo.Raridade.
	Raridades = {
		Comum = { Min = 1.15, Max = 1.35 },
		Incomum = { Min = 1.45, Max = 1.75 },
		Raro = { Min = 1.9, Max = 2.4 },
		Epico = { Min = 2.6, Max = 3.5 },
		Lendario = { Min = 3.8, Max = 5.2 },
		Mitico = { Min = 6, Max = 8.5 },
	},

	CristalVida = 10,
	CristalRegen = 12,
	AlcanceExtracao = 13,

	-- Game feel: crítico, ponto fraco pulsante e combo.
	Critico = { Chance = 0.2, Multiplicador = 3, PeriodoPontoFraco = 1.2, Tolerancia = 0.22 },
	Combo = {
		Maximo = 10,
		Janela = 3,
		ReducaoPorCombo = 0.05,
		ReducaoMaxima = 0.15,
		-- Bônus por marco (pago uma vez ao avançar o combo); 25/50 ficam para combos futuros.
		Marcos = {
			{ Combo = 10, Bonus = 3 },
			{ Combo = 25, Bonus = 8 },
			{ Combo = 50, Bonus = 20 },
		},
	},

	-- Fusão de pets: três iguais viram um do estágio seguinte.
	Fusao = {
		Necessario = 3,
		Estagios = { "Normal", "Dourado", "Etereo" },
		-- Múltiplo do base da raridade (não do estágio anterior).
		Multiplicadores = { Normal = 1, Dourado = 1.65, Etereo = 2.5 },
	},

	-- Prestígio e moeda secundária.
	-- Prestígio: custo geométrico em dois trechos e bônus permanente por rebirth.
	-- fonte única = Economy.RequisitosRebirth/RecompensasRebirth
	Rebirth = {
		Nivel = 10,
		NivelPorRebirth = 5,
		OuroBase = 10000,
		-- Híbrido v265: até MarcoCrescimento usa CrescimentoCusto; depois, CrescimentoCustoFinal.
		CrescimentoCusto = 3.0,
		CrescimentoCustoFinal = 1.8,
		MarcoCrescimento = 10,
		BonusPorRebirth = 0.50,
		Gemas = 10,
		GemasPorRebirth = 5,
		MaxRebirths = 30,
	},
	-- Baú VIP: gemas por resgate e intervalo de 3 h (10800 s).
	VIP = { GEMAS = 15, INTERVALO = 10800 },

	-- Runas são compra única: MaxLevel 1 trava recompra.
	-- Runa Magnetica removida por desbalanceamento (atraía drops sem custo real).
	Runas = {
		Sorte = { Nome = "Runa da Sorte", Preco = 10, MaxLevel = 1 },
		Velocidade = { Nome = "Runa de Velocidade", Preco = 8, Bonus = 0.25, MaxLevel = 1 },
	},

	-- Evento dinâmico.
	Meteoro = {
		Intervalo = 180,
		Alerta = 3,
		RaioQueda = 9,
		TamanhoMin = 6,
		TamanhoMax = 8,
		Vida = 3000,
		Posicao = Vector3.new(0, 45, 30),
		Ouro = 500,
		BonusFragmentos = 5,
		Gemas = 2,
		BuffMultiplicador = 2,
		BuffDuracao = 60,
		ChancePet = 0.15,
		-- Escala de recompensa do meteoro por zona (zona 1, 2, 3).
		RaioZona = 55,
		MultiplicadorZona = { 1, 1.5, 2 },
	},

	-- Evento de mundo da Zona 2: Cristal de Éter Instável.
	-- Surge no Santuário de Éter, vive 75 s e recompensa com fragmentos + buff de dano.
	Eter = {
		Nome = "Cristal de Éter Instável",
		Zona = 2,
		Posicao = Vector3.new(0, 1.6, 300),
		PrimeiroAtraso = 45,
		Intervalo = 150,
		Duracao = 75,
		AvisoQueda = 15,
		MaxHP = 1800,
		Recompensa = 300,
		OuroBonus = 400,
		RequiredTier = 3,
		-- Buff pós-quebra: multiplica só o dano de extração.
		BuffDano = 1.5,
		BuffDuracao = 45,
	},

	-- Ferramenta de extração (Extrator Etéreo).
	Extrator = {
		Raio = 15,
		Cooldown = 0.50,
		BonusFragmentos = 0.5,
		BonusCritico = 0.15,
		-- Bônus só vale nos cristais da Zona 2 (modo etéreo desbloqueado ao chegar lá).
		ZonaBonus = 2,
		PoderPorTier = 0.15,
	},

	-- Missões, presentes e códigos.
	Missoes = {
		{ Nome = "Extraia 30 cristais", Tipo = "Extrair", Meta = 30, Ouro = 400, Gemas = 1 },
		{ Nome = "Venda 1000 de Ouro na Forja", Tipo = "Vender", Meta = 1000, Ouro = 600, Gemas = 2 },
		{ Nome = "Choque 2 ovos", Tipo = "Ovos", Meta = 2, Ouro = 300, Gemas = 1 },
	},
	Presentes = {
		{ Tempo = 60, Ouro = 100, Gemas = 0 },
		{ Tempo = 180, Ouro = 250, Gemas = 1 },
		{ Tempo = 360, Ouro = 500, Gemas = 2 },
		{ Tempo = 600, Ouro = 800, Gemas = 3 },
		{ Tempo = 900, Ouro = 1200, Gemas = 5 },
		{ Tempo = 1200, Ouro = 2000, Gemas = 8 },
	},
	Codigos = {
		FORJA2026 = { Ouro = 500, Gemas = 0 },
		GEMAS5 = { Ouro = 0, Gemas = 5 },
		LANCAMENTO = { Ouro = 1000, Gemas = 3 },
	},
}

return Config
