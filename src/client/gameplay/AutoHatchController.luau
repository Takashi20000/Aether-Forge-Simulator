--!strict
-- Loop puro de auto-abertura de ovos: decide QUANDO pedir, nunca cobra nada.
-- O servidor continua sendo quem valida saldo, vagas e cooldown.
local Players = game:GetService("Players")

local AutoHatch = {}

-- Estado mínimo que o loop consulta a cada volta.
export type Estado = {
	Ouro: number,
	Vagas: number,
	Distancia: number,
	TemPass: boolean,
	Ocupado: boolean,
}

export type Dependencias = {
	estado: () -> Estado,
	aoDisparar: (n: number) -> (),
	aoParar: (motivo: string) -> (),
}

export type Auto = {
	Ligar: (preco: number) -> (),
	Parar: (motivo: string?, silencioso: boolean?) -> (),
	Ativo: () -> boolean,
}

-- Faixa máxima entre o jogador e o pedestal do ovo.
local ALCANCE = 16
-- Tempo de animação por lote (mesma duração usada pelo modal).
local DURACAO = { [1] = 2.4, [3] = 3.0 }
-- Espera máxima pela revelação antes de forçar a próxima volta.
local TIMEOUT_OCUPADO = 10

-- Personagem precisa existir e estar vivo para continuar abrindo ovos.
local function personagemVivo(): boolean
	local jogador = Players.LocalPlayer
	local personagem = jogador.Character
	if not personagem then
		return false
	end
	local humanoid = personagem:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- Cria uma instância independente; cada modal tem o seu próprio loop.
function AutoHatch.novo(deps: Dependencias): Auto
	-- Token de geração: Ligar/Parar invalidam a volta anterior.
	local geracao = 0
	local ativo = false

	local auto = {} :: Auto

	-- Mata o loop atual. Silencioso não avisa o jogador (fechar modal, OFF).
	function auto.Parar(motivo: string?, silencioso: boolean?)
		geracao += 1
		if not ativo then
			return
		end
		ativo = false
		if not silencioso and motivo then
			deps.aoParar(motivo)
		end
	end

	function auto.Ativo(): boolean
		return ativo
	end

	-- Uma volta completa: valida condições, dispara, espera animação e revelação.
	local function rodar(preco: number, minhaGeracao: number)
		while geracao == minhaGeracao and ativo do
			-- Ordem dos bloqueios: personagem, distância, saldo e vagas.
			if not personagemVivo() then
				auto.Parar("Personagem indisponível", false)
				return
			end
			local atual = deps.estado()
			if atual.Distancia > ALCANCE then
				auto.Parar("Você se afastou do ovo", false)
				return
			end
			if atual.Ouro < preco then
				auto.Parar("Ouro insuficiente para continuar", false)
				return
			end
			if atual.Vagas <= 0 then
				auto.Parar("Inventário de pets cheio", false)
				return
			end

			-- 3x só com passe e caixa para o lote inteiro.
			local lote = 1
			if atual.TemPass and atual.Ouro >= preco * 3 and atual.Vagas >= 3 then
				lote = 3
			end
			deps.aoDisparar(lote)
			task.wait(DURACAO[lote] + 0.15)

			-- Revelação aberta: espera (com teto) antes de pedir o próximo lote.
			local limite = os.clock() + TIMEOUT_OCUPADO
			while geracao == minhaGeracao and ativo and os.clock() < limite do
				if not deps.estado().Ocupado then
					break
				end
				task.wait(0.1)
			end
		end
	end

	function auto.Ligar(preco: number)
		-- Nova geração abandona qualquer loop anterior (sem loop órfão).
		geracao += 1
		local minhaGeracao = geracao
		ativo = true
		task.spawn(function()
			rodar(preco, minhaGeracao)
		end)
	end

	return auto
end

return AutoHatch
