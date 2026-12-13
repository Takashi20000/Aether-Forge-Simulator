--!strict
-- Roleta da Sorte: prêmios, pesos e preços vivem aqui, longe da UI.
-- Pesos somam 100: qualquer ajuste de economia é feito em um único arquivo.

export type TipoPremio = "Ouro" | "Gemas" | "Boost" | "Pet"

export type Fatia = {
	Id: string,
	Nome: string,
	Detalhe: string,
	Tipo: TipoPremio,
	Peso: number,
	Cor: Color3,
	Icone: string,
	-- Ouro escalado pela zona liberada (base * 2 ^ (zona - 1)).
	OuroBase: number?,
	Gemas: number?,
	Boost: string?,
	Pet: string?,
}

export type Preco = {
	Giros: number,
	Gemas: number,
	Robux: number,
	-- 0 = produto ainda não configurado; o servidor recusa a compra.
	ProdutoId: number,
}

local Fatias: { Fatia } = {
	{
		Id = "ouro",
		Nome = "Pacote de Ouro",
		Detalhe = "Escala com a sua zona",
		Tipo = "Ouro",
		Peso = 30,
		Cor = Color3.fromRGB(255, 199, 64),
		Icone = "🪙",
		OuroBase = 750,
	},
	{
		Id = "gemas",
		Nome = "+15 Gemas",
		Detalhe = "Crédito imediato",
		Tipo = "Gemas",
		Peso = 30,
		Cor = Color3.fromRGB(96, 226, 255),
		Icone = "💎",
		Gemas = 15,
	},
	{
		Id = "pocao_ouro",
		Nome = "Poção de Ouro",
		Detalhe = "x1,5 por 15 min",
		Tipo = "Boost",
		Peso = 24,
		Cor = Color3.fromRGB(126, 226, 120),
		Icone = "🧪",
		Boost = "ouro_15",
	},
	{
		Id = "pocao_dano",
		Nome = "Poção de Dano",
		Detalhe = "x1,5 por 15 min",
		Tipo = "Boost",
		Peso = 12,
		Cor = Color3.fromRGB(255, 118, 118),
		Icone = "⚔️",
		Boost = "dano_15",
	},
	{
		Id = "pet_lendario",
		Nome = "Dragão Prismático",
		Detalhe = "Pet Lendário exclusivo",
		Tipo = "Pet",
		Peso = 4,
		Cor = Color3.fromRGB(196, 132, 255),
		Icone = "🐉",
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
	-- Um giro grátis a cada 3 horas.
	IntervaloGratis = 10800,
	-- Teto de giros extras acumulados por compra.
	BonusMaximo = 30,
}

return RoletaConfig
