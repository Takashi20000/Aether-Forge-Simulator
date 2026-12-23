--!strict
-- Catálogo dos 11 Game Passes do Aether Forge, em ordem crescente de preço.
local GameConfig = require(script.Parent.GameConfig)

-- Tipo público de um pacote de moedas da Loja > Moedas.
export type PacoteMoeda = {
	id: string,
	nome: string,
	baseOuro: number,
	robuxRef: number,
	destaque: string?,
	Cor: Color3,
	ChaveIcone: string,
	developerProductId: number,
	ativo: boolean,
}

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
-- `robuxRef` é preço base em Robux (NÃO BRL/reais) para cadastro no Creator Hub.
-- Em compras ativas, nunca renderizar `robuxRef` como preço fixo: consultar
-- MarketplaceService:GetProductInfoAsync/GetDeveloperProductsAsync (Managed Pricing / Regional Pricing).
local PacotesMoeda: { PacoteMoeda } = {
	{
		id = "moedas_1",
		nome = "Punhado de Ouro",
		baseOuro = 5000,
		robuxRef = 29,
		destaque = nil,
		Cor = Color3.fromRGB(150, 190, 225),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		id = "moedas_2",
		nome = "Bolsa de Ouro",
		baseOuro = 15000,
		robuxRef = 79,
		destaque = nil,
		Cor = Color3.fromRGB(110, 220, 150),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		id = "moedas_3",
		nome = "Baú de Ouro",
		baseOuro = 45000,
		robuxRef = 199,
		destaque = "POPULAR",
		Cor = Color3.fromRGB(100, 190, 255),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		id = "moedas_4",
		nome = "Cofre da Forja",
		baseOuro = 120000,
		robuxRef = 449,
		destaque = nil,
		Cor = Color3.fromRGB(190, 130, 255),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		id = "moedas_5",
		nome = "Tesouro de Éter",
		baseOuro = 280000,
		robuxRef = 899,
		destaque = nil,
		Cor = Color3.fromRGB(255, 190, 80),
		ChaveIcone = "Ouro",
		developerProductId = 0,
		ativo = false,
	},
	{
		id = "moedas_6",
		nome = "Fortuna Celestial",
		baseOuro = 750000,
		robuxRef = 1999,
		destaque = "MELHOR VALOR",
		Cor = Color3.fromRGB(255, 140, 90),
		ChaveIcone = "CoroaVIP",
		developerProductId = 0,
		ativo = false,
	},
}
Config.PacotesMoeda = PacotesMoeda

-- Ouro efetivo do pacote: baseOuro x multiplicador real de Rebirth (1 + rebirths * BonusPorRebirth).
-- Mesma fórmula de Economy.Multiplicadores (reb = 1 + rb * Config.Rebirth.BonusPorRebirth),
-- sem empilhar Game Passes (DobroOuro/VIP/Mestre da Forja) nem poções.
function Config.calcularOuroPacote(pacote: PacoteMoeda, rebirths: number): number
	if type(pacote) ~= "table" or type(pacote.baseOuro) ~= "number" then
		return 0
	end
	local base = pacote.baseOuro
	if base ~= base or base == math.huge or base == -math.huge or base < 0 then
		base = 0
	end
	-- Rebirths nil/NaN/infinito/negativo contam como 0; teto = MaxRebirths do save.
	local bruto: any = rebirths
	if type(bruto) ~= "number" or bruto ~= bruto or bruto == math.huge or bruto == -math.huge then
		bruto = 0
	end
	local n = math.clamp(math.floor(bruto), 0, GameConfig.Rebirth.MaxRebirths)
	local multiplicador = 1 + n * GameConfig.Rebirth.BonusPorRebirth
	return math.floor(base * multiplicador)
end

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
