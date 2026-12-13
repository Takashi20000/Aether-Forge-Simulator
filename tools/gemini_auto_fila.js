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
 *   O script clica APENAS no item "Imagens" da barra lateral (texto exato) e
 *   prefixa cada prompt com "Generate a 2D image: ". Nenhum menu "+" e aberto:
 *   aquele botao abre o seletor de arquivos do Windows ("gemini.google.com wants
 *   to open") em vez de enviar o prompt.
 *
 * DETECCAO DA IMAGEM
 *   Antes de enviar, o script guarda o src de todas as <img> grandes ja carregadas.
 *   A imagem nova e a primeira com complete=true, naturalWidth e naturalHeight
 *   >= 256 cujo src esta fora desse conjunto -- sem depender do botao de parar,
 *   que continua no DOM escondido depois que a geracao termina.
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
	const INICIO = 2;
	const FIM = 54;

	// ===== TEMPOS (ms) =====
	const PREFIXO_IMAGEM = "Generate a 2D image: ";
	const ESPERA_ENVIO = 400;
	const ESPERA_APOS_DOWNLOAD = 4000;
	const LIMITE_INICIO_GERACAO = 60000;
	const LIMITE_GERACAO = 300000;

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

	// Somente a barra lateral, com texto exato: nada de menu "+" nem anexos.
	const acharItemImagens = () => {
		for (const elemento of document.querySelectorAll("a, button")) {
			if (!visivel(elemento)) continue;
			const rotulo = texto(elemento);
			if (/^(imagens|images)$/i.test(rotulo)) return elemento;
		}
		return null;
	};

	// Ativa o chip "Imagens" apenas se existir o item explicito na barra lateral.
	// Nenhum clique dentro da caixa de texto: ali fica o "+" que abre arquivos.
	const ativarModoImagem = async () => {
		const item = acharItemImagens();
		if (!item) {
			console.warn("[Aether Forge] chip 'Imagens' nao encontrado; o prefixo do prompt ja pede imagem.");
			return false;
		}
		clicar(item);
		await dormir(2500);
		console.log("[Aether Forge] chip 'Imagens' ativado pela barra lateral.");
		return true;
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

	// Rotulos que nunca podem ser clicados: anexo, arquivo, microfone, menus.
	const PROIBIDOS =
		/carregar|anexar|adicionar|\badd\b|upload|arquivo|ficheiro|\bfile\b|microfone|\bmic\b|propor[çc][ãa]o|formato|imagens|images|hydrogen|mais|\bmore\b/i;

	const rotuloBotao = (botao) =>
		[botao.getAttribute("aria-label") || "", botao.getAttribute("data-test-id") || "", texto(botao)]
			.join(" ")
			.trim();

	const candidatoValido = (botao) => {
		if (!botao || !visivel(botao)) return false;
		if (botao.disabled || botao.getAttribute("aria-disabled") === "true") return false;
		return !PROIBIDOS.test(rotuloBotao(botao));
	};

	// Escolha geometrica: so a metade direita da caixa de texto e o botao mais a direita.
	const acharEnviar = (editor) => {
		const caixa = editor.getBoundingClientRect();
		const limiteEsquerdo = caixa.left + caixa.width * 0.45;
		const area = editor.closest("fieldset, .input-area, rich-textarea")?.parentElement || document;

		const candidatos = [];
		for (const botao of area.querySelectorAll("button")) {
			if (!candidatoValido(botao)) continue;
			// O "+" fica a esquerda: fora da faixa permitida.
			if (botao.getBoundingClientRect().left < limiteEsquerdo) continue;
			candidatos.push(botao);
		}
		if (!candidatos.length) return null;

		// Preferencia semantica pelo botao de enviar; sem ele, vale a geometria.
		const semanticos = candidatos.filter((botao) => {
			const rotulo = rotuloBotao(botao);
			if (/enviar|send/i.test(rotulo)) return true;
			if (botao.classList.contains("send-button")) return true;
			return Boolean(
				botao.querySelector(
					'mat-icon[fonticon="send"], mat-icon[fonticon="arrow_upward"], mat-icon[data-mat-icon-name="send"]'
				)
			);
		});
		const lista = semanticos.length ? semanticos : candidatos;

		// O mais a direita vence: e a seta azul de envio.
		return lista.reduce((melhor, atual) =>
			atual.getBoundingClientRect().right > melhor.getBoundingClientRect().right ? atual : melhor
		);
	};

	// Enter no proprio campo: caminho alternativo quando o botao nao aparece.
	const enviarPorEnter = (editor) => {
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
	};

	// O Gemini mantem o botao de parar no HTML (display:none) apos concluir:
	// so vale se estiver realmente renderizado na tela.
	const realmenteVisivel = (elemento) => {
		if (!elemento) return false;
		const estilo = getComputedStyle(elemento);
		if (estilo.display === "none" || estilo.visibility === "hidden" || estilo.opacity === "0") return false;
		if (elemento.offsetParent === null && estilo.position !== "fixed") return false;
		const caixa = elemento.getBoundingClientRect();
		return caixa.width > 0 && caixa.height > 0;
	};

	const acharParar = () => {
		const direto = porRotulo(document, ["Parar", "Stop", "Parar resposta"]);
		if (direto && realmenteVisivel(direto)) return direto;
		for (const icone of document.querySelectorAll('mat-icon[fonticon="stop"], mat-icon[data-mat-icon-name="stop"]')) {
			const botao = icone.closest("button");
			if (botao && realmenteVisivel(botao)) return botao;
		}
		return null;
	};

	// ------------------------------------------------------------- imagens ---

	// Todas as <img> da pagina, incluindo shadow roots abertos.
	const todasImagens = (raiz = document, acumulado = []) => {
		for (const img of raiz.querySelectorAll("img")) acumulado.push(img);
		for (const elemento of raiz.querySelectorAll("*")) {
			if (elemento.shadowRoot) todasImagens(elemento.shadowRoot, acumulado);
		}
		return acumulado;
	};

	// Imagem de verdade: carregada e grande (descarta avatares e icones).
	const imagemGerada = (img) => {
		if (!img || !img.src) return false;
		if (/avatar|profile|googleusercontent\.com\/a\//i.test(img.src)) return false;
		return img.complete && img.naturalWidth >= 256 && img.naturalHeight >= 256;
	};

	// Conjunto de srcs ja presentes: a nova imagem e a que ficar de fora.
	const srcsGrandes = () => {
		const conjunto = new Set();
		for (const img of todasImagens()) {
			if (imagemGerada(img)) conjunto.add(img.src);
		}
		return conjunto;
	};

	const acharImagemNova = (srcsAntes) => {
		for (const img of todasImagens()) {
			if (!imagemGerada(img)) continue;
			if (srcsAntes.has(img.src)) continue;
			return img;
		}
		return null;
	};

	// Botoes de download do card: data-test-id, aria-label e mat-icon.
	const acharBotaoDownload = (raiz) => {
		const escopo = raiz || document;
		const direto = escopo.querySelector('button[data-test-id="download-generated-image-button"]');
		if (visivel(direto)) return direto;
		const porAria = porRotulo(escopo, ["Baixar", "Download"]);
		if (porAria) return porAria;
		for (const icone of escopo.querySelectorAll(
			'mat-icon[fonticon="download"], mat-icon[data-mat-icon-name="download"]'
		)) {
			const botao = icone.closest("button");
			if (visivel(botao)) return botao;
		}
		return null;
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

	// Baixa sem abrir janela: hover revela o botao nativo; senao, fetch direto.
	const baixarImagem = async (img, nome) => {
		const origem = img.currentSrc || img.src || "";
		const container =
			img.closest("generated-image, single-image, .image-container, figure") || img.parentElement || document;

		// 1) O Gemini esconde o download atras do hover no card.
		for (const alvoHover of [img, container]) {
			if (!alvoHover) continue;
			alvoHover.dispatchEvent(new MouseEvent("mouseenter", { bubbles: true }));
			alvoHover.dispatchEvent(new MouseEvent("mouseover", { bubbles: true }));
		}

		// Espera no maximo 800 ms pelo botao nativo.
		let nativo = null;
		const limite = Date.now() + 800;
		while (Date.now() < limite) {
			nativo = acharBotaoDownload(container) || acharBotaoDownload(document);
			if (nativo) break;
			await dormir(200);
		}
		if (nativo) {
			clicar(nativo);
			return "nativo";
		}

		// 2) data URI: converte direto, sem rede.
		if (origem.startsWith("data:")) {
			salvarBlob(dataUriParaBlob(origem), nome);
			return "data";
		}

		// 3) Fallback: fetch com cookies -> blob -> <a download>.
		try {
			const resposta = await fetch(origem, { credentials: "include" });
			if (resposta.ok) {
				salvarBlob(await resposta.blob(), nome);
				return "fetch";
			}
		} catch (erro) {
			/* CORS bloqueado: cai para o canvas. */
		}

		// 4) Canvas com copia anonima: ultimo recurso quando o CORS bloqueia.
		try {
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

	// Bloqueio em fase de captura: nenhum clique chega a abrir o seletor de arquivos.
	let restaurarBloqueio = () => {};

	const instalarBloqueio = () => {
		window.__AETHER_FILA_ATIVA = true;
		const cliqueOriginal = HTMLInputElement.prototype.click;

		const aoClicar = (evento) => {
			if (!window.__AETHER_FILA_ATIVA) return;
			const alvo = evento.target;
			if (alvo && alvo.tagName === "INPUT" && String(alvo.type).toLowerCase() === "file") {
				evento.preventDefault();
				evento.stopImmediatePropagation();
				console.warn("[Aether Forge] clique em input[type=file] bloqueado.");
			}
		};

		document.addEventListener("click", aoClicar, true);
		HTMLInputElement.prototype.click = function (...argumentos) {
			if (window.__AETHER_FILA_ATIVA && String(this.type).toLowerCase() === "file") {
				console.warn("[Aether Forge] input file ignorado durante a fila.");
				return undefined;
			}
			return cliqueOriginal.apply(this, argumentos);
		};

		restaurarBloqueio = () => {
			window.__AETHER_FILA_ATIVA = false;
			document.removeEventListener("click", aoClicar, true);
			HTMLInputElement.prototype.click = cliqueOriginal;
			restaurarBloqueio = () => {};
		};
	};

	// Pausa: devolve o site ao normal e reinstala o bloqueio ao retomar.
	const pausa = async () => {
		if (window.PAUSAR_GEMINI !== true) return;
		restaurarBloqueio();
		while (window.PAUSAR_GEMINI === true) await dormir(1000);
		instalarBloqueio();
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
		instalarBloqueio();
		await ativarModoImagem();

		for (let indice = 0; indice < total; indice += 1) {
			if (window.PARAR_GEMINI === true) {
				console.warn("[Aether Forge] fila encerrada por window.PARAR_GEMINI.");
				restaurarBloqueio();
				return;
			}
			await pausa();

			const item = fila[indice];
			const etiqueta = String(indice + 1).padStart(2, "0");
			console.log(`[${etiqueta}/${total}] Gerando e baixando: ${item.arquivo}`);

			const editor = acharEditor();
			if (!editor) {
				console.error("[Aether Forge] campo de prompt nao encontrado. A aba esta no Gemini?");
				restaurarBloqueio();
				return;
			}

			// Guarda os srcs ja carregados: a resposta sera a primeira fora do conjunto.
			const srcsAntes = srcsGrandes();

			escreverPrompt(editor, PREFIXO_IMAGEM + item.prompt);
			await dormir(ESPERA_ENVIO);

			// Botao azul primeiro; Enter no campo como plano B. Nunca o "+".
			const enviar = acharEnviar(editor);
			if (enviar) {
				clicar(enviar);
			} else {
				enviarPorEnter(editor);
			}

			// Nao depende do botao de parar (ele fica escondido no DOM).
			const comecou = await aguardar(
				() => acharImagemNova(srcsAntes) !== null || acharParar() !== null,
				LIMITE_INICIO_GERACAO
			);
			if (!comecou) {
				console.error(`[Aether Forge] o Gemini nao respondeu para ${item.arquivo}. Abortando.`);
				restaurarBloqueio();
				return;
			}

			const gerou = await aguardar(() => acharImagemNova(srcsAntes) !== null, LIMITE_GERACAO, 700);
			const alvo = gerou ? acharImagemNova(srcsAntes) : null;
			if (!alvo) {
				console.error(`[Aether Forge] nenhuma imagem nova para ${item.arquivo}. Pulando.`);
				await dormir(1500);
				continue;
			}

			console.log(`[${etiqueta}/${total}] Imagem detetada, a transferir...`);
			await dormir(1200);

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
		restaurarBloqueio();
		console.log("[Aether Forge] fila concluida. Confira assets/icons/ e rode --modo upload-pendentes.");
	})();
})();
