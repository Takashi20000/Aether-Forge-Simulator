/* =============================================================================
 * Aether Forge Simulator -- extrator da conversa do Google Gemini
 * -----------------------------------------------------------------------------
 * COMO USAR
 *   1. Abra https://gemini.google.com/app na conversa onde as 54 imagens foram geradas.
 *   2. Abra o Console (F12 -> Console).
 *   3. Cole TODO o conteudo deste arquivo e pressione Enter.
 *   4. O script rola a conversa ate o fim, casa cada imagem com o prompt do
 *      manifesto e baixa UM arquivo: aether_icones_gemini.zip.
 *   5. Em seguida rode o pipeline local:
 *        python tools/pipeline_icones_gemini.py --modo zip
 *
 * O QUE ELE FAZ
 *   - rolagem completa (400 px a cada 250 ms) para o Gemini renderizar as imagens
 *     que ficam fora da tela;
 *   - le a mensagem do usuario imediatamente anterior a cada imagem e escolhe o
 *     item do manifesto por sobreposicao de palavras (ordem como fallback);
 *   - baixa os bytes como PNG (fetch com cookies, canvas como plano B);
 *   - monta um ZIP STORE em JavaScript puro (CRC32 + Central Directory), sem CDN;
 *   - mostra no console quantas imagens achou, os nomes atribuidos e o que faltou.
 * ========================================================================== */

(() => {
	"use strict";

	if (window.__AETHER_EXTRATOR_ATIVO) {
		console.warn("[Aether Extrator] ja existe uma extracao em andamento.");
		return;
	}
	window.__AETHER_EXTRATOR_ATIVO = true;

	const NOME_ZIP = "aether_icones_gemini.zip";
	const COMPLETO = [
	  {
	    "id": "01",
	    "chave": "Ouro",
	    "arquivo": "01_Ouro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a single shiny gold coin with a star stamped in the center. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "02",
	    "chave": "Gemas",
	    "arquivo": "02_Gemas.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a faceted cyan blue diamond gem. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "03",
	    "chave": "Fragmentos",
	    "arquivo": "03_Fragmentos.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a jagged purple crystal shard. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "04",
	    "chave": "Mochila",
	    "arquivo": "04_Mochila.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a brown leather adventure backpack. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "05",
	    "chave": "XP",
	    "arquivo": "05_XP.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a glowing green experience star. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "06",
	    "chave": "Nivel",
	    "arquivo": "06_Nivel.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a round level-up badge with an upward chevron. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "07",
	    "chave": "Multiplicador",
	    "arquivo": "07_Multiplicador.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden multiplier token with a curved arrow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "08",
	    "chave": "Rebirth",
	    "arquivo": "08_Rebirth.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden phoenix rising emblem inside a ring. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "09",
	    "chave": "AlertaMochila",
	    "arquivo": "09_AlertaMochila.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a yellow warning triangle with a small backpack inside. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "10",
	    "chave": "GuiaObjetivo",
	    "arquivo": "10_GuiaObjetivo.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a rolled parchment quest scroll with a pointing arrow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "11",
	    "chave": "Loja",
	    "arquivo": "11_Loja.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a wooden market stall storefront with a striped awning. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "12",
	    "chave": "BtnLoja",
	    "arquivo": "11_Loja.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a wooden market stall storefront with a striped awning. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "13",
	    "chave": "Presentes",
	    "arquivo": "13_Presentes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a red wrapped gift box with a golden ribbon and bow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "14",
	    "chave": "BtnPresentes",
	    "arquivo": "13_Presentes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a red wrapped gift box with a golden ribbon and bow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "15",
	    "chave": "Missoes",
	    "arquivo": "15_Missoes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a calendar page with three check marks. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "16",
	    "chave": "BtnDiario",
	    "arquivo": "15_Missoes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a calendar page with three check marks. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "17",
	    "chave": "BtnCodigos",
	    "arquivo": "72_PlacaCodigos.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden ticket with a keyhole punched in the middle. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "18",
	    "chave": "BtnRoleta",
	    "arquivo": "18_BtnRoleta.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a colorful fortune wheel with a golden rim. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "19",
	    "chave": "BtnTempo",
	    "arquivo": "19_BtnTempo.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a stopwatch with a red top button. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "20",
	    "chave": "BtnPets",
	    "arquivo": "20_BtnPets.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a cute white paw print. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "21",
	    "chave": "BtnPocoes",
	    "arquivo": "21_BtnPocoes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a round glass potion flask with purple liquid. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "22",
	    "chave": "BtnConfig",
	    "arquivo": "22_BtnConfig.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a silver gear cog. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "23",
	    "chave": "BtnVender",
	    "arquivo": "23_BtnVender.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a burlap coin sack with an upward arrow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "24",
	    "chave": "BtnAdmin",
	    "arquivo": "24_BtnAdmin.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a blue shield with a golden crown on top. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "25",
	    "chave": "FecharModal",
	    "arquivo": "25_FecharModal.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a thick red round close button with a white cross. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "26",
	    "chave": "BadgeGratis",
	    "arquivo": "26_BadgeGratis.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden star burst badge with small sparkles. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "27",
	    "chave": "BadgeResgatar",
	    "arquivo": "57_AlertaOk.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a green round check badge with a white check mark. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "28",
	    "chave": "FatiaOuro",
	    "arquivo": "01_Ouro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a single shiny gold coin with a star stamped in the center. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "29",
	    "chave": "FatiaGemas",
	    "arquivo": "02_Gemas.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a faceted cyan blue diamond gem. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "30",
	    "chave": "FatiaPocaoOuro",
	    "arquivo": "40_PocaoOuro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden potion bottle with a coin symbol on the label. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "31",
	    "chave": "FatiaPocaoDano",
	    "arquivo": "39_PocaoDano.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a red potion bottle with a sword symbol on the label. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "32",
	    "chave": "FatiaPet",
	    "arquivo": "32_FatiaPet.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a cute baby dragon with prismatic rainbow scales and tiny wings. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "33",
	    "chave": "FichaGiro",
	    "arquivo": "33_FichaGiro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden casino spin token with a tiny wheel embossed. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "34",
	    "chave": "PonteiroRoleta",
	    "arquivo": "34_PonteiroRoleta.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a downward pointing white triangle pointer with dark outline. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "35",
	    "chave": "CentroRoleta",
	    "arquivo": "35_CentroRoleta.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a round golden hub cap with a star in the middle. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "36",
	    "chave": "AroRoleta",
	    "arquivo": "36_AroRoleta.png",
	    "resolucao": "1024x1024",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: an ornate golden ring with evenly spaced round light bulbs. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "37",
	    "chave": "Confete",
	    "arquivo": "37_Confete.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a colorful confetti burst with ribbons and sparkles. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "38",
	    "chave": "PremioFallback",
	    "arquivo": "13_Presentes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a red wrapped gift box with a golden ribbon and bow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "39",
	    "chave": "PocaoDano",
	    "arquivo": "39_PocaoDano.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a red potion bottle with a sword symbol on the label. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "40",
	    "chave": "PocaoOuro",
	    "arquivo": "40_PocaoOuro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden potion bottle with a coin symbol on the label. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "41",
	    "chave": "PocaoVelocidade",
	    "arquivo": "41_PocaoVelocidade.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a blue potion bottle with a lightning symbol on the label. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "42",
	    "chave": "OvoPedra",
	    "arquivo": "42_OvoPedra.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a stone egg with rocky grey speckles. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "43",
	    "chave": "OvoCristalino",
	    "arquivo": "43_OvoCristalino.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a cyan crystal egg with faceted shine. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "44",
	    "chave": "OvoCosmico",
	    "arquivo": "44_OvoCosmico.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a purple galaxy egg with stars and nebula swirls. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "45",
	    "chave": "GearNormal",
	    "arquivo": "45_GearNormal.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: an iron pickaxe with a wooden handle. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "46",
	    "chave": "GearDourado",
	    "arquivo": "46_GearDourado.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden pickaxe with gem inlays. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "47",
	    "chave": "GearEtereo",
	    "arquivo": "47_GearEtereo.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a glowing cyan ethereal pickaxe with energy sparks. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "48",
	    "chave": "PasseVIP",
	    "arquivo": "48_PasseVIP.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden VIP crown pass card. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "49",
	    "chave": "PasseOuro",
	    "arquivo": "49_PasseOuro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a gold bar pass card with a coin. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "50",
	    "chave": "Cadeado",
	    "arquivo": "50_Cadeado.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a heavy golden padlock. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "51",
	    "chave": "RaridadeComum",
	    "arquivo": "51_RaridadeComum.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a grey circular rarity frame with a stone base. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "52",
	    "chave": "RaridadeRaro",
	    "arquivo": "52_RaridadeRaro.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a blue circular rarity frame with an ice crystal. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "53",
	    "chave": "RaridadeEpico",
	    "arquivo": "53_RaridadeEpico.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a purple circular rarity frame with a magic rune. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "54",
	    "chave": "RaridadeLendario",
	    "arquivo": "54_RaridadeLendario.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden circular rarity frame with a radiant star. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "55",
	    "chave": "AlertaAviso",
	    "arquivo": "55_AlertaAviso.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a yellow warning triangle with an exclamation mark. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "56",
	    "chave": "AlertaInfo",
	    "arquivo": "56_AlertaInfo.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a blue round information badge with three small white dots. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "57",
	    "chave": "AlertaOk",
	    "arquivo": "57_AlertaOk.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a green round check badge with a white check mark. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "58",
	    "chave": "CristalEter",
	    "arquivo": "58_CristalEter.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a tall cyan ether crystal cluster with inner glow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "59",
	    "chave": "Meteoro",
	    "arquivo": "59_Meteoro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a flaming meteor rock with an orange fire trail. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "60",
	    "chave": "Frenesi",
	    "arquivo": "60_Frenesi.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a bright yellow lightning bolt burst. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "61",
	    "chave": "ExtratorPrompt",
	    "arquivo": "61_ExtratorPrompt.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a small speech bubble containing a pickaxe. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "62",
	    "chave": "CoroaVIP",
	    "arquivo": "62_CoroaVIP.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a shiny golden crown with colored jewels. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "63",
	    "chave": "PlacaAltar",
	    "arquivo": "08_Rebirth.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden phoenix rising emblem inside a ring. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "64",
	    "chave": "PlacaForja",
	    "arquivo": "45_GearNormal.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: an iron pickaxe with a wooden handle. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "65",
	    "chave": "PlacaBancada",
	    "arquivo": "45_GearNormal.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: an iron pickaxe with a wooden handle. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "66",
	    "chave": "PlacaOvos",
	    "arquivo": "42_OvoPedra.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a stone egg with rocky grey speckles. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "67",
	    "chave": "PlacaSantoario",
	    "arquivo": "58_CristalEter.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a tall cyan ether crystal cluster with inner glow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "68",
	    "chave": "PlacaBauVIP",
	    "arquivo": "13_Presentes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a red wrapped gift box with a golden ribbon and bow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "69",
	    "chave": "PlacaPortal",
	    "arquivo": "69_PlacaPortal.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a glowing purple portal ring with swirling energy. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  },
	  {
	    "id": "70",
	    "chave": "PlacaFusao",
	    "arquivo": "07_Multiplicador.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden multiplier token with a curved arrow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "71",
	    "chave": "CheckVerde",
	    "arquivo": "57_AlertaOk.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a green round check badge with a white check mark. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": false
	  },
	  {
	    "id": "72",
	    "chave": "PlacaCodigos",
	    "arquivo": "72_PlacaCodigos.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden ticket with a keyhole punched in the middle. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon",
	    "gerar": true
	  }
	];

	// Somente artes originais recebem imagem; aliases herdam o asset da chave.
	const MANIFESTO = COMPLETO.filter((item) => item.gerar !== false);
	const TOTAL = MANIFESTO.length;

	const dormir = (ms) => new Promise((resolver) => setTimeout(resolver, ms));

	const texto = (elemento) =>
		elemento ? (elemento.innerText || elemento.textContent || "").replace(/\s+/g, " ").trim() : "";

	const visivel = (elemento) => {
		if (!elemento) return false;
		const caixa = elemento.getBoundingClientRect();
		return caixa.width > 0 && caixa.height > 0;
	};

	// ------------------------------------------------------------- rolagem ---

	// Container do chat: o maior elemento rolavel da pagina.
	const acharRolavel = () => {
		const candidatos = [
			document.querySelector("infinite-scroller"),
			document.querySelector("#chat-history"),
			document.querySelector("main"),
			document.scrollingElement,
		].filter(Boolean);
		for (const elemento of candidatos) {
			if (elemento.scrollHeight > elemento.clientHeight + 80) return elemento;
		}
		for (const elemento of document.querySelectorAll("div, section")) {
			if (elemento.scrollHeight > elemento.clientHeight + 200 && elemento.clientHeight > 200) return elemento;
		}
		return document.scrollingElement || document.documentElement;
	};

	// Rola do topo ao fim em passos suaves, dando tempo ao lazy-load.
	const rolarConversa = async () => {
		const area = acharRolavel();
		area.scrollTop = 0;
		await dormir(400);
		let voltas = 0;
		while (voltas < 400) {
			const antes = area.scrollTop;
			area.scrollTop = Math.min(area.scrollTop + 400, area.scrollHeight);
			await dormir(250);
			voltas += 1;
			const chegou = area.scrollTop + area.clientHeight >= area.scrollHeight - 8;
			if (chegou && area.scrollTop === antes) break;
		}
		await dormir(1200);
		console.log(`[Aether Extrator] conversa rolada ate o fim (${voltas} passos).`);
	};

	// ------------------------------------------------------------- turnos ---

	const acharTurnos = () => [...document.querySelectorAll("user-query, model-response")];

	const imagensGrandes = (raiz) =>
		[...raiz.querySelectorAll("img")].filter((img) => {
			const origem = img.currentSrc || img.src || "";
			if (!origem) return false;
			if (/avatar|profile|googleusercontent\.com\/a\//i.test(origem)) return false;
			return img.naturalWidth >= 256 && img.naturalHeight >= 256;
		});

	// ---------------------------------------------------------- casamento ---

	const semAcento = (valor) => valor.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();

	const palavras = (valor) =>
		new Set(
			semAcento(valor)
				.split(/[^a-z0-9]+/)
				.filter((parte) => parte.length > 3)
		);

	const miolo = (prompt) => {
		const marca = prompt.indexOf("front view:");
		return marca >= 0 ? prompt.slice(marca + "front view:".length) : prompt;
	};

	// Pontua pela parte caracteristica do prompt (o que vem depois de "front view:").
	const pontuar = (textoUsuario, item) => {
		const alvo = palavras(miolo(item.prompt));
		const dito = palavras(textoUsuario);
		let comuns = 0;
		for (const palavra of alvo) {
			if (dito.has(palavra)) comuns += 1;
		}
		return comuns;
	};

	const proximoLivre = (usados) => MANIFESTO.find((item) => !usados.has(item.arquivo)) || null;

	// --------------------------------------------------------------- bytes ---

	const paraPng = async (img) => {
		const origem = img.currentSrc || img.src || "";

		// 1) fetch com cookies: caminho mais fiel ao arquivo do servidor.
		if (origem && !origem.startsWith("data:")) {
			try {
				const resposta = await fetch(origem, { credentials: "include" });
				if (resposta.ok) {
					const tipo = resposta.headers.get("content-type") || "";
					const dados = new Uint8Array(await resposta.arrayBuffer());
					if (tipo.includes("png") || (dados[0] === 0x89 && dados[1] === 0x50)) return dados;
				}
			} catch (erro) {
				/* CORS ou rede: cai para o canvas. */
			}
		}

		// 2) data URI.
		if (origem.startsWith("data:")) {
			const binario = atob(origem.split(",")[1] || "");
			const bytes = new Uint8Array(binario.length);
			for (let i = 0; i < binario.length; i += 1) bytes[i] = binario.charCodeAt(i);
			return bytes;
		}

		// 3) canvas com copia anonima.
		const copia = new Image();
		copia.crossOrigin = "anonymous";
		copia.src = origem;
		if (!copia.complete) {
			await new Promise((resolver) => {
				copia.onload = resolver;
				copia.onerror = resolver;
				setTimeout(resolver, 8000);
			});
		}
		const tela = document.createElement("canvas");
		tela.width = copia.naturalWidth || img.naturalWidth;
		tela.height = copia.naturalHeight || img.naturalHeight;
		tela.getContext("2d").drawImage(copia, 0, 0);
		const blob = await new Promise((resolver) => tela.toBlob(resolver, "image/png"));
		if (!blob) throw new Error("canvas nao gerou PNG");
		return new Uint8Array(await blob.arrayBuffer());
	};

	// ----------------------------------------------------------- ZIP STORE ---

	const TABELA_CRC = (() => {
		const tabela = new Uint32Array(256);
		for (let n = 0; n < 256; n += 1) {
			let c = n;
			for (let k = 0; k < 8; k += 1) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
			tabela[n] = c >>> 0;
		}
		return tabela;
	})();

	const crc32 = (bytes) => {
		let crc = 0xffffffff;
		for (let i = 0; i < bytes.length; i += 1) {
			crc = TABELA_CRC[(crc ^ bytes[i]) & 0xff] ^ (crc >>> 8);
		}
		return (crc ^ 0xffffffff) >>> 0;
	};

	const textoBytes = (valor) => new TextEncoder().encode(valor);

	const dataHoraDos = (data) => {
		const hora =
			((data.getHours() << 11) | (data.getMinutes() << 5) | (data.getSeconds() >> 1)) & 0xffff;
		const dia = (((data.getFullYear() - 1980) << 9) | ((data.getMonth() + 1) << 5) | data.getDate()) & 0xffff;
		return { hora, dia };
	};

	const criarZip = () => {
		const partes = [];
		const centrais = [];
		let deslocamento = 0;

		return {
			adicionar(nome, dados) {
				const nomeBytes = textoBytes(nome);
				const { hora, dia } = dataHoraDos(new Date());
				const crc = crc32(dados);

				// Cabecalho local: 30 bytes fixos + nome.
				const local = new Uint8Array(30 + nomeBytes.length);
				const lv = new DataView(local.buffer);
				lv.setUint32(0, 0x04034b50, true);
				lv.setUint16(4, 20, true);
				lv.setUint16(6, 0x0800, true);
				lv.setUint16(8, 0, true);
				lv.setUint16(10, hora, true);
				lv.setUint16(12, dia, true);
				lv.setUint32(14, crc, true);
				lv.setUint32(18, dados.length, true);
				lv.setUint32(22, dados.length, true);
				lv.setUint16(26, nomeBytes.length, true);
				lv.setUint16(28, 0, true);
				local.set(nomeBytes, 30);

				// Entrada do diretorio central: 46 bytes fixos + nome.
				const central = new Uint8Array(46 + nomeBytes.length);
				const cv = new DataView(central.buffer);
				cv.setUint32(0, 0x02014b50, true);
				cv.setUint16(4, 20, true);
				cv.setUint16(6, 20, true);
				cv.setUint16(8, 0x0800, true);
				cv.setUint16(10, 0, true);
				cv.setUint16(12, hora, true);
				cv.setUint16(14, dia, true);
				cv.setUint32(16, crc, true);
				cv.setUint32(20, dados.length, true);
				cv.setUint32(24, dados.length, true);
				cv.setUint16(28, nomeBytes.length, true);
				cv.setUint16(30, 0, true);
				cv.setUint16(32, 0, true);
				cv.setUint16(34, 0, true);
				cv.setUint16(36, 0, true);
				cv.setUint32(38, 0, true);
				cv.setUint32(42, deslocamento, true);
				central.set(nomeBytes, 46);

				partes.push(local, dados);
				centrais.push(central);
				deslocamento += local.length + dados.length;
			},

			finalizar() {
				const tamanhoCentral = centrais.reduce((soma, parte) => soma + parte.length, 0);
				const eocd = new Uint8Array(22);
				const ev = new DataView(eocd.buffer);
				ev.setUint32(0, 0x06054b50, true);
				ev.setUint16(8, centrais.length, true);
				ev.setUint16(10, centrais.length, true);
				ev.setUint32(12, tamanhoCentral, true);
				ev.setUint32(16, deslocamento, true);
				return new Blob([...partes, ...centrais, eocd], { type: "application/zip" });
			},
		};
	};

	// ------------------------------------------------------------------ main ---

	(async () => {
		console.log(`[Aether Extrator] manifesto com ${MANIFESTO.length} artes originais.`);
		await rolarConversa();

		const turnos = acharTurnos();
		console.log(`[Aether Extrator] ${turnos.length} turno(s) na conversa.`);

		const zip = criarZip();
		const usados = new Set();
		const atribuidos = [];
		let ultimoTextoUsuario = "";

		for (const turno of turnos) {
			if (turno.tagName.toLowerCase() === "user-query") {
				ultimoTextoUsuario = texto(turno);
				continue;
			}

			const imagens = imagensGrandes(turno).filter(visivel);
			if (!imagens.length) continue;

			for (const img of imagens) {
				let escolhido = null;
				let melhorNota = 0;
				if (ultimoTextoUsuario) {
					for (const item of MANIFESTO) {
						if (usados.has(item.arquivo)) continue;
						const nota = pontuar(ultimoTextoUsuario, item);
						if (nota > melhorNota) {
							melhorNota = nota;
							escolhido = item;
						}
					}
				}
				if (!escolhido) escolhido = proximoLivre(usados);
				if (!escolhido) {
					console.warn("[Aether Extrator] imagem extra sem item livre no manifesto.");
					continue;
				}

				try {
					const bytes = await paraPng(img);
					zip.adicionar(escolhido.arquivo, bytes);
					usados.add(escolhido.arquivo);
					atribuidos.push({ arquivo: escolhido.arquivo, nota: melhorNota, bytes: bytes.length });
					console.log(
						`[Aether Extrator] ${escolhido.arquivo} <- ${melhorNota} palavra(s) em comum ` +
							`(${(bytes.length / 1024).toFixed(0)} KB)`
					);
				} catch (erro) {
					console.error(`[Aether Extrator] falhou em ${escolhido.arquivo}:`, erro);
				}
				await dormir(300);
			}
		}

		const faltando = MANIFESTO.filter((item) => !usados.has(item.arquivo)).map((item) => item.arquivo);

		console.log("=".repeat(62));
		console.log(`[Aether Extrator] imagens encontradas: ${atribuidos.length} de ${TOTAL}`);
		console.log(`[Aether Extrator] nomes: ${atribuidos.map((a) => a.arquivo).join(", ") || "nenhum"}`);
		if (faltando.length) {
			console.warn(`[Aether Extrator] faltando (${faltando.length}): ${faltando.join(", ")}`);
		} else {
			console.log("[Aether Extrator] manifesto completo: nenhuma arte faltando.");
		}
		console.log("=".repeat(62));

		if (!atribuidos.length) {
			console.error("[Aether Extrator] nenhuma imagem extraida; ZIP nao sera gerado.");
			window.__AETHER_EXTRATOR_ATIVO = false;
			return;
		}

		const blob = zip.finalizar();
		const url = URL.createObjectURL(blob);
		const link = document.createElement("a");
		link.href = url;
		link.download = NOME_ZIP;
		document.body.appendChild(link);
		link.click();
		setTimeout(() => {
			link.remove();
			URL.revokeObjectURL(url);
		}, 5000);

		console.log(`[Aether Extrator] ${NOME_ZIP} baixado (${(blob.size / 1024).toFixed(0)} KB).`);
		console.log("[Aether Extrator] agora rode: python tools/pipeline_icones_gemini.py --modo zip");
		window.__AETHER_EXTRATOR_ATIVO = false;
	})();
})();
