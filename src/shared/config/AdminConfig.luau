--!strict
-- Configuracao do painel de admin (B7): 4 grupos fixos + catalogos da UI.
-- A UI so monta listas; o servidor valida cada campo antes de aplicar.

export type Aba = {
	Id: string,
	Titulo: string,
	SomenteOP: boolean?,
}

export type Recurso = {
	Chave: string,
	Nome: string,
	-- "Somar" acumula, "Definir" substitui e "Multiplicar" aplica um fator.
	Modo: "Somar" | "Definir" | "Multiplicar",
}

export type Preset = {
	Id: string,
	Nome: string,
	Descricao: string,
	Grupo: string,
}

export type Interruptor = {
	Id: string,
	Nome: string,
	Descricao: string,
}

-- Identidade fixa: o OP e a ancora de recuperacao e nunca sai da whitelist.
local OP = 186553542
-- Admins fixos do projeto: entram na whitelist na leitura, mas nao ganham OP.
local Admins = { 890676801, 1855967753 }
local WhitelistPadrao = { 186553542, 890676801, 1855967753 }

-- Tetos usados pelo AdminService e pelos controles da UI.
local Limites = {
	NivelMax = 1000,
	RebirthsMax = 30,
	GearTierMax = 5,
	QuantidadeMax = 1e9,
	TextoMax = 200,
	VelocidadeMin = 16,
	VelocidadeMax = 200,
	WhitelistMax = 20,
}

-- B7: exatamente 4 grupos visiveis.
local Abas: { Aba } = {
	{ Id = "economia", Titulo = "Economia" },
	{ Id = "pets_ovos", Titulo = "Pets/Ovos" },
	{ Id = "eventos", Titulo = "Eventos/Meteoro" },
	{ Id = "teleporte", Titulo = "Teleporte" },
}

-- Interruptores ON/OFF: substituem os campos de "1" e "0".
local Interruptores: { Interruptor } = {
	{ Id = "Voo", Nome = "Voo admin", Descricao = "WASD para voar, Espaço sobe e Ctrl desce" },
	{ Id = "Noclip", Nome = "Atravessar paredes", Descricao = "Atravessa paredes sem colisão" },
}

local Presets: { Preset } = {
	{
		Id = "EncherMochila",
		Nome = "Encher mochila",
		Descricao = "Fragmentos no teto da capacidade",
		Grupo = "economia",
	},
	{
		Id = "EsvaziarMochila",
		Nome = "Esvaziar mochila",
		Descricao = "Zera os fragmentos sem vender",
		Grupo = "economia",
	},
	{
		Id = "ResetarCooldowns",
		Nome = "Recarregar eventos",
		Descricao = "Meteoro, frenesi, baú VIP e giro da roleta",
		Grupo = "eventos",
	},
	{ Id = "Curar", Nome = "Curar", Descricao = "Vida cheia no personagem do executor", Grupo = "economia" },
	{
		Id = "LiberarZonas",
		Nome = "Liberar zonas",
		Descricao = "Abre as Zonas 2 e 3 para o executor",
		Grupo = "teleporte",
	},
	{ Id = "Inspecionar", Nome = "Inspecionar", Descricao = "Relatório do jogador selecionado", Grupo = "teleporte" },
}

-- Catalogo de recursos: a lista da UI nasce daqui, sem nome digitado.
local Recursos: { Recurso } = {
	{ Chave = "Ouro", Nome = "Ouro", Modo = "Somar" },
	{ Chave = "Gemas", Nome = "Gemas", Modo = "Somar" },
	{ Chave = "Fragmentos", Nome = "Fragmentos", Modo = "Somar" },
	{ Chave = "XP", Nome = "XP", Modo = "Somar" },
	{ Chave = "Nivel", Nome = "Nível", Modo = "Definir" },
	{ Chave = "Rebirths", Nome = "Rebirths", Modo = "Definir" },
	{ Chave = "GearTier", Nome = "Nível do Gear", Modo = "Definir" },
}

-- Quantidades rapidas: o admin nunca digita numero.
local Quantidades = {
	{ Rotulo = "+1K", Valor = 1e3, Modo = "Somar" },
	{ Rotulo = "+10K", Valor = 1e4, Modo = "Somar" },
	{ Rotulo = "+100K", Valor = 1e5, Modo = "Somar" },
	{ Rotulo = "+1M", Valor = 1e6, Modo = "Somar" },
	{ Rotulo = "+1B", Valor = 1e9, Modo = "Somar" },
	{ Rotulo = "x10", Valor = 10, Modo = "Multiplicar" },
}

-- Estagios de pet oferecidos como chips.
local Estagios = { "Normal", "Dourado", "Etereo" }

-- Pontos do mapa que fazem sentido como destino de teleporte.
-- A lista e filtrada do Blueprint pela UI; o servidor confere o nome.
local Pontos = {
	"Clareira Inicial",
	"Vale Esmeralda",
	"Nucleo Abissal",
	"PracaCentral",
	"Forja",
	"Bancada",
	"Fusao",
	"AltarRebirth",
	"OvoPedra",
	"ForjaZ2",
	"BancadaZ2",
	"FusaoZ2",
	"AltarZ2",
	"OvoCristalino",
	"ForjaZ3",
	"BancadaZ3",
	"FusaoZ3",
	"AltarZ3",
	"OvoCosmico",
	"SalaVIP",
}

-- Nome amigavel de cada ponto: a lista mostra isto, nao a chave interna.
local NomesPontos: { [string]: string } = {
	["Clareira Inicial"] = "Zona 1 - Clareira Inicial",
	["Vale Esmeralda"] = "Zona 2 - Vale Esmeralda",
	["Nucleo Abissal"] = "Zona 3 - Núcleo Abissal",
	PracaCentral = "Praça Central",
	Forja = "Forja - Zona 1",
	Bancada = "Bancada de Gear - Zona 1",
	Fusao = "Máquina de Fusão - Zona 1",
	AltarRebirth = "Altar de Rebirth - Zona 1",
	OvoPedra = "Ovos de Pedra - Zona 1",
	ForjaZ2 = "Forja - Zona 2",
	BancadaZ2 = "Bancada de Gear - Zona 2",
	FusaoZ2 = "Máquina de Fusão - Zona 2",
	AltarZ2 = "Altar de Rebirth - Zona 2",
	OvoCristalino = "Ovos Cristalinos - Zona 2",
	ForjaZ3 = "Forja - Zona 3",
	BancadaZ3 = "Bancada de Gear - Zona 3",
	FusaoZ3 = "Máquina de Fusão - Zona 3",
	AltarZ3 = "Altar de Rebirth - Zona 3",
	OvoCosmico = "Ovos Cósmicos - Zona 3",
	SalaVIP = "Sala VIP",
}

local AdminConfig = {
	OP = OP,
	Admins = Admins,
	WhitelistPadrao = WhitelistPadrao,
	Limites = Limites,
	Abas = Abas,
	Interruptores = Interruptores,
	Presets = Presets,
	Recursos = Recursos,
	Quantidades = Quantidades,
	Estagios = Estagios,
	Pontos = Pontos,
	NomesPontos = NomesPontos,
}

return AdminConfig
