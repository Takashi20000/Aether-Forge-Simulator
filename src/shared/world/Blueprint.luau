--!strict
-- Blueprint V3: fonte unica de verdade do layout do Aether Forge.
-- Tres ilhas com silhuetas distintas (circular, hexagonal e octogonal).
-- Anexo VIP octogonal ao sul da Z1, ligado por um colo de 12 studs.
-- Escala metrica: 1 stud ~ 0,28 m; todas as distancias abaixo estao em studs.
-- Sem math.random: tudo nasce de coordenada fixa ou de seno/cosseno.

export type Ponto = {
	Nome: string,
	Tipo: string,
	X: number,
	Z: number,
	Rot: number?,
	-- Raio do disco ocupado no chao (jazidas). Ausente = ponto sem area.
	Raio: number?,
}

export type Ilha = {
	Nome: string,
	Centro: { X: number, Z: number },
	Forma: string,
	Raio: number,
	Lados: number,
	AnguloInicial: number,
}

export type AnexoVip = {
	Nome: string,
	Centro: { X: number, Z: number },
	Forma: string,
	Raio: number,
	Lados: number,
	AnguloInicial: number,
	Colo: { Largura: number, Comprimento: number, Centro: { X: number, Z: number } },
}

export type ArcoCivico = { Raio: number, AnguloInicial: number, AnguloFinal: number }
export type Meteoro = { X: number, Z: number, Raio: number }
export type Satelite = { X: number, Z: number, Raio: number, Altura: number, RotY: number?, Detalhe: string? }
export type Limite = { X: number, Z: number, Largura: number, Profundidade: number }

-- Distancia minima entre estacoes da mesma zona (regra dura da V2).
local DistanciaMinima = 28
-- Demais pares: casa x estacao, jazida x estacao, ponte x casa etc.
local DistanciaOutros = 18
-- Margem anti-arredondamento de cos/sin (17,9999 nao pode falhar 18).
local MARGEM = 1e-3

-- Raio da ilha: 95 * 1,4 = 133 (mesmo fator das casas/meteoros/satelites).
local RaioIlha = 133
-- Estacoes: 66 * 1,4 = 92, mantendo o arco civico original.
local RaioEstacao = 92
-- Jazidas: cinturao unico a 55 do centro de cada ilha.
local RaioJazida = 55
-- Disco de cada jazida: os cristais nascem dentro deste raio (Fase 3B).
local JazidaRaio = 20
local PonteLargura = 14
local PonteComprimento = 34
-- Cabeceiras reais das pontes: Z fixo, vao central com |X| <= 10.
-- Vaos de 34 entre 133..167 (Z1/Z2) e 433..467 (Z2/Z3).
local PontesZ = { 150, 450 }

-- Muralha um pouco fora do piso (133): encosta na borda sem comer o caminhavel.
local Borda = RaioIlha + 4
local PassoBarreira = 10
local EspessuraBarreira = 2.5

-- Centros das zonas: espelham GameConfig.Zonas, sem require (modulo folha).
local CentroZona: { [number]: Vector3 } = {
	[1] = Vector3.new(0, 0, 0),
	[2] = Vector3.new(0, 0, 300),
	[3] = Vector3.new(0, 0, 600),
}

-- Silhuetas: raio 133 em todas; o numero de lados muda a leitura de longe.
local Ilhas: { [number]: Ilha } = {
	[1] = {
		Nome = "Clareira Inicial",
		Centro = { X = 0, Z = 0 },
		Forma = "circular",
		Raio = RaioIlha,
		Lados = 24,
		AnguloInicial = 0,
	},
	[2] = {
		Nome = "Vale Esmeralda",
		Centro = { X = 0, Z = 300 },
		Forma = "hexagonal",
		Raio = RaioIlha,
		Lados = 6,
		-- Vertice no norte e no sul: as duas pontes nascem exatamente no raio 133.
		AnguloInicial = 90,
	},
	[3] = {
		Nome = "Nucleo Abissal",
		Centro = { X = 0, Z = 600 },
		Forma = "octogonal",
		Raio = RaioIlha,
		Lados = 8,
		-- Vertices nos eixos: a boca sul (ponte 2) tambem cai no raio 133.
		AnguloInicial = 0,
	},
}

-- Anexo VIP: octogono proprio, fora do raio 133 da Z1, ligado por um colo.
-- Centro em Z = -162: borda norte -136, 3 studs fora da borda sul da Z1 (-133).
local AnexoVIP: AnexoVip = {
	Nome = "SalaVIP",
	Centro = { X = 0, Z = -162 },
	Forma = "octogonal",
	Raio = 26,
	Lados = 8,
	-- Faces norte/sul planas: o colo encaixa numa aresta, nao num bico.
	AnguloInicial = 22.5,
	Colo = { Largura = 12, Comprimento = 24, Centro = { X = 0, Z = -134.5 } },
}

-- Arco civico por zona: 5 estacoes em raio 92, viradas para a praca.
local ArcCivico: { [number]: ArcoCivico } = {
	[1] = { Raio = RaioEstacao, AnguloInicial = 160, AnguloFinal = 300 },
	[2] = { Raio = RaioEstacao, AnguloInicial = 130, AnguloFinal = 270 },
	[3] = { Raio = RaioEstacao, AnguloInicial = 40, AnguloFinal = 240 },
}

-- Coordenada polar no plano XZ; graus entram, studs saem.
local function polar(centroX: number, centroZ: number, raio: number, graus: number): (number, number)
	local rad = math.rad(graus)
	return centroX + math.cos(rad) * raio, centroZ + math.sin(rad) * raio
end

local Pontos: { Ponto } = {}

-- Praca central da Z1: ancora do spawn e das distancias da zona.
table.insert(Pontos, { Nome = "PracaCentral", Tipo = "praca", X = 0, Z = 0 })

-- Estacoes do arco civico: mesmo nome de sempre, angulo novo.
local EstacoesPorZona: { [number]: { { Nome: string, Tipo: string, Angulo: number } } } = {
	[1] = {
		{ Nome = "Forja", Tipo = "forja", Angulo = 160 },
		{ Nome = "Bancada", Tipo = "bancada", Angulo = 195 },
		{ Nome = "Fusao", Tipo = "fusao", Angulo = 230 },
		{ Nome = "AltarRebirth", Tipo = "altar", Angulo = 265 },
		{ Nome = "OvoPedra", Tipo = "ovo", Angulo = 300 },
	},
	[2] = {
		{ Nome = "ForjaZ2", Tipo = "forja", Angulo = 130 },
		{ Nome = "BancadaZ2", Tipo = "bancada", Angulo = 165 },
		{ Nome = "FusaoZ2", Tipo = "fusao", Angulo = 200 },
		{ Nome = "AltarZ2", Tipo = "altar", Angulo = 235 },
		{ Nome = "OvoCristalino", Tipo = "ovo", Angulo = 270 },
	},
	[3] = {
		{ Nome = "ForjaZ3", Tipo = "forja", Angulo = 40 },
		{ Nome = "BancadaZ3", Tipo = "bancada", Angulo = 80 },
		{ Nome = "FusaoZ3", Tipo = "fusao", Angulo = 125 },
		{ Nome = "AltarZ3", Tipo = "altar", Angulo = 170 },
		{ Nome = "OvoCosmico", Tipo = "ovo", Angulo = 240 },
	},
}
for zona = 1, 3 do
	local centro = CentroZona[zona]
	for _, estacao in ipairs(EstacoesPorZona[zona]) do
		local x, z = polar(centro.X, centro.Z, RaioEstacao, estacao.Angulo)
		table.insert(Pontos, {
			Nome = estacao.Nome,
			Tipo = estacao.Tipo,
			X = x,
			Z = z,
			-- Rot aponta para a praca (angulo + 180).
			Rot = (estacao.Angulo + 180) % 360,
		})
	end
end

-- VIP no centro do anexo, de frente para a ilha (norte).
table.insert(Pontos, { Nome = "SalaVIP", Tipo = "vip", X = 0, Z = -162, Rot = 180 })

-- Casas: coordenadas originais * 1,4 e raio final <= 133 (conferencia no rodape).
table.insert(Pontos, { Nome = "Casa1", Tipo = "casa", X = -86.8, Z = -81.2, Rot = 30 })
table.insert(Pontos, { Nome = "Casa2", Tipo = "casa", X = 89.6, Z = -84, Rot = -30 })
table.insert(Pontos, { Nome = "Casa3", Tipo = "casa", X = -92.4, Z = 81.2, Rot = -120 })
table.insert(Pontos, { Nome = "Casa4", Tipo = "casa", X = -98, Z = 375.2, Rot = 60 })
table.insert(Pontos, { Nome = "Casa5", Tipo = "casa", X = 100.8, Z = 375.2, Rot = -60 })
-- Casa6/7: o * 1,4 puro dava 142/138 (fora de 133); recuadas para ~126/123.
table.insert(Pontos, { Nome = "Casa6", Tipo = "casa", X = -100.8, Z = 676, Rot = 120 })
table.insert(Pontos, { Nome = "Casa7", Tipo = "casa", X = 98, Z = 674, Rot = -120 })

-- Jazidas: 3 discos de raio 20 por ilha, no cinturao 55.
-- Angulos escolhidos nos vaos do arco civico (>= 17,5 graus de qualquer estacao).
local JazidasAngulo: { [number]: { number } } = {
	[1] = { 177.5, 247.5, 317.5 },
	[2] = { 147.5, 217.5, 287.5 },
	[3] = { 60, 145, 310 },
}
for zona = 1, 3 do
	local centro = CentroZona[zona]
	for i, angulo in ipairs(JazidasAngulo[zona]) do
		local x, z = polar(centro.X, centro.Z, RaioJazida, angulo)
		table.insert(Pontos, {
			Nome = "JazidaZ" .. zona .. "_" .. i,
			Tipo = "jazida",
			X = x,
			Z = z,
			Rot = angulo,
			Raio = JazidaRaio,
		})
	end
end

-- Pontes: vao de 14 x 34 entre as ilhas, Z fixo 150 e 450.
for i, z in ipairs(PontesZ) do
	table.insert(Pontos, { Nome = "Ponte" .. i, Tipo = "ponte", X = 0, Z = z })
end

-- Obeliscos Z3: 4 diagonais recuadas (22,5 graus) no raio 109,2 (78 * 1,4).
for i, angulo in ipairs({ 22.5, 112.5, 202.5, 292.5 }) do
	local x, z = polar(0, 600, 109.2, angulo)
	table.insert(Pontos, { Nome = "ObeliscoZ3_" .. i, Tipo = "obelisco", X = x, Z = z, Rot = angulo })
end

-- Meteoros: 3 discos de risco, um por zona, longe de estacao/jazida.
-- Nao viram Ponto: o builder desenha a marca no chao a partir daqui.
local Meteoros: { Meteoro } = {
	{ X = 98, Z = 0, Raio = 20 },
	{ X = 98, Z = 313.6, Raio = 20 },
	{ X = 92.4, Z = 604.8, Raio = 20 },
}

-- Ilhas satélites decorativas: escala, altitude, giro e detalhe variados.
local Satelites: { Satelite } = {
	{ X = -308, Z = 156.8, Raio = 25, Altura = 28, RotY = 0, Detalhe = "cristal" },
	{ X = 308, Z = 156.8, Raio = 19, Altura = 10, RotY = 40, Detalhe = "arvore" },
	{ X = -336, Z = 470.4, Raio = 27, Altura = -6, RotY = 80, Detalhe = "cristal" },
	{ X = 336, Z = 470.4, Raio = 20, Altura = 40, RotY = 120, Detalhe = "arvore" },
	{ X = -280, Z = -84, Raio = 22, Altura = 20, RotY = 160, Detalhe = "cristal" },
	{ X = 280, Z = -84, Raio = 25, Altura = 4, RotY = 200, Detalhe = "arvore" },
	{ X = 0, Z = 856.8, Raio = 31, Altura = 34, RotY = 240, Detalhe = "cristal" },
	{ X = -364, Z = 784, Raio = 22, Altura = -8, RotY = 300, Detalhe = "arvore" },
}

-- Portais de zona (GameConfig.Portais): moram no meio das pontes 150 e 450.
-- Nao entram em Pontos (o builder os cria pelo Config); servem de keep-out.
local Portais: { { X: number, Z: number } } = {
	{ X = 0, Z = 150 },
	{ X = 0, Z = 450 },
}

-- ===== Barreiras anti-void =====
-- Retangulos axis-aligned: cada aresta do poligono vira uma escadinha fina.
-- O builder desenha paredes invisiveis e sela o resto com o piso de resgate.
local Limites: { Limite } = {}

local function muralha(
	centroX: number,
	centroZ: number,
	raio: number,
	lados: number,
	anguloInicial: number,
	ignorar: ((number, number) -> boolean)?
)
	for i = 0, lados - 1 do
		local a1 = math.rad(anguloInicial + i * 360 / lados)
		local a2 = math.rad(anguloInicial + (i + 1) * 360 / lados)
		local x1 = centroX + math.cos(a1) * raio
		local z1 = centroZ + math.sin(a1) * raio
		local x2 = centroX + math.cos(a2) * raio
		local z2 = centroZ + math.sin(a2) * raio
		local dx = x2 - x1
		local dz = z2 - z1
		local comprimento = math.sqrt(dx * dx + dz * dz)
		local passos = math.max(1, math.ceil(comprimento / PassoBarreira))
		for s = 1, passos do
			local t = (s - 0.5) / passos
			local mx = x1 + dx * t
			local mz = z1 + dz * t
			if not ignorar or not ignorar(mx, mz) then
				table.insert(Limites, {
					X = mx,
					Z = mz,
					Largura = math.abs(dx) / passos + EspessuraBarreira,
					Profundidade = math.abs(dz) / passos + EspessuraBarreira,
				})
			end
		end
	end
end

-- Boca de ponte: nao fecha o vao central (|X| <= 12) das cabeceiras.
local function ignorarCabeceira(centroZ: number): (number, number) -> boolean
	return function(mx: number, mz: number): boolean
		if math.abs(mx) > 12 then
			return false
		end
		local norte = math.abs(mz - (centroZ + Borda)) < 6
		local sul = math.abs(mz - (centroZ - Borda)) < 6
		if centroZ == 0 then
			return norte
		elseif centroZ == 300 then
			return norte or sul
		elseif centroZ == 600 then
			return sul
		end
		return false
	end
end

for i = 1, 3 do
	local ilha = Ilhas[i]
	muralha(ilha.Centro.X, ilha.Centro.Z, Borda, ilha.Lados, ilha.AnguloInicial, ignorarCabeceira(ilha.Centro.Z))
end

-- Anexo VIP: fechado, menos a boca norte onde o colo encaixa.
local raioMuralhaAnexo = AnexoVIP.Raio + 1
local apotemaAnexo = raioMuralhaAnexo * math.cos(math.pi / AnexoVIP.Lados)
local norteAnexo = AnexoVIP.Centro.Z + apotemaAnexo
muralha(
	AnexoVIP.Centro.X,
	AnexoVIP.Centro.Z,
	raioMuralhaAnexo,
	AnexoVIP.Lados,
	AnexoVIP.AnguloInicial,
	function(mx: number, mz: number): boolean
		return math.abs(mx) <= 12 and math.abs(mz - norteAnexo) < 6
	end
)

-- Colo do VIP: duas paredes laterais de 24 de comprimento.
local coloZ = AnexoVIP.Colo.Centro.Z
local coloX = AnexoVIP.Colo.Largura / 2 + 1
table.insert(Limites, {
	X = -coloX,
	Z = coloZ,
	Largura = 2,
	Profundidade = AnexoVIP.Colo.Comprimento + 4,
})
table.insert(Limites, {
	X = coloX,
	Z = coloZ,
	Largura = 2,
	Profundidade = AnexoVIP.Colo.Comprimento + 4,
})

-- Vao das pontes: corrimao solido dos dois lados, passagem central aberta.
for _, z in ipairs(PontesZ) do
	local lado = PonteLargura / 2 + 1
	table.insert(Limites, { X = -lado, Z = z, Largura = 2, Profundidade = PonteComprimento + 6 })
	table.insert(Limites, { X = lado, Z = z, Largura = 2, Profundidade = PonteComprimento + 6 })
end

-- Cores de desenho por tipo (clamp de tom: nada de branco estourado).
local CORES: { [string]: Color3 } = {
	forja = Color3.fromRGB(255, 150, 60),
	ovo = Color3.fromRGB(255, 220, 90),
	bancada = Color3.fromRGB(80, 170, 255),
	fusao = Color3.fromRGB(255, 140, 200),
	altar = Color3.fromRGB(170, 110, 255),
	vip = Color3.fromRGB(255, 215, 110),
	cristal = Color3.fromRGB(90, 235, 250),
	casa = Color3.fromRGB(150, 150, 158),
	ponte = Color3.fromRGB(240, 244, 252),
	praca = Color3.fromRGB(200, 206, 220),
	obelisco = Color3.fromRGB(190, 160, 255),
	jazida = Color3.fromRGB(120, 210, 160),
}

-- Zona mais proxima do ponto, medida no plano XZ (ignora altura).
local function ZonaDe(ponto: Ponto): number
	local zona = 1
	local melhor = math.huge
	for i = 1, 3 do
		local centro = CentroZona[i]
		local dx = ponto.X - centro.X
		local dz = ponto.Z - centro.Z
		local d = dx * dx + dz * dz
		if d < melhor then
			melhor = d
			zona = i
		end
	end
	return zona
end

local function distancia(a: Ponto, b: Ponto): number
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Tipo de desenho do ponto; desconhecido cai no cinza de casa.
local function Cor(tipo: string): Color3
	return CORES[tipo] or CORES.casa
end

-- Estacoes do arco civico (forja, bancada, fusao, altar e ovo).
local TIPOS_ESTACAO: { [string]: boolean } = {
	forja = true,
	bancada = true,
	fusao = true,
	altar = true,
	ovo = true,
}
local function ehEstacao(p: Ponto): boolean
	return TIPOS_ESTACAO[p.Tipo] == true
end

-- Disco ocupado no chao: so a jazida declara raio hoje.
local function raioDe(p: Ponto): number
	return p.Raio or 0
end

-- Pares isentos: cristal x cristal e cristal x obelisco dividem o mesmo anel.
local function parIgnorado(a: Ponto, b: Ponto): boolean
	if a.Tipo == "cristal" and b.Tipo == "cristal" then
		return true
	end
	if a.Tipo == "cristal" and b.Tipo == "obelisco" then
		return true
	end
	if a.Tipo == "obelisco" and b.Tipo == "cristal" then
		return true
	end
	return false
end

-- Distancia minima entre dois centros, ja descontando os discos das jazidas.
-- Jazida x jazida: 40 (20 + 20). Jazida x resto: 18 + 20 = 38.
local function minimoEntre(a: Ponto, b: Ponto): number
	if a.Tipo == "jazida" and b.Tipo == "jazida" then
		return 2 * JazidaRaio
	end
	if a.Tipo == "jazida" or b.Tipo == "jazida" then
		return DistanciaOutros + JazidaRaio
	end
	if ehEstacao(a) and ehEstacao(b) then
		return DistanciaMinima
	end
	return DistanciaOutros
end

-- Lista legivel de tudo que viola a planta: par, meteoro, satelite, cabeca.
local function Conflitos(): { string }
	local conflitos: { string } = {}

	for i = 1, #Pontos do
		local a = Pontos[i]
		for j = i + 1, #Pontos do
			local b = Pontos[j]
			if not parIgnorado(a, b) then
				local d = distancia(a, b)
				local minimo = minimoEntre(a, b)
				if d < minimo - MARGEM then
					table.insert(conflitos, string.format("%s x %s: d=%.2f < %d", a.Nome, b.Nome, d, minimo))
				end
			end
		end
	end

	for i, meteoro in ipairs(Meteoros) do
		for _, p in ipairs(Pontos) do
			local dx = p.X - meteoro.X
			local dz = p.Z - meteoro.Z
			if math.sqrt(dx * dx + dz * dz) - raioDe(p) < meteoro.Raio - MARGEM then
				table.insert(conflitos, string.format("Meteoro%d contem %s", i, p.Nome))
			end
		end
	end

	for i = 1, #Satelites do
		local a = Satelites[i]
		for zona = 1, 3 do
			local centro = CentroZona[zona]
			local dx = a.X - centro.X
			local dz = a.Z - centro.Z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < RaioIlha + 18 - MARGEM then
				table.insert(conflitos, string.format("Satelite%d sobre Zona%d: d=%.1f", i, zona, d))
			end
		end
		local dAnexo = math.sqrt((a.X - AnexoVIP.Centro.X) ^ 2 + (a.Z - AnexoVIP.Centro.Z) ^ 2)
		if dAnexo < AnexoVIP.Raio + 18 - MARGEM then
			table.insert(conflitos, string.format("Satelite%d sobre SalaVIP: d=%.1f", i, dAnexo))
		end
		for j = i + 1, #Satelites do
			local b = Satelites[j]
			local d = math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
			if d < a.Raio + b.Raio + 10 - MARGEM then
				table.insert(conflitos, string.format("Satelite%d x Satelite%d: d=%.1f", i, j, d))
			end
		end
	end

	for _, z in ipairs(PontesZ) do
		for _, p in ipairs(Pontos) do
			-- O proprio ponto da ponte mora na cabeceira: ele nao ocupa o vao.
			if p.Tipo ~= "ponte" and math.abs(p.X) <= 10 and math.abs(p.Z - z) < 12 then
				table.insert(conflitos, string.format("Cabecceira de %d ocupada por %s", z, p.Nome))
			end
		end
	end

	-- Jazidas: cinturao 55, disco de 20 inteiramente dentro da ilha.
	for _, p in ipairs(Pontos) do
		if p.Tipo == "jazida" then
			local centro = CentroZona[ZonaDe(p)]
			local dx = p.X - centro.X
			local dz = p.Z - centro.Z
			local r = math.sqrt(dx * dx + dz * dz)
			if math.abs(r - RaioJazida) > MARGEM then
				table.insert(conflitos, string.format("%s fora do cinturao %.0f: r=%.1f", p.Nome, RaioJazida, r))
			end
			if r + raioDe(p) > RaioIlha + MARGEM then
				table.insert(conflitos, string.format("%s vaza a ilha: r+raio=%.1f", p.Nome, r + raioDe(p)))
			end
			-- Portais (centro das pontes): keep-out 18 + raio do disco.
			for _, portal in ipairs(Portais) do
				local pdx = p.X - portal.X
				local pdz = p.Z - portal.Z
				local pd = math.sqrt(pdx * pdx + pdz * pdz)
				if pd < DistanciaOutros + raioDe(p) - MARGEM then
					table.insert(conflitos, string.format("%s x Portal(%.0f): d=%.1f", p.Nome, portal.Z, pd))
				end
			end
		end
	end

	local centroZ1 = CentroZona[1]
	local dAnexo = math.sqrt((AnexoVIP.Centro.X - centroZ1.X) ^ 2 + (AnexoVIP.Centro.Z - centroZ1.Z) ^ 2)
	if dAnexo - AnexoVIP.Raio <= RaioIlha - MARGEM then
		table.insert(conflitos, string.format("SalaVIP invade RaioIlha: d=%.1f", dAnexo))
	end

	local norteColo = AnexoVIP.Colo.Centro.Z + AnexoVIP.Colo.Comprimento / 2
	local sulColo = AnexoVIP.Colo.Centro.Z - AnexoVIP.Colo.Comprimento / 2
	if norteColo < -RaioIlha + MARGEM then
		table.insert(conflitos, "Colo VIP nao toca a ilha")
	end
	if sulColo > AnexoVIP.Centro.Z + AnexoVIP.Raio - MARGEM then
		table.insert(conflitos, "Colo VIP nao toca o anexo")
	end

	return conflitos
end

-- Validacao booleana + lista legivel para log de boot.
local function Validar(): (boolean, { string })
	local conflitos = Conflitos()
	return #conflitos == 0, conflitos
end

local function minimoEstacoes(): number
	local menor = math.huge
	for i = 1, #Pontos do
		local a = Pontos[i]
		if ehEstacao(a) then
			for j = i + 1, #Pontos do
				local b = Pontos[j]
				if ehEstacao(b) then
					local d = distancia(a, b)
					if d < menor then
						menor = d
					end
				end
			end
		end
	end
	return menor
end

local function menorPar(): (number, string)
	local menor = math.huge
	local par = "-"
	for i = 1, #Pontos do
		local a = Pontos[i]
		for j = i + 1, #Pontos do
			local b = Pontos[j]
			if not parIgnorado(a, b) then
				local d = distancia(a, b)
				if d < menor then
					menor = d
					par = a.Nome .. " x " .. b.Nome
				end
			end
		end
	end
	return menor, par
end

local function contarTipo(tipo: string): number
	local total = 0
	for _, p in ipairs(Pontos) do
		if p.Tipo == tipo then
			total += 1
		end
	end
	return total
end

-- Uma linha por verificacao: o QA imprime isso no boot.
local function Resumo(): { string }
	local menorGeral, parGeral = menorPar()
	local conflitos = Conflitos()
	local anexoOk = true
	for _, linha in ipairs(conflitos) do
		if string.find(linha, "SalaVIP") or string.find(linha, "Colo VIP") then
			anexoOk = false
		end
	end
	return {
		string.format("estacoes_separacao_min=%.2f", minimoEstacoes()),
		string.format("pontos_separacao_min=%.2f (%s)", menorGeral, parGeral),
		string.format("pontos_total=%d", #Pontos),
		string.format("jazidas=%d (raio_discurso=%.0f, cinturao=%.0f)", contarTipo("jazida"), JazidaRaio, RaioJazida),
		string.format("cristais=%d (Fase 3B sorteia dentro das jazidas)", contarTipo("cristal")),
		string.format("meteoros=%d", #Meteoros),
		string.format("satelites=%d", #Satelites),
		string.format("limites=%d", #Limites),
		string.format("anexo_vip=%s", if anexoOk then "ok" else "falhou"),
		string.format("validacao=%s", if #conflitos == 0 then "ok" else "falhou"),
	}
end

-- Distancias medidas nesta planta (pares nao isentos, plano XZ):
--   Estacao x estacao: minima 55,33 (r 92, passo angular de 35 graus).
--   Menor par geral: 27,79 (FusaoZ3 x ObeliscoZ3_2) - acima de 18.
--   Jazida x estacao: 42,86 no pior caso (17,5 graus, r 55/92) - acima de 38.
--   Jazida x jazida: >= 63,0 (70 graus de separacao no cinturao 55) - acima de 40.
--   Jazidas: 3 por ilha em r 55, angulos 177,5/247,5/317,5 (Z1),
--            147,5/217,5/287,5 (Z2) e 60/145/310 (Z3) - todas fora do arco civico.
--   Casas: maior raio 126,2 (Casa6, centro Z 600) - dentro de 133.
--   Meteoros (r 20): discos em r 98/98,9/92,5, sem conter jazida.
--   Satelites: 8, o mais perto de uma ilha fica a 257 (Z3) e a 291 do VIP.
--   Anexo VIP: centro Z -162, borda norte -136 > -133; colo cobre -122,5..-146,5.
--   Cabecceiras 150/450: nenhum ponto em |X| <= 10 e |Z - ponte| < 12.

local Blueprint = {
	Pontos = Pontos,
	Ilhas = Ilhas,
	AnexoVIP = AnexoVIP,
	ArcCivico = ArcCivico,
	Meteoros = Meteoros,
	Satelites = Satelites,
	Portais = Portais,
	Limites = Limites,
	PontesZ = PontesZ,
	DistanciaMinima = DistanciaMinima,
	DistanciaOutros = DistanciaOutros,
	RaioIlha = RaioIlha,
	RaioEstacao = RaioEstacao,
	RaioJazida = RaioJazida,
	RaioJazidaDisco = JazidaRaio,
	PonteLargura = PonteLargura,
	PonteComprimento = PonteComprimento,
	CentroZona = CentroZona,
	Cor = Cor,
	Conflitos = Conflitos,
	Validar = Validar,
	ZonaDe = ZonaDe,
	Resumo = Resumo,
}

return Blueprint
