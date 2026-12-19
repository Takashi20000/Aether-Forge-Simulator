--!strict
-- Configuração das missões: capítulos lineares e pool de diárias.
local QuestConfig = {}

export type Missao = {
	Id: string,
	Texto: string,
	Tipo: string,
	Alvo: string?,
	Quantidade: number,
	Gemas: number,
}

export type Capitulo = {
	Id: string,
	Titulo: string,
	RequerZona: number,
	Missoes: { Missao },
}

export type Recompensa = {
	Gemas: number?,
	Ouro: number?,
	Pocao: string?,
}

export type Diaria = {
	Id: string,
	Texto: string,
	Tipo: string,
	Alvo: string?,
	Quantidade: number,
	Recompensa: Recompensa,
}

-- Três capítulos, cinco missões cada, 5 gemas por missão.
QuestConfig.Capitulos = {
	{
		Id = "cap1",
		Titulo = "Despertar no Núcleo Abissal",
		RequerZona = 1,
		Missoes = {
			{
				Id = "cap1_ouro",
				Texto = "Acumule 2.500 de ouro no Núcleo Abissal",
				Tipo = "OuroGanho",
				Quantidade = 2500,
				Gemas = 5,
			},
			{ Id = "cap1_nivel", Texto = "Alcance o nível 5", Tipo = "Nivel", Quantidade = 5, Gemas = 5 },
			{
				Id = "cap1_zona2",
				Texto = "Libere a Zona 2",
				Tipo = "ZonaLiberada",
				Alvo = "2",
				Quantidade = 1,
				Gemas = 5,
			},
			{
				Id = "cap1_ovo",
				Texto = "Abra 1 Ovo de Pedra",
				Tipo = "AbrirOvo",
				Alvo = "Pedra",
				Quantidade = 1,
				Gemas = 5,
			},
			{ Id = "cap1_fusao", Texto = "Faça 1 fusão de pets", Tipo = "Fusao", Quantidade = 1, Gemas = 5 },
		},
	},
	{
		Id = "cap2",
		Titulo = "Segredos do Cristal",
		RequerZona = 2,
		Missoes = {
			{ Id = "cap2_ouro", Texto = "Acumule 50.000 de ouro", Tipo = "OuroGanho", Quantidade = 50000, Gemas = 5 },
			{ Id = "cap2_nivel", Texto = "Alcance o nível 15", Tipo = "Nivel", Quantidade = 15, Gemas = 5 },
			{
				Id = "cap2_zona3",
				Texto = "Libere a Zona 3",
				Tipo = "ZonaLiberada",
				Alvo = "3",
				Quantidade = 1,
				Gemas = 5,
			},
			{
				Id = "cap2_ovo",
				Texto = "Abra 10 Ovos Cristalinos",
				Tipo = "AbrirOvo",
				Alvo = "Cristalino",
				Quantidade = 10,
				Gemas = 5,
			},
			{ Id = "cap2_rebirth", Texto = "Faça 1 rebirth", Tipo = "Rebirths", Quantidade = 1, Gemas = 5 },
		},
	},
	{
		Id = "cap3",
		Titulo = "Ascensão ao Ovo Cósmico",
		RequerZona = 3,
		Missoes = {
			{ Id = "cap3_ouro", Texto = "Acumule 250.000 de ouro", Tipo = "OuroGanho", Quantidade = 250000, Gemas = 5 },
			{ Id = "cap3_nivel", Texto = "Alcance o nível 30", Tipo = "Nivel", Quantidade = 30, Gemas = 5 },
			{
				Id = "cap3_cristais",
				Texto = "Quebre 50 cristais na Zona 3",
				Tipo = "CristaisZ3",
				Quantidade = 50,
				Gemas = 5,
			},
			{
				Id = "cap3_ovo",
				Texto = "Abra 100 Ovos Cósmicos",
				Tipo = "AbrirOvo",
				Alvo = "Cosmico",
				Quantidade = 100,
				Gemas = 5,
			},
			{ Id = "cap3_rebirth", Texto = "Faça 3 rebirths", Tipo = "Rebirths", Quantidade = 3, Gemas = 5 },
		},
	},
} :: { Capitulo }

-- Pool de oito diárias; quatro são sorteadas por dia.
QuestConfig.Diarias = {
	{
		Id = "diaria_extrair",
		Texto = "Extraia 25 cristais",
		Tipo = "Extrair",
		Quantidade = 25,
		Recompensa = { Gemas = 3, Ouro = 250 },
	},
	{
		Id = "diaria_vender",
		Texto = "Venda 1.000 de valor em cristais",
		Tipo = "Vender",
		Quantidade = 1000,
		Recompensa = { Gemas = 3, Ouro = 400 },
	},
	{ Id = "diaria_ovos", Texto = "Abra 5 ovos", Tipo = "AbrirOvoTotal", Quantidade = 5, Recompensa = { Gemas = 3 } },
	{ Id = "diaria_fusao", Texto = "Faça 2 fusões", Tipo = "Fusao", Quantidade = 2, Recompensa = { Gemas = 4 } },
	{
		Id = "diaria_ouro",
		Texto = "Acumule 5.000 de ouro",
		Tipo = "OuroGanho",
		Quantidade = 5000,
		Recompensa = { Gemas = 3 },
	},
	{
		Id = "diaria_raro",
		Texto = "Encontre 3 cristais raros",
		Tipo = "CristalRaro",
		Quantidade = 3,
		Recompensa = { Gemas = 4 },
	},
	{
		Id = "diaria_pocao",
		Texto = "Use 1 poção de boost",
		Tipo = "Pocao",
		Quantidade = 1,
		Recompensa = { Pocao = "vel_15", Gemas = 2 },
	},
	{
		Id = "diaria_presente",
		Texto = "Resgate 1 presente",
		Tipo = "Presente",
		Quantidade = 1,
		Recompensa = { Gemas = 3, Ouro = 200 },
	},
} :: { Diaria }

-- Índice por id: busca O(1) no resgate e no progresso.
QuestConfig.PorId = {} :: { [string]: Missao | Diaria }
for _, capitulo in ipairs(QuestConfig.Capitulos) do
	for _, missao in ipairs(capitulo.Missoes) do
		QuestConfig.PorId[missao.Id] = missao
	end
end
for _, diaria in ipairs(QuestConfig.Diarias) do
	QuestConfig.PorId[diaria.Id] = diaria
end

return QuestConfig
