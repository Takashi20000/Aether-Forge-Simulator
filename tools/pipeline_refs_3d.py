"""Pipeline de referencias 3D do Aether Forge.

Fluxo paralelo ao dos icones 2D, com pastas e manifesto proprios:
  tools/manifesto_3d.json  ->  assets/refs-3d/

Modos:
  gerar-fila [--inicio N] [--fim N] [--apenas CHAVE]
      Gera tools/gemini_fila_3d.js (fila no Console do Gemini).
  gerar-extrator
      Gera tools/baixar_3d_gemini.js (baixa as imagens da conversa).
  organizar [--pasta DIR] [--arquivo ZIP]
      Copia/trata as imagens de referencia para assets/refs-3d/.

As referencias NAO vao para a Open Cloud: elas alimentam o Blender.
"""

from __future__ import annotations

import argparse
import io
import json
import shutil
import sys
import zipfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
MANIFESTO_3D = RAIZ / "tools" / "manifesto_3d.json"
PASTA_REFS = RAIZ / "assets" / "refs-3d"
PASTA_TRIAGEM = RAIZ / "assets" / "triagem-3d"
ARQ_FILA_JS = RAIZ / "tools" / "gemini_fila_3d.js"
ARQ_EXTRATOR_JS = RAIZ / "tools" / "baixar_3d_gemini.js"

RESOLUCAO_PADRAO = (1024, 1024)


def log(msg: str) -> None:
    print(msg, flush=True)


def carregar_manifesto() -> dict:
    if not MANIFESTO_3D.exists():
        raise SystemExit(f"[3d] manifesto ausente: {MANIFESTO_3D}")
    return json.loads(MANIFESTO_3D.read_text(encoding="utf-8"))


def arte_por_referencia(manifesto: dict, referencia: str) -> dict | None:
    alvo = referencia.strip().lower()
    for item in manifesto["icones"]:
        if (
            item["id"].lower() == alvo
            or item["chave"].lower() == alvo
            or item["arquivo"].lower() == alvo
        ):
            return item
    return None


# ------------------------------------------------------------------ JS ---

MODELO_FILA = r"""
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

	const FILA = __FILA__;
	const INICIO = __INICIO__;
	const FIM = __FIM__;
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
			await inserir(editor, PREFIXO + item.prompt + " " + __SUFIXO__);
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
"""

MODELO_EXTRATOR = r"""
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

	const MANIFESTO = __FILA__;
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
"""


def _fila_json(
    manifesto: dict, inicio: int, fim: int, apenas: str
) -> tuple[str, int, int]:
    itens = [i for i in manifesto["icones"] if i.get("gerar", True)]
    if apenas:
        item = arte_por_referencia(manifesto, apenas)
        if item is None:
            raise SystemExit(f"[3d] referencia nao encontrada: {apenas}")
        itens = [item]
        inicio, fim = 1, 1
    fim = min(fim, len(itens))
    inicio = max(1, min(inicio, fim))
    recorte = itens[inicio - 1 : fim]
    corpo = json.dumps(recorte, ensure_ascii=False, indent=2)
    return corpo, inicio, fim


def modo_gerar_fila(inicio: int, fim: int, apenas: str) -> int:
    manifesto = carregar_manifesto()
    corpo, ini, f = _fila_json(manifesto, inicio, fim, apenas)
    total = len([i for i in manifesto["icones"] if i.get("gerar", True)])
    texto = (
        MODELO_FILA.replace("__FILA__", corpo)
        .replace("__INICIO__", str(ini))
        .replace("__FIM__", str(f))
        .replace(
            "__SUFIXO__", json.dumps(manifesto["sufixoObrigatorio"], ensure_ascii=False)
        )
    )
    ARQ_FILA_JS.write_text(texto, encoding="utf-8", newline="\n")
    log(f"[3d] {ARQ_FILA_JS.name}: posicoes {ini}..{f} de {total} referencia(s)")
    return 0


def modo_gerar_extrator() -> int:
    manifesto = carregar_manifesto()
    itens = [i for i in manifesto["icones"] if i.get("gerar", True)]
    corpo = json.dumps(itens, ensure_ascii=False, indent=2)
    texto = MODELO_EXTRATOR.replace("__FILA__", corpo)
    ARQ_EXTRATOR_JS.write_text(texto, encoding="utf-8", newline="\n")
    log(f"[3d] {ARQ_EXTRATOR_JS.name}: {len(itens)} referencia(s)")
    return 0


def _preparar_pillow():
    try:
        from PIL import Image  # noqa: F401
    except ImportError:
        import subprocess

        log("[3d] instalando Pillow...")
        subprocess.run([sys.executable, "-m", "pip", "install", "Pillow"], check=False)


def tratar_imagem(origem: Path, destino: Path) -> bool:
    from PIL import Image

    try:
        with Image.open(origem) as im:
            im = im.convert("RGB")
            caixa = im.getbbox()
            if caixa:
                im = im.crop(caixa)
            im.thumbnail(RESOLUCAO_PADRAO, Image.LANCZOS)
            tela = Image.new("RGB", RESOLUCAO_PADRAO, (200, 200, 200))
            x = (RESOLUCAO_PADRAO[0] - im.width) // 2
            y = (RESOLUCAO_PADRAO[1] - im.height) // 2
            tela.paste(im, (x, y))
            destino.parent.mkdir(parents=True, exist_ok=True)
            tela.save(destino, "PNG", optimize=True)
        return True
    except Exception as erro:  # noqa: BLE001
        log(f"[3d] falhou {origem.name}: {erro}")
        return False


def _candidatos(pasta: Path) -> list[Path]:
    sufixos = {".png", ".jpg", ".jpeg", ".webp"}
    return sorted(p for p in pasta.glob("*") if p.suffix.lower() in sufixos)


def modo_organizar(pasta: Path | None, arquivo: Path | None) -> int:
    _preparar_pillow()
    manifesto = carregar_manifesto()
    nomes = {i["arquivo"].lower(): i for i in manifesto["icones"]}
    PASTA_REFS.mkdir(parents=True, exist_ok=True)

    feitos = 0
    if arquivo is not None and arquivo.suffix.lower() == ".zip":
        with zipfile.ZipFile(arquivo) as pacote:
            for membro in pacote.namelist():
                nome = Path(membro).name
                if nome.lower() not in nomes:
                    continue
                destino = PASTA_REFS / nomes[nome.lower()]["arquivo"]
                temporario = PASTA_REFS / (".tmp_" + nome)
                with pacote.open(membro) as origem, io.open(temporario, "wb") as saida:
                    shutil.copyfileobj(origem, saida)
                if tratar_imagem(temporario, destino):
                    feitos += 1
                    log(f"[3d] {nome} -> {destino.name}")
                temporario.unlink(missing_ok=True)
        log(f"[3d] {feitos} referencia(s) organizada(s) do zip")
        return 0 if feitos else 1

    origem = pasta or PASTA_TRIAGEM
    if not origem.exists():
        log(f"[3d] pasta ausente: {origem}")
        return 1
    for caminho in _candidatos(origem):
        chave = caminho.name.lower()
        if chave in nomes:
            destino = PASTA_REFS / nomes[chave]["arquivo"]
            if tratar_imagem(caminho, destino):
                feitos += 1
                log(f"[3d] {caminho.name} -> {destino.name}")
    if feitos == 0:
        # Sem nome oficial: casa pela ordem do manifesto.
        pendentes = [
            i for i in manifesto["icones"] if not (PASTA_REFS / i["arquivo"]).exists()
        ]
        for caminho, item in zip(_candidatos(origem), pendentes):
            destino = PASTA_REFS / item["arquivo"]
            if tratar_imagem(caminho, destino):
                feitos += 1
                log(f"[3d] {caminho.name} -> {destino.name} (ordem)")
    log(f"[3d] {feitos} referencia(s) organizada(s) em {PASTA_REFS}")
    return 0 if feitos else 1


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Referencias 3D do Aether Forge")
    parser.add_argument(
        "--modo",
        choices=["gerar-fila", "gerar-extrator", "organizar"],
        default="gerar-fila",
    )
    parser.add_argument("--inicio", type=int, default=1)
    parser.add_argument("--fim", type=int, default=999)
    parser.add_argument("--apenas", default="")
    parser.add_argument("--pasta", type=Path, default=None)
    parser.add_argument("--arquivo", type=Path, default=None)
    args = parser.parse_args(argv)

    if args.modo == "gerar-fila":
        return modo_gerar_fila(args.inicio, args.fim, args.apenas)
    if args.modo == "gerar-extrator":
        return modo_gerar_extrator()
    return modo_organizar(args.pasta, args.arquivo)


if __name__ == "__main__":
    raise SystemExit(main())
