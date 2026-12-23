--!strict
-- Serviço de admin: whitelist persistida e comandos validados no servidor.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local AdminConfig = require(ReplicatedStorage.Shared.config.AdminConfig)
local BoostConfig = require(ReplicatedStorage.Shared.config.BoostConfig)
local Blueprint = require(ReplicatedStorage.Shared.world.Blueprint)
local DataManager = require(script.Parent.Parent.DataManager)

local AdminService = {}

export type Estado = {
	EhAdmin: boolean,
	EhOP: boolean,
	Whitelist: { number },
}

export type AcaoRegistrada = (Player, any) -> (boolean, any)

local CHAVE = "lista"
local ACOES: { [string]: AcaoRegistrada } = {}
local Store: DataStore? = nil
local emMemoria = false
local iniciado = false
local whitelist: { number } = {}

-- Cria o DataStore uma vez; falha aqui já entra no fallback de memória.
local okStore, resultadoStore = pcall(function()
	return DataStoreService:GetDataStore("AdminWhitelist_v1")
end)
if okStore then
	Store = resultadoStore
else
	emMemoria = true
	warn("[AdminService] GetDataStore falhou (" .. tostring(resultadoStore) .. "). Whitelist em memória.")
end

-- Aceita Player ou UserId em toda a API pública.
local function idDe(alvo: Player | number): number
	if type(alvo) == "number" then
		return alvo
	end
	return alvo.UserId
end

local function contem(userId: number): boolean
	for _, id in ipairs(whitelist) do
		if id == userId then
			return true
		end
	end
	return false
end

local function copiar(): { number }
	return table.clone(whitelist)
end

-- Só aceita inteiros positivos e remove duplicatas do save.
local function sanitizar(raw: any): { number }
	local lista: { number } = {}
	local vistos: { [number]: boolean } = {}
	if type(raw) ~= "table" then
		return lista
	end
	for _, valor in ipairs(raw) do
		if
			type(valor) == "number"
			and valor == valor
			and valor ~= math.huge
			and valor ~= -math.huge
			and valor == math.floor(valor)
			and valor > 0
			and not vistos[valor]
		then
			vistos[valor] = true
			table.insert(lista, valor)
		end
	end
	return lista
end

-- UserId precisa ser inteiro, finito e positivo.
local function userIdValido(userId: any): boolean
	return type(userId) == "number"
		and userId == userId
		and userId ~= math.huge
		and userId ~= -math.huge
		and userId == math.floor(userId)
		and userId > 0
end

-- O OP é a âncora de recuperação: se sumiu do save, volta na leitura.
local function garantirOP(): boolean
	if contem(AdminConfig.OP) then
		return false
	end
	table.insert(whitelist, 1, AdminConfig.OP)
	return true
end

-- Admins fixos do projeto: se o save antigo não os tiver, entram na leitura.
-- Não recebem OP: continuam sem poder mutar a whitelist.
local function garantirAdmins(): boolean
	local mudou = false
	for _, id in ipairs(AdminConfig.Admins) do
		if not contem(id) then
			table.insert(whitelist, id)
			mudou = true
		end
	end
	return mudou
end

local function persistir(): boolean
	if emMemoria or not Store then
		return false
	end
	local store = Store
	local copia = copiar()
	local ultimoErro: any = nil
	-- UpdateAsync com retry/backoff: falha transitória não trava o DataStore para sempre.
	for tentativa = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(CHAVE, function()
				return copia
			end)
		end)
		if ok then
			return true
		end
		ultimoErro = err
		if tentativa < 3 then
			task.wait(0.25 * tentativa)
		end
	end
	warn("[AdminService] UpdateAsync falhou (" .. tostring(ultimoErro) .. "). Alterações só nesta sessão.")
	return false
end

-- Leitura única por servidor, com fallback explícito em Studio.
function AdminService.Iniciar()
	if iniciado then
		return
	end
	iniciado = true
	local precisaSalvar = false
	if not emMemoria and Store then
		local store = Store
		local ok, resultado = pcall(function()
			return store:GetAsync(CHAVE)
		end)
		if ok then
			whitelist = sanitizar(resultado)
			if #whitelist == 0 then
				whitelist = sanitizar(AdminConfig.WhitelistPadrao)
				precisaSalvar = true
			end
		else
			emMemoria = true
			whitelist = sanitizar(AdminConfig.WhitelistPadrao)
			warn("[AdminService] GetAsync falhou (" .. tostring(resultado) .. "). Usando a lista padrão em memória.")
		end
	else
		whitelist = sanitizar(AdminConfig.WhitelistPadrao)
	end
	if garantirOP() then
		precisaSalvar = true
	end
	if garantirAdmins() then
		precisaSalvar = true
	end
	if precisaSalvar and not emMemoria then
		persistir()
	end
end

local function garantir()
	if not iniciado then
		AdminService.Iniciar()
	end
end

function AdminService.PodeAdmin(jogadorOuId: Player | number): boolean
	garantir()
	return contem(idDe(jogadorOuId))
end

function AdminService.EhOP(jogadorOuId: Player | number): boolean
	garantir()
	return idDe(jogadorOuId) == AdminConfig.OP
end

function AdminService.Lista(): { number }
	garantir()
	return copiar()
end

-- Estado para a UI: a lista só aparece para quem já é admin.
function AdminService.Estado(jogador: Player): Estado
	garantir()
	local ehAdmin = contem(jogador.UserId)
	return {
		EhAdmin = ehAdmin,
		EhOP = jogador.UserId == AdminConfig.OP,
		Whitelist = if ehAdmin then copiar() else {},
	}
end

-- Mutações: apenas OP, inteiro positivo e sem duplicata.
function AdminService.Adicionar(autor: Player | number, userId: number): (boolean, string)
	garantir()
	if not AdminService.EhOP(autor) then
		return false, "Apenas o OP pode alterar a whitelist"
	end
	if not userIdValido(userId) then
		return false, "UserId inválido: informe um inteiro maior que zero"
	end
	if contem(userId) then
		return false, "Este UserId já está na whitelist"
	end
	if #whitelist >= AdminConfig.Limites.WhitelistMax then
		return false, "Limite de " .. AdminConfig.Limites.WhitelistMax .. " entradas atingido"
	end
	table.insert(whitelist, userId)
	if not persistir() then
		return true, "UserId " .. userId .. " adicionado (somente nesta sessão: DataStore indisponível)"
	end
	return true, "UserId " .. userId .. " adicionado à whitelist"
end

function AdminService.Remover(autor: Player | number, userId: number): (boolean, string)
	garantir()
	if not AdminService.EhOP(autor) then
		return false, "Apenas o OP pode alterar a whitelist"
	end
	if not userIdValido(userId) then
		return false, "UserId inválido: informe um inteiro maior que zero"
	end
	if userId == AdminConfig.OP then
		return false, "O OP não pode ser removido da whitelist"
	end
	local indice: number? = nil
	for i, id in ipairs(whitelist) do
		if id == userId then
			indice = i
			break
		end
	end
	if not indice then
		return false, "Este UserId não está na whitelist"
	end
	table.remove(whitelist, indice)
	if not persistir() then
		return true, "UserId " .. userId .. " removido (somente nesta sessão: DataStore indisponível)"
	end
	return true, "UserId " .. userId .. " removido da whitelist"
end

-- O GameServer registra aqui os comandos de mundo/pets que ele mesmo executa.
function AdminService.RegistrarAcao(nome: string, fn: AcaoRegistrada): boolean
	if type(nome) ~= "string" or nome == "" or type(fn) ~= "function" then
		return false
	end
	ACOES[nome] = fn
	return true
end

local function numero(valor: any): number?
	if type(valor) ~= "number" then
		return nil
	end
	if valor ~= valor or valor == math.huge or valor == -math.huge then
		return nil
	end
	return valor
end

local function texto(valor: any): string?
	if type(valor) ~= "string" then
		return nil
	end
	local limpo = string.match(valor, "^%s*(.-)%s*$") or ""
	if limpo == "" then
		return nil
	end
	return limpo
end

-- Aceita booleano de verdade e normaliza o legado "1"/"0"/"sim"/"nao".
local function booleano(valor: any): boolean?
	if type(valor) == "boolean" then
		return valor
	end
	if type(valor) == "number" then
		if valor == 1 then
			return true
		elseif valor == 0 then
			return false
		end
		return nil
	end
	if type(valor) == "string" then
		local limpo = string.lower(string.match(valor, "^%s*(.-)%s*$") or "")
		if limpo == "1" or limpo == "true" or limpo == "sim" or limpo == "on" then
			return true
		elseif limpo == "0" or limpo == "false" or limpo == "nao" or limpo == "off" then
			return false
		end
	end
	return nil
end

-- Ponto do Blueprint por nome: destino de teleporte sem digitar coordenada.
local function pontoDoMapa(nome: string): Vector3?
	for _, ponto in ipairs(Blueprint.Pontos) do
		if ponto.Nome == nome then
			return Vector3.new(ponto.X, 6, ponto.Z)
		end
	end
	return nil
end

local function acharJogador(nome: string): Player?
	local alvo = string.lower(nome)
	for _, jogador in ipairs(Players:GetPlayers()) do
		if string.lower(jogador.Name) == alvo then
			return jogador
		end
	end
	return nil
end

local function humanoidDe(jogador: Player): Humanoid?
	local personagem = jogador.Character
	if not personagem then
		return nil
	end
	local humanoid = personagem:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid:IsA("Humanoid") then
		return humanoid
	end
	return nil
end

local function raizDe(jogador: Player): BasePart?
	local personagem = jogador.Character
	if not personagem then
		return nil
	end
	local raiz = personagem:FindFirstChild("HumanoidRootPart")
	if raiz and raiz:IsA("BasePart") then
		return raiz
	end
	return nil
end

local function moverPara(jogador: Player, destino: Vector3): boolean
	local personagem = jogador.Character
	if not personagem then
		return false
	end
	personagem:PivotTo(CFrame.new(destino))
	return true
end

-- Centros das ilhas (0/300/600) com o deslocamento seguro de spawn.
local function posicaoZona(zona: number): Vector3
	return Vector3.new(16, 4, (zona - 1) * 300)
end

-- Pipeline único: permissão, tipo, faixa, alvo e só então o efeito.
function AdminService.Executar(jogador: Player, comando: string, args: any?): (boolean, any)
	garantir()
	if not AdminService.PodeAdmin(jogador) then
		return false, "Sem permissão de admin"
	end
	if type(comando) ~= "string" or comando == "" then
		return false, "Comando inválido"
	end
	local carga: any = if type(args) == "table" then args else {}

	if comando == "virar" or comando == "noclip" or comando == "toggle" then
		-- Aceita { Chave = "Voo"|"Noclip", Ativo } e o formato legado { Ativo }.
		local chave = texto(carga.Chave) or (if comando == "noclip" then "Noclip" else "Voo")
		local ativo = booleano(carga.Ativo)
		if ativo == nil then
			return false, "Informe Ativo como verdadeiro ou falso"
		end
		if chave == "Voo" then
			local velocidade = math.clamp(
				math.floor(numero(carga.Velocidade) or 100),
				AdminConfig.Limites.VelocidadeMin,
				AdminConfig.Limites.VelocidadeMax
			)
			jogador:SetAttribute("AdminFly", ativo)
			jogador:SetAttribute("AdminVelocidade", velocidade)
			if ativo then
				return true, "Voo admin ativado (velocidade " .. velocidade .. ")"
			end
			return true, "Voo admin desativado"
		elseif chave == "Noclip" then
			jogador:SetAttribute("AdminNoclip", ativo)
			if ativo then
				return true, "Noclip ativado"
			end
			return true, "Noclip desativado"
		end
		return false, "Interruptor desconhecido: " .. chave
	end

	if comando == "velocidade" then
		local valor = numero(carga.Valor)
		if not valor then
			return false, "Informe a velocidade (16–200)"
		end
		local final =
			math.clamp(math.floor(valor), AdminConfig.Limites.VelocidadeMin, AdminConfig.Limites.VelocidadeMax)
		local humanoid = humanoidDe(jogador)
		if not humanoid then
			return false, "Personagem indisponível"
		end
		humanoid.WalkSpeed = final
		jogador:SetAttribute("AdminVelocidade", final)
		return true, "Velocidade ajustada para " .. final
	end

	if comando == "liberarAreas" then
		local zona2 = DataManager.marcarZona(jogador, 2)
		local zona3 = DataManager.marcarZona(jogador, 3)
		if not (zona2 and zona3) then
			return false, "Dados ainda não carregados"
		end
		return true, "Zonas 2 e 3 liberadas"
	end

	if comando == "teleportar" then
		-- Ponto nomeado do mapa tem prioridade: a lista da UI nunca erra a coordenada.
		local nomePonto = texto(carga.Ponto)
		if nomePonto then
			local destino = pontoDoMapa(nomePonto)
			if not destino then
				return false, "Ponto desconhecido: " .. nomePonto
			end
			if not moverPara(jogador, destino) then
				return false, "Personagem indisponível"
			end
			return true, "Teleportado para " .. (AdminConfig.NomesPontos[nomePonto] or nomePonto)
		end
		local zona = numero(carga.Zona)
		if zona then
			local indice = math.clamp(math.floor(zona), 1, 3)
			if not moverPara(jogador, posicaoZona(indice)) then
				return false, "Personagem indisponível"
			end
			return true, "Teleportado para a Zona " .. indice
		end
		local nome = texto(carga.Jogador)
		if not nome then
			return false, "Informe a zona (1–3) ou o nome do jogador"
		end
		local alvo = acharJogador(nome)
		if not alvo then
			return false, "Jogador não encontrado"
		end
		local raiz = raizDe(alvo)
		if not raiz then
			return false, "O alvo está sem personagem"
		end
		if not moverPara(jogador, (raiz.CFrame * CFrame.new(0, 0, 4)).Position) then
			return false, "Personagem indisponível"
		end
		return true, "Teleportado para perto de " .. alvo.Name
	end

	if comando == "recurso" then
		-- Lista fechada de campos: nada de nome livre vindo do cliente.
		local campo = texto(carga.Campo)
		local valor = numero(carga.Valor)
		local modo = (texto(carga.Modo) or "Somar") :: string
		if not campo or not valor then
			return false, "Informe o recurso e o valor"
		end
		if valor < 0 then
			return false, "O valor deve ser maior ou igual a zero"
		end
		if modo ~= "Somar" and modo ~= "Definir" and modo ~= "Multiplicar" then
			return false, "Modo inválido: use Somar, Definir ou Multiplicar"
		end
		local dados = DataManager.obter(jogador)
		if not dados then
			return false, "Dados ainda não carregados"
		end
		local teto = AdminConfig.Limites.QuantidadeMax
		local qtd = math.clamp(math.floor(valor), 0, teto)
		local atual: number
		local definir: boolean = modo == "Definir"
		if campo == "Nivel" then
			atual = dados.Nivel
		elseif campo == "GearTier" then
			atual = dados.GearTier
		elseif campo == "Rebirths" then
			atual = dados.Rebirths
		elseif campo == "Ouro" then
			atual = dados.Ouro
		elseif campo == "Gemas" then
			atual = dados.Gemas
		elseif campo == "Fragmentos" then
			atual = dados.Fragmentos
		elseif campo == "XP" then
			atual = dados.XP
		else
			return false, "Recurso desconhecido: " .. tostring(campo)
		end
		local final = if definir then qtd elseif modo == "Multiplicar" then math.floor(atual * qtd) else atual + qtd
		if campo == "Nivel" then
			final = math.clamp(final, 1, AdminConfig.Limites.NivelMax)
			dados.Nivel = final
			dados.XP = 0
		elseif campo == "GearTier" then
			final = math.clamp(final, 1, AdminConfig.Limites.GearTierMax)
			dados.GearTier = final
		elseif campo == "Rebirths" then
			final = math.clamp(final, 0, Config.Rebirth.MaxRebirths)
			dados.Rebirths = final
		else
			final = math.clamp(final, 0, teto)
			if campo == "Ouro" then
				dados.Ouro = final
			elseif campo == "Gemas" then
				dados.Gemas = final
			elseif campo == "Fragmentos" then
				dados.Fragmentos = final
			elseif campo == "XP" then
				dados.XP = final
			end
		end
		DataManager.sincronizar(jogador)
		return true, campo .. " agora em " .. final
	end

	if comando == "pocao" then
		-- Frascos do inventário: mesma chave usada pela Loja e pela roleta.
		local chave = texto(carga.Chave)
		local quantidade = math.clamp(math.floor(numero(carga.Quantidade) or 1), 1, 99)
		if not chave or not BoostConfig.Itens[chave] then
			return false, "Poção desconhecida"
		end
		local dados = DataManager.obter(jogador)
		if not dados then
			return false, "Dados ainda não carregados"
		end
		dados.BoostInventory[chave] = (dados.BoostInventory[chave] or 0) + quantidade
		DataManager.sincronizar(jogador)
		return true, string.format("%s: +%d frasco(s)", BoostConfig.Itens[chave].Tipo, quantidade)
	end

	if comando == "dar" then
		local campo = texto(carga.Campo)
		local valor = numero(carga.Valor)
		if not campo or not valor then
			return false, "Informe o campo e o valor"
		end
		if valor < 0 then
			return false, "O valor deve ser maior ou igual a zero"
		end
		local dados = DataManager.obter(jogador)
		if not dados then
			return false, "Dados ainda não carregados"
		end
		local qtd = math.clamp(math.floor(valor), 0, AdminConfig.Limites.QuantidadeMax)
		local final: number
		if campo == "Nivel" then
			-- Nivel define (e zera o XP), como no uso real de teste.
			final = math.clamp(qtd, 1, AdminConfig.Limites.NivelMax)
			dados.Nivel = final
			dados.XP = 0
		elseif campo == "GearTier" then
			final = math.clamp(qtd, 1, AdminConfig.Limites.GearTierMax)
			dados.GearTier = final
		elseif campo == "Rebirths" then
			final = math.clamp(dados.Rebirths + qtd, 0, Config.Rebirth.MaxRebirths)
			dados.Rebirths = final
		elseif campo == "Ouro" then
			final = math.clamp(dados.Ouro + qtd, 0, AdminConfig.Limites.QuantidadeMax)
			dados.Ouro = final
		elseif campo == "Gemas" then
			final = math.clamp(dados.Gemas + qtd, 0, AdminConfig.Limites.QuantidadeMax)
			dados.Gemas = final
		elseif campo == "Fragmentos" then
			final = math.clamp(dados.Fragmentos + qtd, 0, AdminConfig.Limites.QuantidadeMax)
			dados.Fragmentos = final
		elseif campo == "XP" then
			final = math.clamp(dados.XP + qtd, 0, AdminConfig.Limites.QuantidadeMax)
			dados.XP = final
		else
			return false, "Campo inválido: use Ouro, Gemas, Fragmentos, Nivel, XP, Rebirths ou GearTier"
		end
		DataManager.sincronizar(jogador)
		return true, campo .. " ajustado para " .. final
	end

	if comando == "inspecionar" then
		local alvo = jogador
		local nome = texto(carga.Jogador)
		if nome then
			local encontrado = acharJogador(nome)
			if not encontrado then
				return false, "Jogador não encontrado"
			end
			alvo = encontrado
		end
		local dados = DataManager.obter(alvo)
		if not dados then
			return false, "Dados do alvo ainda não carregados"
		end
		local totalPets = 0
		for _ in pairs(dados.Pets) do
			totalPets += 1
		end
		return true,
			{
				Nome = alvo.Name,
				UserId = alvo.UserId,
				Ouro = dados.Ouro,
				OuroGanho = dados.OuroGanho,
				Gemas = dados.Gemas,
				Fragmentos = dados.Fragmentos,
				Nivel = dados.Nivel,
				XP = dados.XP,
				GearTier = dados.GearTier,
				Rebirths = dados.Rebirths,
				Pets = totalPets,
				Zonas = {
					dados.UnlockedZones[1] == true,
					dados.UnlockedZones[2] == true,
					dados.UnlockedZones[3] == true,
				},
				EmMemoria = DataManager.estaEmMemoria(),
			}
	end

	if comando == "anuncio" then
		local mensagem = texto(carga.Texto)
		if not mensagem then
			return false, "Informe o texto do anúncio"
		end
		if #mensagem > AdminConfig.Limites.TextoMax then
			return false, "Texto acima de " .. AdminConfig.Limites.TextoMax .. " caracteres"
		end
		local remote = ReplicatedStorage:FindFirstChild("AetherNotify")
		if not (remote and remote:IsA("RemoteEvent")) then
			return false, "Canal de anúncio indisponível"
		end
		(remote :: RemoteEvent):FireAllClients("Anuncio", mensagem)
		return true, "Anúncio enviado"
	end

	if comando == "whitelist" then
		local acao = texto(carga.Acao)
		if not acao then
			return false, "Informe a ação: Adicionar, Remover ou Listar"
		end
		if acao == "Listar" then
			return true, { Whitelist = AdminService.Lista() }
		elseif acao == "Adicionar" then
			return AdminService.Adicionar(jogador, carga.UserId)
		elseif acao == "Remover" then
			return AdminService.Remover(jogador, carga.UserId)
		end
		return false, "Ação de whitelist inválida"
	end

	-- Pet: a UI mostra "Etéreo", mas a chave interna do estágio é "Etereo".
	if comando == "pet" then
		local estagio = texto(carga.Estagio)
		if estagio == "Etéreo" or estagio == "Etereo" then
			carga.Estagio = "Etereo"
		end
	end

	local acao = ACOES[comando]
	if acao then
		return acao(jogador, carga)
	end
	return false, "Comando desconhecido: " .. comando
end

return AdminService
