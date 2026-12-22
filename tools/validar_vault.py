#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Valida o cofre Obsidian do Aether Forge (docs/vault) sem dependencias externas.

Checa:
- JSONs versionados em .obsidian/ (app.json e appearance.json);
- quantidade esperada de notas em docs/vault/;
- todos os wikilinks [[alvo]] / [[alvo|alias]] contra notas Markdown indexaveis do cofre.

Uso:
    python tools/validar_vault.py
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
VAULT_DIR = RAIZ / "docs" / "vault"
NOTAS_ESPERADAS = 6

# Pastas fora do indice do Obsidian (espelham .obsidian/app.json).
IGNORADAS = {
    ".git",
    ".obsidian",
    ".opencode",
    ".serena",
    "node_modules",
    "debug_screenshots",
    "tools/_vendor",
    "assets/refs-ui",
    "assets/refs-3d",
    "assets/refs-3d-nobg",
    "assets/triagem-3d",
    "assets/triagem-gemini",
    "assets/raw_glb",
    "assets/rigged_fbx",
    "assets/archive_test",
    "assets/blender_src",
}

LINK_RE = re.compile(r"\[\[([^\]]+)\]\]")


def ignorado(caminho: Path) -> bool:
    rel = caminho.relative_to(RAIZ).as_posix()
    # Cofre legado na raiz fica fora do indice; docs/vault e o cofre novo.
    if rel.startswith("vault/"):
        return True
    partes = rel.split("/")
    for ign in IGNORADAS:
        if "/" in ign:
            if rel.startswith(ign + "/"):
                return True
        elif ign in partes:
            return True
    return False


def validar_json_obsidian() -> list[str]:
    erros: list[str] = []
    for nome in ("app.json", "appearance.json"):
        caminho = RAIZ / ".obsidian" / nome
        if not caminho.exists():
            erros.append(f"JSON ausente: {caminho.relative_to(RAIZ)}")
            continue
        try:
            dados = json.loads(caminho.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            erros.append(f"JSON invalido em .obsidian/{nome}: {exc}")
            continue
        if nome == "app.json":
            filtros = dados.get("userIgnoreFilters")
            if not isinstance(filtros, list) or not filtros:
                erros.append(".obsidian/app.json sem userIgnoreFilters")
    return erros


def main() -> int:
    erros = validar_json_obsidian()
    notas_vault = sorted(VAULT_DIR.glob("*.md")) if VAULT_DIR.exists() else []
    if len(notas_vault) != NOTAS_ESPERADAS:
        erros.append(
            f"Esperava {NOTAS_ESPERADAS} notas em docs/vault, achei {len(notas_vault)}"
        )

    # Universo de notas indexaveis do cofre (caminho relativo e basename sem .md).
    caminhos: set[str] = set()
    basenomes: set[str] = set()
    for md in RAIZ.rglob("*.md"):
        if ignorado(md):
            continue
        rel = md.relative_to(RAIZ).as_posix()
        sem_ext = rel[:-3]
        caminhos.add(sem_ext)
        basenomes.add(md.stem)

    total_links = 0
    for nota in notas_vault:
        texto = nota.read_text(encoding="utf-8")
        for bruto in LINK_RE.findall(texto):
            alvo = bruto.split("|", 1)[0].split("#", 1)[0].strip()
            if not alvo:
                continue
            total_links += 1
            alvo_norm = alvo.replace("\\", "/").lstrip("/")
            if alvo_norm.endswith(".md"):
                alvo_norm = alvo_norm[:-3]
            if alvo_norm not in caminhos and alvo not in basenomes:
                linha = texto.count("\n", 0, texto.find(f"[[{bruto}]]")) + 1
                erros.append(f"Link quebrado em {nota.name}:{linha} -> [[{alvo}]]")

    if erros:
        print("VAULT_ERRO")
        for erro in erros:
            print(" -", erro)
        return 1
    print(
        f"VAULT_OK notas={len(notas_vault)} links={total_links} notas_indexaveis={len(caminhos)}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
