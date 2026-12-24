--!strict
-- Testes da F7: retenção pura (streak 7 dias, coleção, próximo upgrade e FTUE 60 s).
return function(H: any)
	local R = H.carregar("Retencao")
	local Config = H.carregar("GameConfig")
	local Economy = H.carregar("Economy")

	H.teste("Retencao.ProximoEstado: primeiro dia, mesmo dia, sequência e ciclo semanal", function()
		local dia = 20000
		local s, mudou, premio = R.ProximoEstado(0, 0, dia)
		H.igual(s, 1)
		H.verdadeiro(mudou)
		H.igual(premio.Ouro, 100)
		local s2, mudou2, p2 = R.ProximoEstado(s, dia, dia)
		H.igual(s2, 1)
		H.verdadeiro(not mudou2)
		H.igual(p2, nil)
		local s3, mudou3, p3 = R.ProximoEstado(7, dia, dia + 1)
		H.igual(s3, 1)
		H.verdadeiro(mudou3)
		H.igual(p3.Ouro, 100)
		local s4, mudou4, p4 = R.ProximoEstado(2, dia, dia + 1)
		H.igual(s4, 3)
		H.verdadeiro(mudou4)
		H.igual(p4.Gemas, 3)
		local s5, mudou5, p5 = R.ProximoEstado(4, dia, dia + 3)
		H.igual(s5, 1)
		H.verdadeiro(mudou5)
		H.verdadeiro(p5 ~= nil)
		-- Relógio voltando: não paga de novo.
		local s6, mudou6, p6 = R.ProximoEstado(4, dia, dia - 1)
		H.igual(s6, 4)
		H.verdadeiro(not mudou6)
		H.igual(p6, nil)
		-- Entradas inválidas não explodem.
		local s7, mudou7 = R.ProximoEstado(0 / 0, -10, 20000)
		H.igual(s7, 1)
		H.verdadeiro(mudou7)
		H.igual(R.DescricaoPremio({ Ouro = 100 }), "+100 ouro")
		H.igual(R.DescricaoPremio({ Gemas = 3 }), "+3 gemas")
		H.igual(R.DescricaoPremio(nil), "")
	end)

	H.teste("Retencao.BonusColecao: +0,5% por pet único até 12 (+6%)", function()
		H.igual(R.BonusColecao(0), 0)
		H.aproximado(R.BonusColecao(1), 0.005)
		H.aproximado(R.BonusColecao(12), 0.06)
		H.aproximado(R.BonusColecao(99), 0.06)
		H.igual(R.BonusColecao(-3), 0)
		H.igual(R.BonusColecao(0 / 0), 0)
		H.igual(R.BonusColecao(nil), 0)
	end)

	H.teste("Retencao.ProximoUpgrade: escolhe o upgrade mais barato e trata máximo", function()
		local perfil = { Upgrades = { Mochila = 0, Velocidade = 0, SlotPet = 0, Inventario = 0 } }
		local prox = R.ProximoUpgrade(perfil)
		H.igual(prox.Maximo, false)
		H.verdadeiro(prox.Custo > 0)
		local cVel = Economy.CustoUpgrade("Velocidade", 0)
		local cMochila = Economy.CustoUpgrade("Mochila", 0)
		local cInv = Economy.CustoUpgrade("Inventario", 0)
		local cSlot = Economy.CustoUpgrade("SlotPet", 0)
		local menor = math.min(cVel, cMochila, cInv, cSlot)
		H.igual(prox.Custo, menor)
		local maximo = {
			Upgrades = {
				Mochila = Config.Upgrades.Mochila.MaxLevel,
				Velocidade = Config.Upgrades.Velocidade.MaxLevel,
				SlotPet = Config.Upgrades.SlotPet.MaxLevel,
				Inventario = Config.Upgrades.Inventario.MaxLevel,
			},
		}
		local tudo = R.ProximoUpgrade(maximo)
		H.verdadeiro(tudo.Maximo)
		H.igual(tudo.Custo, 0)
		local vazio = R.ProximoUpgrade({})
		H.verdadeiro(vazio.Custo > 0)
		H.igual(R.ProximoUpgrade(nil).Chave, "Velocidade")
	end)

	H.teste("Retencao.FTUE: passo derivado do estado e restante de 60 s", function()
		H.igual(R.DuracaoFTUE, 60)
		H.igual(R.PassoFTUE({ Fragmentos = 3 }), "Venda os fragmentos na Forja")
		H.igual(R.PassoFTUE({ Ouro = 120 }), "Abra um ovo e ganhe seu primeiro pet")
		H.igual(R.PassoFTUE({ Pets = { a = {} }, PetsEquipados = {} }), "Equipe um pet na janela Pets")
		H.igual(
			R.PassoFTUE({ Ouro = 900, Pets = { a = {} }, PetsEquipados = { "a" } }),
			"Melhore o Extrator na Bancada de Gear"
		)
		H.igual(R.PassoFTUE({ Nivel = 10 }), "Faça seu primeiro Rebirth no Altar")
		H.igual(R.PassoFTUE({}), "Extraia cristais com o Extrator")
		H.igual(R.PassoFTUE(nil), "Extraia cristais com o Extrator")
		H.igual(R.RestanteFTUE({}, 500), 60)
		H.igual(R.RestanteFTUE({ FTUEInicio = 500 }, 500), 60)
		H.igual(R.RestanteFTUE({ FTUEInicio = 500 }, 530), 30)
		H.igual(R.RestanteFTUE({ FTUEInicio = 500 }, 600), 0)
		H.igual(R.RestanteFTUE({ FTUEInicio = 500, FTUEConcluido = true }, 510), 0)
		H.igual(R.RestanteFTUE(nil, 500), 0)
		H.verdadeiro(R.PrecisaOnboarding({}))
		H.verdadeiro(R.PrecisaOnboarding({ Nivel = 1, OuroGanho = 50 }))
		H.verdadeiro(not R.PrecisaOnboarding({ Nivel = 2 }))
		H.verdadeiro(not R.PrecisaOnboarding({ Rebirths = 1 }))
		H.verdadeiro(not R.PrecisaOnboarding({ Pets = { a = {} } }))
		H.verdadeiro(not R.PrecisaOnboarding({ OuroGanho = 500 }))
		H.verdadeiro(not R.PrecisaOnboarding({ FTUEConcluido = true }))
		H.verdadeiro(not R.PrecisaOnboarding(nil))
		H.verdadeiro(not R.ConcluirFTUE({ FTUEInicio = 100 }, 120))
		H.verdadeiro(R.ConcluirFTUE({ FTUEInicio = 100 }, 160))
		H.verdadeiro(R.ConcluirFTUE({ FTUEInicio = 100 }, 999))
		H.verdadeiro(not R.ConcluirFTUE({ FTUEInicio = 0 }, 999))
		H.verdadeiro(not R.ConcluirFTUE({ FTUEInicio = 100, FTUEConcluido = true }, 999))
		H.verdadeiro(not R.ConcluirFTUE(nil, 999))
	end)
end
