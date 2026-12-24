--!strict
-- Testes da F8: validadores, rate limit por acao e AnalyticsService (fila, cota e no-op).
return function(H: any)
	local V = H.carregar("Validadores")
	local RL = H.carregar("RateLimit")
	local Core = H.carregar("AnalyticsCore")
	local Analytics = H.carregar("AnalyticsService")

	-- Validadores puros.
	H.teste("Validadores.Numero/NumeroFinito: barra NaN/inf e clampa a faixa", function()
		H.verdadeiro(V.NumeroFinito(12.5))
		H.verdadeiro(not V.NumeroFinito(0 / 0))
		H.verdadeiro(not V.NumeroFinito(math.huge))
		H.verdadeiro(not V.NumeroFinito(-math.huge))
		H.verdadeiro(not V.NumeroFinito("10"))
		H.igual(V.Numero(0 / 0, 0, 1, 0.5), 0.5)
		H.igual(V.Numero(2, 0, 1), 1)
		H.igual(V.Numero(-3, 0, 1), 0)
		H.igual(V.Numero("x", 0, 10), 0)
		H.igual(V.Numero(5, 10, 1), 5)
	end)

	H.teste("Validadores.Inteiro/Id: inteiros positivos e rejeicao de falsos ids", function()
		H.igual(V.Inteiro(3.9, 1, 5), 3)
		H.igual(V.Inteiro(99, 1, 5), 5)
		H.igual(V.Id(123456, 1, 9e15), 123456)
		H.igual(V.Id(0), nil)
		H.igual(V.Id(-5), nil)
		H.igual(V.Id(1.5), nil)
		H.igual(V.Id(0 / 0), nil)
		H.igual(V.Id(math.huge), nil)
		H.igual(V.Id("123"), nil)
		H.igual(V.Id(10, 20, 30), nil)
	end)

	H.teste("Validadores.Texto: trim, controle e limites de tamanho", function()
		H.igual(V.Texto("  Ouro  "), "Ouro")
		H.igual(V.Texto("  Ouro  ", 4), "Ouro")
		H.igual(V.Texto("Ouro", 3), nil)
		H.igual(V.Texto("a\0b\nc"), "abc")
		H.igual(V.Texto("   "), nil)
		H.igual(V.Texto(42), nil)
	end)

	H.teste("Validadores.ListaDeTextos/Tabela: corta itens invalidos e teto", function()
		H.verdadeiro(V.Tabela({}))
		H.verdadeiro(not V.Tabela("x"))
		local lista = V.ListaDeTextos({ "A", 5, " B ", "C", "D" }, 3, 8)
		H.igual(#lista, 3)
		H.igual(lista[1], "A")
		H.igual(lista[2], "B")
		H.igual(lista[3], "C")
		H.igual(V.ListaDeTextos("nao-tabela"), nil)
	end)

	H.teste("Validadores.NaWhitelist/Positivo: admin falso e valores negativos barrados", function()
		H.verdadeiro(V.NaWhitelist(111, { 111, 222 }))
		H.verdadeiro(not V.NaWhitelist(333, { 111, 222 }))
		H.verdadeiro(not V.NaWhitelist(-1, { -1, 111 }))
		H.verdadeiro(not V.NaWhitelist("111", { 111 }))
		H.verdadeiro(not V.NaWhitelist(111, "lista"))
		H.verdadeiro(V.Positivo(0.01))
		H.verdadeiro(not V.Positivo(0))
		H.verdadeiro(not V.Positivo(-1))
		H.verdadeiro(not V.Positivo(0 / 0))
	end)

	-- RateLimit por acao.
	H.teste("RateLimit: 10 acoes oficiais e mapa de eventos do cliente", function()
		local acoes = RL.Acoes()
		H.igual(#acoes, 10)
		local esperadas = {
			Admin = true,
			Buy = true,
			Claim = true,
			Code = true,
			Fuse = true,
			Hatch = true,
			Mine = true,
			Sell = true,
			Spin = true,
			Teleport = true,
		}
		for _, nome in ipairs(acoes) do
			H.verdadeiro(esperadas[nome] == true, "bucket inesperado: " .. tostring(nome))
			H.verdadeiro(RL.Limites(nome) ~= nil)
		end
		H.igual(RL.MapearEvento("Extrair"), "Mine")
		H.igual(RL.MapearEvento("Vender"), "Sell")
		H.igual(RL.MapearEvento("ComprarOvo"), "Hatch")
		H.igual(RL.MapearEvento("Fusao"), "Fuse")
		H.igual(RL.MapearEvento("Roleta"), "Spin")
		H.igual(RL.MapearEvento("Codigo"), "Code")
		H.igual(RL.MapearEvento("Presente"), "Claim")
		H.igual(RL.MapearEvento("AdminComando"), "Admin")
		H.igual(RL.MapearEvento("IrSantuarioEter"), "Teleport")
		H.igual(RL.MapearEvento("LojaAberta"), "Buy")
		H.igual(RL.MapearEvento("ComandoInventado"), nil)
		H.igual(RL.MapearEvento(123), nil)
	end)

	H.teste("RateLimit.Permitir: janela fixa, pausa apos excesso e reset", function()
		local estado = RL.CriarEstado()
		for i = 1, 4 do
			local ok, espera = RL.Permitir(estado, "Mine", 100)
			H.verdadeiro(ok, "Mine " .. i .. " deveria passar")
			H.igual(espera, 0)
		end
		local bloqueado, espera = RL.Permitir(estado, "Mine", 100.1)
		H.verdadeiro(not bloqueado)
		H.aproximado(espera, 0.5, 1e-6)
		local ainda, restante = RL.Permitir(estado, "Mine", 100.2)
		H.verdadeiro(ainda == false)
		H.verdadeiro(restante > 0)
		-- Nova janela depois de 1 s (e da pausa) libera de novo.
		local okNovo = RL.Permitir(estado, "Mine", 101.1)
		H.verdadeiro(okNovo)
		-- Acao desconhecida e tempo invalido nunca passam.
		H.verdadeiro(not RL.Permitir(estado, "Hack", 101.2))
		H.verdadeiro(not RL.Permitir(estado, "Mine", 0 / 0))
		H.verdadeiro(not RL.Permitir(estado, "Mine", math.huge))
		-- Bucket independente: Sell tem cota propria.
		H.verdadeiro(RL.Permitir(estado, "Sell", 101.2))
		H.verdadeiro(RL.Permitir(estado, "Sell", 101.3))
		H.verdadeiro(not RL.Permitir(estado, "Sell", 101.4))
	end)

	H.teste("RateLimit.Limpar: remove buckets antigos e preserva recentes", function()
		local estado = RL.CriarEstado()
		RL.Permitir(estado, "Mine", 10)
		RL.Permitir(estado, "Buy", 50)
		local removidos = RL.Limpar(estado, 51, 30)
		H.igual(removidos, 1)
		H.igual(estado.Mine, nil)
		H.verdadeiro(estado.Buy ~= nil)
		H.igual(RL.Limpar(estado, 0 / 0), 0)
	end)

	-- AnalyticsCore puro.
	H.teste("AnalyticsCore: 8 passos de onboarding e 4 passos de loja", function()
		H.igual(#Core.PassosOnboarding, 8)
		H.igual(#Core.PassosLoja, 4)
		for passo = 1, 8 do
			H.verdadeiro(Core.PassoOnboarding(passo) ~= nil)
		end
		H.igual(Core.PassoOnboarding(0), nil)
		H.igual(Core.PassoOnboarding(9), nil)
		H.igual(Core.PassoOnboarding(1.5), nil)
		H.igual(Core.PassoOnboarding("1"), nil)
		H.igual(Core.PassoLoja(4), "Comprou")
		H.igual(Core.PassoLoja(5), nil)
	end)

	H.teste("AnalyticsCore: whitelists de moeda, fluxo, transacao e evento", function()
		H.igual(Core.Moeda("Ouro"), "Ouro")
		H.igual(Core.Moeda("Gemas"), "Gemas")
		H.igual(Core.Moeda("Fragmentos"), "Fragmentos")
		H.igual(Core.Moeda("Diamante"), nil)
		H.igual(Core.Moeda(1), nil)
		H.igual(Core.Fluxo("Source"), "Source")
		H.igual(Core.Fluxo("Sink"), "Sink")
		H.igual(Core.Fluxo("Boss"), nil)
		H.igual(Core.TipoTransacao("Shop"), "Shop")
		H.igual(Core.TipoTransacao("Hack"), nil)
		H.igual(Core.EventoCustom("OvoAberto"), "OvoAberto")
		H.igual(Core.EventoCustom("EventoForaDoCatalogo"), nil)
		H.igual(Core.EventoCustom(123), nil)
	end)

	H.teste("AnalyticsCore.CamposCustom: max 3 campos validos e sanitizacao", function()
		local campos = Core.CamposCustom({
			Zona = 2,
			Raridade = "Raro",
			Ovo = "  Ovo Comum  ",
			Extra = "quarto-nao-entra",
			["chave-ruim"] = 1,
			Booleano = true,
		})
		local total = 0
		for chave, valor in pairs(campos) do
			total += 1
			H.verdadeiro(chave ~= "chave-ruim" and chave ~= "Booleano")
			H.verdadeiro(chave == "Zona" or chave == "Raridade" or chave == "Ovo" or chave == "Extra")
			if chave == "Ovo" then
				H.igual(valor, "Ovo Comum")
			end
		end
		H.igual(total, 3)
		local vazio = Core.CamposCustom("nao-tabela")
		H.igual(next(vazio), nil)
		local longos = Core.CamposCustom({ Texto = string.rep("a", 60), Num = 0 / 0 })
		H.igual(next(longos), nil)
	end)

	H.teste("AnalyticsCore: limite global oficial e cota local conservadora", function()
		H.igual(Core.LimiteGlobalPorMinuto(0), 120)
		H.igual(Core.LimiteGlobalPorMinuto(10), 320)
		H.igual(Core.LimiteGlobalPorMinuto(-5), 120)
		H.igual(Core.CotaLocalPorMinuto(0), 30)
		H.igual(Core.CotaLocalPorMinuto(10), 80)
		H.igual(Core.CotaLocalPorMinuto(100), 530)
		H.igual(Core.CotaLocalPorMinuto(100000), 600)
	end)

	H.teste("AnalyticsCore: fila respeita cota por minuto, teto e renovacao", function()
		local fila = Core.CriarFila(0, 0)
		H.igual(fila.Cota, 30)
		for i = 1, 30 do
			local ok = Core.Enfileirar(fila, { Tipo = "Custom", Nome = "SessaoIniciada", i = i }, 0)
			H.verdadeiro(ok, "item " .. i)
		end
		local ok31, motivo = Core.Enfileirar(fila, { Tipo = "Custom", Nome = "SessaoIniciada" }, 1)
		H.verdadeiro(not ok31)
		H.igual(motivo, "cota")
		H.igual(fila.Descartados, 1)
		-- Depois de 60 s a janela zera.
		local okRenovado = Core.Enfileirar(fila, { Tipo = "Custom", Nome = "SessaoIniciada" }, 61)
		H.verdadeiro(okRenovado)
		H.igual(Core.Tamanho(fila), 31)
		-- Teto absoluto de 200 itens mesmo com cota alta.
		local grande = Core.CriarFila(100000, 0)
		H.igual(grande.Cota, 600)
		for _ = 1, 200 do
			H.verdadeiro((Core.Enfileirar(grande, { Tipo = "Custom" }, 0)))
		end
		local cheio, motivoCheio = Core.Enfileirar(grande, { Tipo = "Custom" }, 0)
		H.verdadeiro(not cheio)
		H.igual(motivoCheio, "fila")
		H.igual(grande.Descartados, 1)
	end)

	H.teste("AnalyticsCore.Processar: envia em ordem, descarta falha e respeita lote", function()
		local fila = Core.CriarFila(0, 0)
		for i = 1, 5 do
			Core.Enfileirar(fila, { Tipo = "Custom", i = i }, 0)
		end
		local vistos: { number } = {}
		local enviados, falhas = Core.Processar(fila, function(evento: any): boolean
			table.insert(vistos, evento.i)
			if evento.i == 2 then
				error("falha simulada")
			end
			return evento.i ~= 4
		end, 3)
		H.igual(enviados, 2)
		H.igual(falhas, 1)
		H.igual(#vistos, 3)
		H.igual(vistos[1], 1)
		H.igual(vistos[2], 2)
		H.igual(vistos[3], 3)
		H.igual(Core.Tamanho(fila), 2)
		local enviados2, falhas2 = Core.Processar(fila, function(evento: any): boolean
			return evento.i ~= 4
		end)
		-- Item 4 falha (retorna false) e item 5 passa.
		H.igual(enviados2, 1)
		H.igual(falhas2, 1)
		H.igual(Core.Tamanho(fila), 0)
		H.igual(fila.Enviados, 3)
		H.igual(fila.Falhas, 2)
	end)

	-- Wrapper AnalyticsService: no-op em Studio.
	H.teste("AnalyticsService: no-op em Studio nao enfileira nem chama o servico", function()
		H.fakeRunService.studio = true
		H.verdadeiro(not Analytics.Ativo())
		local p = { UserId = 901, Name = "StudioTest" }
		H.verdadeiro(not Analytics.Onboarding(p, 1))
		H.verdadeiro(not Analytics.Evento(p, "SessaoIniciada"))
		H.verdadeiro(not Analytics.Economia(p, "Source", "Ouro", 10, 10, "Gameplay", "Teste"))
		H.igual(Analytics.IniciarSessaoLoja(p), nil)
		local enviados, falhas = Analytics.Processar(10)
		H.igual(enviados, 0)
		H.igual(falhas, 0)
		H.igual(#H.fakeAnalytics.chamadas, 0)
	end)

	-- Wrapper ativo com servico fake.
	H.teste("AnalyticsService: onboarding, funil de loja e economia chegam ao servico", function()
		H.fakeRunService.studio = false
		H.verdadeiro(Analytics.Ativo())
		local p = { UserId = 101, Name = "Ana" }

		H.verdadeiro(Analytics.Onboarding(p, 1))
		H.verdadeiro(not Analytics.Onboarding(p, 1), "passo repetido nao enfileira")
		H.verdadeiro(not Analytics.Onboarding(p, 9), "passo invalido")
		local sessao = Analytics.IniciarSessaoLoja(p)
		H.igual(sessao, "guid-harness-1")
		H.verdadeiro(Analytics.PassoLoja(p, 3))
		H.verdadeiro(Analytics.PassoLoja(p, 4))
		H.verdadeiro(not Analytics.PassoLoja(p, 2), "passo antigo nao volta")
		H.verdadeiro(not Analytics.PassoLoja(p, 1), "passo repetido")
		H.verdadeiro(Analytics.Economia(p, "Source", "Ouro", 150, 1150, "Gameplay", "Venda"))
		H.verdadeiro(not Analytics.Economia(p, "Hack", "Ouro", 10, 10, "Gameplay"))
		H.verdadeiro(not Analytics.Economia(p, "Source", "Diamante", 10, 10, "Gameplay"))
		H.verdadeiro(not Analytics.Economia(p, "Source", "Ouro", -5, 10, "Gameplay"))
		H.verdadeiro(not Analytics.Economia(p, "Source", "Ouro", 10, 0 / 0, "Gameplay"))
		H.verdadeiro(not Analytics.Economia(p, "Source", "Ouro", 10, 10, "TipoFalso"))
		H.verdadeiro(not Analytics.Economia(p, "Source", "Ouro", 10, 10, "Shop", string.rep("x", 49)))
		H.verdadeiro(
			Analytics.Evento(p, "OvoAberto", 3, { Ovo = "OvoComum", Zona = 1, Raridade = "Raro", Booleano = true })
		)
		H.verdadeiro(not Analytics.Evento(p, "EventoInventado", 1))
		H.verdadeiro(not Analytics.Evento(p, "OvoAberto", 0 / 0))
		H.verdadeiro(not Analytics.Evento(p, "OvoAberto", 1, "campos"))
		H.igual(Analytics.Estado().NaFila, 6)

		local enviados, falhas = Analytics.Processar(20)
		H.igual(enviados, 6)
		H.igual(falhas, 0)
		H.igual(Analytics.Estado().NaFila, 0)
		local chamadas = H.fakeAnalytics.chamadas
		H.igual(#chamadas, 6)
		H.igual(chamadas[1].Metodo, "Onboarding")
		H.igual(chamadas[1].Passo, 1)
		H.igual(chamadas[1].Nome, "Entrou no jogo")
		H.igual(chamadas[2].Metodo, "Funil")
		H.igual(chamadas[2].Funil, "LojaAether")
		H.igual(chamadas[2].Sessao, "guid-harness-1")
		H.igual(chamadas[2].Passo, 1)
		H.igual(chamadas[3].Passo, 3)
		H.igual(chamadas[4].Passo, 4)
		H.igual(chamadas[5].Metodo, "Economia")
		H.igual(chamadas[5].Fluxo, "Source")
		H.igual(chamadas[5].Moeda, "Ouro")
		H.igual(chamadas[5].Quantidade, 150)
		H.igual(chamadas[5].Saldo, 1150)
		H.igual(chamadas[5].Transacao, "Gameplay")
		H.igual(chamadas[5].Sku, "Venda")
		H.igual(chamadas[6].Metodo, "Custom")
		H.igual(chamadas[6].Nome, "OvoAberto")
		H.igual(chamadas[6].Valor, 3)
		local totalCampos = 0
		for chave in pairs(chamadas[6].Campos) do
			totalCampos += 1
			H.verdadeiro(chave == "Ovo" or chave == "Zona" or chave == "Raridade")
		end
		H.igual(totalCampos, 3)
	end)

	H.teste("AnalyticsService: monotonicidade, nova sessao apos limpar e PassoLoja sem sessao", function()
		local p = { UserId = 102, Name = "Bia" }
		H.verdadeiro(not Analytics.PassoLoja(p, 2), "sem sessao de loja")
		H.verdadeiro(Analytics.Onboarding(p, 2))
		H.verdadeiro(not Analytics.Onboarding(p, 2))
		H.verdadeiro(not Analytics.Onboarding(p, 1), "passo menor nao reenvia")
		local s1 = Analytics.IniciarSessaoLoja(p)
		H.verdadeiro(s1 ~= nil and s1 ~= "guid-harness-1")
		H.verdadeiro(Analytics.PassoLoja(p, 2))
		H.verdadeiro(Analytics.PassoLoja(p, 3))
		Analytics.LimparJogador(p.UserId)
		H.verdadeiro(not Analytics.PassoLoja(p, 4), "sessao esquecida no leave")
		local s2 = Analytics.IniciarSessaoLoja(p)
		H.verdadeiro(s2 ~= nil and s2 ~= s1, "GUID novo por sessao")
		H.verdadeiro(Analytics.PassoLoja(p, 2))
		local antes = #H.fakeAnalytics.chamadas
		local enviados, falhas = Analytics.Processar(20)
		H.igual(enviados, 6)
		H.igual(falhas, 0)
		H.igual(#H.fakeAnalytics.chamadas, antes + 6)
	end)

	H.teste("AnalyticsService: cota por minuto, renovacao de janela e AtualizarCota", function()
		H.avancarRelogio(61)
		local p = { UserId = 103, Name = "Caio" }
		H.igual(Analytics.AtualizarCota(0), 30)
		H.igual(Analytics.AtualizarCota(10), 80)
		H.igual(Analytics.AtualizarCota(0), 30)
		for i = 1, 30 do
			H.verdadeiro(Analytics.Evento(p, "SessaoIniciada"), "evento " .. i)
		end
		H.verdadeiro(not Analytics.Evento(p, "SessaoIniciada"), "31o evento na mesma janela")
		H.avancarRelogio(61)
		H.verdadeiro(Analytics.Evento(p, "SessaoIniciada"), "janela renovada")
		local enviados, falhas = Analytics.Processar(60)
		H.igual(enviados, 31)
		H.igual(falhas, 0)
	end)

	H.teste("AnalyticsService: falha do servico e capturada por pcall sem travar a fila", function()
		local p = { UserId = 104, Name = "Duda" }
		H.fakeAnalytics.definirFalha(true)
		H.verdadeiro(Analytics.Evento(p, "SessaoIniciada"))
		local enviados, falhas = Analytics.Processar(5)
		H.igual(enviados, 0)
		H.igual(falhas, 1)
		H.igual(Analytics.Estado().NaFila, 0)
		H.verdadeiro(Analytics.Estado().Falhas >= 1)
		H.fakeAnalytics.definirFalha(false)
		H.verdadeiro(Analytics.Evento(p, "SessaoIniciada"))
		local enviados2, falhas2 = Analytics.Processar(5)
		H.igual(enviados2, 1)
		H.igual(falhas2, 0)
	end)
end
