--!strict
-- Blueprint: fonte unica de verdade do layout do Aether Forge.
-- Sem math.random: todo ponto nasce de coordenada fixa ou de seno/cosseno.
-- Ilhas expandidas: raio 95, centros em Z = 0 / 224 / 448 (espelha GameConfig.Zonas).
-- Escala metrica: 1 stud ~ 0,28 m; todas as distancias abaixo estao em studs.

export type Ponto = {
	Nome: string,
	Tipo: string,
	X: number,
	Z: number,
	-- Rot em graus no eixo Y (converta com math.rad antes de aplicar em CFrame).
	Rot: number?,
}

-- Distancia minima aceitavel entre dois pontos (centro a centro).
local DistanciaMinima = 18

-- Raio fisico de cada ilha: 190 studs de diametro, ilhas vizinhas separadas por 34.
local RaioIlha = 95

-- Margem anti-arredondamento: cos/sin podem devolver 17,9999 onde o real e 18.
local MARGEM = 1e-3

-- Anel de cristais: angulos fixos (graus) + raios ciclicos, nunca aleatorios.
local function anel(prefixo: string, centroZ: number, angulos: { number }, raios: { number }): { Ponto }
	local pontos: { Ponto } = {}
	for i, angulo in ipairs(angulos) do
		local raio = raios[(i - 1) % #raios + 1]
		local rad = math.rad(angulo)
		table.insert(pontos, {
			Nome = prefixo .. "_" .. i,
			Tipo = "cristal",
			X = math.cos(rad) * raio,
			Z = centroZ + math.sin(rad) * raio,
			Rot = (i * 37) % 360,
		})
	end
	return pontos
end

-- Tabela de pontos: so coordenadas, sem pecas. A Fase 3 consome isto.
-- Cada ilha tem as 5 estacoes (forja, bancada, fusao, altar e ovo); sem praca de passes.
local Pontos: { Ponto } = {
	-- ===== Zona 1 (centro 0): Clareira Inicial =====
	-- Praca central: spawn invisivel, ancora das distancias da zona.
	{ Nome = "PracaCentral", Tipo = "praca", X = 0, Z = 0 },
	-- Norte: forja olhando para o centro (Rot 180 = +Z).
	{ Nome = "Forja", Tipo = "forja", X = 0, Z = -54, Rot = 180 },
	-- Leste: bancada no eixo X e fusao em nicho fora do corredor da ponte.
	{ Nome = "Bancada", Tipo = "bancada", X = 50, Z = 0, Rot = 90 },
	{ Nome = "Fusao", Tipo = "forja", X = 54, Z = -36, Rot = 119 },
	-- Oeste: altar de rebirth e ovo de pedra, ambos voltados para a praca.
	{ Nome = "AltarRebirth", Tipo = "altar", X = -50, Z = 0, Rot = 270 },
	{ Nome = "OvoPedra", Tipo = "ovo", X = -46, Z = 36, Rot = -59 },
	-- Sudeste interno: Sala VIP em terraco proprio, de frente para o centro.
	-- (50,50) = r 70,7: santuario de 34 e terraco de 44 cabem inteiros no raio 95.
	{ Nome = "SalaVIP", Tipo = "vip", X = 50, Z = 50, Rot = 45 },
	-- Casas recuadas: todas dentro do raio 95 (ver conferencia no fim da tabela).
	{ Nome = "Casa1", Tipo = "casa", X = -62, Z = -58, Rot = 30 },
	{ Nome = "Casa2", Tipo = "casa", X = 64, Z = -60, Rot = -30 },
	{ Nome = "Casa3", Tipo = "casa", X = -66, Z = 58, Rot = -120 },

	-- ===== Zona 2 (centro 224): Vale Esmeralda =====
	-- Estacoes espelhadas no eixo X; ovo ao sul, altar ao norte.
	{ Nome = "ForjaZ2", Tipo = "forja", X = -50, Z = 224, Rot = -90 },
	{ Nome = "BancadaZ2", Tipo = "bancada", X = 50, Z = 224, Rot = 90 },
	{ Nome = "FusaoZ2", Tipo = "forja", X = 54, Z = 190, Rot = 119 },
	{ Nome = "AltarZ2", Tipo = "altar", X = 0, Z = 276, Rot = 180 },
	{ Nome = "OvoCristalino", Tipo = "ovo", X = 0, Z = 166, Rot = 0 },
	{ Nome = "Casa4", Tipo = "casa", X = -70, Z = 268, Rot = 60 },
	{ Nome = "Casa5", Tipo = "casa", X = 72, Z = 268, Rot = -60 },

	-- ===== Zona 3 (centro 448): Nucleo Abissal =====
	{ Nome = "ForjaZ3", Tipo = "forja", X = 0, Z = 392, Rot = 180 },
	{ Nome = "BancadaZ3", Tipo = "bancada", X = 50, Z = 448, Rot = 90 },
	{ Nome = "FusaoZ3", Tipo = "forja", X = 54, Z = 414, Rot = 119 },
	{ Nome = "AltarZ3", Tipo = "altar", X = -50, Z = 448, Rot = 270 },
	{ Nome = "OvoCosmico", Tipo = "ovo", X = 0, Z = 506, Rot = 0 },
	{ Nome = "Casa6", Tipo = "casa", X = -72, Z = 500, Rot = 120 },
	{ Nome = "Casa7", Tipo = "casa", X = 70, Z = 498, Rot = -120 },

	-- ===== Pontes: 14 de largura x 34 de comprimento (ver constantes abaixo) =====
	{ Nome = "Ponte1", Tipo = "ponte", X = 0, Z = 112 },
	{ Nome = "Ponte2", Tipo = "ponte", X = 0, Z = 336 },
}

-- Cristais Z1: anel de 12 a cada 30 graus no raio 34 (respeita as estacoes dos eixos).
local cristaisZ1 = anel("Cristal_Z1", 0, { 15, 45, 75, 105, 135, 165, 195, 225, 255, 285, 315, 345 }, { 34 })
-- Cristais Z2: 10 no raio 30, com vazio nos eixos X (0) e Y (180) onde ficam as estacoes.
local cristaisZ2 = anel("Cristal_Z2", 224, { 40, 65, 90, 115, 140, 220, 245, 270, 295, 320 }, { 30 })
-- Cristais Z3: mesmo anel da Z1; as 5 estacoes ficam fora do raio 34.
local cristaisZ3 = anel("Cristal_Z3", 448, { 15, 45, 75, 105, 135, 165, 195, 225, 255, 285, 315, 345 }, { 34 })
for _, lista in ipairs({ cristaisZ1, cristaisZ2, cristaisZ3 }) do
	for _, ponto in ipairs(lista) do
		table.insert(Pontos, ponto)
	end
end

-- Obeliscos Z3: 4 diagonais recuadas (22,5 graus) no raio 78, longe das casas.
for i, angulo in ipairs({ 22.5, 112.5, 202.5, 292.5 }) do
	local rad = math.rad(angulo)
	table.insert(Pontos, {
		Nome = "ObeliscoZ3_" .. i,
		Tipo = "obelisco",
		X = math.cos(rad) * 78,
		Z = 448 + math.sin(rad) * 78,
		Rot = angulo,
	})
end

-- Pares mais proximos desta tabela (calculados com cos/sin, todos >= 18):
--   Bancada x Cristal_Z1_1 = 19,28  |  Bancada x Cristal_Z1_12 = 19,28
--   AltarRebirth x Cristal_Z1_6 = 19,28  |  AltarRebirth x Cristal_Z1_7 = 19,28
--   BancadaZ3 x Cristal_Z3_1 = 19,28  |  AltarZ3 x Cristal_Z3_6 = 19,28
--   Casa7 x ObeliscoZ3_1 = 20,26  |  OvoCosmico x ObeliscoZ3_2 = 33,12
-- Raio de cada casa (nenhuma passa de 90):
--   Casa1 (-62,-58) r = 84,9 | Casa2 (64,-60) r = 87,7 | Casa3 (-66,58) r = 87,9
--   Casa4 (-70,268) r = 82,7 | Casa5 (72,268) r = 84,4 | Casa6 (-72,500) r = 88,8
--   Casa7 (70,498) r = 86,0
-- Obeliscos recuados para 22,5 / 112,5 / 202,5 / 292,5 graus: Conflitos() fica vazio.

-- Cores de desenho por tipo (clamp de tom: nada de branco estourado).
local CORES: { [string]: Color3 } = {
	forja = Color3.fromRGB(255, 150, 60),
	ovo = Color3.fromRGB(255, 220, 90),
	bancada = Color3.fromRGB(80, 170, 255),
	altar = Color3.fromRGB(170, 110, 255),
	vip = Color3.fromRGB(255, 215, 110),
	cristal = Color3.fromRGB(90, 235, 250),
	casa = Color3.fromRGB(150, 150, 158),
	ponte = Color3.fromRGB(240, 244, 252),
	praca = Color3.fromRGB(200, 206, 220),
	obelisco = Color3.fromRGB(190, 160, 255),
}

-- Centros das zonas: espelham GameConfig.Zonas, sem require (modulo folha).
local CentroZona: { [number]: Vector3 } = {
	[1] = Vector3.new(0, 0, 0),
	[2] = Vector3.new(0, 0, 224),
	[3] = Vector3.new(0, 0, 448),
}

-- Cor de desenho do ponto; tipo desconhecido cai no cinza de casa.
local function Cor(tipo: string): Color3
	return CORES[tipo] or CORES.casa
end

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

-- Lista "A x B: d=..." para todo par abaixo da distancia minima.
local function Conflitos(): { string }
	local conflitos: { string } = {}
	for i = 1, #Pontos do
		for j = i + 1, #Pontos do
			local a = Pontos[i]
			local b = Pontos[j]
			if not parIgnorado(a, b) then
				local dx = a.X - b.X
				local dz = a.Z - b.Z
				local d = math.sqrt(dx * dx + dz * dz)
				if d < DistanciaMinima - MARGEM then
					table.insert(conflitos, string.format("%s x %s: d=%.2f", a.Nome, b.Nome, d))
				end
			end
		end
	end
	return conflitos
end

-- Validacao booleana + lista legivel para log de boot.
local function Validar(): (boolean, { string })
	local conflitos = Conflitos()
	return #conflitos == 0, conflitos
end

local Blueprint = {
	Pontos = Pontos,
	DistanciaMinima = DistanciaMinima,
	RaioIlha = RaioIlha,
	PonteLargura = 14,
	PonteComprimento = 34,
	CentroZona = CentroZona,
	Cor = Cor,
	Conflitos = Conflitos,
	Validar = Validar,
	ZonaDe = ZonaDe,
}

return Blueprint
