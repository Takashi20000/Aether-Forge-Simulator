--!strict
-- Preferências do jogador: estado local espelhado no perfil salvo (v2_S1).
-- O servidor valida e devolve; aqui só aplicamos e alternamos.

local Sons = require(script.Parent.Sons)

export type Chave = "Som" | "Popups" | "Guia"

local Preferencias = {
	Som = true,
	Popups = true,
	Guia = true,
}

local CHAVES: { Chave } = { "Som", "Popups", "Guia" }

-- Espelha o que veio do perfil; campos ausentes mantêm o padrão ligado.
function Preferencias.aplicar(dados: any)
	if type(dados) ~= "table" then
		return
	end
	local tabela = dados :: { [string]: any }
	Preferencias.Som = tabela.Som ~= false
	Preferencias.Popups = tabela.Popups ~= false
	Preferencias.Guia = tabela.Guia ~= false
	Sons.definir(Preferencias.Som)
end

-- Inverte uma chave e devolve o novo valor para o botão refletir.
function Preferencias.alternar(chave: string): boolean
	if chave == "Som" then
		Preferencias.Som = not Preferencias.Som
		Sons.definir(Preferencias.Som)
		return Preferencias.Som
	elseif chave == "Popups" then
		Preferencias.Popups = not Preferencias.Popups
		return Preferencias.Popups
	elseif chave == "Guia" then
		Preferencias.Guia = not Preferencias.Guia
		return Preferencias.Guia
	end
	return false
end

-- Cópia rasa: é isso que vai para o servidor salvar.
function Preferencias.snapshot(): { [string]: boolean }
	local copia: { [string]: boolean } = {}
	for _, chave in ipairs(CHAVES) do
		copia[chave] = Preferencias[chave]
	end
	return copia
end

return Preferencias
