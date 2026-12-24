#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Mapeia IDs reais do manifesto SFX para o SfxConfig.luau (nunca inventa IDs).

Por padrao roda em dry-run. Somente IDs numericos positivos presentes em
`roblox_asset_id` no manifesto sao aceitos; vazios ficam pendentes e valores
invalidos sao reportados sem alterar a config. `--aplicar` grava apenas o campo
`Id = "rbxassetid://<id>"` do evento correspondente, preservando o resto do
arquivo; conflito com Id ja preenchido diferente exige `--forcar`.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Any

RAIZ = Path(__file__).resolve().parent.parent
MANIFESTO_PADRAO = RAIZ / "assets" / "sfx" / "manifesto_sfx.json"
CONFIG_PADRAO = RAIZ / "src" / "shared" / "config" / "SfxConfig.luau"


def id_numerico(valor: Any) -> str | None:
    """Devolve digitos se o id for inteiro positivo; qualquer outra coisa e None."""
    if isinstance(valor, bool):
        return None
    if isinstance(valor, int):
        return str(valor) if valor > 0 else None
    if isinstance(valor, str):
        texto = valor.strip()
        if re.fullmatch(r"[0-9]+", texto) and int(texto) > 0:
            return str(int(texto))
    return None


def carregar_manifesto(caminho: Path) -> list[dict[str, Any]]:
    dados = json.loads(caminho.read_text(encoding="utf-8"))
    sons = dados.get("sons")
    if not isinstance(sons, list):
        raise RuntimeError("Manifesto sem lista 'sons'.")
    return [s for s in sons if isinstance(s, dict)]


def padrao_evento(evento: str) -> re.Pattern[str]:
    return re.compile(
        r"(?m)^(\s*" + re.escape(evento) + r'\s*=\s*\{\s*Id\s*=\s*")([^"]*)(")'
    )


def ler_id_atual(texto: str, evento: str) -> str | None:
    achou = padrao_evento(evento).search(texto)
    return achou.group(2) if achou else None


def aplicar_no_texto(texto: str, evento: str, id_atual: str, novo_id: str) -> str:
    padrao = padrao_evento(evento)
    achou = padrao.search(texto)
    if not achou or achou.group(2) != id_atual:
        raise RuntimeError(f"Evento {evento} mudou durante a edicao; abortado.")
    inicio, fim = achou.span(2)
    return texto[:inicio] + novo_id + texto[fim:]


def main(argv: list[str] | None = None) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(
        description="Mapeia roblox_asset_id do manifesto para SfxConfig.luau."
    )
    modo = parser.add_mutually_exclusive_group()
    modo.add_argument(
        "--dry-run",
        action="store_true",
        help="Somente mostra o plano (padrao).",
    )
    modo.add_argument(
        "--aplicar",
        action="store_true",
        help="Grava os IDs prontos no SfxConfig.luau.",
    )
    parser.add_argument("--manifesto", type=Path, default=MANIFESTO_PADRAO)
    parser.add_argument("--config", type=Path, default=CONFIG_PADRAO)
    parser.add_argument(
        "--forcar",
        action="store_true",
        help="Sobrescreve Id ja preenchido diferente do manifesto.",
    )
    args = parser.parse_args(argv)
    aplicar = bool(args.aplicar)

    try:
        manifesto = args.manifesto.resolve()
        config = args.config.resolve()
        if not manifesto.exists():
            raise RuntimeError(f"Manifesto nao encontrado: {manifesto}")
        if not config.exists():
            raise RuntimeError(f"SfxConfig nao encontrado: {config}")

        sons = carregar_manifesto(manifesto)
        texto = config.read_text(encoding="utf-8")
        texto_novo = texto
        linhas: list[tuple[str, str, str, str, str]] = []
        prontos = pendentes = invalidos = sem_evento = alterados = conflitos = 0

        for som in sons:
            evento = str(som.get("evento") or "?").strip()
            bruto = som.get("roblox_asset_id")
            id_limpo = id_numerico(bruto)
            id_atual = ler_id_atual(texto_novo, evento)
            if id_atual is None:
                estado = "SEM EVENTO"
                acao = "ignorar (evento fora do SfxConfig)"
                sem_evento += 1
            elif id_limpo is None:
                if bruto is None or str(bruto).strip() == "":
                    estado = "PENDENTE"
                    pendentes += 1
                else:
                    estado = "INVALIDO"
                    invalidos += 1
                acao = "aguardar ID real"
            else:
                estado = "PRONTO"
                prontos += 1
                desejado = f"rbxassetid://{id_limpo}"
                if id_atual == desejado:
                    acao = "ja aplicado"
                elif id_atual == "":
                    acao = (
                        f"gravar {desejado}"
                        if aplicar
                        else f"gravaria {desejado} (dry-run)"
                    )
                    if aplicar:
                        texto_novo = aplicar_no_texto(
                            texto_novo, evento, id_atual, desejado
                        )
                        alterados += 1
                elif args.forcar:
                    acao = (
                        f"sobrescrever {id_atual} -> {desejado}"
                        if aplicar
                        else f"sobrescreveria {id_atual} -> {desejado} (dry-run)"
                    )
                    if aplicar:
                        texto_novo = aplicar_no_texto(
                            texto_novo, evento, id_atual, desejado
                        )
                        alterados += 1
                else:
                    estado = "CONFLITO"
                    acao = f"mantido {id_atual} (use --forcar para trocar)"
                    conflitos += 1
            atual_exibido = id_atual if id_atual else "(vazio)"
            linhas.append(
                (
                    evento,
                    str(bruto if bruto is not None else ""),
                    estado,
                    atual_exibido,
                    acao,
                )
            )

        print(
            f"Mapeamento SFX ({'APLICAR' if aplicar else 'DRY-RUN'}): {len(sons)} sons no manifesto"
        )
        print(f"{'Evento':16s} {'Manifesto':14s} {'Estado':11s} {'Id atual':22s} Acao")
        for evento, bruto, estado, atual, acao in linhas:
            print(f"{evento:16s} {bruto:14s} {estado:11s} {atual:22s} {acao}")

        if aplicar:
            if alterados > 0:
                config.write_text(texto_novo, encoding="utf-8", newline="\n")
                print(f"SfxConfig atualizado: {alterados} Id(s) gravado(s).")
            else:
                print("SfxConfig inalterado: nenhum Id novo para gravar.")
        else:
            print("Dry-run: nenhum arquivo foi alterado.")

        print(
            f"Resumo: prontos={prontos} pendentes={pendentes} invalidos={invalidos} "
            f"sem_evento={sem_evento} conflitos={conflitos} alterados={alterados}"
        )
        return 0
    except Exception as erro:
        print(f"ERRO: {erro}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
