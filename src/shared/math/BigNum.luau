--!strict
-- Formatação de números grandes: sufixos curtos e milhar com ponto.
local BigNum = {}

-- Ordem oficial dos sufixos: Dc (10^33) é o teto visual.
local SUFIXOS = { "K", "M", "B", "T", "Qu", "Qn", "Sx", "Sp", "Oc", "N", "Dc" }
local TETO = #SUFIXOS
-- Limiares exatos: comparar com 10^(3*i) evita carry errado (1e33 -> 1Dc).
local LIMIARES = { 1e3, 1e6, 1e9, 1e12, 1e15, 1e18, 1e21, 1e24, 1e27, 1e30, 1e33 }

-- Rejeita NaN, infinito e negativo antes de qualquer conta.
local function sanear(valor: number): number
	if valor ~= valor or valor == math.huge or valor == -math.huge then
		return 0
	end
	return math.max(0, valor)
end

-- Trunca (nunca arredonda), usa vírgula e remove zeros à direita.
local function casas(valor: number, precisao: number): string
	local fator = 10 ^ precisao
	local truncado = math.floor(valor * fator + 1e-9) / fator
	local texto = string.format("%." .. precisao .. "f", truncado)
	texto = string.gsub(texto, "%.", ",")
	texto = string.gsub(texto, "0+$", "")
	texto = string.gsub(texto, ",$", "")
	return texto
end

-- Inteiro com ponto de milhar: 1234567 -> "1.234.567".
function BigNum.FormatarInteiro(valor: number): string
	if valor ~= valor or valor == math.huge or valor == -math.huge then
		return "0"
	end
	local absoluto = math.floor(math.abs(valor))
	local invertido = string.reverse(tostring(absoluto))
	invertido = string.gsub(invertido, "(%d%d%d)", "%1.")
	local texto = string.reverse(invertido)
	texto = string.gsub(texto, "^%.", "")
	if valor < 0 and absoluto > 0 then
		return "-" .. texto
	end
	return texto
end

-- Abrevia: <10 usa 2 casas, 10..99 usa 1 casa, acima disso inteiro.
function BigNum.Abreviar(valor: number): string
	local numero = sanear(valor)
	if numero < 1000 then
		return BigNum.FormatarInteiro(math.floor(numero))
	end
	local indice = 0
	while indice < TETO and numero >= LIMIARES[indice + 1] do
		indice += 1
	end
	local mantissa = numero / LIMIARES[indice]
	-- Carry de ponto flutuante: mantissa encostada em 1000 sobe um sufixo.
	if mantissa >= 1000 and indice < TETO then
		indice += 1
		mantissa = numero / LIMIARES[indice]
	end
	-- Acima de 1e36 o display trava em 999Dc (teto visual documentado).
	if indice == TETO and mantissa > 999 then
		mantissa = 999
	end
	local sufixo = SUFIXOS[indice] or SUFIXOS[TETO]
	local corpo: string
	if mantissa < 10 then
		corpo = casas(mantissa, 2)
	elseif mantissa < 100 then
		corpo = casas(mantissa, 1)
	else
		corpo = BigNum.FormatarInteiro(math.floor(mantissa + 1e-9))
	end
	return corpo .. sufixo
end

return BigNum
