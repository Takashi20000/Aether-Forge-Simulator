--!strict
-- Catálogo do Diário (B4): total real baseado em GameConfig.Ovos e marcos de descoberta.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local DiarioConfig = {}

export type Entrada = {
	Nome: string,
	Raridade: string,
	Ovo: string,
}

export type Marco = {
	Id: string,
	Quantidade: number,
	RecompensaTipo: "Ouro" | "Gemas" | "Pocao",
	RecompensaId: string?,
	Valor: number,
	Texto: string,
}

local function construirCatalogo(): { Entrada }
	local lista: { Entrada } = {}
	for chaveOvo, ovo in pairs(GameConfig.Ovos) do
		for _, pet in ipairs(ovo.Pets) do
			table.insert(lista, {
				Nome = pet.Nome,
				Raridade = pet.Raridade,
				Ovo = chaveOvo,
			})
		end
	end
	table.sort(lista, function(a, b)
		if a.Ovo == b.Ovo then
			if a.Raridade == b.Raridade then
				return a.Nome < b.Nome
			end
			return a.Raridade < b.Raridade
		end
		return a.Ovo < b.Ovo
	end)
	return lista
end

DiarioConfig.Catalogo = construirCatalogo()
DiarioConfig.Total = #DiarioConfig.Catalogo

-- Marcos progressivos por quantidade de pets únicos descobertos.
DiarioConfig.Marcos = {
	{
		Id = "marco_1",
		Quantidade = 1,
		RecompensaTipo = "Ouro",
		RecompensaId = nil,
		Valor = 500,
		Texto = "Descubra 1 pet",
	},
	{
		Id = "marco_3",
		Quantidade = 3,
		RecompensaTipo = "Gemas",
		RecompensaId = nil,
		Valor = 10,
		Texto = "Descubra 3 pets",
	},
	{
		Id = "marco_6",
		Quantidade = 6,
		RecompensaTipo = "Pocao",
		RecompensaId = "dano_15",
		Valor = 1,
		Texto = "Descubra 6 pets",
	},
	{
		Id = "marco_9",
		Quantidade = 9,
		RecompensaTipo = "Gemas",
		RecompensaId = nil,
		Valor = 25,
		Texto = "Descubra 9 pets",
	},
	{
		Id = "marco_12",
		Quantidade = 12,
		RecompensaTipo = "Pocao",
		RecompensaId = "sorte_15",
		Valor = 1,
		Texto = "Descubra 12 pets (todos)",
	},
} :: { Marco }

function DiarioConfig.ContarDescobertos(descobertos: { [string]: boolean }?): number
	local n = 0
	if type(descobertos) ~= "table" then
		return 0
	end
	for _, entrada in ipairs(DiarioConfig.Catalogo) do
		if descobertos[entrada.Nome] == true then
			n += 1
		end
	end
	return n
end

function DiarioConfig.Descoberto(descobertos: { [string]: boolean }?, nome: string): boolean
	return type(descobertos) == "table" and descobertos[nome] == true
end

return DiarioConfig
