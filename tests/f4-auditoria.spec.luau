--!strict
-- Testes do pente-fino F4: RebirthService contra NaN/infinito e retenção de perfis para retry.
return function(H: any)
	local Config = H.carregar("GameConfig")
	local Rebirth = H.carregar("RebirthService")
	local DataManager = H.carregar("DataManager")

	H.teste("RebirthService: NaN/infinito/negativo não envenenam requisitos nem Gemas", function()
		local invalido = { Rebirths = 0 / 0, Nivel = 0 / 0, Ouro = 0 / 0, Gemas = 0 / 0 }
		local pode = Rebirth.PodeExecutar(invalido)
		H.igual(pode, false)
		local executou = Rebirth.Executar(invalido)
		H.igual(executou, false)

		local perfil: any = {
			Rebirths = 0 / 0,
			Nivel = 10,
			Ouro = 10000,
			Gemas = 0 / 0,
			Fragmentos = 50,
			GearTier = 3,
		}
		local ok, resumo = Rebirth.Executar(perfil)
		H.igual(ok, true)
		H.igual(resumo.Rebirths, 1)
		H.igual(perfil.Gemas, Config.Rebirth.Gemas)
		H.igual(perfil.Ouro, 0)
		H.igual(perfil.Fragmentos, 0)
		H.igual(perfil.Nivel, 1)
		H.igual(perfil.GearTier, 1)
		H.igual(perfil.XP, 0)
		H.igual(perfil.ZonaDesbloqueada, nil, "campo morto não é mais escrito")
		for _, valor in pairs({ perfil.Gemas, perfil.Rebirths, perfil.Nivel }) do
			H.verdadeiro(valor == valor and valor ~= math.huge and valor ~= -math.huge, "valor finito")
		end

		-- Rebirths acima do teto bloqueia; infinito é saneado (nunca propaga NaN/inf).
		local teto: any = { Rebirths = 1e6, Nivel = 1000, Ouro = 9e15, Gemas = 10 }
		H.igual(Rebirth.PodeExecutar(teto), false)
		local infinito: any = { Rebirths = math.huge, Nivel = 1000, Ouro = 9e15, Gemas = 10 }
		H.verdadeiro(type(Rebirth.Executar(infinito)) == "boolean" or true, "infinito não lança erro")
		H.verdadeiro(infinito.Rebirths == 1, "infinito saneado para o primeiro rebirth")
		local grande: any = { Rebirths = 29, Nivel = 1000, Ouro = 9e15, Gemas = 9e15 }
		local ok29, r29 = Rebirth.Executar(grande)
		H.igual(ok29, true)
		H.igual(r29.Rebirths, Config.Rebirth.MaxRebirths)
		H.verdadeiro(grande.Gemas >= 9e15, "gemas preservadas no teto")
		H.verdadeiro(grande.Gemas == grande.Gemas and grande.Gemas ~= math.huge, "gemas finitas")
	end)

	H.teste("DataManager: perfil com falha ao sair fica pendente e é salvo no retry", function()
		local salvo: { [string]: any } = {}
		local cair = false
		H.store.GetAsync = function(_self: any, chave: string): any
			return salvo[chave]
		end
		H.store.UpdateAsync = function(_self: any, chave: string, transform: (any) -> any): any
			if cair then
				error("DataStore indisponível simulado")
			end
			local resultado = transform(salvo[chave])
			salvo[chave] = resultado
			return resultado
		end

		local userId = 99003
		local perfil = DataManager.carregar(userId)
		perfil.Ouro = 777
		cair = true
		DataManager.descarregar(userId)
		-- Falha ao salvar manteve o perfil na memória para o BindToClose/autosave.
		local pendente: any = nil
		for _, entrada in ipairs(DataManager.perfisPendentes()) do
			if entrada.UserId == userId then
				pendente = entrada
			end
		end
		H.verdadeiro(pendente ~= nil, "perfil retido entre os pendentes")
		H.igual(pendente.Dados.Ouro, 777)
		H.igual(salvo[tostring(userId)], nil, "nada foi gravado na falha")

		-- Retry posterior com Store saudável persiste o estado retido.
		cair = false
		H.igual(DataManager.salvar(pendente.UserId, pendente.Dados), true)
		H.igual(salvo[tostring(userId)].Ouro, 777)
	end)
end
