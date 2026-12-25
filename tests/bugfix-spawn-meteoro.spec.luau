--!strict
-- Testes dos bugfixes: velocidade pura/idempotente, reconciliacao de pets e validador de mineracao.
return function(H: any)
	local PlayerStats = H.carregar("PlayerStats")
	local Economy = H.carregar("Economy")
	local ValidacaoMineracao = H.carregar("ValidacaoMineracao")

	local function estadoBase(sobrescritas: { [string]: any }?): any
		local estado: any = {
			TemPerfil = true,
			JogadorVivo = true,
			Ferramenta = { AetherTool = true, Tier = 2 },
			GearTier = 2,
			Distancia = 5,
			AlcanceMaximo = 15,
			AlvoAtivo = true,
			VidaAlvo = 100,
			TempoRestante = nil,
			TempoDesdeUltimo = 10,
			CooldownMinimo = 0.5,
		}
		if sobrescritas then
			for chave, valor in pairs(sobrescritas) do
				estado[chave] = valor
			end
		end
		return estado
	end

	H.teste("PlayerStats: base, upgrades, PassoVeloz e pocao sao deterministicos", function()
		H.igual(PlayerStats.WalkSpeed({ Upgrades = { Velocidade = 0 } }, 0, false), 16)
		H.igual(PlayerStats.WalkSpeed({ Upgrades = { Velocidade = 3 } }, 0, false), 22)
		H.aproximado(PlayerStats.WalkSpeed({ Upgrades = { Velocidade = 0 } }, 0, true), 20.8)
		H.aproximado(PlayerStats.WalkSpeed({ Upgrades = { Velocidade = 3 } }, 0.25, false), 27.5)
		H.aproximado(PlayerStats.WalkSpeed({ Upgrades = { Velocidade = 3 } }, 0.25, true), 35.75)
		-- Teto absoluto de 44 vale mesmo com pocao maxima e passe.
		H.igual(PlayerStats.WalkSpeed({ Upgrades = { Velocidade = 10 } }, 2.5, true), 44)
	end)

	H.teste("PlayerStats: pets e runas nao alteram a velocidade e reaplicar nao acumula", function()
		local perfil = {
			Upgrades = { Velocidade = 2 },
			Pets = { p1 = { Nome = "Golem de Rocha", Estagio = "Normal" } },
			PetsEquipados = { "p1" },
			Runas = { Velocidade = true, Sorte = true },
		}
		local semExtras = PlayerStats.WalkSpeed({ Upgrades = { Velocidade = 2 } }, 0, true)
		local comExtras = PlayerStats.WalkSpeed(perfil, 0, true)
		H.aproximado(comExtras, 26)
		-- Simula reaplicacao no reset: mesmo perfil devolve o mesmo valor, sem multiplicar de novo.
		H.aproximado(PlayerStats.WalkSpeed(perfil, 0, true), semExtras)
		H.aproximado(PlayerStats.WalkSpeed(perfil, 0, true), comExtras)
		-- Valor invalido de bonus nao contamina o calculo.
		H.igual(PlayerStats.WalkSpeed({ Upgrades = { Velocidade = 2 } }, 0 / 0, false), 20)
	end)

	H.teste("Economy: ReconciliarPetsEquipados remove orfaos e duplicados de forma idempotente", function()
		local pets = {
			a = { Nome = "Golem de Rocha", Estagio = "Normal" },
			b = { Nome = "Cristalito", Estagio = "Dourado" },
		}
		local lista = { "a", "b", "a", "fantasma", "b" }
		local primeira = Economy.ReconciliarPetsEquipados(pets, lista)
		local segunda = Economy.ReconciliarPetsEquipados(pets, primeira)
		H.igual(#primeira, 2)
		H.igual(primeira[1], "a")
		H.igual(primeira[2], "b")
		H.igual(#segunda, 2)
		H.igual(segunda[1], "a")
		H.igual(segunda[2], "b")
	end)

	H.teste("Economy: lista vazia continua vazia (respeita Desequipar Todos)", function()
		local pets = { a = { Nome = "Golem de Rocha", Estagio = "Normal" } }
		local vazio: { string } = {}
		local r1 = Economy.ReconciliarPetsEquipados(pets, vazio)
		local r2 = Economy.ReconciliarPetsEquipados(pets, r1)
		H.igual(#r1, 0)
		H.igual(#r2, 0)
	end)

	H.teste("ValidacaoMineracao: extrator valido equipado na mao aprova", function()
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase())
		H.igual(ok, true)
		H.igual(motivo, nil)
	end)

	H.teste("ValidacaoMineracao: sem ferramenta na mao rejeita", function()
		local estado = estadoBase()
		estado.Ferramenta = nil
		local ok, motivo = ValidacaoMineracao.Validar(estado)
		H.igual(ok, false)
		H.igual(motivo, "sem_extrator")
	end)

	H.teste("ValidacaoMineracao: extrator so no Backpack rejeita", function()
		local extrator = { AetherTool = true, Tier = 2 }
		-- Mao vazia + mochila com o extrator: o seletor ignora a mochila.
		local escolhida = ValidacaoMineracao.SelecionarFerramenta({}, { extrator })
		H.igual(escolhida, nil)
		local estado = estadoBase()
		estado.Ferramenta = escolhida
		local ok, motivo = ValidacaoMineracao.Validar(estado)
		H.igual(ok, false)
		H.igual(motivo, "sem_extrator")
	end)

	H.teste("ValidacaoMineracao: outra ferramenta equipada rejeita", function()
		local outra = { AetherTool = false, Tier = 2 }
		local escolhida = ValidacaoMineracao.SelecionarFerramenta({ outra }, {})
		H.igual(escolhida ~= nil, true)
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase({ Ferramenta = escolhida }))
		H.igual(ok, false)
		H.igual(motivo, "extrator_invalido")
	end)

	H.teste("ValidacaoMineracao: extrator valido no Character aprova pelo seletor", function()
		local extrator = { AetherTool = true, Tier = 2 }
		local escolhida = ValidacaoMineracao.SelecionarFerramenta({ extrator }, {})
		H.igual(escolhida ~= nil, true)
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase({ Ferramenta = escolhida }))
		H.igual(ok, true)
		H.igual(motivo, nil)
	end)

	H.teste("ValidacaoMineracao: extrator de tier diferente do perfil rejeita", function()
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase({
			Ferramenta = { AetherTool = true, Tier = 1 },
		}))
		H.igual(ok, false)
		H.igual(motivo, "extrator_invalido")
	end)

	H.teste("ValidacaoMineracao: fora do alcance rejeita", function()
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase({ Distancia = 15.1, AlcanceMaximo = 15 }))
		H.igual(ok, false)
		H.igual(motivo, "fora_alcance")
	end)

	H.teste("ValidacaoMineracao: jogador morto ou sem vida rejeita", function()
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase({ JogadorVivo = false }))
		H.igual(ok, false)
		H.igual(motivo, "jogador_morto")
	end)

	H.teste("ValidacaoMineracao: alvo com HP zero rejeita", function()
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase({ VidaAlvo = 0 }))
		H.igual(ok, false)
		H.igual(motivo, "alvo_inativo")
	end)

	H.teste("ValidacaoMineracao: meteoro/Eter expirado ou inativo rejeita", function()
		local ok1, motivo1 = ValidacaoMineracao.Validar(estadoBase({ AlvoAtivo = false }))
		H.igual(ok1, false)
		H.igual(motivo1, "alvo_inativo")
		local ok2, motivo2 = ValidacaoMineracao.Validar(estadoBase({ TempoRestante = 0 }))
		H.igual(ok2, false)
		H.igual(motivo2, "alvo_inativo")
		local ok3, motivo3 = ValidacaoMineracao.Validar(estadoBase({ TempoRestante = -1 }))
		H.igual(ok3, false)
		H.igual(motivo3, "alvo_inativo")
	end)

	H.teste("ValidacaoMineracao: Cristal de Eter dentro do tempo e no alcance aprova", function()
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase({ TempoRestante = 12, Distancia = 14 }))
		H.igual(ok, true)
		H.igual(motivo, nil)
	end)

	H.teste("ValidacaoMineracao: cooldown ativo rejeita", function()
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase({ TempoDesdeUltimo = 0.2, CooldownMinimo = 0.5 }))
		H.igual(ok, false)
		H.igual(motivo, "cooldown")
	end)

	H.teste("ValidacaoMineracao: sem perfil carregado rejeita", function()
		local ok, motivo = ValidacaoMineracao.Validar(estadoBase({ TemPerfil = false }))
		H.igual(ok, false)
		H.igual(motivo, "sem_perfil")
	end)
end
