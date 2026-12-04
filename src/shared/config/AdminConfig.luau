--!strict
-- Configuração do painel de admin: identidade, abas e metadados dos comandos.
export type TipoArgumento = "Booleano" | "Numero" | "Texto" | "Jogador" | "Zona" | "UserId"

export type Argumento = {
	Nome: string,
	Tipo: TipoArgumento,
	Obrigatorio: boolean,
	Descricao: string,
	Min: number?,
	Max: number?,
	Opcoes: { string }?,
}

export type Comando = {
	Nome: string,
	Aba: string,
	Descricao: string,
	Argumentos: { Argumento },
	SomenteOP: boolean?,
}

export type Aba = {
	Id: string,
	Titulo: string,
}

-- Identidade fixa: o OP é a âncora de recuperação e nunca sai da whitelist.
local OP = 186553542
-- Admins fixos do projeto: entram na whitelist na leitura, mas não ganham OP.
local Admins = { 890676801, 1855967753 }
local WhitelistPadrao = { 186553542, 890676801, 1855967753 }

-- Tetos usados pelo AdminService e pelos campos da UI.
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

local Abas: { Aba } = {
	{ Id = "jogador", Titulo = "Jogador & Recursos" },
	{ Id = "mundo", Titulo = "Mundo & Eventos" },
	{ Id = "pets", Titulo = "Pets & Áreas" },
	{ Id = "whitelist", Titulo = "Gerenciar Whitelist" },
}

-- Metadados consumidos pela UI (07) e conferidos pelo servidor.
local Comandos: { Comando } = {
	{
		Nome = "virar",
		Aba = "jogador",
		Descricao = "Liga ou desliga o voo admin do executor",
		Argumentos = {
			{ Nome = "Ativo", Tipo = "Booleano", Obrigatorio = true, Descricao = "Liga ou desliga o voo" },
			{
				Nome = "Velocidade",
				Tipo = "Numero",
				Obrigatorio = false,
				Min = 16,
				Max = 200,
				Descricao = "Velocidade do voo (16–200)",
			},
		},
	},
	{
		Nome = "noclip",
		Aba = "jogador",
		Descricao = "Atravessa paredes sem colisão",
		Argumentos = {
			{ Nome = "Ativo", Tipo = "Booleano", Obrigatorio = true, Descricao = "Liga ou desliga o noclip" },
		},
	},
	{
		Nome = "velocidade",
		Aba = "jogador",
		Descricao = "Ajusta o WalkSpeed do executor",
		Argumentos = {
			{
				Nome = "Valor",
				Tipo = "Numero",
				Obrigatorio = true,
				Min = 16,
				Max = 200,
				Descricao = "Velocidade de caminhada (16–200)",
			},
		},
	},
	{
		Nome = "dar",
		Aba = "jogador",
		Descricao = "Soma recursos ou define nível e tier do Gear",
		Argumentos = {
			{
				Nome = "Campo",
				Tipo = "Texto",
				Obrigatorio = true,
				Opcoes = { "Ouro", "Gemas", "Fragmentos", "Nivel", "XP", "Rebirths", "GearTier" },
				Descricao = "Recurso ou progressão a alterar",
			},
			{
				Nome = "Valor",
				Tipo = "Numero",
				Obrigatorio = true,
				Min = 0,
				Max = 1e9,
				Descricao = "Quantidade a somar (ou definir, em Nivel/GearTier)",
			},
		},
	},
	{
		Nome = "inspecionar",
		Aba = "jogador",
		Descricao = "Mostra o relatório público de um jogador",
		Argumentos = {
			{
				Nome = "Jogador",
				Tipo = "Jogador",
				Obrigatorio = false,
				Descricao = "Alvo da inspeção (padrão: você)",
			},
		},
	},
	{
		Nome = "anuncio",
		Aba = "jogador",
		Descricao = "Envia um banner global para todos",
		Argumentos = {
			{
				Nome = "Texto",
				Tipo = "Texto",
				Obrigatorio = true,
				Max = 200,
				Descricao = "Mensagem do anúncio (até 200 caracteres)",
			},
		},
	},
	{
		Nome = "meteoro",
		Aba = "mundo",
		Descricao = "Dispara agora o evento de meteoro",
		Argumentos = {
			{
				Nome = "Zona",
				Tipo = "Zona",
				Obrigatorio = false,
				Min = 1,
				Max = 3,
				Opcoes = { "1", "2", "3" },
				Descricao = "Zona do meteoro (padrão: sorteia)",
			},
		},
	},
	{
		Nome = "frenesi",
		Aba = "mundo",
		Descricao = "Aplica um buff global de recompensa",
		Argumentos = {
			{
				Nome = "Multiplicador",
				Tipo = "Numero",
				Obrigatorio = true,
				Min = 2,
				Max = 5,
				Opcoes = { "2", "5" },
				Descricao = "×2 ou ×5",
			},
			{
				Nome = "Minutos",
				Tipo = "Numero",
				Obrigatorio = false,
				Min = 1,
				Max = 30,
				Descricao = "Duração em minutos (1–30, padrão 5)",
			},
		},
	},
	{
		Nome = "cristais",
		Aba = "mundo",
		Descricao = "Quebra ou respawna os cristais de uma zona",
		Argumentos = {
			{
				Nome = "Acao",
				Tipo = "Texto",
				Obrigatorio = true,
				Opcoes = { "Quebrar", "Respawnar" },
				Descricao = "Quebrar sem recompensa ou respawnar",
			},
			{
				Nome = "Zona",
				Tipo = "Zona",
				Obrigatorio = false,
				Min = 1,
				Max = 3,
				Opcoes = { "1", "2", "3" },
				Descricao = "Zona alvo (padrão: todas)",
			},
		},
	},
	{
		Nome = "liberarAreas",
		Aba = "mundo",
		Descricao = "Libera as Zonas 2 e 3 para o executor",
		Argumentos = {},
	},
	{
		Nome = "pet",
		Aba = "pets",
		Descricao = "Cria um pet no inventário do alvo",
		Argumentos = {
			{ Nome = "Nome", Tipo = "Texto", Obrigatorio = true, Descricao = "Nome do pet em Config.Pets" },
			{
				Nome = "Estagio",
				Tipo = "Texto",
				Obrigatorio = false,
				Opcoes = { "Normal", "Dourado", "Etéreo" },
				Descricao = "Estágio do pet (padrão: Normal)",
			},
			{
				Nome = "Jogador",
				Tipo = "Jogador",
				Obrigatorio = false,
				Descricao = "Alvo do pet (padrão: você)",
			},
		},
	},
	{
		Nome = "teleportar",
		Aba = "pets",
		Descricao = "Move o executor para uma zona ou para perto de um jogador",
		Argumentos = {
			{
				Nome = "Zona",
				Tipo = "Zona",
				Obrigatorio = false,
				Min = 1,
				Max = 3,
				Opcoes = { "1", "2", "3" },
				Descricao = "Zona de destino (centro + 16,4,0)",
			},
			{
				Nome = "Jogador",
				Tipo = "Jogador",
				Obrigatorio = false,
				Descricao = "Jogador de destino (alternativa à zona)",
			},
		},
	},
	{
		Nome = "whitelist",
		Aba = "whitelist",
		Descricao = "Lista, adiciona ou remove admins (mutação apenas OP)",
		Argumentos = {
			{
				Nome = "Acao",
				Tipo = "Texto",
				Obrigatorio = true,
				Opcoes = { "Adicionar", "Remover", "Listar" },
				Descricao = "Operação da whitelist",
			},
			{
				Nome = "UserId",
				Tipo = "UserId",
				Obrigatorio = false,
				Descricao = "UserId alvo (obrigatório em Adicionar/Remover)",
			},
		},
	},
}

-- Índice por nome: a UI e o servidor consultam o mesmo metadado.
local ComandoPorNome: { [string]: Comando } = {}
for _, comando in ipairs(Comandos) do
	ComandoPorNome[comando.Nome] = comando
end

local AdminConfig = {
	OP = OP,
	Admins = Admins,
	WhitelistPadrao = WhitelistPadrao,
	Limites = Limites,
	Abas = Abas,
	Comandos = Comandos,
	ComandoPorNome = ComandoPorNome,
}

return AdminConfig
