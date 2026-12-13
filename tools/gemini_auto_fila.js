/* =============================================================================
 * Aether Forge Simulator -- fila automatica de icones no Google Gemini
 * -----------------------------------------------------------------------------
 * COMO USAR
 *   1. Abra https://gemini.google.com/app e faca login na conta com limite maior.
 *   2. Abra o Console (F12 -> Console).
 *   3. Cole TODO o conteudo deste arquivo e pressione Enter.
 *   4. Deixe a aba em primeiro plano; a fila roda sozinha e baixa cada PNG.
 *   5. Em outro terminal, rode o vigia:
 *        python tools/pipeline_icones_gemini.py --modo vigiar
 *
 * CONTROLES (digite no Console a qualquer momento)
 *   window.PAUSAR_GEMINI = true    -> pausa depois do item atual
 *   window.PAUSAR_GEMINI = false   -> retoma a fila
 *   window.PARAR_GEMINI = true     -> encerra a fila de vez
 *
 * MODO IMAGEM
 *   O script tenta entrar em "Imagens" (barra lateral) ou em "+" -> "Criar imagem"
 *   e prefixa cada prompt com "Generate a 2D image: " para o Gemini gerar imagem
 *   em vez de responder em texto. Se a interface mudar, o prefixo continua
 *   valendo como pedido explicito de imagem.
 *
 * NOME DO ARQUIVO
 *   O download pelo botao nativo do Gemini usa nome proprio do servico. Quando o
 *   script baixa via fetch/canvas, ele grava o nome exato do manifesto
 *   (ex.: 01_Ouro.png). Nos dois casos o vigia Python casa o PNG com a proxima
 *   arte pendente, entao a fila nao perde o vinculo.
 * ========================================================================== */

(() => {
	"use strict";

	// ===== FAIXA DA FILA (posicao 1..54) =====
	const INICIO = 1;
	const FIM = 54;

	// ===== TEMPOS (ms) =====
	const PREFIXO_IMAGEM = "Generate a 2D image: ";
	const ESPERA_ENVIO = 500;
	const ESPERA_APOS_DOWNLOAD = 4000;
	const LIMITE_INICIO_GERACAO = 60000;
	const LIMITE_GERACAO = 300000;
	const LIMITE_SURGIR_IMAGEM = 60000;

	// ===== MANIFESTO (somente artes originais) =====
	const MANIFESTO = [
	  {
	    "id": "01",
	    "chave": "Ouro",
	    "arquivo": "01_Ouro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a single shiny gold coin with a star stamped in the center. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "02",
	    "chave": "Gemas",
	    "arquivo": "02_Gemas.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a faceted cyan blue diamond gem. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "03",
	    "chave": "Fragmentos",
	    "arquivo": "03_Fragmentos.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a jagged purple crystal shard. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "04",
	    "chave": "Mochila",
	    "arquivo": "04_Mochila.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a brown leather adventure backpack. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "05",
	    "chave": "XP",
	    "arquivo": "05_XP.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a glowing green experience star. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "06",
	    "chave": "Nivel",
	    "arquivo": "06_Nivel.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a round level-up badge with an upward chevron. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "07",
	    "chave": "Multiplicador",
	    "arquivo": "07_Multiplicador.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden multiplier token with a curved arrow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "08",
	    "chave": "Rebirth",
	    "arquivo": "08_Rebirth.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden phoenix rising emblem inside a ring. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "09",
	    "chave": "AlertaMochila",
	    "arquivo": "09_AlertaMochila.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a yellow warning triangle with a small backpack inside. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "10",
	    "chave": "GuiaObjetivo",
	    "arquivo": "10_GuiaObjetivo.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a rolled parchment quest scroll with a pointing arrow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "11",
	    "chave": "Loja",
	    "arquivo": "11_Loja.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a wooden market stall storefront with a striped awning. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "13",
	    "chave": "Presentes",
	    "arquivo": "13_Presentes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a red wrapped gift box with a golden ribbon and bow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "15",
	    "chave": "Missoes",
	    "arquivo": "15_Missoes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a calendar page with three check marks. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "18",
	    "chave": "BtnRoleta",
	    "arquivo": "18_BtnRoleta.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a colorful fortune wheel with a golden rim. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "19",
	    "chave": "BtnTempo",
	    "arquivo": "19_BtnTempo.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a stopwatch with a red top button. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "20",
	    "chave": "BtnPets",
	    "arquivo": "20_BtnPets.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a cute white paw print. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "21",
	    "chave": "BtnPocoes",
	    "arquivo": "21_BtnPocoes.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a round glass potion flask with purple liquid. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "22",
	    "chave": "BtnConfig",
	    "arquivo": "22_BtnConfig.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a silver gear cog. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "23",
	    "chave": "BtnVender",
	    "arquivo": "23_BtnVender.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a burlap coin sack with an upward arrow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "24",
	    "chave": "BtnAdmin",
	    "arquivo": "24_BtnAdmin.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a blue shield with a golden crown on top. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "25",
	    "chave": "FecharModal",
	    "arquivo": "25_FecharModal.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a thick red round close button with a white cross. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "26",
	    "chave": "BadgeGratis",
	    "arquivo": "26_BadgeGratis.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden star burst badge with small sparkles. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "32",
	    "chave": "FatiaPet",
	    "arquivo": "32_FatiaPet.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a cute baby dragon with prismatic rainbow scales and tiny wings. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "33",
	    "chave": "FichaGiro",
	    "arquivo": "33_FichaGiro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden casino spin token with a tiny wheel embossed. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "34",
	    "chave": "PonteiroRoleta",
	    "arquivo": "34_PonteiroRoleta.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a downward pointing white triangle pointer with dark outline. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "35",
	    "chave": "CentroRoleta",
	    "arquivo": "35_CentroRoleta.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a round golden hub cap with a star in the middle. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "36",
	    "chave": "AroRoleta",
	    "arquivo": "36_AroRoleta.png",
	    "resolucao": "1024x1024",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: an ornate golden ring with evenly spaced round light bulbs. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "37",
	    "chave": "Confete",
	    "arquivo": "37_Confete.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a colorful confetti burst with ribbons and sparkles. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "39",
	    "chave": "PocaoDano",
	    "arquivo": "39_PocaoDano.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a red potion bottle with a sword symbol on the label. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "40",
	    "chave": "PocaoOuro",
	    "arquivo": "40_PocaoOuro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden potion bottle with a coin symbol on the label. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "41",
	    "chave": "PocaoVelocidade",
	    "arquivo": "41_PocaoVelocidade.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a blue potion bottle with a lightning symbol on the label. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "42",
	    "chave": "OvoPedra",
	    "arquivo": "42_OvoPedra.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a stone egg with rocky grey speckles. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "43",
	    "chave": "OvoCristalino",
	    "arquivo": "43_OvoCristalino.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a cyan crystal egg with faceted shine. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "44",
	    "chave": "OvoCosmico",
	    "arquivo": "44_OvoCosmico.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a purple galaxy egg with stars and nebula swirls. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "45",
	    "chave": "GearNormal",
	    "arquivo": "45_GearNormal.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: an iron pickaxe with a wooden handle. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "46",
	    "chave": "GearDourado",
	    "arquivo": "46_GearDourado.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden pickaxe with gem inlays. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "47",
	    "chave": "GearEtereo",
	    "arquivo": "47_GearEtereo.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a glowing cyan ethereal pickaxe with energy sparks. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "48",
	    "chave": "PasseVIP",
	    "arquivo": "48_PasseVIP.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden VIP crown pass card. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "49",
	    "chave": "PasseOuro",
	    "arquivo": "49_PasseOuro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a gold bar pass card with a coin. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "50",
	    "chave": "Cadeado",
	    "arquivo": "50_Cadeado.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a heavy golden padlock. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "51",
	    "chave": "RaridadeComum",
	    "arquivo": "51_RaridadeComum.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a grey circular rarity frame with a stone base. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "52",
	    "chave": "RaridadeRaro",
	    "arquivo": "52_RaridadeRaro.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a blue circular rarity frame with an ice crystal. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "53",
	    "chave": "RaridadeEpico",
	    "arquivo": "53_RaridadeEpico.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a purple circular rarity frame with a magic rune. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "54",
	    "chave": "RaridadeLendario",
	    "arquivo": "54_RaridadeLendario.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden circular rarity frame with a radiant star. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "55",
	    "chave": "AlertaAviso",
	    "arquivo": "55_AlertaAviso.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a yellow warning triangle with an exclamation mark. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "56",
	    "chave": "AlertaInfo",
	    "arquivo": "56_AlertaInfo.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a blue round information badge with three small white dots. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "57",
	    "chave": "AlertaOk",
	    "arquivo": "57_AlertaOk.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a green round check badge with a white check mark. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "58",
	    "chave": "CristalEter",
	    "arquivo": "58_CristalEter.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a tall cyan ether crystal cluster with inner glow. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "59",
	    "chave": "Meteoro",
	    "arquivo": "59_Meteoro.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a flaming meteor rock with an orange fire trail. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "60",
	    "chave": "Frenesi",
	    "arquivo": "60_Frenesi.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a bright yellow lightning bolt burst. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "61",
	    "chave": "ExtratorPrompt",
	    "arquivo": "61_ExtratorPrompt.png",
	    "resolucao": "256x256",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a small speech bubble containing a pickaxe. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "62",
	    "chave": "CoroaVIP",
	    "arquivo": "62_CoroaVIP.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a shiny golden crown with colored jewels. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "69",
	    "chave": "PlacaPortal",
	    "arquivo": "69_PlacaPortal.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a glowing purple portal ring with swirling energy. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  },
	  {
	    "id": "72",
	    "chave": "PlacaCodigos",
	    "arquivo": "72_PlacaCodigos.png",
	    "resolucao": "512x512",
	    "prompt": "Roblox simulator game icon in Pet Simulator 99 style, thick dark outline, glossy vibrant colors, soft top-left highlight, front view: a golden ticket with a keyhole punched in the middle. Centered, isolated, plain solid pure white #FFFFFF background, no text, no letters, no numbers, no watermark, 2D game UI icon"
	  }
	];

	const dormir = (ms) => new Promise((resolver) => setTimeout(resolver, ms));

	const texto = (elemento) =>
		elemento ? (elemento.innerText || elemento.textContent || "").replace(/\s+/g, " ").trim() : "";

	const visivel = (elemento) => {
		if (!elemento) return false;
		const caixa = elemento.getBoundingClientRect();
		return caixa.width > 0 && caixa.height > 0;
	};

	const clicar = (elemento) => {
		if (!elemento) return false;
		elemento.dispatchEvent(new MouseEvent("mousedown", { bubbles: true }));
		elemento.dispatchEvent(new MouseEvent("mouseup", { bubbles: true }));
		elemento.click();
		return true;
	};

	const porRotulo = (raiz, rotulos) => {
		for (const rotulo of rotulos) {
			const seletor = [
				`button[aria-label*="${rotulo}" i]`,
				`[role="button"][aria-label*="${rotulo}" i]`,
				`button[data-test-id*="${rotulo}" i]`,
			].join(",");
			const achado = (raiz || document).querySelector(seletor);
			if (visivel(achado)) return achado;
		}
		return null;
	};

	// ---------------------------------------------------------- modo imagem ---

	const acharItemImagens = () => {
		const candidatos = [
			...document.querySelectorAll('a, button, [role="button"], [role="link"], [role="listitem"], li'),
		];
		const padroes = [/^imagens$/i, /^images$/i, /criar imagem/i, /create image/i];
		for (const padrao of padroes) {
			const achado = candidatos.find((elemento) => {
				if (!visivel(elemento)) return false;
				const rotulo = texto(elemento) || elemento.getAttribute("aria-label") || "";
				return padrao.test(rotulo.trim());
			});
			if (achado) return achado;
		}
		return null;
	};

	const ativarModoImagem = async () => {
		const item = acharItemImagens();
		if (item && clicar(item)) {
			await dormir(2500);
			console.log("[Aether Forge] modo Imagens ativado pela barra lateral.");
			return true;
		}

		const menu = porRotulo(document, ["Mais", "More", "Ferramentas", "Tools", "Adicionar"]);
		if (menu && clicar(menu)) {
			await dormir(900);
			const criar = [...document.querySelectorAll('button, [role="menuitem"], [role="button"], li')].find(
				(elemento) => visivel(elemento) && /criar imagem|create image/i.test(texto(elemento))
			);
			if (criar && clicar(criar)) {
				await dormir(2500);
				console.log("[Aether Forge] modo Imagens ativado pelo menu +.");
				return true;
			}
		}

		console.warn("[Aether Forge] item 'Imagens' nao encontrado; seguindo com o prefixo de imagem.");
		return false;
	};

	// -------------------------------------------------------------- editor ---

	const acharEditor = () =>
		document.querySelector('div[contenteditable="true"][role="textbox"]') ||
		document.querySelector('rich-textarea [contenteditable="true"]') ||
		document.querySelector('[aria-label*="Peça ao Gemini" i]') ||
		document.querySelector('[aria-label*="Ask Gemini" i]') ||
		document.querySelector("div.ql-editor[contenteditable='true']") ||
		document.querySelector('div[contenteditable="true"]');

	const escreverPrompt = (editor, conteudo) => {
		editor.focus();
		const selecao = window.getSelection();
		if (selecao) {
			const faixa = document.createRange();
			faixa.selectNodeContents(editor);
			selecao.removeAllRanges();
			selecao.addRange(faixa);
		}
		try {
			document.execCommand("delete", false, null);
		} catch (erro) {
			/* comando indisponivel: cai no textContent */
		}
		if (texto(editor).length > 0) {
			editor.textContent = "";
		}

		let inseriu = false;
		try {
			inseriu = document.execCommand("insertText", false, conteudo);
		} catch (erro) {
			inseriu = false;
		}
		// Sem o InputEvent o Gemini mantem o microfone no lugar do Enviar.
		editor.dispatchEvent(
			new InputEvent("input", {
				bubbles: true,
				cancelable: true,
				inputType: "insertText",
				data: conteudo,
			})
		);
		if (!inseriu || texto(editor).length < 10) {
			editor.textContent = conteudo;
			editor.dispatchEvent(new Event("change", { bubbles: true }));
			editor.dispatchEvent(
				new InputEvent("input", { bubbles: true, cancelable: true, inputType: "insertText", data: conteudo })
			);
		}
	};

	const acharEnviar = () => {
		const padroes = [
			'button[aria-label*="Enviar" i]',
			'button[aria-label*="Send" i]',
			"button.send-button",
			'button[aria-label*="Enviar mensagem" i]',
			'button[aria-label*="Enviar prompt" i]',
		];
		for (const seletor of padroes) {
			for (const botao of document.querySelectorAll(seletor)) {
				if (!visivel(botao)) continue;
				const desativado = botao.disabled || botao.getAttribute("aria-disabled") === "true";
				if (!desativado) return botao;
			}
		}
		// Variante Angular: button > mat-icon fonticon="send"
		for (const icone of document.querySelectorAll('mat-icon[fonticon="send"], mat-icon[data-mat-icon-name="send"]')) {
			const botao = icone.closest("button");
			if (botao && visivel(botao) && !botao.disabled) return botao;
		}
		return null;
	};

	const acharParar = () => {
		const direto = porRotulo(document, ["Parar", "Stop", "Cancelar", "Cancel response", "Parar resposta"]);
		if (direto) return direto;
		for (const icone of document.querySelectorAll('mat-icon[fonticon="stop"], mat-icon[data-mat-icon-name="stop"]')) {
			const botao = icone.closest("button");
			if (botao && visivel(botao)) return botao;
		}
		return null;
	};

	// ------------------------------------------------------------- imagens ---

	const imagensGrandes = (raiz) =>
		[...(raiz || document).querySelectorAll("img")].filter((img) => {
			const origem = img.currentSrc || img.src || "";
			if (!origem) return false;
			if (/avatar|profile|googleusercontent\.com\/a\//i.test(origem)) return false;
			const largura = img.naturalWidth || img.width || 0;
			const altura = img.naturalHeight || img.height || 0;
			return largura >= 256 || altura >= 200;
		});

	const contarImagens = () => imagensGrandes(document).length;

	const ultimaResposta = () => {
		const respostas = document.querySelectorAll("model-response");
		if (respostas.length) return respostas[respostas.length - 1];
		const mensagens = document.querySelectorAll("[data-test-id*='model']");
		return mensagens.length ? mensagens[mensagens.length - 1] : null;
	};

	const acharBotaoDownload = (raiz) => {
		const escopo = raiz || document;
		for (const icone of escopo.querySelectorAll(
			'mat-icon[fonticon="download"], mat-icon[data-mat-icon-name="download"]'
		)) {
			const botao = icone.closest("button");
			if (botao && visivel(botao)) return botao;
		}
		return porRotulo(escopo, ["Baixar", "Download", "Save image", "Baixar imagem"]);
	};

	const salvarBlob = (blob, nome) => {
		const url = URL.createObjectURL(blob);
		const link = document.createElement("a");
		link.href = url;
		link.download = nome;
		document.body.appendChild(link);
		link.click();
		setTimeout(() => {
			link.remove();
			URL.revokeObjectURL(url);
		}, 3000);
	};

	const dataUriParaBlob = (origem) => {
		const [cabecalho, dados] = origem.split(",");
		const tipo = (cabecalho.match(/data:(.*?);/) || [, "image/png"])[1];
		const binario = atob(dados);
		const bytes = new Uint8Array(binario.length);
		for (let i = 0; i < binario.length; i += 1) bytes[i] = binario.charCodeAt(i);
		return new Blob([bytes], { type: tipo });
	};

	const baixarImagem = async (img, nome) => {
		const origem = img.currentSrc || img.src || "";

		// 1) Botao nativo do Gemini (preserva o PNG original do servico).
		const container = img.closest("model-response") || img.parentElement || document;
		container.dispatchEvent(new MouseEvent("mouseover", { bubbles: true }));
		img.dispatchEvent(new MouseEvent("mouseover", { bubbles: true }));
		await dormir(500);
		const nativo = acharBotaoDownload(container) || acharBotaoDownload(ultimaResposta() || document);
		if (nativo) {
			clicar(nativo);
			return "nativo";
		}

		// 2) data URI: converte direto, sem rede.
		if (origem.startsWith("data:")) {
			salvarBlob(dataUriParaBlob(origem), nome);
			return "data";
		}

		// 3) download pela rede com o nome exato do manifesto.
		try {
			const resposta = await fetch(origem, { credentials: "include" });
			if (resposta.ok) {
				salvarBlob(await resposta.blob(), nome);
				return "fetch";
			}
		} catch (erro) {
			/* CORS bloqueado: cai para o canvas. */
		}

		// 4) canvas como ultimo recurso.
		try {
			const tela = document.createElement("canvas");
			tela.width = img.naturalWidth || img.width;
			tela.height = img.naturalHeight || img.height;
			tela.getContext("2d").drawImage(img, 0, 0);
			const blob = await new Promise((resolver) => tela.toBlob(resolver, "image/png"));
			if (blob) {
				salvarBlob(blob, nome);
				return "canvas";
			}
		} catch (erro) {
			/* canvas contaminado: sem saida automatica. */
		}
		return "";
	};

	// --------------------------------------------------------------- apoio ---

	const aguardar = async (condicao, limite, passo = 500) => {
		const fim = Date.now() + limite;
		while (Date.now() < fim) {
			if (condicao()) return true;
			await dormir(passo);
		}
		return false;
	};

	const pausa = async () => {
		while (window.PAUSAR_GEMINI === true) await dormir(1000);
	};

	const fila = MANIFESTO.filter((_, indice) => {
		const posicao = indice + 1;
		return posicao >= INICIO && posicao <= FIM;
	});

	const total = fila.length;
	const relogio = () => new Date().toLocaleTimeString("pt-BR");

	console.log(
		`[Aether Forge] fila pronta: ${total} icone(s) da posicao ${INICIO} a ${FIM}. ` +
			"Pause com window.PAUSAR_GEMINI = true."
	);

	(async () => {
		await ativarModoImagem();

		for (let indice = 0; indice < total; indice += 1) {
			if (window.PARAR_GEMINI === true) {
				console.warn("[Aether Forge] fila encerrada por window.PARAR_GEMINI.");
				return;
			}
			await pausa();

			const item = fila[indice];
			const etiqueta = String(indice + 1).padStart(2, "0");
			console.log(`[${etiqueta}/${total}] Gerando e baixando: ${item.arquivo}`);

			const editor = acharEditor();
			if (!editor) {
				console.error("[Aether Forge] campo de prompt nao encontrado. A aba esta no Gemini?");
				return;
			}

			const antes = contarImagens();
			const respostasAntes = document.querySelectorAll("model-response").length;

			escreverPrompt(editor, PREFIXO_IMAGEM + item.prompt);
			await dormir(ESPERA_ENVIO);

			const enviar = acharEnviar();
			if (enviar) {
				clicar(enviar);
			} else {
				editor.focus();
				editor.dispatchEvent(
					new KeyboardEvent("keydown", {
						key: "Enter",
						code: "Enter",
						keyCode: 13,
						which: 13,
						bubbles: true,
						cancelable: true,
					})
				);
			}

			const comecou = await aguardar(
				() =>
					acharParar() !== null ||
					document.querySelectorAll("model-response").length > respostasAntes ||
					contarImagens() > antes,
				LIMITE_INICIO_GERACAO
			);
			if (!comecou) {
				console.error(`[Aether Forge] o Gemini nao respondeu para ${item.arquivo}. Abortando.`);
				return;
			}

			const terminou = await aguardar(() => acharParar() === null, LIMITE_GERACAO, 700);
			if (!terminou) {
				console.warn(`[Aether Forge] geracao de ${item.arquivo} demorou demais.`);
			}

			const surgiu = await aguardar(() => contarImagens() > antes, LIMITE_SURGIR_IMAGEM, 700);
			if (!surgiu) {
				console.error(`[Aether Forge] nenhuma imagem encontrada para ${item.arquivo}. Pulando.`);
				await dormir(1500);
				continue;
			}
			await dormir(1500);

			const resposta = ultimaResposta();
			const noBloco = imagensGrandes(resposta);
			const todas = imagensGrandes(document);
			const alvo = noBloco.length ? noBloco[noBloco.length - 1] : todas[todas.length - 1];

			const caminho = await baixarImagem(alvo, item.arquivo);
			if (!caminho) {
				console.error(`[Aether Forge] download de ${item.arquivo} falhou. Pulando.`);
			} else {
				console.log(
					`[${etiqueta}/${total}] OK ${item.arquivo} (${item.resolucao}) via ${caminho} ` +
						`as ${relogio()} -- aguardando o vigia Python.`
				);
			}
			await dormir(ESPERA_APOS_DOWNLOAD);
		}
		console.log("[Aether Forge] fila concluida. Confira assets/icons/ e rode --modo upload-pendentes.");
	})();
})();
