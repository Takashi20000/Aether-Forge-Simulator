--!strict
-- GERADO AUTOMATICAMENTE por tools/pipeline_icones_gemini.py. Não edite à mão:
-- rode `python tools/pipeline_icones_gemini.py --modo upload-pendentes` para atualizar.
-- Chave ainda sem assetId fica "" e a UI cai no desenho de fallback de UiIcons.luau.

local IconsConfig = {}

-- Mapa chave -> rbxassetid:// pronto para ImageLabel.
local Assets: { [string]: string } = {
	["Ouro"] = "",
	["Gemas"] = "rbxassetid://119146030613206",
	["Fragmentos"] = "rbxassetid://98087657092604",
	["Mochila"] = "rbxassetid://89664548544688",
	["XP"] = "rbxassetid://124574255218669",
	["Nivel"] = "rbxassetid://134889488381603",
	["Multiplicador"] = "rbxassetid://95821320327677",
	["Rebirth"] = "rbxassetid://73206797808597",
	["AlertaMochila"] = "rbxassetid://73995419702524",
	["GuiaObjetivo"] = "rbxassetid://107875688638152",
	["Loja"] = "rbxassetid://121903694700743",
	["BtnLoja"] = "rbxassetid://121903694700743",
	["Presentes"] = "rbxassetid://125198930566710",
	["BtnPresentes"] = "rbxassetid://125198930566710",
	["Missoes"] = "rbxassetid://125442584189371",
	["BtnDiario"] = "rbxassetid://125442584189371",
	["BtnCodigos"] = "",
	["BtnRoleta"] = "rbxassetid://97944102008455",
	["BtnTempo"] = "rbxassetid://109605582095976",
	["BtnPets"] = "rbxassetid://81381639977103",
	["BtnPocoes"] = "rbxassetid://76102923344223",
	["BtnConfig"] = "rbxassetid://93778986693106",
	["BtnVender"] = "rbxassetid://134439128082378",
	["BtnAdmin"] = "rbxassetid://137352971340079",
	["FecharModal"] = "rbxassetid://91129999266943",
	["BadgeGratis"] = "",
	["BadgeResgatar"] = "",
	["FatiaOuro"] = "",
	["FatiaGemas"] = "rbxassetid://119146030613206",
	["FatiaPocaoOuro"] = "",
	["FatiaPocaoDano"] = "",
	["FatiaPet"] = "rbxassetid://98345693285134",
	["FichaGiro"] = "",
	["PonteiroRoleta"] = "",
	["CentroRoleta"] = "",
	["AroRoleta"] = "",
	["Confete"] = "",
	["PremioFallback"] = "rbxassetid://125198930566710",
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
	["PlacaAltar"] = "rbxassetid://73206797808597",
	["PlacaForja"] = "",
	["PlacaBancada"] = "",
	["PlacaOvos"] = "",
	["PlacaSantoario"] = "",
	["PlacaBauVIP"] = "rbxassetid://125198930566710",
	["PlacaPortal"] = "",
	["PlacaFusao"] = "rbxassetid://95821320327677",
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
