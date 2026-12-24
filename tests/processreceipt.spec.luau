--!strict
-- Testes puros do ProcessReceipt: validação, escala por Rebirth, persistência e idempotência.
return function(H: any)
	local Moedas = H.carregar("MonetizationConfig")
	local Recibo = H.carregar("ProcessReceiptService")

	local function pacoteAtivo(id: number, baseOuro: number): any
		return {
			id = "teste",
			nome = "Pacote Teste",
			baseOuro = baseOuro,
			developerProductId = id,
			ativo = true,
		}
	end

	local function perfilNovo(ouro: number, rebirths: number): any
		return { Ouro = ouro, Rebirths = rebirths, ComprasProcessadas = {} }
	end

	local function catalogo(id: number, baseOuro: number): { any }
		return { pacoteAtivo(id, baseOuro) }
	end

	H.teste("ProcessReceipt: catálogo EM BREVE rejeita tudo sem persistir", function()
		local chamadas = 0
		local persistir = function(_ouro: number, _id: string, _historico: { string }): string
			chamadas += 1
			return "OK"
		end
		for _, pacote in ipairs(Moedas.PacotesMoeda) do
			H.igual(Recibo.pacoteAtivoPorProduto(pacote.developerProductId), nil)
			local r = Recibo.processar({
				produtoId = 1234,
				purchaseId = "PURCHASE-EM-BREVE",
				perfil = perfilNovo(0, 0),
				persistir = persistir,
			})
			H.igual(r.Decisao, "NotProcessedYet")
			H.igual(r.Motivo, "produto_indisponivel")
			H.igual(r.Ouro, 0)
		end
		local inativo = pacoteAtivo(9002, 1000)
		inativo.ativo = false
		local r2 = Recibo.processar({
			produtoId = 9002,
			purchaseId = "PURCHASE-INATIVO",
			perfil = perfilNovo(0, 0),
			persistir = persistir,
			catalogo = { inativo },
		})
		H.igual(r2.Decisao, "NotProcessedYet")
		H.igual(r2.Motivo, "produto_indisponivel")
		H.igual(chamadas, 0)
	end)

	H.teste("ProcessReceipt: concede Ouro escalado por Rebirth e grava histórico", function()
		local fake = catalogo(9001, 1000)
		local chamadas = 0
		local visto = { ouro = 0, id = "", historico = {} }
		local persistir = function(ouro: number, id: string, historico: { string }): string
			chamadas += 1
			visto = { ouro = ouro, id = id, historico = historico }
			return "OK"
		end
		local perfil = perfilNovo(50, 2)
		local esperado = Moedas.calcularOuroPacote(pacoteAtivo(9001, 1000), 2)
		local r = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-1",
			perfil = perfil,
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(r.Decisao, "PurchaseGranted")
		H.igual(r.Ouro, esperado)
		H.igual(r.Motivo, "concedida")
		H.igual(perfil.Ouro, 50 + esperado)
		H.igual(chamadas, 1)
		H.igual(visto.ouro, esperado)
		H.igual(visto.id, "PURCHASE-1")
		H.igual(#visto.historico, 1)
		H.igual(visto.historico[1], "PURCHASE-1")
		H.igual(#perfil.ComprasProcessadas, 1)
		H.igual(perfil.ComprasProcessadas[1], "PURCHASE-1")

		-- Sem Rebirth: base pura, sem multiplicador.
		local perfilZero = perfilNovo(10, 0)
		local r0 = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-2",
			perfil = perfilZero,
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(r0.Ouro, 1000)
		H.igual(perfilZero.Ouro, 1010)
	end)

	H.teste("ProcessReceipt: reenvio do mesmo PurchaseId não duplica Ouro", function()
		local fake = catalogo(9001, 1000)
		local chamadas = 0
		local persistir = function(_ouro: number, _id: string, _historico: { string }): string
			chamadas += 1
			return "OK"
		end
		local perfil = perfilNovo(100, 0)
		local primeira = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-REPETIDA",
			perfil = perfil,
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(primeira.Decisao, "PurchaseGranted")
		H.igual(perfil.Ouro, 1100)
		H.igual(chamadas, 1)
		local segunda = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-REPETIDA",
			perfil = perfil,
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(segunda.Decisao, "PurchaseGranted")
		H.igual(segunda.Ouro, 0)
		H.igual(segunda.Motivo, "duplicada")
		H.igual(perfil.Ouro, 1100)
		H.igual(chamadas, 1)
		H.igual(#perfil.ComprasProcessadas, 1)
	end)

	H.teste("ProcessReceipt: falha de persistência devolve NotProcessedYet sem alterar perfil", function()
		local fake = catalogo(9001, 1000)
		local perfil = perfilNovo(100, 1)
		local r = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-FALHA",
			perfil = perfil,
			persistir = function(): string
				return "FALHA"
			end,
			catalogo = fake,
		})
		H.igual(r.Decisao, "NotProcessedYet")
		H.igual(r.Ouro, 0)
		H.igual(r.Motivo, "persistencia_falhou")
		H.igual(perfil.Ouro, 100)
		H.igual(#perfil.ComprasProcessadas, 0)
		local rErro = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-ERRO",
			perfil = perfil,
			persistir = function(): string
				error("UpdateAsync caiu")
			end,
			catalogo = fake,
		})
		H.igual(rErro.Decisao, "NotProcessedYet")
		H.igual(perfil.Ouro, 100)
		H.igual(#perfil.ComprasProcessadas, 0)
	end)

	H.teste("ProcessReceipt: DUPLICADA no DataStore não credita de novo", function()
		local fake = catalogo(9001, 1000)
		local perfil = perfilNovo(75, 0)
		local r = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-STORED",
			perfil = perfil,
			persistir = function(): string
				return "DUPLICADA"
			end,
			catalogo = fake,
		})
		H.igual(r.Decisao, "PurchaseGranted")
		H.igual(r.Ouro, 0)
		H.igual(r.Motivo, "duplicada")
		H.igual(perfil.Ouro, 75)
		H.igual(#perfil.ComprasProcessadas, 1)
		H.igual(perfil.ComprasProcessadas[1], "PURCHASE-STORED")
	end)

	H.teste("ProcessReceipt: entradas inválidas e dados ausentes são rejeitados", function()
		local fake = catalogo(9001, 1000)
		local chamadas = 0
		local persistir = function(_ouro: number, _id: string, _historico: { string }): string
			chamadas += 1
			return "OK"
		end
		for _, idInvalido in ipairs({ "", "   ", string.rep("x", 129), "com espaço\n", "ok-\t" }) do
			local r = Recibo.processar({
				produtoId = 9001,
				purchaseId = idInvalido,
				perfil = perfilNovo(0, 0),
				persistir = persistir,
				catalogo = fake,
			})
			H.igual(r.Decisao, "NotProcessedYet")
			H.igual(r.Motivo, "purchaseid_invalido")
		end
		local rNil = Recibo.processar({
			produtoId = 9001,
			purchaseId = nil,
			perfil = perfilNovo(0, 0),
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(rNil.Motivo, "purchaseid_invalido")
		local rNum = Recibo.processar({
			produtoId = 9001,
			purchaseId = 12345,
			perfil = perfilNovo(0, 0),
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(rNum.Motivo, "purchaseid_invalido")

		local rSemPerfil = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-SEM-PERFIL",
			perfil = nil,
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(rSemPerfil.Decisao, "NotProcessedYet")
		H.igual(rSemPerfil.Motivo, "dados_indisponiveis")
		local rOuroRuim = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-OURO-RUIM",
			perfil = { Ouro = 0 / 0, Rebirths = 0, ComprasProcessadas = {} },
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(rOuroRuim.Motivo, "dados_indisponiveis")
		local rPersistirRuim = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-SEM-FN",
			perfil = perfilNovo(0, 0),
			persistir = nil,
			catalogo = fake,
		} :: any)
		H.igual(rPersistirRuim.Motivo, "persistencia_falhou")
		H.igual(chamadas, 0)
	end)

	H.teste("ProcessReceipt: histórico limitado a 64 IDs, sem duplicatas", function()
		local bruto: { any } = { "  ", 123, false, "id-0", "id-0" }
		for i = 1, 80 do
			table.insert(bruto, "id-" .. tostring(i))
		end
		local limpo = Recibo.normalizarHistorico(bruto)
		H.igual(#limpo, Recibo.LIMITE_HISTORICO)
		H.igual(#limpo, 64)
		H.igual(limpo[1], "id-17")
		H.igual(limpo[64], "id-80")

		local proximo = Recibo.proximoHistorico(limpo, "id-novo")
		H.igual(#proximo, 64)
		H.igual(proximo[1], "id-18")
		H.igual(proximo[64], "id-novo")
		H.verdadeiro(Recibo.jaProcessada({ ComprasProcessadas = proximo }, "id-novo"))
		H.verdadeiro(not Recibo.jaProcessada({ ComprasProcessadas = proximo }, "id-1"))

		local perfil = perfilNovo(0, 0)
		H.verdadeiro(Recibo.registrarNoHistorico(perfil, "id-novo"))
		H.igual(perfil.ComprasProcessadas[1], "id-novo")
		H.verdadeiro(Recibo.registrarNoHistorico(perfil, "id-novo"))
		H.igual(#perfil.ComprasProcessadas, 1)
	end)

	H.teste("ProcessReceipt: OK sincroniza Ouro/histórico sem perder alteração concorrente", function()
		local fake = catalogo(9001, 1000)
		local perfil = perfilNovo(100, 0)
		perfil.ComprasProcessadas = { "ID-ANTIGO" }
		local persistir = function(_ouro: number, _id: string, _historico: { string }): string
			-- Simula outra alteração no perfil enquanto a persistência estava em andamento.
			perfil.Ouro += 500
			table.insert(perfil.ComprasProcessadas, "ID-CONCORRENTE")
			return "OK"
		end
		local r = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-NOVA",
			perfil = perfil,
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(r.Decisao, "PurchaseGranted")
		H.igual(r.Ouro, 1000)
		H.igual(perfil.Ouro, 1600) -- 100 + 500 concorrente + 1000 da compra
		H.igual(#perfil.ComprasProcessadas, 3)
		H.igual(perfil.ComprasProcessadas[1], "ID-ANTIGO")
		H.igual(perfil.ComprasProcessadas[2], "ID-CONCORRENTE")
		H.igual(perfil.ComprasProcessadas[3], "PURCHASE-NOVA")
	end)

	H.teste("ProcessReceipt: persistência que já sincroniza Ouro/histórico não credita em dobro", function()
		local fake = catalogo(9001, 1000)
		local perfil = perfilNovo(100, 0)
		local persistir = function(ouro: number, _id: string, historico: { string }): string
			-- Contrato do DataManager.persistirCompra: "OK" já deixa memória = salvo.
			perfil.Ouro += ouro
			perfil.ComprasProcessadas = historico
			return "OK"
		end
		local r = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-SINCRONIZADA",
			perfil = perfil,
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(r.Decisao, "PurchaseGranted")
		H.igual(r.Ouro, 1000)
		H.igual(perfil.Ouro, 1100)
		H.igual(#perfil.ComprasProcessadas, 1)
		H.igual(perfil.ComprasProcessadas[1], "PURCHASE-SINCRONIZADA")
	end)

	H.teste("ProcessReceipt: contenção de lock (FALHA) nunca devolve PurchaseGranted", function()
		local fake = catalogo(9001, 1000)
		local perfil = perfilNovo(40, 0)
		local chamadas = 0
		local r = Recibo.processar({
			produtoId = 9001,
			purchaseId = "PURCHASE-LOCK",
			perfil = perfil,
			persistir = function(): string
				-- DataManager.persistirCompra devolve "FALHA" quando travarGravacao esgota o timeout.
				chamadas += 1
				return "FALHA"
			end,
			catalogo = fake,
		})
		H.igual(r.Decisao, "NotProcessedYet")
		H.igual(r.Ouro, 0)
		H.igual(r.Motivo, "persistencia_falhou")
		H.igual(chamadas, 1)
		H.igual(perfil.Ouro, 40)
		H.igual(#perfil.ComprasProcessadas, 0)
	end)

	H.teste("ProcessReceipt: DataManager.persistirCompra OK sincroniza memória com o salvo", function()
		local DataManager = H.carregar("DataManager")
		local dados: { [string]: any } = {}
		H.store.GetAsync = function(_self: any, chave: string): any
			return dados[chave]
		end
		H.store.UpdateAsync = function(_self: any, chave: string, transform: (any) -> any): any
			if H.aoUpdateAsync then
				H.aoUpdateAsync(chave)
			end
			local resultado = transform(dados[chave])
			dados[chave] = resultado
			return resultado
		end
		local userId = 99001
		local chave = tostring(userId)
		local perfil = DataManager.carregar(userId)
		perfil.Ouro = 100
		perfil.Rebirths = 0
		local fake = catalogo(9101, 1000)
		local persistir = function(ouro: number, id: string, historico: { string }): string
			return DataManager.persistirCompra(userId, ouro, id, historico)
		end
		local r = Recibo.processar({
			produtoId = 9101,
			purchaseId = "REAL-OK",
			perfil = perfil,
			persistir = persistir,
			catalogo = fake,
		})
		H.igual(r.Decisao, "PurchaseGranted")
		H.igual(r.Ouro, 1000)
		H.igual(r.Motivo, "concedida")
		local salvo = dados[chave]
		H.igual(salvo.Ouro, 1100)
		H.igual(#salvo.ComprasProcessadas, 1)
		H.igual(salvo.ComprasProcessadas[1], "REAL-OK")
		-- Memória sincronizada EXATAMENTE com o salvo (próximo autosave não reverte).
		H.igual(perfil.Ouro, salvo.Ouro)
		H.igual(#perfil.ComprasProcessadas, #salvo.ComprasProcessadas)
		H.igual(perfil.ComprasProcessadas[1], salvo.ComprasProcessadas[1])
		-- Reenvio direto no Store (DUPLICADA) não credita nem altera memória.
		local dup = DataManager.persistirCompra(userId, 500, "REAL-OK", {})
		H.igual(dup, "DUPLICADA")
		H.igual(perfil.Ouro, 1100)
		H.igual(#perfil.ComprasProcessadas, 1)
		H.igual(dados[chave].Ouro, 1100)
	end)

	H.teste("ProcessReceipt: DataManager.persistirCompra com lock ocupado nunca concede", function()
		local DataManager = H.carregar("DataManager")
		local dados: { [string]: any } = {}
		H.store.GetAsync = function(_self: any, chave: string): any
			return dados[chave]
		end
		H.store.UpdateAsync = function(_self: any, chave: string, transform: (any) -> any): any
			if H.aoUpdateAsync then
				H.aoUpdateAsync(chave)
			end
			local resultado = transform(dados[chave])
			dados[chave] = resultado
			return resultado
		end
		local userId = 99002
		local chave = tostring(userId)
		local perfil = DataManager.carregar(userId)
		perfil.Ouro = 200
		perfil.Rebirths = 0
		local fake = catalogo(9102, 1000)
		local nested: any = nil
		local disparou = false
		H.aoUpdateAsync = function(alvoChave: string)
			if alvoChave ~= chave or disparou then
				return
			end
			disparou = true
			-- Roda com o lock da gravação externa ainda em poder de DataManager.persistirCompra.
			nested = Recibo.processar({
				produtoId = 9102,
				purchaseId = "DURANTE-LOCK",
				perfil = perfil,
				persistir = function(ouro: number, id: string, historico: { string }): string
					return DataManager.persistirCompra(userId, ouro, id, historico)
				end,
				catalogo = fake,
			})
		end
		local okOuter = DataManager.persistirCompra(userId, 300, "OUTER-OK", {})
		H.aoUpdateAsync = nil
		H.igual(okOuter, "OK")
		H.igual(disparou, true)
		H.igual(nested.Decisao, "NotProcessedYet")
		H.igual(nested.Ouro, 0)
		H.igual(nested.Motivo, "persistencia_falhou")
		H.igual(perfil.Ouro, 500)
		H.igual(dados[chave].Ouro, 500)
		H.igual(#perfil.ComprasProcessadas, 1)
		H.igual(perfil.ComprasProcessadas[1], "OUTER-OK")
		H.igual(#dados[chave].ComprasProcessadas, 1)
	end)
end
