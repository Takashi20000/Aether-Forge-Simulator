--!strict
-- Frascos de boost: números fechados para uso em loja/HUD/servidor.
export type BoostTipo = "Dano" | "Ouro" | "Velocidade" | "Sorte" | "XP"

export type BoostItem = {
	Tipo: BoostTipo,
	Bonus: number,
	Duracao: number,
	Gemas: number,
}

local Itens: { [string]: BoostItem } = {
	dano_15 = { Tipo = "Dano", Bonus = 0.50, Duracao = 900, Gemas = 7 },
	dano_30 = { Tipo = "Dano", Bonus = 1.00, Duracao = 1800, Gemas = 20 },
	ouro_15 = { Tipo = "Ouro", Bonus = 0.50, Duracao = 900, Gemas = 5 },
	ouro_30 = { Tipo = "Ouro", Bonus = 1.00, Duracao = 1800, Gemas = 14 },
	vel_15 = { Tipo = "Velocidade", Bonus = 0.25, Duracao = 900, Gemas = 4 },
	vel_30 = { Tipo = "Velocidade", Bonus = 0.50, Duracao = 1800, Gemas = 10 },
	sorte_15 = { Tipo = "Sorte", Bonus = 0.50, Duracao = 900, Gemas = 8 },
	sorte_30 = { Tipo = "Sorte", Bonus = 1.00, Duracao = 1800, Gemas = 22 },
	xp_15 = { Tipo = "XP", Bonus = 0.50, Duracao = 900, Gemas = 6 },
	xp_30 = { Tipo = "XP", Bonus = 1.00, Duracao = 1800, Gemas = 16 },
}

-- Ordem estável para a UI e para validar tipos ativos.
local Ordem: { BoostTipo } = { "Dano", "Ouro", "Velocidade", "Sorte", "XP" }

local BoostConfig = {
	Itens = Itens,
	TetoSegundos = 7200,
	CapBonus = 2.50,
	Ordem = Ordem,
}

return BoostConfig
