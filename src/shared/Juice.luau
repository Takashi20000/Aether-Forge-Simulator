--!strict
-- Juice de mineração (F7): funções puras de impacto, tremor, squash, faíscas e flash.
local Juice = {}

export type Impacto = {
	Forca: number,
	Duracao: number,
	EscalaX: number,
	EscalaY: number,
	EscalaZ: number,
	Faiscas: number,
	Flash: number,
}

local function inteiro(valor: any, minimo: number, maximo: number): number
	local n = tonumber(valor) or 0
	if n ~= n or n == math.huge or n == -math.huge then
		return minimo
	end
	return math.clamp(math.floor(n), minimo, maximo)
end

-- Normaliza o combo vindo do servidor (nunca confia em NaN/infinito/negativo).
function Juice.Combo(valor: any): number
	return inteiro(valor, 0, 60)
end

-- Calcula todos os parâmetros visuais de um golpe a partir do combo e dos flags.
function Juice.Impacto(combo: any, critico: boolean?, quebrou: boolean?): Impacto
	local c = Juice.Combo(combo)
	local crit = critico == true
	local quebra = quebrou == true
	local forca = 0.35 + math.min(c, 30) * 0.015 + (if crit then 0.5 else 0) + (if quebra then 0.35 else 0)
	local duracao = 0.12 + math.min(c, 30) * 0.003 + (if crit or quebra then 0.05 else 0)
	local escalaX = 1 + (if quebra then 0.28 else if crit then 0.2 else 0.1) + math.min(c, 60) * 0.0037
	local escalaY = 1 - (if quebra then 0.26 else if crit then 0.2 else 0.12) - math.min(c, 60) * 0.0037
	local faiscas = 6 + math.floor(c / 2) + (if crit then 8 else 0) + (if quebra then 10 else 0)
	local flash = if not crit and not quebra
		then 0
		else math.clamp(0.16 + (if quebra then 0.14 else 0) + math.min(c, 30) * 0.0067, 0, 0.5)
	return {
		Forca = math.clamp(forca, 0.2, 1.6),
		Duracao = math.clamp(duracao, 0.12, 0.34),
		EscalaX = math.clamp(escalaX, 1, 1.5),
		EscalaY = math.clamp(escalaY, 0.55, 1),
		EscalaZ = math.clamp(escalaX, 1, 1.5),
		Faiscas = math.clamp(faiscas, 4, 32),
		Flash = flash,
	}
end

-- Amplitude do tremor em studs (cresce com combo/crítico e decai no cliente).
function Juice.AmplitudeTremor(impacto: Impacto): number
	return math.clamp(0.06 + impacto.Forca * 0.16, 0.04, 0.3)
end

-- Tamanho do cristal no squash: X/Z abrem, Y comprime (nunca inverte).
function Juice.TamanhoSquash(original: Vector3, impacto: Impacto): Vector3
	return Vector3.new(
		math.max(0.05, original.X * impacto.EscalaX),
		math.max(0.05, original.Y * impacto.EscalaY),
		math.max(0.05, original.Z * impacto.EscalaZ)
	)
end

return Juice
