--!strict
-- GERADO AUTOMATICAMENTE por tools/pipeline_icones_gemini.py. Não edite à mão:
-- rode `python tools/pipeline_icones_gemini.py --modo upload-pendentes` para atualizar.
-- Chave ainda sem assetId fica "" e a UI cai no desenho de fallback de UiIcons.luau.

local IconsConfig = {}

-- Mapa chave -> rbxassetid:// pronto para ImageLabel.
local Assets: { [string]: string } = {
	["Ouro"] = "rbxassetid://80976124418206",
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
	["BtnCodigos"] = "rbxassetid://92817846789915",
	["BtnRoleta"] = "rbxassetid://97944102008455",
	["BtnTempo"] = "rbxassetid://109605582095976",
	["BtnPets"] = "rbxassetid://81381639977103",
	["BtnPocoes"] = "rbxassetid://76102923344223",
	["BtnConfig"] = "rbxassetid://93778986693106",
	["BtnVender"] = "rbxassetid://134439128082378",
	["BtnAdmin"] = "rbxassetid://137352971340079",
	["FecharModal"] = "rbxassetid://91129999266943",
	["BadgeGratis"] = "rbxassetid://98612640546759",
	["BadgeResgatar"] = "rbxassetid://71925696843569",
	["FatiaOuro"] = "rbxassetid://80976124418206",
	["FatiaGemas"] = "rbxassetid://119146030613206",
	["FatiaPocaoOuro"] = "rbxassetid://79306457998457",
	["FatiaPocaoDano"] = "rbxassetid://132852428018303",
	["FatiaPet"] = "rbxassetid://98345693285134",
	["FichaGiro"] = "rbxassetid://72453102161882",
	["PonteiroRoleta"] = "rbxassetid://87852234225625",
	["CentroRoleta"] = "rbxassetid://109719899320432",
	["AroRoleta"] = "rbxassetid://100409491076332",
	["Confete"] = "rbxassetid://99792851268177",
	["PremioFallback"] = "rbxassetid://125198930566710",
	["PocaoDano"] = "rbxassetid://132852428018303",
	["PocaoOuro"] = "rbxassetid://79306457998457",
	["PocaoVelocidade"] = "rbxassetid://72813963652930",
	["OvoPedra"] = "rbxassetid://112826852338230",
	["OvoCristalino"] = "rbxassetid://135749935890537",
	["OvoCosmico"] = "rbxassetid://116046421849567",
	["GearNormal"] = "rbxassetid://104343230126968",
	["GearDourado"] = "rbxassetid://120359770982673",
	["GearEtereo"] = "rbxassetid://81092839822433",
	["PasseVIP"] = "rbxassetid://128645453761058",
	["PasseOuro"] = "rbxassetid://133997643448814",
	["Cadeado"] = "rbxassetid://86491804163192",
	["RaridadeComum"] = "rbxassetid://104356023689964",
	["RaridadeRaro"] = "rbxassetid://125545530616515",
	["RaridadeEpico"] = "rbxassetid://114387434976292",
	["RaridadeLendario"] = "rbxassetid://114126880375591",
	["AlertaAviso"] = "rbxassetid://137265224098647",
	["AlertaInfo"] = "rbxassetid://92325619029364",
	["AlertaOk"] = "rbxassetid://71925696843569",
	["CristalEter"] = "rbxassetid://127009497169742",
	["Meteoro"] = "rbxassetid://124950899987873",
	["Frenesi"] = "rbxassetid://123562353448538",
	["ExtratorPrompt"] = "rbxassetid://134158053346949",
	["CoroaVIP"] = "rbxassetid://100675619879082",
	["PlacaAltar"] = "rbxassetid://73206797808597",
	["PlacaForja"] = "rbxassetid://104343230126968",
	["PlacaBancada"] = "rbxassetid://104343230126968",
	["PlacaOvos"] = "rbxassetid://112826852338230",
	["PlacaSantoario"] = "rbxassetid://127009497169742",
	["PlacaBauVIP"] = "rbxassetid://125198930566710",
	["PlacaPortal"] = "rbxassetid://120751303391286",
	["PlacaFusao"] = "rbxassetid://95821320327677",
	["CheckVerde"] = "rbxassetid://71925696843569",
	["PlacaCodigos"] = "rbxassetid://92817846789915",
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
