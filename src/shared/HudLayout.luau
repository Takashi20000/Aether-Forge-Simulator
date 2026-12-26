--!strict
-- Helpers puros do HUD v265: faixas sem colisão, mochila progressiva, badges/pulsos e escala.
-- Sem Instances: tudo pode ser validado pelos testes Lune e reutilizado no cliente.

export type Retangulo = { x: number, y: number, w: number, h: number }

export type Bloco = {
	visivel: boolean,
	largura: number,
	altura: number,
}

export type OpcoesTopo = {
	topoFundo: number,
	larguraTela: number,
	margem: number?,
	folga: number?,
	prompt: Retangulo?,
	banner: Bloco?,
	guia: Bloco?,
	guiaEmBaixo: boolean?,
	chips: Bloco?,
	alerta: Bloco?,
	margemDireitaAlerta: number?,
}

export type ResultadoTopo = {
	bannerY: number?,
	guiaY: number?,
	chipsY: number,
	alertaY: number,
	bannerRect: Retangulo?,
	chipsRect: Retangulo?,
	alertaRect: Retangulo,
	colisoes: number,
}

export type EstadoMochila = {
	ratio: number,
	nivel: string,
	cor: { number },
	corBorda: { number },
	pulsar: boolean,
	alerta: boolean,
}

export type OpcoesRodape = {
	alturaTela: number,
	larguraTela: number,
	margemBaixo: number,
	mochila: { largura: number, altura: number },
	guia: (Bloco & { emBaixo: boolean })?,
	aviso: (Bloco & { largura: number? })?,
	folga: number?,
}

export type ResultadoRodape = {
	mochilaRect: Retangulo,
	guiaRect: Retangulo?,
	avisoRect: Retangulo?,
	guiaOffsetBaixo: number,
	avisoOffsetBaixo: number?,
}

local HudLayout = {}

function HudLayout.retangulo(x: number, y: number, w: number, h: number): Retangulo
	return { x = x, y = y, w = w, h = h }
end

-- AABB com folga opcional: encostar sem folga não conta como colisão.
function HudLayout.colide(a: Retangulo, b: Retangulo, folga: number?): boolean
	local f = folga or 0
	return a.x < b.x + b.w + f and a.x + a.w + f > b.x and a.y < b.y + b.h + f and a.y + a.h + f > b.y
end

-- Empurra o retângulo para baixo até sair de todos os bloqueadores (ordem estável).
local function empurrar(rect: Retangulo, bloqueadores: { Retangulo }, folga: number): number
	local colisoes = 0
	for _ = 1, 12 do
		local mudou = false
		for _, b in ipairs(bloqueadores) do
			if HudLayout.colide(rect, b, folga) then
				colisoes += 1
				rect.y = b.y + b.h + folga
				mudou = true
			end
		end
		if not mudou then
			break
		end
	end
	return colisoes
end

-- Distribui a pilha do topo (banner -> guia -> chips -> alerta) desviando do prompt [E].
-- Unidades livres: o chamador passa tudo na mesma escala (ex.: unidades de design / UIScale).
function HudLayout.distribuirTopo(opcoes: OpcoesTopo): ResultadoTopo
	local margem = opcoes.margem or 8
	local folga = opcoes.folga or 6
	local larguraTela = opcoes.larguraTela
	local bloqueadores: { Retangulo } = {}
	if opcoes.prompt then
		table.insert(bloqueadores, opcoes.prompt)
	end
	local colisoes = 0
	local cursor = opcoes.topoFundo + margem

	local resultado: ResultadoTopo = {
		bannerY = nil,
		guiaY = nil,
		chipsY = cursor,
		alertaY = cursor + 2,
		bannerRect = nil,
		chipsRect = nil,
		alertaRect = HudLayout.retangulo(0, cursor + 2, 0, 0),
		colisoes = 0,
	}

	local banner = opcoes.banner
	if banner and banner.visivel then
		local rect = HudLayout.retangulo((larguraTela - banner.largura) / 2, cursor, banner.largura, banner.altura)
		colisoes += empurrar(rect, bloqueadores, folga)
		resultado.bannerRect = rect
		resultado.bannerY = rect.y
		table.insert(bloqueadores, rect)
		-- O banner pode ter descido para baixo do prompt; o cursor acompanha o novo topo.
		cursor = math.max(cursor, rect.y + rect.h + margem)
	end

	local guia = opcoes.guia
	if guia and guia.visivel and not opcoes.guiaEmBaixo then
		local rect = HudLayout.retangulo((larguraTela - guia.largura) / 2, cursor, guia.largura, guia.altura)
		colisoes += empurrar(rect, bloqueadores, folga)
		resultado.guiaY = rect.y
		table.insert(bloqueadores, rect)
		cursor = math.max(cursor, rect.y + rect.h + folga)
	end

	local chips = opcoes.chips
	if chips and chips.visivel then
		local rect = HudLayout.retangulo((larguraTela - chips.largura) / 2, cursor, chips.largura, chips.altura)
		colisoes += empurrar(rect, bloqueadores, folga)
		resultado.chipsRect = rect
		resultado.chipsY = rect.y
		table.insert(bloqueadores, rect)
		cursor = math.max(cursor, rect.y + rect.h + margem)
	else
		resultado.chipsY = cursor
	end

	local alerta = opcoes.alerta
	local alertaLargura = if alerta then alerta.largura else 0
	local alertaAltura = if alerta then alerta.altura else 0
	-- O toast ocupa a faixa central abaixo da pilha (mesma coluna do banner).
	local rectAlerta = HudLayout.retangulo((larguraTela - alertaLargura) / 2, cursor + 2, alertaLargura, alertaAltura)
	if alerta and alerta.visivel then
		colisoes += empurrar(rectAlerta, bloqueadores, folga)
	end
	resultado.alertaRect = rectAlerta
	resultado.alertaY = rectAlerta.y
	resultado.colisoes = colisoes
	return resultado
end

-- Faixa inferior: mochila sempre; guia (quando presa embaixo) e aviso acima sem sobrepor.
function HudLayout.distribuirRodape(opcoes: OpcoesRodape): ResultadoRodape
	local folga = opcoes.folga or 10
	local larguraTela = opcoes.larguraTela
	local mochila = opcoes.mochila
	local mochilaRect = HudLayout.retangulo(
		(larguraTela - mochila.largura) / 2,
		opcoes.alturaTela - opcoes.margemBaixo - mochila.altura,
		mochila.largura,
		mochila.altura
	)
	local topoAcima = mochilaRect.y
	local guiaRect: Retangulo? = nil
	local guia = opcoes.guia
	if guia and guia.visivel and guia.emBaixo then
		local rect = HudLayout.retangulo(
			(larguraTela - guia.largura) / 2,
			topoAcima - folga - guia.altura,
			guia.largura,
			guia.altura
		)
		guiaRect = rect
		topoAcima = rect.y
	end
	local aviso = opcoes.aviso
	local avisoRect: Retangulo? = nil
	if aviso and aviso.visivel and aviso.largura and aviso.altura > 0 then
		local rect = HudLayout.retangulo(
			(larguraTela - aviso.largura) / 2,
			topoAcima - folga - aviso.altura,
			aviso.largura,
			aviso.altura
		)
		avisoRect = rect
	end
	return {
		mochilaRect = mochilaRect,
		guiaRect = guiaRect,
		avisoRect = avisoRect,
		guiaOffsetBaixo = if guiaRect then opcoes.alturaTela - (guiaRect.y + guiaRect.h) else folga,
		avisoOffsetBaixo = if avisoRect then opcoes.alturaTela - (avisoRect.y + avisoRect.h) else nil,
	}
end

-- Mochila progressiva: normal -> atenção (>=75%) -> alerta (>=90%) -> cheia (>=100%).
function HudLayout.estadoMochila(fragmentos: number, capacidade: number): EstadoMochila
	local cap = math.max(1, capacidade)
	local atual = math.clamp(fragmentos, 0, cap)
	local ratio = atual / cap
	if ratio >= 1 then
		return {
			ratio = ratio,
			nivel = "cheia",
			cor = { 255, 96, 96 },
			corBorda = { 255, 170, 170 },
			pulsar = true,
			alerta = true,
		}
	elseif ratio >= 0.9 then
		return {
			ratio = ratio,
			nivel = "alerta",
			cor = { 255, 120, 110 },
			corBorda = { 255, 120, 120 },
			pulsar = true,
			alerta = true,
		}
	elseif ratio >= 0.75 then
		return {
			ratio = ratio,
			nivel = "atencao",
			cor = { 255, 205, 90 },
			corBorda = { 255, 196, 64 },
			pulsar = false,
			alerta = false,
		}
	end
	return {
		ratio = ratio,
		nivel = "normal",
		cor = { 120, 200, 255 },
		corBorda = { 90, 120, 170 },
		pulsar = false,
		alerta = false,
	}
end

export type EstadoBadge = {
	prontos: number?,
	qtd: number?,
	gratis: boolean?,
	mestreForja: boolean?,
	ocupacao: number?,
}

export type ResultadoBadge = {
	visivel: boolean,
	texto: string?,
	pulsar: boolean,
	destacar: boolean,
}

-- Regra única para selos/contadores: só pulsa CTA realmente acionável.
function HudLayout.regraBadge(tipo: string, estado: EstadoBadge?): ResultadoBadge
	local e: EstadoBadge = estado or {}
	if tipo == "presentes" then
		local prontos = math.max(0, math.floor(e.prontos or 0))
		if prontos > 0 then
			return { visivel = true, texto = "RESGATAR!", pulsar = true, destacar = true }
		end
	elseif tipo == "diario" or tipo == "missoes" then
		local qtd = math.max(0, math.floor(e.qtd or 0))
		if qtd > 0 then
			return { visivel = true, texto = tostring(qtd), pulsar = true, destacar = true }
		end
	elseif tipo == "pocoes" then
		local qtd = math.max(0, math.floor(e.qtd or 0))
		if qtd > 0 then
			return { visivel = true, texto = tostring(qtd), pulsar = false, destacar = false }
		end
	elseif tipo == "roleta" then
		if e.gratis == true then
			return { visivel = true, texto = "GRÁTIS!", pulsar = true, destacar = true }
		end
	elseif tipo == "vender" then
		local ocupacao = e.ocupacao or 0
		local destacar = e.mestreForja == true and ocupacao >= 0.9
		return { visivel = false, texto = nil, pulsar = destacar, destacar = destacar }
	end
	return { visivel = false, texto = nil, pulsar = false, destacar = false }
end

-- Escala global responsiva (mesma fórmula do HUD) + geometria da BarraTopo.
function HudLayout.escalaGlobal(vpX: number, vpY: number, touchSemTeclado: boolean, insetY: number?): number
	local alturaUtil = math.max(320, vpY - (insetY or 0))
	local escala = math.clamp(math.min(vpX / 1366, alturaUtil / 768), 0.68, 1)
	if touchSemTeclado then
		escala = math.clamp(escala, 0.68, 0.9)
	end
	return escala
end

export type GeometriaTopo = { largura: number, altura: number, escala: number }

-- BarraTopo maior em texto e menos encolhida: mantém a largura física sem achatar fonte.
function HudLayout.geometriaTopo(vpX: number, vpY: number): GeometriaTopo
	local muitoPequeno = vpX <= 700 or vpY <= 420
	local pequeno = vpX < 900 or vpY < 540
	local estreito = vpX <= 700
	local escala = if muitoPequeno then 1.08 elseif pequeno then 1 else 1
	local desejada = if estreito then 360 elseif muitoPequeno then 380 elseif pequeno then 528 else 620
	local altura = if muitoPequeno then 100 elseif pequeno then 108 else 104
	local larguraMax = math.max(260, math.min(700, vpX - 24))
	local largura = math.clamp(desejada, math.min(300, larguraMax), larguraMax)
	return { largura = largura, altura = altura, escala = escala }
end

function HudLayout.textoEfetivo(tamanho: number, escalaGlobal: number, escalaComponente: number?): number
	return tamanho * escalaGlobal * (escalaComponente or 1)
end

-- Prompt 3D [E] x BarraTopo: devolve quantos studs o balão precisa descer para não cobrir a barra.
-- pixelsPorStud é a projeção vertical de 1 stud na câmera atual (positiva para baixo).
function HudLayout.deslocamentoPrompt(prompt: Retangulo, topo: Retangulo, pixelsPorStud: number, folga: number?): number
	local margem = folga or 4
	if not HudLayout.colide(prompt, topo, margem) then
		return 0
	end
	if pixelsPorStud <= 0.5 then
		return 0
	end
	local necessario = (topo.y + topo.h + margem) - prompt.y
	if necessario <= 0 then
		return 0
	end
	return necessario / pixelsPorStud
end

-- Prompt 3D [E] x faixa inferior (guia/mochila): devolve quantos studs o balão precisa subir.
-- Só considera obstáculos visíveis; retorna 0 quando o balão já está livre.
function HudLayout.deslocamentoPromptBaixo(
	prompt: Retangulo,
	obstaculos: { Retangulo },
	pixelsPorStud: number,
	folga: number?
): number
	local margem = folga or 6
	if pixelsPorStud <= 0.5 then
		return 0
	end
	local necessario = 0
	for _, obs in ipairs(obstaculos) do
		if HudLayout.colide(prompt, obs, margem) then
			local falta = (prompt.y + prompt.h + margem) - obs.y
			if falta > necessario then
				necessario = falta
			end
		end
	end
	if necessario <= 0 then
		return 0
	end
	return necessario / pixelsPorStud
end

-- Largura fisica do banner central limitada pelos clusters laterais (folga de respiro).
function HudLayout.larguraBanner(
	centro: number,
	limiteEsq: number,
	limiteDir: number,
	larguraMax: number,
	folga: number?
): number
	local f = folga or 10
	local espaco = math.min(centro - limiteEsq, limiteDir - centro) - f
	if espaco <= 0 then
		return larguraMax
	end
	return math.min(larguraMax, espaco * 2)
end

-- Faixa do GUIA preso ao rodapé (telas de toque): imediatamente acima da mochila.
function HudLayout.guiaAcimaDaMochila(
	mochila: Retangulo,
	larguraTela: number,
	larguraGuia: number,
	alturaGuia: number,
	folga: number?
): Retangulo
	local f = folga or 10
	return HudLayout.retangulo((larguraTela - larguraGuia) / 2, mochila.y - f - alturaGuia, larguraGuia, alturaGuia)
end

return HudLayout
