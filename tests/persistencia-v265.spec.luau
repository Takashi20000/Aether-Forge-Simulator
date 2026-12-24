--!strict
-- Testes F7/F10: persistência retrocompatível do perfil (Preferências F6 + Retenção F7).
return function(H: any)
	local DataManager = H.carregar("DataManager")

	H.teste("DataManager: legado v264 normaliza e persiste preferências e retenção", function()
		local salvo: { [string]: any } = {}
		H.store.GetAsync = function(_self: any, chave: string): any
			return salvo[chave]
		end
		H.store.UpdateAsync = function(_self: any, chave: string, transform: (any) -> any): any
			local resultado = transform(salvo[chave])
			salvo[chave] = resultado
			return resultado
		end

		-- Perfil legado v264: sem campos F6/F7 e Preferencias só com 3 booleanos.
		local userId = 99011
		salvo[tostring(userId)] = {
			Ouro = 2500,
			Nivel = 4,
			Fragmentos = 12,
			Schema = "v2_S1",
			Preferencias = { Som = false, Popups = true, Guia = false },
		}
		local perfil = DataManager.carregar(userId)
		H.igual(perfil.Ouro, 2500)
		H.igual(perfil.StreakDias, 0)
		H.igual(perfil.UltimoStreakDia, 0)
		H.igual(perfil.FTUEInicio, 0)
		H.igual(perfil.FTUEConcluido, false)
		H.igual(perfil.Preferencias.Som, false)
		H.igual(perfil.Preferencias.Guia, false)
		H.igual(perfil.Preferencias.Tremor, true)
		H.igual(perfil.Preferencias.Particulas, true)
		H.igual(perfil.Preferencias.Feedback, true)
		H.igual(perfil.Preferencias.Volume, 1)

		perfil.Preferencias.Tremor = false
		perfil.Preferencias.Volume = 0.5
		perfil.StreakDias = 3
		perfil.UltimoStreakDia = 20400
		perfil.FTUEInicio = 1700000000
		perfil.FTUEConcluido = true
		H.igual(DataManager.salvar(userId, perfil), true)
		local bruto = salvo[tostring(userId)]
		H.igual(bruto.Preferencias.Tremor, false)
		H.igual(bruto.Preferencias.Volume, 0.5)
		H.igual(bruto.Preferencias.Particulas, true)
		H.igual(bruto.StreakDias, 3)
		H.igual(bruto.UltimoStreakDia, 20400)
		H.igual(bruto.FTUEInicio, 1700000000)
		H.igual(bruto.FTUEConcluido, true)

		-- Roundtrip: sai e volta mantendo os campos novos.
		DataManager.descarregar(userId)
		local perfil2 = DataManager.carregar(userId)
		H.igual(perfil2.StreakDias, 3)
		H.igual(perfil2.UltimoStreakDia, 20400)
		H.igual(perfil2.Preferencias.Tremor, false)
		H.igual(perfil2.Preferencias.Volume, 0.5)
		H.igual(perfil2.FTUEConcluido, true)
		DataManager.descarregar(userId)
	end)

	H.teste("DataManager: valores inválidos de streak/FTUE/volume são saneados", function()
		local salvo: { [string]: any } = {}
		H.store.GetAsync = function(_self: any, chave: string): any
			return salvo[chave]
		end
		H.store.UpdateAsync = function(_self: any, chave: string, transform: (any) -> any): any
			local resultado = transform(salvo[chave])
			salvo[chave] = resultado
			return resultado
		end

		local userId = 99012
		salvo[tostring(userId)] = {
			Ouro = -50,
			StreakDias = 99,
			UltimoStreakDia = -3,
			FTUEInicio = 0 / 0,
			FTUEConcluido = "sim",
			Preferencias = { Volume = 5, Tremor = false, Som = "nao" },
			Schema = "v2_S1",
		}
		local perfil = DataManager.carregar(userId)
		H.igual(perfil.Ouro, 0)
		H.igual(perfil.StreakDias, 7)
		H.igual(perfil.UltimoStreakDia, 0)
		H.igual(perfil.FTUEInicio, 0)
		H.igual(perfil.FTUEConcluido, false)
		H.igual(perfil.Preferencias.Volume, 1)
		H.igual(perfil.Preferencias.Tremor, false)
		H.igual(perfil.Preferencias.Som, true)
		DataManager.descarregar(userId)
	end)
end
