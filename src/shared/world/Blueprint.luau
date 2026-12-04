--!strict
-- Blueprint: fonte unica de verdade do layout do Aether Forge.
-- Sem math.random: todo ponto nasce de coordenada fixa ou de seno/cosseno.
-- Zona 1 em (0,0), Zona 2 em (0,180), Zona 3 em (0,360) — espelha GameConfig.Zonas.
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
local Pontos: { Ponto } = {
	-- ===== Zona 1: Clareira Inicial =====
	-- Praca central: spawn invisivel, ancora das distancias da zona.
	{ Nome = "PracaCentral", Tipo = "praca", X = 0, Z = 0 },
	-- Norte: forja olhando para o centro (Rot 180 = +Z).
	{ Nome = "Forja", Tipo = "forja", X = 0, Z = -30, Rot = 180 },
	-- Leste: bancada virada para o centro (Rot 90 = -X) e fusao em nicho fora do corredor.
	{ Nome = "Bancada", Tipo = "bancada", X = 34, Z = 0, Rot = 90 },
	{ Nome = "Fusao", Tipo = "forja", X = 40, Z = -22, Rot = 119 },
	-- Oeste: altar e ovo de pedra; ambos voltados para a praca.
	-- Ovo em Z = 18 (e nao 14): em Z = 14 ficava a 14,6 do altar, abaixo do minimo.
	{ Nome = "AltarRebirth", Tipo = "altar", X = -34, Z = 0, Rot = 270 },
	{ Nome = "OvoPedra", Tipo = "ovo", X = -30, Z = 18, Rot = -59 },
	-- Sudoeste: pavilhao aberto dos game passes (4 totens ficam a cargo da Fase 3).
	{ Nome = "PracaGamePasses", Tipo = "gamepass", X = -40, Z = 40, Rot = -45 },
	-- Sudeste externo: Sala VIP em terraco proprio, de frente para o centro.
	{ Nome = "SalaVIP", Tipo = "vip", X = 46, Z = 46, Rot = 45 },
	-- Casas apenas nos cantos livres, fora do anel de cristais e das pracas.
	{ Nome = "Casa1", Tipo = "casa", X = -72, Z = -62, Rot = 30 },
	{ Nome = "Casa2", Tipo = "casa", X = 74, Z = -62, Rot = -30 },
	{ Nome = "Casa3", Tipo = "casa", X = -74, Z = 68, Rot = -120 },

	-- ===== Zona 2: Vale Esmeralda =====
	-- Forja e ovo separados por 52 studs no eixo X (centros em -26 e +26).
	{ Nome = "ForjaZ2", Tipo = "forja", X = -26, Z = 180, Rot = -90 },
	{ Nome = "OvoCristalino", Tipo = "ovo", X = 26, Z = 180, Rot = 90 },

	-- ===== Zona 3: Nucleo Abissal =====
	{ Nome = "ForjaZ3", Tipo = "forja", X = 0, Z = 334, Rot = 180 },
	{ Nome = "OvoCosmico", Tipo = "ovo", X = 0, Z = 386, Rot = 0 },

	-- ===== Pontes: 12 de largura x 34 de comprimento (ver constantes abaixo) =====
	{ Nome = "Ponte1", Tipo = "ponte", X = 0, Z = 90 },
	{ Nome = "Ponte2", Tipo = "ponte", X = 0, Z = 270 },
}

-- Cristais Z1: setores livres entre as estacoes (0, 149, 180, 270 e 331 graus).
local cristaisZ1 = anel("Cristal_Z1", 0, { 40, 58, 76, 94, 112, 214, 223, 232 }, { 18, 27, 36 })
-- Cristais Z2: 55 graus de folga das estacoes do eixo X (0 e 180).
local cristaisZ2 = anel("Cristal_Z2", 180, { 55, 75, 95, 115, 235, 255, 275, 295 }, { 20, 30 })
-- Cristais Z3: 55 graus de folga das estacoes do eixo Z (90 e 270).
local cristaisZ3 = anel("Cristal_Z3", 360, { 145, 162, 180, 198, 215, 325, 342, 0, 18, 36 }, { 22, 34 })
for _, lista in ipairs({ cristaisZ1, cristaisZ2, cristaisZ3 }) do
	for _, ponto in ipairs(lista) do
		table.insert(Pontos, ponto)
	end
end

-- Obeliscos Z3: 4 diagonais no raio 58, marco visual do Nucleo Abissal.
for i, angulo in ipairs({ 45, 135, 225, 315 }) do
	local rad = math.rad(angulo)
	table.insert(Pontos, {
		Nome = "ObeliscoZ3_" .. i,
		Tipo = "obelisco",
		X = math.cos(rad) * 58,
		Z = 360 + math.sin(rad) * 58,
		Rot = angulo,
	})
end

-- Pares mais proximos desta tabela (conferidos a mao, todos >= 18):
--   Cristal_Z1_1 x PracaCentral = 18,00 (raio do anel interno, limite exato)
--   OvoPedra x AltarRebirth = 18,44  |  Cristal_Z1_8 x Forja = 18,77
--   Cristal_Z2_1 x OvoCristalino = 21,90  |  Cristal_Z3_5 x ForjaZ3 = 22,40
--   Bancada x Fusao = 22,84  |  OvoPedra x PracaGamePasses = 24,17

-- Cores de desenho por tipo (clamp de tom: nada de branco estourado).
local CORES: { [string]: Color3 } = {
	forja = Color3.fromRGB(255, 150, 60),
	ovo = Color3.fromRGB(255, 220, 90),
	bancada = Color3.fromRGB(80, 170, 255),
	altar = Color3.fromRGB(170, 110, 255),
	vip = Color3.fromRGB(255, 215, 110),
	gamepass = Color3.fromRGB(90, 220, 140),
	cristal = Color3.fromRGB(90, 235, 250),
	casa = Color3.fromRGB(150, 150, 158),
	ponte = Color3.fromRGB(240, 244, 252),
	praca = Color3.fromRGB(200, 206, 220),
	obelisco = Color3.fromRGB(190, 160, 255),
}

-- Centros das zonas: espelham GameConfig.Zonas, sem require (modulo folha).
local CentroZona: { [number]: Vector3 } = {
	[1] = Vector3.new(0, 0, 0),
	[2] = Vector3.new(0, 0, 180),
	[3] = Vector3.new(0, 0, 360),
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
	PonteLargura = 12,
	PonteComprimento = 34,
	CentroZona = CentroZona,
	Cor = Cor,
	Conflitos = Conflitos,
	Validar = Validar,
	ZonaDe = ZonaDe,
}

return Blueprint
