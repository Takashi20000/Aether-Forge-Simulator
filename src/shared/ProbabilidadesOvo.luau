--!strict
-- Probabilidades dos ovos: fonte única para o modal de eclosão e o billboard no mundo.
-- Puro e determinístico: qualquer módulo (cliente ou servidor) lê o mesmo resultado.

export type Linha = {
	Nome: string,
	NomeExibicao: string,
	Raridade: string,
	Chance: number,
	Texto: string,
}

local ProbabilidadesOvo = {}

-- Ordem fixa de exibição: comum primeiro, cósmico por último.
local ORDEM_RARIDADE: { [string]: number } = {
	Comum = 1,
	Incomum = 2,
	Raro = 3,
	Epico = 4,
	Lendario = 5,
	Mitico = 6,
	Cosmico = 7,
}

-- Nomes com acento: as chaves do config ficam sem acento.
local NOMES_BONITOS: { [string]: string } = {
	["Dragao Prismatico"] = "Dragão Prismático",
	["Fenix de Quartzo"] = "Fênix de Quartzo",
	["Tita Ancestral"] = "Titã Ancestral",
}

-- Devolve o nome do pet com acentos quando houver.
function ProbabilidadesOvo.NomeExibicao(nome: string): string
	return NOMES_BONITOS[nome] or nome
end

-- Converte a fração (0..1) em porcentagem exata e curta: 0.65 -> "65%", 0.0225 -> "2.25%".
function ProbabilidadesOvo.TextoChance(chance: any): string
	local valor = tonumber(chance) or 0
	if valor ~= valor or valor <= 0 or valor == math.huge then
		return "0%"
	end
	if valor > 1 then
		valor = 1
	end
	local p = valor * 100
	local arredondado = math.floor(p + 0.5)
	if math.abs(p - arredondado) < 0.005 then
		return tostring(arredondado) .. "%"
	end
	local texto = string.format("%.2f", p)
	texto = string.gsub(texto, "0+$", "")
	texto = string.gsub(texto, "%.$", "")
	return texto .. "%"
end

-- Pets do ovo ordenados por raridade (e por nome no empate). Nunca altera o config.
function ProbabilidadesOvo.PetsOrdenados(ovo: any): { any }
	local originais: { any } = {}
	if type(ovo) == "table" and type(ovo.Pets) == "table" then
		originais = ovo.Pets
	end
	local copia: { any } = table.clone(originais)
	table.sort(copia, function(a, b)
		local ra = if type(a) == "table" then tostring(a.Raridade or "") else ""
		local rb = if type(b) == "table" then tostring(b.Raridade or "") else ""
		local oa = ORDEM_RARIDADE[ra] or 99
		local ob = ORDEM_RARIDADE[rb] or 99
		if oa ~= ob then
			return oa < ob
		end
		local na = if type(a) == "table" then tostring(a.Nome or "") else ""
		local nb = if type(b) == "table" then tostring(b.Nome or "") else ""
		return na < nb
	end)
	return copia
end

-- Texto de uma linha: "Dragão Prismático 2%".
function ProbabilidadesOvo.TextoLinha(pet: any): string
	local nome = if type(pet) == "table" then tostring(pet.Nome or "") else ""
	local chance = if type(pet) == "table" then pet.Chance else 0
	return ProbabilidadesOvo.NomeExibicao(nome) .. " " .. ProbabilidadesOvo.TextoChance(chance)
end

-- Lista pronta para UI: ordem de raridade, nome bonito, fração e texto exato.
function ProbabilidadesOvo.LinhasChance(ovo: any): { Linha }
	local linhas: { Linha } = {}
	for _, pet in ipairs(ProbabilidadesOvo.PetsOrdenados(ovo)) do
		if type(pet) == "table" then
			local nome = tostring(pet.Nome or "")
			local chance = tonumber(pet.Chance) or 0
			table.insert(linhas, {
				Nome = nome,
				NomeExibicao = ProbabilidadesOvo.NomeExibicao(nome),
				Raridade = tostring(pet.Raridade or "Comum"),
				Chance = chance,
				Texto = ProbabilidadesOvo.TextoChance(chance),
			})
		end
	end
	return linhas
end

return ProbabilidadesOvo
