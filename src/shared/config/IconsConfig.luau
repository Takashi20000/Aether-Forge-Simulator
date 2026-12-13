--!strict
-- GERADO AUTOMATICAMENTE por tools/pipeline_icones_gemini.py. Não edite à mão:
-- rode `python tools/pipeline_icones_gemini.py --modo upload-pendentes` para atualizar.
-- Chave ainda sem assetId fica "" e a UI cai no desenho de fallback de UiIcons.luau.

local IconsConfig = {}

-- Mapa chave -> rbxassetid:// pronto para ImageLabel.
local Assets: { [string]: string } = {
	["Ouro"] = "",
	["Gemas"] = "",
	["Fragmentos"] = "",
	["Mochila"] = "",
	["XP"] = "",
	["Nivel"] = "",
	["Multiplicador"] = "",
	["Rebirth"] = "",
	["AlertaMochila"] = "",
	["GuiaObjetivo"] = "",
	["Loja"] = "",
	["BtnLoja"] = "",
	["Presentes"] = "",
	["BtnPresentes"] = "",
	["Missoes"] = "",
	["BtnDiario"] = "",
	["BtnCodigos"] = "",
	["BtnRoleta"] = "",
	["BtnTempo"] = "",
	["BtnPets"] = "",
	["BtnPocoes"] = "",
	["BtnConfig"] = "",
	["BtnVender"] = "",
	["BtnAdmin"] = "",
	["FecharModal"] = "",
	["BadgeGratis"] = "",
	["BadgeResgatar"] = "",
	["FatiaOuro"] = "",
	["FatiaGemas"] = "",
	["FatiaPocaoOuro"] = "",
	["FatiaPocaoDano"] = "",
	["FatiaPet"] = "",
	["FichaGiro"] = "",
	["PonteiroRoleta"] = "",
	["CentroRoleta"] = "",
	["AroRoleta"] = "",
	["Confete"] = "",
	["PremioFallback"] = "",
	["PocaoDano"] = "",
	["PocaoOuro"] = "",
	["PocaoVelocidade"] = "",
	["OvoPedra"] = "",
	["OvoCristalino"] = "",
	["OvoCosmico"] = "",
	["GearNormal"] = "",
	["GearDourado"] = "",
	["GearEtereo"] = "",
	["PasseVIP"] = "",
	["PasseOuro"] = "",
	["Cadeado"] = "",
	["RaridadeComum"] = "",
	["RaridadeRaro"] = "",
	["RaridadeEpico"] = "",
	["RaridadeLendario"] = "",
	["AlertaAviso"] = "",
	["AlertaInfo"] = "",
	["AlertaOk"] = "",
	["CristalEter"] = "",
	["Meteoro"] = "",
	["Frenesi"] = "",
	["ExtratorPrompt"] = "",
	["CoroaVIP"] = "",
	["PlacaAltar"] = "",
	["PlacaForja"] = "",
	["PlacaBancada"] = "",
	["PlacaOvos"] = "",
	["PlacaSantoario"] = "",
	["PlacaBauVIP"] = "",
	["PlacaPortal"] = "",
	["PlacaFusao"] = "",
	["CheckVerde"] = "",
	["PlacaCodigos"] = "",
}

-- Devolve o asset do icone, ou "" enquanto o upload nao aconteceu.
function IconsConfig.url(chave: string): string
	return Assets[chave] or ""
end

-- Verdadeiro quando todos os ícones do manifesto já estão na nuvem.
function IconsConfig.completo(): boolean
	for _, valor in pairs(Assets) do
		if valor == "" then
			return false
		end
	end
	return true
end

IconsConfig.Assets = Assets

return IconsConfig
