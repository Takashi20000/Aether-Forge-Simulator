--!strict
-- Testes da Fase 5 (v265): meteoro, combo, gate do Éter, venda e alinhamento de pets.
return function(H: any)
	local Config = H.carregar("GameConfig")
	local Economy = H.carregar("Economy")

	H.teste("Economy.PoderMeteoro/RecompensaMeteoro: tier 1..3 sem inflar pelo Poder cru", function()
		H.igual(Economy.PoderMeteoro(1), 1)
		H.igual(Economy.PoderMeteoro(2), 2)
		H.igual(Economy.PoderMeteoro(3), 3)
		H.igual(Economy.PoderMeteoro(4), 3)
		H.igual(Economy.PoderMeteoro(5), 3)
		H.igual(Economy.PoderMeteoro(0), 1)
		H.igual(Economy.PoderMeteoro(-9), 1)
		H.igual(Economy.PoderMeteoro(0 / 0), 1)
		H.igual(Economy.PoderMeteoro(math.huge), 1)

		local t1 = Economy.RecompensaMeteoro(1, 1)
		H.igual(t1.Poder, 1)
		H.igual(t1.Fragmentos, 25)
		H.igual(t1.Ouro, 500)
		H.igual(t1.Gemas, 2)
		H.igual(t1.XP, 50)
		-- T5 usa o mesmo teto do T3 e não multiplica pelo Poder cru (240).
		local t5 = Economy.RecompensaMeteoro(5, 2)
		local t3 = Economy.RecompensaMeteoro(3, 2)
		H.igual(t5.Ouro, t3.Ouro)
		H.igual(t5.Fragmentos, t3.Fragmentos)
		H.igual(t3.Ouro, 3000)
		H.igual(t3.Fragmentos, 150)
		H.igual(t3.Gemas, 4)
		H.igual(t3.XP, 300)
		-- Monotonia em tier e zona; entradas inválidas não geram NaN.
		for tier = 1, 5 do
			local a = Economy.RecompensaMeteoro(tier, 1)
			local b = Economy.RecompensaMeteoro(tier, 2)
			H.verdadeiro(b.Ouro >= a.Ouro and b.Fragmentos >= a.Fragmentos, "monotonia por zona")
			H.verdadeiro(a.Ouro >= 500 and a.Ouro <= 3000, "faixa de ouro")
			H.verdadeiro(a.Ouro == a.Ouro and a.Fragmentos == a.Fragmentos, "finito")
		end
		local inv = Economy.RecompensaMeteoro(0 / 0, 0 / 0)
		H.igual(inv.Poder, 1)
		H.igual(inv.Ouro, 500)
		H.igual(inv.Fragmentos, 25)
		local neg = Economy.RecompensaMeteoro(3, -50)
		H.igual(neg.Ouro, 1500)
	end)

	H.teste("Economy.AvancarCombo/BonusMarcoCombo: marco só quando o combo avança", function()
		H.igual(Economy.AvancarCombo(0, false, 10), 1)
		H.igual(Economy.AvancarCombo(0, true, 10), 1)
		H.igual(Economy.AvancarCombo(1, true, 10), 2)
		H.igual(Economy.AvancarCombo(9, true, 10), 10)
		H.igual(Economy.AvancarCombo(10, true, 10), 10)
		H.igual(Economy.AvancarCombo(10, false, 10), 1)
		H.igual(Economy.AvancarCombo(0 / 0, true, 10), 1)
		H.igual(Economy.AvancarCombo(5, true, 0 / 0), 6)

		-- Marco 10 paga 3 × zona UMA vez (9 -> 10); estourar o teto (10 -> 10) não paga.
		H.igual(Economy.BonusMarcoCombo(9, 10, 1), 3)
		H.igual(Economy.BonusMarcoCombo(9, 10, 3), 9)
		H.igual(Economy.BonusMarcoCombo(10, 10, 3), 0)
		H.igual(Economy.BonusMarcoCombo(8, 9, 3), 0)
		H.igual(Economy.BonusMarcoCombo(0, 1, 3), 0)
		-- 25 e 50 continuam tabelados (para quando o combo máximo crescer).
		H.igual(Economy.BonusMarcoCombo(24, 25, 2), 16)
		H.igual(Economy.BonusMarcoCombo(49, 50, 1), 20)
		-- Entradas inválidas não vazam NaN nem prêmio.
		H.igual(Economy.BonusMarcoCombo(0 / 0, 10, 0 / 0), 3)
		H.igual(Economy.BonusMarcoCombo(10, 0 / 0, 3), 0)
		H.igual(Economy.BonusMarcoCombo(9, 10, -5), 3)

		-- Sequência real de 12 golpes no teto: só o 10º pagaria.
		local combo = 0
		local pagos = 0
		for _ = 1, 12 do
			local novo = Economy.AvancarCombo(combo, true, Config.Combo.Maximo)
			local bonus = Economy.BonusMarcoCombo(combo, novo, 3)
			if bonus > 0 then
				pagos += 1
				H.igual(bonus, 9)
			end
			combo = novo
		end
		H.igual(pagos, 1)
		H.igual(combo, Config.Combo.Maximo)
	end)

	H.teste("Economy.PodeQuebrarAlvo: Éter respeita RequiredTier 3; cristal normal segue tabela", function()
		local eterTier = Config.Eter.RequiredTier
		H.igual(eterTier, 3)
		H.igual(Economy.PodeQuebrarAlvo(1, 2, "Lendario", true, eterTier), false)
		H.igual(Economy.PodeQuebrarAlvo(2, 2, "Lendario", true, eterTier), false)
		H.igual(Economy.PodeQuebrarAlvo(3, 2, "Lendario", true, eterTier), true)
		H.igual(Economy.PodeQuebrarAlvo(5, 2, "Lendario", true, eterTier), true)
		H.igual(Economy.PodeQuebrarAlvo(3, 2, "Lendario", true, nil), true)
		H.igual(Economy.PodeQuebrarAlvo(2, 2, "Lendario", true, 0 / 0), false)
		-- Cristal lendário normal na Zona 2 continua exigindo Tier 4 (tabela por raridade).
		H.igual(Economy.PodeQuebrarAlvo(3, 2, "Lendario", false, 4), false)
		H.igual(Economy.PodeQuebrarAlvo(4, 2, "Lendario", false, 4), true)
		H.igual(Economy.PodeQuebrarAlvo(1, 1, "Comum", false, 1), true)
		H.igual(Economy.PodeQuebrarAlvo(0, 0, "Comum", false, nil), true)
		H.igual(Economy.PodeQuebrarAlvo(0 / 0, 1, "Comum", false, nil), true)
		H.igual(Economy.PodeQuebrarAlvo(2, 3, "Lendario", false, 5), false)
	end)

	H.teste("Economy.OuroVenda: aplica passe/forja/extra e sanitiza entradas", function()
		local esperado = math.floor(1000 * 2 * 1.25 * 3.45 * 1.5)
		H.igual(Economy.OuroVenda(1000, 2, 1.25, 3.45, 1.5), esperado)
		H.igual(Economy.OuroVenda(1000, 2, 1, 1, 1), 2000)
		H.igual(Economy.OuroVenda(0, 2, 1, 1, 1), 0)
		H.igual(Economy.OuroVenda(-100, 2, 1, 1, 1), 0)
		-- Sem passe (1) o resultado é o das regras antigas; com passe ×3,45 cresce igual.
		H.igual(Economy.OuroVenda(500, 1.5, 1.25, 1, 1), math.floor(500 * 1.5 * 1.25))
		H.igual(Economy.OuroVenda(500, 1.5, 1.25, 3.45, 1), math.floor(500 * 1.5 * 1.25 * 3.45))
		-- Inválidos caem em piso seguro (nunca NaN/zero silencioso).
		local nan = Economy.OuroVenda(0 / 0, 0 / 0, 0 / 0, 0 / 0, 0 / 0)
		H.igual(nan, 0)
		local fallback = Economy.OuroVenda(100, -1, 0, -3, -2)
		H.igual(fallback, 100)
		H.verdadeiro(Economy.OuroVenda(9e15, 1e6, 100, 100, 100) <= 9e15, "teto do save")
	end)

	H.teste("GameConfig: todo pet tem Ouro dentro da faixa da raridade (exibido = aplicado)", function()
		local total = 0
		local function conferir(pet: any, origem: string)
			total += 1
			local faixa = Config.Raridades[pet.Raridade]
			H.verdadeiro(faixa ~= nil, "raridade conhecida " .. tostring(pet.Raridade))
			if faixa then
				H.verdadeiro(
					pet.Ouro >= faixa.Min - 1e-9 and pet.Ouro <= faixa.Max + 1e-9,
					pet.Nome .. " (" .. origem .. ") fora da faixa: " .. pet.Ouro
				)
			end
			H.igual(Economy.MultiplicadorPet(pet), pet.Ouro)
			H.verdadeiro(Economy.Pet(pet.Nome) ~= nil, "pet registrado " .. pet.Nome)
		end
		for ovoChave, ovo in pairs(Config.Ovos) do
			local soma = 0
			for _, pet in ipairs(ovo.Pets) do
				soma += pet.Chance
				conferir(pet, ovoChave)
			end
			H.aproximado(soma, 1, 1e-6, "soma 100% " .. ovoChave)
		end
		conferir(Config.PetExclusivo, "PetExclusivo")
		H.verdadeiro(total >= 13, "todos os pets conferidos")
		H.igual(#Config.Combo.Marcos, 3)
		H.igual(Config.Combo.Marcos[1].Combo, 10)
		H.igual(Config.Combo.Marcos[1].Bonus, 3)
	end)
end
