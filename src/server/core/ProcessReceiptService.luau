--!strict
-- Recibo de Developer Products: valida, persiste e deduplica por PurchaseId antes de conceder.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MonetizationConfig = require(ReplicatedStorage.Shared.MonetizationConfig)

local ProcessReceiptService = {}

export type PerfilCompra = {
	Ouro: number,
	Rebirths: number,
	ComprasProcessadas: { string }?,
}

export type Resultado = {
	Decisao: "PurchaseGranted" | "NotProcessedYet",
	Ouro: number,
	Motivo: string,
}

export type Persistir = (ouro: number, purchaseId: string, historico: { string }) -> string

export type Entrada = {
	produtoId: any,
	purchaseId: any,
	perfil: any,
	persistir: Persistir,
	catalogo: { any }?,
}

local LIMITE_HISTORICO = 64
local LIMITE_PURCHASE_ID = 128
local TETO_INTEIRO = 9007199254740991

ProcessReceiptService.LIMITE_HISTORICO = LIMITE_HISTORICO

-- PurchaseId: texto curto e não vazio, nunca aceita nil/número/espaço puro.
local function purchaseIdSanitizado(purchaseId: any): string?
	if type(purchaseId) ~= "string" then
		return nil
	end
	if #purchaseId == 0 or #purchaseId > LIMITE_PURCHASE_ID then
		return nil
	end
	if string.match(purchaseId, "%s") ~= nil then
		return nil
	end
	return purchaseId
end

function ProcessReceiptService.purchaseIdValido(purchaseId: any): boolean
	return purchaseIdSanitizado(purchaseId) ~= nil
end

-- Cópia limpa e deduplicada: mantém a janela dos últimos 64 IDs.
function ProcessReceiptService.normalizarHistorico(raw: any): { string }
	local historico: { string } = {}
	if type(raw) ~= "table" then
		return historico
	end
	for _, valor in ipairs(raw :: { any }) do
		local id = purchaseIdSanitizado(valor)
		if id and not table.find(historico, id) then
			table.insert(historico, id)
		end
	end
	while #historico > LIMITE_HISTORICO do
		table.remove(historico, 1)
	end
	return historico
end

-- Próximo histórico sem mutar o original: usado no processamento e na persistência.
function ProcessReceiptService.proximoHistorico(raw: any, purchaseId: any): { string }
	local historico = ProcessReceiptService.normalizarHistorico(raw)
	local id = purchaseIdSanitizado(purchaseId)
	if id and not table.find(historico, id) then
		table.insert(historico, id)
	end
	while #historico > LIMITE_HISTORICO do
		table.remove(historico, 1)
	end
	return historico
end

function ProcessReceiptService.jaProcessada(perfil: any, purchaseId: any): boolean
	local id = purchaseIdSanitizado(purchaseId)
	if not id or type(perfil) ~= "table" then
		return false
	end
	local historico = (perfil :: any).ComprasProcessadas
	if type(historico) ~= "table" then
		return false
	end
	for _, valor in ipairs(historico :: { any }) do
		if valor == id then
			return true
		end
	end
	return false
end

function ProcessReceiptService.registrarNoHistorico(perfil: any, purchaseId: any): boolean
	local id = purchaseIdSanitizado(purchaseId)
	if not id or type(perfil) ~= "table" then
		return false
	end
	local alvo: any = perfil
	alvo.ComprasProcessadas = ProcessReceiptService.proximoHistorico(alvo.ComprasProcessadas, id)
	return true
end

-- Só devolve pacote com developerProductId > 0 e ativo=true; catálogo opcional para testes.
function ProcessReceiptService.pacoteAtivoPorProduto(produtoId: any, catalogo: { any }?): any?
	local id = tonumber(produtoId)
	if not id or id ~= id or id <= 0 or id == math.huge or id ~= math.floor(id) then
		return nil
	end
	local itens: any = catalogo or MonetizationConfig.PacotesMoeda
	if type(itens) ~= "table" then
		return nil
	end
	for _, pacote in ipairs(itens) do
		if type(pacote) == "table" then
			local pid = tonumber(pacote.developerProductId)
			if pacote.ativo == true and pid == id then
				return pacote
			end
		end
	end
	return nil
end

-- Ouro válido para crédito/débito: número finito e não negativo.
local function ouroValido(valor: any): boolean
	return type(valor) == "number" and valor == valor and valor ~= math.huge and valor ~= -math.huge and valor >= 0
end

-- Fluxo idempotente: valida tudo, persiste e só então garante Ouro/histórico no perfil.
function ProcessReceiptService.processar(entrada: Entrada): Resultado
	local function negado(motivo: string): Resultado
		return { Decisao = "NotProcessedYet", Ouro = 0, Motivo = motivo }
	end

	if type(entrada) ~= "table" then
		return negado("entrada_invalida")
	end
	local pacote = ProcessReceiptService.pacoteAtivoPorProduto(entrada.produtoId, entrada.catalogo)
	if not pacote then
		return negado("produto_indisponivel")
	end
	local id = purchaseIdSanitizado(entrada.purchaseId)
	if not id then
		return negado("purchaseid_invalido")
	end
	local perfil: any = entrada.perfil
	if type(perfil) ~= "table" then
		return negado("dados_indisponiveis")
	end
	if not ouroValido(perfil.Ouro) then
		return negado("dados_indisponiveis")
	end
	local rebirths = perfil.Rebirths
	if type(rebirths) ~= "number" or rebirths ~= rebirths or rebirths == math.huge or rebirths == -math.huge then
		rebirths = 0
	end
	if ProcessReceiptService.jaProcessada(perfil, id) then
		return { Decisao = "PurchaseGranted", Ouro = 0, Motivo = "duplicada" }
	end
	local ouro = MonetizationConfig.calcularOuroPacote(pacote, rebirths)
	if type(ouro) ~= "number" or ouro ~= ouro or ouro <= 0 or ouro == math.huge then
		return negado("valor_invalido")
	end
	ouro = math.floor(ouro)
	local historico = ProcessReceiptService.proximoHistorico(perfil.ComprasProcessadas, id)
	if type(entrada.persistir) ~= "function" then
		return negado("persistencia_falhou")
	end
	local ok, resultado = pcall(entrada.persistir, ouro, id, historico)
	if not ok or (resultado ~= "OK" and resultado ~= "DUPLICADA") then
		return negado("persistencia_falhou")
	end
	if resultado == "DUPLICADA" then
		-- DataStore já tinha o PurchaseId: não credita de novo e garante o ID no histórico em memória.
		ProcessReceiptService.registrarNoHistorico(perfil, id)
		return { Decisao = "PurchaseGranted", Ouro = 0, Motivo = "duplicada" }
	end
	-- "OK": o DataManager.persistirCompra já sincroniza Ouro + histórico no perfil.
	-- Callbacks simples (stubs de teste) não mutam o perfil; nesse caso aplica o delta
	-- sobre o estado ATUAL (nunca sobre o snapshot anterior à persistência), uma vez só.
	if not ProcessReceiptService.jaProcessada(perfil, id) then
		local ouroAtualPos = perfil.Ouro
		if ouroValido(ouroAtualPos) then
			perfil.Ouro = math.min(TETO_INTEIRO, math.floor(ouroAtualPos) + ouro)
		end
		ProcessReceiptService.registrarNoHistorico(perfil, id)
	end
	return { Decisao = "PurchaseGranted", Ouro = ouro, Motivo = "concedida" }
end

return ProcessReceiptService
