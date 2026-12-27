--!strict
-- Testes puros das regras compartilhadas e dos serviços sem Roblox ao vivo.
return function(H: any)
	local Config = H.carregar("GameConfig")
	local Economy = H.carregar("Economy")
	local Moedas = H.carregar("MonetizationConfig")
	local Roleta = H.carregar("RoletaService")
	local RoletaCfg = H.carregar("RoletaConfig")
	local Rebirth = H.carregar("RebirthService")
	local Boost = H.carregar("BoostService")

	H.teste("calcularOuroPacote: bordas e teto de Rebirth", function()
		local pacote = Moedas.PacotesMoeda[1]
		local base = pacote.baseOuro
		local max = Config.Rebirth.MaxRebirths
		local bonus = Config.Rebirth.BonusPorRebirth
		H.igual(Moedas.calcularOuroPacote(pacote, -1), base)
		H.igual(Moedas.calcularOuroPacote(pacote, 0), base)
		H.igual(Moedas.calcularOuroPacote(pacote, 1.9), math.floor(base * (1 + 1 * bonus)))
		H.igual(Moedas.calcularOuroPacote(pacote, 2), math.floor(base * (1 + 2 * bonus)))
		H.igual(Moedas.calcularOuroPacote(pacote, 5), math.floor(base * (1 + 5 * bonus)))
		H.igual(Moedas.calcularOuroPacote(pacote, 10), math.floor(base * (1 + 10 * bonus)))
		H.igual(Moedas.calcularOuroPacote(pacote, max), math.floor(base * (1 + max * bonus)))
		H.igual(Moedas.calcularOuroPacote(pacote, max + 1), Moedas.calcularOuroPacote(pacote, max))
		H.igual(Moedas.calcularOuroPacote(pacote, 0 / 0), base)
		H.igual(Moedas.calcularOuroPacote(pacote, nil :: any), base)
		H.igual(Moedas.calcularOuroPacote(pacote, math.huge), base)
		H.igual(Moedas.calcularOuroPacote(pacote, -math.huge), base)
		H.igual(Moedas.calcularOuroPacote(pacote, "5" :: any), base)
		H.igual(Moedas.calcularOuroPacote(nil :: any, 5), 0)
		H.igual(Moedas.calcularOuroPacote({ baseOuro = 0 / 0 } :: any, 5), 0)
		H.igual(Moedas.calcularOuroPacote({ baseOuro = math.huge } :: any, 5), 0)
		H.igual(Moedas.calcularOuroPacote({ baseOuro = -50 } :: any, 5), 0)
		H.igual(Moedas.calcularOuroPacote({ baseOuro = 1 } :: any, 1), 1)
		-- Sem empilhamento: R0 recebe exatamente a base e R30 usa só o bônus de Rebirth.
		H.igual(Moedas.calcularOuroPacote(pacote, 0), base)
		H.verdadeiro(Moedas.calcularOuroPacote(pacote, max) == base * (1 + max * bonus), "fórmula pura")
	end)

	H.teste("catálogo: 6 pacotes EM BREVE, 11 Game Passes e destaques", function()
		H.igual(#Moedas.PacotesMoeda, 6)
		local destaques: { [string]: string } = {}
		for _, pacote in ipairs(Moedas.PacotesMoeda) do
			H.igual(pacote.developerProductId, 0, "id produto " .. pacote.id)
			H.igual(pacote.ativo, false, "ativo " .. pacote.id)
			H.verdadeiro(pacote.baseOuro > 0 and pacote.robuxRef > 0, "valores " .. pacote.id)
			if type(pacote.destaque) == "string" and pacote.destaque ~= "" then
				destaques[pacote.id] = pacote.destaque
			end
		end
		H.igual(destaques.moedas_6, "MELHOR VALOR")
		H.igual(destaques.moedas_3, "POPULAR")
		H.igual(#Moedas.GamePasses, 11)
		H.igual(Moedas.PorChave.PassoVeloz.Nome, "Botas Aladas")
		local chaves: { [string]: boolean } = {}
		for _, passe in ipairs(Moedas.GamePasses) do
			H.verdadeiro(chaves[passe.Chave] == nil, "chave duplicada " .. passe.Chave)
			chaves[passe.Chave] = true
			H.verdadeiro(passe.GamePassId > 0, "GamePassId " .. passe.Chave)
			H.verdadeiro(Moedas.PorChave[passe.Chave] == passe, "PorChave " .. passe.Chave)
		end
	end)

	H.teste("Economy.SanitizeNumber e formatos seguros", function()
		local Sanitize = Economy.SanitizeNumber
		H.igual(Sanitize(0 / 0), 0)
		H.igual(Sanitize(math.huge), 0)
		H.igual(Sanitize(-math.huge), 0)
		H.igual(Sanitize(-1), 0)
		H.igual(Sanitize("x" :: any), 0)
		H.igual(Sanitize(nil :: any), 0)
		H.igual(Sanitize(50, 10), 10)
		H.igual(Sanitize(50), 50)
		H.igual(Sanitize(50, -5), 50)
		H.igual(Sanitize(50, 0 / 0), 50)
		H.igual(Sanitize(2 ^ 60), Config.LimiteGlobal)
		H.verdadeiro(string.find(Economy.FormatarRobux(25), "Robux") ~= nil, "rótulo Robux")
		H.igual(string.find(Economy.FormatarRobux(25), "R%$"), nil, "sem R$ ambíguo")
		H.igual(Economy.FormatarRobux(-5), "0 Robux")
		H.verdadeiro(string.find(Economy.Formatar(0 / 0), "nan") == nil, "sem NaN exibido")
		H.verdadeiro(string.find(Economy.Formatar(math.huge), "inf") == nil, "sem inf exibido")
	end)

	H.teste("Economy: XP, patente, fusão e sanitização de estágios", function()
		H.igual(Economy.XpNecessario(0), 100)
		H.igual(Economy.XpNecessario(0 / 0), 100)
		H.verdadeiro(Economy.XpNecessario(1000) == Economy.XpNecessario(1000), "finito")
		H.igual(Economy.Patente(0 / 0), "Aprendiz")
		H.igual(Economy.Patente(10), "Mestre Etéreo")
		for _, estagio in ipairs(Config.Fusao.Estagios) do
			H.verdadeiro(Economy.EstagioValido(estagio), "estágio válido " .. estagio)
		end
		H.igual(Economy.EstagioValido("Hack"), false)
		H.igual(Economy.EstagioValido(nil :: any), false)
		H.igual(Economy.EstagioValido(2 :: any), false)
		H.igual(Economy.MultiplicadorEstagio("Normal"), 1)
		H.igual(Economy.MultiplicadorEstagio("Dourado"), 1.65)
		H.igual(Economy.MultiplicadorEstagio("Etereo"), 2.5)
		H.igual(Economy.MultiplicadorEstagio("Hack"), 1)
		H.igual(Economy.MultiplicadorEstagio(nil :: any), 1)
		H.igual(Economy.ProximoEstagio("Normal"), "Dourado")
		H.igual(Economy.ProximoEstagio("Dourado"), "Etereo")
		H.igual(Economy.ProximoEstagio("Etereo"), nil)
		H.igual(Economy.ProximoEstagio("Hack"), nil)
		H.igual(Economy.ProximoEstagio(nil :: any), nil)
		H.igual(Economy.ChavePet("Cometa", "Dourado"), "Cometa|Dourado")
		local nome, estagio = Economy.SepararChave("Cometa|Dourado")
		H.igual(nome, "Cometa")
		H.igual(estagio, "Dourado")
		local nome2, estagio2 = Economy.SepararChave("Cometa")
		H.igual(nome2, "Cometa")
		H.igual(estagio2, "Normal")
	end)

	H.teste("Economy: custos, capacidade, slots e multiplicadores finitos", function()
		H.igual(Economy.CustoUpgrade("Inexistente", 0), math.huge)
		H.igual(Economy.CustoUpgrade("Mochila", 0), 200)
		H.igual(Economy.CustoUpgrade("Mochila", 0 / 0), 200)
		H.igual(Economy.CustoUpgrade("Mochila", -1), 200)
		H.igual(Economy.CustoUpgrade("Mochila", 1), math.floor(200 * 1.85))
		H.igual(Economy.CustoUpgrade("Mochila", 20), math.huge)
		H.igual(Economy.CustoUpgrade("Mochila", math.huge), math.huge)
		H.igual(Economy.CustoRebirth(0), 10000)
		H.igual(Economy.CustoRebirth(1), 30000)
		H.igual(Economy.CustoRebirth(0 / 0), 10000)
		H.igual(Economy.CustoRebirth(31), Economy.CustoRebirth(30))
		local req0 = Economy.RequisitosRebirth(0)
		local reqNaN = Economy.RequisitosRebirth(0 / 0)
		local reqMax = Economy.RequisitosRebirth(Config.Rebirth.MaxRebirths)
		H.igual(Economy.RequisitosRebirth(0 / 0).Nivel, req0.Nivel)
		H.igual(Economy.RequisitosRebirth(0 / 0).Ouro, req0.Ouro)
		H.igual(Economy.RequisitosRebirth(99).Nivel, reqMax.Nivel)
		H.igual(Economy.RequisitosRebirth(99).Ouro, reqMax.Ouro)
		H.igual(Economy.RecompensasRebirth(0).Gemas, 10)
		H.igual(Economy.RecompensasRebirth(0).Mult, 1.5)
		local rec0 = Economy.RecompensasRebirth(0)
		local recNaN = Economy.RecompensasRebirth(0 / 0)
		H.igual(recNaN.Gemas, rec0.Gemas)
		H.igual(recNaN.Mult, rec0.Mult)
		H.igual(reqNaN.Nivel, req0.Nivel)
		H.igual(Economy.Capacidade({ Upgrades = { Inventario = 0 / 0 } }), Config.INVENTARIO_BASE)
		H.igual(Economy.Capacidade({ Upgrades = { Inventario = 2 } }), Config.INVENTARIO_BASE + 10)
		H.igual(Economy.Capacidade({ Upgrades = { Inventario = 999 } }), Config.MAX_PET_INVENTORY)
		H.igual(Economy.SlotsEquipados({ Upgrades = { SlotPet = 0 / 0 } }), Config.SlotsPetBase)
		H.igual(Economy.SlotsEquipados({ Upgrades = { SlotPet = 1 } }, 2), Config.SlotsPetBase + 3)
		local multOuro, multXp = Economy.Multiplicadores(1, {}, 0)
		H.igual(multOuro, 1)
		H.igual(multXp, 1)
		local oNa, xNaN = Economy.Multiplicadores(0 / 0, {} :: any, 0 / 0)
		H.verdadeiro(oNa == oNa and xNaN == xNaN, "multiplicadores finitos")
		H.verdadeiro(oNa >= 1 and xNaN >= 1, "piso 1")
		local semPetOuro, semPetXp = Economy.Multiplicadores(5, { "Lixo|Hack" }, 2)
		local baseOuro, baseXp = Economy.Multiplicadores(5, {}, 2)
		H.igual(semPetOuro, baseOuro)
		H.igual(semPetXp, baseXp)
		local comPetOuro = Economy.Multiplicadores(5, { "Dragao Prismatico|Dourado" }, 2)
		H.verdadeiro(comPetOuro > baseOuro, "pet aumenta ouro")
	end)

	H.teste("Economy: curva Hibrida de Rebirth R1-R30, fonte unica e recompensas", function()
		-- Config atual (Hibrido v265): C1=3,0 ate n=10; C2=1,8 depois; b=0,50.
		H.igual(Config.Rebirth.NivelPorRebirth, 5)
		H.igual(Config.Rebirth.CrescimentoCusto, 3.0)
		H.igual(Config.Rebirth.CrescimentoCustoFinal, 1.8)
		H.igual(Config.Rebirth.MarcoCrescimento, 10)
		H.igual(Config.Rebirth.GemasPorRebirth, 5)
		local esperados: { [number]: number } = {
			[0] = 10000,
			[1] = 30000,
			[10] = 590490000,
			[11] = 1062882000,
			[14] = 6198727824,
			[29] = 41820588907887,
			[30] = 75277060034197,
		}
		for n, esperado in pairs(esperados) do
			H.igual(Economy.CustoRebirth(n), esperado, "custo R" .. n)
		end
		H.igual(Economy.CustoRebirth(0 / 0), 10000)
		H.igual(Economy.CustoRebirth(math.huge), 10000)
		H.igual(Economy.CustoRebirth(-math.huge), 10000)
		H.igual(Economy.CustoRebirth(-1), 10000)
		H.igual(Economy.CustoRebirth(31), Economy.CustoRebirth(30))
		H.igual(Economy.CustoRebirth(99), Economy.CustoRebirth(30))

		-- Curva R1-R30: sempre cresce, taxa 3,0 ate R10 e 1,8 depois, sem saturar o teto 9e15.
		for n = 1, Config.Rebirth.MaxRebirths do
			local custo = Economy.CustoRebirth(n)
			local anterior = Economy.CustoRebirth(n - 1)
			H.verdadeiro(custo == custo and custo < math.huge, "custo finito R" .. n)
			H.verdadeiro(custo > anterior, "curva monotona R" .. n)
			H.igual(math.floor(custo), custo, "custo inteiro R" .. n)
			H.verdadeiro(custo <= 9e15, "dentro do teto R" .. n)
			local taxa = if n <= Config.Rebirth.MarcoCrescimento
				then Config.Rebirth.CrescimentoCusto
				else Config.Rebirth.CrescimentoCustoFinal
			H.aproximado(custo / anterior, taxa, 1e-6, "taxa R" .. n)
		end
		H.verdadeiro(Economy.CustoRebirth(30) < 9e15, "R30 abaixo do teto (sem empilhamento)")

		-- Fonte unica: requisitos usam o mesmo custo/nivel e recompensas leem a config.
		for _, n in ipairs({ 0, 1, 10, 11, 15, 29, 30 }) do
			local req = Economy.RequisitosRebirth(n)
			H.igual(req.Ouro, Economy.CustoRebirth(n), "requisito Ouro R" .. n)
			H.igual(req.Nivel, Config.Rebirth.Nivel + n * Config.Rebirth.NivelPorRebirth, "requisito Nivel R" .. n)
			local rec = Economy.RecompensasRebirth(n)
			H.igual(rec.Mult, 1 + (n + 1) * Config.Rebirth.BonusPorRebirth, "recompensa Mult R" .. n)
			H.igual(rec.Gemas, Config.Rebirth.Gemas + n * Config.Rebirth.GemasPorRebirth, "recompensa Gemas R" .. n)
			H.igual(rec.Ganho, Config.Rebirth.BonusPorRebirth, "recompensa Ganho R" .. n)
		end
		H.igual(Economy.RecompensasRebirth(0).Mult, 1.5)
		H.igual(Economy.RecompensasRebirth(0).Gemas, 10)
		H.igual(Economy.RecompensasRebirth(0).Ganho, 0.5)
		H.igual(Economy.RequisitosRebirth(0 / 0).Ouro, Economy.CustoRebirth(0))
		H.igual(Economy.RequisitosRebirth(99).Nivel, Economy.RequisitosRebirth(30).Nivel)
	end)

	H.teste("Economy: ovos somam 100% e sorteio devolve pet do ovo", function()
		local totalOvos = 0
		for chave, ovo in pairs(Config.Ovos) do
			totalOvos += 1
			local soma = 0
			for _, pet in ipairs(ovo.Pets) do
				H.verdadeiro(type(pet.Chance) == "number" and pet.Chance > 0, "chance positiva " .. chave)
				soma += pet.Chance
				H.verdadeiro(Economy.Pet(pet.Nome) ~= nil, "pet registrado " .. pet.Nome)
			end
			H.aproximado(soma, 1.0, 1e-6, "soma das chances do ovo " .. chave)
			for _ = 1, 25 do
				local sorteado = Economy.RolarPet(chave, false)
				H.verdadeiro(sorteado ~= nil and sorteado.Nome ~= nil, "sorteio " .. chave)
				local encontrado = false
				for _, pet in ipairs(ovo.Pets) do
					if pet.Nome == sorteado.Nome then
						encontrado = true
						break
					end
				end
				H.verdadeiro(encontrado, "pet sorteado pertence ao ovo " .. chave)
			end
			local sorteadoSorte = Economy.RolarPet(chave, true)
			H.verdadeiro(sorteadoSorte ~= nil, "sorte com Runa " .. chave)
		end
		H.verdadeiro(totalOvos >= 3, "ovos configurados")
		H.igual(Economy.RolarPet("OvoInexistente"), nil)
		local exclusivo = Economy.Pet(Config.PetExclusivo.Nome)
		H.verdadeiro(exclusivo ~= nil and exclusivo.Nome == Config.PetExclusivo.Nome, "pet exclusivo")
	end)

	H.teste("Roleta: pesos somam 100 e ouro por zona é sanitizado", function()
		H.igual(Roleta.TotalPeso(), 100)
		H.igual(#RoletaCfg.Fatias, 8)
		for _, fatia in ipairs(RoletaCfg.Fatias) do
			H.verdadeiro(fatia.Peso > 0, "peso positivo " .. fatia.Id)
		end
		H.igual(Roleta.OuroDaZona(750, 1), 750)
		H.igual(Roleta.OuroDaZona(750, 2), 1500)
		H.igual(Roleta.OuroDaZona(750, 3), 3000)
		H.igual(Roleta.OuroDaZona(750, 99), 3000)
		H.igual(Roleta.OuroDaZona(750, 0), 750)
		H.igual(Roleta.OuroDaZona(750, -3), 750)
		H.igual(Roleta.OuroDaZona(750, 0 / 0), 750)
		H.igual(Roleta.OuroDaZona(750, math.huge), 750)
		H.igual(Roleta.OuroDaZona(750, -math.huge), 750)
		H.igual(Roleta.OuroDaZona(0 / 0, 2), 0)
		H.igual(Roleta.OuroDaZona(-50, 2), 0)
		H.igual(Roleta.OuroDaZona(math.huge, 2), 0)
		H.igual(Roleta.OuroDaZona("750" :: any, 2), 0)
		for _ = 1, 200 do
			local indice = Roleta.Sortear()
			H.verdadeiro(indice >= 1 and indice <= 8, "índice da roleta " .. indice)
		end
		H.verdadeiro(Roleta.PrecoPorGiros(1) ~= nil, "preço 1 giro")
		H.verdadeiro(Roleta.PrecoPorGiros(10) ~= nil, "preço 10 giros")
		H.igual(Roleta.PrecoPorGiros(2), nil)
	end)

	H.teste("RebirthService: requisitos, reset e preservação", function()
		local reqRebirth = Rebirth.Requisitos(0)
		local reqEconomy = Economy.RequisitosRebirth(0)
		H.igual(reqRebirth.Nivel, reqEconomy.Nivel)
		H.igual(reqRebirth.Ouro, reqEconomy.Ouro)
		local bloqueadoNivel = { Nivel = 9, Ouro = 10000, Rebirths = 0 }
		local okNivel, motivoNivel = Rebirth.PodeExecutar(bloqueadoNivel)
		H.igual(okNivel, false)
		H.igual(motivoNivel, "Nivel")
		local okOuro, motivoOuro = Rebirth.PodeExecutar({ Nivel = 10, Ouro = 9999, Rebirths = 0 })
		H.igual(okOuro, false)
		H.igual(motivoOuro, "Ouro")
		local okMax, motivoMax = Rebirth.PodeExecutar({
			Nivel = 1000,
			Ouro = 1e15,
			Rebirths = Config.Rebirth.MaxRebirths,
		})
		H.igual(okMax, false)
		H.igual(motivoMax, "Nivel")
		local okTipo = Rebirth.PodeExecutar("x" :: any)
		H.igual(okTipo, false)

		local pets = { p1 = { Nome = "Cometa", Estagio = "Normal" } }
		local upgrades = { Mochila = 2, Inventario = 1, Velocidade = 3, SlotPet = 1 }
		local perfil = {
			Nivel = 10,
			Ouro = 10000,
			XP = 123,
			Fragmentos = 55,
			GearTier = 2,
			ZonaDesbloqueada = 2,
			Rebirths = 0,
			Gemas = 5,
			Upgrades = upgrades,
			Pets = pets,
		}
		local ok, resumo = Rebirth.Executar(perfil)
		H.verdadeiro(ok and resumo ~= nil, "executou rebirth")
		if resumo then
			H.igual(resumo.Rebirths, 1)
			H.igual(resumo.Gemas, 15)
			H.igual(resumo.Mult, 1.5)
		end
		H.igual(perfil.Nivel, 1)
		H.igual(perfil.Ouro, 0)
		H.igual(perfil.XP, 0)
		H.igual(perfil.Fragmentos, 0)
		H.igual(perfil.GearTier, 1)
		H.igual(perfil.Rebirths, 1)
		H.igual(perfil.Gemas, 15)
		H.igual(perfil.Pets, pets)
		H.igual(perfil.Upgrades, upgrades)
		local negado, resumoNegado = Rebirth.Executar({ Nivel = 1, Ouro = 0, Rebirths = 0 })
		H.igual(negado, false)
		H.igual(resumoNegado, nil)
	end)

	H.teste("BoostService: compra no teto não debita gemas e ativação consome frasco", function()
		local d = { Gemas = 100, BoostInventory = {}, ActiveBoosts = {} }
		local ok, _ = Boost.Comprar(d, "dano_15")
		H.igual(ok, true)
		H.igual(d.Gemas, 93)
		H.igual(d.BoostInventory.dano_15, 1)
		local okInvalido, _ = Boost.Comprar(d, "nao_existe")
		H.igual(okInvalido, false)
		H.igual(d.Gemas, 93)

		local cheio = { Gemas = 100, BoostInventory = { dano_15 = 99 }, ActiveBoosts = {} }
		local okCheio, msgCheio = Boost.Comprar(cheio, "dano_15")
		H.igual(okCheio, false)
		H.igual(msgCheio, "Limite de frascos atingido (99)")
		H.igual(cheio.Gemas, 100)
		H.igual(cheio.BoostInventory.dano_15, 99)

		local semGemas = { Gemas = 3, BoostInventory = {}, ActiveBoosts = {} }
		local okSemGemas, _ = Boost.Comprar(semGemas, "dano_15")
		H.igual(okSemGemas, false)
		H.igual(semGemas.Gemas, 3)
		H.igual(semGemas.BoostInventory.dano_15, nil)

		local okAtivar, _ = Boost.Ativar(d, "dano_15")
		H.igual(okAtivar, true)
		H.igual(d.BoostInventory.dano_15, nil)
		H.verdadeiro(d.ActiveBoosts.Dano ~= nil, "boost ativo")
		H.igual(d.ActiveBoosts.Dano.Multiplier, 0.5)
		H.verdadeiro(d.ActiveBoosts.Dano.ExpiresAt > os.time(), "expira no futuro")
		local okSemFrasco, _ = Boost.Ativar(d, "dano_15")
		H.igual(okSemFrasco, false)

		local agora = os.time()
		local sujo = {
			Gemas = 0,
			BoostInventory = { dano_15 = -3, hack = 5, dano_30 = 2.9 },
			ActiveBoosts = {
				Dano = { Multiplier = 999, ExpiresAt = agora + 999999 },
				Hack = { Multiplier = 1, ExpiresAt = agora + 10 },
				Ouro = { Multiplier = 0 / 0, ExpiresAt = agora + 10 },
			},
		}
		Boost.Normalizar(sujo)
		H.igual(sujo.BoostInventory.dano_15, 0)
		H.igual(sujo.BoostInventory.dano_30, 2)
		H.igual(sujo.BoostInventory.hack, nil)
		H.igual(sujo.ActiveBoosts.Hack, nil)
		H.igual(sujo.ActiveBoosts.Ouro, nil)
		H.igual(sujo.ActiveBoosts.Dano.Multiplier, 2.5)
		H.verdadeiro(sujo.ActiveBoosts.Dano.ExpiresAt <= agora + 7200, "duracao travada no teto")
	end)

	H.teste("Economy.IdsValidos e ContarPorChave", function()
		local pets = { p1 = { Nome = "Cometa", Estagio = "Normal" }, p2 = { Nome = "Cometa", Estagio = "Dourado" } }
		local validos = Economy.IdsValidos(pets, { "p1", "p1", "fantasma", "p2" })
		H.igual(#validos, 2)
		H.igual(validos[1], "p1")
		H.igual(validos[2], "p2")
		local contagem = Economy.ContarPorChave(pets)
		H.igual(contagem["Cometa|Normal"], 1)
		H.igual(contagem["Cometa|Dourado"], 1)
	end)
end
