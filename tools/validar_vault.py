#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Atalho compativel para validar o cofre Obsidian (docs/vault).

Delega toda a validacao para `tools/atualizar_vault.py --check` (stdlib):
frontmatter, wikilinks, canvas, JSONs do .obsidian, blocos AUTO e orfas.
Mantido para quem ja usa `python tools/validar_vault.py` em handoffs/CI.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]


def main() -> int:
    comando = [sys.executable, str(RAIZ / "tools" / "atualizar_vault.py"), "--check"]
    return subprocess.call(comando, cwd=str(RAIZ))


if __name__ == "__main__":
    sys.exit(main())
