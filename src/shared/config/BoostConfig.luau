--!strict
-- Frascos de boost: números fechados em docs/balance/boosts.md.
export type BoostTipo = "Dano" | "Ouro" | "Velocidade"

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
}

-- Ordem estável para a UI e para validar tipos ativos.
local Ordem: { BoostTipo } = { "Dano", "Ouro", "Velocidade" }

local BoostConfig = {
	Itens = Itens,
	TetoSegundos = 7200,
	CapBonus = 2.50,
	Ordem = Ordem,
}

return BoostConfig
