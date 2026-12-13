#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Publica o place do Aether Forge na Roblox usando a Open Cloud (Place Management).

Fluxo:
    1. le o .env da raiz do projeto;
    2. roda `rojo build -o build.rbxl` (aborta se o build falhar);
    3. envia o .rbxl para
       POST https://apis.roblox.com/universes/v1/{universo}/places/{place}/versions?versionType=Published
       com `x-api-key` e `Content-Type: application/octet-stream`;
    4. imprime o `versionNumber` que ficou publicado.

Uso:
    python tools/publicar_roblox.py
    python tools/publicar_roblox.py --sem-build
    python tools/publicar_roblox.py --arquivo build.rbxl --seco

Codigos de saida:
    0  publicado com sucesso
    1  falha de build, rede ou recusa da API
    2  configuracao incompleta no .env (nada foi publicado)

Nenhuma dependencia externa: apenas a biblioteca padrao do Python 3.10+.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
ARQ_ENV = RAIZ / ".env"
ARQ_PADRAO = RAIZ / "build.rbxl"

URL_BASE = "https://apis.roblox.com/universes/v1/{universo}/places/{place}/versions"
TEMPO_LIMITE = 300


def preparar_console() -> None:
    """Console do Windows abre em cp1252: forca UTF-8 para nao quebrar acentos."""
    for fluxo in (sys.stdout, sys.stderr):
        try:
            fluxo.reconfigure(encoding="utf-8", errors="replace")  # type: ignore[attr-defined]
        except (AttributeError, ValueError):
            pass


def log(mensagem: str = "") -> None:
    print(mensagem, flush=True)


def carregar_env() -> None:
    """Le o .env linha a linha; variaveis ja no ambiente tem prioridade."""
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


def ler_variavel(nome: str) -> str:
    valor = os.environ.get(nome, "").strip()
    if valor in {"", "cole_sua_api_key_aqui"}:
        return ""
    return valor


def resolver_universo(place: str) -> str:
    """Descobre o universeId a partir do placeId (endpoint publico, sem chave)."""
    url = f"https://apis.roblox.com/universes/v1/places/{place}/universe"
    try:
        with urllib.request.urlopen(url, timeout=30) as resposta:
            dados = json.loads(resposta.read().decode("utf-8", errors="replace"))
    except (
        urllib.error.HTTPError,
        urllib.error.URLError,
        TimeoutError,
        json.JSONDecodeError,
    ):
        return ""
    return str(dados.get("universeId", "")).strip()


def achar_rojo() -> str:
    """Procura o rojo no PATH, no .rokit e no .aftman (subagentes nao tem PATH)."""
    caminho = os.environ.get("ROJO_BIN", "").strip()
    if caminho and Path(caminho).exists():
        return caminho
    achado = shutil.which("rojo")
    if achado:
        return achado
    candidatos = [
        Path.home() / ".rokit" / "bin" / "rojo.exe",
        Path.home() / ".rokit" / "bin" / "rojo",
        Path.home() / ".aftman" / "bin" / "rojo.exe",
        Path.home() / ".aftman" / "bin" / "rojo",
    ]
    for candidato in candidatos:
        if candidato.exists():
            return str(candidato)
    return ""


def construir(rojo: str, destino: Path) -> bool:
    log(f"[build] {rojo} build -o {destino.name}")
    conclusao = subprocess.run(
        [rojo, "build", "-o", str(destino)],
        cwd=str(RAIZ),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    saida = (conclusao.stdout or "").strip()
    erro = (conclusao.stderr or "").strip()
    if saida:
        log(saida)
    if conclusao.returncode != 0:
        log("[build] FALHOU")
        if erro:
            log(erro)
        return False
    if not destino.exists():
        log(f"[build] FALHOU: {destino.name} nao foi gerado.")
        return False
    tamanho = destino.stat().st_size / 1024
    log(f"[build] OK {destino.name} ({tamanho:.1f} KB)")
    return True


def publicar(chave: str, universo: str, place: str, arquivo: Path, seco: bool) -> int:
    url = URL_BASE.format(universo=universo, place=place) + "?versionType=Published"
    if seco:
        log(f"[seco] enviaria {arquivo.name} para {url}")
        return 0

    corpo = arquivo.read_bytes()
    requisicao = urllib.request.Request(url, data=corpo, method="POST")
    requisicao.add_header("x-api-key", chave)
    requisicao.add_header("Content-Type", "application/octet-stream")

    log(f"[cloud] POST {url}")
    log(f"[cloud] enviando {len(corpo) / 1024:.1f} KB...")
    try:
        with urllib.request.urlopen(requisicao, timeout=TEMPO_LIMITE) as resposta:
            texto = resposta.read().decode("utf-8", errors="replace")
            codigo = resposta.status
    except urllib.error.HTTPError as erro:
        detalhe = erro.read().decode("utf-8", errors="replace")[:600]
        log(f"[erro] HTTP {erro.code}")
        if erro.code in {401, 403}:
            log(
                "[dica] a chave precisa do escopo de Place Management (universe-places:write)"
            )
            log("[dica] e de acesso a conta/grupo dono do universo.")
        elif erro.code == 404:
            log(
                "[dica] confira ROBLOX_UNIVERSE_ID e ROBLOX_PLACE_ID: o par precisa existir."
            )
        if detalhe:
            log(f"[erro] {detalhe}")
        return 1
    except (urllib.error.URLError, TimeoutError) as erro:
        log(f"[erro] falha de rede: {erro}")
        return 1

    try:
        dados = json.loads(texto) if texto.strip() else {}
    except json.JSONDecodeError:
        dados = {}

    versao = dados.get("versionNumber") or dados.get("version") or ""
    log(f"[cloud] HTTP {codigo}")
    if versao:
        log("")
        log("=" * 62)
        log(f"PUBLICADO: versao {versao}")
        log(f"  universe {universo} | place {place}")
        log(f"  https://www.roblox.com/games/{place}")
        log("=" * 62)
    else:
        log(f"[aviso] resposta sem versionNumber: {texto[:400]}")
    return 0


def main(argv: list[str] | None = None) -> int:
    preparar_console()
    carregar_env()

    analisador = argparse.ArgumentParser(
        description="Publica o place do Aether Forge na Roblox via Open Cloud.",
    )
    analisador.add_argument(
        "--sem-build",
        action="store_true",
        help="nao roda o rojo build; usa o arquivo existente",
    )
    analisador.add_argument(
        "--arquivo", default="", help="caminho do .rbxl (padrao: build.rbxl na raiz)"
    )
    analisador.add_argument(
        "--seco", action="store_true", help="valida tudo e mostra a URL, sem publicar"
    )
    argumentos = analisador.parse_args(argv)

    chave = ler_variavel("ROBLOX_OPEN_CLOUD_API_KEY")
    universo = ler_variavel("ROBLOX_UNIVERSE_ID")
    place = ler_variavel("ROBLOX_PLACE_ID")

    # Sem universeId no .env, descobre pelo placeId (endpoint publico, sem chave).
    if place and not universo:
        universo = resolver_universo(place)
        if universo:
            log(f"[env] universeId descoberto pelo place {place}: {universo}")

    faltando = [
        nome
        for nome, valor in (
            ("ROBLOX_OPEN_CLOUD_API_KEY", chave),
            ("ROBLOX_PLACE_ID", place),
            ("ROBLOX_UNIVERSE_ID", universo),
        )
        if not valor
    ]
    if faltando:
        log("=" * 62)
        log("[PENDENTE] Publish nao executado: variaveis ausentes no .env")
        for nome in faltando:
            log(f"  - {nome}")
        log("")
        log("Como resolver:")
        log("  1. Copie .env.example para .env (o .env esta no .gitignore).")
        log("  2. Gere a chave em https://create.roblox.com/dashboard/credentials")
        log("     -> API Keys -> Create -> permissao de Place Management.")
        log(
            "  3. Preencha ROBLOX_PLACE_ID (o ROBLOX_UNIVERSE_ID e descoberto sozinho)."
        )
        log("  4. Rode de novo: python tools/publicar_roblox.py")
        log("")
        log("Enquanto isso, publique manualmente: Studio -> File -> Publish to Roblox.")
        log("=" * 62)
        return 2

    if not universo.isdigit() or not place.isdigit():
        log("[erro] ROBLOX_UNIVERSE_ID e ROBLOX_PLACE_ID precisam ser numericos.")
        return 1

    arquivo = (
        Path(argumentos.arquivo).expanduser() if argumentos.arquivo else ARQ_PADRAO
    )
    if not arquivo.is_absolute():
        arquivo = RAIZ / arquivo

    if argumentos.sem_build:
        if not arquivo.exists():
            log(f"[erro] {arquivo.name} nao existe; rode sem --sem-build.")
            return 1
    else:
        rojo = achar_rojo()
        if not rojo:
            log("[erro] rojo nao encontrado. Instale pelo Rokit ou defina ROJO_BIN.")
            return 1
        if not construir(rojo, arquivo):
            return 1

    return publicar(chave, universo, place, arquivo, argumentos.seco)


if __name__ == "__main__":
    raise SystemExit(main())
