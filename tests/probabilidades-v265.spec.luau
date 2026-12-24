--!strict
-- Testes da F6 (v265): probabilidades exatas dos ovos e ordem de exibição.
return function(H: any)
	local Config = H.carregar("GameConfig")
	local Prob = H.carregar("ProbabilidadesOvo")

	H.teste("ProbabilidadesOvo.TextoChance: inteiros, decimais exatos e entradas inválidas", function()
		H.igual(Prob.TextoChance(0.65), "65%")
		H.igual(Prob.TextoChance(0.25), "25%")
		H.igual(Prob.TextoChance(0.02), "2%")
		H.igual(Prob.TextoChance(0.03), "3%")
		H.igual(Prob.TextoChance(0.125), "12.5%")
		H.igual(Prob.TextoChance(0.0225), "2.25%")
		H.igual(Prob.TextoChance(1), "100%")
		H.igual(Prob.TextoChance(0), "0%")
		H.igual(Prob.TextoChance(-0.5), "0%")
		H.igual(Prob.TextoChance(0 / 0), "0%")
		H.igual(Prob.TextoChance(math.huge), "0%")
		H.igual(Prob.TextoChance(nil), "0%")
		H.igual(Prob.TextoChance(2), "100%")
	end)

	H.teste("ProbabilidadesOvo: todo ovo soma 100% e mantém os 4 pets", function()
		for chave, ovo in pairs(Config.Ovos) do
			local linhas = Prob.LinhasChance(ovo)
			H.igual(#linhas, 4, "ovo " .. tostring(chave) .. " com 4 pets")
			local soma = 0
			local ordem = 0
			local pesos: { [string]: number } =
				{ Comum = 1, Incomum = 2, Raro = 3, Epico = 4, Lendario = 5, Mitico = 6, Cosmico = 7 }
			for _, linha in ipairs(linhas) do
				soma += linha.Chance
				local peso = pesos[linha.Raridade] or 99
				H.verdadeiro(peso >= ordem, "ordem de raridade crescente")
				ordem = peso
				H.verdadeiro(string.find(linha.Texto, "%%") ~= nil, "texto termina em %")
				H.igual(linha.Texto, Prob.TextoChance(linha.Chance))
			end
			H.aproximado(soma, 1, 0.000001)
		end
	end)

	H.teste("ProbabilidadesOvo: nome bonito e linha por pet", function()
		H.igual(Prob.NomeExibicao("Dragao Prismatico"), "Dragão Prismático")
		H.igual(Prob.NomeExibicao("Fenix de Quartzo"), "Fênix de Quartzo")
		H.igual(Prob.NomeExibicao("Tita Ancestral"), "Titã Ancestral")
		H.igual(Prob.NomeExibicao("Golem de Rocha"), "Golem de Rocha")
		H.igual(Prob.TextoLinha({ Nome = "Tita Ancestral", Chance = 0.02 }), "Titã Ancestral 2%")
		H.igual(Prob.TextoLinha({ Nome = "Cristalito", Chance = 0.125 }), "Cristalito 12.5%")
		H.igual(Prob.TextoLinha(nil), " 0%")

		local pedra = Prob.LinhasChance(Config.Ovos.Pedra)
		H.igual(pedra[1].Nome, "Golem de Rocha")
		H.igual(pedra[1].Texto, "65%")
		H.igual(pedra[4].Nome, "Tita Ancestral")
		H.igual(pedra[4].Texto, "2%")
		H.igual(#Prob.LinhasChance(nil), 0)
		H.igual(#Prob.PetsOrdenados({ Pets = nil }), 0)
	end)
end
