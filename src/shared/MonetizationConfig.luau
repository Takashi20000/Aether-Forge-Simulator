--!strict
-- Catálogo dos 11 Game Passes do Aether Forge, em ordem crescente de preço.
local Config = {}

-- IDs reais do Creator Dashboard vinculados.
Config.GamePasses = {
	{
		Chave = "PassoVeloz",
		Nome = "Botas Aladas",
		Preco = 2,
		GamePassId = 2109209383,
		Descricao = "+30% WalkSpeed e rastro nos pés",
	},
	{
		Chave = "MochilaDupla",
		Nome = "Mochila Dupla",
		Preco = 5,
		GamePassId = 2110738250,
		Badge = "MELHOR CUSTO-BENEFÍCIO",
		Descricao = "Capacidade de Fragmentos x2",
	},
	{
		Chave = "ImaEtereo",
		Nome = "Ímã Etéreo",
		Preco = 8,
		GamePassId = 2109485284,
		Descricao = "Atrai drops em 35 studs e +10% Fragmentos",
	},
	{
		Chave = "MestreForja",
		Nome = "Mestre da Forja",
		Preco = 10,
		GamePassId = 2107602336,
		Descricao = "Vender Agora no HUD e +15% Ouro",
	},
	{
		Chave = "DobroXP",
		Nome = "Dobro XP",
		Preco = 25,
		GamePassId = 2107686346,
		Descricao = "Todo o XP ganho é dobrado",
	},
	{
		Chave = "DobroOuro",
		Nome = "Dobro Ouro",
		Preco = 45,
		GamePassId = 2109269324,
		Badge = "MELHOR CUSTO-BENEFÍCIO",
		Descricao = "Todo o Ouro ganho é dobrado",
	},
	{
		Chave = "MaisSlotsPet",
		Nome = "Mais Slots de Pet",
		Preco = 65,
		GamePassId = 2108712144,
		Descricao = "+2 pets equipados simultaneamente",
	},
	{
		Chave = "SorteDivina",
		Nome = "Sorte Divina",
		Preco = 95,
		GamePassId = 2109365287,
		Descricao = "Chance de pets raros e lendários x2",
	},
	{
		Chave = "TriploOvoAuto",
		Nome = "Ovo Triplo e Auto",
		Preco = 180,
		GamePassId = 2108999404,
		Descricao = "Abrir 3x e Auto-Chocar",
	},
	{
		Chave = "PoderTitanico",
		Nome = "Poder Titânico",
		Preco = 300,
		GamePassId = 2105448715,
		Descricao = "Poder de extração x2 e +15% crítico",
	},
	{
		Chave = "ImperadorVIP",
		Nome = "Imperador VIP",
		Preco = 500,
		GamePassId = 2110536284,
		Destaque = true,
		Descricao = "Tag VIP, aura, +50% Ouro/XP, +1 slot e Sala VIP",
	},
}

-- Pacotes da Loja > Moedas centralizados. developerProductId=0/ativo=false mantém "EM BREVE" (ADR-002).
Config.PacotesMoeda = {
	{
		Chave = "Ouro_1k",
		Nome = "1.000 Ouro",
		Quantidade = 1000,
		PrecoRobux = 25,
		PrecoReferencia = "R$ 25",
		Cor = Color3.fromRGB(150, 190, 225),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		Chave = "Ouro_5k",
		Nome = "5.000 Ouro",
		Quantidade = 5000,
		PrecoRobux = 99,
		PrecoReferencia = "R$ 99",
		Cor = Color3.fromRGB(110, 220, 150),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		Chave = "Ouro_25k",
		Nome = "25.000 Ouro",
		Quantidade = 25000,
		PrecoRobux = 399,
		PrecoReferencia = "R$ 399",
		Cor = Color3.fromRGB(100, 190, 255),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		Chave = "Ouro_150k",
		Nome = "150.000 Ouro",
		Quantidade = 150000,
		PrecoRobux = 1999,
		PrecoReferencia = "R$ 1.999",
		Cor = Color3.fromRGB(190, 130, 255),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		Chave = "Ouro_1m",
		Nome = "1M Ouro",
		Quantidade = 1000000,
		PrecoRobux = 9999,
		PrecoReferencia = "R$ 9.999",
		Cor = Color3.fromRGB(255, 190, 80),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		Chave = "Ouro_5m",
		Nome = "5M Ouro",
		Quantidade = 5000000,
		PrecoRobux = 39999,
		PrecoReferencia = "R$ 39.999",
		Cor = Color3.fromRGB(255, 140, 90),
		ChaveIcone = "CoroaVIP",
		developerProductId = 0,
		ativo = false,
	},
}

-- Mapa por chave para consulta rápida no servidor e na interface.
Config.PorChave = {}
for _, pass in ipairs(Config.GamePasses) do
	Config.PorChave[pass.Chave] = pass
end

-- Multiplicadores oficiais usados nas regras de empilhamento.
Config.Stack = {
	DobroOuro = 2,
	DobroXP = 2,
	MestreForja = 1.15,
	ImperadorVIP = 1.5,
	MochilaDupla = 2,
	ImaEtereo = 1.1,
	PoderTitanicoPoder = 2,
	PoderTitanicoCritico = 0.15,
	PassoVeloz = 1.3,
	BonusSlots = 2,
	BonusSlotVIP = 1,
	RaioIma = 35,
	VipCristal = 3,
	VipBaumGemas = 15,
	VipBaumCooldown = 600,
}

return Config
