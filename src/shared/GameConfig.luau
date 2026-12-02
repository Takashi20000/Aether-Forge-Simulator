--!strict
-- Configuração central do Aether Forge Simulator: todos os números viciam aqui.
local Config = {
	NomeJogo = "Aether Forge Simulator",
	Versao = "1.0.0",

	-- Mochila e progressão.
	CapacidadeInicial = 100,
	CapacidadePorUpgrade = 100,
	XpBase = 100,
	ExpoenteXp = 1.5,
	BonusOuroPorNivel = 0.05,
	XpPorFragmento = 2,
	XpBonusForja = 0.5,
	SlotsPetBase = 3,

	-- Patentes exibidas acima da cabeça.
	Patentes = {
		{ Nivel = 1, Nome = "Aprendiz" },
		{ Nivel = 3, Nome = "Minerador" },
		{ Nivel = 6, Nome = "Forjador" },
		{ Nivel = 10, Nome = "Mestre Etéreo" },
	},

	-- Zonas conectadas por portais.
	Zonas = {
		{ Nome = "Clareira Inicial", Nivel = 1, Centro = Vector3.new(0, 0, 0), Cor = Color3.fromRGB(90, 180, 120), Multiplicador = 1, Cristais = 6 },
		{ Nome = "Vale Esmeralda", Nivel = 3, Centro = Vector3.new(0, 0, 180), Cor = Color3.fromRGB(60, 220, 160), Multiplicador = 4, Cristais = 8 },
		{ Nome = "Nucleo Abissal", Nivel = 6, Centro = Vector3.new(0, 0, 360), Cor = Color3.fromRGB(150, 70, 220), Multiplicador = 15, Cristais = 10 },
	},

	-- Portais: bloqueiam por nível no servidor.
	Portais = {
		{ Nome = "Portal do Vale", Nivel = 3, Posicao = Vector3.new(0, 7, 90), Zona = 2 },
		{ Nome = "Portal Abissal", Nivel = 6, Posicao = Vector3.new(0, 7, 270), Zona = 3 },
	},

	-- Cinco tiers do extrator.
	Gear = {
		{ Nome = "Extrator Enferrujado", Custo = 0, Poder = 1, Cooldown = 0.6, Cor = Color3.fromRGB(140, 120, 100) },
		{ Nome = "Broca de Quartzo", Custo = 150, Poder = 3, Cooldown = 0.5, Cor = Color3.fromRGB(80, 230, 255) },
		{ Nome = "Lanca de Plasma", Custo = 800, Poder = 8, Cooldown = 0.4, Cor = Color3.fromRGB(255, 130, 50) },
		{ Nome = "Manopla Estelar", Custo = 3500, Poder = 20, Cooldown = 0.3, Cor = Color3.fromRGB(190, 90, 255) },
		{ Nome = "Nucleo Singularidade", Custo = 15000, Poder = 55, Cooldown = 0.2, Cor = Color3.fromRGB(255, 215, 80) },
	},

	-- Catálogo de ovos e chances (somam 100%).
	Ovos = {
		Pedra = {
			Nome = "Ovo de Pedra", Preco = 100, Cor = Color3.fromRGB(160, 150, 130),
			Pets = {
				{ Nome = "Golem de Rocha", Raridade = "Comum", Chance = 0.65, Ouro = 1.2, XP = 1 },
				{ Nome = "Cristalito", Raridade = "Raro", Chance = 0.25, Ouro = 1.5, XP = 1 },
				{ Nome = "Guardião de Magma", Raridade = "Epico", Chance = 0.08, Ouro = 2.0, XP = 1 },
				{ Nome = "Tita Ancestral", Raridade = "Lendario", Chance = 0.02, Ouro = 3.0, XP = 1 },
			},
		},
		Cristalino = {
			Nome = "Ovo Cristalino", Preco = 1000, Cor = Color3.fromRGB(90, 220, 255),
			Pets = {
				{ Nome = "Sprite Azul", Raridade = "Comum", Chance = 0.60, Ouro = 2.2, XP = 1.2 },
				{ Nome = "Prisma Vivo", Raridade = "Raro", Chance = 0.28, Ouro = 3.0, XP = 1.4 },
				{ Nome = "Fenix de Quartzo", Raridade = "Epico", Chance = 0.10, Ouro = 4.5, XP = 1.7 },
				{ Nome = "Dragao Prismatico", Raridade = "Lendario", Chance = 0.02, Ouro = 7.0, XP = 2.2 },
			},
		},
		Cosmico = {
			Nome = "Ovo Cosmico", Preco = 10000, Cor = Color3.fromRGB(180, 120, 255),
			Pets = {
				{ Nome = "Orbe Astral", Raridade = "Comum", Chance = 0.55, Ouro = 6.0, XP = 1.8 },
				{ Nome = "Cometa", Raridade = "Raro", Chance = 0.30, Ouro = 9.0, XP = 2.3 },
				{ Nome = "Nebulosa", Raridade = "Epico", Chance = 0.12, Ouro = 14.0, XP = 3.0 },
				{ Nome = "Entidade Celestial", Raridade = "Lendario", Chance = 0.03, Ouro = 25.0, XP = 4.5 },
			},
		},
	},

	-- Upgrades compráveis na bancada.
	Upgrades = {
		Mochila = { Nome = "Capacidade de Mochila", Preco = 200 },
		Velocidade = { Nome = "Velocidade de Movimento", Preco = 300 },
		SlotPet = { Nome = "+1 Slot de Pet", Preco = 2000 },
	},

	CristalVida = 10,
	CristalRegen = 12,
	AlcanceExtracao = 18,
}

return Config
