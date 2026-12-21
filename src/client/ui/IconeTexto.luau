--!strict
-- Troca emojis de texto por ícones reais do IconsConfig.
-- A ideia é uma passada única: se o texto começa (ou é só) um emoji mapeado,
-- removemos o caractere e deixamos um ImageLabel no lugar, com o asset oficial.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local IconsConfig = require(ReplicatedStorage.Shared.config.IconsConfig)

local IconeTexto = {}

-- Mapa emoji -> chave do IconsConfig. Cobre tudo que sobrou na varredura.
local MAPA: { [string]: string } = {
	["🔒"] = "Cadeado",
	["🎁"] = "Presentes",
	["💎"] = "Gemas",
	["💰"] = "Ouro",
	["🪙"] = "Ouro",
	["🧺"] = "Loja",
	["🎡"] = "BtnRoleta",
	["🎟️"] = "BtnCodigos",
	["🎟"] = "BtnCodigos",
	["📅"] = "BtnDiario",
	["🐾"] = "BtnPets",
	["🧪"] = "BtnPocoes",
	["⚙"] = "BtnConfig",
	["🛡️"] = "BtnAdmin",
	["🛡"] = "BtnAdmin",
	["👑"] = "CoroaVIP",
	["⚡"] = "Multiplicador",
	["💠"] = "CristalEter",
	["☄️"] = "Meteoro",
	["☄"] = "Meteoro",
	["⛏️"] = "ExtratorPrompt",
	["⛏"] = "ExtratorPrompt",
	["💨"] = "Frenesi",
	["⚠️"] = "AlertaAviso",
	["⚠"] = "AlertaAviso",
	["ℹ️"] = "AlertaInfo",
	["ℹ"] = "AlertaInfo",
	["✅"] = "AlertaOk",
	["✕"] = "FecharModal",
	["✗"] = "FecharModal",
	["✓"] = "CheckVerde",
	["★"] = "Confete",
	["✦"] = "Confete",
	["🐉"] = "FatiaPet",
	["⚔️"] = "PocaoDano",
	["⚔"] = "PocaoDano",
}

-- Separa o primeiro emoji mapeado do resto do texto.
function IconeTexto.extrair(texto: string): (string?, string)
	if texto == "" then
		return nil, texto
	end
	-- Varre emojis do maior para o menor: "⚠️" precisa vencer "⚠".
	local chaves: { string } = {}
	for emoji in pairs(MAPA) do
		table.insert(chaves, emoji)
	end
	table.sort(chaves, function(a, b)
		return #a > #b
	end)
	for _, emoji in ipairs(chaves) do
		local inicio, fim = string.find(texto, emoji, 1, true)
		if inicio and fim then
			local resto = string.sub(texto, 1, inicio - 1) .. string.sub(texto, fim + 1)
			return MAPA[emoji], resto
		end
	end
	return nil, texto
end

-- Cria (uma vez) o ImageLabel do ícone dentro do rótulo.
local function anexar(rotulo: any, chave: string, soIcone: boolean)
	local existente = rotulo:FindFirstChild("IconeTexto")
	if existente then
		return
	end
	local url = IconsConfig.url(chave)
	if url == "" then
		return
	end
	local icone = Instance.new("ImageLabel")
	icone.Name = "IconeTexto"
	icone.Image = url
	icone.BackgroundTransparency = 1
	icone.BorderSizePixel = 0
	icone.ZIndex = rotulo.ZIndex + 1
	icone.Parent = rotulo
	if soIcone then
		-- Rótulo que era só o emoji: o ícone ocupa o espaço inteiro.
		icone.AnchorPoint = Vector2.new(0.5, 0.5)
		icone.Position = UDim2.fromScale(0.5, 0.5)
		icone.Size = UDim2.fromScale(0.82, 0.82)
	else
		-- Ícone à esquerda e um respiro para o texto não encostar.
		icone.AnchorPoint = Vector2.new(0, 0.5)
		icone.Position = UDim2.new(0, 8, 0.5, 0)
		icone.Size = UDim2.fromOffset(22, 22)
		local jaTemPad = false
		for _, filho in ipairs(rotulo:GetChildren()) do
			if filho:IsA("UIPadding") then
				jaTemPad = true
				filho.PaddingLeft = UDim.new(0, 34)
			end
		end
		if not jaTemPad then
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 34)
			pad.Parent = rotulo
		end
	end
end

-- Aplica em um rótulo: devolve true se algo mudou.
function IconeTexto.aplicarEm(rotulo: Instance): boolean
	local alvo = rotulo :: any
	-- Rótulos com estrelas/raridade literais podem optar por não virar ícone.
	if alvo:GetAttribute("SemIconeTexto") == true then
		return false
	end
	local chave, resto = IconeTexto.extrair(alvo.Text)
	if chave == nil then
		return false
	end
	local soIcone = string.match(resto, "^%s*$") ~= nil
	local semEspaco, _ = string.gsub(resto, "^%s+", "")
	local textoLimpo = if soIcone then "" else semEspaco
	alvo.Text = textoLimpo
	-- Rótulo centrado não recebe ícone: ele cobriria a primeira letra.
	local centrado = alvo.TextXAlignment == Enum.TextXAlignment.Center
	if soIcone or not centrado then
		anexar(alvo, chave, soIcone)
	end
	return true
end

-- Passada recursiva na árvore de GUI.
function IconeTexto.aplicar(raiz: Instance)
	for _, obj in ipairs(raiz:GetDescendants()) do
		if obj:IsA("TextLabel") or obj:IsA("TextButton") then
			IconeTexto.aplicarEm(obj)
		end
	end
end

return IconeTexto
