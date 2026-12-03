--!strict
-- Configuração central do Aether Forge Simulator: todos os números vivem aqui.
local Config = {
	NomeJogo = "Aether Forge Simulator",
	Versao = "2.0.0",

	CapacidadeInicial = 100,
	CapacidadePorUpgrade = 100,
	XpBase = 100,
	ExpoenteXp = 1.5,
	BonusOuroPorNivel = 0.05,
	XpPorFragmento = 2,
	XpBonusForja = 0.5,
	SlotsPetBase = 3,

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
			Centro = Vector3.new(0, 0, 0),
			Cor = Color3.fromRGB(90, 180, 120),
			Multiplicador = 1,
			Cristais = 6,
		},
		{
			Nome = "Vale Esmeralda",
			Nivel = 3,
			Centro = Vector3.new(0, 0, 180),
			Cor = Color3.fromRGB(60, 220, 160),
			Multiplicador = 4,
			Cristais = 8,
		},
		{
			Nome = "Nucleo Abissal",
			Nivel = 6,
			Centro = Vector3.new(0, 0, 360),
			Cor = Color3.fromRGB(150, 70, 220),
			Multiplicador = 15,
			Cristais = 10,
		},
	},

	Portais = {
		{ Nome = "Portal do Vale", Nivel = 3, Posicao = Vector3.new(0, 7, 90), Zona = 2 },
		{ Nome = "Portal Abissal", Nivel = 6, Posicao = Vector3.new(0, 7, 270), Zona = 3 },
	},

	Gear = {
		{ Nome = "Extrator Enferrujado", Custo = 0, Poder = 1, Cooldown = 0.6, Cor = Color3.fromRGB(140, 120, 100) },
		{ Nome = "Broca de Quartzo", Custo = 150, Poder = 3, Cooldown = 0.5, Cor = Color3.fromRGB(80, 230, 255) },
		{ Nome = "Lanca de Plasma", Custo = 800, Poder = 8, Cooldown = 0.4, Cor = Color3.fromRGB(255, 130, 50) },
		{ Nome = "Manopla Estelar", Custo = 3500, Poder = 20, Cooldown = 0.3, Cor = Color3.fromRGB(190, 90, 255) },
		{
			Nome = "Nucleo Singularidade",
			Custo = 15000,
			Poder = 55,
			Cooldown = 0.2,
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

	Upgrades = {
		Mochila = { Nome = "Capacidade de Mochila", Preco = 200 },
		Velocidade = { Nome = "Velocidade de Movimento", Preco = 300 },
		SlotPet = { Nome = "+1 Slot de Pet", Preco = 2000 },
	},

	CristalVida = 10,
	CristalRegen = 12,
	AlcanceExtracao = 18,

	-- Game feel: crítico, ponto fraco pulsante e combo.
	Critico = { Chance = 0.2, Multiplicador = 3, PeriodoPontoFraco = 1.2, Tolerancia = 0.22 },
	Combo = { Maximo = 10, Janela = 3, ReducaoPorCombo = 0.05 },

	-- Fusão de pets: três iguais viram um do estágio seguinte.
	Fusao = {
		Necessario = 3,
		Estagios = { "Normal", "Dourado", "Etereo" },
		Multiplicadores = { Normal = 1, Dourado = 2, Etereo = 4 },
	},

	-- Prestígio e moeda secundária.
	Rebirth = { Nivel = 8, OuroBase = 25000, BonusPorRebirth = 0.5, Gemas = 10 },
	Runas = {
		Magnetica = { Nome = "Runa Magnetica", Preco = 5, Alcance = 34 },
		Sorte = { Nome = "Runa da Sorte", Preco = 10 },
		Velocidade = { Nome = "Runa de Velocidade", Preco = 8, Bonus = 0.25 },
	},

	-- Evento dinâmico.
	Meteoro = {
		Intervalo = 180,
		Vida = 3000,
		Posicao = Vector3.new(0, 45, 30),
		Ouro = 500,
		Gemas = 2,
		ChancePet = 0.15,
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
