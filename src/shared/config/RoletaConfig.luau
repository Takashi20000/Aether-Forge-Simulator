--!strict
-- Roleta da Sorte: premios, pesos e precos (8 fatias, pesos somam 100).

export type TipoPremio = "Ouro" | "Gemas" | "Boost" | "Pet"

export type Fatia = {
	Id: string,
	Nome: string,
	Detalhe: string,
	Tipo: TipoPremio,
	Peso: number,
	Cor: Color3,
	Icone: string,
	OuroBase: number?,
	Gemas: number?,
	Boost: string?,
	Pet: string?,
}

export type Preco = {
	Giros: number,
	Gemas: number,
	Robux: number,
	ProdutoId: number,
}

local Fatias: { Fatia } = {
	{
		Id = "ouro_medio",
		Nome = "Ouro",
		Detalhe = "Escala com a sua zona",
		Tipo = "Ouro",
		Peso = 24,
		Cor = Color3.fromRGB(255, 199, 64),
		Icone = "??",
		OuroBase = 750,
	},
	{
		Id = "gemas_15",
		Nome = "+15 Gemas",
		Detalhe = "Credito imediato",
		Tipo = "Gemas",
		Peso = 20,
		Cor = Color3.fromRGB(96, 226, 255),
		Icone = "??",
		Gemas = 15,
	},
	{
		Id = "ouro_grande",
		Nome = "Ouro Grande",
		Detalhe = "Pacote maior por zona",
		Tipo = "Ouro",
		Peso = 12,
		Cor = Color3.fromRGB(255, 170, 40),
		Icone = "??",
		OuroBase = 1800,
	},
	{
		Id = "pocao_ouro",
		Nome = "Pocao de Ouro",
		Detalhe = "x1.5 por 15 min",
		Tipo = "Boost",
		Peso = 12,
		Cor = Color3.fromRGB(126, 226, 120),
		Icone = "??",
		Boost = "ouro_15",
	},
	{
		Id = "pocao_dano",
		Nome = "Pocao de Dano",
		Detalhe = "x1.5 por 15 min",
		Tipo = "Boost",
		Peso = 10,
		Cor = Color3.fromRGB(255, 118, 118),
		Icone = "??",
		Boost = "dano_15",
	},
	{
		Id = "pocao_xp",
		Nome = "Pocao de XP",
		Detalhe = "x1.5 por 15 min",
		Tipo = "Boost",
		Peso = 10,
		Cor = Color3.fromRGB(140, 200, 255),
		Icone = "??",
		Boost = "xp_15",
	},
	{
		Id = "pocao_sorte",
		Nome = "Pocao de Sorte",
		Detalhe = "x1.5 por 15 min",
		Tipo = "Boost",
		Peso = 8,
		Cor = Color3.fromRGB(255, 150, 220),
		Icone = "??",
		Boost = "sorte_15",
	},
	{
		Id = "pet_lendario",
		Nome = "Dragao Prismatico",
		Detalhe = "Pet Lendario exclusivo",
		Tipo = "Pet",
		Peso = 4,
		Cor = Color3.fromRGB(196, 132, 255),
		Icone = "??",
		Pet = "Dragao Prismatico",
	},
}

local Precos: { Preco } = {
	{ Giros = 1, Gemas = 25, Robux = 19, ProdutoId = 0 },
	{ Giros = 3, Gemas = 70, Robux = 49, ProdutoId = 0 },
	{ Giros = 10, Gemas = 220, Robux = 149, ProdutoId = 0 },
}

local RoletaConfig = {
	Fatias = Fatias,
	Precos = Precos,
	IntervaloGratis = 10800,
	BonusMaximo = 30,
}

return RoletaConfig
