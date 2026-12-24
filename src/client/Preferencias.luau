--!strict
-- Preferências do jogador: estado local espelhado no perfil salvo (v2_S1).
-- O servidor valida e devolve; aqui só aplicamos e alternamos.
-- Reflexo real: Som/Volume (Sons + SfxPlayer), Popups (Effects), Tremor, Particulas e Feedback (HUD).

local Sons = require(script.Parent.Sons)

export type Chave = "Som" | "Popups" | "Guia" | "Tremor" | "Particulas" | "Feedback"

local Preferencias = {
	Som = true,
	Popups = true,
	Guia = true,
	Tremor = true,
	Particulas = true,
	Feedback = true,
	Volume = 1,
}

local CHAVES: { Chave } = { "Som", "Popups", "Guia", "Tremor", "Particulas", "Feedback" }
local VOLUMES: { number } = { 1, 0.75, 0.5, 0.25, 0 }

-- Volume sempre finito em 0..1; valor inválido volta ao padrão (1).
local function normalizarVolume(valor: any): number
	if type(valor) ~= "number" or valor ~= valor or valor == math.huge or valor == -math.huge then
		return 1
	end
	return math.clamp(valor, 0, 1)
end

-- Espelha o que veio do perfil; campos ausentes (saves antigos) mantêm o padrão ligado.
function Preferencias.aplicar(dados: any)
	if type(dados) ~= "table" then
		return
	end
	local tabela = dados :: { [string]: any }
	Preferencias.Som = tabela.Som ~= false
	Preferencias.Popups = tabela.Popups ~= false
	Preferencias.Guia = tabela.Guia ~= false
	Preferencias.Tremor = tabela.Tremor ~= false
	Preferencias.Particulas = tabela.Particulas ~= false
	Preferencias.Feedback = tabela.Feedback ~= false
	if tabela.Volume == nil then
		Preferencias.Volume = 1
	else
		Preferencias.Volume = normalizarVolume(tabela.Volume)
	end
	Sons.definir(Preferencias.Som)
	Sons.definirVolume(Preferencias.Volume)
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
	elseif chave == "Tremor" then
		Preferencias.Tremor = not Preferencias.Tremor
		return Preferencias.Tremor
	elseif chave == "Particulas" then
		Preferencias.Particulas = not Preferencias.Particulas
		return Preferencias.Particulas
	elseif chave == "Feedback" then
		Preferencias.Feedback = not Preferencias.Feedback
		return Preferencias.Feedback
	end
	return false
end

-- Cicla 100% -> 75% -> 50% -> 25% -> 0% e devolve o novo volume.
function Preferencias.alternarVolume(): number
	local indiceAtual = 1
	for i, valor in ipairs(VOLUMES) do
		if math.abs(valor - Preferencias.Volume) < 0.001 then
			indiceAtual = i
			break
		end
	end
	local proximo = (indiceAtual % #VOLUMES) + 1
	Preferencias.Volume = VOLUMES[proximo]
	Sons.definirVolume(Preferencias.Volume)
	return Preferencias.Volume
end

-- Cópia rasa: é isso que vai para o servidor salvar.
function Preferencias.snapshot(): { [string]: any }
	local copia: { [string]: any } = {}
	for _, chave in ipairs(CHAVES) do
		copia[chave] = Preferencias[chave]
	end
	copia.Volume = Preferencias.Volume
	return copia
end

return Preferencias
