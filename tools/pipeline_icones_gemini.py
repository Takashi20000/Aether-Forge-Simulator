#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Pipeline de icones 2D do Aether Forge Simulator.

Fluxo completo:

    Gemini (navegador)  ->  ~/Downloads  ->  este script  ->  assets/icons/
                                                          ->  Open Cloud (assetId)
                                                          ->  IconsConfig.luau

Modos:

    python tools/pipeline_icones_gemini.py --modo vigiar
        Monitora a pasta de Downloads, trata cada PNG novo (remove fundo branco,
        recorta, redimensiona) e envia para a Open Cloud quando houver chave.

    python tools/pipeline_icones_gemini.py --modo upload-pendentes
        Envia em lote tudo o que ja esta em assets/icons/ sem assetId.

    python tools/pipeline_icones_gemini.py --modo gerar-js --inicio 1 --fim 54
        Regenera tools/gemini_auto_fila.js a partir do manifesto.

    python tools/pipeline_icones_gemini.py --modo gerar-js --apenas BtnRoleta
        Regera a fila com uma unica arte forcada (refazer um icone especifico).

A fila e sempre filtrada: toda arte que ja tem PNG em assets/icons/, assetId em
tools/ids_roblox_icones.json, registro em tools/.progresso_icones.json ou
"pendente": false no manifesto sai automaticamente da fila do Gemini.

Sem chave de API o pipeline continua util: salva os PNGs tratados em
assets/icons/ para o Bulk Import do Studio.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import unicodedata
import urllib.error
import urllib.request
import uuid
import zipfile
from collections import deque
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

# ---------------------------------------------------------------- caminhos ---

RAIZ = Path(__file__).resolve().parent.parent
ARQ_MANIFESTO = RAIZ / "tools" / "manifesto_icones.json"
ARQ_IDS = RAIZ / "tools" / "ids_roblox_icones.json"
ARQ_PROGRESSO = RAIZ / "tools" / ".progresso_icones.json"
ARQ_JS = RAIZ / "tools" / "gemini_auto_fila.js"
ARQ_EXTRATOR_JS = RAIZ / "tools" / "baixar_conversa_gemini.js"
NOME_ZIP_GEMINI = "aether_icones_gemini.zip"
ARQ_ENV = RAIZ / ".env"
PASTA_ICONES = RAIZ / "assets" / "icons"
ARQ_ICONS_CONFIG = RAIZ / "src" / "shared" / "config" / "IconsConfig.luau"

API_BASE = "https://apis.roblox.com/assets/v1"
EXTENSOES = {".png", ".jpg", ".jpeg", ".webp"}
TOLERANCIA_PADRAO = 38
MARGEM_PADRAO = 0.06

# ---------------------------------------------------------------- utilidades ---


def preparar_console() -> None:
    """Console do Windows abre em cp1252: força UTF-8 para nao quebrar acentos."""
    for fluxo in (sys.stdout, sys.stderr):
        try:
            fluxo.reconfigure(encoding="utf-8", errors="replace")  # type: ignore[attr-defined]
        except (AttributeError, ValueError):
            pass


def log(mensagem: str) -> None:
    print(mensagem, flush=True)


def agora_iso() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def ler_json(caminho: Path, padrao: Any) -> Any:
    if not caminho.exists():
        return padrao
    try:
        return json.loads(caminho.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, OSError) as erro:
        log(f"[aviso] {caminho.name} ilegivel ({erro}); usando padrao.")
        return padrao


def escrever_json(caminho: Path, dados: Any) -> None:
    caminho.parent.mkdir(parents=True, exist_ok=True)
    caminho.write_text(
        json.dumps(dados, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def carregar_env() -> None:
    """Le .env sem dependencia externa; variaveis ja no ambiente tem prioridade."""
    if not ARQ_ENV.exists():
        return
    for linha in ARQ_ENV.read_text(encoding="utf-8", errors="replace").splitlines():
        linha = linha.strip()
        if not linha or linha.startswith("#") or "=" not in linha:
            continue
        chave, _, valor = linha.partition("=")
        chave = chave.strip()
        valor = valor.strip().strip('"').strip("'")
        if chave and chave not in os.environ:
            os.environ[chave] = valor


def chave_api() -> str:
    valor = os.environ.get("ROBLOX_OPEN_CLOUD_API_KEY", "").strip()
    if valor in {"", "cole_sua_api_key_aqui"}:
        return ""
    return valor


# ---------------------------------------------------------------- manifesto ---


def carregar_manifesto() -> list[dict[str, Any]]:
    dados = ler_json(ARQ_MANIFESTO, {})
    icones = dados.get("icones") if isinstance(dados, dict) else None
    if not isinstance(icones, list) or not icones:
        raise SystemExit("tools/manifesto_icones.json ausente ou vazio.")
    return [item for item in icones if isinstance(item, dict)]


def artes_originais(manifesto: list[dict[str, Any]]) -> list[dict[str, Any]]:
    """Apenas as 54 artes que precisam ser geradas (aliases reaproveitam o PNG)."""
    return [item for item in manifesto if item.get("gerar")]


# ---------------------------------------------------------------- fila ---

# Nomes do catalogo antigo de auditoria que o manifesto renomeou.
SINONIMOS_CHAVE = {
    "fatiapetdragao": "fatiapet",
    "confeteestrela": "confete",
    "sacomoedas": "loja",
}


def normalizar_nome(texto: str) -> str:
    """Minusculas, sem acento, sem extensao, prefixo numerico ou pontuacao."""
    base = re.sub(r"\.(png|jpe?g|webp)$", "", str(texto).strip(), flags=re.IGNORECASE)
    base = unicodedata.normalize("NFKD", base)
    base = "".join(
        caractere for caractere in base if not unicodedata.combining(caractere)
    )
    base = re.sub(r"^\d+[\s_\-]*", "", base.strip())
    return re.sub(r"[^a-z0-9]", "", base.lower())


def indice_chaves(
    manifesto: list[dict[str, Any]],
) -> dict[str, dict[str, Any]]:
    """Indice por chave e por nome de arquivo, ambos normalizados."""
    indice: dict[str, dict[str, Any]] = {}
    for item in manifesto:
        nomes = {str(item.get("chave", "")), Path(str(item.get("arquivo", ""))).stem}
        for nome in nomes:
            chave = normalizar_nome(nome)
            if chave:
                indice.setdefault(chave, item)
    return indice


def resolver_arte(
    item: dict[str, Any], manifesto: list[dict[str, Any]]
) -> dict[str, Any]:
    """Alias devolve a arte original que empresta o PNG."""
    if item.get("gerar"):
        return item
    arquivo = str(item.get("arquivo", ""))
    for arte in artes_originais(manifesto):
        if str(arte.get("arquivo", "")) == arquivo:
            return arte
    return item


def encontrar_arte(
    manifesto: list[dict[str, Any]], referencia: str
) -> dict[str, Any] | None:
    """Aceita id (18), chave (BtnRoleta) ou arquivo (18_BtnRoleta.png)."""
    texto = str(referencia).strip()
    if not texto:
        return None
    for item in manifesto:
        if str(item.get("id", "")) == texto:
            return resolver_arte(item, manifesto)
    alvo = normalizar_nome(texto)
    alvo = SINONIMOS_CHAVE.get(alvo, alvo)
    item = indice_chaves(manifesto).get(alvo)
    return resolver_arte(item, manifesto) if item else None


def imagem_valida(caminho: Path) -> bool:
    """Confere a assinatura do arquivo: SVG baixado como .png nao conta."""
    try:
        with caminho.open("rb") as arquivo:
            cabecalho = arquivo.read(12)
    except OSError:
        return False
    if cabecalho.startswith(b"\x89PNG\r\n\x1a\n") or cabecalho.startswith(
        b"\xff\xd8\xff"
    ):
        return True
    if cabecalho.startswith(b"RIFF") and cabecalho[8:12] == b"WEBP":
        return True
    return cabecalho.startswith(b"GIF8") or cabecalho.startswith(b"BM")


def motivos_conclusao(
    manifesto: list[dict[str, Any]],
    ids: dict[str, str],
    progresso: dict[str, Any],
) -> dict[str, list[str]]:
    """Mapa arquivo da arte -> motivos pelos quais ela ja esta pronta."""
    processados = progresso.get("arquivos", {})
    brutos = progresso.get("excluidos_ou_gerados", {})
    if isinstance(brutos, dict):
        excluidos = {str(chave) for chave in brutos}
    elif isinstance(brutos, list):
        excluidos = {str(valor) for valor in brutos}
    else:
        excluidos = set()

    motivos: dict[str, list[str]] = {}

    def marcar(arquivo: str, motivo: str) -> None:
        lista = motivos.setdefault(arquivo, [])
        if motivo not in lista:
            lista.append(motivo)

    for item in manifesto:
        arte = resolver_arte(item, manifesto)
        arquivo = str(arte.get("arquivo", ""))
        if not arquivo:
            continue
        chave_item = str(item.get("chave", ""))
        chave_arte = str(arte.get("chave", ""))
        # Marca manual no manifesto: arte ja produzida fora da fila.
        if item.get("pendente") is False:
            marcar(arquivo, f"manual:{chave_item}")
        # Registro local em .progresso_icones.json.
        if chave_item and (chave_item in excluidos or arquivo in excluidos):
            marcar(arquivo, f"progresso:{chave_item}")
        # assetId publicado na Open Cloud.
        if chave_arte in ids:
            marcar(arquivo, "assetId")
        # PNG tratado ja presente no repositorio (assinatura conferida).
        caminho_png = PASTA_ICONES / arquivo
        if caminho_png.exists() and imagem_valida(caminho_png):
            marcar(arquivo, "png")
        # Arquivo ja passou pelo tratamento nesta maquina.
        if arquivo in processados:
            marcar(arquivo, "tratado")
    return motivos


def artes_pendentes(
    manifesto: list[dict[str, Any]],
    ids: dict[str, str] | None = None,
    progresso: dict[str, Any] | None = None,
    apenas: str = "",
) -> list[dict[str, Any]]:
    """Artes originais que ainda faltam; --apenas forca uma unica arte."""
    if apenas:
        forcada = encontrar_arte(manifesto, apenas)
        if forcada is None:
            raise SystemExit(f"--apenas: chave/id/arquivo nao encontrado: {apenas}")
        return [forcada]
    ids = carregar_ids() if ids is None else ids
    progresso = carregar_progresso() if progresso is None else progresso
    concluidas = motivos_conclusao(manifesto, ids, progresso)
    return [
        arte
        for arte in artes_originais(manifesto)
        if str(arte.get("arquivo", "")) not in concluidas
    ]


def carregar_ids() -> dict[str, str]:
    dados = ler_json(ARQ_IDS, {})
    if not isinstance(dados, dict):
        return {}
    return {
        str(chave): str(valor) for chave, valor in dados.items() if str(valor).strip()
    }


def salvar_ids(ids: dict[str, str]) -> None:
    escrever_json(ARQ_IDS, dict(sorted(ids.items())))


def carregar_progresso() -> dict[str, Any]:
    dados = ler_json(ARQ_PROGRESSO, {})
    if not isinstance(dados, dict):
        return {"arquivos": {}, "excluidos_ou_gerados": {}}
    # Mantem os dois blocos mesmo quando o arquivo veio incompleto.
    if not isinstance(dados.get("arquivos"), dict):
        dados["arquivos"] = {}
    if not isinstance(dados.get("excluidos_ou_gerados"), dict):
        dados["excluidos_ou_gerados"] = {}
    return dados


def salvar_progresso(progresso: dict[str, Any]) -> None:
    escrever_json(ARQ_PROGRESSO, progresso)


# ---------------------------------------------------------------- imagem ---


def garantir_pillow() -> Any:
    """Importa Pillow; se faltar, instala via pip uma unica vez."""
    try:
        from PIL import Image  # noqa: PLC0415

        return Image
    except ImportError:
        log("[setup] Pillow ausente; instalando...")
        subprocess.check_call(
            [sys.executable, "-m", "pip", "install", "--quiet", "Pillow"]
        )
        from PIL import Image  # noqa: PLC0415

        return Image


def remover_fundo_branco(imagem: Any, tolerancia: int = TOLERANCIA_PADRAO) -> Any:
    """Zera o alfa do branco conectado as bordas, preservando brancos internos.

    O preenchimento e por inundacao (flood fill) a partir das bordas: um branco
    no meio do icone (olho de personagem, reflexo) nao e alcancado e permanece.
    """
    imagem = imagem.convert("RGBA")
    largura, altura = imagem.size
    pixels = imagem.load()
    visitado = bytearray(largura * altura)
    fila: deque[tuple[int, int]] = deque()

    def branco(x: int, y: int) -> bool:
        r, g, b, a = pixels[x, y]
        if a == 0:
            return True
        return (
            (255 - r) <= tolerancia
            and (255 - g) <= tolerancia
            and (255 - b) <= tolerancia
        )

    def plantar(x: int, y: int) -> None:
        indice = y * largura + x
        if not visitado[indice] and branco(x, y):
            visitado[indice] = 1
            fila.append((x, y))

    for x in range(largura):
        plantar(x, 0)
        plantar(x, altura - 1)
    for y in range(altura):
        plantar(0, y)
        plantar(largura - 1, y)

    while fila:
        x, y = fila.popleft()
        r, g, b, _ = pixels[x, y]
        pixels[x, y] = (r, g, b, 0)
        if x > 0:
            plantar(x - 1, y)
        if x + 1 < largura:
            plantar(x + 1, y)
        if y > 0:
            plantar(x, y - 1)
        if y + 1 < altura:
            plantar(x, y + 1)

    # Suaviza o serrilhado: quem encosta no fundo e quase branco ganha alfa parcial.
    limite = 255 - tolerancia * 3
    for y in range(1, altura - 1):
        base = y * largura
        for x in range(1, largura - 1):
            indice = base + x
            if visitado[indice]:
                continue
            if not (
                visitado[indice - 1]
                or visitado[indice + 1]
                or visitado[indice - largura]
                or visitado[indice + largura]
            ):
                continue
            r, g, b, a = pixels[x, y]
            claridade = min(r, g, b)
            if claridade > limite:
                suave = max(90, int(255 - (255 - claridade) * 6))
                pixels[x, y] = (r, g, b, min(a, suave))

    return imagem


def normalizar(imagem: Any, resolucao: str, margem: float = MARGEM_PADRAO) -> Any:
    """Recorta o vazio, aplica margem de respiro e entrega o tamanho exato."""
    Image = garantir_pillow()
    try:
        largura_alvo, altura_alvo = (
            int(parte) for parte in resolucao.lower().split("x")
        )
    except ValueError as erro:
        raise SystemExit(f"resolucao invalida no manifesto: {resolucao}") from erro

    caixa = imagem.getbbox()
    if caixa:
        imagem = imagem.crop(caixa)

    lado = max(imagem.size)
    respiro = max(2, int(lado * margem))
    tela = Image.new("RGBA", (lado + respiro * 2, lado + respiro * 2), (0, 0, 0, 0))
    tela.paste(
        imagem,
        (respiro + (lado - imagem.width) // 2, respiro + (lado - imagem.height) // 2),
        imagem,
    )
    return tela.resize((largura_alvo, altura_alvo), Image.LANCZOS)


def tratar_imagem(
    origem: Path, destino: Path, resolucao: str, tolerancia: int = TOLERANCIA_PADRAO
) -> bool:
    Image = garantir_pillow()
    try:
        with Image.open(origem) as bruta:
            pronta = normalizar(
                remover_fundo_branco(bruta.copy(), tolerancia), resolucao
            )
    except (OSError, ValueError) as erro:
        log(f"[erro] {origem.name}: {erro}")
        return False
    destino.parent.mkdir(parents=True, exist_ok=True)
    pronta.save(destino, "PNG")
    return True


# ---------------------------------------------------------------- Open Cloud ---


def _requisitar(
    url: str,
    metodo: str = "GET",
    corpo: bytes | None = None,
    cabecalhos: dict[str, str] | None = None,
    tentativas: int = 3,
) -> dict[str, Any]:
    ultimo_erro = ""
    for tentativa in range(1, tentativas + 1):
        requisicao = urllib.request.Request(url, data=corpo, method=metodo)
        for chave, valor in (cabecalhos or {}).items():
            requisicao.add_header(chave, valor)
        try:
            with urllib.request.urlopen(requisicao, timeout=90) as resposta:
                texto = resposta.read().decode("utf-8", errors="replace")
                return json.loads(texto) if texto.strip() else {}
        except urllib.error.HTTPError as erro:
            detalhe = erro.read().decode("utf-8", errors="replace")[:400]
            ultimo_erro = f"HTTP {erro.code}: {detalhe}"
            if erro.code in {429, 500, 502, 503, 504} and tentativa < tentativas:
                time.sleep(2 * tentativa)
                continue
            break
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as erro:
            ultimo_erro = str(erro)
            if tentativa < tentativas:
                time.sleep(2 * tentativa)
                continue
    raise RuntimeError(ultimo_erro or "falha desconhecida")


def _multipart(
    campos: list[tuple[str, str, str | None]],
    nome_arquivo: str,
    conteudo: bytes,
    tipo: str = "image/png",
) -> tuple[bytes, str]:
    fronteira = "----AetherForge" + uuid.uuid4().hex
    partes: list[bytes] = []
    for nome, valor, tipo_campo in campos:
        cabecalho = (
            f'--{fronteira}\r\nContent-Disposition: form-data; name="{nome}"\r\n'
        )
        if tipo_campo:
            cabecalho += f"Content-Type: {tipo_campo}\r\n"
        partes.append(
            cabecalho.encode("utf-8") + b"\r\n" + valor.encode("utf-8") + b"\r\n"
        )
    partes.append(
        (
            f'--{fronteira}\r\nContent-Disposition: form-data; name="fileContent"; '
            f'filename="{nome_arquivo}"\r\nContent-Type: {tipo}\r\n\r\n'
        ).encode("utf-8")
        + conteudo
        + b"\r\n"
    )
    partes.append(f"--{fronteira}--\r\n".encode("utf-8"))
    return b"".join(partes), f"multipart/form-data; boundary={fronteira}"


def contexto_criador() -> dict[str, str] | None:
    grupo = os.environ.get("ROBLOX_CREATOR_GROUP_ID", "").strip()
    if grupo:
        return {"groupId": grupo}
    usuario = os.environ.get("ROBLOX_CREATOR_USER_ID", "").strip() or "186553542"
    return {"userId": usuario}


def enviar_asset(caminho: Path, chave: str) -> str:
    """Sobe o PNG e devolve o assetId numerico. Lança RuntimeError em falha."""
    token = chave_api()
    if not token:
        return ""
    criador = contexto_criador()
    if criador is None:
        raise RuntimeError("criador indefinido (userId e groupId vazios)")

    requisicao_envio: dict[str, Any] = {
        "assetType": "Image",
        "displayName": f"Aether Forge - {chave}",
        "description": "Icone 2D do Aether Forge Simulator, tratado pela pipeline local.",
        "creationContext": {"creator": criador},
    }
    privacidade = os.environ.get("ROBLOX_ASSET_PRIVACY", "").strip()
    if privacidade:
        requisicao_envio["creationContext"]["assetPrivacy"] = privacidade

    corpo, tipo_conteudo = _multipart(
        [("request", json.dumps(requisicao_envio), "application/json")],
        caminho.name,
        caminho.read_bytes(),
    )
    cabecalhos = {"x-api-key": token, "Content-Type": tipo_conteudo}
    inicio = _requisitar(f"{API_BASE}/assets", "POST", corpo, cabecalhos)

    caminho_operacao = str(inicio.get("path", ""))
    operacao = caminho_operacao.split("/")[-1] if caminho_operacao else ""
    if not operacao:
        raise RuntimeError(f"operacao ausente na resposta: {inicio}")

    limite = time.time() + 240
    while time.time() < limite:
        estado = _requisitar(
            f"{API_BASE}/operations/{operacao}", "GET", None, {"x-api-key": token}
        )
        if estado.get("done"):
            erro = estado.get("error")
            if erro:
                raise RuntimeError(f"Open Cloud recusou: {erro.get('message') or erro}")
            asset_id = str(estado.get("response", {}).get("assetId", "")).strip()
            if not asset_id:
                raise RuntimeError(f"assetId ausente: {estado}")
            return asset_id
        time.sleep(2.5)
    raise RuntimeError("tempo esgotado aguardando a operacao")


# ---------------------------------------------------------------- IconsConfig ---


def gerar_icons_config(manifesto: list[dict[str, Any]] | None = None) -> Path:
    """Reescreve src/shared/config/IconsConfig.luau com os assetIds conhecidos."""
    manifesto = manifesto or carregar_manifesto()
    ids = carregar_ids()
    linhas = []
    prontos = 0
    for item in manifesto:
        chave = str(item["chave"])
        # Alias nao tem upload proprio: herda o assetId da arte que ele empresta.
        if item.get("gerar", True):
            asset = ids.get(chave, "").strip()
        else:
            asset = ids.get(str(resolver_arte(item, manifesto)["chave"]), "").strip()
        if asset:
            prontos += 1
            linhas.append(f'\t["{chave}"] = "rbxassetid://{asset}",')
        else:
            linhas.append(f'\t["{chave}"] = "",')

    corpo = "\n".join(linhas)
    conteudo = (
        "--!strict\n"
        "-- GERADO AUTOMATICAMENTE por tools/pipeline_icones_gemini.py. Não edite à mão:\n"
        "-- rode `python tools/pipeline_icones_gemini.py --modo upload-pendentes` para atualizar.\n"
        '-- Chave ainda sem assetId fica "" e a UI cai no desenho de fallback de UiIcons.luau.\n'
        "\n"
        "local IconsConfig = {}\n"
        "\n"
        "-- Mapa chave -> rbxassetid:// pronto para ImageLabel.\n"
        "local Assets: { [string]: string } = {\n"
        f"{corpo}\n"
        "}\n"
        "\n"
        '-- Devolve o asset do icone, ou "" enquanto o upload nao aconteceu.\n'
        "function IconsConfig.url(chave: string): string\n"
        '\treturn Assets[chave] or ""\n'
        "end\n"
        "\n"
        "-- Verdadeiro quando todos os ícones do manifesto já estão na nuvem.\n"
        "function IconsConfig.completo(): boolean\n"
        "\tfor _, valor in pairs(Assets) do\n"
        '\t\tif valor == "" then\n'
        "\t\t\treturn false\n"
        "\t\tend\n"
        "\tend\n"
        "\treturn true\n"
        "end\n"
        "\n"
        "IconsConfig.Assets = Assets\n"
        "\n"
        "return IconsConfig\n"
    )
    ARQ_ICONS_CONFIG.parent.mkdir(parents=True, exist_ok=True)
    # Fim de linha Unix: o stylua do gate compara byte a byte e recusa CRLF.
    ARQ_ICONS_CONFIG.write_text(conteudo, encoding="utf-8", newline="\n")
    log(
        f"[config] {ARQ_ICONS_CONFIG.relative_to(RAIZ)} -> {prontos}/{len(manifesto)} icones publicados"
    )
    return ARQ_ICONS_CONFIG


def registrar_asset(chave: str, asset_id: str, arquivo: str) -> None:
    ids = carregar_ids()
    ids[chave] = asset_id
    salvar_ids(ids)
    log(f"[cloud] {chave} -> rbxassetid://{asset_id} ({arquivo})")
    gerar_icons_config()


# ---------------------------------------------------------------- modos ---


def identificar_arte(
    nome_arquivo: str, manifesto: list[dict[str, Any]]
) -> dict[str, Any] | None:
    for item in manifesto:
        if str(item["arquivo"]).lower() == nome_arquivo.lower():
            return item
    return None


def processar(
    origem: Path, item: dict[str, Any], progresso: dict[str, Any], tolerancia: int
) -> None:
    # Alias nunca sobe sozinho: processa sempre a arte dona do PNG.
    if not item.get("gerar", True):
        item = resolver_arte(item, carregar_manifesto())
    nome = str(item["arquivo"])
    destino = PASTA_ICONES / nome
    if not tratar_imagem(origem, destino, str(item["resolucao"]), tolerancia):
        return
    log(f"[local] {nome} ({item['resolucao']}) salvo em assets/icons/")

    progresso.setdefault("arquivos", {})[nome] = {
        "tratadoEm": agora_iso(),
        "origem": origem.name,
    }
    salvar_progresso(progresso)

    if not chave_api():
        log("[cloud] sem ROBLOX_OPEN_CLOUD_API_KEY: arquivo pronto para Bulk Import.")
        return
    try:
        asset_id = enviar_asset(destino, str(item["chave"]))
    except RuntimeError as erro:
        log(f"[erro] upload de {nome}: {erro}")
        return
    if asset_id:
        registrar_asset(str(item["chave"]), asset_id, nome)


def modo_vigiar(pasta: Path | None, tolerancia: int, apenas: str = "") -> int:
    manifesto = carregar_manifesto()
    progresso = carregar_progresso()
    forcada = encontrar_arte(manifesto, apenas) if apenas else None
    pendentes_iniciais = artes_pendentes(manifesto, carregar_ids(), progresso, apenas)
    pasta = pasta or (Path.home() / "Downloads")
    if not pasta.exists():
        raise SystemExit(f"pasta de downloads inexistente: {pasta}")

    PASTA_ICONES.mkdir(parents=True, exist_ok=True)
    inicio = time.time() - 2
    vistos: set[str] = set()

    log("=" * 62)
    log("Vigia de icones ativo. Pressione Ctrl+C para encerrar.")
    log(f"Pasta monitorada : {pasta}")
    log(f"Destino          : {PASTA_ICONES.relative_to(RAIZ)}")
    log(
        f"Fila             : {len(pendentes_iniciais)} pendente(s) de "
        f"{len(artes_originais(manifesto))} arte(s)"
    )
    if forcada is not None:
        log(f"Forcada por --apenas: {forcada['arquivo']}")
    log(
        f"Upload automatico: {'LIGADO' if chave_api() else 'DESLIGADO (sem chave .env)'}"
    )
    log("=" * 62)

    while True:
        try:
            candidatos = sorted(
                (
                    arquivo
                    for arquivo in pasta.iterdir()
                    if arquivo.is_file()
                    and (
                        arquivo.suffix.lower() in EXTENSOES
                        or arquivo.suffix.lower() == ".zip"
                    )
                    and arquivo.name not in vistos
                    and arquivo.stat().st_mtime >= inicio
                ),
                key=lambda arquivo: arquivo.stat().st_mtime,
            )
        except OSError:
            time.sleep(1.0)
            continue

        for arquivo in candidatos:
            # Espera o download estabilizar antes de abrir o arquivo.
            tamanho = -1
            for _ in range(20):
                atual = arquivo.stat().st_size
                if atual == tamanho and atual > 0:
                    break
                tamanho = atual
                time.sleep(0.35)
            vistos.add(arquivo.name)
            if arquivo.stat().st_size == 0:
                continue

            # Pacote do extrator: processa tudo e retoma a vigia.
            if arquivo.suffix.lower() == ".zip":
                extrair_zip(arquivo, tolerancia)
                progresso = carregar_progresso()
                continue

            item = identificar_arte(arquivo.name, manifesto)
            arte_nome = resolver_arte(item, manifesto) if item else None
            # Fila recalculada a cada arquivo: PNG/assetId novos saem na hora.
            pendentes = {
                str(arte["arquivo"]): arte
                for arte in artes_pendentes(
                    manifesto, carregar_ids(), progresso, apenas
                )
            }
            if forcada is not None:
                # --apenas: qualquer download vira a arte forcada.
                arte = forcada
            elif arte_nome is not None and str(arte_nome["arquivo"]) in pendentes:
                arte = pendentes[str(arte_nome["arquivo"])]
            elif pendentes:
                if arte_nome is not None:
                    log(
                        f"[fila] {arquivo.name}: {arte_nome['chave']} ja concluido, "
                        "usando a proxima pendente."
                    )
                arte = next(iter(pendentes.values()))
            else:
                log(f"[fila] {arquivo.name} ignorado: nenhuma arte pendente.")
                continue
            processar(arquivo, arte, progresso, tolerancia)
            progresso = carregar_progresso()

        time.sleep(1.0)


def modo_upload_pendentes() -> int:
    PASTA_ICONES.mkdir(parents=True, exist_ok=True)
    manifesto = carregar_manifesto()
    ids = carregar_ids()

    if not chave_api():
        log("[cloud] sem ROBLOX_OPEN_CLOUD_API_KEY: nada sera enviado.")
        gerar_icons_config(manifesto)
        locais = sorted(PASTA_ICONES.glob("*.png"))
        log(f"[local] {len(locais)} PNG(s) em assets/icons/ prontos para Bulk Import.")
        return 0

    pendentes = [
        item
        for item in artes_originais(manifesto)
        if str(item["chave"]) not in ids
        and (PASTA_ICONES / str(item["arquivo"])).exists()
    ]
    if not pendentes:
        log("[cloud] nenhum PNG pendente de upload.")
        gerar_icons_config(manifesto)
        return 0

    falhas = 0
    for item in pendentes:
        caminho = PASTA_ICONES / str(item["arquivo"])
        try:
            asset_id = enviar_asset(caminho, str(item["chave"]))
        except RuntimeError as erro:
            falhas += 1
            log(f"[erro] {caminho.name}: {erro}")
            continue
        if asset_id:
            registrar_asset(str(item["chave"]), asset_id, caminho.name)

    gerar_icons_config(manifesto)
    log(f"[cloud] {len(pendentes) - falhas} enviado(s), {falhas} falha(s).")
    return 0 if falhas == 0 else 1


MODELO_JS = r"""/* =============================================================================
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
 * FILA FILTRADA
 *   O gerador remove tudo que ja tem PNG em assets/icons/, assetId publicado em
 *   tools/ids_roblox_icones.json ou "pendente": false no manifesto. Para refazer
 *   um icone especifico:
 *        python tools/pipeline_icones_gemini.py --modo gerar-js --apenas BtnRoleta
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

	// ===== FAIXA DA FILA (posicao 1..__TOTAL__) =====
	const INICIO = __INICIO__;
	const FIM = __FIM__;

	// ===== TEMPOS (ms) =====
	const PREFIXO_IMAGEM = "Generate a 2D image: ";
	const ESPERA_ENVIO = 400;
	const ESPERA_APOS_DOWNLOAD = 4000;
	const LIMITE_INICIO_GERACAO = 60000;
	const LIMITE_GERACAO = 300000;

	// ===== MANIFESTO (somente artes originais) =====
	const MANIFESTO = __FILA__;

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
"""


MODELO_EXTRATOR_JS = r"""/* =============================================================================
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
	const COMPLETO = __FILA__;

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
"""


def modo_gerar_js(inicio: int, fim: int, apenas: str = "") -> int:
    manifesto = carregar_manifesto()
    todas = artes_originais(manifesto)
    artes = artes_pendentes(manifesto, apenas=apenas)
    total = len(artes)
    if total == 0:
        log("[js] nenhuma arte pendente: manifesto ja concluido.")
        return 0

    inicio = max(1, min(inicio, total))
    fim = max(inicio, min(fim, total))

    fila = [
        {
            "id": item["id"],
            "chave": item["chave"],
            "arquivo": item["arquivo"],
            "resolucao": item["resolucao"],
            "prompt": item["prompt"],
        }
        for item in artes
    ]

    bloco = json.dumps(fila, ensure_ascii=False, indent=2)
    bloco = bloco.replace("\n", "\n\t")

    script = MODELO_JS.replace("__FILA__", bloco)
    script = script.replace("__INICIO__", str(inicio))
    script = script.replace("__FIM__", str(fim))
    script = script.replace("__TOTAL__", str(total))

    ARQ_JS.write_text(script, encoding="utf-8")
    log(
        f"[js] {ARQ_JS.relative_to(RAIZ)} -> posicoes {inicio}..{fim} de {total} "
        f"pendente(s) ({len(todas) - total} ja concluida(s) no manifesto)"
    )
    return 0


def modo_gerar_extrator_js() -> int:
    """Gera o extrator que roda na conversa do Gemini e devolve um .zip unico."""
    manifesto = carregar_manifesto()
    artes = artes_originais(manifesto)
    fila = [
        {
            "id": item["id"],
            "chave": item["chave"],
            "arquivo": item["arquivo"],
            "resolucao": item["resolucao"],
            "prompt": item["prompt"],
            "gerar": bool(item.get("gerar", False)),
        }
        for item in manifesto
    ]
    bloco = json.dumps(fila, ensure_ascii=False, indent=2).replace("\n", "\n\t")
    script = MODELO_EXTRATOR_JS.replace("__FILA__", bloco)
    script = script.replace("__TOTAL__", str(len(artes)))
    ARQ_EXTRATOR_JS.write_text(script, encoding="utf-8")
    log(
        f"[js] {ARQ_EXTRATOR_JS.relative_to(RAIZ)} -> {len(fila)} chaves "
        f"({len(artes)} artes originais)"
    )
    return 0


def extrair_zip(caminho: Path, tolerancia: int) -> int:
    """Le um .zip do extrator e aplica o mesmo tratamento de cada PNG baixado."""
    manifesto = carregar_manifesto()
    progresso = carregar_progresso()
    PASTA_ICONES.mkdir(parents=True, exist_ok=True)

    if not caminho.exists():
        log(f"[zip] arquivo nao encontrado: {caminho}")
        return 1

    log("=" * 62)
    log(f"[zip] abrindo {caminho.name}")
    tratados = 0
    with zipfile.ZipFile(caminho) as pacote:
        # Nomes do pacote em minusculas: o manifesto manda no nome final.
        nomes = {
            Path(interno).name.lower(): interno
            for interno in pacote.namelist()
            if interno.lower().endswith(".png")
        }
        for item in artes_originais(manifesto):
            arquivo = str(item["arquivo"])
            interno = nomes.get(arquivo.lower())
            if interno is None:
                log(f"[zip] {arquivo} ausente no pacote.")
                continue
            with tempfile.TemporaryDirectory() as pasta_temp:
                origem = Path(pasta_temp) / arquivo
                origem.write_bytes(pacote.read(interno))
                processar(origem, item, progresso, tolerancia)
            tratados += 1

    log(
        f"[zip] {tratados} imagem(ns) processada(s) de {len(artes_originais(manifesto))}."
    )
    gerar_icons_config(manifesto)
    log("=" * 62)
    return 0


def achar_zip(pasta: Path) -> Path | None:
    """Zip mais recente da pasta, usado quando o modo zip nao recebe caminho."""
    candidatos = sorted(
        pasta.glob("*.zip"), key=lambda p: p.stat().st_mtime, reverse=True
    )
    return candidatos[0] if candidatos else None


def modo_zip(arquivo: Path | None, pasta: Path | None, tolerancia: int) -> int:
    if arquivo is not None:
        return extrair_zip(arquivo, tolerancia)
    pasta = pasta or (Path.home() / "Downloads")
    achado = achar_zip(pasta)
    if achado is None:
        log(f"[zip] nenhum .zip em {pasta}. Rode o extrator no Gemini primeiro.")
        return 1
    return extrair_zip(achado, tolerancia)


# ---------------------------------------------------------------- CLI ---


def main(argv: list[str] | None = None) -> int:
    preparar_console()
    # Fluxo 3D: modo isolado, com manifesto e pasta proprios.
    argumentos = list(sys.argv[1:] if argv is None else argv)
    if "--modo" in argumentos and argumentos[argumentos.index("--modo") + 1] == "refs-3d":
        import pipeline_refs_3d

        return pipeline_refs_3d.main(argumentos[2:])
    carregar_env()

    analisador = argparse.ArgumentParser(
        description="Pipeline de icones 2D do Aether Forge Simulator.",
    )
    analisador.add_argument(
        "--modo",
        choices=["vigiar", "upload-pendentes", "gerar-js", "gerar-extrator-js", "zip", "refs-3d"],
        default="vigiar",
        help=(
            "vigiar (padrao): processa downloads; upload-pendentes: envia PNGs salvos; "
            "gerar-js: regera a fila so com as artes pendentes; "
            "gerar-extrator-js: regera o extrator da conversa; zip: processa o .zip do extrator."
        ),
    )
    analisador.add_argument(
        "--inicio",
        type=int,
        default=1,
        help="posicao inicial da fila no gerar-js (1..54)",
    )
    analisador.add_argument(
        "--fim", type=int, default=54, help="posicao final da fila no gerar-js (1..54)"
    )
    analisador.add_argument(
        "--pasta",
        type=str,
        default="",
        help="pasta de downloads a monitorar (padrao: ~/Downloads)",
    )
    analisador.add_argument(
        "--tolerancia",
        type=int,
        default=TOLERANCIA_PADRAO,
        help="tolerancia do branco no flood fill (0..80)",
    )
    analisador.add_argument(
        "--apenas",
        type=str,
        default="",
        help=(
            "forca uma unica arte por id, chave ou arquivo "
            "(ex.: 18, BtnRoleta, 18_BtnRoleta.png) para refazer um icone"
        ),
    )
    analisador.add_argument(
        "--arquivo",
        type=str,
        default="",
        help="caminho do .zip no modo zip (padrao: zip mais recente de ~/Downloads)",
    )
    argumentos = analisador.parse_args(argv)

    if argumentos.modo == "gerar-js":
        return modo_gerar_js(argumentos.inicio, argumentos.fim, argumentos.apenas)
    if argumentos.modo == "gerar-extrator-js":
        return modo_gerar_extrator_js()
    if argumentos.modo == "zip":
        pasta_zip = Path(argumentos.pasta).expanduser() if argumentos.pasta else None
        arquivo_zip = (
            Path(argumentos.arquivo).expanduser() if argumentos.arquivo else None
        )
        return modo_zip(arquivo_zip, pasta_zip, max(0, min(80, argumentos.tolerancia)))
    if argumentos.modo == "upload-pendentes":
        return modo_upload_pendentes()
    pasta = Path(argumentos.pasta).expanduser() if argumentos.pasta else None
    try:
        return modo_vigiar(
            pasta, max(0, min(80, argumentos.tolerancia)), argumentos.apenas
        )
    except KeyboardInterrupt:
        log("\n[info] vigia encerrado pelo usuario.")
        return 0


if __name__ == "__main__":
    raise SystemExit(main())
