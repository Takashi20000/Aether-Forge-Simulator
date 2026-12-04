--!strict
-- Configuração central do Aether Forge Simulator: todos os números vivem aqui.
local Config = {
	NomeJogo = "Aether Forge Simulator",
	Versao = "2.1.0",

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
			Cristais = 12,
		},
		{
			Nome = "Vale Esmeralda",
			Nivel = 5,
			Ouro = 2500,
			Rebirth = 0,
			Centro = Vector3.new(0, 0, 224),
			Cor = Color3.fromRGB(60, 220, 160),
			Multiplicador = 4,
			Cristais = 10,
		},
		{
			Nome = "Nucleo Abissal",
			Nivel = 15,
			Ouro = 50000,
			Rebirth = 1,
			Centro = Vector3.new(0, 0, 448),
			Cor = Color3.fromRGB(150, 70, 220),
			Multiplicador = 15,
			Cristais = 12,
		},
	},

	-- Lado da plataforma de cada ilha (190 studs = +60% de área sobre 150).
	RaioIlha = 190,

	Portais = {
		{ Nome = "Portal do Vale", Nivel = 5, Ouro = 2500, Rebirth = 0, Posicao = Vector3.new(0, 7, 112), Zona = 2 },
		{ Nome = "Portal Abissal", Nivel = 15, Ouro = 50000, Rebirth = 1, Posicao = Vector3.new(0, 7, 336), Zona = 3 },
	},

	-- Cooldowns caem suavemente por tier (0.50 -> 0.38).
	Gear = {
		{ Nome = "Extrator Enferrujado", Custo = 0, Poder = 1, Cooldown = 0.50, Cor = Color3.fromRGB(140, 120, 100) },
		{ Nome = "Broca de Quartzo", Custo = 150, Poder = 3, Cooldown = 0.47, Cor = Color3.fromRGB(80, 230, 255) },
		{ Nome = "Lanca de Plasma", Custo = 800, Poder = 8, Cooldown = 0.44, Cor = Color3.fromRGB(255, 130, 50) },
		{ Nome = "Manopla Estelar", Custo = 3500, Poder = 20, Cooldown = 0.41, Cor = Color3.fromRGB(190, 90, 255) },
		{
			Nome = "Nucleo Singularidade",
			Custo = 15000,
			Poder = 55,
			Cooldown = 0.38,
			Cor = Color3.fromRGB(255, 215, 80),
		},
	},

	Ovos = {
		Pedra = {
			Nome = "Ovo de Pedra",
			Preco = 100,
			Cor = Color3.fromRGB(160, 150, 130),
			Pets = {
				{ Nome = "Golem de Rocha", Raridade = "Comum", Chance = 0.65, Ouro = 1.2, XP = 1 },
				{ Nome = "Cristalito", Raridade = "Raro", Chance = 0.25, Ouro = 1.5, XP = 1 },
				{ Nome = "Guardião de Magma", Raridade = "Epico", Chance = 0.08, Ouro = 2.0, XP = 1 },
				{ Nome = "Tita Ancestral", Raridade = "Lendario", Chance = 0.02, Ouro = 3.0, XP = 1 },
			},
		},
		Cristalino = {
			Nome = "Ovo Cristalino",
			Preco = 1000,
			Cor = Color3.fromRGB(90, 220, 255),
			Pets = {
				{ Nome = "Sprite Azul", Raridade = "Comum", Chance = 0.60, Ouro = 2.2, XP = 1.2 },
				{ Nome = "Prisma Vivo", Raridade = "Raro", Chance = 0.28, Ouro = 3.0, XP = 1.4 },
				{ Nome = "Fenix de Quartzo", Raridade = "Epico", Chance = 0.10, Ouro = 4.5, XP = 1.7 },
				{ Nome = "Dragao Prismatico", Raridade = "Lendario", Chance = 0.02, Ouro = 7.0, XP = 2.2 },
			},
		},
		Cosmico = {
			Nome = "Ovo Cosmico",
			Preco = 10000,
			Cor = Color3.fromRGB(180, 120, 255),
			Pets = {
				{ Nome = "Orbe Astral", Raridade = "Comum", Chance = 0.55, Ouro = 6.0, XP = 1.8 },
				{ Nome = "Cometa", Raridade = "Raro", Chance = 0.30, Ouro = 9.0, XP = 2.3 },
				{ Nome = "Nebulosa", Raridade = "Epico", Chance = 0.12, Ouro = 14.0, XP = 3.0 },
				{ Nome = "Entidade Celestial", Raridade = "Lendario", Chance = 0.03, Ouro = 25.0, XP = 4.5 },
			},
		},
	},

	PetExclusivo = { Nome = "Fragmento Estelar", Raridade = "Lendario", Ouro = 30, XP = 5 },

	-- Upgrades com custo geométrico: Preco * Crescimento ^ nivelAtual.
	Upgrades = {
		Mochila = { Nome = "Capacidade de Mochila", Preco = 200, Crescimento = 1.85, MaxLevel = 20 },
		Inventario = { Nome = "Espaco do Inventario", Preco = 300, Crescimento = 2.3, MaxLevel = 15 },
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
	Combo = { Maximo = 10, Janela = 3, ReducaoPorCombo = 0.05, ReducaoMaxima = 0.15 },

	-- Fusão de pets: três iguais viram um do estágio seguinte.
	Fusao = {
		Necessario = 3,
		Estagios = { "Normal", "Dourado", "Etereo" },
		Multiplicadores = { Normal = 1, Dourado = 2, Etereo = 4 },
	},

	-- Prestígio e moeda secundária.
	-- Prestígio: custo geométrico e bônus permanente por rebirth.
	Rebirth = {
		Nivel = 8,
		OuroBase = 25000,
		CrescimentoCusto = 2.6,
		BonusPorRebirth = 0.35,
		Gemas = 10,
		MaxRebirths = 30,
	},
	-- Runas são compra única: MaxLevel 1 trava recompra.
	Runas = {
		Magnetica = { Nome = "Runa Magnetica", Preco = 5, Alcance = 34, MaxLevel = 1 },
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

	-- Ferramenta de extração (Extrator Etéreo).
	Extrator = {
		Raio = 13,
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
