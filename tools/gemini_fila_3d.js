
/* =============================================================================
 * Aether Forge -- fila de referencias 3D no Google Gemini
 * -----------------------------------------------------------------------------
 * COMO USAR
 *   1. Abra https://gemini.google.com/app
 *   2. F12 -> Console -> cole TODO este arquivo e pressione Enter.
 *   3. Deixe rodando: ele envia um prompt, espera a imagem e baixa o PNG.
 *   Pausar:   window.PAUSAR_GEMINI_3D = true
 *   Retomar:  window.PAUSAR_GEMINI_3D = false
 *   Parar:    window.PARAR_GEMINI_3D = true
 * ========================================================================== */

(() => {
	"use strict";

	const FILA = [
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
	const INICIO = 1;
	const FIM = 28;
	const PREFIXO = "Generate an image: ";
	const ESPERA_ENVIO = 450;
	const ESPERA_POS_DOWNLOAD = 4000;
	const LIMITE_GERACAO = 300000;
	const LIMITE_SURGIR = 45000;

	const dormir = (ms) => new Promise((r) => setTimeout(r, ms));
	const log = (...a) => console.log("[Aether 3D]", ...a);
	window.__AETHER_FILA_3D = true;
	window.PAUSAR_GEMINI_3D = false;
	window.PARAR_GEMINI_3D = false;

	// ---- bloqueio total de <input type="file"> enquanto a fila roda ----
	const clickOriginal = HTMLInputElement.prototype.click;
	function bloquearArquivos() {
		HTMLInputElement.prototype.click = function () {
			if (this.type === "file" && window.__AETHER_FILA_3D) {
				log("upload bloqueado");
				return;
			}
			return clickOriginal.apply(this, arguments);
		};
	}
	bloquearArquivos();
	document.addEventListener(
		"click",
		(e) => {
			const alvo = e.target;
			if (
				window.__AETHER_FILA_3D &&
				alvo &&
				alvo.tagName === "INPUT" &&
				alvo.type === "file"
			) {
				e.preventDefault();
				e.stopImmediatePropagation();
			}
		},
		true
	);

	function acharEditor() {
		const seletores = [
			'div[contenteditable="true"][role="textbox"]',
			'rich-textarea [contenteditable="true"]',
			'[aria-label*="Peça ao Gemini"]',
			'[contenteditable="true"]',
		];
		for (const sel of seletores) {
			const el = document.querySelector(sel);
			if (el) return el;
		}
		return null;
	}

	async function inserir(editor, texto) {
		editor.focus();
		const sel = window.getSelection();
		const range = document.createRange();
		range.selectNodeContents(editor);
		sel.removeAllRanges();
		sel.addRange(range);
		document.execCommand("delete", false, null);
		document.execCommand("insertText", false, texto);
		editor.dispatchEvent(
			new InputEvent("input", { bubbles: true, cancelable: true, inputType: "insertText", data: texto })
		);
		await dormir(ESPERA_ENVIO);
	}

	function realmenteVisivel(el) {
		if (!el || !el.getBoundingClientRect) return false;
		const estilo = getComputedStyle(el);
		if (estilo.display === "none" || estilo.visibility === "hidden" || estilo.opacity === "0") return false;
		if (el.offsetParent === null && estilo.position !== "fixed") return false;
		const r = el.getBoundingClientRect();
		return r.width > 0 && r.height > 0;
	}

	const PROIBIDOS =
		/carregar|anexar|adicionar|\badd\b|upload|arquivo|ficheiro|\bfile\b|microfone|\bmic\b|propor[çc][ãa]o|formato|imagens|images|mais|\bmore\b/i;

	function acharEnviar(editor) {
		const rect = editor.getBoundingClientRect();
		const limite = rect.left + rect.width * 0.45;
		const area = editor.closest("fieldset, .input-area, rich-textarea")?.parentElement || document;
		const candidatos = [];
		for (const btn of area.querySelectorAll("button")) {
			if (!realmenteVisivel(btn) || btn.disabled) continue;
			const r = btn.getBoundingClientRect();
			if (r.left < limite) continue;
			const rotulo = (btn.getAttribute("aria-label") || "") + " " + (btn.textContent || "");
			if (PROIBIDOS.test(rotulo)) continue;
			const semantico =
				/enviar|send/i.test(rotulo) ||
				btn.classList.contains("send-button") ||
				btn.querySelector('mat-icon[fonticon="send"], mat-icon[fonticon="arrow_upward"]');
			candidatos.push({ btn, right: r.right, semantico: Boolean(semantico) });
		}
		if (candidatos.length === 0) return null;
		candidatos.sort((a, b) => (b.semantico - a.semantico) || (b.right - a.right));
		return candidatos[0].btn;
	}

	function enviarPorEnter(editor) {
		for (const tipo of ["keydown", "keypress", "keyup"]) {
			editor.dispatchEvent(
				new KeyboardEvent(tipo, {
					key: "Enter",
					code: "Enter",
					keyCode: 13,
					which: 13,
					bubbles: true,
					cancelable: true,
				})
			);
		}
	}

	function imagenGerada(img) {
		if (!img || !img.complete) return false;
		if (img.naturalWidth < 256 || img.naturalHeight < 256) return false;
		const src = img.src || "";
		if (/avatar|profile|googleusercontent\.com\/a\//i.test(src)) return false;
		return true;
	}

	function todasImagens() {
		const lista = Array.from(document.querySelectorAll("img"));
		for (const el of document.querySelectorAll("*")) {
			if (el.shadowRoot) lista.push(...el.shadowRoot.querySelectorAll("img"));
		}
		return lista;
	}

	function srcsGrandes() {
		const set = new Set();
		for (const img of todasImagens()) {
			if (imagenGerada(img)) set.add(img.src);
		}
		return set;
	}

	function acharImagemNova(anteriores) {
		for (const img of todasImagens()) {
			if (imagenGerada(img) && !anteriores.has(img.src)) return img;
		}
		return null;
	}

	// Canvas -> toBlob evita fetch() em blob: (CSP do Gemini).
	function baixarCanvas(img, nome) {
		return new Promise((resolve) => {
			try {
				const canvas = document.createElement("canvas");
				canvas.width = img.naturalWidth;
				canvas.height = img.naturalHeight;
				const ctx = canvas.getContext("2d");
				ctx.drawImage(img, 0, 0);
				canvas.toBlob(
					(blob) => {
						if (!blob) {
							log("falhou o toBlob de", nome);
							resolve(false);
							return;
						}
						const url = URL.createObjectURL(blob);
						const a = document.createElement("a");
						a.href = url;
						a.download = nome;
						document.body.appendChild(a);
						a.click();
						a.remove();
						setTimeout(() => URL.revokeObjectURL(url), 8000);
						log("baixado:", nome);
						resolve(true);
					},
					"image/png",
					1
				);
			} catch (erro) {
				log("erro no download:", nome, erro);
				resolve(false);
			}
		});
	}

	async function principal() {
		for (let i = INICIO; i <= Math.min(FIM, FILA.length); i++) {
			while (window.PAUSAR_GEMINI_3D) {
				if (window.PARAR_GEMINI_3D) return encerrar();
				await dormir(500);
			}
			if (window.PARAR_GEMINI_3D) return encerrar();

			const item = FILA[i - 1];
			log(`[${i}/${FILA.length}] gerando ${item.arquivo}`);
			const editor = acharEditor();
			if (!editor) {
				log("editor nao encontrado; abortando");
				return encerrar();
			}

			const anteriores = srcsGrandes();
			await inserir(editor, PREFIXO + item.prompt + " " + "Single object, centered, plain solid light gray background, no text, no watermark, 3D game asset reference");
			const botao = acharEnviar(editor);
			if (botao) botao.click();
			else enviarPorEnter(editor);

			let imagem = null;
			const inicio = Date.now();
			while (Date.now() - inicio < LIMITE_GERACAO) {
				if (window.PARAR_GEMINI_3D) return encerrar();
				imagem = acharImagemNova(anteriores);
				if (imagem) break;
				await dormir(700);
			}
			if (!imagem) {
				log("sem imagem para", item.arquivo, "- seguindo");
				continue;
			}
			log(`[${i}/${FILA.length}] imagem detetada, a transferir...`);
			await dormir(1200);
			await baixarCanvas(imagem, item.arquivo);
			await dormir(ESPERA_POS_DOWNLOAD);
		}
		encerrar();
	}

	function encerrar() {
		window.__AETHER_FILA_3D = false;
		HTMLInputElement.prototype.click = clickOriginal;
		log("fila 3D encerrada");
	}

	log(`fila 3D pronta: ${INICIO}..${Math.min(FIM, FILA.length)} de ${FILA.length}`);
	principal();
})();
