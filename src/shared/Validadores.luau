--!strict
-- Validadores puros (F8): barram NaN/inf, negativos e ids/textos falsos no servidor.
local Validadores = {}

-- Número real e finito (rejeita NaN, ±inf e não números).
local function numeroFinito(valor: any): boolean
	return type(valor) == "number" and valor == valor and valor ~= math.huge and valor ~= -math.huge
end

function Validadores.NumeroFinito(valor: any): boolean
	return numeroFinito(valor)
end

-- Sanitiza número para [minimo, maximo]; inválido cai no padrão (ou zero).
function Validadores.Numero(valor: any, minimo: number?, maximo: number?, padrao: number?): number
	local piso = if numeroFinito(minimo) then minimo :: number else -math.huge
	local teto = if numeroFinito(maximo) then maximo :: number else math.huge
	if piso > teto then
		piso, teto = teto, piso
	end
	local base: number = 0
	if numeroFinito(valor) then
		base = valor :: number
	elseif numeroFinito(padrao) then
		base = padrao :: number
	end
	return math.clamp(base, piso, teto)
end

-- Inteiro sanitizado dentro da faixa (arredonda para baixo).
function Validadores.Inteiro(valor: any, minimo: number?, maximo: number?, padrao: number?): number
	return math.floor(Validadores.Numero(valor, minimo, maximo, padrao))
end

-- Inteiro positivo válido (id de jogador, índice, contagem); nil quando suspeito.
function Validadores.Id(valor: any, minimo: number?, maximo: number?): number?
	if not numeroFinito(valor) then
		return nil
	end
	local n = valor :: number
	if n ~= math.floor(n) then
		return nil
	end
	local piso = if numeroFinito(minimo) then minimo :: number else 1
	local teto = if numeroFinito(maximo) then maximo :: number else 9e15
	if piso > teto then
		piso, teto = teto, piso
	end
	if n < piso or n > teto then
		return nil
	end
	return n
end

-- Número estritamente positivo e finito (custos, valores de economia).
function Validadores.Positivo(valor: any): boolean
	return numeroFinito(valor) and (valor :: number) > 0
end

-- Texto limpo: sem espaços nas pontas, sem caracteres de controle, tamanho em caracteres.
function Validadores.Texto(valor: any, maxLen: number?, minLen: number?): string?
	if type(valor) ~= "string" then
		return nil
	end
	local limpo = string.gsub(valor, "^%s+", "")
	limpo = string.gsub(limpo, "%s+$", "")
	limpo = string.gsub(limpo, "%c", "")
	local maximo = if numeroFinito(maxLen) and (maxLen :: number) >= 1 then maxLen :: number else 64
	local minimo = if numeroFinito(minLen) and (minLen :: number) >= 1 then minLen :: number else 1
	local tamanho = utf8.len(limpo) or #limpo
	if tamanho < minimo or tamanho > maximo then
		return nil
	end
	return limpo
end

-- Tabela simples usada como payload.
function Validadores.Tabela(valor: any): boolean
	return type(valor) == "table"
end

-- Lista de textos: ignora entradas inválidas e corta no teto de itens e de tamanho.
function Validadores.ListaDeTextos(valor: any, maxItens: number?, maxLen: number?): { string }?
	if type(valor) ~= "table" then
		return nil
	end
	local limite = if numeroFinito(maxItens) and (maxItens :: number) >= 1 then math.floor(maxItens :: number) else 32
	local tamanhoMax = if numeroFinito(maxLen) and (maxLen :: number) >= 1 then maxLen :: number else 64
	local saida: { string } = {}
	for _, item in ipairs(valor :: { any }) do
		if #saida >= limite then
			break
		end
		local texto = Validadores.Texto(item, tamanhoMax, 1)
		if texto then
			table.insert(saida, texto)
		end
	end
	return saida
end

-- Whitelist de admin: só aceita id inteiro positivo presente na lista sanitizada.
function Validadores.NaWhitelist(valor: any, whitelist: any): boolean
	local id = Validadores.Id(valor, 1, 9e15)
	if not id or type(whitelist) ~= "table" then
		return false
	end
	for _, item in ipairs(whitelist :: { any }) do
		if Validadores.Id(item, 1, 9e15) == id then
			return true
		end
	end
	return false
end

return Validadores
