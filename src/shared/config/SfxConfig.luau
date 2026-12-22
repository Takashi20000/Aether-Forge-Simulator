--!strict
-- Catálogo dos 15 eventos de áudio do Aether Forge (espelha assets/sfx/manifesto_sfx.json).
-- Id vazio = no-op seguro; preencha com "rbxassetid://<id_real>" somente após upload real.
-- Guia curto (UI/gameplay, cliente): depois de preencher os Ids, chame
--   local SfxPlayer = require(script.Parent.SfxPlayer)
--   SfxPlayer.tocar("ui_click") / SfxPlayer.tocar("mine_hit") / SfxPlayer.tocar("sell_coins")
-- Enquanto Id == "", tocar() devolve false sem erro e nada toca.
export type EventoSfx = {
	Id: string,
	Categoria: string,
	Volume: number,
	Cooldown: number,
}

local Eventos: { [string]: EventoSfx } = {
	ui_click = { Id = "", Categoria = "ui", Volume = 0.45, Cooldown = 0.05 },
	ui_toggle = { Id = "", Categoria = "ui", Volume = 0.50, Cooldown = 0.05 },
	ui_notify = { Id = "", Categoria = "ui", Volume = 0.50, Cooldown = 0.15 },
	ui_success = { Id = "", Categoria = "ui", Volume = 0.55, Cooldown = 0.15 },
	ui_error = { Id = "", Categoria = "ui", Volume = 0.50, Cooldown = 0.15 },
	ui_select = { Id = "", Categoria = "ui", Volume = 0.45, Cooldown = 0.06 },
	mine_hit = { Id = "", Categoria = "hit", Volume = 0.55, Cooldown = 0.10 },
	egg_shake = { Id = "", Categoria = "evento", Volume = 0.50, Cooldown = 0.12 },
	egg_hatch = { Id = "", Categoria = "evento", Volume = 0.60, Cooldown = 0.20 },
	roulette_tick = { Id = "", Categoria = "evento", Volume = 0.40, Cooldown = 0.04 },
	roulette_win = { Id = "", Categoria = "evento", Volume = 0.60, Cooldown = 0.40 },
	fusion_complete = { Id = "", Categoria = "evento", Volume = 0.60, Cooldown = 0.40 },
	rebirth_fanfare = { Id = "", Categoria = "evento", Volume = 0.65, Cooldown = 0.60 },
	sell_coins = { Id = "", Categoria = "pickup", Volume = 0.50, Cooldown = 0.15 },
	potion_use = { Id = "", Categoria = "evento", Volume = 0.50, Cooldown = 0.20 },
}

-- Política ADR-006: pitch aleatório em hit/footstep/pickup, cooldown e teto de vozes.
local SfxConfig = {
	Eventos = Eventos,
	CategoriasPitch = { "hit", "footstep", "pickup" } :: { string },
	PitchMin = 0.92,
	PitchMax = 1.08,
	MaxVozes = 2,
}

return SfxConfig
