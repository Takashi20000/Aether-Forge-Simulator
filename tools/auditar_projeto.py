#!/usr/bin/env python3
"""Auditoria técnica determinística e somente leitura do Aether Forge.

Verifica:
- TextSize/minTexto/MinTextSize/MaxTextSize literais abaixo de 12 px em src/client;
- remotes declarados no servidor/ReplicatedStorage e possíveis órfãos;
- segredos, URLs /pay/ e URLs assinadas em arquivos rastreados pelo Git;
- PacotesMoeda (6 pacotes, developerProductId=0, ativo=false, destaques);
- integridade do manifesto assets/sfx/manifesto_sfx.json (bytes > 0, sem URL assinada);
- TODO/FIXME/HACK e print( de depuração em src/;
- JSONs de QA em assets/blender_src/ (quando existirem).

Uso: python tools/auditar_projeto.py
Saída: relatório textual no stdout; exit 0 se tudo passar, 1 se houver falhas.
Nunca grava, baixa ou modifica arquivos.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
FALHAS: list[str] = []
AVISOS: list[str] = []
RESULTADOS: list[tuple[str, bool, str]] = []


def registrar(nome: str, ok: bool, detalhe: str) -> None:
    RESULTADOS.append((nome, ok, detalhe))
    if not ok:
        FALHAS.append(f"{nome}: {detalhe}")


def ler_texto(caminho: Path) -> str | None:
    try:
        dados = caminho.read_bytes()
    except OSError:
        return None
    if b"\x00" in dados[:2048]:
        return None
    return dados.decode("utf-8", errors="replace")


def arquivos_luau(base: Path) -> list[Path]:
    if not base.exists():
        return []
    return sorted(p for p in base.rglob("*.luau") if p.is_file())


def arquivos_rastreados() -> list[Path]:
    proc = subprocess.run(
        ["git", "-c", "core.quotepath=false", "ls-files", "-z"],
        cwd=RAIZ,
        capture_output=True,
    )
    if proc.returncode != 0:
        raise RuntimeError(
            "git ls-files falhou: " + proc.stderr.decode("utf-8", "replace")
        )
    brutos = proc.stdout.split(b"\x00")
    caminhos: list[Path] = []
    for bruto in brutos:
        if not bruto:
            continue
        texto = bruto.decode("utf-8", errors="replace")
        caminho = RAIZ / texto
        if caminho.is_file():
            caminhos.append(caminho)
    return caminhos


def checar_tipografia() -> None:
    achados: list[str] = []
    padroes = [
        re.compile(r"\bTextSize\s*=\s*(\d+(?:\.\d+)?)"),
        re.compile(r"\bminTexto\s*=\s*(\d+(?:\.\d+)?)"),
        re.compile(r"\bMinTextSize\s*=\s*(\d+(?:\.\d+)?)"),
        re.compile(r"\bMaxTextSize\s*=\s*(\d+(?:\.\d+)?)"),
    ]
    for caminho in arquivos_luau(RAIZ / "src" / "client"):
        texto = ler_texto(caminho)
        if texto is None:
            continue
        rel = caminho.relative_to(RAIZ).as_posix()
        for numero, linha in enumerate(texto.splitlines(), 1):
            for padrao in padroes:
                for m in padrao.finditer(linha):
                    if float(m.group(1)) < 12:
                        achados.append(f"{rel}:{numero}: {linha.strip()}")
    registrar(
        "UI tipografia >=12px",
        not achados,
        "0 literais <12 em src/client" if not achados else "; ".join(achados[:20]),
    )


def checar_remotes() -> None:
    declarados: dict[str, list[str]] = {}
    declaracao_re = re.compile(
        r'Instance\.new\("(RemoteEvent|RemoteFunction|UnreliableRemoteEvent|BindableEvent)"\)'
    )
    nome_re = re.compile(r'\.Name\s*=\s*"([A-Za-z0-9_]+)"')
    refs_por_arquivo: dict[Path, str] = {}

    for caminho in arquivos_luau(RAIZ / "src"):
        texto = ler_texto(caminho)
        if texto is None:
            continue
        refs_por_arquivo[caminho] = texto
        linhas = texto.splitlines()
        for i, linha in enumerate(linhas):
            if not declaracao_re.search(linha):
                continue
            for j in range(i, min(i + 5, len(linhas))):
                m = nome_re.search(linhas[j])
                if m:
                    rel = caminho.relative_to(RAIZ).as_posix()
                    declarados.setdefault(m.group(1), []).append(rel)
                    break

    orfaos: list[str] = []
    detalhes: list[str] = []
    for nome, origens in sorted(declarados.items()):
        usos = []
        for caminho, texto in refs_por_arquivo.items():
            rel = caminho.relative_to(RAIZ).as_posix()
            if rel in origens:
                continue
            if f'"{nome}"' in texto:
                usos.append(rel)
        if not usos:
            if nome == "AetherTeste":
                detalhes.append(f"{nome} (Studio-only QA)")
            else:
                orfaos.append(
                    f"{nome} declarado em {', '.join(origens)} sem uso fora do arquivo"
                )
        else:
            detalhes.append(f"{nome} ({len(usos)} arquivo(s))")

    registrar(
        "Remotes declarados x referenciados",
        not orfaos,
        f"{len(declarados)} declarados; "
        + ("; ".join(orfaos) if orfaos else "; ".join(detalhes)),
    )

    # Cliente não pode esperar por nome de remote que o servidor não declarou.
    # "Shared" é pasta de módulos, não remote.
    nao_remotes = {"Shared"}
    esperas_orfas: list[str] = []
    espera_re = re.compile(r'ReplicatedStorage:WaitForChild\("([A-Za-z0-9_]+)"\)')
    for caminho in arquivos_luau(RAIZ / "src" / "client"):
        texto = ler_texto(caminho)
        if texto is None:
            continue
        rel = caminho.relative_to(RAIZ).as_posix()
        for numero, linha in enumerate(texto.splitlines(), 1):
            for m in espera_re.finditer(linha):
                nome = m.group(1)
                if nome not in declarados and nome not in nao_remotes:
                    esperas_orfas.append(
                        f"{rel}:{numero}: espera remote não declarado {nome}"
                    )
    registrar(
        "Remotes sem declaração no servidor",
        not esperas_orfas,
        "0 esperas órfãs" if not esperas_orfas else "; ".join(esperas_orfas[:20]),
    )


def checar_segredos() -> None:
    achados: list[str] = []
    padroes = [
        (
            "URL /pay/",
            re.compile(r"https?://[^\s\"'`)]*/pay/"),
        ),
        (
            "URL assinada (?g=/&g=)",
            re.compile(r"[?&]g=[A-Za-z0-9_\-%.]{6,}"),
        ),
        (
            "atribuição de segredo",
            re.compile(
                r"(?i)\b(?:api[_-]?key|secret|password|passwd|token)\b\s*[:=]\s*[\"'][A-Za-z0-9_\-./+=]{20,}[\"']"
            ),
        ),
        (
            "Bearer literal",
            re.compile(r"Bearer\s+[A-Za-z0-9._\-]{20,}"),
        ),
    ]
    for caminho in arquivos_rastreados():
        rel = caminho.relative_to(RAIZ).as_posix()
        if rel == "tools/auditar_projeto.py":
            continue
        texto = ler_texto(caminho)
        if texto is None:
            continue
        for rotulo, padrao in padroes:
            for numero, linha in enumerate(texto.splitlines(), 1):
                if padrao.search(linha):
                    achados.append(f"{rel}:{numero} [{rotulo}]")
    rastreados = {p.relative_to(RAIZ).as_posix() for p in arquivos_rastreados()}
    for proibido in (".env", ".env.local"):
        if proibido in rastreados:
            achados.append(f"{proibido}: arquivo de segredo rastreado")
    registrar(
        "Segredos/URLs pagas em rastreados",
        not achados,
        "0 achados" if not achados else "; ".join(achados[:20]),
    )


def checar_pacotes_moeda() -> None:
    caminho = RAIZ / "src" / "shared" / "MonetizationConfig.luau"
    texto = ler_texto(caminho)
    if texto is None:
        registrar("PacotesMoeda", False, "MonetizationConfig.luau ilegível")
        return
    ini = texto.find("local PacotesMoeda")
    fim = texto.find("Config.PacotesMoeda =", ini)
    bloco = texto[ini:fim] if ini >= 0 and fim > ini else ""
    total = len(re.findall(r"^\s*id\s*=\s*\"", bloco, flags=re.MULTILINE))
    ids_zero = len(re.findall(r"developerProductId\s*=\s*0", bloco))
    inativos = len(re.findall(r"\bativo\s*=\s*false", bloco))
    problemas: list[str] = []
    if total != 6:
        problemas.append(f"esperados 6 pacotes, encontrados {total}")
    if ids_zero != total:
        problemas.append(f"developerProductId=0 em {ids_zero}/{total}")
    if inativos != total:
        problemas.append(f"ativo=false em {inativos}/{total}")
    if re.search(r"developerProductId\s*=\s*(?!0\b)\d+", bloco):
        problemas.append("developerProductId não zero")
    if re.search(r"\bativo\s*=\s*true\b", bloco):
        problemas.append("ativo=true encontrado")
    if '"MELHOR VALOR"' not in bloco:
        problemas.append("selo MELHOR VALOR ausente")
    if '"POPULAR"' not in bloco:
        problemas.append("selo POPULAR ausente")
    registrar(
        "PacotesMoeda (EM BREVE)",
        not problemas,
        "6 pacotes, IDs 0, ativo=false, MELHOR VALOR/POPULAR"
        if not problemas
        else "; ".join(problemas),
    )


def checar_manifesto_sfx() -> None:
    caminho = RAIZ / "assets" / "sfx" / "manifesto_sfx.json"
    texto = ler_texto(caminho)
    if texto is None:
        registrar("Manifesto SFX", False, "assets/sfx/manifesto_sfx.json ausente")
        return
    problemas: list[str] = []
    try:
        dados = json.loads(texto)
    except json.JSONDecodeError as erro:
        registrar("Manifesto SFX", False, f"JSON inválido: {erro}")
        return
    sons = dados.get("sons")
    if not isinstance(sons, list) or not sons:
        registrar("Manifesto SFX", False, "campo 'sons' ausente ou vazio")
        return
    baixados = 0
    for son in sons:
        evento = str(son.get("evento", "?"))
        if son.get("arquivo_baixado") is True:
            baixados += 1
            rel = son.get("arquivo_local")
            if not isinstance(rel, str):
                problemas.append(f"{evento}: arquivo_local ausente")
                continue
            arquivo = RAIZ / rel
            if not arquivo.is_file():
                problemas.append(f"{evento}: arquivo {rel} não existe")
            elif arquivo.stat().st_size <= 0:
                problemas.append(f"{evento}: arquivo {rel} com 0 bytes")
            elif (
                isinstance(son.get("bytes"), int)
                and son["bytes"] != arquivo.stat().st_size
            ):
                problemas.append(
                    f"{evento}: bytes no manifesto ({son['bytes']}) != arquivo ({arquivo.stat().st_size})"
                )
    if re.search(r"[?&]g=[A-Za-z0-9_\-%]+", texto):
        problemas.append("URL assinada (g=) encontrada no manifesto")
    if "/pay/" in texto:
        problemas.append("URL /pay/ encontrada no manifesto")
    politica = dados.get("audio_policy")
    if not isinstance(politica, dict) or politica.get("pitch_range") != [0.92, 1.08]:
        problemas.append(
            "audio_policy.pitch_range ausente ou diferente de [0.92, 1.08]"
        )
    registrar(
        f"Manifesto SFX ({baixados}/{len(sons)})",
        not problemas,
        f"{baixados}/{len(sons)} baixados com bytes > 0, sem URL assinada"
        if not problemas
        else "; ".join(problemas[:12]),
    )


def checar_todo_print() -> None:
    achados: list[str] = []
    padroes = [
        ("TODO/FIXME/HACK", re.compile(r"\b(?:TODO|FIXME|HACK)\b")),
        ("print(", re.compile(r"\bprint\s*\(")),
    ]
    for caminho in arquivos_luau(RAIZ / "src"):
        texto = ler_texto(caminho)
        if texto is None:
            continue
        rel = caminho.relative_to(RAIZ).as_posix()
        for numero, linha in enumerate(texto.splitlines(), 1):
            for rotulo, padrao in padroes:
                if padrao.search(linha):
                    achados.append(f"{rel}:{numero} [{rotulo}]")
    registrar(
        "Sem TODO/FIXME/HACK/print em src",
        not achados,
        "0 achados" if not achados else "; ".join(achados[:20]),
    )


def checar_json_blender() -> None:
    base = RAIZ / "assets" / "blender_src"
    arquivos = sorted(base.rglob("*.json")) if base.exists() else []
    problemas: list[str] = []
    for caminho in arquivos:
        try:
            json.loads(caminho.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError, UnicodeDecodeError) as erro:
            problemas.append(f"{caminho.relative_to(RAIZ).as_posix()}: {erro}")
    registrar(
        "JSONs de QA em assets/blender_src",
        not problemas,
        f"{len(arquivos)} JSON(s) válido(s)"
        if arquivos and not problemas
        else (
            "0 JSONs de QA encontrados (nenhum arquivo .json)"
            if not arquivos
            else "; ".join(problemas)
        ),
    )


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    try:
        checar_tipografia()
        checar_remotes()
        checar_segredos()
        checar_pacotes_moeda()
        checar_manifesto_sfx()
        checar_todo_print()
        checar_json_blender()
    except Exception as erro:  # noqa: BLE001 - auditoria deve reportar e sair 1
        print(f"ERRO_INTERNO: {erro}")
        return 1

    print("=== Auditoria Técnica Aether Forge (somente leitura) ===")
    for nome, ok, detalhe in RESULTADOS:
        print(f"[{'OK' if ok else 'FALHA'}] {nome}: {detalhe}")
    for aviso in AVISOS:
        print(f"[AVISO] {aviso}")
    if FALHAS:
        print(f"RESULTADO: FALHOU ({len(FALHAS)} verificação(ões))")
        return 1
    print(f"RESULTADO: OK ({len(RESULTADOS)} verificações)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
