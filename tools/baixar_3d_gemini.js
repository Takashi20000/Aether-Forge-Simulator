
/* =============================================================================
 * Aether Forge -- extrator das referencias 3D da conversa do Gemini
 * -----------------------------------------------------------------------------
 * COMO USAR
 *   1. Abra a conversa onde as imagens 3D foram geradas.
 *   2. F12 -> Console -> cole TODO este arquivo.
 *   3. Ele rola a conversa, casa cada imagem com o manifesto e baixa os PNGs.
 *
 * PULAR_INDICES: posicoes (1..N) que NAO devem ser baixadas de novo.
 * ========================================================================== */

(() => {
	"use strict";

	const MANIFESTO = [
  {
    "id": "01",
    "chave": "OvoPedra",
    "arquivo": "3d_01_OvoPedra.png",
    "categoria": "Ovos",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cracked stone egg with mossy patches and warm glowing seams",
    "gerar": true
  },
  {
    "id": "02",
    "chave": "OvoCristalino",
    "arquivo": "3d_02_OvoCristalino.png",
    "categoria": "Ovos",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a crystal egg made of translucent blue shards with a bright core",
    "gerar": true
  },
  {
    "id": "03",
    "chave": "OvoCosmico",
    "arquivo": "3d_03_OvoCosmico.png",
    "categoria": "Ovos",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cosmic egg covered in star specks and violet nebula swirls",
    "gerar": true
  },
  {
    "id": "04",
    "chave": "BancadaGear",
    "arquivo": "3d_04_BancadaGear.png",
    "categoria": "Estacoes",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a sturdy wooden gear workbench with an anvil and tool rack",
    "gerar": true
  },
  {
    "id": "05",
    "chave": "Forja",
    "arquivo": "3d_05_Forja.png",
    "categoria": "Estacoes",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a stone forge with a glowing furnace mouth and chimney",
    "gerar": true
  },
  {
    "id": "06",
    "chave": "AltarRebirth",
    "arquivo": "3d_06_AltarRebirth.png",
    "categoria": "Estacoes",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a floating stone altar with a levitating orange gem and runic ring",
    "gerar": true
  },
  {
    "id": "07",
    "chave": "MaquinaFusao",
    "arquivo": "3d_07_MaquinaFusao.png",
    "categoria": "Estacoes",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a fusion machine with two glass chambers, pipes and purple energy",
    "gerar": true
  },
  {
    "id": "08",
    "chave": "SantuarioEter",
    "arquivo": "3d_08_SantuarioEter.png",
    "categoria": "Estacoes",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a small floating shrine with four pillars and a levitating cyan crystal",
    "gerar": true
  },
  {
    "id": "09",
    "chave": "BauVIP",
    "arquivo": "3d_09_BauVIP.png",
    "categoria": "Estacoes",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: an ornate golden treasure chest with a crown emblem and gem lock",
    "gerar": true
  },
  {
    "id": "10",
    "chave": "CristalComum",
    "arquivo": "3d_10_CristalComum.png",
    "categoria": "Cristais",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cluster of small gray-blue crystal spikes growing from a rock base",
    "gerar": true
  },
  {
    "id": "11",
    "chave": "CristalRaro",
    "arquivo": "3d_11_CristalRaro.png",
    "categoria": "Cristais",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a tall emerald green crystal cluster with faceted faces",
    "gerar": true
  },
  {
    "id": "12",
    "chave": "CristalEtereo",
    "arquivo": "3d_12_CristalEtereo.png",
    "categoria": "Cristais",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a violet crystal cluster with floating shards orbiting it",
    "gerar": true
  },
  {
    "id": "13",
    "chave": "CristalEter",
    "arquivo": "3d_13_CristalEter.png",
    "categoria": "Cristais",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: an unstable cyan crystal with electric arcs and inner glow",
    "gerar": true
  },
  {
    "id": "14",
    "chave": "ExtratorNormal",
    "arquivo": "3d_14_ExtratorNormal.png",
    "categoria": "Extratores",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a chunky handheld mining pick with a wooden handle and iron head",
    "gerar": true
  },
  {
    "id": "15",
    "chave": "ExtratorDourado",
    "arquivo": "3d_15_ExtratorDourado.png",
    "categoria": "Extratores",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a golden mining pick with engraved patterns and a gem pommel",
    "gerar": true
  },
  {
    "id": "16",
    "chave": "ExtratorEtereo",
    "arquivo": "3d_16_ExtratorEtereo.png",
    "categoria": "Extratores",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a floating ethereal pick made of translucent violet crystal",
    "gerar": true
  },
  {
    "id": "17",
    "chave": "PetGolem",
    "arquivo": "3d_17_PetGolem.png",
    "categoria": "Pets",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cute chubby rock golem pet with glowing moss eyes",
    "gerar": true
  },
  {
    "id": "18",
    "chave": "PetCristalito",
    "arquivo": "3d_18_PetCristalito.png",
    "categoria": "Pets",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cute small crystal creature with a faceted body and big eyes",
    "gerar": true
  },
  {
    "id": "19",
    "chave": "PetGuardiao",
    "arquivo": "3d_19_PetGuardiao.png",
    "categoria": "Pets",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cute armored guardian pet with a magma core and tiny shield",
    "gerar": true
  },
  {
    "id": "20",
    "chave": "PetFenix",
    "arquivo": "3d_20_PetFenix.png",
    "categoria": "Pets",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cute phoenix pet with fiery orange feathers and spread wings",
    "gerar": true
  },
  {
    "id": "21",
    "chave": "PetDragaoPrismatico",
    "arquivo": "3d_21_PetDragaoPrismatico.png",
    "categoria": "Pets",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cute prismatic dragon pet with rainbow crystal scales and small wings",
    "gerar": true
  },
  {
    "id": "22",
    "chave": "PetCoruja",
    "arquivo": "3d_22_PetCoruja.png",
    "categoria": "Pets",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cute owl pet with crystal eyes and soft blue feathers",
    "gerar": true
  },
  {
    "id": "23",
    "chave": "Portal",
    "arquivo": "3d_23_Portal.png",
    "categoria": "Cenario",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a stone arch portal with a swirling blue energy surface",
    "gerar": true
  },
  {
    "id": "24",
    "chave": "PlacaZona",
    "arquivo": "3d_24_PlacaZona.png",
    "categoria": "Cenario",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a wooden signpost with a blank board and two stone supports",
    "gerar": true
  },
  {
    "id": "25",
    "chave": "MoedaGigante",
    "arquivo": "3d_25_MoedaGigante.png",
    "categoria": "Cenario",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a giant shiny gold coin standing upright with a star embossed",
    "gerar": true
  },
  {
    "id": "26",
    "chave": "Meteorito",
    "arquivo": "3d_26_Meteorito.png",
    "categoria": "Cenario",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a flaming meteor rock with molten cracks and smoke wisps",
    "gerar": true
  },
  {
    "id": "27",
    "chave": "BauCodigos",
    "arquivo": "3d_27_BauCodigos.png",
    "categoria": "Cenario",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a cartoon wooden code chest with golden trim and a glowing keyhole",
    "gerar": true
  },
  {
    "id": "28",
    "chave": "ArvoreCristal",
    "arquivo": "3d_28_ArvoreCristal.png",
    "categoria": "Cenario",
    "resolucao": "1024x1024",
    "prompt": "3D game asset reference for a Roblox simulator, chunky low-poly style, single object, clean three-quarter view, soft studio lighting, subtle rim light, plain solid light gray #C8C8C8 background, no ground shadow, no text, no letters, no numbers, no watermark, no logo, centered, 3D game asset reference: a stylized stylized tree with crystal leaves and a thick trunk",
    "gerar": true
  }
];
	const PULAR_INDICES = [];
	const dormir = (ms) => new Promise((r) => setTimeout(r, ms));
	const log = (...a) => console.log("[Aether 3D extrator]", ...a);

	if (window.__AETHER_EXTRATOR_3D) {
		log("extracao ja em andamento");
		return;
	}
	window.__AETHER_EXTRATOR_3D = true;

	function rolarConversa() {
		const containers = [
			document.querySelector("infinite-scroller"),
			document.querySelector("#chat-history"),
			document.querySelector("main"),
		].filter(Boolean);
		const alvo = containers[0] || document.scrollingElement;
		let anterior = -1;
		let passos = 0;
		while (passos < 400) {
			if (alvo.scrollTop === anterior) break;
			anterior = alvo.scrollTop;
			alvo.scrollTop = alvo.scrollTop + 400;
			passos++;
		}
		alvo.scrollTop = alvo.scrollHeight;
		return passos;
	}

	function palavras(texto) {
		return String(texto || "")
			.toLowerCase()
			.normalize("NFD")
			.replace(/[\u0300-\u036f]/g, "")
			.split(/[^a-z0-9]+/)
			.filter((p) => p.length > 3);
	}

	function pontuar(item, textoUsuario) {
		const alvo = palavras(item.prompt.split("front view:").pop() || item.prompt);
		const fonte = new Set(palavras(textoUsuario));
		let nota = 0;
		for (const p of alvo) if (fonte.has(p)) nota++;
		return nota;
	}

	function imagemValida(img) {
		return img && img.complete && img.naturalWidth >= 256 && img.naturalHeight >= 256;
	}

	function paraPng(img, nome) {
		return new Promise((resolve) => {
			try {
				const canvas = document.createElement("canvas");
				canvas.width = img.naturalWidth;
				canvas.height = img.naturalHeight;
				canvas.getContext("2d").drawImage(img, 0, 0);
				canvas.toBlob(
					(blob) => {
						const url = URL.createObjectURL(blob);
						const a = document.createElement("a");
						a.href = url;
						a.download = nome;
						document.body.appendChild(a);
						a.click();
						a.remove();
						setTimeout(() => URL.revokeObjectURL(url), 8000);
						resolve(true);
					},
					"image/png",
					1
				);
			} catch (erro) {
				log("falha ao converter", nome, erro);
				resolve(false);
			}
		});
	}

	async function principal() {
		const passos = rolarConversa();
		log(`rolagem: ${passos} passos`);
		await dormir(1500);

		const turnos = Array.from(document.querySelectorAll("user-query, model-response"));
		let ultimoUsuario = "";
		let indice = 0;
		const usados = new Set();
		let baixados = 0;

		for (const turno of turnos) {
			if (turno.tagName.toLowerCase() === "user-query") {
				ultimoUsuario = turno.textContent || "";
				continue;
			}
			const imgs = Array.from(turno.querySelectorAll("img")).filter(imagemValida);
			if (imgs.length === 0) continue;
			indice++;
			if (PULAR_INDICES.includes(indice)) {
				log(`#${indice} pulado por PULAR_INDICES`);
				continue;
			}
			let melhor = null;
			let melhorNota = 0;
			for (const item of MANIFESTO) {
				if (usados.has(item.arquivo)) continue;
				const nota = pontuar(item, ultimoUsuario);
				if (nota > melhorNota) {
					melhorNota = nota;
					melhor = item;
				}
			}
			if (!melhor) {
				melhor = MANIFESTO.find((item) => !usados.has(item.arquivo)) || null;
			}
			if (!melhor) {
				log("manifesto esgotado");
				break;
			}
			usados.add(melhor.arquivo);
			await paraPng(imgs[0], melhor.arquivo);
			baixados++;
			await dormir(600);
		}
		log(`concluido: ${baixados} imagem(ns) baixada(s) de ${MANIFESTO.length}`);
		window.__AETHER_EXTRATOR_3D = false;
	}

	principal();
})();
